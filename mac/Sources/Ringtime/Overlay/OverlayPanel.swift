import AppKit
import SwiftUI

/// A borderless, transparent, always-on-top window for one timer.
/// Clicks pass through to the game, except in edit mode.
final class OverlayPanel: NSPanel {
    let timerID: UUID
    private let editHandle = OverlayEditHandle()
    private(set) var isEditing = false

    var isBeingDragged: Bool { editHandle.isTracking }

    init(timerID: UUID, store: TimerStore, frame: CGRect) {
        self.timerID = timerID
        super.init(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        configureWindow()
        installContent(store: store, size: frame.size)

        editHandle.onFinish = { [weak self, weak store] in
            guard let self, let store else { return }
            store.setFrame(self.timerID, self.timerFrame)
        }
    }

    func setEditing(_ editing: Bool) {
        if !editing { editHandle.stopTracking() }
        isEditing = editing
        ignoresMouseEvents = !editing
        editHandle.isHidden = !editing
        editHandle.minHeight = OverlayMetrics.minHeight + (editing ? OverlayMetrics.editStripHeight : 0)
    }

    /// The window is taller than the timer while editing, to fit the shortcut strip on top.
    func windowFrame(forTimerFrame timerFrame: CGRect) -> CGRect {
        guard isEditing else { return timerFrame }
        var windowFrame = timerFrame
        windowFrame.size.height += OverlayMetrics.editStripHeight
        return windowFrame
    }

    /// The timer's own frame, without the shortcut strip.
    var timerFrame: CGRect {
        guard isEditing else { return frame }
        var timerFrame = frame
        timerFrame.size.height -= OverlayMetrics.editStripHeight
        return timerFrame
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// Lets the overlay go anywhere, even over the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    private func configureWindow() {
        isFloatingPanel = true
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        ignoresMouseEvents = true
    }

    private func installContent(store: TimerStore, size: CGSize) {
        let hostingView = NSHostingView(rootView: OverlayView(timerID: timerID).environment(store))
        hostingView.sizingOptions = []

        let container = NSView(frame: CGRect(origin: .zero, size: size))
        for view in [hostingView, editHandle] as [NSView] {
            view.frame = container.bounds
            view.autoresizingMask = [.width, .height]
            container.addSubview(view)
        }
        editHandle.isHidden = true
        contentView = container
    }
}
