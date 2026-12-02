// file: TimedExerciseTests.swift
// what: tests timed exercises (minutes, speed, incline), optional set times,
//       how they show in history, and saving them next to lifting exercises.
// story: us19

import Foundation
import Testing
@testable import fitvault

struct TimedExerciseTests {
    let day = Date(timeIntervalSince1970: 1_800_000_000)

    func walk(minutes: String = "30", speed: String = "", incline: String = "") -> ExerciseForm {
        ExerciseForm(name: "incline walk", kind: .timed, minutes: minutes, speed: speed, incline: incline)
    }

    func squat(time: String = "") -> ExerciseForm {
        ExerciseForm(name: "squat", sets: [SetForm(reps: "8", weight: "185", time: time)])
    }

    func form(_ exercises: [ExerciseForm]) -> WorkoutForm {
        var form = WorkoutForm()
        form.name = "legs and cardio"
        form.date = day
        form.exercises = exercises
        return form
    }

    // MARK: set times

    @Test func clockTextReadsMinutesAndSeconds() {
        #expect(TimeText.parseClock("2:39") == 159)
        #expect(TimeText.parseClock("1:37") == 97)
        #expect(TimeText.parseClock("0:45") == 45)
        #expect(TimeText.parseClock("10:00") == 600)
    }

    @Test func badClockTextIsNotATime() {
        for bad in ["2:60", "2:5", "239", "2.39", ":30", "a:bc", "1:2:3"] {
            #expect(TimeText.parseClock(bad) == nil)
        }
    }

    @Test func clockTextWritesMinutesAndSeconds() {
        #expect(TimeText.clock(159) == "2:39")
        #expect(TimeText.clock(5) == "0:05")
        #expect(TimeText.minutes(1800) == "30 min")
        #expect(TimeText.minutes(90) == "1:30 min")
    }

    @Test func setTimeIsOptional() throws {
        let workout = try form([squat()]).makeWorkout()
        #expect(workout.exercises[0].sets[0].seconds == nil)
    }

    @Test func setTimeIsSavedInSeconds() throws {
        let workout = try form([squat(time: "2:39")]).makeWorkout()
        #expect(workout.exercises[0].sets[0].seconds == 159)
    }

    @Test func badSetTimeIsRejected() {
        #expect(throws: FormProblem(message: "squat, set 1: time must look like 2:39 (minutes:seconds), up to 60:00.")) {
            try form([squat(time: "2:75")]).makeWorkout()
        }
        #expect(throws: FormProblem.self) { try form([squat(time: "0:00")]).makeWorkout() }
        #expect(throws: FormProblem.self) { try form([squat(time: "61:00")]).makeWorkout() }
    }

    @Test func addSetCopiesTheTime() {
        var exercise = squat(time: "1:37")
        exercise.addSet()
        #expect(exercise.sets[1].time == "1:37")
    }

    // MARK: timed exercises

    @Test func timedExerciseSavesMinutesWithoutSets() throws {
        let exercise = try form([walk()]).makeWorkout().exercises[0]
        #expect(exercise.kind == .timed)
        #expect(exercise.durationSeconds == 1800)
        #expect(exercise.sets.isEmpty)
        #expect(exercise.speedMph == nil)
        #expect(exercise.inclinePercent == nil)
    }

    @Test func cardioCanSaveSpeedAndIncline() throws {
        let exercise = try form([walk(minutes: "30", speed: "3,2", incline: "12")]).makeWorkout().exercises[0]
        #expect(exercise.speedMph == 3.2)
        #expect(exercise.inclinePercent == 12)
    }

    @Test func stretchingWorksWithJustMinutes() throws {
        let stretch = ExerciseForm(name: "stretching", kind: .timed, minutes: "10")
        #expect(try form([stretch]).makeWorkout().exercises[0].durationSeconds == 600)
    }

    @Test func timedExerciseNeedsMinutes() {
        for bad in ["", "0", "-5", "601", "abc"] {
            #expect(throws: FormProblem(message: "incline walk: minutes must be a number from more than 0 up to 600.")) {
                try form([walk(minutes: bad)]).makeWorkout()
            }
        }
    }

    @Test func badSpeedOrInclineIsRejected() {
        #expect(throws: FormProblem(message: "incline walk: speed must be a number from 0 to 30 mph.")) {
            try form([walk(speed: "31")]).makeWorkout()
        }
        #expect(throws: FormProblem(message: "incline walk: incline must be a number from 0 to 30 percent.")) {
            try form([walk(incline: "abc")]).makeWorkout()
        }
    }

    @Test func historyShowsTimedNextToLifting() {
        let workout = Workout(name: "legs and cardio", date: day, exercises: [
            Exercise(name: "squat", sets: [WorkoutSet(reps: 8, weight: 185)]),
            Exercise(name: "incline walk", sets: [], kind: .timed, durationSeconds: 1800),
        ])
        #expect(workout.exercises.map(TimeText.summary) == ["squat", "incline walk 30 min"])
    }

    // MARK: database

    @Test func timedAndLiftingSaveTogetherAndLoadBack() throws {
        let store = WorkoutStore(database: try TestHelpers.makeDatabase())
        let workout = try form([squat(time: "2:39"), walk(minutes: "30", speed: "3", incline: "12")]).makeWorkout()
        try store.save(workout)
        #expect(store.workouts == [workout])

        let loaded = store.workouts[0]
        #expect(loaded.exercises[0].sets[0].seconds == 159)
        #expect(loaded.exercises[1].kind == .timed)
        #expect(loaded.exercises[1].durationSeconds == 1800)
        #expect(loaded.exercises[1].speedMph == 3)
        #expect(loaded.exercises[1].inclinePercent == 12)
    }

    @Test func editingATimedWorkoutKeepsItsValues() throws {
        let workout = try form([squat(time: "1:37"), walk(minutes: "30", speed: "3.5", incline: "12")]).makeWorkout()
        let editing = WorkoutForm(workout: workout)
        #expect(editing.exercises[0].sets[0].time == "1:37")
        #expect(editing.exercises[1].kind == .timed)
        #expect(editing.exercises[1].minutes == "30")
        #expect(editing.exercises[1].speed == "3.5")
        #expect(try editing.makeWorkout() == workout)
    }

    @Test func olderDatabasesGetTheNewColumns() throws {
        // a workout database from before us19, without the new columns
        let db = try Database(path: TestHelpers.tempDatabasePath(), key: TestHelpers.randomKey())
        try db.execute("CREATE TABLE workouts (id TEXT PRIMARY KEY, name TEXT NOT NULL, date REAL NOT NULL);")
        try db.execute("CREATE TABLE exercises (id INTEGER PRIMARY KEY AUTOINCREMENT, workout_id TEXT NOT NULL REFERENCES workouts(id) ON DELETE CASCADE, position INTEGER NOT NULL, name TEXT NOT NULL);")
        try db.execute("CREATE TABLE workout_sets (id INTEGER PRIMARY KEY AUTOINCREMENT, exercise_id INTEGER NOT NULL REFERENCES exercises(id) ON DELETE CASCADE, position INTEGER NOT NULL, reps INTEGER NOT NULL, weight_lbs REAL NOT NULL);")
        try db.execute("INSERT INTO workouts VALUES ('old', 'old push day', 1800000000);")
        try db.execute("INSERT INTO exercises (workout_id, position, name) VALUES ('old', 0, 'bench press');")
        try db.execute("INSERT INTO workout_sets (exercise_id, position, reps, weight_lbs) VALUES (1, 0, 5, 135);")

        try AppDatabase.createTables(in: db)
        try AppDatabase.createTables(in: db)   // running it twice is safe

        let old = WorkoutStore(database: db).workouts[0]
        #expect(old.exercises[0].kind == .lifting)
        #expect(old.exercises[0].sets == [WorkoutSet(reps: 5, weight: 135)])
    }
}
