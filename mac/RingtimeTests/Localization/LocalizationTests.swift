import Foundation
import Testing
@testable import Ringtime

@MainActor
struct LanguageFileTests {
    @Test("Every shipped language has its file, named after its own code", arguments: AppLanguage.allCases)
    func loads(language: AppLanguage) throws {
        let file = try #require(LanguageFile.load(language))
        #expect(file.language.code == language.rawValue)
        #expect(!file.language.name.isEmpty)
    }

    @Test("Every language has exactly the texts the app asks for", arguments: AppLanguage.allCases)
    func hasEveryKey(language: AppLanguage) throws {
        let keys = Set(try #require(LanguageFile.load(language)).strings.keys)
        let expected = Set(L10n.allCases.map(\.rawValue))
        #expect(expected.subtracting(keys).isEmpty, "missing: \(expected.subtracting(keys).sorted())")
        #expect(keys.subtracting(expected).isEmpty, "unknown: \(keys.subtracting(expected).sorted())")
    }

    @Test("Translations keep the same {placeholders} as English")
    func placeholdersMatch() throws {
        let english = try #require(LanguageFile.load(.enUS)).strings
        for language in AppLanguage.allCases where language != .enUS {
            let translated = try #require(LanguageFile.load(language)).strings
            for (key, text) in english {
                #expect(placeholders(in: translated[key] ?? "") == placeholders(in: text), "\(language.rawValue): \(key)")
            }
        }
    }

    @Test("No text is left empty", arguments: AppLanguage.allCases)
    func noEmptyTexts(language: AppLanguage) throws {
        let strings = try #require(LanguageFile.load(language)).strings
        #expect(strings.filter { $0.value.trimmingCharacters(in: .whitespaces).isEmpty }.isEmpty)
    }

    private func placeholders(in text: String) -> Set<String> {
        Set(text.matches(of: /\{(\w+)\}/).map { String($0.output.1) })
    }
}

@MainActor
struct LocalizerTests {
    let preferences = InMemoryPreferences()

    private func makeLocalizer(_ language: AppLanguage) -> Localizer {
        preferences.set(language.rawValue, forKey: "language")
        return Localizer(defaults: preferences)
    }

    @Test("Uses the saved language")
    func savedLanguage() {
        #expect(makeLocalizer(.ptBR).text(.mainTitle) == "Temporizadores")
        #expect(makeLocalizer(.enUS).text(.mainTitle) == "Timers")
    }

    @Test("Fills in placeholders")
    func placeholders() {
        let localizer = makeLocalizer(.enUS)
        #expect(localizer.text(.zeroEarlySubtitle, ["seconds": "10"]) == "zero 10s early")
        #expect(localizer.text(.shortcutsFooter, ["restart": "⇧⌘", "toggle": "⌃⌘"]) == "⇧⌘1–9 restart · ⌃⌘1–9 on/off")
    }

    @Test("Leaves a placeholder visible when no value is given, instead of hiding the gap")
    func missingPlaceholder() {
        #expect(makeLocalizer(.enUS).text(.zeroEarlySubtitle) == "zero {seconds}s early")
    }

    @Test("Switching language changes the texts, saves the choice and tells the app once")
    func switchesLanguage() {
        let localizer = makeLocalizer(.enUS)
        var notifications = 0
        localizer.onLanguageChange.append { notifications += 1 }

        localizer.setLanguage(.ptBR)
        #expect(localizer.language == .ptBR)
        #expect(localizer.text(.quit) == "Sair")
        #expect(preferences.string(forKey: "language") == "pt-BR")
        #expect(preferences.values["AppleLanguages"] as? [String] == ["pt-BR"])
        #expect(notifications == 1)

        localizer.setLanguage(.ptBR)
        #expect(notifications == 1)
    }

    @Test("Names each language in that language")
    func languageNames() {
        let localizer = makeLocalizer(.enUS)
        #expect(localizer.name(of: .enUS) == "English (US)")
        #expect(localizer.name(of: .ptBR) == "Português (Brasil)")
    }
}

@MainActor
struct AppLanguageTests {
    @Test("Follows the Mac's first preferred language: Portuguese, otherwise English", arguments: [
        (["pt-BR", "en-US"], AppLanguage.ptBR),
        (["pt-PT"], .ptBR),
        (["en-BR", "pt-BR"], .enUS),
        (["es-ES"], .enUS),
        ([], .enUS),
    ])
    func systemDefault(preferred: [String], expected: AppLanguage) {
        #expect(AppLanguage.systemDefault(preferredLanguages: preferred) == expected)
    }
}
