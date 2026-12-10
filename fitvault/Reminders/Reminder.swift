// file: Reminder.swift
// what: the two daily reminders (meals and sleep), their words, and their saved settings.
//       the words are always the same and never include anything the user logged, so a
//       notification can't show health numbers on the lock screen.
// story: us14

import Foundation

enum ReminderKind: String, CaseIterable, Identifiable {
    case meals, sleep

    var id: String { rawValue }

    // the name ios uses for this reminder's notification
    var notificationID: String { "reminder-\(rawValue)" }

    // what the notification says
    var message: String {
        switch self {
        case .meals: return "time to log your meals."
        case .sleep: return "time to log last night's sleep."
        }
    }

    // the time used until the user picks one
    var defaultMinutes: Int {
        switch self {
        case .meals: return 19 * 60   // 7 pm
        case .sleep: return 9 * 60    // 9 am
        }
    }
}

// one reminder's settings. the time is minutes after midnight, so 9:30 am is 570.
struct ReminderSetting: Equatable {
    var isOn = false
    var minutes: Int

    // the hour and minute ios should fire at, every day
    var time: DateComponents {
        DateComponents(hour: minutes / 60, minute: minutes % 60)
    }

    // the time as a date, which is what the time picker works with
    func date(calendar: Calendar = .current) -> Date {
        let today = calendar.startOfDay(for: Date())
        return calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: today) ?? today
    }

    static func minutes(from date: Date, calendar: Calendar = .current) -> Int {
        calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
    }
}
