import Foundation
import Testing
@testable import Ringtime

@MainActor
struct TimerItemTests {
    @Test("A stopped timer shows its full countdown and is never time's up")
    func stoppedTimer() {
        let timer = TimerItem.sample(fireDate: nil)
        #expect(!timer.isRunning)
        #expect(timer.remaining(at: .now) == timer.countdown)
        #expect(!timer.isTimeUp(at: .distantFuture))
    }

    @Test("A running timer counts down to its fire date and stops at zero")
    func runningTimer() {
        let start = Date(timeIntervalSinceReferenceDate: 1_000)
        let timer = TimerItem.sample(fireDate: start.addingTimeInterval(590))

        #expect(timer.isRunning)
        #expect(timer.remaining(at: start) == 590)
        #expect(timer.remaining(at: start.addingTimeInterval(90)) == 500)
        #expect(timer.remaining(at: start.addingTimeInterval(9_999)) == 0)
    }

    @Test("Time's up exactly at the fire date, not a moment before")
    func timeUpBoundary() {
        let fireDate = Date(timeIntervalSinceReferenceDate: 5_000)
        let timer = TimerItem.sample(fireDate: fireDate)

        #expect(!timer.isTimeUp(at: fireDate.addingTimeInterval(-0.001)))
        #expect(timer.isTimeUp(at: fireDate))
        #expect(timer.isTimeUp(at: fireDate.addingTimeInterval(60)))
    }

    @Test("Saving and reading back gives the same timers")
    func roundTrip() throws {
        let timers = [
            TimerItem.sample(name: "Ring", fireDate: Date(timeIntervalSince1970: 1_800_000_000)),
            TimerItem.sample(name: "Amulet", duration: 1_200, warnBefore: 15, frame: nil),
        ]
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601

        let decoded = try JSONDecoder.timers.decode([TimerItem].self, from: encoder.encode(timers))
        #expect(decoded == timers)
    }

    @Test("Default values are the ones the editor offers first")
    func defaults() {
        let timer = TimerItem()
        #expect(timer.symbol == TimerIcon.choices.first)
        #expect(timer.sound == TimerSound.choices.first)
        #expect(TimerItem.opacityRange.contains(timer.opacity))
        #expect(!timer.isRunning)
    }

    @Test("Each new timer gets its own identity")
    func uniqueIDs() {
        #expect(TimerItem().id != TimerItem().id)
        #expect(EditorDraft(item: .sample(), isNew: true).id != EditorDraft(item: .sample(), isNew: true).id)
    }
}
