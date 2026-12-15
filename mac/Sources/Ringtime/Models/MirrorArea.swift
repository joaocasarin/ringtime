import CoreGraphics

/// The mirrored part of a window, in points from the window's top-left corner,
/// so the mirror follows the window wherever it moves.
struct MirrorArea: Codable, Equatable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double

    var rect: CGRect { CGRect(x: x, y: y, width: width, height: height) }
    var size: CGSize { CGSize(width: width, height: height) }
}
