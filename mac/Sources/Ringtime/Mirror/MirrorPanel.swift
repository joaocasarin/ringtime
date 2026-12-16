import AppKit
import IOSurface
import SwiftUI

/// A borderless, see-through, always-on-top window showing one mirror, set up like a timer's overlay panel:
/// clicks pass through to the game except in edit mode, where it is dragged, resized and faded with the wheel.
final class MirrorPanel: NSPanel {
    var onFrameChosen: ((CGRect) -> Void)?
    var onOpacityStep: ((Double) -> Void)?
    var onRemove: (() -> Void)?

    private let content: MirrorContent
    private var editHandle: OverlayEditHandle { content.editHandle }
    private(set) var isEditing = false

    var isBeingDragged: Bool { editHandle.isTracking }

    init(frame: CGRect, area: CGSize) {
        content = MirrorContent(frame: CGRect(origin: .zero, size: frame.size))
        super.init(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        configureWindow()
        contentView = content

        editHandle.resizedSize = { start, deltaX, _ in
            MirrorMetrics.resized(CGRect(origin: .zero, size: start), deltaX: deltaX, area: area).size
        }
        editHandle.onFinish = { [weak self] in
            guard let self else { return }
            self.onFrameChosen?(self.mirrorFrame)
        }
        content.onScroll = { [weak self] direction in
            guard let self, self.isEditing else { return }
            self.onOpacityStep?(direction)
        }
    }

    func setEditing(_ editing: Bool) {
        if !editing { editHandle.stopTracking() }
        isEditing = editing
        ignoresMouseEvents = !editing
        editHandle.stripHeight = editing ? OverlayMetrics.editStripHeight : 0
        content.isEditing = editing
    }

    func show(_ surface: IOSurface?) { content.picture.layer?.contents = surface }

    func setOpacity(_ opacity: Double) { content.picture.alphaValue = opacity }

    func setStripTitle(_ title: String) {
        content.strip.rootView = MirrorStrip(title: title) { [weak self] in self?.onRemove?() }
    }

    /// The window is taller than the mirror while editing, to fit the strip on top.
    func windowFrame(forMirrorFrame mirrorFrame: CGRect) -> CGRect {
        guard isEditing else { return mirrorFrame }
        var windowFrame = mirrorFrame
        windowFrame.size.height += OverlayMetrics.editStripHeight
        return windowFrame
    }

    /// The mirror's own frame, without the strip.
    var mirrorFrame: CGRect {
        guard isEditing else { return frame }
        var mirrorFrame = frame
        mirrorFrame.size.height -= OverlayMetrics.editStripHeight
        return mirrorFrame
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// Lets the mirror go anywhere, even over the menu bar.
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
}

/// The picture under the strip, the edit handle over everything, and the strip on top so its button gets the
/// click. The wheel reaches this view because the edit handle passes it up to its superview.
private final class MirrorContent: NSView {
    let picture = NSView()
    let editHandle = OverlayEditHandle()
    let strip = NSHostingView(rootView: MirrorStrip(title: "", onRemove: {}))
    private static let trackpadStep: CGFloat = 20

    var onScroll: ((Double) -> Void)?
    private var pendingScroll: CGFloat = 0
    var isEditing = false {
        didSet {
            editHandle.isHidden = !isEditing
            strip.isHidden = !isEditing
            picture.layer?.borderWidth = isEditing ? 2 : 0
            needsLayout = true
        }
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        picture.wantsLayer = true
        picture.layer?.contentsGravity = .resize
        picture.layer?.borderColor = NSColor(red: 0x32 / 255, green: 0xE0 / 255, blue: 0xD1 / 255, alpha: 1).cgColor
        strip.sizingOptions = []
        editHandle.isHidden = true
        strip.isHidden = true
        for view in [picture, editHandle, strip] as [NSView] { addSubview(view) }
    }

    required init?(coder: NSCoder) { nil }

    override func layout() {
        super.layout()
        let stripHeight = isEditing ? OverlayMetrics.editStripHeight : 0
        picture.frame = CGRect(x: 0, y: 0, width: bounds.width, height: max(0, bounds.height - stripHeight))
        editHandle.frame = bounds
        strip.frame = CGRect(x: 0, y: bounds.height - stripHeight, width: bounds.width, height: stripHeight)
    }

    /// A mouse wheel moves one step per notch. A trackpad sends many small deltas per gesture, so it moves one
    /// step per stretch of scrolling instead of racing from one end to the other.
    override func scrollWheel(with event: NSEvent) {
        guard event.hasPreciseScrollingDeltas else {
            if event.scrollingDeltaY != 0 { onScroll?(event.scrollingDeltaY) }
            return
        }
        if event.phase == .began { pendingScroll = 0 }
        pendingScroll += event.scrollingDeltaY
        guard abs(pendingScroll) >= Self.trackpadStep else { return }
        onScroll?(pendingScroll)
        pendingScroll = 0
    }
}
