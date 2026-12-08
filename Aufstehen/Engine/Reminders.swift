import Foundation
import UserNotifications

/// Erinnerungen, die App rechtzeitig neu aufzuspielen.
enum Reminders {
    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// Plant Erinnerungen 24 Stunden und 12 Stunden vor Ablauf der Signatur.
    static func scheduleExpiryReminders(expiry: Date) async {
        let center = UNUserNotificationCenter.current()
        let reminders: [(id: String, before: TimeInterval, when: String)] = [
            ("expiry-24h", 24 * 3600, "in 24 Stunden"),
            ("expiry-12h", 12 * 3600, "in 12 Stunden"),
        ]
        center.removePendingNotificationRequests(withIdentifiers: reminders.map { $0.id })

        for reminder in reminders {
            let fireDate = expiry.addingTimeInterval(-reminder.before)
            let interval = fireDate.timeIntervalSinceNow
            guard interval > 60 else { continue }

            let content = UNMutableNotificationContent()
            content.title = "Wecker-App läuft \(reminder.when) ab"
            content.body = "Spiel sie mit Sideloadly neu auf, sonst funktioniert der Wecker nicht mehr."
            content.sound = .default

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
            let request = UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger)
            try? await center.add(request)
        }
    }
}
