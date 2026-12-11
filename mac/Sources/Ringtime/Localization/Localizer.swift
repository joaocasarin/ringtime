import Foundation
import Observation

/// Loads the selected language's JSON file and hands out its texts.
/// Views reading a text update as soon as the language changes.
@MainActor
@Observable
final class Localizer {
    static let shared = Localizer(defaults: UserDefaults.standard)

    private static let languageDefaultsKey = "language"

    private(set) var language: AppLanguage
    private var strings: [String: String] = [:]

    /// English texts, used for keys missing from the selected language.
    @ObservationIgnored private var fallbackStrings: [String: String] = [:]
    @ObservationIgnored private var languageNames: [AppLanguage: String] = [:]
    @ObservationIgnored var onLanguageChange: [() -> Void] = []
    @ObservationIgnored private let defaults: PreferenceStore

    init(defaults: PreferenceStore) {
        self.defaults = defaults
        let savedLanguage = defaults.string(forKey: Self.languageDefaultsKey)
            .flatMap(AppLanguage.init(rawValue:))
        language = savedLanguage ?? .systemDefault()

        for shippedLanguage in AppLanguage.allCases {
            guard let file = LanguageFile.load(shippedLanguage) else { continue }
            languageNames[shippedLanguage] = file.language.name
            if shippedLanguage == .enUS { fallbackStrings = file.strings }
        }
        strings = LanguageFile.load(language)?.strings ?? fallbackStrings
    }

    func setLanguage(_ newLanguage: AppLanguage) {
        guard newLanguage != language else { return }
        language = newLanguage
        strings = LanguageFile.load(newLanguage)?.strings ?? fallbackStrings
        defaults.set(newLanguage.rawValue, forKey: Self.languageDefaultsKey)
        // Menus drawn by macOS itself (Hide, Quit, Edit…) follow this from the next launch.
        defaults.set([newLanguage.rawValue], forKey: "AppleLanguages")
        onLanguageChange.forEach { $0() }
    }

    /// The language's name as written in its own file, e.g. "Português (Brasil)".
    func name(of language: AppLanguage) -> String {
        languageNames[language] ?? language.rawValue
    }

    func text(_ key: L10n, _ placeholders: [String: String] = [:]) -> String {
        var text = strings[key.rawValue] ?? fallbackStrings[key.rawValue] ?? key.rawValue
        for (name, value) in placeholders {
            text = text.replacingOccurrences(of: "{\(name)}", with: value)
        }
        return text
    }
}

/// The text for the current language: `tr(.mainTitle)`, `tr(.zeroEarlySubtitle, ["seconds": "10"])`.
@MainActor
func tr(_ key: L10n, _ placeholders: [String: String] = [:]) -> String {
    Localizer.shared.text(key, placeholders)
}
