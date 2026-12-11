import AppKit
import Testing
@testable import Ringtime

@MainActor
struct TimerOptionsTests {
    @Test("Every icon offered is a real SF Symbol, listed once")
    func icons() {
        #expect(Set(TimerIcon.choices).count == TimerIcon.choices.count)
        for symbol in TimerIcon.choices {
            #expect(NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil, "\(symbol) doesn't exist")
        }
    }

    @Test("Every sound offered exists on macOS, listed once")
    func sounds() {
        #expect(Set(TimerSound.choices).count == TimerSound.choices.count)
        for sound in TimerSound.choices {
            #expect(NSSound(named: sound) != nil, "\(sound) doesn't exist")
        }
    }
}
