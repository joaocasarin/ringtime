import AppKit

/// Keeps one overlay panel per timer, shown while the timer runs or while in edit mode.
@MainActor
final class OverlayManager {
    private let store: TimerStore
    private var panels: [UUID: OverlayPanel] = [:]

    init(store: TimerStore) {
        self.store = store
    }

    func sync() {
        removePanelsOfDeletedTimers()
        for timer in store.timers {
            update(panel(for: timer), to: timer)
        }
    }

    func panel(forTimer id: UUID) -> OverlayPanel? { panels[id] }

    private func removePanelsOfDeletedTimers() {
        let timerIDs = Set(store.timers.map(\.id))
        for (id, panel) in panels where !timerIDs.contains(id) {
            panel.orderOut(nil)
            panels[id] = nil
        }
    }

    private func panel(for timer: TimerItem) -> OverlayPanel {
        if let existing = panels[timer.id] { return existing }
        let panel = OverlayPanel(timerID: timer.id, store: store, frame: savedFrame(of: timer))
        panels[timer.id] = panel
        return panel
    }

    private func update(_ panel: OverlayPanel, to timer: TimerItem) {
        panel.setEditing(store.editMode)

        let windowFrame = panel.windowFrame(forTimerFrame: savedFrame(of: timer))
        if !panel.isBeingDragged, panel.frame != windowFrame {
            panel.setFrame(windowFrame, display: true)
        }

        let shouldShow = store.editMode || timer.isRunning
        if shouldShow, !panel.isVisible {
            panel.orderFrontRegardless()
        } else if !shouldShow, panel.isVisible {
            panel.orderOut(nil)
        }
    }

    /// Frames saved before the size limits existed are shown within them.
    private func savedFrame(of timer: TimerItem) -> CGRect {
        let saved = timer.frame?.rect ?? CGRect(origin: CGPoint(x: 100, y: 100), size: TimerItem.defaultOverlaySize)
        return OverlayMetrics.allowedFrame(saved)
    }
}
