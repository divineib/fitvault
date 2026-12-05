// file: GoalsStore.swift
// what: saves and loads the daily goals in the encrypted database (in the settings table).
// story: us06, us13

import Foundation

final class GoalsStore: ObservableObject {
    // the current goals
    @Published private(set) var goals = DailyGoals()

    private let settings: SettingsStore

    // names used in the settings table
    private enum Keys {
        static let calories = "goal_calories"
        static let protein = "goal_protein_grams"
        static let sleep = "goal_sleep_hours"
    }

    init(settings: SettingsStore) {
        self.settings = settings
        reload()
    }

    // reads the goals from the database (also used after deleting all data)
    func reload() {
        goals = DailyGoals(
            calories: settings.int(Keys.calories),
            proteinGrams: settings.int(Keys.protein),
            sleepHours: settings.string(Keys.sleep).flatMap(Double.init)
        )
    }

    // saves new goals as one unit. a nil goal is removed from the database.
    // if any write fails, nothing is kept, the goals stay as they were, and the error is passed on.
    func save(_ newGoals: DailyGoals) throws {
        try settings.database.transaction {
            try store(newGoals.calories.map(String.init), as: Keys.calories)
            try store(newGoals.proteinGrams.map(String.init), as: Keys.protein)
            try store(newGoals.sleepHours.map { String($0) }, as: Keys.sleep)
        }
        goals = newGoals
    }

    private func store(_ value: String?, as name: String) throws {
        if let value {
            try settings.setOrFail(name, to: value)
        } else {
            try settings.removeOrFail(name)
        }
    }
}
