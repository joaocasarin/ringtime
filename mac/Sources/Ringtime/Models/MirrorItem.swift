import Foundation

/// One mirror as saved. The source is an app and a window title, not a window number, which dies with the
/// window: that is what lets a reopened app be mirrored again.
struct MirrorItem: Codable, Identifiable, Equatable {
    /// Faint enough to see the game through, still enough to find the mirror.
    static let opacityRange: ClosedRange<Double> = 0.2...1

    var id: UUID
    /// The app's bundle identifier.
    var program: String
    /// The window title when the area was picked; it tells apart two windows of the same app.
    var title: String
    var area: MirrorArea
    var frame: OverlayFrame
    var opacity: Double
    var onlyWithSourceInFront: Bool

    init(
        id: UUID = UUID(), program: String, title: String, area: MirrorArea, frame: OverlayFrame,
        opacity: Double = 1, onlyWithSourceInFront: Bool = false
    ) {
        self.id = id
        self.program = program
        self.title = title
        self.area = area
        self.frame = frame
        self.opacity = opacity
        self.onlyWithSourceInFront = onlyWithSourceInFront
    }
}

extension MirrorItem {
    /// The source and the frames have no sensible default, so a mirror without them makes the file unreadable.
    /// The rest falls back to defaults, so a file written before an option existed keeps working.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        program = try container.decode(String.self, forKey: .program)
        title = try container.decode(String.self, forKey: .title)
        area = try container.decode(MirrorArea.self, forKey: .area)
        frame = try container.decode(OverlayFrame.self, forKey: .frame)
        opacity = try container.decodeIfPresent(Double.self, forKey: .opacity) ?? 1
        onlyWithSourceInFront = try container.decodeIfPresent(Bool.self, forKey: .onlyWithSourceInFront) ?? false
        // An empty area has no shape to keep when resizing.
        guard area.width > 0, area.height > 0 else {
            throw DecodingError.dataCorruptedError(forKey: .area, in: container, debugDescription: "The area is empty.")
        }
    }
}
