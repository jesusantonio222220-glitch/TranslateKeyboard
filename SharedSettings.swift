import Foundation

/// Ajustes compartidos entre la app contenedora y la extensión mediante App Group.
/// Si el App Group NO está activado en ambos targets (Signing & Capabilities),
/// se usa UserDefaults.standard y todo sigue funcionando sin crashear.
enum SharedSettings {
    static let appGroupID = "group.com.tuempresa.translatekeyboard"
    private static let languageKey = "targetLanguageID"

    private static let defaults: UserDefaults = {
        // Solo usa el suite si el contenedor del App Group realmente existe.
        if FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) != nil,
           let suite = UserDefaults(suiteName: appGroupID) {
            return suite
        }
        return .standard
    }()

    static var targetLanguageID: String {
        get { defaults.string(forKey: languageKey) ?? "en" }
        set { defaults.set(newValue, forKey: languageKey) }
    }
}
