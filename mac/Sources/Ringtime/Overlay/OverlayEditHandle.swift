import AppKit

/// An invisible layer over the overlay, active only in edit mode:
/// dragging moves the overlay, dragging the bottom-right corner resizes it.
final class OverlayEditHandle: NSView {
    var onFinish: (() -> Void)?
    /// Height of the shortcut strip on top of the window while editing; resizing leaves it as it is.
    var stripHeight: CGFloat = 0
    /// The mouse position on screen. Global rather than per event, which keeps drags smooth while the window moves.
    var mouseLocation: () -> NSPoint = { NSEvent.mouseLocation }
    private(set) var isTracking = false

    private var isResizing = false
    private var dragStartMouse = NSPoint.zero
    private var dragStartFrame = NSRect.zero

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        isResizing = isInResizeGrip(convert(event.locationInWindow, from: nil))
        isTracking = true
        dragStartMouse = mouseLocation()
        dragStartFrame = window.frame
    }

    override func mouseDragged(with event: NSEvent) {
        guard isTracking, let window else { return }
        let mouse = mouseLocation()
        let deltaX = mouse.x - dragStartMouse.x
        let deltaY = mouse.y - dragStartMouse.y

        if isResizing {
            // Keeps the top-left corner in place (screen y grows upward).
            let timerSize = OverlayMetrics.allowedSize(CGSize(
                width: dragStartFrame.width + deltaX,
                height: dragStartFrame.height - stripHeight - deltaY
            ))
            let height = timerSize.height + stripHeight
            let resized = CGRect(
                x: dragStartFrame.minX, y: dragStartFrame.maxY - height, width: timerSize.width, height: height
            )
            window.setFrame(resized, display: true)
        } else {
            window.setFrameOrigin(CGPoint(x: dragStartFrame.minX + deltaX, y: dragStartFrame.minY + deltaY))
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard isTracking else { return }
        stopTracking()
        onFinish?()
    }

    /// Ends a drag without saving, e.g. when edit mode turns off before the mouse is released.
    func stopTracking() {
        isTracking = false
        isResizing = false
    }

    private func isInResizeGrip(_ point: NSPoint) -> Bool {
        let grip = OverlayMetrics.resizeGripSize
        return point.x >= bounds.maxX - grip && point.y <= bounds.minY + grip
    }
}
