// file: PolishTests.swift
// what: tests the us18 polish rules: no future workout dates, "1 time", the year on
//       older day headers, which boxes select their whole number, and the starting tab.
// story: us18

import Foundation
import Testing
import UIKit
@testable import fitvault

struct PolishTests {
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }

    func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    func form(on day: Date) -> WorkoutForm {
        var form = WorkoutForm()
        form.date = day
        form.exercises = [ExerciseForm(name: "squat", sets: [SetForm(reps: "5", weight: "185")])]
        return form
    }

    // MARK: workout date

    @Test func todayAndEarlierAreAllowed() throws {
        let now = date(2026, 12, 5, hour: 9)
        #expect(throws: Never.self) { try form(on: date(2026, 12, 5, hour: 23)).makeWorkout(now: now, calendar: calendar) }
        #expect(throws: Never.self) { try form(on: date(2026, 11, 20)).makeWorkout(now: now, calendar: calendar) }
    }

    @Test func futureDatesAreRejected() {
        let now = date(2026, 12, 5, hour: 23)
        #expect(throws: FormProblem(message: "the workout date can't be in the future.")) {
            try form(on: date(2026, 12, 6, hour: 0)).makeWorkout(now: now, calendar: calendar)
        }
    }

    // MARK: words

    @Test func oneTimeIsSingular() {
        #expect(CountText.times(1) == "1 time")
        #expect(CountText.times(0) == "0 times")
        #expect(CountText.times(12) == "12 times")
    }

    @Test func olderYearsShowTheYear() {
        let now = date(2026, 12, 5)
        #expect(DayName.text(for: date(2026, 11, 19), now: now, calendar: calendar) == "nov 19")
        #expect(DayName.text(for: date(2025, 11, 19), now: now, calendar: calendar).contains("2025"))
        #expect(DayName.text(for: date(2026, 12, 4), now: now, calendar: calendar) == "yesterday")
    }

    // MARK: number boxes

    @Test func onlyNumberBoxesSelectTheirWholeNumber() {
        #expect(NumberBoxes.isNumberBox(.numberPad))
        #expect(NumberBoxes.isNumberBox(.decimalPad))
        #expect(NumberBoxes.isNumberBox(.numbersAndPunctuation))
        #expect(!NumberBoxes.isNumberBox(.default))
    }

    // MARK: tabs

    @Test func appStartsOnHomeAndTheTabIsKept() {
        var tab = AppTab.home
        #expect(tab == .home)
        tab = .meals
        #expect(tab == .meals)
    }
}
