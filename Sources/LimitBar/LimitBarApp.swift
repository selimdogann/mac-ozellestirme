import SwiftUI

@main
struct LimitBarApp: App {
    // @StateObject: store uygulama boyunca bir kez oluşturulur ve yaşar.
    // (@State macOS 27 SDK'da macro; macro eklentisi sadece Xcode'da var.)
    @StateObject private var store = UsageStore()

    var body: some Scene {
        // MenuBarExtra: menü çubuğunda duran ikon + tıklayınca açılan panel.
        MenuBarExtra {
            UsagePanel(store: store)
        } label: {
            MenuBarLabel(store: store)
        }
        .menuBarExtraStyle(.window) // menü listesi yerine serbest SwiftUI paneli
    }
}

/// Menü çubuğunda görünen kısım: ikon + 5 saatlik yüzde.
/// Not: macOS menü çubuğu öğelerini tek renk (template) çizer, o yüzden
/// uyarıyı renkle değil ikon değişimiyle veriyoruz.
struct MenuBarLabel: View {
    @ObservedObject var store: UsageStore

    var body: some View {
        let percent = store.headlinePercent
        HStack(spacing: 3) {
            Image(systemName: UsageLevel(percent).symbol)
            Text(percent.map { "\(Int($0.rounded()))%" } ?? "–")
        }
    }
}
