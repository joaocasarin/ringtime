import CoreGraphics
import Foundation
import Testing
@testable import Ringtime

@MainActor
struct TimerStoreTests {
    let folder = TemporaryFolder()

    private var storage: TimerStorage { TimerStorage(folder: folder.url) }

    /// A store reading from this test's own folder, already holding `timers`.
    private func makeStore(_ timers: [TimerItem] = [], saveDelay: Duration = .milliseconds(10)) -> TimerStore {
        if !timers.isEmpty { storage.save(timers) }
        return TimerStore(storage: storage, saveDelay: saveDelay)
    }

    // MARK: Loading

    @Test("Loads the saved timers")
    func loads() {
        let store = makeStore([.sample(name: "Ring"), .sample(name: "Amulet")])
        #expect(store.timers.map(\.name) == ["Ring", "Amulet"])
    }

    @Test("Gives a timer without a saved position the default spot for its place in the list")
    func placesOverlaysWithoutAFrame() {
        let store = makeStore([.sample(name: "Placed"), .sample(name: "Unplaced", frame: nil)])
        #expect(store.timers[0].frame == TimerItem.sample().frame)
        #expect(store.timers[1].frame == OverlayFrame(OverlayPlacement.defaultFrame(slot: 1)))
    }

    @Test("Loading doesn't rewrite the file")
    func loadingDoesNotSave() async throws {
        storage.save([.sample(frame: nil)])
        let before = try Data(contentsOf: storage.fileURL)
        _ = TimerStore(storage: storage, saveDelay: .milliseconds(10))
        try await Task.sleep(for: .milliseconds(100))
        #expect(try Data(contentsOf: storage.fileURL) == before)
    }

    // MARK: Starting and stopping

    @Test("Restarting counts down from the full time")
    func restart() throws {
        let store = makeStore([.sample(duration: 600, warnBefore: 10)])
        let id = store.timers[0].id

        let before = Date()
        store.restart(id)
        let fireDate = try #require(store.timers[0].fireDate)
        #expect(fireDate >= before.addingTimeInterval(590))
        #expect(fireDate <= Date().addingTimeInterval(590))
    }

    @Test("Stopping clears the countdown")
    func stop() {
        let store = makeStore([.sample(fireDate: .now)])
        store.stop(store.timers[0].id)
        #expect(!store.timers[0].isRunning)
    }

    @Test("On/off stops a running timer and restarts a stopped one")
    func toggle() {
        let store = makeStore([.sample()])
        store.toggle(index: 0)
        #expect(store.timers[0].isRunning)
        store.toggle(index: 0)
        #expect(!store.timers[0].isRunning)
    }

    @Test("Shortcuts for positions without a timer do nothing")
    func outOfRangeIndexes() {
        let store = makeStore([.sample()])
        store.restart(index: 5)
        store.toggle(index: -1)
        #expect(!store.timers[0].isRunning)
    }

    @Test("Restarting, stopping or removing dismisses that timer's alert")
    func dismissesAlerts() {
        let store = makeStore([.sample(name: "A"), .sample(name: "B")])
        var dismissed: [UUID] = []
        store.onAlertDismissed = { dismissed.append($0) }
        let (a, b) = (store.timers[0].id, store.timers[1].id)

        store.restart(a)
        store.stop(a)
        store.remove(b)
        #expect(dismissed == [a, a, b])
    }

    // MARK: Time's up

    @Test("Alerts once when a timer hits zero, not before")
    func alertsOnce() {
        let start = Date()
        let store = makeStore([.sample(name: "Ring", fireDate: start.addingTimeInterval(60))])
        var alerts: [String] = []
        store.onTimeUp = { alerts.append($0.name) }

        store.tick(at: start.addingTimeInterval(59))
        #expect(alerts.isEmpty)

        store.tick(at: start.addingTimeInterval(60))
        store.tick(at: start.addingTimeInterval(61))
        store.tick(at: start.addingTimeInterval(120))
        #expect(alerts == ["Ring"])
    }

    @Test("Alerts again after the timer is restarted and hits zero again")
    func alertsAgainAfterRestart() throws {
        let store = makeStore([.sample(name: "Ring", fireDate: .now)])
        var alerts = 0
        store.onTimeUp = { _ in alerts += 1 }

        store.tick(at: .now)
        store.restart(store.timers[0].id)
        let nextFire = try #require(store.timers[0].fireDate)
        store.tick(at: nextFire)
        #expect(alerts == 2)
    }

    @Test("Stopped timers never alert, and the clock only moves while a timer runs")
    func stoppedTimersStayQuiet() {
        let store = makeStore([.sample(fireDate: nil)])
        var alerts = 0
        store.onTimeUp = { _ in alerts += 1 }
        let clockBefore = store.now

        store.tick(at: .distantFuture)
        #expect(alerts == 0)
        #expect(store.now == clockBefore)
    }

    @Test("The clock follows the ticks while a timer runs")
    func clockAdvances() {
        let store = makeStore([.sample(fireDate: .distantFuture)])
        let tickDate = Date(timeIntervalSinceNow: 30)
        store.tick(at: tickDate)
        #expect(store.now == tickDate)
    }

    // MARK: Editing the list

    @Test("Moves a timer up or down, but not past either end")
    func move() {
        let store = makeStore([.sample(name: "A"), .sample(name: "B"), .sample(name: "C")])
        let b = store.timers[1].id

        store.move(b, by: -1)
        #expect(store.timers.map(\.name) == ["B", "A", "C"])
        store.move(b, by: -1)
        #expect(store.timers.map(\.name) == ["B", "A", "C"])

        let c = store.timers[2].id
        store.move(c, by: 1)
        #expect(store.timers.map(\.name) == ["B", "A", "C"])
    }

    @Test("Removes only the chosen timer")
    func remove() {
        let store = makeStore([.sample(name: "A"), .sample(name: "B")])
        store.remove(store.timers[0].id)
        #expect(store.timers.map(\.name) == ["B"])
    }

    @Test("Saves a new overlay position, and ignores one that didn't really change")
    func setFrame() {
        let store = makeStore([.sample()])
        let id = store.timers[0].id
        var changes = 0
        store.onChange = { changes += 1 }

        store.setFrame(id, CGRect(x: 300.4, y: 200, width: 170, height: 56))
        #expect(store.timers[0].frame == OverlayFrame(CGRect(x: 300, y: 200, width: 170, height: 56)))
        #expect(changes == 1)

        store.setFrame(id, CGRect(x: 300.2, y: 200, width: 170, height: 56))
        #expect(changes == 1)
    }

    @Test("Changes to an unknown timer are ignored")
    func unknownTimer() {
        let store = makeStore([.sample()])
        let unknown = UUID()
        store.update(unknown) { $0.name = "Changed" }
        store.restart(unknown)
        store.move(unknown, by: 1)
        #expect(store.timers == storage.load())
        #expect(store.timer(unknown) == nil)
        #expect(store.index(of: unknown) == nil)
    }

    @Test("Tells the app about every change to the timers or to edit mode")
    func notifiesChanges() {
        let store = makeStore([.sample()])
        var changes = 0
        store.onChange = { changes += 1 }

        store.update(store.timers[0].id) { $0.opacity = 0.5 }
        store.editMode = true
        #expect(changes == 2)
    }

    // MARK: Editor

    @Test("A new timer starts with the default name and the next free overlay spot")
    func beginNew() throws {
        let store = makeStore([.sample(), .sample()])
        store.beginNew()

        let draft = try #require(store.draft)
        #expect(draft.isNew)
        #expect(draft.item.name == tr(.newTimerName))
        #expect(draft.item.frame == OverlayFrame(OverlayPlacement.defaultFrame(slot: 2)))
        #expect(store.timers.count == 2, "nothing is added until the editor saves")
    }

    @Test("Adding from the editor appends the timer")
    func commitNew() throws {
        let store = makeStore()
        store.beginNew()
        var draft = try #require(store.draft)
        draft.item.name = "Ring"

        store.commit(draft)
        #expect(store.timers.map(\.name) == ["Ring"])
        #expect(store.draft == nil)
    }

    @Test("Saving an edit keeps the running countdown and the overlay position")
    func commitEdit() throws {
        let store = makeStore([.sample(name: "Ring", fireDate: Date(timeIntervalSinceNow: 100))])
        let fireDate = try #require(store.timers[0].fireDate)
        store.beginEdit(store.timers[0].id)
        var draft = try #require(store.draft)
        #expect(!draft.isNew)

        draft.item.name = "Might Ring"
        draft.item.fireDate = nil
        draft.item.frame = nil
        store.commit(draft)

        #expect(store.timers[0].name == "Might Ring")
        #expect(store.timers[0].fireDate == fireDate)
        #expect(store.timers[0].frame == TimerItem.sample().frame)
    }

    @Test("Saving an edit of a timer removed meanwhile doesn't bring it back")
    func commitRemovedTimer() throws {
        let store = makeStore([.sample(name: "Ring")])
        store.beginEdit(store.timers[0].id)
        let draft = try #require(store.draft)

        store.remove(draft.item.id)
        store.commit(draft)
        #expect(store.timers.isEmpty)
        #expect(store.draft == nil)
    }

    @Test("Editing an unknown timer opens nothing")
    func beginEditUnknown() {
        let store = makeStore()
        store.beginEdit(UUID())
        #expect(store.draft == nil)
    }

    // MARK: Saving

    @Test("Writes changes to disk shortly after, once for a burst of changes")
    func savesAfterDelay() async throws {
        let store = makeStore([.sample(name: "Ring")], saveDelay: .milliseconds(50))
        let id = store.timers[0].id

        for opacity in [0.3, 0.5, 0.7, 0.9] {
            store.update(id) { $0.opacity = opacity }
        }
        #expect(storage.load()[0].opacity == TimerItem.sample().opacity, "not written yet")

        try await Task.sleep(for: .milliseconds(300))
        #expect(storage.load()[0].opacity == 0.9)
    }

    @Test("Writes right away when asked, e.g. when the app quits")
    func saveNow() {
        let store = makeStore([.sample(name: "Ring")], saveDelay: .seconds(60))
        store.update(store.timers[0].id) { $0.name = "Renamed" }
        #expect(storage.load()[0].name == "Ring")

        store.saveNow()
        #expect(storage.load()[0].name == "Renamed")
    }
}
