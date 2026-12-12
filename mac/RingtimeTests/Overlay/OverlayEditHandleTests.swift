import AppKit
import Testing
@testable import Ringtime

/// Simulates drags on the invisible edit layer by feeding it mouse events and a mouse position.
@MainActor
struct OverlayEditHandleTests {
    private let startFrame = CGRect(x: 100, y: 500, width: 170, height: 56)
    private let window: NSWindow
    private let handle = OverlayEditHandle()

    init() {
        window = NSWindow(contentRect: startFrame, styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        handle.frame = CGRect(origin: .zero, size: startFrame.size)
        window.contentView = handle
    }

    /// Presses at a point inside the overlay (bottom-left origin), then moves the mouse by `offset` and releases.
    private func drag(from pointInOverlay: NSPoint, by offset: CGVector, release: Bool = true) {
        let start = NSPoint(x: window.frame.minX + pointInOverlay.x, y: window.frame.minY + pointInOverlay.y)
        handle.mouseLocation = { start }
        handle.mouseDown(with: event(.leftMouseDown, at: pointInOverlay))

        let end = NSPoint(x: start.x + offset.dx, y: start.y + offset.dy)
        handle.mouseLocation = { end }
        handle.mouseDragged(with: event(.leftMouseDragged, at: pointInOverlay))
        if release { handle.mouseUp(with: event(.leftMouseUp, at: pointInOverlay)) }
    }

    private func event(_ type: NSEvent.EventType, at point: NSPoint) -> NSEvent {
        NSEvent.mouseEvent(
            with: type, location: point, modifierFlags: [], timestamp: 0,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
        )!
    }

    @Test("Dragging the middle moves the overlay without resizing it")
    func moves() {
        drag(from: NSPoint(x: 50, y: 30), by: CGVector(dx: 40, dy: -25))
        #expect(window.frame == startFrame.offsetBy(dx: 40, dy: -25))
    }

    @Test("Dragging the bottom-right corner resizes and keeps the top-left corner in place")
    func resizes() {
        drag(from: NSPoint(x: startFrame.width - 5, y: 5), by: CGVector(dx: 30, dy: -20))
        #expect(window.frame.width == startFrame.width + 30)
        #expect(window.frame.height == startFrame.height + 20)
        #expect(window.frame.minX == startFrame.minX)
        #expect(window.frame.maxY == startFrame.maxY)
    }

    @Test("Can't be resized below the minimum size")
    func minimumSize() {
        drag(from: NSPoint(x: startFrame.width - 5, y: 5), by: CGVector(dx: -1_000, dy: 1_000))
        #expect(window.frame.size == OverlayMetrics.allowedSize(.zero))
        #expect(window.frame.maxY == startFrame.maxY)
    }

    @Test("Can't be resized above the maximum size")
    func maximumSize() {
        drag(from: NSPoint(x: startFrame.width - 5, y: 5), by: CGVector(dx: 5_000, dy: -5_000))
        #expect(window.frame.size == OverlayMetrics.allowedSize(CGSize(width: 5_000, height: 5_000)))
        #expect(window.frame.minX == startFrame.minX)
        #expect(window.frame.maxY == startFrame.maxY)
    }

    @Test("Making it taller widens it too, so the time keeps fitting next to the icon")
    func keepsProportions() {
        drag(from: NSPoint(x: startFrame.width - 5, y: 5), by: CGVector(dx: 0, dy: -44))
        #expect(window.frame.height == 100)
        #expect(window.frame.width == 100 * OverlayMetrics.widthToHeightRange.lowerBound)
    }

    @Test("In edit mode the limits apply to the timer, not to the shortcut strip above it")
    func limitsLeaveTheStripOut() {
        let strip = OverlayMetrics.editStripHeight
        window.setFrame(CGRect(x: 100, y: 500, width: 170, height: 56 + strip), display: false)
        handle.stripHeight = strip

        drag(from: NSPoint(x: 165, y: 5), by: CGVector(dx: -1_000, dy: 1_000))
        #expect(window.frame.height == OverlayMetrics.heightRange.lowerBound + strip)
    }

    @Test("Reports the end of a drag once, when the mouse is released")
    func reportsFinish() {
        var finishes = 0
        handle.onFinish = { finishes += 1 }

        drag(from: NSPoint(x: 50, y: 30), by: CGVector(dx: 10, dy: 10), release: false)
        #expect(handle.isTracking)
        #expect(finishes == 0)

        handle.mouseUp(with: event(.leftMouseUp, at: .zero))
        #expect(!handle.isTracking)
        #expect(finishes == 1)

        handle.mouseUp(with: event(.leftMouseUp, at: .zero))
        #expect(finishes == 1)
    }

    @Test("A drag cancelled by leaving edit mode is neither applied further nor saved")
    func cancelledDrag() {
        var finishes = 0
        handle.onFinish = { finishes += 1 }
        drag(from: NSPoint(x: 50, y: 30), by: CGVector(dx: 10, dy: 0), release: false)
        let frameWhenCancelled = window.frame

        handle.stopTracking()
        handle.mouseLocation = { NSPoint(x: 9_999, y: 9_999) }
        handle.mouseDragged(with: event(.leftMouseDragged, at: .zero))
        handle.mouseUp(with: event(.leftMouseUp, at: .zero))

        #expect(window.frame == frameWhenCancelled)
        #expect(finishes == 0)
    }

    @Test("The pointer is an open hand over the overlay and a diagonal arrow over its resize corner")
    func pointerAtRest() {
        #expect(handle.cursor(at: NSPoint(x: 50, y: 30)) === NSCursor.openHand)
        #expect(handle.cursor(at: NSPoint(x: startFrame.width - 5, y: 5)) === OverlayEditHandle.resizeCursor)
        #expect(handle.cursor(at: NSPoint(x: 5, y: 5)) === NSCursor.openHand, "only the bottom-right corner resizes")
    }

    @Test("While dragging, the pointer is a closed hand, or stays the diagonal arrow while resizing")
    func pointerWhileDragging() {
        drag(from: NSPoint(x: 50, y: 30), by: CGVector(dx: 10, dy: 0), release: false)
        #expect(handle.cursor(at: NSPoint(x: 50, y: 30)) === NSCursor.closedHand)
        handle.stopTracking()

        drag(from: NSPoint(x: startFrame.width - 5, y: 5), by: CGVector(dx: 10, dy: -10), release: false)
        #expect(handle.cursor(at: NSPoint(x: 50, y: 30)) === OverlayEditHandle.resizeCursor, "even if the pointer leaves the corner")
    }

    @Test("Going back to an open hand once the mouse is released")
    func pointerAfterDragging() {
        drag(from: NSPoint(x: 50, y: 30), by: CGVector(dx: 10, dy: 0))
        #expect(handle.cursor(at: NSPoint(x: 50, y: 30)) === NSCursor.openHand)
    }

    @Test("The resize pointer has a real image, on every supported macOS version")
    func resizePointerImage() {
        let image = OverlayEditHandle.resizeCursor.image
        #expect(image.size.width > 0 && image.size.height > 0)
    }

    @Test("On macOS 14, which has no diagonal resize pointer, one is drawn, centered on its hot spot")
    func drawnResizePointer() {
        let cursor = OverlayEditHandle.drawnResizeCursor()
        let size = cursor.image.size
        #expect(size == NSSize(width: 20, height: 20))
        #expect(cursor.hotSpot == NSPoint(x: size.width / 2, y: size.height / 2))
    }

    @Test("Accepts the first click, so dragging works without focusing Ringtime first")
    func firstClick() {
        #expect(handle.acceptsFirstMouse(for: nil))
    }
}
