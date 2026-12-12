import AppKit
import Observation

/// The timers and the app state the UI shows. Changes to `timers` are saved to disk shortly after.
@MainActor
@Observable
final class TimerStore {
    private static let tickInterval: TimeInterval = 0.25

    var timers: [TimerItem] = [] { didSet { didChange() } }
    var editMode = false { didSet { didChange() } }
    /// Drives the countdowns and the blinking border.
    var now = Date()
    var draft: EditorDraft?
    var notificationsBlocked = false

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored var onTimeUp: ((TimerItem) -> Void)?
    @ObservationIgnored var onAlertDismissed: ((UUID) -> Void)?

    @ObservationIgnored private let storage: TimerStorage
    /// Tests pass their own clock to run whole scenarios in an instant.
    @ObservationIgnored private let clock: () -> Date
    /// Bursts of changes (e.g. dragging the opacity slider) are written to disk once.
    @ObservationIgnored private let saveDelay: Duration
    @ObservationIgnored private var alertedTimerIDs: Set<UUID> = []
    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private var isLoading = false
    @ObservationIgnored private var pendingSave: Task<Void, Never>?

    init(storage: TimerStorage = .standard, saveDelay: Duration = .milliseconds(500), clock: @escaping () -> Date = Date.init) {
        self.storage = storage
        self.saveDelay = saveDelay
        self.clock = clock
        load()
        if Relaunch.happened {
            // Timers already at zero keep blinking after the restart, but don't alert twice.
            alertedTimerIDs = Set(timers.filter { $0.isTimeUp(at: Date()) }.map(\.id))
        }
        startTicker()
    }

    isolated deinit {
        ticker?.invalidate()
        pendingSave?.cancel()
    }

    // MARK: Lookup

    func timer(_ id: UUID) -> TimerItem? { timers.first { $0.id == id } }

    func index(of id: UUID) -> Int? { timers.firstIndex { $0.id == id } }

    // MARK: Timer actions

    func restart(_ id: UUID) {
        now = clock()
        update(id) { $0.fireDate = now.addingTimeInterval($0.countdown) }
        dismissAlert(id)
    }

    func restart(index: Int) {
        guard timers.indices.contains(index) else { return }
        restart(timers[index].id)
    }

    func stop(_ id: UUID) {
        update(id) { $0.fireDate = nil }
        dismissAlert(id)
    }

    /// Stops a running timer, or restarts a stopped one from the full time.
    func toggle(index: Int) {
        guard timers.indices.contains(index) else { return }
        let timer = timers[index]
        if timer.isRunning { stop(timer.id) } else { restart(timer.id) }
    }

    func remove(_ id: UUID) {
        timers.removeAll { $0.id == id }
        dismissAlert(id)
    }

    func move(_ id: UUID, by offset: Int) {
        guard let from = index(of: id) else { return }
        let to = from + offset
        guard timers.indices.contains(to) else { return }
        timers.swapAt(from, to)
    }

    func setFrame(_ id: UUID, _ rect: CGRect) {
        let frame = OverlayFrame(rect)
        guard timer(id)?.frame != frame else { return }
        update(id) { $0.frame = frame }
    }

    func update(_ id: UUID, _ change: (inout TimerItem) -> Void) {
        guard let index = index(of: id) else { return }
        change(&timers[index])
    }

    private func dismissAlert(_ id: UUID) {
        alertedTimerIDs.remove(id)
        onAlertDismissed?(id)
    }

    // MARK: Editor

    func beginNew() {
        var item = TimerItem()
        item.name = tr(.newTimerName)
        item.frame = OverlayFrame(OverlayPlacement.defaultFrame(slot: timers.count))
        draft = EditorDraft(item: item, isNew: true)
    }

    func beginEdit(_ id: UUID) {
        guard let item = timer(id) else { return }
        draft = EditorDraft(item: item, isNew: false)
    }

    /// Saves the editor's changes. The countdown and the overlay position stay as they are.
    func commit(_ draft: EditorDraft) {
        if draft.isNew {
            timers.append(draft.item)
        } else if let index = index(of: draft.item.id) {
            var updated = draft.item
            updated.fireDate = timers[index].fireDate
            updated.frame = timers[index].frame
            timers[index] = updated
        }
        // Otherwise the timer was removed while being edited: nothing to save.
        self.draft = nil
    }

    // MARK: Clock

    private func startTicker() {
        let ticker = Timer(timeInterval: Self.tickInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(ticker, forMode: .common)
        self.ticker = ticker
    }

    /// Alerts once for each timer that has hit zero. The ticker calls it; tests may pass their own date.
    func tick(at date: Date? = nil) {
        guard timers.contains(where: \.isRunning) else { return }
        now = date ?? clock()
        for timer in timers where timer.isTimeUp(at: now) && !alertedTimerIDs.contains(timer.id) {
            alertedTimerIDs.insert(timer.id)
            onTimeUp?(timer)
        }
    }

    // MARK: Persistence

    private func didChange() {
        guard !isLoading else { return }
        scheduleSave()
        onChange?()
    }

    private func scheduleSave() {
        pendingSave?.cancel()
        pendingSave = Task { [weak self] in
            guard let delay = self?.saveDelay else { return }
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    /// Writes any pending change right away; called when the app quits.
    func saveNow() {
        pendingSave?.cancel()
        pendingSave = nil
        storage.save(timers)
    }

    private func load() {
        isLoading = true
        defer { isLoading = false }
        timers = storage.load()
        for index in timers.indices where timers[index].frame == nil {
            timers[index].frame = OverlayFrame(OverlayPlacement.defaultFrame(slot: index))
        }
    }
}
