// file: SleepEntry.swift
// what: one night of sleep (hours and a 1 to 5 rating), the form used to add one,
//       and the rules for valid numbers. there is only one entry per date.
// story: us09

import Foundation

// one saved night of sleep
struct SleepEntry: Identifiable, Equatable {
    // the date the sleep belongs to, as "2026-11-30". also the id, so each date has one entry.
    var day: String
    var hours: Double
    var rating: Int

    var id: String { day }
}

// turns a date into the "2026-11-30" text used to store sleep, and back again
enum DayKey {
    static func text(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    // the start of that day, or nil if the text isn't a real date
    static func date(from text: String, calendar: Calendar = .current) -> Date? {
        let numbers = text.split(separator: "-").compactMap { Int($0) }
        guard numbers.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: numbers[0], month: numbers[1], day: numbers[2]))
    }
}

// the editable version used by the log sleep screen. hours stay as text while typing.
struct SleepForm: Equatable {
    static let maxHours = 24.0

    var date = Date()
    var hours = ""
    // nil until the user picks a rating
    var rating: Int?

    // checks every box and builds the entry. throws a FormProblem if something is wrong.
    func makeEntry(now: Date = Date(), calendar: Calendar = .current) throws -> SleepEntry {
        // no nights that haven't happened yet (the date picker stops this too)
        guard calendar.startOfDay(for: date) <= calendar.startOfDay(for: now) else {
            throw FormProblem(message: "the date can't be in the future.")
        }
        return SleepEntry(
            day: DayKey.text(for: date, calendar: calendar),
            hours: try checkedHours(),
            rating: try checkedRating()
        )
    }

    // hours from 0 to 24 (decimals and a comma are allowed, like 7.5 or 7,5)
    private func checkedHours() throws -> Double {
        let trimmed = hours.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        if trimmed.isEmpty {
            throw FormProblem(message: "enter how many hours you slept.")
        }
        guard let value = Double(trimmed), value >= 0, value <= SleepForm.maxHours else {
            throw FormProblem(message: "hours must be a number from 0 to 24.")
        }
        return value
    }

    // a rating from 1 (bad) to 5 (great)
    private func checkedRating() throws -> Int {
        guard let rating else {
            throw FormProblem(message: "pick how well you slept, from 1 to 5.")
        }
        guard (1...5).contains(rating) else {
            throw FormProblem(message: "the rating must be from 1 to 5.")
        }
        return rating
    }
}
