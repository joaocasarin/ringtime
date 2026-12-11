import Foundation

/// The contents of `Resources/Localization/<language>.json`.
struct LanguageFile: Decodable {
    struct Language: Decodable {
        let code: String
        let name: String
    }

    let language: Language
    let strings: [String: String]

    static func load(_ language: AppLanguage) -> LanguageFile? {
        guard
            let url = Bundle.main.url(forResource: language.rawValue, withExtension: "json", subdirectory: "Localization"),
            let data = try? Data(contentsOf: url)
        else { return nil }
        return try? JSONDecoder().decode(LanguageFile.self, from: data)
    }
}
