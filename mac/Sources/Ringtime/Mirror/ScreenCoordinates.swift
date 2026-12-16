import AppKit

/// AppKit puts the origin at the bottom-left corner of the main screen with y growing up; the window list and
/// screen capture put it at the top-left corner with y growing down. Both use the main screen's height.
enum ScreenCoordinates {
    static func topLeft(_ rect: CGRect, mainScreenHeight: CGFloat = mainScreenHeight) -> CGRect {
        CGRect(x: rect.minX, y: mainScreenHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    /// The screen at the origin, which both systems measure from; not necessarily the one with the key window.
    static var mainScreenHeight: CGFloat { NSScreen.screens.first?.frame.height ?? 0 }
}
