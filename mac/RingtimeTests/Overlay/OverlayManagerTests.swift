import AppKit
import Testing
@testable import Ringtime

@MainActor
struct OverlayManagerTests {
    let folder = TemporaryFolder()

    private func makeStore(_ timers: [TimerItem]) -> TimerStore {
        let storage = TimerStorage(folder: folder.url)
        storage.save(timers)
        return TimerStore(storage: storage, saveDelay: .seconds(60))
    }

    @Test("Creates one overlay per timer, at the timer's saved position")
    func onePanelPerTimer() throws {
        let store = makeStore([.sample(name: "A"), .sample(name: "B", frame: nil)])
        let manager = OverlayManager(store: store)
        manager.sync()

        let first = try #require(manager.panel(forTimer: store.timers[0].id))
        #expect(first.frame == store.timers[0].frame?.rect)
        #expect(manager.panel(forTimer: store.timers[1].id) != nil)
        #expect(manager.panel(forTimer: UUID()) == nil)
    }

    @Test("Keeps the same overlay across syncs")
    func reusesPanels() {
        let store = makeStore([.sample()])
        let manager = OverlayManager(store: store)
        manager.sync()
        let panel = manager.panel(forTimer: store.timers[0].id)
        manager.sync()
        #expect(manager.panel(forTimer: store.timers[0].id) === panel)
    }

    @Test("Removes the overlay of a removed timer")
    func removesPanels() {
        let store = makeStore([.sample()])
        let manager = OverlayManager(store: store)
        manager.sync()
        let id = store.timers[0].id

        store.remove(id)
        manager.sync()
        #expect(manager.panel(forTimer: id) == nil)
    }

    @Test("Shows an overlay only while its timer runs or while editing")
    func visibility() throws {
        let store = makeStore([.sample(fireDate: nil)])
        let manager = OverlayManager(store: store)
        let id = store.timers[0].id
        defer { store.stop(id); store.editMode = false; manager.sync() }

        manager.sync()
        let panel = try #require(manager.panel(forTimer: id))
        #expect(!panel.isVisible)

        store.restart(id)
        manager.sync()
        #expect(panel.isVisible)

        store.stop(id)
        manager.sync()
        #expect(!panel.isVisible)

        store.editMode = true
        manager.sync()
        #expect(panel.isVisible)
        #expect(!panel.ignoresMouseEvents)
        let timerHeight = try #require(store.timers[0].frame).rect.height
        #expect(panel.frame.height == timerHeight + OverlayMetrics.editStripHeight)
    }

    @Test("Follows a timer's new saved position")
    func followsFrameChanges() throws {
        let store = makeStore([.sample()])
        let manager = OverlayManager(store: store)
        manager.sync()
        let id = store.timers[0].id

        let moved = CGRect(x: 400, y: 300, width: 200, height: 60)
        store.setFrame(id, moved)
        manager.sync()
        #expect(try #require(manager.panel(forTimer: id)).frame == moved)
    }

    @Test("A size saved before the limits existed is shown within them, from the same top-left corner")
    func limitsOldSizes() throws {
        let saved = CGRect(x: 1165, y: 403, width: 521, height: 474)
        let store = makeStore([.sample(frame: OverlayFrame(saved))])
        let manager = OverlayManager(store: store)
        manager.sync()

        let panel = try #require(manager.panel(forTimer: store.timers[0].id))
        #expect(panel.frame == OverlayMetrics.allowedFrame(saved))
        #expect(panel.frame.maxY == saved.maxY)
    }
}
