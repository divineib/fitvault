// file: SleepText.swift
// what: the words shown for sleep: the star rating, a row's summary,
//       and the question asked before replacing a date's entry.
// story: us09

import Foundation

enum SleepWords {
    // a rating as stars, like "★★★★☆" for 4
    static func stars(_ rating: Int) -> String {
        let filled = max(0, min(rating, 5))
        return String(repeating: "★", count: filled) + String(repeating: "☆", count: 5 - filled)
    }

    // the hours, compared to the sleep goal when one is set, like "7.5 / 8 h" or "7.5 h"
    static func hours(_ entry: SleepEntry, goal: Double?) -> String {
        let hours = SleepText.text(entry.hours)
        if let goal { return "\(hours) / \(SleepText.text(goal)) h" }
        return "\(hours) h"
    }

    // the date as "today", "yesterday", or "nov 29"
    static func dayName(_ entry: SleepEntry) -> String {
        guard let date = DayKey.date(from: entry.day) else { return entry.day }
        return DayName.text(for: date)
    }

    // the alert shown when the date already has an entry
    static func replaceTitle(for old: SleepEntry) -> String {
        "replace sleep for \(dayName(old))?"
    }

    static func replaceMessage(old: SleepEntry, new: SleepEntry) -> String {
        "you already logged \(SleepText.text(old.hours)) h rated \(old.rating) for that date. "
            + "replace it with \(SleepText.text(new.hours)) h rated \(new.rating)?"
    }
}
