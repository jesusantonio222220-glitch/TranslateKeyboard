import Foundation

/// ⚠️ NO subas esto a git (añádelo a .gitignore).
/// ⚠️ Una clave dentro del binario puede extraerse. Para producción usa un
/// backend/proxy propio (p. ej. Cloudflare Worker) que guarde la clave y limite el uso.
enum Secrets {
    static let googleAPIKey = "TU_API_KEY_DE_GOOGLE_CLOUD_TRANSLATION"
    static let deepLAuthKey = "TU_AUTH_KEY_DE_DEEPL"   // termina en ":fx" si es plan Free
}
