import AppKit

/// Dims every screen and lets the user drag a rectangle over the part to mirror. Esc or a right click cancels.
/// One panel per screen, since screens may have different scales; the selection is kept in screen coordinates
/// and each panel draws its own part of it. An area with no window under it keeps the picker open with a note,
/// so the user can drag again right away.
final class AreaPicker {
    private static let minSide: CGFloat = 4
    private static let escapeKey: UInt16 = 53
    /// The one open now; kept here so it lives until the user is done.
    private static var current: AreaPicker?

    private let accepts: (CGRect) -> Bool
    private let finish: (CGRect?) -> Void
    private var panels: [AreaPickerPanel] = []
    /// Esc cancels whichever screen's panel has the keyboard, so it is watched for the whole app while picking.
    private var escapeMonitor: Any?
    /// The caller waits for exactly one answer, so a second close (Esc and a right click together) does nothing.
    private var isClosed = false
    private(set) var selection: CGRect?
    private(set) var hint = tr(.mirrorPickHint)
    private var dragStart: CGPoint?

    private init(accepts: @escaping (CGRect) -> Bool, finish: @escaping (CGRect?) -> Void) {
        self.accepts = accepts
        self.finish = finish
    }

    /// The chosen area in AppKit screen coordinates, or `nil` when cancelled. An area `accepts` turns down is
    /// not returned: the picker stays open and says there is no window there.
    static func pick(accepts: @escaping (CGRect) -> Bool) async -> CGRect? {
        current?.close(with: nil)
        return await withCheckedContinuation { continuation in
            let picker = AreaPicker(accepts: accepts) { continuation.resume(returning: $0) }
            current = picker
            picker.open()
        }
    }

    private func open() {
        panels = NSScreen.screens.map { AreaPickerPanel(screen: $0, picker: self) }
        escapeMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == Self.escapeKey else { return event }
            self?.cancel()
            return nil
        }
        NSApp.activate(ignoringOtherApps: true)
        for panel in panels { panel.orderFrontRegardless() }
        panels.first { $0.frame.contains(NSEvent.mouseLocation) }?.makeKey() ?? panels.first?.makeKey()
    }

    fileprivate func mouseDown(at point: CGPoint) {
        dragStart = point
        update(selection: CGRect(origin: point, size: .zero))
    }

    fileprivate func mouseDragged(to point: CGPoint) {
        guard let dragStart else { return }
        update(selection: Self.rect(from: dragStart, to: point))
    }

    fileprivate func mouseUp(at point: CGPoint) {
        guard let dragStart else { return }
        self.dragStart = nil
        let area = Self.rect(from: dragStart, to: point)
        update(selection: nil)
        // A click without a drag: nothing to mirror yet, so the user can still drag.
        guard area.width >= Self.minSide, area.height >= Self.minSide else { return }
        guard accepts(area) else {
            hint = tr(.mirrorNoWindow)
            redraw()
            return
        }
        close(with: area)
    }

    fileprivate func cancel() {
        // A right click or Esc in the middle of a drag cancels the drag too.
        dragStart = nil
        close(with: nil)
    }

    private func close(with area: CGRect?) {
        guard !isClosed else { return }
        isClosed = true
        if let escapeMonitor { NSEvent.removeMonitor(escapeMonitor) }
        escapeMonitor = nil
        for panel in panels { panel.orderOut(nil) }
        panels = []
        if Self.current === self { Self.current = nil }
        finish(area)
    }

    private func update(selection: CGRect?) {
        self.selection = selection
        redraw()
    }

    private func redraw() {
        for panel in panels { panel.contentView?.needsDisplay = true }
    }

    private static func rect(from start: CGPoint, to end: CGPoint) -> CGRect {
        CGRect(x: min(start.x, end.x), y: min(start.y, end.y), width: abs(end.x - start.x), height: abs(end.y - start.y))
    }
}

/// Covers one screen for the picker.
private final class AreaPickerPanel: NSPanel {
    init(screen: NSScreen, picker: AreaPicker) {
        super.init(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        level = .screenSaver
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        isReleasedWhenClosed = false
        contentView = AreaPickerView(picker: picker, isMainScreen: screen == NSScreen.screens.first)
    }

    /// Takes key presses, for Esc.
    override var canBecomeKey: Bool { true }

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

private final class AreaPickerView: NSView {
    private static let dim = NSColor.black.withAlphaComponent(0.33)
    private static let teal = NSColor(red: 0x32 / 255, green: 0xE0 / 255, blue: 0xD1 / 255, alpha: 1)
    private static let navy = NSColor(red: 0x0A / 255, green: 0x22 / 255, blue: 0x39 / 255, alpha: 1)
    private static let hintTop: CGFloat = 48

    private weak var picker: AreaPicker?
    /// The hint shows once, at the top of the main screen, where the user looks first.
    private let isMainScreen: Bool

    init(picker: AreaPicker, isMainScreen: Bool) {
        self.picker = picker
        self.isMainScreen = isMainScreen
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { nil }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }

    override func mouseDown(with event: NSEvent) { picker?.mouseDown(at: NSEvent.mouseLocation) }
    override func mouseDragged(with event: NSEvent) { picker?.mouseDragged(to: NSEvent.mouseLocation) }
    override func mouseUp(with event: NSEvent) { picker?.mouseUp(at: NSEvent.mouseLocation) }
    override func rightMouseDown(with event: NSEvent) { picker?.cancel() }

    override func draw(_ dirtyRect: NSRect) {
        Self.dim.setFill()
        bounds.fill()
        if let selection = picker?.selection, let window {
            let local = selection.offsetBy(dx: -window.frame.minX, dy: -window.frame.minY)
            Self.teal.withAlphaComponent(0.2).setFill()
            local.fill()
            Self.teal.setStroke()
            let outline = NSBezierPath(rect: local.insetBy(dx: 1, dy: 1))
            outline.lineWidth = 2
            outline.stroke()
        }
        if isMainScreen, let hint = picker?.hint { drawHint(hint) }
    }

    private func drawHint(_ hint: String) {
        let text = NSAttributedString(string: hint, attributes: [
            .font: NSFont.systemFont(ofSize: 14, weight: .medium),
            .foregroundColor: NSColor.white,
        ])
        let textSize = text.size()
        let box = CGRect(
            x: (bounds.width - textSize.width) / 2 - 14,
            y: bounds.height - Self.hintTop - textSize.height - 16,
            width: textSize.width + 28,
            height: textSize.height + 16
        )
        Self.navy.setFill()
        NSBezierPath(roundedRect: box, xRadius: 8, yRadius: 8).fill()
        text.draw(at: CGPoint(x: box.minX + 14, y: box.minY + 8))
    }
}
