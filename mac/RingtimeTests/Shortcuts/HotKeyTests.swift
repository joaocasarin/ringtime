import AppKit
import Foundation
import Carbon.HIToolbox
import Testing
@testable import Ringtime

@MainActor
struct HotKeyTests {
    private var allActions: [HotKeyManager.Action] {
        (0..<TimerShortcut.count).flatMap { [.restart(timerIndex: $0), .toggle(timerIndex: $0)] } + [.endEditing]
    }

    @Test("Every shortcut gets its own id, and the id leads back to the same action and timer")
    func idsRoundTrip() {
        var seen: Set<UInt32> = []
        for action in allActions {
            let id = HotKeyManager.hotKeyID(for: action)
            #expect(seen.insert(id).inserted, "id \(id) is used twice")
            #expect(HotKeyManager.action(forHotKeyID: id) == action)
        }
    }

    @Test("Ids no shortcut uses lead to no action", arguments: [UInt32(0), 10, 100, 110, 199, 201, 9_999])
    func unknownIDs(id: UInt32) {
        #expect(HotKeyManager.action(forHotKeyID: id) == nil)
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

/// Holds the real Esc key for a moment, as edit mode does.
@MainActor
@Suite(.serialized)
struct EscapeHotKeyTests {
    @Test("Holds Esc only while asked, and lets it go again")
    func holdsAndReleases() {
        let manager = HotKeyManager()
        #expect(manager.setEscapeEndsEditing(true))
        #expect(!HotKeyManager().setEscapeEndsEditing(true), "Esc is taken while edit mode holds it")

        #expect(manager.setEscapeEndsEditing(false))
        let other = HotKeyManager()
        #expect(other.setEscapeEndsEditing(true), "Esc is free again for everyone")
        other.setEscapeEndsEditing(false)
    }

    @Test("Asking twice holds Esc once, so one release frees it")
    func idempotent() {
        let manager = HotKeyManager()
        #expect(manager.setEscapeEndsEditing(true))
        #expect(manager.setEscapeEndsEditing(true))
        manager.setEscapeEndsEditing(false)

        let other = HotKeyManager()
        #expect(other.setEscapeEndsEditing(true))
        other.setEscapeEndsEditing(false)
    }

    @Test("Releases Esc when it goes away")
    func releasesOnDeinit() {
        var holder: HotKeyManager? = HotKeyManager()
        holder?.setEscapeEndsEditing(true)
        holder = nil

        let other = HotKeyManager()
        #expect(other.setEscapeEndsEditing(true))
        other.setEscapeEndsEditing(false)
    }

    @Test("Holding Esc leaves the timer shortcuts alone, and the other way round")
    func independentOfTimerShortcuts() {
        let manager = HotKeyManager()
        manager.setEscapeEndsEditing(true)
        _ = manager.register(restart: .controlOptionCommand, toggle: .optionShiftCommand)
        #expect(!HotKeyManager().setEscapeEndsEditing(true), "re-registering timer shortcuts keeps Esc")
        manager.setEscapeEndsEditing(false)
    }

    @Test("Edit mode holds Esc only while another app is in front, and lets it go when editing ends")
    func followsEditMode() {
        let folder = TemporaryFolder()
        let store = TimerStore(storage: TimerStorage(folder: folder.url), saveDelay: .seconds(60))
        let hotKeys = HotKeyManager()
        let escape = EscapeEndsEditing(store: store, hotKeys: hotKeys)
        escape.start()
        #expect(escapeIsFree(), "not editing yet")

        store.editMode = true
        escape.update()
        #expect(escapeIsFree() == NSApp.isActive, "held unless Ringtime itself is in front")

        store.editMode = false
        escape.update()
        #expect(escapeIsFree())
    }

    @Test("While a Ringtime menu is open, Esc is left to close it")
    func letsMenusCloseFirst() {
        let folder = TemporaryFolder()
        let store = TimerStore(storage: TimerStorage(folder: folder.url), saveDelay: .seconds(60))
        let escape = EscapeEndsEditing(store: store, hotKeys: HotKeyManager())
        escape.start()
        store.editMode = true
        escape.update()
        let heldWhileEditing = !escapeIsFree()

        NotificationCenter.default.post(name: NSMenu.didBeginTrackingNotification, object: NSMenu())
        #expect(escapeIsFree())

        NotificationCenter.default.post(name: NSMenu.didEndTrackingNotification, object: NSMenu())
        #expect(!escapeIsFree() == heldWhileEditing, "held again once the menu closes")

        store.editMode = false
        escape.update()
    }

    private func escapeIsFree() -> Bool {
        let probe = HotKeyManager()
        defer { probe.setEscapeEndsEditing(false) }
        return probe.setEscapeEndsEditing(true)
    }
}
