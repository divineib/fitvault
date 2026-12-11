// file: ReminderScheduler.swift
// what: asks ios to show the daily reminders. ios keeps them itself, so they still fire
//       when the app is closed or the phone has been restarted.
// story: us14

import UserNotifications

// what the reminder store needs. the tests use a pretend one, so no real notifications are made.
protocol ReminderScheduling {
    // asks the user to allow notifications (ios only shows the question once)
    func askPermission(done: @escaping (Bool) -> Void)
    // has the user allowed notifications?
    func checkPermission(done: @escaping (Bool) -> Void)
    func schedule(_ kind: ReminderKind, at time: DateComponents, failed: @escaping () -> Void)
    func cancel(_ kind: ReminderKind)
}

struct ReminderScheduler: ReminderScheduling {
    private let center = UNUserNotificationCenter.current()

    func askPermission(done: @escaping (Bool) -> Void) {
        center.requestAuthorization(options: [.alert, .sound]) { allowed, _ in
            DispatchQueue.main.async { done(allowed) }
        }
    }

    func checkPermission(done: @escaping (Bool) -> Void) {
        center.getNotificationSettings { settings in
            let allowed = settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
            DispatchQueue.main.async { done(allowed) }
        }
    }

    // using the same id again replaces the old reminder, so there's never a duplicate
    func schedule(_ kind: ReminderKind, at time: DateComponents, failed: @escaping () -> Void) {
        center.add(Self.request(for: kind, at: time)) { error in
            if error != nil { DispatchQueue.main.async { failed() } }
        }
    }

    func cancel(_ kind: ReminderKind) {
        center.removePendingNotificationRequests(withIdentifiers: [kind.notificationID])
        center.removeDeliveredNotifications(withIdentifiers: [kind.notificationID])
    }

    // the notification itself: fixed words, at the same time every day
    static func request(for kind: ReminderKind, at time: DateComponents) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = "fitvault"
        content.body = kind.message
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
        return UNNotificationRequest(identifier: kind.notificationID, content: content, trigger: trigger)
    }
}
