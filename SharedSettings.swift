import Foundation

/// Ajustes compartidos entre la app contenedora y la extensión mediante App Group.
/// ⚠️ Cambia el identificador por el tuyo y actívalo en AMBOS targets
/// (Signing & Capabilities → + Capability → App Groups).
/// Si no activas el App Group, la extensión sigue funcionando con su propio
/// UserDefaults (solo se pierde la sincronización con la app contenedora).
enum SharedSettings {
    static let appGroupID = "group.com.tuempresa.translatekeyboard"
    private static let defaults = UserDefaults(suiteName: appGroupID) ?? .standard
    private static let languageKey = "targetLanguageID"

    static var targetLanguageID: String {
        get { defaults.string(forKey: languageKey) ?? "en" }
        set { defaults.set(newValue, forKey: languageKey) }
    }
}
