import Foundation

/// Languages Ringtime ships with. The raw value is the file name in `Resources/Localization/`.
enum AppLanguage: String, CaseIterable, Identifiable {
    case enUS = "en-US"
    case ptBR = "pt-BR"

    var id: String { rawValue }

    /// Used until the user picks a language in Settings: Portuguese if the Mac prefers it, otherwise English.
    static func systemDefault(preferredLanguages: [String] = Locale.preferredLanguages) -> AppLanguage {
        preferredLanguages.first?.hasPrefix("pt") == true ? .ptBR : .enUS
    }
}
