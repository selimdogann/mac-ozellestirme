import Combine
import ServiceManagement
import SwiftUI

/// Menü çubuğundaki ikona tıklayınca açılan panel.
struct UsagePanel: View {
    @ObservedObject var store: UsageStore
    @StateObject private var loginItem = LoginItem()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Claude kullanım limiti")
                .font(.headline)

            if let snapshot = store.snapshot {
                WindowRow(title: "5 saatlik", window: snapshot.fiveHour, now: store.now)
                WindowRow(title: "Haftalık", window: snapshot.sevenDay, now: store.now)

                Text("Son güncelleme: \(relative(snapshot.updatedDate))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(store.source == .account
                     ? "Kaynak: Claude hesabın (dakikada bir yenilenir)"
                     : "Kaynak: terminaldeki Claude Code (sadece cevap verince yenilenir)")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Henüz veri yok. Claude Code'a giriş yapınca burada görünür.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Hesap verisi alınamıyorsa ve yedeğe düştüysek sebebini göster.
            if store.source != .account, let error = store.accountError {
                Text(error).font(.caption).foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let error = store.fileError {
                Text(error).font(.caption).foregroundStyle(.red)
            }

            Divider()

            Toggle("Girişte başlat", isOn: Binding(
                get: { loginItem.enabled },
                set: { loginItem.setEnabled($0) }
            ))
            if let loginError = loginItem.error {
                Text(loginError).font(.caption).foregroundStyle(.red)
            }

            Button("Çık") { NSApp.terminate(nil) }
        }
        .padding(16)
        .frame(width: 280)
    }

    private func relative(_ date: Date) -> String {
        // RelativeDateTimeFormatter 1 sn'den yakın tarihlere Türkçede "0 saniye sonra"
        // diyor; saniye saniye değişen metin de gereksiz. 1 dk'nın altı "az önce".
        if store.now.timeIntervalSince(date) < 60 { return "az önce" }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: store.now)
    }
}

/// Tek bir limit penceresinin satırı: başlık, yüzde, çubuk, sıfırlanma saati.
struct WindowRow: View {
    let title: String
    let window: UsageWindow?
    let now: Date

    var body: some View {
        let percent = window?.percent(at: now)
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(title)
                Spacer()
                Text(percent.map { "\(Int($0.rounded()))%" } ?? "veri yok")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: min(percent ?? 0, 100), total: 100)
                .tint(color(for: UsageLevel(percent)))
            if let window, window.isReset(at: now) {
                Text("Sıfırlandı")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if let reset = window?.resetDate {
                Text("Sıfırlanma: \(reset.formatted(.dateTime.weekday(.wide).hour().minute().locale(Locale(identifier: "tr_TR"))))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func color(for level: UsageLevel) -> Color {
        switch level {
        case .critical: .red
        case .warning: .orange
        case .normal, .unknown: .accentColor
        }
    }
}

/// "Girişte başlat" durumu. SMAppService: macOS 13+'ın resmi login item API'si.
final class LoginItem: ObservableObject {
    @Published private(set) var enabled = SMAppService.mainApp.status == .enabled
    @Published private(set) var error: String?

    func setEnabled(_ newValue: Bool) {
        do {
            if newValue {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            error = nil
        } catch {
            self.error = "Ayarlanamadı: \(error.localizedDescription)"
        }
        enabled = SMAppService.mainApp.status == .enabled
    }
}
