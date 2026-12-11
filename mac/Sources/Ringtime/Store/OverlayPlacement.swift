import AppKit

/// Where a new overlay appears: stacked down the top-left corner of the main screen.
enum OverlayPlacement {
    private static let fallbackScreen = CGRect(x: 0, y: 0, width: 1440, height: 900)
    private static let margin: CGFloat = 40
    private static let topOffset: CGFloat = 60
    private static let rowSpacing: CGFloat = 30
    private static let slotsPerColumn = 8

    static var mainScreen: CGRect { NSScreen.main?.visibleFrame ?? fallbackScreen }

    static func defaultFrame(slot: Int, on screen: CGRect = mainScreen) -> CGRect {
        let size = TimerItem.defaultOverlaySize
        let row = CGFloat(slot % slotsPerColumn)
        let y = screen.maxY - topOffset - size.height - row * (size.height + rowSpacing)
        return CGRect(origin: CGPoint(x: screen.minX + margin, y: y), size: size)
    }
}
