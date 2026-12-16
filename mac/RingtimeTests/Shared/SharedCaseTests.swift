import CoreGraphics
import Foundation
import Testing
@testable import Ringtime

/// The behavior every Ringtime app shares, from `shared/test-cases/`.
@MainActor
struct SharedCaseTests {
    // MARK: Formatting and countdown

    nonisolated struct TimeFormatCase: Decodable, Sendable, CustomTestStringConvertible {
        let seconds: Double
        let text: String
        var testDescription: String { "\(seconds) s" }
    }

    @Test("Time text", arguments: SharedCases.load([TimeFormatCase].self, from: "time-format.json"))
    func timeFormat(_ testCase: TimeFormatCase) {
        #expect(TimeFormat.string(testCase.seconds) == testCase.text)
    }

    nonisolated struct CountdownCase: Decodable, Sendable, CustomTestStringConvertible {
        let duration, warnBefore, countdown: Double
        var testDescription: String { "\(duration) s, \(warnBefore) s early" }
    }

    @Test("Countdown", arguments: SharedCases.load([CountdownCase].self, from: "countdown.json"))
    func countdown(_ testCase: CountdownCase) {
        #expect(TimerItem.sample(duration: testCase.duration, warnBefore: testCase.warnBefore).countdown == testCase.countdown)
    }

    // MARK: Overlays

    nonisolated struct SizeLimits: Decodable, Sendable {
        struct Size: Decodable, Sendable {
            let width, height: Double
            var cgSize: CGSize { CGSize(width: width, height: height) }
        }

        struct SizeCase: Decodable, Sendable, CustomTestStringConvertible {
            let requested, allowed: Size
            var testDescription: String { "\(requested.width) × \(requested.height)" }
        }

        struct FrameCase: Decodable, Sendable {
            let saved, shown: SharedCases.Rect
        }

        let sizes: [SizeCase]
        let frames: [FrameCase]
    }

    @Test("Overlay size limits", arguments: SharedCases.load(SizeLimits.self, from: "overlay-size-limits.json").sizes)
    func sizeLimits(_ testCase: SizeLimits.SizeCase) {
        #expect(OverlayMetrics.allowedSize(testCase.requested.cgSize) == testCase.allowed.cgSize)
    }

    @Test("A frame saved outside the limits is shown within them, from its top-left corner")
    func frameLimits() {
        for testCase in SharedCases.load(SizeLimits.self, from: "overlay-size-limits.json").frames {
            #expect(OverlayMetrics.allowedFrame(testCase.saved.macRect) == testCase.shown.macRect)
        }
    }

    nonisolated struct Placement: Decodable, Sendable {
        struct Case: Decodable, Sendable, CustomTestStringConvertible {
            let area: SharedCases.Rect
            let slot: Int
            let frame: SharedCases.Rect
            var testDescription: String { "slot \(slot) at \(area.left), \(area.top)" }
        }

        let cases: [Case]
    }

    // MARK: Mirrors

    /// The shared cases are in physical pixels with a screen scale; the Mac works in points, so positions and
    /// mouse movements are divided by the scale. Sizes are already in points.
    nonisolated struct MirrorMetricsFile: Decodable, Sendable {
        struct Size: Decodable, Sendable {
            let width, height: Double
        }

        struct ResizeCase: Decodable, Sendable, CustomTestStringConvertible {
            let start: SharedCases.Rect
            let deltaX: Double
            let scale: Double
            let area: Size
            let frame: SharedCases.Rect
            var testDescription: String { "\(start.width) wide, +\(deltaX) at \(scale)x" }
        }

        struct StartCase: Decodable, Sendable, CustomTestStringConvertible {
            let work: SharedCases.Rect
            let scale: Double
            let picked: Size
            let frame: SharedCases.Rect
            var testDescription: String { "\(picked.width) × \(picked.height) at \(scale)x" }
        }

        let resize: [ResizeCase]
        let start: [StartCase]
    }

    @Test("Resizing a mirror", arguments: SharedCases.load(MirrorMetricsFile.self, from: "mirror-metrics.json").resize)
    func mirrorResize(_ testCase: MirrorMetricsFile.ResizeCase) {
        let resized = MirrorMetrics.resized(
            testCase.start.inPoints(scale: testCase.scale).macRect,
            deltaX: testCase.deltaX / testCase.scale,
            area: CGSize(width: testCase.area.width, height: testCase.area.height)
        )
        #expect(resized == testCase.frame.inPoints(scale: testCase.scale).macRect)
    }

    @Test("Where a new mirror appears", arguments: SharedCases.load(MirrorMetricsFile.self, from: "mirror-metrics.json").start)
    func mirrorStart(_ testCase: MirrorMetricsFile.StartCase) {
        let work = testCase.work
        let screen = SharedCases.Rect(
            left: work.left / testCase.scale, top: work.top / testCase.scale,
            width: work.width / testCase.scale, height: work.height / testCase.scale
        )
        let picked = CGSize(width: testCase.picked.width / testCase.scale, height: testCase.picked.height / testCase.scale)
        #expect(
            MirrorMetrics.startFrame(on: screen.macRect, picked: picked) == testCase.frame.inPoints(scale: testCase.scale).macRect
        )
    }

    @Test("Where new overlays appear", arguments: SharedCases.load(Placement.self, from: "overlay-placement.json").cases)
    func placement(_ testCase: Placement.Case) {
        #expect(OverlayPlacement.defaultFrame(slot: testCase.slot, on: testCase.area.macRect) == testCase.frame.macRect)
    }

    // MARK: Editor choices

    nonisolated struct Options: Decodable, Sendable {
        let symbols: [String]
        let sounds: [String]
    }

    @Test("The editor offers the shared icons and sounds, in the same order")
    func options() {
        let options = SharedCases.load(Options.self, from: "timer-options.json")
        #expect(TimerIcon.choices == options.symbols)
        #expect(TimerSound.choices == options.sounds)
    }

    // MARK: Timers file

    nonisolated struct TimerFile: Decodable, Sendable {
        struct Frame: Decodable, Sendable {
            let x, y, width, height: Double
        }

        struct Timer: Decodable, Sendable {
            let id, name, symbol, sound: String
            let duration, warnBefore, opacity: Double
            let frame: Frame?
            let fireDate: String?
        }

        struct ReadCase: Decodable, Sendable, CustomTestStringConvertible {
            let name: String
            let contents: String
            let timers: [Timer]?
            let unreadable: Bool?
            var testDescription: String { name }
        }

        struct WriteCase: Decodable, Sendable {
            let id: String
            let fireDateUnixSeconds: Double
            let writtenId, writtenFireDate: String
        }

        let read: [ReadCase]
        let write: [WriteCase]
    }

    @Test("Reading timers.json", arguments: SharedCases.load(TimerFile.self, from: "timer-file.json").read)
    func readFile(_ testCase: TimerFile.ReadCase) throws {
        let folder = TemporaryFolder()
        let storage = TimerStorage(folder: folder.url)
        try Data(testCase.contents.utf8).write(to: storage.fileURL)

        let timers = storage.load()

        if testCase.unreadable == true {
            #expect(timers.isEmpty)
            let backup = try #require(folder.fileNames.first { $0.hasPrefix("timers-unreadable-") })
            #expect(try String(contentsOf: folder.file(backup), encoding: .utf8) == testCase.contents)
            return
        }
        let expected = try #require(testCase.timers)
        try #require(timers.count == expected.count)
        for (timer, expected) in zip(timers, expected) {
            #expect(timer.id.uuidString == expected.id)
            #expect(timer.name == expected.name)
            #expect(timer.symbol == expected.symbol)
            #expect(timer.duration == expected.duration)
            #expect(timer.warnBefore == expected.warnBefore)
            #expect(timer.sound == expected.sound)
            #expect(timer.opacity == expected.opacity)
            #expect(timer.frame?.x == expected.frame?.x)
            #expect(timer.frame?.y == expected.frame?.y)
            #expect(timer.frame?.width == expected.frame?.width)
            #expect(timer.frame?.height == expected.frame?.height)
            #expect(timer.fireDate.map { ISO8601DateFormatter().string(from: $0) } == expected.fireDate)
        }
    }

    @Test("Writing timers.json")
    func writeFile() throws {
        for testCase in SharedCases.load(TimerFile.self, from: "timer-file.json").write {
            let folder = TemporaryFolder()
            let storage = TimerStorage(folder: folder.url)
            var timer = TimerItem.sample(fireDate: Date(timeIntervalSince1970: testCase.fireDateUnixSeconds))
            timer.id = try #require(UUID(uuidString: testCase.id))

            storage.save([timer])

            let written = try JSONSerialization.jsonObject(with: Data(contentsOf: storage.fileURL)) as? [[String: Any]]
            let saved = try #require(written?.first)
            #expect(saved["id"] as? String == testCase.writtenId)
            #expect(saved["fireDate"] as? String == testCase.writtenFireDate)
        }
    }

    // MARK: Scenarios

    nonisolated struct Scenarios: Decodable, Sendable {
        struct Scenario: Decodable, Sendable, CustomTestStringConvertible {
            let name: String
            let timers: [Timer]
            let steps: [Step]
            var testDescription: String { name }
        }

        struct Timer: Decodable, Sendable {
            let duration, warnBefore: Double
        }

        struct Step: Decodable, Sendable {
            let at: Double
            let action: String?
            let timer: Int?
            let duration: Double?
            let expect: Expectation?

            enum CodingKeys: String, CodingKey {
                case at, timer, duration, expect
                case action = "do"
            }
        }

        struct Expectation: Decodable, Sendable {
            let timer: Int?
            let state: String?
            let remaining: Double?
            let alerts, dismissed, count: Int?
        }

        let scenarios: [Scenario]
    }

    private final class ScenarioClock {
        var now: Date
        init(_ now: Date) { self.now = now }
    }

    @Test("Timer scenarios", arguments: SharedCases.load(Scenarios.self, from: "timer-scenarios.json").scenarios)
    func scenario(_ scenario: Scenarios.Scenario) throws {
        let folder = TemporaryFolder()
        let storage = TimerStorage(folder: folder.url)
        storage.save(scenario.timers.map { TimerItem.sample(duration: $0.duration, warnBefore: $0.warnBefore) })
        let start = Date(timeIntervalSince1970: 1_796_760_000)
        let clock = ScenarioClock(start)
        let store = TimerStore(storage: storage, clock: { clock.now })
        var alerts = 0
        var dismissed = 0
        store.onTimeUp = { _ in alerts += 1 }
        store.onAlertDismissed = { _ in dismissed += 1 }
        defer { store.saveNow() } // Writes now, while the folder still exists.

        for step in scenario.steps {
            clock.now = start.addingTimeInterval(step.at)
            if let action = step.action {
                let id = try #require(step.timer.map { store.timers[$0].id })
                switch action {
                case "restart": store.restart(id)
                case "stop": store.stop(id)
                case "toggle": store.toggle(index: try #require(step.timer))
                case "remove": store.remove(id)
                case "edit":
                    store.beginEdit(id)
                    var draft = try #require(store.draft)
                    if let duration = step.duration { draft.item.duration = duration }
                    store.commit(draft)
                case "editRemoved":
                    store.beginEdit(id)
                    let draft = try #require(store.draft)
                    store.remove(id)
                    store.commit(draft)
                default: Issue.record("Unknown action \(action)")
                }
            }
            store.tick(at: clock.now)

            guard let expect = step.expect else { continue }
            let moment = Comment(rawValue: "at \(step.at) s")
            if let count = expect.count { #expect(store.timers.count == count, moment) }
            if let expected = expect.alerts { #expect(alerts == expected, moment) }
            if let expected = expect.dismissed { #expect(dismissed == expected, moment) }
            if let index = expect.timer {
                let timer = try #require(store.timers.indices.contains(index) ? store.timers[index] : nil, moment)
                if let state = expect.state { #expect(Self.state(of: timer, at: clock.now) == state, moment) }
                if let remaining = expect.remaining { #expect(timer.remaining(at: clock.now) == remaining, moment) }
            }
        }
    }

    private static func state(of timer: TimerItem, at now: Date) -> String {
        if timer.isTimeUp(at: now) { return "timesUp" }
        return timer.isRunning ? "running" : "stopped"
    }
}
