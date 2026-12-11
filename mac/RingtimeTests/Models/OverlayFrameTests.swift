import Foundation
import CoreGraphics
import Testing
@testable import Ringtime

@MainActor
struct OverlayFrameTests {
    @Test("Stores whole points, rounding to the nearest")
    func rounds() {
        let frame = OverlayFrame(CGRect(x: 10.4, y: 20.6, width: 170.5, height: 55.49))
        #expect(frame.rect == CGRect(x: 10, y: 21, width: 171, height: 55))
    }

    @Test("Converts back to the same rectangle when already whole")
    func roundTrip() {
        let rect = CGRect(x: -120, y: 880, width: 70, height: 26)
        #expect(OverlayFrame(rect).rect == rect)
    }

    @Test("Equal frames compare equal, so unchanged positions aren't saved again")
    func equality() {
        let rect = CGRect(x: 1, y: 2, width: 3, height: 4)
        #expect(OverlayFrame(rect) == OverlayFrame(rect.offsetBy(dx: 0.2, dy: -0.2)))
        #expect(OverlayFrame(rect) != OverlayFrame(rect.offsetBy(dx: 1, dy: 0)))
    }
}
