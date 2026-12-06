// file: SleepTests.swift
// what: tests sleep rules (hours 0 to 24, rating 1 to 5), the date key,
//       one entry per date, and saving/loading/deleting sleep in the database.
// story: us09

import Foundation
import Testing
@testable import fitvault

struct SleepTests {
    let noon = Date(timeIntervalSince1970: 1_780_000_000)   // a fixed time in the past (may 2026) for repeatable tests

    func filledForm(hours: String = "7.5", rating: Int? = 4) -> SleepForm {
        var form = SleepForm()
        form.date = noon
        form.hours = hours
        form.rating = rating
        return form
    }

    // MARK: rules

    @Test func hoursAndRatingAreSaved() throws {
        let entry = try filledForm().makeEntry()
        #expect(entry.hours == 7.5)
        #expect(entry.rating == 4)
        #expect(entry.day == DayKey.text(for: noon))
    }

    @Test func zeroAndTwentyFourHoursAreAllowed() throws {
        #expect(try filledForm(hours: "0").makeEntry().hours == 0)
        #expect(try filledForm(hours: "24").makeEntry().hours == 24)
    }

    @Test func commaDecimalIsAllowed() throws {
        #expect(try filledForm(hours: "6,25").makeEntry().hours == 6.25)
    }

    @Test func blankHoursAreRejected() {
        #expect(throws: FormProblem(message: "enter how many hours you slept.")) {
            try filledForm(hours: " ").makeEntry()
        }
    }

    @Test func hoursOutsideZeroToTwentyFourAreRejected() {
        for bad in ["-1", "24.5", "25", "abc"] {
            #expect(throws: FormProblem(message: "hours must be a number from 0 to 24.")) {
                try filledForm(hours: bad).makeEntry()
            }
        }
    }

    @Test func missingRatingIsRejected() {
        #expect(throws: FormProblem(message: "pick how well you slept, from 1 to 5.")) {
            try filledForm(rating: nil).makeEntry()
        }
    }

    @Test func ratingOutsideOneToFiveIsRejected() {
        for bad in [0, 6] {
            #expect(throws: FormProblem(message: "the rating must be from 1 to 5.")) {
                try filledForm(rating: bad).makeEntry()
            }
        }
    }

    @Test func everyRatingFromOneToFiveWorks() throws {
        for rating in 1...5 {
            #expect(try filledForm(rating: rating).makeEntry().rating == rating)
        }
    }

    // MARK: date key

    @Test func sameDayGivesSameKey() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago")!
        let morning = calendar.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: 6))!
        let night = calendar.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: 23, minute: 59))!
        #expect(DayKey.text(for: morning, calendar: calendar) == "2026-11-29")
        #expect(DayKey.text(for: night, calendar: calendar) == "2026-11-29")
    }

    @Test func keyTurnsBackIntoTheSameDay() {
        let key = DayKey.text(for: noon)
        let day = DayKey.date(from: key)!
        #expect(Calendar.current.isDate(day, inSameDayAs: noon))
        #expect(DayKey.date(from: "not a date") == nil)
    }

    // MARK: words

    @Test func starsShowTheRating() {
        #expect(SleepWords.stars(4) == "★★★★☆")
        #expect(SleepWords.stars(1) == "★☆☆☆☆")
        #expect(SleepWords.stars(5) == "★★★★★")
    }

    @Test func hoursShowTheGoalWhenSet() {
        let entry = SleepEntry(day: "2026-11-29", hours: 7.5, rating: 4)
        #expect(SleepWords.hours(entry, goal: 8) == "7.5 / 8 h")
        #expect(SleepWords.hours(entry, goal: nil) == "7.5 h")
    }

    @Test func replaceMessageNamesBothEntries() {
        let old = SleepEntry(day: "2026-11-29", hours: 6, rating: 2)
        let new = SleepEntry(day: "2026-11-29", hours: 8, rating: 5)
        #expect(SleepWords.replaceMessage(old: old, new: new)
                == "you already logged 6 h rated 2 for that date. replace it with 8 h rated 5?")
    }

    // MARK: database

    @Test func savedEntryLoadsBack() throws {
        let store = SleepStore(database: try TestHelpers.makeDatabase())
        let entry = SleepEntry(day: "2026-11-29", hours: 7.5, rating: 4)
        try store.save(entry)
        #expect(store.entries == [entry])
        #expect(store.entry(on: "2026-11-29") == entry)
        #expect(store.entry(on: "2026-11-28") == nil)
    }

    @Test func secondEntryForADateReplacesTheFirst() throws {
        let store = SleepStore(database: try TestHelpers.makeDatabase())
        try store.save(SleepEntry(day: "2026-11-29", hours: 6, rating: 2))
        try store.save(SleepEntry(day: "2026-11-29", hours: 8, rating: 5))
        #expect(store.entries.count == 1)
        #expect(store.entry(on: "2026-11-29")?.hours == 8)
        #expect(store.entry(on: "2026-11-29")?.rating == 5)
    }

    @Test func differentDatesAreKeptNewestFirst() throws {
        let store = SleepStore(database: try TestHelpers.makeDatabase())
        try store.save(SleepEntry(day: "2026-11-27", hours: 7, rating: 3))
        try store.save(SleepEntry(day: "2026-11-29", hours: 8, rating: 5))
        try store.save(SleepEntry(day: "2026-11-28", hours: 6, rating: 2))
        #expect(store.entries.map(\.day) == ["2026-11-29", "2026-11-28", "2026-11-27"])
    }

    @Test func deleteRemovesOnlyThatDate() throws {
        let store = SleepStore(database: try TestHelpers.makeDatabase())
        let keep = SleepEntry(day: "2026-11-28", hours: 7, rating: 3)
        let remove = SleepEntry(day: "2026-11-29", hours: 8, rating: 5)
        try store.save(keep)
        try store.save(remove)
        try store.delete(remove)
        #expect(store.entries == [keep])
    }

    @Test func entriesLoadAfterReopening() throws {
        let path = TestHelpers.tempDatabasePath()
        let key = TestHelpers.randomKey()

        let first = try Database(path: path, key: key)
        try AppDatabase.createTables(in: first)
        try SleepStore(database: first).save(SleepEntry(day: "2026-11-29", hours: 7.5, rating: 4))
        first.close()

        let second = try Database(path: path, key: key)
        try AppDatabase.createTables(in: second)
        #expect(SleepStore(database: second).entries == [SleepEntry(day: "2026-11-29", hours: 7.5, rating: 4)])
    }
}
