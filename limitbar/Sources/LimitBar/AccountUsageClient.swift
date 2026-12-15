import Foundation
import Security

/// Hesabın gerçek limit kullanımını, Claude Code'un kendi kullandığı endpoint'ten okur.
///
/// - Token: Claude Code girişte macOS Anahtar Zinciri'ne "Claude Code-credentials" adıyla
///   kaydediyor. Biz sadece okuyoruz; ASLA yenilemiyoruz (refresh token'ı biz kullanırsak
///   Claude Code'un elindeki eskir ve girişi bozulur). Süresi dolduysa Claude Code yenileyene
///   kadar bekleriz.
/// - Endpoint belgelenmemiş: değişirse hata döner, UsageStore da status line dosyasına düşer.
/// - Token hiçbir yere yazılmaz/loglanmaz, sadece api.anthropic.com'a gider.
enum AccountUsageClient {
    private static let keychainService = "Claude Code-credentials"
    private static let endpoint = URL(string: "https://api.anthropic.com/api/oauth/usage")!

    enum ClientError: LocalizedError {
        case noToken, tokenExpired, http(Int), badResponse

        var errorDescription: String? {
            switch self {
            case .noToken: "Anahtar Zinciri'nde Claude Code girişi bulunamadı"
            case .tokenExpired: "Giriş token'ının süresi dolmuş, Claude Code yenileyince düzelir"
            case .http(let code): "Hesap verisi alınamadı (HTTP \(code))"
            case .badResponse: "Hesap verisi beklenmeyen biçimde geldi"
            }
        }
    }

    /// Arka planda çalışır (Anahtar Zinciri izin penceresi ana thread'i kilitlemesin),
    /// sonucu ana thread'de verir.
    static func fetch(completion: @escaping (Result<UsageSnapshot, Error>) -> Void) {
        DispatchQueue.global(qos: .utility).async {
            let finish = { (result: Result<UsageSnapshot, Error>) in
                DispatchQueue.main.async { completion(result) }
            }

            let token: String
            do { token = try cachedAccessToken() } catch { return finish(.failure(error)) }

            var request = URLRequest(url: endpoint, timeoutInterval: 15)
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")

            URLSession.shared.dataTask(with: request) { data, response, error in
                if let error { return finish(.failure(error)) }
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                // 401: Claude Code token'ı yenilemiş, elimizdeki eskidi. Bir dahaki
                // denemede Anahtar Zinciri'nden tazesini okuruz.
                if status == 401 { tokenQueue.sync { cachedToken = nil } }
                guard status == 200, let data else { return finish(.failure(ClientError.http(status))) }
                do {
                    finish(.success(try parse(data)))
                } catch {
                    finish(.failure(ClientError.badResponse))
                }
            }.resume()
        }
    }

    /// Token bellekte tutulur: Anahtar Zinciri her okunuşta izin sorabileceği için
    /// sadece token yokken, süresi dolmuşken ya da 401 aldıktan sonra okunur.
    /// (fetch arka planda çalıştığı için erişim tek bir seri kuyruktan.)
    private static let tokenQueue = DispatchQueue(label: "limitbar.token")
    private static var cachedToken: (value: String, expiresAt: Date)?

    private static func cachedAccessToken() throws -> String {
        try tokenQueue.sync {
            if let cached = cachedToken, cached.expiresAt > Date() { return cached.value }
            cachedToken = nil
            let fresh = try readAccessToken()
            cachedToken = fresh
            return fresh.value
        }
    }

    /// Anahtar Zinciri'ndeki JSON: {"claudeAiOauth": {"accessToken": ..., "expiresAt": <ms>, ...}}
    private static func readAccessToken() throws -> (value: String, expiresAt: Date) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { throw ClientError.noToken }

        struct Stored: Decodable {
            struct OAuth: Decodable { let accessToken: String; let expiresAt: Double }
            let claudeAiOauth: OAuth
        }
        guard let oauth = try? JSONDecoder().decode(Stored.self, from: data).claudeAiOauth else {
            throw ClientError.noToken
        }
        // expiresAt milisaniye cinsinden.
        let expiresAt = Date(timeIntervalSince1970: oauth.expiresAt / 1000)
        guard expiresAt > Date() else { throw ClientError.tokenExpired }
        return (oauth.accessToken, expiresAt)
    }

    /// Cevabın bize lazım olan kısmı:
    /// {"five_hour": {"utilization": 78.0, "utilization_precise": 77.3, "resets_at": "2026-...+00:00"},
    ///  "seven_day": {...}}
    private static func parse(_ data: Data) throws -> UsageSnapshot {
        struct Window: Decodable {
            let utilization: Double?
            let utilizationPrecise: Double?
            let resetsAt: String?
        }
        struct Response: Decodable {
            let fiveHour: Window?
            let sevenDay: Window?
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(Response.self, from: data)

        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        func convert(_ window: Window?) -> UsageWindow? {
            guard let window else { return nil }
            let reset = window.resetsAt.flatMap { isoFormatter.date(from: $0) }
            return UsageWindow(usedPercentage: window.utilizationPrecise ?? window.utilization,
                               resetsAt: reset?.timeIntervalSince1970)
        }
        return UsageSnapshot(fiveHour: convert(response.fiveHour),
                             sevenDay: convert(response.sevenDay),
                             updatedAt: Date().timeIntervalSince1970)
    }
}
