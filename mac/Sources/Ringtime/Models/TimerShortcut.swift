/// The global shortcuts of the first timers in the list, labeled as macOS shows them.
enum TimerShortcut {
    nonisolated static let count = 9

    static func exists(forIndex index: Int) -> Bool { index < count }

    static func restartKeys(forIndex index: Int, settings: ShortcutSettings = .shared) -> String {
        settings.restart.symbols + "\(index + 1)"
    }

    static func toggleKeys(forIndex index: Int, settings: ShortcutSettings = .shared) -> String {
        settings.toggle.symbols + "\(index + 1)"
    }
}
