import AppKit

/// An invisible layer over the overlay, active only in edit mode:
/// dragging moves the overlay, dragging the bottom-right corner resizes it.
/// The pointer shows which one will happen: a hand to move, a diagonal arrow to resize.
final class OverlayEditHandle: NSView {
    var onFinish: (() -> Void)?
    /// Height of the shortcut strip on top of the window while editing; resizing leaves it as it is.
    var stripHeight: CGFloat = 0
    /// The mouse position on screen. Global rather than per event, which keeps drags smooth while the window moves.
    var mouseLocation: () -> NSPoint = { NSEvent.mouseLocation }
    /// The size after dragging the bottom-right corner from `start` by (deltaX, deltaY), without the strip.
    /// Each kind of overlay keeps its own limits: a timer stays readable, a mirror keeps its area's shape.
    var resizedSize: (_ start: CGSize, _ deltaX: CGFloat, _ deltaY: CGFloat) -> CGSize = { start, deltaX, deltaY in
        OverlayMetrics.allowedSize(CGSize(width: start.width + deltaX, height: start.height - deltaY))
    }
    private(set) var isTracking = false

    private var isResizing = false
    private var isPointerInside = false
    private var dragStartMouse = NSPoint.zero
    private var dragStartFrame = NSRect.zero

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        // Always active: the game, not Ringtime, is usually the app in front while editing.
        addTrackingArea(NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .mouseMoved, .cursorUpdate, .activeAlways, .inVisibleRect],
            owner: self
        ))
    }

    override func cursorUpdate(with event: NSEvent) { showCursor(for: event) }
    override func mouseMoved(with event: NSEvent) { showCursor(for: event) }

    override func mouseEntered(with event: NSEvent) {
        isPointerInside = true
        showCursor(for: event)
    }

    override func mouseExited(with event: NSEvent) {
        isPointerInside = false
        guard !isTracking else { return }
        NSCursor.arrow.set()
    }

    /// Leaving edit mode with the pointer over the overlay gives it back the arrow;
    /// elsewhere the pointer belongs to whatever is under it.
    override func viewDidHide() {
        super.viewDidHide()
        guard isPointerInside else { return }
        isPointerInside = false
        NSCursor.arrow.set()
    }

    /// The pointer for a point in this view, given whether a drag is under way.
    func cursor(at point: NSPoint) -> NSCursor {
        if isTracking { return isResizing ? Self.resizeCursor : .closedHand }
        return isInResizeGrip(point) ? Self.resizeCursor : .openHand
    }

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        isResizing = isInResizeGrip(convert(event.locationInWindow, from: nil))
        isTracking = true
        dragStartMouse = mouseLocation()
        dragStartFrame = window.frame
        showCursor(for: event)
    }

    override func mouseDragged(with event: NSEvent) {
        guard isTracking, let window else { return }
        showCursor(for: event)
        let mouse = mouseLocation()
        let deltaX = mouse.x - dragStartMouse.x
        let deltaY = mouse.y - dragStartMouse.y

        if isResizing {
            // Keeps the top-left corner in place (screen y grows upward).
            let startSize = CGSize(width: dragStartFrame.width, height: dragStartFrame.height - stripHeight)
            let timerSize = resizedSize(startSize, deltaX, deltaY)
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
        showCursor(for: event)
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

    private func showCursor(for event: NSEvent) {
        cursor(at: convert(event.locationInWindow, from: nil)).set()
    }

    static let resizeCursor: NSCursor = {
        if #available(macOS 15, *) {
            return .frameResize(position: .bottomRight, directions: .all)
        }
        return drawnResizeCursor()
    }()

    /// macOS 14 has no diagonal resize cursor, so one is drawn in the system style:
    /// a black double arrow with a white outline, visible on dark and light backgrounds.
    static func drawnResizeCursor() -> NSCursor {
        let size = NSSize(width: 20, height: 20)
        let image = NSImage(size: size, flipped: false) { _ in
            let arrow = NSBezierPath()
            arrow.move(to: NSPoint(x: 7, y: 13))
            arrow.line(to: NSPoint(x: 13, y: 7))
            let heads = NSBezierPath()
            for (tip, side1, side2) in [((3.0, 17.0), (3.0, 10.0), (10.0, 17.0)), ((17.0, 3.0), (17.0, 10.0), (10.0, 3.0))] {
                heads.move(to: NSPoint(x: tip.0, y: tip.1))
                heads.line(to: NSPoint(x: side1.0, y: side1.1))
                heads.line(to: NSPoint(x: side2.0, y: side2.1))
                heads.close()
            }
            // The white outline is the same shape, drawn thicker underneath.
            NSColor.white.set()
            arrow.lineWidth = 4.5
            heads.lineWidth = 3
            heads.lineJoinStyle = .round
            arrow.stroke()
            heads.stroke()
            heads.fill()

            NSColor.black.set()
            arrow.lineWidth = 1.5
            arrow.stroke()
            heads.fill()
            return true
        }
        return NSCursor(image: image, hotSpot: NSPoint(x: size.width / 2, y: size.height / 2))
    }
}
