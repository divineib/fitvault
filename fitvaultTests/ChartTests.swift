// file: ChartTests.swift
// what: tests the progress chart data: 7 or 30 days, gaps for days with nothing logged,
//       daily totals, the last weight of a day, and speed with 90 days of data.
// story: us11

import Foundation
import Testing
@testable import fitvault

struct ChartTests {
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }
    var today: Date { calendar.date(from: DateComponents(year: 2026, month: 6, day: 30, hour: 15))! }

    func day(_ back: Int, hour: Int = 12) -> Date {
        calendar.date(byAdding: .hour, value: hour, to: calendar.date(byAdding: .day, value: -back, to: calendar.startOfDay(for: today))!)!
    }

    // MARK: ranges

    @Test func rangesHaveSevenOrThirtyDaysEndingToday() {
        let week = ChartSeries.days(.week, today: today, calendar: calendar)
        let month = ChartSeries.days(.month, today: today, calendar: calendar)
        #expect(week.count == 7)
        #expect(month.count == 30)
        #expect(week.last == calendar.startOfDay(for: today))
        #expect(week.first == calendar.startOfDay(for: day(6)))
    }

    // MARK: gaps, not zeros

    @Test func daysWithNoMealsHaveNoValue() {
        let meals = [Meal(name: "a", date: day(0), calories: 600, proteinGrams: 40),
                     Meal(name: "b", date: day(2), calories: 500, proteinGrams: 30)]
        let points = ChartSeries.meals(meals, metric: .calories, range: .week, today: today, calendar: calendar)
        #expect(points.map(\.value) == [nil, nil, nil, nil, 500, nil, 600])
        #expect(ChartSeries.loggedDays(points) == 2)
    }

    @Test func gapsSplitTheLineIntoRuns() {
        let points = [1.0, 2, nil, nil, 3, 4, nil].enumerated().map { DayPoint(day: day(6 - $0.offset), value: $0.element) }
        let runs = ChartSeries.segments(points)
        #expect(runs.count == 2)
        #expect(runs[0].map(\.value) == [1, 2])
        #expect(runs[1].map(\.value) == [3, 4])
        // no run ever holds a missing day, so nothing is drawn at zero
        #expect(runs.allSatisfy { run in run.allSatisfy { $0.value != nil } })
    }

    @Test func aRealZeroIsKeptAsZero() {
        let meals = [Meal(name: "black coffee", date: day(0), calories: 0, proteinGrams: 0)]
        let points = ChartSeries.meals(meals, metric: .calories, range: .week, today: today, calendar: calendar)
        #expect(points.last?.value == 0)
        #expect(points.first?.value == nil)
    }

    // MARK: values

    @Test func mealsAddUpPerDay() {
        let meals = [Meal(name: "a", date: day(1, hour: 8), calories: 400, proteinGrams: 30),
                     Meal(name: "b", date: day(1, hour: 19), calories: 700, proteinGrams: 52.5)]
        let calories = ChartSeries.meals(meals, metric: .calories, range: .week, today: today, calendar: calendar)
        let protein = ChartSeries.meals(meals, metric: .protein, range: .week, today: today, calendar: calendar)
        #expect(calories[5].value == 1100)
        #expect(protein[5].value == 82.5)
    }

    @Test func sleepUsesEachDatesEntry() {
        let entries = [SleepEntry(day: DayKey.text(for: day(0), calendar: calendar), hours: 7.5, rating: 4)]
        let points = ChartSeries.sleep(entries, range: .week, today: today, calendar: calendar)
        #expect(points.last?.value == 7.5)
        #expect(ChartSeries.loggedDays(points) == 1)
    }

    @Test func weightUsesTheLastReadingOfTheDayInTheChosenUnit() {
        let entries = [WeightEntry(date: day(0, hour: 7), pounds: 180),
                       WeightEntry(date: day(0, hour: 20), pounds: 182)]
        #expect(ChartSeries.weight(entries, unit: .lbs, range: .week, today: today, calendar: calendar).last?.value == 182)
        let kg = ChartSeries.weight(entries, unit: .kg, range: .week, today: today, calendar: calendar).last?.value ?? 0
        #expect(abs(kg - 182 * WeightUnit.kgPerPound) < 0.0001)
    }

    @Test func olderDataIsLeftOutOfTheRange() {
        let meals = [Meal(name: "old", date: day(10), calories: 900, proteinGrams: 50)]
        #expect(ChartSeries.loggedDays(ChartSeries.meals(meals, metric: .calories, range: .week, today: today, calendar: calendar)) == 0)
        #expect(ChartSeries.loggedDays(ChartSeries.meals(meals, metric: .calories, range: .month, today: today, calendar: calendar)) == 1)
    }

    // MARK: speed

    @Test func ninetyDaysOfDataLoadsInUnderTwoSeconds() throws {
        let db = try TestHelpers.makeDatabase()
        let meals = MealStore(database: db)
        let sleep = SleepStore(database: db)
        let weight = WeightStore(database: db)
        SampleHistory.add(to: meals, sleep: sleep, weight: weight)
        let all = meals.days.flatMap(\.meals)
        #expect(all.count > 200)   // about 90 days of meals

        let start = Date()
        // what the charts screen does: reload from the database, then build all four charts for 30 days
        meals.reload(); sleep.reload(); weight.reload()
        let reloaded = meals.days.flatMap(\.meals)
        let charts = [
            ChartSeries.meals(reloaded, metric: .calories, range: .month, today: Date()),
            ChartSeries.meals(reloaded, metric: .protein, range: .month, today: Date()),
            ChartSeries.sleep(sleep.entries, range: .month, today: Date()),
            ChartSeries.weight(weight.entries, unit: .lbs, range: .month, today: Date()),
        ]
        let seconds = Date().timeIntervalSince(start)

        #expect(charts.allSatisfy { $0.count == 30 })
        #expect(seconds < 2)
    }

    @Test func sampleHistoryLeavesGapsOnPurpose() {
        let logs = SampleHistory.make(days: 90, endingOn: today, calendar: calendar)
        let points = ChartSeries.meals(logs.meals, metric: .calories, range: .month, today: today, calendar: calendar)
        let logged = ChartSeries.loggedDays(points)
        #expect(logged > 20 && logged < 30)
    }
}
