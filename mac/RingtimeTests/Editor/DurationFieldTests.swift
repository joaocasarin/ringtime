import Foundation
import Testing
@testable import Ringtime

@MainActor
struct DurationFieldTests {
    @Test("Changing minutes keeps the seconds")
    func setsMinutes() {
        #expect(DurationField.duration(10 * 60 + 15, settingMinutes: 20) == 20 * 60 + 15)
        #expect(DurationField.duration(45, settingMinutes: 0) == 45)
    }

    @Test("Changing seconds keeps the minutes")
    func setsSeconds() {
        #expect(DurationField.duration(10 * 60 + 15, settingSeconds: 40) == 10 * 60 + 40)
        #expect(DurationField.duration(10 * 60 + 15, settingSeconds: 0) == 10 * 60)
    }

    @Test("Keeps seconds within 0…59")
    func clampsSeconds() {
        #expect(DurationField.duration(60, settingSeconds: 75) == 60 + 59)
        #expect(DurationField.duration(60, settingSeconds: -5) == 60)
    }

    @Test("Keeps minutes within 0…99 999, so huge input can't overflow and crash")
    func clampsMinutes() {
        #expect(DurationField.duration(30, settingMinutes: -2) == 30)
        #expect(DurationField.duration(30, settingMinutes: 100_000) == 99_999 * 60 + 30)
        #expect(DurationField.duration(30, settingMinutes: .max) == 99_999 * 60 + 30)
    }
}
