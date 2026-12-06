// file: DashboardTests.swift
// what: tests the home screen numbers: current / goal text, progress bars, what's left,
//       today's workouts, and that a new log shows up right away.
// story: us07

import Foundation
import Testing
@testable import fitvault

struct DashboardTests {
    let noon = Date(timeIntervalSince1970: 1_780_000_000)
    let goals = DailyGoals(calories: 2200, proteinGrams: 180, sleepHours: 7.5)

    func meal(_ calories: Int, _ protein: Double, at date: Date) -> Meal {
        Meal(name: "meal", date: date, calories: calories, proteinGrams: protein)
    }

    func workout(_ name: String, at date: Date) -> Workout {
        Workout(name: name, date: date, exercises: [Exercise(name: "squat", sets: [WorkoutSet(reps: 5, weight: 185)])])
    }

    // MARK: progress

    @Test func caloriesShowCurrentOverGoal() {
        let progress = GoalProgress(current: 1100, goal: 2200, unit: "kcal")
        #expect(progress.text == "1100 / 2200 kcal")
        #expect(progress.fraction == 0.5)
        #expect(progress.leftText == "1100 left")
    }

    @Test func proteinKeepsOneDecimal() {
        let progress = GoalProgress(current: 72.5, goal: 180, unit: "g protein")
        #expect(progress.text == "72.5 / 180 g protein")
    }

    @Test func goingOverShowsAFullBarAndHowMuchOver() {
        let progress = GoalProgress(current: 2500, goal: 2200, unit: "kcal")
        #expect(progress.fraction == 1)
        #expect(progress.leftText == "300 over")
        #expect(GoalProgress(current: 2200, goal: 2200, unit: "kcal").leftText == "goal reached")
    }

    @Test func noGoalMeansNoBar() {
        let progress = GoalProgress(current: 1100, goal: nil, unit: "kcal")
        #expect(progress.text == "1100 kcal")
        #expect(progress.fraction == nil)
        #expect(progress.leftText == nil)
    }

    @Test func emptyDayStartsAtZero() {
        let summary = DashboardSummary.make(totals: DailyTotals(meals: []), goals: goals, workouts: [], day: noon)
        #expect(summary.calories.text == "0 / 2200 kcal")
        #expect(summary.calories.fraction == 0)
        #expect(summary.workoutText == "no workout logged yet today")
    }

    // MARK: workouts today

    @Test func onlyTodaysWorkoutsCount() {
        let yesterday = noon.addingTimeInterval(-86_400)
        let summary = DashboardSummary.make(
            totals: DailyTotals(meals: []),
            goals: goals,
            workouts: [workout("leg day", at: noon), workout("old push day", at: yesterday)],
            day: noon
        )
        #expect(summary.workoutLogged)
        #expect(summary.workoutText == "workout logged: leg day")
    }

    @Test func noWorkoutTodayIsShown() {
        let yesterday = noon.addingTimeInterval(-86_400)
        let summary = DashboardSummary.make(totals: DailyTotals(meals: []), goals: goals,
                                            workouts: [workout("old push day", at: yesterday)], day: noon)
        #expect(!summary.workoutLogged)
    }

    // MARK: updates right away

    @Test func newMealShowsUpRightAway() throws {
        let db = try TestHelpers.makeDatabase()
        let meals = MealStore(database: db)
        let now = Date()
        #expect(DashboardSummary.make(totals: meals.totals(on: now), goals: goals, workouts: []).calories.current == 0)

        let start = Date()
        try meals.save(meal(650, 45, at: now))
        let summary = DashboardSummary.make(totals: meals.totals(on: now), goals: goals, workouts: [], day: now)
        let seconds = Date().timeIntervalSince(start)

        #expect(summary.calories.text == "650 / 2200 kcal")
        #expect(summary.protein.text == "45 / 180 g protein")
        #expect(seconds < 1)
    }

    @Test func newWorkoutShowsUpRightAway() throws {
        let workouts = WorkoutStore(database: try TestHelpers.makeDatabase())
        let now = Date()
        let start = Date()
        try workouts.save(workout("leg day", at: now))
        let summary = DashboardSummary.make(totals: DailyTotals(meals: []), goals: goals, workouts: workouts.workouts, day: now)
        #expect(summary.workoutLogged)
        #expect(Date().timeIntervalSince(start) < 1)
    }
}
