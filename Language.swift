import Foundation

/// Idioma de destino. `id` es el código que usa Google Translate; `deepL` el de DeepL.
struct Language: Identifiable, Hashable {
    let id: String
    let name: String
    let flag: String
    let deepL: String

    static let all: [Language] = [
        .init(id: "en", name: "English",   flag: "🇺🇸", deepL: "EN-US"),
        .init(id: "es", name: "Español",   flag: "🇲🇽", deepL: "ES"),
        .init(id: "fr", name: "Français",  flag: "🇫🇷", deepL: "FR"),
        .init(id: "de", name: "Deutsch",   flag: "🇩🇪", deepL: "DE"),
        .init(id: "it", name: "Italiano",  flag: "🇮🇹", deepL: "IT"),
        .init(id: "pt", name: "Português", flag: "🇧🇷", deepL: "PT-BR"),
        .init(id: "ja", name: "日本語",      flag: "🇯🇵", deepL: "JA"),
        .init(id: "ko", name: "한국어",      flag: "🇰🇷", deepL: "KO"),
        .init(id: "zh", name: "中文",        flag: "🇨🇳", deepL: "ZH"),
    ]

    static func byID(_ id: String) -> Language {
        all.first { $0.id == id } ?? all[0]
    }
}
