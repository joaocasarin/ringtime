import CoreGraphics

/// An overlay's position and size in screen coordinates (origin at the bottom-left corner).
struct OverlayFrame: Codable, Equatable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double

    init(_ rect: CGRect) {
        x = rect.origin.x.rounded()
        y = rect.origin.y.rounded()
        width = rect.size.width.rounded()
        height = rect.size.height.rounded()
    }

    var rect: CGRect { CGRect(x: x, y: y, width: width, height: height) }
}
