import Foundation

/// Tek bir limit penceresi (5 saatlik ya da haftalık).
/// Claude Code'un status line JSON'undaki `rate_limits.five_hour` / `seven_day` ile aynı şekil.
struct UsageWindow: Codable, Equatable {
    let usedPercentage: Double?   // 0–100
    let resetsAt: Double?         // Unix epoch saniye

    var resetDate: Date? { resetsAt.map { Date(timeIntervalSince1970: $0) } }

    /// Sıfırlanma zamanı geçtiyse pencere yenilenmiştir.
    func isReset(at now: Date) -> Bool {
        guard let resetDate else { return false }
        return now >= resetDate
    }

    /// Ekranda gösterilecek yüzde: pencere sıfırlandıysa 0, değilse kayıtlı değer.
    func percent(at now: Date) -> Double? {
        isReset(at: now) ? 0 : usedPercentage
    }
}

/// statusline.sh'nin ~/.claude/limitbar.json dosyasına yazdığı içerik.
struct UsageSnapshot: Codable, Equatable {
    let fiveHour: UsageWindow?
    let sevenDay: UsageWindow?
    let updatedAt: Double         // script'in dosyayı yazdığı an

    var updatedDate: Date { Date(timeIntervalSince1970: updatedAt) }
}

/// Yüzdeye göre uyarı seviyesi: menü çubuğu ikonu ve çubuk rengi buradan gelir.
enum UsageLevel {
    case unknown, normal, warning, critical

    init(_ percent: Double?) {
        switch percent {
        case nil: self = .unknown
        case let p? where p >= 95: self = .critical
        case let p? where p >= 80: self = .warning
        default: self = .normal
        }
    }

    var symbol: String {
        switch self {
        case .unknown: "gauge.with.dots.needle.0percent"
        case .normal: "gauge.with.dots.needle.50percent"
        case .warning: "exclamationmark.triangle"
        case .critical: "xmark.octagon"
        }
    }
}
