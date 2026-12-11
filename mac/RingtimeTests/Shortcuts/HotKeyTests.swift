import Foundation
import Carbon.HIToolbox
import Testing
@testable import Ringtime

@MainActor
struct HotKeyTests {
    @Test("Every shortcut gets its own id, and the id leads back to the same action and timer")
    func idsRoundTrip() {
        var seen: Set<UInt32> = []
        for timerIndex in 0..<TimerShortcut.count {
            for action in [HotKeyManager.Action.restart, .toggle] {
                let id = HotKeyManager.hotKeyID(for: action, timerIndex: timerIndex)
                #expect(seen.insert(id).inserted, "id \(id) is used twice")

                let decoded = HotKeyManager.decode(hotKeyID: id)
                #expect(decoded.action == action)
                #expect(decoded.timerIndex == timerIndex)
            }
        }
    }
}

@MainActor
struct MacOSShortcutsTests {
    private let shiftCommand = shiftKey | cmdKey
    private let controlCommand = controlKey | cmdKey

    private func taken(_ keyCode: Int, _ carbonModifiers: Int, in shortcuts: [MacOSShortcuts.Shortcut]) -> Bool {
        shortcuts.contains(MacOSShortcuts.Shortcut(keyCode: keyCode, carbonModifiers: carbonModifiers))
    }

    @Test("With factory settings, the screenshot shortcuts ⇧⌘3, ⇧⌘4 and ⇧⌘5 are taken")
    func factorySettings() {
        let shortcuts = MacOSShortcuts.enabled(from: [:])
        #expect(taken(kVK_ANSI_3, shiftCommand, in: shortcuts))
        #expect(taken(kVK_ANSI_4, shiftCommand, in: shortcuts))
        #expect(taken(kVK_ANSI_5, shiftCommand, in: shortcuts))
        #expect(!taken(kVK_ANSI_1, shiftCommand, in: shortcuts))
        #expect(!taken(kVK_ANSI_3, controlCommand, in: shortcuts))
    }

    @Test("A screenshot shortcut the user turned off is free")
    func turnedOff() {
        let shortcuts = MacOSShortcuts.enabled(from: [
            "28": ["enabled": false, "value": ["parameters": [51, kVK_ANSI_3, 1_179_648]]],
        ])
        #expect(!taken(kVK_ANSI_3, shiftCommand, in: shortcuts))
        #expect(taken(kVK_ANSI_4, shiftCommand, in: shortcuts))
    }

    @Test("A custom macOS shortcut is taken, ignoring extra flags such as the function key")
    func customShortcut() {
        let controlCommandFlags = (1 << 18) | (1 << 20)
        let functionKeyFlag = 1 << 23
        let shortcuts = MacOSShortcuts.enabled(from: [
            "999": ["enabled": true, "value": ["parameters": [50, kVK_ANSI_2, controlCommandFlags | functionKeyFlag]]],
        ])
        #expect(taken(kVK_ANSI_2, controlCommand, in: shortcuts))
    }

    @Test("Ignores entries that are off or malformed")
    func ignoresBadEntries() {
        let shortcuts = MacOSShortcuts.enabled(from: [
            "28": ["enabled": false], "30": ["enabled": false], "184": ["enabled": false],
            "500": ["enabled": false, "value": ["parameters": [49, kVK_ANSI_1, 1_179_648]]],
            "501": ["enabled": true, "value": ["parameters": [49]]],
            "502": ["enabled": true],
        ])
        #expect(shortcuts.isEmpty)
    }
}

/// Registers real global shortcuts, using combinations Ringtime's defaults never use.
/// Serialized, so one test's shortcuts never look "taken" to another.
@MainActor
@Suite(.serialized)
struct HotKeyRegistrationTests {
    private let restart = ShortcutModifiers.controlOptionCommand
    private let toggle = ShortcutModifiers.optionShiftCommand

    private func takenByOtherApps(_ problems: [ShortcutProblem]) -> [String] {
        problems.filter { $0.owner == .otherApp }.map(\.keys)
    }

    @Test("Shortcuts nobody else uses register without problems")
    func registersFreeShortcuts() {
        let manager = HotKeyManager()
        #expect(takenByOtherApps(manager.register(restart: restart, toggle: toggle)).isEmpty)
    }

    @Test("Shortcuts another app already holds are reported, for every timer and action")
    func reportsTakenShortcuts() {
        let holder = HotKeyManager()
        _ = holder.register(restart: restart, toggle: toggle)

        let problems = HotKeyManager().register(restart: restart, toggle: toggle)
        let taken = takenByOtherApps(problems)
        #expect(taken.count == TimerShortcut.count * 2)
        #expect(taken.contains("⌃⌥⌘1"))
        #expect(taken.contains("⌥⇧⌘9"))
        #expect(problems.first { $0.keys == "⌃⌥⌘3" }?.timerIndex == 2)
    }

    @Test("Releases its shortcuts when it goes away, so they can be taken again")
    func releasesOnDeinit() {
        var holder: HotKeyManager? = HotKeyManager()
        _ = holder?.register(restart: restart, toggle: toggle)
        holder = nil

        #expect(takenByOtherApps(HotKeyManager().register(restart: restart, toggle: toggle)).isEmpty)
    }

    @Test("Registering again replaces its own shortcuts instead of clashing with them")
    func reRegistering() {
        let manager = HotKeyManager()
        _ = manager.register(restart: restart, toggle: toggle)
        #expect(takenByOtherApps(manager.register(restart: restart, toggle: toggle)).isEmpty)
    }
}
