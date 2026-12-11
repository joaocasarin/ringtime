import AppKit
import SwiftUI
import Testing
@testable import Ringtime

/// Draws each screen in the states users see, to catch views that crash or collapse while building.
@MainActor
struct ViewRenderingTests {
    let folder = TemporaryFolder()

    /// A store with a stopped, a running and a time's-up timer.
    private func makeStore() -> TimerStore {
        let storage = TimerStorage(folder: folder.url)
        storage.save([
            .sample(name: "Stopped"),
            .sample(name: "Running", fireDate: .now.addingTimeInterval(300)),
            .sample(name: "Time's up", warnBefore: 0, fireDate: .now.addingTimeInterval(-5)),
        ])
        let store = TimerStore(storage: storage, saveDelay: .seconds(60))
        store.tick()
        return store
    }

    private func render(_ view: some View, store: TimerStore) throws -> NSImage {
        let renderer = ImageRenderer(content: view.environment(store))
        let image = try #require(renderer.nsImage)
        #expect(image.size.width > 0 && image.size.height > 0)
        return image
    }

    @Test("Main window, with timers in every state")
    func mainWindow() throws {
        let image = try render(MainView(), store: makeStore())
        #expect(image.size.width == 460)
    }

    @Test("Main window with no timers yet")
    func emptyMainWindow() throws {
        let store = TimerStore(storage: TimerStorage(folder: folder.url), saveDelay: .seconds(60))
        _ = try render(MainView(), store: store)
    }

    @Test("Main window in edit mode, with both warnings showing")
    func mainWindowWithWarnings() throws {
        let store = makeStore()
        store.editMode = true
        store.notificationsBlocked = true
        let shortcuts = ShortcutSettings.shared
        let realProblems = shortcuts.problems
        shortcuts.problems = [ShortcutProblem(keys: "⇧⌘3", timerIndex: 2, owner: .macOS)]
        defer { shortcuts.problems = realProblems }

        _ = try render(MainView(), store: store)
    }

    @Test("Editor, for a new timer and for an existing one", arguments: [true, false])
    func editor(isNew: Bool) throws {
        let image = try render(TimerEditorView(draft: .sample(), isNew: isNew), store: makeStore())
        #expect(image.size.width == 420)
    }

    @Test("Settings, including the shortcut problem list")
    func settings() throws {
        let shortcuts = ShortcutSettings.shared
        let realProblems = shortcuts.problems
        shortcuts.problems = [
            ShortcutProblem(keys: "⇧⌘1", timerIndex: 0, owner: .macOS),
            ShortcutProblem(keys: "⌃⌘2", timerIndex: 1, owner: .otherApp),
        ]
        defer { shortcuts.problems = realProblems }

        _ = try render(SettingsView(), store: makeStore())
    }

    @Test("Menu bar menu")
    func menuBar() throws {
        _ = try render(VStack { MenuBarView() }, store: makeStore())
    }

    @Test("Overlay, for each timer, in and out of edit mode", arguments: [false, true])
    func overlay(editMode: Bool) throws {
        let store = makeStore()
        store.editMode = editMode
        for timer in store.timers {
            let image = try render(OverlayView(timerID: timer.id).frame(width: 170, height: 78), store: store)
            #expect(image.size == CGSize(width: 170, height: 78))
        }
    }

    @Test("Overlay shortcut strip, wide, narrow and without a shortcut", arguments: [
        (CGFloat(200), 0), (70, 0), (200, 12),
    ])
    func shortcutStrip(width: CGFloat, timerIndex: Int) throws {
        _ = try render(ShortcutStrip(timerIndex: timerIndex).frame(width: width, height: 22), store: makeStore())
    }

    @Test("Editor controls: icon grid, duration fields and sound picker")
    func editorControls() throws {
        let store = makeStore()
        _ = try render(IconPicker(selection: .constant(TimerIcon.choices[3])), store: store)
        _ = try render(DurationField(duration: .constant(10 * 60 + 15)), store: store)
        _ = try render(SoundPicker(selection: .constant(TimerSound.choices[0])), store: store)
    }

    @Test("Warning bar")
    func noticeBar() throws {
        let bar = NoticeBar(icon: "bell.slash.fill", message: "Message", buttonTitle: "Fix…", action: {})
        _ = try render(bar.frame(width: 460), store: makeStore())
    }
}
