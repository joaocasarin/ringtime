import AppKit
import OSLog
import UserNotifications

/// Posts one "time's up" notification per timer, with Restart and Stop buttons,
/// and tracks whether macOS allows Ringtime's notifications at all.
@MainActor
final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    private enum Action: String {
        case restart = "RESTART"
        case stop = "STOP"
    }

    private static let categoryID = "TIMER_DONE"
    nonisolated private static let timerIDKey = "id"

    private weak var store: TimerStore?

    /// `nil` outside an .app bundle, where the notification center is unavailable.
    private var center: UNUserNotificationCenter? {
        Bundle.main.bundleIdentifier == nil ? nil : .current()
    }

    func setup(store: TimerStore) {
        self.store = store
        guard let center else { return }
        center.delegate = self
        registerActions()
        Task {
            do {
                let granted = try await center.requestAuthorization(options: [.alert, .sound])
                logger.notice("Notification permission granted: \(granted)")
            } catch {
                logger.error("Notification permission request failed: \(error.localizedDescription, privacy: .public)")
            }
            refreshStatus()
        }
    }

    func registerActions() {
        center?.setNotificationCategories([Self.timeUpCategory()])
    }

    /// The Restart and Stop buttons, in the current language.
    static func timeUpCategory() -> UNNotificationCategory {
        let restart = UNNotificationAction(identifier: Action.restart.rawValue, title: tr(.restart))
        let stop = UNNotificationAction(identifier: Action.stop.rawValue, title: tr(.stop), options: [.destructive])
        return UNNotificationCategory(identifier: categoryID, actions: [restart, stop], intentIdentifiers: [])
    }

    static func timeUpContent(for timer: TimerItem) -> UNNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = timer.name
        content.body = tr(.notificationBody)
        content.categoryIdentifier = categoryID
        content.userInfo = [timerIDKey: timer.id.uuidString]
        return content
    }

    /// The timer a notification is about, read back from its content.
    nonisolated static func timerID(from userInfo: [AnyHashable: Any]) -> UUID? {
        (userInfo[timerIDKey] as? String).flatMap(UUID.init(uuidString:))
    }

    /// Once the user declines, macOS never asks again; the main window then offers a way to System Settings.
    func refreshStatus() {
        guard let center else { return }
        Task {
            let status = await center.notificationSettings().authorizationStatus
            logger.notice("Notification authorization status: \(status.rawValue)")
            store?.notificationsBlocked = (status == .denied)
        }
    }

    func notifyTimeUp(_ timer: TimerItem) {
        guard let center else { return }
        let request = UNNotificationRequest(identifier: timer.id.uuidString, content: Self.timeUpContent(for: timer), trigger: nil)
        Task {
            do {
                try await center.add(request)
                logger.notice("Notification delivered to macOS")
            } catch {
                logger.error("Notification failed: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    func dismissNotification(of timerID: UUID) {
        center?.removeDeliveredNotifications(withIdentifiers: [timerID.uuidString])
    }

    // MARK: UNUserNotificationCenterDelegate

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let action = Action(rawValue: response.actionIdentifier)
        let timerID = Self.timerID(from: response.notification.request.content.userInfo)
        Task { @MainActor in
            guard let action, let timerID else { return }
            switch action {
            case .restart: self.store?.restart(timerID)
            case .stop: self.store?.stop(timerID)
            }
        }
        completionHandler()
    }
}
