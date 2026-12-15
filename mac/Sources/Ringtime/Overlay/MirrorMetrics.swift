import CoreGraphics

enum MirrorMetrics {
    /// Ring and amulet slots are tiny, so a new mirror starts larger than the area it shows.
    static let startZoom: CGFloat = 2
    static let minWidth: CGFloat = 16
    static let opacityStep = 0.1

    /// The frame after dragging the bottom-right corner by `deltaX` points. The width follows the mouse and the
    /// height follows the area, so the mirror never looks stretched. The top-left corner stays in place
    /// (screen y grows upward).
    static func resized(_ start: CGRect, deltaX: CGFloat, area: CGSize) -> CGRect {
        let width = max(minWidth, start.width + deltaX).rounded()
        let height = (width * area.height / area.width).rounded()
        return CGRect(x: start.minX, y: start.maxY - height, width: width, height: height)
    }

    /// A new mirror, centered on the usable area of the screen it was picked on.
    static func startFrame(on screen: CGRect, picked: CGSize) -> CGRect {
        let size = CGSize(width: (picked.width * startZoom).rounded(), height: (picked.height * startZoom).rounded())
        return centered(size, on: screen)
    }

    static func centered(_ size: CGSize, on screen: CGRect) -> CGRect {
        CGRect(
            x: screen.minX + ((screen.width - size.width) / 2).rounded(),
            y: screen.minY + ((screen.height - size.height) / 2).rounded(),
            width: size.width,
            height: size.height
        )
    }

    /// One wheel notch moves to the next step, so the opacity always lands on a round percentage.
    static func stepOpacity(_ current: Double, wheelDirection: Double) -> Double {
        let direction: Double = wheelDirection > 0 ? 1 : wheelDirection < 0 ? -1 : 0
        let steps = (current / opacityStep).rounded() + direction
        return ((steps * opacityStep * 100).rounded() / 100).clamped(to: MirrorItem.opacityRange)
    }
}
