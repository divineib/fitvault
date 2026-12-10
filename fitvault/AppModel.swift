// file: AppModel.swift
// what: holds the open database, the app lock, and app-wide info that screens need.
// story: us01, us02, us03, us04, us06, us08, us09, us10, us11, us13, us14

import Foundation

final class AppModel: ObservableObject {
    // the open, encrypted database (nil only if opening failed)
    let database: Database?

    // the app lock (nil only if the database failed to open)
    let lock: LockManager?

    // saved workouts (nil only if the database failed to open)
    let workouts: WorkoutStore?

    // daily goals (nil only if the database failed to open)
    let goals: GoalsStore?

    // saved meals (nil only if the database failed to open)
    let meals: MealStore?

    // workout templates (nil only if the database failed to open)
    let templates: TemplateStore?

    // saved sleep entries (nil only if the database failed to open)
    let sleep: SleepStore?

    // saved body weights (nil only if the database failed to open)
    let weight: WeightStore?

    // daily reminders (nil only if the database failed to open)
    let reminders: ReminderStore?

    // shown on screen if the database could not be opened
    let startupError: String?

    // us18: the tab that's open, kept here so unlocking goes back to the same tab
    @Published var selectedTab: AppTab = .home

    // how many times the vault has been opened. proves data survives restarts.
    @Published var launchCount: Int = 0

    init() {
        // us13: remove any export files a closed app left behind
        DataExport.cleanUpLeftovers()

        do {
            let db = try AppDatabase.openDefault()
            let settings = SettingsStore(database: db)
            database = db
            lock = LockManager(settings: settings)
            workouts = WorkoutStore(database: db)
            goals = GoalsStore(settings: settings)
            meals = MealStore(database: db)
            sleep = SleepStore(database: db)
            templates = TemplateStore(database: db)
            weight = WeightStore(database: db)
            reminders = ReminderStore(settings: settings)
            startupError = nil

            #if DEBUG
            // us11: made-up history for testing the charts, only when asked for
            if CommandLine.arguments.contains("-sample-history"), let meals, let sleep, let weight {
                SampleHistory.add(to: meals, sleep: sleep, weight: weight)
            }
            #endif

            // count this launch and save it in the encrypted database
            let count = (settings.int("launch_count") ?? 0) + 1
            settings.set("launch_count", to: String(count))
            launchCount = count
        } catch {
            database = nil
            lock = nil
            workouts = nil
            goals = nil
            meals = nil
            sleep = nil
            templates = nil
            weight = nil
            reminders = nil
            startupError = "could not open the encrypted database: \(error)"
        }
    }

    // us13: every log, as csv files, one per log type
    func exportFiles() -> [ExportFile] {
        DataExport.makeFiles(
            workouts: workouts?.workouts ?? [],
            meals: meals?.days.flatMap(\.meals) ?? [],
            sleep: sleep?.entries ?? [],
            weights: weight?.entries ?? []
        )
    }

    // us13: erases everything and goes back to first-time setup.
    // the screen asks for the pin and a final confirm before calling this.
    func deleteAllData() throws {
        guard let database else { return }
        try AppDatabase.deleteAllData(in: database)
        workouts?.reload()
        meals?.reload()
        goals?.reload()
        sleep?.reload()
        weight?.reload()
        templates?.reload()
        reminders?.reload()
        launchCount = 0
        selectedTab = .home
        lock?.resetAfterDeleteAll()
    }
}

// us18: the app's tabs
enum AppTab: Hashable {
    case home, workouts, meals, body, settings
}
