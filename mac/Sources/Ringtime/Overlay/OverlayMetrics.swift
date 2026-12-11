import CoreGraphics

enum OverlayMetrics {
    /// Height of the strip that shows a timer's shortcuts above its overlay in edit mode.
    /// It is never part of the saved frame.
    static let editStripHeight: CGFloat = 22
    static let minWidth: CGFloat = 70
    static let minHeight: CGFloat = 26
    /// Size of the bottom-right corner that resizes the overlay in edit mode.
    static let resizeGripSize: CGFloat = 18
}
