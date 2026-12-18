import Foundation
import UserNotifications

/// A "dead man's switch": while listening, a notification is always scheduled a few
/// minutes ahead and pushed forward every minute. If the app is closed, crashes or
/// stops listening, the pushing stops and the notification is shown.
enum StoppedListeningAlert {
    private static let identifier = "stopped-listening"
    static let delay: TimeInterval = 3 * 60

    static func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound])
    }

    static func schedule() {
        let content = UNMutableNotificationContent()
        content.title = "Snorkelytter lytter ikke lenger"
        content.body = "Appen ble lukket eller stoppet. Åpne den og trykk «Start søvn» for å fortsette."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        // Same identifier: replaces the previous one instead of adding a new one.
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}
