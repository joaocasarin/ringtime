import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = TimerStore()
    private(set) lazy var mirrors = MirrorManager(store: store)
    private var overlays: OverlayManager?
    private let notifications = NotificationManager()
    private let hotKeys = HotKeyManager()
    private var escapeEndsEditing: EscapeEndsEditing?
    private var appNapPrevention: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Unit tests run inside the app; they need none of the overlays, alerts or global shortcuts.
        guard !isRunningTests else { return }
        notifications.setup(store: store)
        connectStore()
        registerHotKeys()
        relaunchOnLanguageChange()
        observeAppAndWindowEvents()
        preventAppNap()
    }

    private var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationWillTerminate(_ notification: Notification) {
        guard !isRunningTests else { return }
        store.saveNow()
        mirrors.saveNow()
    }

    private func connectStore() {
        let overlays = OverlayManager(store: store)
        self.overlays = overlays
        let escapeEndsEditing = EscapeEndsEditing(store: store, hotKeys: hotKeys)
        self.escapeEndsEditing = escapeEndsEditing
        let mirrors = mirrors
        store.onChange = { [weak overlays, weak escapeEndsEditing, weak mirrors] in
            overlays?.sync()
            mirrors?.sync()
            escapeEndsEditing?.update()
        }
        store.onTimeUp = { [weak self] timer in
            SoundPlayer.play(timer.sound)
            self?.notifications.notifyTimeUp(timer)
        }
        store.onAlertDismissed = { [weak self] timerID in
            self?.notifications.dismissNotification(of: timerID)
        }
        overlays.sync()
        mirrors.start()
        escapeEndsEditing.start()
    }

    private func registerHotKeys() {
        hotKeys.start { [weak self] action in
            switch action {
            case .restart(let timerIndex): self?.store.restart(index: timerIndex)
            case .toggle(let timerIndex): self?.store.toggle(index: timerIndex)
            case .endEditing: self?.store.editMode = false
            }
        }
        ShortcutSettings.shared.onChange = { [weak self] in self?.applyShortcuts() }
        applyShortcuts()
    }

    private func applyShortcuts() {
        let settings = ShortcutSettings.shared
        settings.problems = hotKeys.register(restart: settings.restart, toggle: settings.toggle)
    }

    private func relaunchOnLanguageChange() {
        Localizer.shared.onLanguageChange.append { [weak self] in
            self?.notifications.registerActions()
            DispatchQueue.main.async { Relaunch.now() }
        }
    }

    private func observeAppAndWindowEvents() {
        // The user may have just changed notifications or keyboard shortcuts in System Settings.
        NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.notifications.refreshStatus()
                self?.applyShortcuts()
            }
        }

        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification, object: nil, queue: .main
        ) { [weak self] note in
            guard let window = note.object as? NSWindow else { return }
            MainActor.assumeIsolated {
                // Menus and overlays post this too; only Ringtime's own windows matter.
                guard window.isAppWindow else { return }
                self?.windowWillClose(window)
            }
        }
    }

    /// Keeps macOS from slowing the countdown down while Ringtime is in the background.
    private func preventAppNap() {
        appNapPrevention = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep,
            reason: "Timers running"
        )
    }

    /// Closing the last window sends Ringtime to the menu bar: it leaves the Dock and edit mode.
    private func windowWillClose(_ closingWindow: NSWindow) {
        DispatchQueue.main.async { [weak self] in
            let anotherWindowIsOpen = NSApp.windows.contains {
                $0 !== closingWindow && $0.isVisible && $0.isAppWindow
            }
            guard !anotherWindowIsOpen else { return }
            self?.store.editMode = false
            NSApp.setActivationPolicy(.accessory)
        }
    }
}
