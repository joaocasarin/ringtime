import AppKit
import Carbon.HIToolbox
import Foundation
import Testing
@testable import Ringtime

@MainActor
struct EscapeEndsEditingTests {
    private func key(_ keyCode: Int, _ modifiers: NSEvent.ModifierFlags = []) -> NSEvent {
        NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0, windowNumber: 0,
            context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: UInt16(keyCode)
        )!
    }

    private let window = NSWindow(contentRect: .init(x: 0, y: 0, width: 200, height: 100), styleMask: .titled, backing: .buffered, defer: true)

    @Test("Esc ends edit mode while editing")
    func escapeWhileEditing() {
        #expect(EscapeEndsEditing.endsEditing(key(kVK_Escape), editMode: true, keyWindow: window))
        #expect(EscapeEndsEditing.endsEditing(key(kVK_Escape), editMode: true, keyWindow: nil))
    }

    @Test("Outside edit mode Esc is left alone")
    func notEditing() {
        #expect(!EscapeEndsEditing.endsEditing(key(kVK_Escape), editMode: false, keyWindow: window))
    }

    @Test("Other keys, and Esc with ⌘ ⌥ ⌃ or ⇧, are left alone", arguments: [
        NSEvent.ModifierFlags.command, .option, .control, .shift,
    ])
    func otherKeys(modifier: NSEvent.ModifierFlags) {
        #expect(!EscapeEndsEditing.endsEditing(key(kVK_Escape, modifier), editMode: true, keyWindow: window))
        #expect(!EscapeEndsEditing.endsEditing(key(kVK_Return), editMode: true, keyWindow: window))
    }

    @Test("Caps Lock doesn't stop Esc from working")
    func capsLock() {
        #expect(EscapeEndsEditing.endsEditing(key(kVK_Escape, .capsLock), editMode: true, keyWindow: window))
    }

    @Test("With the editor or another sheet open, Esc closes that first")
    func sheetOpen() {
        let sheet = TestWindow()
        let parent = TestWindow()
        parent.fakeSheet = sheet
        sheet.fakeSheetParent = parent

        #expect(!EscapeEndsEditing.endsEditing(key(kVK_Escape), editMode: true, keyWindow: parent))
        #expect(!EscapeEndsEditing.endsEditing(key(kVK_Escape), editMode: true, keyWindow: sheet))
    }

    @Test("With Ringtime in front, Esc ends edit mode, keeps the overlays where they were moved, and goes no further")
    func confirmsEdits() throws {
        let folder = TemporaryFolder()
        let storage = TimerStorage(folder: folder.url)
        storage.save([.sample()])
        let store = TimerStore(storage: storage, saveDelay: .seconds(60))
        let escape = EscapeEndsEditing(store: store, hotKeys: HotKeyManager())
        let id = store.timers[0].id

        store.editMode = true
        let moved = CGRect(x: 300, y: 400, width: 200, height: 60)
        store.setFrame(id, moved)

        #expect(escape.handle(key(kVK_Escape)) == nil)
        #expect(!store.editMode)
        #expect(try #require(store.timer(id)?.frame).rect == moved)
    }

    @Test("Other keys go on as usual, and so does Esc outside edit mode")
    func passesOtherKeysOn() {
        let folder = TemporaryFolder()
        let store = TimerStore(storage: TimerStorage(folder: folder.url), saveDelay: .seconds(60))
        let escape = EscapeEndsEditing(store: store, hotKeys: HotKeyManager())
        let escapeKey = key(kVK_Escape)
        let returnKey = key(kVK_Return)

        #expect(escape.handle(escapeKey) === escapeKey)
        store.editMode = true
        #expect(escape.handle(returnKey) === returnKey)
        #expect(store.editMode)
    }

    @Test("Esc is held globally only while editing with another app in front and no Ringtime menu open", arguments: [
        (true, false, false, true),
        (false, false, false, false),
        (true, true, false, false),
        (true, false, true, false),
    ])
    func globalShortcut(editMode: Bool, appIsActive: Bool, menuIsOpen: Bool, expected: Bool) {
        #expect(EscapeEndsEditing.needsGlobalShortcut(editMode: editMode, appIsActive: appIsActive, menuIsOpen: menuIsOpen) == expected)
    }
}

/// Sheets only attach to windows on screen, so this one just reports them, without showing anything.
private final class TestWindow: NSWindow {
    weak var fakeSheet: NSWindow?
    weak var fakeSheetParent: NSWindow?

    init() {
        super.init(contentRect: .init(x: 0, y: 0, width: 200, height: 100), styleMask: .titled, backing: .buffered, defer: true)
        isReleasedWhenClosed = false
    }

    override var attachedSheet: NSWindow? { fakeSheet }
    override var sheetParent: NSWindow? { fakeSheetParent }
}
