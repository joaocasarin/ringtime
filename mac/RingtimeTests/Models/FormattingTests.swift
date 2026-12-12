import Foundation
import Testing
@testable import Ringtime

@MainActor
struct FormattingTests {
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
