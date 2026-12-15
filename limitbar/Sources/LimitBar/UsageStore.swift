import Combine
import Foundation

/// ~/.claude/limitbar.json dosyasını okur ve değişince arayüzü günceller.
///
/// Neden dosya izleyici (FSEvents/DispatchSource) değil de 5 sn'lik kontrol?
/// statusline.sh dosyayı "geçici dosyaya yaz + mv" ile atomik değiştiriyor;
/// bu, izlenen dosyanın inode'unu değiştirdiği için tek dosya izleyicileri kopar.
/// 5 sn'de bir sadece "değişme tarihi"ne bakmak hem sağlam hem çok ucuz.
final class UsageStore: ObservableObject {
    @Published private(set) var snapshot: UsageSnapshot?
    @Published private(set) var errorMessage: String?
    /// Arayüzdeki "3 dk önce" ve sıfırlanma kontrolü için güncel zaman.
    @Published private(set) var now = Date()

    let fileURL: URL
    private var lastModified: Date?
    private var timer: Timer?

    init(fileURL: URL = FileManager.default.homeDirectoryForCurrentUser
            .appending(path: ".claude/limitbar.json")) {
        self.fileURL = fileURL
        reloadIfChanged()
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            self?.now = Date()
            self?.reloadIfChanged()
        }
    }

    /// Ana göstergedeki değer: 5 saatlik pencerenin yüzdesi.
    var headlinePercent: Double? {
        snapshot?.fiveHour?.percent(at: now)
    }

    func reloadIfChanged() {
        let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
        guard let modified = attrs?[.modificationDate] as? Date else {
            // Dosya henüz yok: Claude Code'da hiç mesaj gönderilmemiş.
            snapshot = nil
            lastModified = nil
            return
        }
        guard modified != lastModified else { return }
        lastModified = modified

        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase // five_hour -> fiveHour
            snapshot = try decoder.decode(UsageSnapshot.self, from: data)
            errorMessage = nil
        } catch {
            errorMessage = "Veri dosyası okunamadı: \(error.localizedDescription)"
        }
    }
}
