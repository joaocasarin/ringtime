import Foundation
import Testing
@testable import Ringtime

@MainActor
struct ShortcutSettingsTests {
    let preferences = InMemoryPreferences()

    private func makeSettings() -> ShortcutSettings {
        ShortcutSettings(defaults: preferences)
    }

    @Test("Starts with ⇧⌘ to restart and ⌃⌘ for on/off")
    func defaults() {
        let settings = makeSettings()
        #expect(settings.restart == .shiftCommand)
        #expect(settings.toggle == .controlCommand)
    }

    @Test("Remembers the choices across launches")
    func persists() {
        let settings = makeSettings()
        settings.setRestart(.optionCommand)
        settings.setToggle(.controlOption)

        let reopened = makeSettings()
        #expect(reopened.restart == .optionCommand)
        #expect(reopened.toggle == .controlOption)
    }

    @Test("Picking the other action's keys swaps the two")
    func swaps() {
        let settings = makeSettings()

        settings.setRestart(.controlCommand)
        #expect(settings.restart == .controlCommand)
        #expect(settings.toggle == .shiftCommand)

        settings.setToggle(.controlCommand)
        #expect(settings.restart == .shiftCommand)
        #expect(settings.toggle == .controlCommand)
    }

    @Test("Notifies only on a real change")
    func notifiesOnChange() {
        let settings = makeSettings()
        var changes = 0
        settings.onChange = { changes += 1 }

        settings.setRestart(.shiftCommand)
        settings.setToggle(.controlCommand)
        #expect(changes == 0)

        settings.setRestart(.optionCommand)
        #expect(changes == 1)
    }

    @Test("Repairs saved preferences where both actions use the same keys")
    func repairsClash() {
        preferences.set("optionCommand", forKey: "restartShortcutModifiers")
        preferences.set("optionCommand", forKey: "toggleShortcutModifiers")
        let settings = makeSettings()
        #expect(settings.restart == .optionCommand)
        #expect(settings.toggle != settings.restart)
    }

    @Test("Ignores unknown saved values")
    func ignoresUnknownValues() {
        preferences.set("hyperKey", forKey: "restartShortcutModifiers")
        #expect(makeSettings().restart == .shiftCommand)
    }

    @Test("Only reports problems for timers that exist")
    func problemsForExistingTimers() {
        let settings = makeSettings()
        settings.problems = [
            ShortcutProblem(keys: "⇧⌘3", timerIndex: 2, owner: .macOS),
            ShortcutProblem(keys: "⇧⌘5", timerIndex: 4, owner: .macOS),
            ShortcutProblem(keys: "⌃⌘1", timerIndex: 0, owner: .otherApp),
        ]
        #expect(settings.problems(timerCount: 0).isEmpty)
        #expect(settings.problems(timerCount: 1).map(\.keys) == ["⌃⌘1"])
        #expect(settings.problems(timerCount: 3).map(\.keys) == ["⇧⌘3", "⌃⌘1"])
        #expect(settings.problems(timerCount: 9).count == 3)
    }

    @Test("Shortcut labels follow the chosen keys and the timer's position")
    func labels() {
        let settings = makeSettings()
        #expect(TimerShortcut.restartKeys(forIndex: 0, settings: settings) == "⇧⌘1")
        #expect(TimerShortcut.toggleKeys(forIndex: 8, settings: settings) == "⌃⌘9")

        settings.setRestart(.controlOptionCommand)
        #expect(TimerShortcut.restartKeys(forIndex: 2, settings: settings) == "⌃⌥⌘3")
    }

    @Test("Only the first nine timers have shortcuts")
    func shortcutCount() {
        #expect(TimerShortcut.exists(forIndex: 0))
        #expect(TimerShortcut.exists(forIndex: 8))
        #expect(!TimerShortcut.exists(forIndex: 9))
    }
}
