import Foundation
import Observation

/// Which modifiers restart a timer and turn it on/off, and which of the resulting shortcuts can't work.
@MainActor
@Observable
final class ShortcutSettings {
    static let shared = ShortcutSettings(defaults: UserDefaults.standard)

    private static let restartDefaultsKey = "restartShortcutModifiers"
    private static let toggleDefaultsKey = "toggleShortcutModifiers"

    private(set) var restart: ShortcutModifiers
    private(set) var toggle: ShortcutModifiers
    /// Set by the app after registering the shortcuts.
    var problems: [ShortcutProblem] = []

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: PreferenceStore

    init(defaults: PreferenceStore) {
        self.defaults = defaults
        restart = defaults.string(forKey: Self.restartDefaultsKey).flatMap(ShortcutModifiers.init(rawValue:)) ?? .shiftCommand
        toggle = defaults.string(forKey: Self.toggleDefaultsKey).flatMap(ShortcutModifiers.init(rawValue:)) ?? .controlCommand
        if restart == toggle { toggle = restart == .controlCommand ? .shiftCommand : .controlCommand }
    }

    /// Picking the other action's modifiers swaps the two, so they never clash.
    func setRestart(_ modifiers: ShortcutModifiers) {
        guard modifiers != restart else { return }
        if modifiers == toggle { toggle = restart }
        restart = modifiers
        save()
    }

    func setToggle(_ modifiers: ShortcutModifiers) {
        guard modifiers != toggle else { return }
        if modifiers == restart { restart = toggle }
        toggle = modifiers
        save()
    }

    /// Problems that matter right now: only for timers that exist.
    func problems(timerCount: Int) -> [ShortcutProblem] {
        problems.filter { $0.timerIndex < timerCount }
    }

    private func save() {
        defaults.set(restart.rawValue, forKey: Self.restartDefaultsKey)
        defaults.set(toggle.rawValue, forKey: Self.toggleDefaultsKey)
        onChange?()
    }
}

/// A shortcut that won't reach Ringtime, because something else takes it first.
struct ShortcutProblem: Equatable {
    enum Owner { case macOS, otherApp }

    let keys: String
    let timerIndex: Int
    let owner: Owner
}
