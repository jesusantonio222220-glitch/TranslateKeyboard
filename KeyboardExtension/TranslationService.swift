import Foundation

// MARK: - Protocolo (permite cambiar de proveedor sin tocar la UI)

protocol TranslationProvider {
    func translate(_ text: String, to target: Language) async throws -> String
}

enum TranslationError: LocalizedError {
    case missingKey, http(Int), emptyResponse

    var errorDescription: String? {
        switch self {
        case .missingKey:      return "Falta la API key"
        case .http(let code):  return "Error del servidor (\(code))"
        case .emptyResponse:   return "Respuesta vacía"
        }
    }
}

/// URLSession efímera y ligera: sin caché en disco, timeout corto (cuida la memoria).
private let translationSession: URLSession = {
    let config = URLSessionConfiguration.ephemeral
    config.timeoutIntervalForRequest = 6
    config.waitsForConnectivity = false
    config.urlCache = nil
    return URLSession(configuration: config)
}()

// MARK: - Google Cloud Translation (v2, Basic)

struct GoogleTranslateProvider: TranslationProvider {
    private struct Body: Encodable { let q: [String]; let target: String; let format = "text" }
    private struct Response: Decodable {
        struct Payload: Decodable {
            struct Item: Decodable { let translatedText: String }
            let translations: [Item]
        }
        let data: Payload
    }

    func translate(_ text: String, to target: Language) async throws -> String {
        guard !Secrets.googleAPIKey.hasPrefix("TU_") else { throw TranslationError.missingKey }

        var components = URLComponents(string: "https://translation.googleapis.com/language/translate/v2")!
        components.queryItems = [URLQueryItem(name: "key", value: Secrets.googleAPIKey)]

        var request = URLRequest(url: components.url!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(Body(q: [text], target: target.id))

        let (data, response) = try await translationSession.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw TranslationError.http(status) }

        guard let result = try JSONDecoder().decode(Response.self, from: data).data.translations.first?.translatedText
        else { throw TranslationError.emptyResponse }
        return result.htmlUnescaped
    }
}

// MARK: - DeepL (API Free: api-free.deepl.com · Pro: api.deepl.com)

struct DeepLProvider: TranslationProvider {
    private struct Body: Encodable { let text: [String]; let target_lang: String }
    private struct Response: Decodable {
        struct Item: Decodable { let text: String }
        let translations: [Item]
    }

    func translate(_ text: String, to target: Language) async throws -> String {
        guard !Secrets.deepLAuthKey.hasPrefix("TU_") else { throw TranslationError.missingKey }

        var request = URLRequest(url: URL(string: "https://api-free.deepl.com/v2/translate")!)
        request.httpMethod = "POST"
        request.setValue("DeepL-Auth-Key \(Secrets.deepLAuthKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(Body(text: [text], target_lang: target.deepL))

        let (data, response) = try await translationSession.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw TranslationError.http(status) }

        guard let result = try JSONDecoder().decode(Response.self, from: data).translations.first?.text
        else { throw TranslationError.emptyResponse }
        return result
    }
}

// MARK: - Servicio con caché (NSCache se vacía sola bajo presión de memoria)

final class TranslationService {
    static let shared = TranslationService(provider: MyMemoryProvider()) // ← o DeepLProvider()

    private let provider: TranslationProvider
    private let cache = NSCache<NSString, NSString>()

    init(provider: TranslationProvider) {
        self.provider = provider
        cache.countLimit = 100
    }

    func translate(_ text: String, to target: Language) async throws -> String {
        let key = "\(target.id)|\(text)" as NSString
        if let hit = cache.object(forKey: key) { return hit as String }
        let result = try await provider.translate(text, to: target)
        cache.setObject(result as NSString, forKey: key)
        return result
    }

    func clearCache() { cache.removeAllObjects() }
}

private extension String {
    /// Google a veces devuelve entidades HTML (&#39;) aunque se pida format=text.
    var htmlUnescaped: String {
        self.replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
    }
}

// MARK: - MyMemory (sin API key, gratuito)

struct MyMemoryProvider: TranslationProvider {
    func translate(_ text: String, to target: Language) async throws -> String {
        let source = "es"
        let langpair = "\(source)|\(target.id)"

        var components = URLComponents(string: "https://api.mymemory.translated.net/get")!
        components.queryItems = [
            URLQueryItem(name: "q", value: text),
            URLQueryItem(name: "langpair", value: langpair)
        ]

        var request = URLRequest(url: components.url!)
        request.httpMethod = "GET"

        let (data, response) = try await translationSession.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw TranslationError.http(status) }

        struct Resp: Decodable {
            struct RD: Decodable { let translatedText: String }
            let responseData: RD
        }
        let decoded = try JSONDecoder().decode(Resp.self, from: data)
        let result = decoded.responseData.translatedText
        if result.isEmpty { throw TranslationError.emptyResponse }
        return result
    }
}
