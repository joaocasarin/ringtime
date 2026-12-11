import Foundation

/// Where small settings are saved. The app uses `UserDefaults`; tests keep them in memory,
/// so they never touch the real settings.
protocol PreferenceStore: AnyObject {
    func string(forKey key: String) -> String?
    func set(_ value: Any?, forKey key: String)
}

extension UserDefaults: PreferenceStore {}
