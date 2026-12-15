import Combine
import Foundation

/// Limit verisini iki kaynaktan toplar, hangisi daha yeniyse onu gösterir:
///
/// 1. Hesap (AccountUsageClient): dakikada bir, hesabın gerçek değeri. VS Code, terminal,
///    claude.ai fark etmeden tüm kullanımı içerir.
/// 2. Status line dosyası (~/.claude/limitbar.json): sadece terminaldeki Claude Code cevap
///    verince yazılır. Hesap verisi alınamazsa (token süresi dolmuş, endpoint değişmiş) yedek.
///
/// Dosya için neden dosya izleyici değil de 5 sn'lik kontrol?
/// statusline.sh dosyayı "geçici dosyaya yaz + mv" ile atomik değiştiriyor;
/// bu, izlenen dosyanın inode'unu değiştirdiği için tek dosya izleyicileri kopar.
final class UsageStore: ObservableObject {
    enum Source { case account, statusLine }

    @Published private(set) var fileSnapshot: UsageSnapshot?
    @Published private(set) var accountSnapshot: UsageSnapshot?
    @Published private(set) var fileError: String?
    @Published private(set) var accountError: String?
    /// Arayüzdeki "3 dk önce" ve sıfırlanma kontrolü için güncel zaman.
    @Published private(set) var now = Date()

    let fileURL: URL
    private var lastModified: Date?
    private var timer: Timer?
    private var lastAccountFetch: Date?
    private var accountFetchInFlight = false
    /// Belgelenmemiş endpoint'i yormamak için dakikada bir.
    private let accountInterval: TimeInterval = 60

    init(fileURL: URL = FileManager.default.homeDirectoryForCurrentUser
            .appending(path: ".claude/limitbar.json")) {
        self.fileURL = fileURL
        reloadIfChanged()
        fetchAccountIfDue()
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            self?.now = Date()
            self?.reloadIfChanged()
            self?.fetchAccountIfDue()
        }
    }

    /// Gösterilen veri: iki kaynaktan hangisi daha yeni yazıldıysa.
    var snapshot: UsageSnapshot? { current?.snapshot }
    var source: Source? { current?.source }

    private var current: (snapshot: UsageSnapshot, source: Source)? {
        switch (accountSnapshot, fileSnapshot) {
        case let (account?, file?):
            return account.updatedAt >= file.updatedAt ? (account, .account) : (file, .statusLine)
        case let (account?, nil): return (account, .account)
        case let (nil, file?): return (file, .statusLine)
        case (nil, nil): return nil
        }
    }

    /// Ana göstergedeki değer: 5 saatlik pencerenin yüzdesi.
    var headlinePercent: Double? {
        snapshot?.fiveHour?.percent(at: now)
    }

    func fetchAccountIfDue() {
        guard !accountFetchInFlight else { return }
        if let last = lastAccountFetch, now.timeIntervalSince(last) < accountInterval { return }
        accountFetchInFlight = true
        lastAccountFetch = Date()

        AccountUsageClient.fetch { [weak self] result in
            guard let self else { return }
            self.accountFetchInFlight = false
            switch result {
            case .success(let snapshot):
                self.accountSnapshot = snapshot
                self.accountError = nil
            case .failure(let error):
                // Eski hesap verisini silmiyoruz; dosya daha yeniyse zaten o gösterilir.
                self.accountError = error.localizedDescription
            }
        }
    }

    func reloadIfChanged() {
        let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
        guard let modified = attrs?[.modificationDate] as? Date else {
            // Dosya henüz yok: terminalde Claude Code hiç cevap vermemiş.
            fileSnapshot = nil
            lastModified = nil
            return
        }
        guard modified != lastModified else { return }
        lastModified = modified

        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase // five_hour -> fiveHour
            fileSnapshot = try decoder.decode(UsageSnapshot.self, from: data)
            fileError = nil
        } catch {
            fileError = "Veri dosyası okunamadı: \(error.localizedDescription)"
        }
    }
}
