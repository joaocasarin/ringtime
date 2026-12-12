import CoreGraphics
import Foundation

struct TimerItem: Codable, Identifiable, Equatable {
    static let opacityRange: ClosedRange<Double> = 0.15...1
    static let defaultOverlaySize = CGSize(width: 170, height: 56)

    var id = UUID()
    var name = "New timer"
    var symbol = TimerIcon.choices[0]
    /// How long the in-game item lasts, in seconds.
    var duration: TimeInterval = 600
    /// The timer hits zero this many seconds before the item runs out.
    var warnBefore: TimeInterval = 0
    var sound = TimerSound.choices[0]
    var opacity: Double = 0.8
    var frame: OverlayFrame?
    /// When the timer hits zero; `nil` while stopped.
    var fireDate: Date?

    /// At least 1 second, even when the warning is longer than the item.
    var countdown: TimeInterval { max(1, duration - warnBefore) }

    var isRunning: Bool { fireDate != nil }

    func remaining(at now: Date) -> TimeInterval {
        guard let fireDate else { return countdown }
        return max(0, fireDate.timeIntervalSince(now))
    }

    func isTimeUp(at now: Date) -> Bool {
        guard let fireDate else { return false }
        return fireDate <= now
    }
}

extension TimerItem {
    /// Fields missing from the saved file get their default value, so adding a field never
    /// makes older timers unreadable.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = TimerItem()
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? defaults.id
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? defaults.name
        symbol = try container.decodeIfPresent(String.self, forKey: .symbol) ?? defaults.symbol
        duration = try container.decodeIfPresent(TimeInterval.self, forKey: .duration) ?? defaults.duration
        warnBefore = try container.decodeIfPresent(TimeInterval.self, forKey: .warnBefore) ?? defaults.warnBefore
        sound = try container.decodeIfPresent(String.self, forKey: .sound) ?? defaults.sound
        opacity = try container.decodeIfPresent(Double.self, forKey: .opacity) ?? defaults.opacity
        frame = try container.decodeIfPresent(OverlayFrame.self, forKey: .frame)
        fireDate = try container.decodeIfPresent(Date.self, forKey: .fireDate)
    }
}
