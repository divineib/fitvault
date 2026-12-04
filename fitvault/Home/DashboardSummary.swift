// file: DashboardSummary.swift
// what: the numbers on the home screen for one day: calories and protein compared to
//       the daily goals, and which workouts were logged that day.
// story: us07

import Foundation

// one number compared to its goal, like 1100 / 2200 kcal
struct GoalProgress: Equatable {
    var current: Double
    var goal: Double?      // nil means no goal is set
    var unit: String

    // how full the bar is, from 0 to 1. nil when there's no goal to compare to.
    // going over the goal shows a full bar (the text still shows the real number).
    var fraction: Double? {
        guard let goal, goal > 0 else { return nil }
        return min(max(current / goal, 0), 1)
    }

    // like "1100 / 2200 kcal", or "1100 kcal" with no goal
    var text: String {
        let now = GramsText.format(current)
        guard let goal else { return "\(now) \(unit)" }
        return "\(now) / \(GramsText.format(goal)) \(unit)"
    }

    // like "1100 left", "done", or "300 over"
    var leftText: String? {
        guard let goal else { return nil }
        let left = goal - current
        if left > 0 { return "\(GramsText.format(left)) left" }
        if left == 0 { return "goal reached" }
        return "\(GramsText.format(-left)) over"
    }
}

struct DashboardSummary: Equatable {
    var calories: GoalProgress
    var protein: GoalProgress
    // workouts logged on that day, in history order
    var workouts: [Workout]

    var workoutLogged: Bool { !workouts.isEmpty }

    // like "workout logged: legs and walk" or "no workout logged yet today"
    var workoutText: String {
        guard workoutLogged else { return "no workout logged yet today" }
        return "workout logged: " + workouts.map(\.name).joined(separator: ", ")
    }

    // builds the summary for a day from the saved meals, goals, and workouts
    static func make(
        totals: DailyTotals,
        goals: DailyGoals,
        workouts: [Workout],
        day: Date = Date(),
        calendar: Calendar = .current
    ) -> DashboardSummary {
        DashboardSummary(
            calories: GoalProgress(current: Double(totals.calories), goal: goals.calories.map(Double.init), unit: "kcal"),
            protein: GoalProgress(current: totals.proteinGrams, goal: goals.proteinGrams.map(Double.init), unit: "g protein"),
            workouts: workouts.filter { calendar.isDate($0.date, inSameDayAs: day) }
        )
    }
}
