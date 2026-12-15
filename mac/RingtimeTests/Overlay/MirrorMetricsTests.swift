import CoreGraphics
import Testing
@testable import Ringtime

@MainActor
struct MirrorMetricsTests {
    private let square = CGSize(width: 32, height: 32)

    @Test("Resizing keeps the area's shape and the top-left corner")
    func keepsShape() {
        let start = CGRect(x: 10, y: 500, width: 80, height: 40)
        let resized = MirrorMetrics.resized(start, deltaX: 40, area: CGSize(width: 40, height: 20))
        #expect(resized == CGRect(x: 10, y: 480, width: 120, height: 60))
    }

    @Test("Resizing stops at the minimum width")
    func minimumWidth() {
        let resized = MirrorMetrics.resized(CGRect(x: -300, y: 40, width: 64, height: 64), deltaX: -5000, area: square)
        #expect(resized == CGRect(x: -300, y: 88, width: 16, height: 16))
    }

    @Test("A new mirror is twice the picked size, centered on the screen")
    func startFrame() {
        let frame = MirrorMetrics.startFrame(on: CGRect(x: 0, y: 0, width: 1000, height: 800), picked: square)
        #expect(frame == CGRect(x: 468, y: 368, width: 64, height: 64))
    }

    @Test("Centering works on a screen left of and below the main one")
    func centeredOnAnotherScreen() {
        let frame = MirrorMetrics.centered(CGSize(width: 100, height: 50), on: CGRect(x: -1500, y: -900, width: 1500, height: 900))
        #expect(frame == CGRect(x: -800, y: -475, width: 100, height: 50))
    }

    @Test(
        "The wheel steps the opacity within its limits",
        arguments: [(0.7, 1.0, 0.8), (0.7, -1.0, 0.6), (0.53, 3.5, 0.6), (1, 1, 1), (0.2, -1, 0.2)]
    )
    func stepsOpacity(current: Double, wheel: Double, expected: Double) {
        #expect(MirrorMetrics.stepOpacity(current, wheelDirection: wheel) == expected)
    }
}
