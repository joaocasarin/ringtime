import AppKit
import Testing
@testable import Ringtime

@MainActor
struct OverlayPlacementTests {
    private let screen = CGRect(x: 0, y: 0, width: 1728, height: 1084)

    @Test("New overlays start near the top-left corner of the screen")
    func firstSlot() {
        let frame = OverlayPlacement.defaultFrame(slot: 0, on: screen)
        #expect(frame.size == TimerItem.defaultOverlaySize)
        #expect(frame.minX == screen.minX + 40)
        #expect(frame.maxY == screen.maxY - 60)
    }

    @Test("Each next overlay goes below the previous one without overlapping")
    func stacksDown() {
        let first = OverlayPlacement.defaultFrame(slot: 0, on: screen)
        let second = OverlayPlacement.defaultFrame(slot: 1, on: screen)
        #expect(second.minX == first.minX)
        #expect(second.maxY < first.minY)
    }

    @Test("After eight, overlays start again from the top")
    func wrapsAround() {
        #expect(OverlayPlacement.defaultFrame(slot: 8, on: screen) == OverlayPlacement.defaultFrame(slot: 0, on: screen))
        #expect(OverlayPlacement.defaultFrame(slot: 7, on: screen).minY > screen.minY, "the last slot still fits on screen")
    }

    @Test("Follows the screen's position, e.g. a second display")
    func followsScreen() {
        let secondDisplay = CGRect(x: 1728, y: -200, width: 1920, height: 1080)
        let frame = OverlayPlacement.defaultFrame(slot: 0, on: secondDisplay)
        #expect(frame.minX == secondDisplay.minX + 40)
        #expect(frame.maxY == secondDisplay.maxY - 60)
    }
}

@MainActor
struct OverlayPanelTests {
    let folder = TemporaryFolder()
    private let timerFrame = CGRect(x: 100, y: 200, width: 170, height: 56)

    private func makePanel() -> OverlayPanel {
        let store = TimerStore(storage: TimerStorage(folder: folder.url))
        return OverlayPanel(timerID: UUID(), store: store, frame: timerFrame)
    }

    @Test("Outside edit mode the overlay lets clicks through and matches the timer's frame")
    func notEditing() {
        let panel = makePanel()
        panel.setEditing(false)
        #expect(panel.ignoresMouseEvents)
        #expect(panel.windowFrame(forTimerFrame: timerFrame) == timerFrame)
    }

    @Test("In edit mode the overlay takes clicks and grows on top for the shortcut strip")
    func editing() {
        let panel = makePanel()
        panel.setEditing(true)
        #expect(!panel.ignoresMouseEvents)

        let windowFrame = panel.windowFrame(forTimerFrame: timerFrame)
        #expect(windowFrame.minY == timerFrame.minY)
        #expect(windowFrame.height == timerFrame.height + OverlayMetrics.editStripHeight)
    }

    @Test("The saved frame never includes the shortcut strip")
    func timerFrameExcludesStrip() {
        let panel = makePanel()
        panel.setEditing(true)
        panel.setFrame(panel.windowFrame(forTimerFrame: timerFrame), display: false)
        #expect(panel.timerFrame == timerFrame)

        panel.setEditing(false)
        panel.setFrame(timerFrame, display: false)
        #expect(panel.timerFrame == timerFrame)
    }

    @Test("Never steals focus from the game")
    func neverTakesFocus() {
        let panel = makePanel()
        #expect(!panel.canBecomeKey)
        #expect(!panel.canBecomeMain)
        #expect(!panel.isBeingDragged)
    }

    @Test("Can be placed anywhere, even over the menu bar")
    func unconstrained() {
        let panel = makePanel()
        let offScreen = CGRect(x: -500, y: 5_000, width: 170, height: 56)
        #expect(panel.constrainFrameRect(offScreen, to: NSScreen.main) == offScreen)
    }
}
