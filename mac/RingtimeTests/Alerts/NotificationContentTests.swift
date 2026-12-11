import Foundation
import Testing
import UserNotifications
@testable import Ringtime

@MainActor
struct NotificationContentTests {
    @Test("A time's up notification names the timer and carries its id")
    func content() throws {
        let timer = TimerItem.sample(name: "Might Ring")
        let content = NotificationManager.timeUpContent(for: timer)

        #expect(content.title == "Might Ring")
        #expect(content.body == tr(.notificationBody))
        #expect(content.categoryIdentifier == NotificationManager.timeUpCategory().identifier)
        #expect(NotificationManager.timerID(from: content.userInfo) == timer.id)
    }

    @Test("Offers Restart and Stop, in the app's language, with Stop marked destructive")
    func buttons() {
        let actions = NotificationManager.timeUpCategory().actions
        #expect(actions.map(\.title) == [tr(.restart), tr(.stop)])
        #expect(Set(actions.map(\.identifier)).count == 2)
        #expect(!actions[0].options.contains(.destructive))
        #expect(actions[1].options.contains(.destructive))
    }

    @Test("A notification without a valid timer id points to no timer")
    func invalidTimerID() {
        #expect(NotificationManager.timerID(from: [:]) == nil)
        #expect(NotificationManager.timerID(from: ["id": "not-a-uuid"]) == nil)
        #expect(NotificationManager.timerID(from: ["id": 42]) == nil)
    }
}
