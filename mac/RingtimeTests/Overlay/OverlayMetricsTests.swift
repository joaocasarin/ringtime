import CoreGraphics
import Testing
@testable import Ringtime

@MainActor
struct OverlayMetricsTests {
    private let heights = OverlayMetrics.heightRange
    private let ratios = OverlayMetrics.widthToHeightRange

    @Test("A size within the limits is kept as it is")
    func keepsAllowedSizes() {
        #expect(OverlayMetrics.allowedSize(TimerItem.defaultOverlaySize) == TimerItem.defaultOverlaySize)
        let size = CGSize(width: 300, height: 100)
        #expect(OverlayMetrics.allowedSize(size) == size)
    }

    @Test("Never so small that the time can't be read")
    func minimum() {
        let size = OverlayMetrics.allowedSize(CGSize(width: 1, height: 1))
        #expect(size == CGSize(width: heights.lowerBound * ratios.lowerBound, height: heights.lowerBound))
    }

    @Test("Never so large that it covers the game")
    func maximum() {
        let size = OverlayMetrics.allowedSize(CGSize(width: 5_000, height: 5_000))
        #expect(size == CGSize(width: heights.upperBound * ratios.upperBound, height: heights.upperBound))
    }

    @Test("Never so narrow for its height that only the icon fits")
    func notTooNarrow() {
        // Ringtime once saved a nearly square 521 × 474 overlay, where the countdown vanished.
        let size = OverlayMetrics.allowedSize(CGSize(width: 521, height: 474))
        #expect(size.height == heights.upperBound)
        #expect(size.width == 521)
        #expect(OverlayMetrics.allowedSize(CGSize(width: 60, height: 50)) == CGSize(width: 50 * ratios.lowerBound, height: 50))
    }

    @Test("Never so wide for its height that it's mostly empty")
    func notTooWide() {
        #expect(OverlayMetrics.allowedSize(CGSize(width: 900, height: 40)) == CGSize(width: 40 * ratios.upperBound, height: 40))
    }

    @Test("Resizing a frame into the limits keeps its top-left corner in place")
    func keepsTopLeftCorner() {
        let frame = CGRect(x: 100, y: 200, width: 521, height: 474)
        let allowed = OverlayMetrics.allowedFrame(frame)
        #expect(allowed.minX == frame.minX)
        #expect(allowed.maxY == frame.maxY)
        #expect(allowed.size == OverlayMetrics.allowedSize(frame.size))
    }
}
