// file: DataControlTests.swift
// what: tests exporting every log as csv (one file per log type) and deleting all data.
// story: us13

import Foundation
import Testing
@testable import fitvault

struct DataControlTests {
    let day = Date(timeIntervalSince1970: 1_800_000_000)

    var sampleWorkout: Workout {
        Workout(name: "legs and walk", date: day, exercises: [
            Exercise(name: "squat", sets: [WorkoutSet(reps: 8, weight: 185, seconds: 159), WorkoutSet(reps: 8, weight: 185)]),
            Exercise(name: "incline walk", sets: [], kind: .timed, durationSeconds: 1800, speedMph: 3, inclinePercent: 12),
        ])
    }

    // MARK: export

    @Test func oneFilePerLogType() {
        let files = DataExport.makeFiles(workouts: [], meals: [], sleep: [], weights: [])
        #expect(files.map(\.name) == ["fitvault-workouts.csv", "fitvault-meals.csv", "fitvault-sleep.csv", "fitvault-weight.csv"])
        // every file has its header row even with no data
        #expect(files.allSatisfy { $0.text.hasSuffix("\n") && !$0.text.isEmpty })
    }

    @Test func workoutsHaveOneRowPerSetAndOnePerTimedExercise() {
        let lines = DataExport.workoutsCSV([sampleWorkout]).split(separator: "\n")
        let date = DayKey.text(for: day)
        #expect(lines.count == 4)
        #expect(lines[0] == "date,workout,exercise,type,set,reps,weight_lbs,set_time,minutes,speed_mph,incline_percent")
        #expect(lines[1] == "\(date),legs and walk,squat,lifting,1,8,185,2:39,,,")
        #expect(lines[2] == "\(date),legs and walk,squat,lifting,2,8,185,,,,")
        #expect(lines[3] == "\(date),legs and walk,incline walk,timed,,,,,30,3,12")
    }

    @Test func mealsKeepBlankOptionalNumbersBlank() {
        let meal = Meal(name: "chicken and rice", date: day, calories: 650, proteinGrams: 45, carbsGrams: 70.5, fatGrams: nil)
        let lines = DataExport.mealsCSV([meal]).split(separator: "\n")
        #expect(lines[0] == "date,time,meal,calories,protein_g,carbs_g,fat_g")
        #expect(lines[1].hasSuffix(",chicken and rice,650,45,70.5,"))
    }

    @Test func sleepAndWeightRows() {
        let sleep = DataExport.sleepCSV([SleepEntry(day: "2026-11-30", hours: 7.5, rating: 4)])
        #expect(sleep == "date,hours,rating\n2026-11-30,7.5,4\n")
        let weight = DataExport.weightCSV([WeightEntry(date: day, pounds: 182.4)]).split(separator: "\n")
        #expect(weight[0] == "date,weight_lbs,weight_kg")
        #expect(weight[1].hasSuffix(",182.4,82.74"))
    }

    @Test func commasAndQuotesAreEscaped() {
        #expect(DataExport.escape("plain") == "plain")
        #expect(DataExport.escape("rice, beans") == "\"rice, beans\"")
        #expect(DataExport.escape("the \"big\" salad") == "\"the \"\"big\"\" salad\"")
    }

    @Test func rowsComeOutOldestFirst() {
        let older = Meal(name: "first", date: day, calories: 100, proteinGrams: 1)
        let newer = Meal(name: "second", date: day.addingTimeInterval(3600), calories: 200, proteinGrams: 2)
        let lines = DataExport.mealsCSV([newer, older]).split(separator: "\n")
        #expect(lines[1].contains("first"))
        #expect(lines[2].contains("second"))
    }

    @Test func filesAreWrittenAndCleanedUp() throws {
        let files = DataExport.makeFiles(workouts: [sampleWorkout], meals: [], sleep: [], weights: [])
        let urls = try DataExport.write(files)
        #expect(urls.count == 4)
        #expect(try String(contentsOf: urls[0], encoding: .utf8) == files[0].text)
        DataExport.cleanUp(urls)
        #expect(urls.allSatisfy { !FileManager.default.fileExists(atPath: $0.path) })
    }

    // MARK: delete all

    @Test func deleteAllEmptiesEveryTable() throws {
        let db = try TestHelpers.makeDatabase()
        let settings = SettingsStore(database: db)
        let lock = LockManager(settings: settings, iterations: 1_000)
        try lock.createPin("2468", useBiometrics: false)
        try WorkoutStore(database: db).save(sampleWorkout)
        try MealStore(database: db).save(Meal(name: "meal", date: day, calories: 300, proteinGrams: 20))
        try SleepStore(database: db).save(SleepEntry(day: "2026-11-30", hours: 8, rating: 5))
        try WeightStore(database: db).save(WeightEntry(date: day, pounds: 182))
        try TemplateStore(database: db).save(WorkoutTemplate(name: "leg day", exercises: sampleWorkout.exercises))
        try GoalsStore(settings: settings).save(DailyGoals(calories: 2200, proteinGrams: 180, sleepHours: 7.5))
        #expect(try AppDatabase.rowCount(in: db) > 0)

        try AppDatabase.deleteAllData(in: db)

        #expect(try AppDatabase.rowCount(in: db) == 0)
        // the pin is gone too, so a fresh lock manager is back at first-time setup
        #expect(!LockManager(settings: settings, iterations: 1_000).hasPin)
    }

    @Test func tablesStillWorkAfterDeleteAll() throws {
        let db = try TestHelpers.makeDatabase()
        try MealStore(database: db).save(Meal(name: "meal", date: day, calories: 300, proteinGrams: 20))
        try AppDatabase.deleteAllData(in: db)
        let meals = MealStore(database: db)
        try meals.save(Meal(name: "new meal", date: day, calories: 400, proteinGrams: 30))
        #expect(meals.days.flatMap(\.meals).map(\.name) == ["new meal"])
    }

    @Test func lockGoesBackToFirstTimeSetup() throws {
        let lock = LockManager(settings: SettingsStore(database: try TestHelpers.makeDatabase()), iterations: 1_000)
        try lock.createPin("2468", useBiometrics: true)
        #expect(lock.hasPin && lock.isUnlocked)
        lock.resetAfterDeleteAll()
        #expect(!lock.hasPin)
        #expect(!lock.isUnlocked)
        #expect(!lock.biometricsEnabled)
    }
}
