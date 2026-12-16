import AppKit
import SwiftUI
import Testing
@testable import Ringtime

/// Builds and draws each screen in the states users see, to catch views that crash or collapse.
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

    /// Lays the view out and draws it in a hosting view, as a window does, and returns its size.
    @discardableResult
    private func render(_ view: some View, store: TimerStore) throws -> CGSize {
        // Never started, so it reads no file; its storage is the test's folder anyway.
        let mirrors = MirrorManager(store: store, storage: MirrorStorage(folder: folder.url))
        let host = NSHostingView(rootView: view.environment(store).environment(mirrors))
        host.frame.size = host.fittingSize
        host.layoutSubtreeIfNeeded()
        let bitmap = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: bitmap)
        #expect(host.bounds.width > 0 && host.bounds.height > 0)
        return host.bounds.size
    }

    @Test("Main window, with timers in every state")
    func mainWindow() throws {
        #expect(try render(MainView(), store: makeStore()).width == 460)
    }

    @Test("Main window with no timers yet")
    func emptyMainWindow() throws {
        let store = TimerStore(storage: TimerStorage(folder: folder.url), saveDelay: .seconds(60))
        try render(MainView(), store: store)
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

        try render(MainView(), store: store)
    }

    @Test("Editor, for a new timer and for an existing one", arguments: [true, false])
    func editor(isNew: Bool) throws {
        #expect(try render(TimerEditorView(draft: .sample(), isNew: isNew), store: makeStore()).width == 420)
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

        try render(SettingsView(), store: makeStore())
    }

    @Test("Mirrors tab with no mirrors yet")
    func emptyMirrorList() throws {
        try render(MirrorList().frame(width: 460, height: 300), store: makeStore())
    }

    @Test(
        "Mirror row, connected or waiting, in and out of edit mode",
        arguments: [(true, false), (false, false), (true, true), (false, true)]
    )
    func mirrorRow(isConnected: Bool, editMode: Bool) throws {
        let store = makeStore()
        store.editMode = editMode
        let mirror = MirrorItem(
            program: "com.example.game",
            title: "Game - Knight",
            area: MirrorArea(x: 10, y: 20, width: 32, height: 32),
            frame: OverlayFrame(CGRect(x: 0, y: 0, width: 64, height: 64)),
            onlyWithSourceInFront: true
        )
        try render(MirrorRow(mirror: mirror, index: 0, isConnected: isConnected).frame(width: 436), store: store)
    }

    @Test("Menu bar menu")
    func menuBar() throws {
        try render(VStack { MenuBarView() }, store: makeStore())
    }

    @Test("Overlay, for each timer, in and out of edit mode", arguments: [false, true])
    func overlay(editMode: Bool) throws {
        let store = makeStore()
        store.editMode = editMode
        for timer in store.timers {
            let size = try render(OverlayView(timerID: timer.id).frame(width: 170, height: 78), store: store)
            #expect(size == CGSize(width: 170, height: 78))
        }
    }

    @Test("Overlay shortcut strip, wide, narrow and without a shortcut", arguments: [
        (CGFloat(200), 0), (70, 0), (200, 12),
    ])
    func shortcutStrip(width: CGFloat, timerIndex: Int) throws {
        try render(ShortcutStrip(timerIndex: timerIndex).frame(width: width, height: 22), store: makeStore())
    }

    @Test("Editor controls: icon grid, duration fields and sound picker")
    func editorControls() throws {
        let store = makeStore()
        try render(IconPicker(selection: .constant(TimerIcon.choices[3])), store: store)
        try render(DurationField(duration: .constant(10 * 60 + 15)), store: store)
        try render(SoundPicker(selection: .constant(TimerSound.choices[0])), store: store)
    }

    @Test("Warning bar")
    func noticeBar() throws {
        let bar = NoticeBar(icon: "bell.slash.fill", message: "Message", buttonTitle: "Fix…", action: {})
        try render(bar.frame(width: 460), store: makeStore())
    }
}
