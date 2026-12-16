import AppKit
import CoreGraphics
import IOSurface
import Observation
import OSLog

/// The mirrors on screen, saved in mirrors.json. They follow the timers' edit mode, so one toggle edits every
/// overlay. A mirror whose window closed waits for its app to open a window again and reconnects by itself.
@MainActor
@Observable
final class MirrorManager {
    private(set) var mirrors: [MirrorItem] = []
    /// The mirrors showing a live window; the others wait for their app.
    private(set) var connected: Set<UUID> = []
    /// True while mirrors can't capture for lack of the Screen Recording permission, so the main window says so.
    /// Ad hoc signed builds lose the permission with every update, while System Settings still shows it on.
    private(set) var needsScreenRecording = false

    @ObservationIgnored private let store: TimerStore
    @ObservationIgnored private let storage: MirrorStorage
    @ObservationIgnored private let saveDelay: Duration
    @ObservationIgnored private var sources: [UUID: Source] = [:]
    @ObservationIgnored private var panels: [UUID: MirrorPanel] = [:]
    @ObservationIgnored private var streams: [UUID: MirrorStream] = [:]
    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private var pendingSave: Task<Void, Never>?
    /// Logged once, not every second.
    @ObservationIgnored private var loggedNoPermission = false

    private struct Source {
        let windowID: CGWindowID
        let processID: pid_t
    }

    init(store: TimerStore, storage: MirrorStorage = .standard, saveDelay: Duration = .milliseconds(500)) {
        self.store = store
        self.storage = storage
        self.saveDelay = saveDelay
    }

    /// Loads the saved mirrors and starts watching for their windows. Not done in `init`, so the unit tests,
    /// which run inside the app, never read the real file.
    func start() {
        mirrors = storage.load().map { item in
            var item = item
            if !NSScreen.screens.contains(where: { $0.frame.intersects(item.frame.rect) }) {
                // Its screen is gone (a display was unplugged): it comes back on the main screen.
                item.frame = OverlayFrame(MirrorMetrics.centered(item.frame.rect.size, on: OverlayPlacement.mainScreen))
            }
            return item
        }
        for item in mirrors { makePanel(for: item) }
        reconnect()
        // Once a second is quick enough for a game that takes seconds to open, and cheap: while an app
        // isn't running there is nothing to look through.
        ticker = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.reconnect()
                self?.updateVisibility()
            }
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateVisibility() }
        }
    }

    // MARK: Actions

    /// Asks for screen recording the first time; picking an area needs it to read other apps' window titles,
    /// and mirroring needs it to capture.
    func add() async {
        guard ScreenRecording.isAllowed || ScreenRecording.ask() else {
            needsScreenRecording = true
            return
        }
        let appWindows = NSApp.windows.filter { $0.isVisible && $0.isAppWindow }
        // The main window steps aside, so the area behind it can be picked.
        for window in appWindows { window.orderOut(nil) }
        var source: SourceWindow?
        let area = await AreaPicker.pick { picked in
            source = SourceWindow.under(picked)
            return source != nil
        }
        for window in appWindows { window.makeKeyAndOrderFront(nil) }
        guard let area, let source else { return }

        let screen = NSScreen.screens.first { $0.frame.contains(CGPoint(x: area.midX, y: area.midY)) }
        let item = MirrorItem(
            program: source.program,
            title: source.title,
            area: source.area,
            frame: OverlayFrame(MirrorMetrics.startFrame(on: screen?.visibleFrame ?? OverlayPlacement.mainScreen, picked: area.size))
        )
        mirrors.append(item)
        makePanel(for: item)
        connect(item.id, to: Source(windowID: source.id, processID: source.processID))
        // Turned on so the new mirror can be dragged into place right away.
        store.editMode = true
        scheduleSave()
    }

    func remove(_ id: UUID) {
        disconnect(id)
        panels.removeValue(forKey: id)?.orderOut(nil)
        mirrors.removeAll { $0.id == id }
        scheduleSave()
    }

    func setOpacity(_ id: UUID, _ opacity: Double) {
        update(id) { $0.opacity = opacity.clamped(to: MirrorItem.opacityRange) }
    }

    func setOnlyWithSourceInFront(_ id: UUID, _ value: Bool) {
        update(id) { $0.onlyWithSourceInFront = value }
    }

    /// Follows the timers' edit mode; called whenever the timer store changes.
    func sync() {
        for item in mirrors { show(item) }
        updateVisibility()
    }

    /// Writes a pending change at once; the app calls it on quit so the last change isn't lost. With nothing
    /// pending it writes nothing, so someone who never made a mirror gets no mirrors.json.
    func saveNow() {
        guard pendingSave != nil else { return }
        pendingSave?.cancel()
        pendingSave = nil
        storage.save(mirrors)
    }

    // MARK: Panels

    private func makePanel(for item: MirrorItem) {
        let panel = MirrorPanel(frame: item.frame.rect, area: item.area.size)
        let id = item.id
        panel.onFrameChosen = { [weak self] frame in self?.update(id) { $0.frame = OverlayFrame(frame) } }
        panel.onOpacityStep = { [weak self] direction in
            guard let self, let item = self.item(id) else { return }
            self.setOpacity(id, MirrorMetrics.stepOpacity(item.opacity, wheelDirection: direction))
        }
        panel.onRemove = { [weak self] in self?.remove(id) }
        panels[id] = panel
        show(item)
        panel.orderFrontRegardless()
    }

    private func show(_ item: MirrorItem) {
        guard let panel = panels[item.id] else { return }
        panel.setEditing(store.editMode)
        panel.setOpacity(item.opacity)
        panel.setStripTitle(connected.contains(item.id)
            ? tr(.mirrorStripOpacity, ["percent": PercentFormat.string(item.opacity)])
            : tr(.mirrorStripWaiting, ["program": Self.appName(item.program)]))
        let windowFrame = panel.windowFrame(forMirrorFrame: item.frame.rect)
        if !panel.isBeingDragged, panel.frame != windowFrame {
            panel.setFrame(windowFrame, display: true)
        }
    }

    private func updateVisibility() {
        let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
        for item in mirrors {
            guard let panel = panels[item.id] else { continue }
            let shows = MirrorVisibility.shows(
                editMode: store.editMode,
                ringtimeInFront: NSApp.isActive,
                onlyWithSourceInFront: item.onlyWithSourceInFront,
                sourceInFront: item.onlyWithSourceInFront && isInFront(item.id, front: front)
            )
            if shows, !panel.isVisible {
                panel.orderFrontRegardless()
            } else if !shows, panel.isVisible {
                panel.orderOut(nil)
            }
        }
    }

    /// A minimized window keeps its app in front until another app is clicked, so the window is checked too.
    private func isInFront(_ id: UUID, front: pid_t?) -> Bool {
        guard let source = sources[id], source.processID == front else { return false }
        return SourceWindow.isOnScreen(source.windowID)
    }

    // MARK: Sources

    private func reconnect() {
        // Without the permission every capture would fail; the mirrors wait until it is given.
        let isAllowed = ScreenRecording.isAllowed
        // Shown for saved mirrors; with none, only once adding one was turned down.
        let needs = !isAllowed && (!mirrors.isEmpty || needsScreenRecording)
        // Checked every second, so the view is told only when it changes.
        if needs != needsScreenRecording { needsScreenRecording = needs }
        guard isAllowed else {
            if !mirrors.isEmpty, !loggedNoPermission {
                logger.notice("Mirror: waiting for the Screen Recording permission")
                loggedNoPermission = true
            }
            return
        }
        loggedNoPermission = false
        // Capture doesn't always report that its window closed, so a closed window is noticed here too.
        for (id, source) in sources where !SourceWindow.exists(source.windowID) {
            lost(id)
        }
        for item in mirrors where !connected.contains(item.id) {
            guard let found = SourceWindow.find(program: item.program, title: item.title) else { continue }
            connect(item.id, to: Source(windowID: found.id, processID: found.processID))
        }
    }

    private func connect(_ id: UUID, to source: Source) {
        guard let item = item(id), let panel = panels[id] else { return }
        disconnect(id)
        let stream = MirrorStream(
            onFrame: { [weak panel] surface in panel?.show(surface) },
            onStop: { [weak self] in self?.lost(id) }
        )
        streams[id] = stream
        sources[id] = source
        connected.insert(id)
        logger.notice("Mirror: connected to \(item.program, privacy: .public) window \(source.windowID)")
        stream.start(windowID: source.windowID, area: item.area, scale: panel.screen?.backingScaleFactor ?? 2)
        show(item)
        updateVisibility()
    }

    /// The window closed, or capture stopped: the mirror waits for its app again.
    private func lost(_ id: UUID) {
        logger.notice("Mirror: lost its window, waiting for it to open again")
        disconnect(id)
        if let item = item(id) { show(item) }
    }

    private func disconnect(_ id: UUID) {
        streams.removeValue(forKey: id)?.stop()
        sources[id] = nil
        connected.remove(id)
        panels[id]?.show(nil)
    }

    // MARK: Helpers

    private func item(_ id: UUID) -> MirrorItem? { mirrors.first { $0.id == id } }

    private func update(_ id: UUID, _ change: (inout MirrorItem) -> Void) {
        guard let index = mirrors.firstIndex(where: { $0.id == id }) else { return }
        change(&mirrors[index])
        show(mirrors[index])
        updateVisibility()
        scheduleSave()
    }

    /// Bursts of changes (e.g. dragging the opacity slider) are written to disk once.
    private func scheduleSave() {
        pendingSave?.cancel()
        pendingSave = Task { [weak self] in
            guard let delay = self?.saveDelay else { return }
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    /// The app's name as the user knows it, falling back to its bundle identifier when it isn't installed.
    static func appName(_ program: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: program) else { return program }
        return FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
    }
}
