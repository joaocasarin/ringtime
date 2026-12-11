import Foundation
import Testing
@testable import Ringtime

@MainActor
struct FormattingTests {
    @Test("Shows minutes and seconds, or hours when needed", arguments: [
        (0.0, "0:00"),
        (5, "0:05"),
        (59, "0:59"),
        (60, "1:00"),
        (590, "9:50"),
        (3_599, "59:59"),
        (3_600, "1:00:00"),
        (3_723, "1:02:03"),
        (6_000_000, "1666:40:00"),
    ])
    func time(seconds: Double, expected: String) {
        #expect(TimeFormat.string(seconds) == expected)
    }

    @Test("Rounds partial seconds up, so a timer only shows 0:00 when it really hit zero")
    func timeRoundsUp() {
        #expect(TimeFormat.string(0.2) == "0:01")
        #expect(TimeFormat.string(59.1) == "1:00")
        #expect(TimeFormat.string(589.999) == "9:50")
    }

    @Test("Shows opacity as a whole percentage", arguments: [
        (0.15, "15%"), (0.6, "60%"), (0.761, "76%"), (1.0, "100%"),
    ])
    func percent(fraction: Double, expected: String) {
        #expect(PercentFormat.string(fraction) == expected)
    }

    @Test("Clamps values to a range")
    func clamped() {
        #expect(5.clamped(to: 0...10) == 5)
        #expect((-3).clamped(to: 0...10) == 0)
        #expect(42.clamped(to: 0...10) == 10)
        #expect(0.05.clamped(to: 0.15...1) == 0.15)
        #expect(Int.max.clamped(to: 0...99_999) == 99_999)
    }
}
