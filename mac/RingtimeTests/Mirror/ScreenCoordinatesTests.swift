import CoreGraphics
import Testing
@testable import Ringtime

/// AppKit measures from the bottom-left of the main screen; the window list and capture from its top-left.
@MainActor
struct ScreenCoordinatesTests {
    private let mainScreenHeight: CGFloat = 900

    @Test("A rectangle on the main screen keeps its x and flips its y")
    func mainScreen() {
        let appKit = CGRect(x: 100, y: 700, width: 50, height: 40)
        #expect(ScreenCoordinates.topLeft(appKit, mainScreenHeight: mainScreenHeight) == CGRect(x: 100, y: 160, width: 50, height: 40))
    }

    @Test("A rectangle on a screen above the main one gets a negative y")
    func screenAbove() {
        let appKit = CGRect(x: -300, y: 1000, width: 64, height: 100)
        #expect(ScreenCoordinates.topLeft(appKit, mainScreenHeight: mainScreenHeight) == CGRect(x: -300, y: -200, width: 64, height: 100))
    }

    @Test("A rectangle on a screen below the main one ends past its height")
    func screenBelow() {
        let appKit = CGRect(x: 0, y: -500, width: 30, height: 20)
        #expect(ScreenCoordinates.topLeft(appKit, mainScreenHeight: mainScreenHeight) == CGRect(x: 0, y: 1380, width: 30, height: 20))
    }

    @Test("Converting twice gives the rectangle back, so the same function works both ways")
    func roundTrip() {
        let appKit = CGRect(x: 12, y: 345, width: 67, height: 89)
        let topLeft = ScreenCoordinates.topLeft(appKit, mainScreenHeight: mainScreenHeight)
        #expect(ScreenCoordinates.topLeft(topLeft, mainScreenHeight: mainScreenHeight) == appKit)
    }
}
