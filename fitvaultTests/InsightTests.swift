// file: InsightTests.swift
// what: tests the insight rules: 7 days needed, each rule with made-up logs,
//       and that every insight is worded as a suggestion, not medical advice.
// story: us12

import Foundation
import Testing
@testable import fitvault

struct InsightTests {
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }
    var today: Date { calendar.date(from: DateComponents(year: 2026, month: 6, day: 30, hour: 18))! }

    func day(_ back: Int) -> Date {
        calendar.date(byAdding: .day, value: -back, to: today)!
    }

    func meals(days: Int, calories: Int, protein: Double) -> [Meal] {
        (0..<days).map { Meal(name: "sample meal", date: day($0), calories: calories, proteinGrams: protein) }
    }

    func sleep(_ back: Int, hours: Double = 8, rating: Int = 4) -> SleepEntry {
        SleepEntry(day: DayKey.text(for: day(back), calendar: calendar), hours: hours, rating: rating)
    }

    func workout(_ back: Int) -> Workout {
        Workout(name: "sample", date: day(back), exercises: [Exercise(name: "squat", sets: [WorkoutSet(reps: 5, weight: 100)])])
    }

    let goals = DailyGoals(calories: 2000, proteinGrams: 150, sleepHours: 8)

    func make(_ logs: InsightLogs) -> [Insight] {
        Insights.make(logs, today: today, calendar: calendar)
    }

    func ids(_ logs: InsightLogs) -> [String] { make(logs).map(\.id) }

    // MARK: 7 days needed

    @Test func nothingShowsBeforeSevenDays() {
        let six = InsightLogs(meals: meals(days: 6, calories: 3000, protein: 20), goals: goals)
        #expect(Insights.daysLogged(six, today: today, calendar: calendar) == 6)
        #expect(make(six).isEmpty)
    }

    @Test func insightsShowAtSevenDays() {
        let seven = InsightLogs(meals: meals(days: 7, calories: 3000, protein: 20), goals: goals)
        #expect(Insights.daysLogged(seven, today: today, calendar: calendar) == 7)
        #expect(!make(seven).isEmpty)
    }

    @Test func differentLogsOnTheSameDayCountOnce() {
        let logs = InsightLogs(meals: meals(days: 3, calories: 500, protein: 20),
                               sleep: [sleep(0), sleep(1), sleep(5)],
                               weights: [WeightEntry(date: day(2), pounds: 180)],
                               workouts: [workout(6)])
        // days 0, 1, 2, 5, 6
        #expect(Insights.daysLogged(logs, today: today, calendar: calendar) == 5)
    }

    @Test func oldLogsDontCount() {
        let logs = InsightLogs(meals: (20..<40).map { Meal(name: "old", date: day($0), calories: 500, proteinGrams: 20) })
        #expect(Insights.daysLogged(logs, today: today, calendar: calendar) == 0)
        #expect(make(logs).isEmpty)
    }

    // MARK: rules

    @Test func lowProteinAndHighCalories() {
        let logs = InsightLogs(meals: meals(days: 8, calories: 2600, protein: 100), goals: goals)
        #expect(ids(logs).contains("protein"))
        let calories = make(logs).first { $0.id == "calories" }
        #expect(calories?.title == "calories are over your goal")
    }

    @Test func onGoalSaysNothingAboutFood() {
        let logs = InsightLogs(meals: meals(days: 8, calories: 2050, protein: 150), goals: goals)
        #expect(!ids(logs).contains("protein"))
        #expect(!ids(logs).contains("calories"))
    }

    @Test func noGoalsMeansNoGoalInsights() {
        let logs = InsightLogs(meals: meals(days: 8, calories: 4000, protein: 10), sleep: (0..<8).map { sleep($0, hours: 4) })
        let found = ids(logs)
        #expect(!found.contains("protein") && !found.contains("calories") && !found.contains("sleep"))
    }

    @Test func shortSleepIsNoticed() {
        let logs = InsightLogs(sleep: (0..<8).map { sleep($0, hours: 6.5) }, goals: goals)
        #expect(ids(logs).contains("sleep"))
        let fine = InsightLogs(sleep: (0..<8).map { sleep($0, hours: 7.8) }, goals: goals)
        #expect(!ids(fine).contains("sleep"))
    }

    @Test func sleepAfterTrainingIsCompared() {
        // workouts on days 2, 4, and 6. the nights after (days 1, 3, 5) are rated 5, the others 3.
        let nights = (0..<8).map { sleep($0, rating: [1, 3, 5].contains($0) ? 5 : 3) }
        let logs = InsightLogs(sleep: nights, workouts: [workout(2), workout(4), workout(6)], goals: goals)
        let insight = make(logs).first { $0.id == "sleep-training" }
        #expect(insight?.title == "you sleep better after training")
    }

    @Test func trainingIsCountedByDay() {
        let logs = InsightLogs(meals: meals(days: 8, calories: 2000, protein: 150),
                               workouts: [workout(0), workout(0), workout(3)], goals: goals)
        let insight = make(logs).first { $0.id == "training" }
        #expect(insight?.title == "a light stretch of training")
        #expect(insight?.detail.contains("2 of the last 14 days") == true)

        let busy = InsightLogs(workouts: (0..<8).map { workout($0) })
        #expect(make(busy).first { $0.id == "training" }?.title == "you've been training regularly")
    }

    @Test func weightTrendNeedsAPound() {
        var logs = InsightLogs(meals: meals(days: 8, calories: 2000, protein: 150),
                               weights: [WeightEntry(date: day(10), pounds: 184), WeightEntry(date: day(0), pounds: 182)], goals: goals)
        #expect(make(logs).first { $0.id == "weight" }?.title == "weight is down 2.0 lbs")
        logs.unit = .kg
        #expect(make(logs).first { $0.id == "weight" }?.title == "weight is down 0.9 kg")
        logs.weights = [WeightEntry(date: day(10), pounds: 182), WeightEntry(date: day(0), pounds: 182.5)]
        #expect(!ids(logs).contains("weight"))
    }

    @Test func twoWeightsCloseTogetherAreNotATrend() {
        var logs = InsightLogs(meals: meals(days: 8, calories: 2000, protein: 150),
                               weights: [WeightEntry(date: today.addingTimeInterval(-8 * 3600), pounds: 180), WeightEntry(date: today, pounds: 182)], goals: goals)
        #expect(!ids(logs).contains("weight"))
        logs.weights[0].date = day(2)
        #expect(!ids(logs).contains("weight"))
        logs.weights[0].date = day(3)
        #expect(ids(logs).contains("weight"))
    }

    @Test func todaysMealsWaitUntilTheDayIsOver() {
        var logs = InsightLogs(sleep: (0..<8).map { sleep($0) }, goals: goals)
        logs.meals = (1...3).map { Meal(name: "sample", date: day($0), calories: 2000, proteinGrams: 150) }
        logs.meals.append(Meal(name: "breakfast", date: today, calories: 300, proteinGrams: 10))
        #expect(!ids(logs).contains("calories") && !ids(logs).contains("protein"))
    }

    @Test func theOldestNightStillSeesTheWorkoutBeforeIt() {
        let facts = Facts(InsightLogs(sleep: [sleep(13, rating: 1)], workouts: [workout(14)]), today: today, calendar: calendar)
        #expect(facts.ratingsAfterTraining == [1])
        #expect(facts.ratingsAfterRest.isEmpty)
        #expect(facts.trainingDayCount == 0)
    }

    @Test func daysStillCountWhenClocksChangeAtMidnight() {
        // in chile the clocks go from midnight to 1 am on september 6, 2026
        var chile = Calendar(identifier: .gregorian)
        chile.timeZone = TimeZone(identifier: "America/Santiago")!
        let noon = chile.date(from: DateComponents(year: 2026, month: 9, day: 6, hour: 12))!
        let logs = InsightLogs(meals: (0..<8).map {
            Meal(name: "sample", date: chile.date(byAdding: .day, value: -$0, to: noon)!, calories: 500, proteinGrams: 20)
        })
        #expect(Insights.daysLogged(logs, today: noon, calendar: chile) == 8)
        let points = ChartSeries.meals(logs.meals, metric: .calories, range: .week, today: noon, calendar: chile)
        #expect(ChartSeries.loggedDays(points) == 7)
    }

    // MARK: wording

    @Test func atLeastFourRulesWorkAndEveryOneIsASuggestion() {
        // logs that set off all six rules, in both directions
        let nights = (0..<8).map { sleep($0, hours: 6, rating: [1, 3, 5].contains($0) ? 5 : 3) }
        let low = InsightLogs(meals: meals(days: 8, calories: 1200, protein: 60), sleep: nights,
                              weights: [WeightEntry(date: day(10), pounds: 184), WeightEntry(date: day(0), pounds: 181)],
                              workouts: [workout(2), workout(4), workout(6)], goals: goals)
        let worse = (0..<8).map { sleep($0, hours: 6, rating: [1, 3, 5].contains($0) ? 2 : 4) }
        let high = InsightLogs(meals: meals(days: 8, calories: 3000, protein: 60), sleep: worse,
                               weights: [WeightEntry(date: day(10), pounds: 180), WeightEntry(date: day(0), pounds: 183)],
                               workouts: [workout(2), workout(4), workout(6), workout(8), workout(9)], goals: goals)

        #expect(Set(ids(low)).count == 6)
        #expect(Set(ids(high)).count == 6)

        let pushy = ["should", "must", "need to", "have to", "diagnos", "disease", "doctor", "treat", "unhealthy"]
        for insight in make(low) + make(high) {
            let words = (insight.title + " " + insight.detail).lowercased()
            #expect(words.contains("you could"), "\(insight.id) isn't worded as a suggestion")
            #expect(!pushy.contains { words.contains($0) }, "\(insight.id) sounds like an order or medical advice")
            #expect(words == insight.title + " " + insight.detail, "\(insight.id) isn't all lowercase")
        }
        #expect(Insights.disclaimer.contains("not medical advice"))
    }
}
