import Foundation
import Testing
@testable import Ringtime

@MainActor
struct TimerItemTests {
    @Test("Counts down the item's duration minus the early warning")
    func countdown() {
        #expect(TimerItem.sample(duration: 600, warnBefore: 10).countdown == 590)
        #expect(TimerItem.sample(duration: 600, warnBefore: 0).countdown == 600)
    }

    @Test("Never counts down less than one second, even if the warning exceeds the duration")
    func countdownHasAFloor() {
        #expect(TimerItem.sample(duration: 30, warnBefore: 30).countdown == 1)
        #expect(TimerItem.sample(duration: 30, warnBefore: 300).countdown == 1)
    }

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

    @Test("Fields missing from an older file get their default value")
    func readsOlderFiles() throws {
        let json = #"[{"id":"8F187388-2647-46F8-9DFF-591C1CCFBBA6","name":"Ring","duration":60}]"#
        let timer = try #require(JSONDecoder.timers.decode([TimerItem].self, from: Data(json.utf8)).first)
        let defaults = TimerItem()

        #expect(timer.id == UUID(uuidString: "8F187388-2647-46F8-9DFF-591C1CCFBBA6"))
        #expect(timer.name == "Ring")
        #expect(timer.duration == 60)
        #expect(timer.warnBefore == defaults.warnBefore)
        #expect(timer.symbol == defaults.symbol)
        #expect(timer.sound == defaults.sound)
        #expect(timer.opacity == defaults.opacity)
        #expect(timer.frame == nil)
        #expect(timer.fireDate == nil)
    }

    @Test("A file that isn't valid timer data is rejected, not silently emptied")
    func rejectsCorruptedData() {
        #expect(throws: (any Error).self) {
            try JSONDecoder.timers.decode([TimerItem].self, from: Data("{oops".utf8))
        }
        #expect(throws: (any Error).self) {
            try JSONDecoder.timers.decode([TimerItem].self, from: Data(#"[{"duration":"ten minutes"}]"#.utf8))
        }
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
