// file: Insights.swift
// what: personalized insights worked out on the phone from the user's own logs.
//       six simple rules look at the last 14 days. nothing shows until there are at least
//       7 days with something logged. every insight is a suggestion, not medical advice.
// story: us12

import Foundation

// one insight: what the logs show, and a gentle suggestion
struct Insight: Identifiable, Equatable {
    var id: String        // which rule made it, like "protein"
    var title: String     // like "protein is under your goal"
    var detail: String    // what the numbers were, then "you could try ..."
    var systemImage: String
}

// the logs the rules read
struct InsightLogs {
    var meals: [Meal] = []
    var sleep: [SleepEntry] = []
    var weights: [WeightEntry] = []
    var workouts: [Workout] = []
    var goals = DailyGoals()
    var unit: WeightUnit = .lbs
}

enum Insights {
    static let daysNeeded = 7
    static let window = 14   // how many days back the rules look

    static let disclaimer = "these are suggestions from your own logs, not medical advice."

    // the insights to show, or an empty list if there isn't enough data yet
    static func make(_ logs: InsightLogs, today: Date = Date(), calendar: Calendar = .current) -> [Insight] {
        guard daysLogged(logs, today: today, calendar: calendar) >= daysNeeded else { return [] }
        let facts = Facts(logs, today: today, calendar: calendar)
        return [
            protein(facts),
            calories(facts),
            sleepHours(facts),
            sleepAfterTraining(facts),
            trainingDays(facts),
            weightTrend(facts),
        ].compactMap { $0 }
    }

    // how many of the last 14 days have anything logged at all
    static func daysLogged(_ logs: InsightLogs, today: Date = Date(), calendar: Calendar = .current) -> Int {
        let days = Set(
            logs.meals.map { calendar.startOfDay(for: $0.date) }
                + logs.sleep.compactMap { DayKey.date(from: $0.day, calendar: calendar) }
                + logs.weights.map { calendar.startOfDay(for: $0.date) }
                + logs.workouts.map { calendar.startOfDay(for: $0.date) }
        )
        return recentDays(today: today, calendar: calendar).filter { days.contains($0) }.count
    }

    // the last 14 days, as starts of days, oldest first
    static func recentDays(today: Date, calendar: Calendar) -> [Date] {
        let last = calendar.startOfDay(for: today)
        return (0..<window).reversed().compactMap { back in
            // startOfDay again, for days when the clocks change at midnight
            calendar.date(byAdding: .day, value: -back, to: last).map { calendar.startOfDay(for: $0) }
        }
    }

    // MARK: the rules

    // 1. average protein on logged days is at least 10% under the goal
    static func protein(_ f: Facts) -> Insight? {
        guard let goal = f.logs.goals.proteinGrams, let average = f.averageProtein,
              f.mealDays.count >= 3, average < Double(goal) * 0.9 else { return nil }
        return Insight(
            id: "protein",
            title: "protein is a bit under your goal",
            detail: "on days you logged meals, you averaged \(whole(average)) g of your \(goal) g goal. you could try adding one protein-rich food, like eggs, yogurt, or beans, to a meal you already eat.",
            systemImage: "fork.knife"
        )
    }

    // 2. average calories are more than 15% over or under the goal
    static func calories(_ f: Facts) -> Insight? {
        guard let goal = f.logs.goals.calories, let average = f.averageCalories, f.mealDays.count >= 3 else { return nil }
        let difference = (average - Double(goal)) / Double(goal)
        guard abs(difference) > 0.15 else { return nil }
        let over = difference > 0
        return Insight(
            id: "calories",
            title: over ? "calories are over your goal" : "calories are under your goal",
            detail: "on days you logged meals, you averaged \(whole(average)) kcal against a goal of \(goal). "
                + (over
                    ? "if that's not what you want, you could look at which meal is usually the biggest and start there."
                    : "if that's not what you want, you could try adding a snack, or check that every meal got logged."),
            systemImage: "flame"
        )
    }

    // 3. average sleep is at least half an hour under the goal
    static func sleepHours(_ f: Facts) -> Insight? {
        guard let goal = f.logs.goals.sleepHours, let average = f.averageSleep,
              f.sleepDays.count >= 3, average <= goal - 0.5 else { return nil }
        return Insight(
            id: "sleep",
            title: "sleep is under your goal",
            detail: "you averaged \(oneDecimal(average)) hours of your \(SleepText.text(goal)) hour goal. you could try going to bed 15 to 30 minutes earlier for a few nights and see how it feels.",
            systemImage: "bed.double"
        )
    }

    // 4. nights after training days are rated differently from other nights
    static func sleepAfterTraining(_ f: Facts) -> Insight? {
        let after = f.ratingsAfterTraining
        let other = f.ratingsAfterRest
        guard after.count >= 2, other.count >= 2, let a = mean(after), let b = mean(other), abs(a - b) >= 0.5 else { return nil }
        let better = a > b
        return Insight(
            id: "sleep-training",
            title: better ? "you sleep better after training" : "sleep dips after training days",
            detail: "nights after a workout were rated \(oneDecimal(a)) of 5, and other nights \(oneDecimal(b)). "
                + (better
                    ? "on days you want better sleep, you could try fitting in a workout, even a short one."
                    : "you could try finishing workouts a little earlier in the day and see if it helps."),
            systemImage: "moon.zzz"
        )
    }

    // 5. how often workouts were logged
    static func trainingDays(_ f: Facts) -> Insight? {
        let count = f.trainingDayCount
        if count < 4 {
            return Insight(
                id: "training",
                title: "a light stretch of training",
                detail: "you logged workouts on \(count) of the last \(window) days. if you want to train more, you could try picking two set days a week and starting from a saved template.",
                systemImage: "dumbbell"
            )
        }
        return Insight(
            id: "training",
            title: "you've been training regularly",
            detail: "you logged workouts on \(count) of the last \(window) days. you could try adding a little weight or one more rep to a lift that feels easy.",
            systemImage: "dumbbell"
        )
    }

    // 6. weight changed by 1 lb or more, over at least 3 days
    static func weightTrend(_ f: Facts) -> Insight? {
        guard let first = f.weights.first, let last = f.weights.last, f.weights.count >= 2 else { return nil }
        // readings close together are mostly normal ups and downs
        let start = f.calendar.startOfDay(for: first.date)
        let end = f.calendar.startOfDay(for: last.date)
        guard let days = f.calendar.dateComponents([.day], from: start, to: end).day, days >= 3 else { return nil }
        let change = last.pounds - first.pounds
        guard abs(change) >= 1 else { return nil }
        let amount = BodyWeightText.weight(abs(change), unit: f.logs.unit)
        let direction = change > 0 ? "up" : "down"
        return Insight(
            id: "weight",
            title: "weight is \(direction) \(amount)",
            detail: "that's since \(DayName.text(for: first.date, now: f.today, calendar: f.calendar)). weight moves around from day to day, so you could try logging it at the same time each morning to see the real trend.",
            systemImage: "scalemass"
        )
    }

    // MARK: numbers

    static func mean(_ values: [Double]) -> Double? {
        values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }

    private static func whole(_ value: Double) -> String {
        String(Int(value.rounded()))
    }

    private static func oneDecimal(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)).grouping(.never))
    }
}

// the numbers the rules need, worked out once from the last 14 days of logs
struct Facts {
    let logs: InsightLogs
    let today: Date
    let calendar: Calendar

    // meals grouped by day. today is left out, because it isn't over yet.
    let mealDays: [Date: DailyTotals]
    // sleep by the date it belongs to
    let sleepDays: [Date: SleepEntry]
    // the last weight of each day in the window, oldest first
    let weights: [WeightEntry]
    // every day a workout was logged, and how many of them are in the window
    let trainingDates: Set<Date>
    let trainingDayCount: Int

    init(_ logs: InsightLogs, today: Date, calendar: Calendar) {
        self.logs = logs
        self.today = today
        self.calendar = calendar
        let recent = Set(Insights.recentDays(today: today, calendar: calendar))

        var meals: [Date: [Meal]] = [:]
        for meal in logs.meals {
            let day = calendar.startOfDay(for: meal.date)
            if recent.contains(day), day != calendar.startOfDay(for: today) { meals[day, default: []].append(meal) }
        }
        mealDays = meals.mapValues(DailyTotals.init)

        var sleep: [Date: SleepEntry] = [:]
        for entry in logs.sleep {
            if let day = DayKey.date(from: entry.day, calendar: calendar), recent.contains(day) { sleep[day] = entry }
        }
        sleepDays = sleep

        var lastWeights: [Date: WeightEntry] = [:]
        for entry in logs.weights.sorted(by: { $0.date < $1.date }) {
            let day = calendar.startOfDay(for: entry.date)
            if recent.contains(day) { lastWeights[day] = entry }
        }
        weights = lastWeights.values.sorted { $0.date < $1.date }

        // all of them, because the oldest night needs the day before the window too
        trainingDates = Set(logs.workouts.map { calendar.startOfDay(for: $0.date) })
        trainingDayCount = trainingDates.intersection(recent).count
    }

    var averageProtein: Double? { Insights.mean(mealDays.values.map(\.proteinGrams)) }
    var averageCalories: Double? { Insights.mean(mealDays.values.map { Double($0.calories) }) }
    var averageSleep: Double? { Insights.mean(sleepDays.values.map(\.hours)) }

    // a night counts as "after training" when a workout was logged the day before
    var ratingsAfterTraining: [Double] { ratings { trainingDates.contains($0) } }
    var ratingsAfterRest: [Double] { ratings { !trainingDates.contains($0) } }

    private func ratings(_ keep: (Date) -> Bool) -> [Double] {
        sleepDays.compactMap { night, entry in
            guard let dayBefore = calendar.date(byAdding: .day, value: -1, to: night),
                  keep(calendar.startOfDay(for: dayBefore)) else { return nil }
            return Double(entry.rating)
        }
    }
}
