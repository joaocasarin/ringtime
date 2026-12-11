import AppKit
import Carbon.HIToolbox

/// Esc ends edit mode, keeping the overlays where they were moved. The overlays never take key
/// presses, so with another app in front Esc is a global shortcut, held only while editing.
/// With Ringtime in front or one of its menus open, Esc reaches Ringtime directly, and still
/// closes the menu, the editor or any other sheet first.
@MainActor
final class EscapeEndsEditing {
    private let store: TimerStore
    private let hotKeys: HotKeyManager
    private var keyMonitor: Any?
    private var observers: [NSObjectProtocol] = []
    private var openMenus = 0

    init(store: TimerStore, hotKeys: HotKeyManager) {
        self.store = store
        self.hotKeys = hotKeys
    }

    isolated deinit {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        observers.forEach { NotificationCenter.default.removeObserver($0) }
    }

    func start() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handle(event) ?? event
        }
        observe(NSApplication.didBecomeActiveNotification) { _ in }
        observe(NSApplication.didResignActiveNotification) { _ in }
        observe(NSMenu.didBeginTrackingNotification) { $0.openMenus += 1 }
        observe(NSMenu.didEndTrackingNotification) { $0.openMenus = max(0, $0.openMenus - 1) }
        update()
    }

    /// Call whenever edit mode may have changed.
    func update() {
        let useGlobalShortcut = Self.needsGlobalShortcut(
            editMode: store.editMode, appIsActive: NSApp.isActive, menuIsOpen: openMenus > 0
        )
        hotKeys.setEscapeEndsEditing(useGlobalShortcut)
    }

    /// A key press while Ringtime is in front: Esc ends edit mode and goes no further, other keys go on as usual.
    func handle(_ event: NSEvent) -> NSEvent? {
        guard Self.endsEditing(event, editMode: store.editMode, keyWindow: NSApp.keyWindow) else { return event }
        store.editMode = false
        return nil
    }

    static func needsGlobalShortcut(editMode: Bool, appIsActive: Bool, menuIsOpen: Bool) -> Bool {
        editMode && !appIsActive && !menuIsOpen
    }

    /// A plain Esc, while editing, that no sheet or modal window of Ringtime is waiting for.
    static func endsEditing(_ event: NSEvent, editMode: Bool, keyWindow: NSWindow?) -> Bool {
        let modifiers = event.modifierFlags.intersection([.shift, .control, .option, .command])
        return editMode
            && event.keyCode == UInt16(kVK_Escape)
            && modifiers.isEmpty
            && keyWindow?.attachedSheet == nil
            && keyWindow?.sheetParent == nil
            && NSApp.modalWindow == nil
    }

    private func observe(_ name: Notification.Name, _ change: @escaping @MainActor @Sendable (EscapeEndsEditing) -> Void) {
        observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                change(self)
                self.update()
            }
        })
    }
}
