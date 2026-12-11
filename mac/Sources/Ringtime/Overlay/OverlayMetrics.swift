import CoreGraphics

enum OverlayMetrics {
    /// Height of the strip that shows a timer's shortcuts above its overlay in edit mode.
    /// It is never part of the saved frame.
    static let editStripHeight: CGFloat = 22
    /// Size of the bottom-right corner that resizes the overlay in edit mode.
    static let resizeGripSize: CGFloat = 18

    /// Overlay heights: large enough to read, small enough not to cover the game.
    /// The text is half the height, so 14 to 60 points.
    static let heightRange: ClosedRange<CGFloat> = 28...120
    /// Width as a multiple of the height: at least room for the icon and "59:59" at full size,
    /// at most some spare room.
    static let widthToHeightRange: ClosedRange<CGFloat> = 2.5...5

    /// The nearest size within the limits. The height sets the text size, so it is limited first.
    static func allowedSize(_ size: CGSize) -> CGSize {
        let height = size.height.clamped(to: heightRange)
        let widths = (height * widthToHeightRange.lowerBound)...(height * widthToHeightRange.upperBound)
        return CGSize(width: size.width.clamped(to: widths), height: height)
    }

    /// The same frame resized within the limits, keeping its top-left corner in place.
    static func allowedFrame(_ frame: CGRect) -> CGRect {
        let size = allowedSize(frame.size)
        return CGRect(x: frame.minX, y: frame.maxY - size.height, width: size.width, height: size.height)
    }
}
