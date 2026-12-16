import CoreGraphics
import Foundation

/// Reads the cases in `shared/test-cases/`, which every Ringtime app runs.
/// They are found from this file's path, so they are read straight from the repository without being added to the project.
nonisolated enum SharedCases {
    static let folder = URL(filePath: #filePath)
        .deletingLastPathComponent() // Support
        .deletingLastPathComponent() // RingtimeTests
        .deletingLastPathComponent() // mac
        .deletingLastPathComponent()
        .appending(path: "shared/test-cases")

    static func load<Cases: Decodable>(_ type: Cases.Type, from file: String) -> Cases {
        do {
            return try JSONDecoder().decode(type, from: Data(contentsOf: folder.appending(path: file)))
        } catch {
            fatalError("Can't read shared/test-cases/\(file): \(error)")
        }
    }

    /// A rectangle in the shared cases: top-left origin, y growing down.
    struct Rect: Decodable, Sendable {
        let left, top, width, height: Double

        /// The same rectangle in macOS screen coordinates (bottom-left origin, y growing up), mirrored around y = 0.
        var macRect: CGRect { CGRect(x: left, y: -(top + height), width: width, height: height) }

        /// A frame of the shared cases, whose position is in physical pixels and size in points, all in points.
        func inPoints(scale: Double) -> Rect { Rect(left: left / scale, top: top / scale, width: width, height: height) }
    }
}
