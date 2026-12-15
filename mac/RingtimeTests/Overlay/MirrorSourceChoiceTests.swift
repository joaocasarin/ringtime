import Testing
@testable import Ringtime

@MainActor
struct MirrorSourceChoiceTests {
    @Test("The same title wins, even behind another window")
    func sameTitle() {
        let windows = [(window: 1, title: "Tibia - Knight"), (window: 2, title: "Tibia - Druid")]
        #expect(MirrorSourceChoice.pick(windows, title: "Tibia - Druid") == 2)
    }

    @Test("Without the same title, the front window")
    func frontWindow() {
        let windows = [(window: 1, title: "Tibia - Paladin"), (window: 2, title: "Tibia - Druid")]
        #expect(MirrorSourceChoice.pick(windows, title: "Tibia - Knight") == 1)
    }

    @Test("No window gives nil")
    func none() {
        #expect(MirrorSourceChoice.pick([(window: Int, title: String)](), title: "Tibia") == nil)
    }
}
