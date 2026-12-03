// file: TemplateTests.swift
// what: tests creating, renaming, and deleting workout templates, starting a workout
//       from one, and saving more than 7.
// story: us08

import Foundation
import Testing
@testable import fitvault

struct TemplateTests {
    let day = Date(timeIntervalSince1970: 1_800_000_000)

    var pushDay: [Exercise] {
        [
            Exercise(name: "bench press", sets: [WorkoutSet(reps: 5, weight: 135), WorkoutSet(reps: 5, weight: 135, seconds: 97)]),
            Exercise(name: "overhead press", sets: [WorkoutSet(reps: 8, weight: 65)]),
            Exercise(name: "incline walk", sets: [], kind: .timed, durationSeconds: 1800, speedMph: 3, inclinePercent: 12),
        ]
    }

    func filledForm() -> WorkoutForm {
        var form = WorkoutForm()
        form.name = "push day"
        form.exercises = [
            ExerciseForm(name: "bench press", sets: [SetForm(reps: "5", weight: "135")]),
            ExerciseForm(name: "incline walk", kind: .timed, minutes: "30"),
        ]
        return form
    }

    // MARK: rules

    @Test func nameIsTrimmed() throws {
        #expect(try TemplateRules.checkedName("  push day ") == "push day")
    }

    @Test func blankNameIsRejected() {
        #expect(throws: FormProblem(message: "give the template a name, like push day.")) {
            try TemplateRules.checkedName("   ")
        }
    }

    @Test func longNameIsRejected() {
        #expect(throws: FormProblem(message: "template names can be up to 40 letters.")) {
            try TemplateRules.checkedName(String(repeating: "a", count: 41))
        }
    }

    @Test func templateComesFromTheEditor() throws {
        let template = try TemplateRules.makeTemplate(from: filledForm(), name: "push day")
        #expect(template.name == "push day")
        #expect(template.exercises.map(\.name) == ["bench press", "incline walk"])
        #expect(template.exercises[1].durationSeconds == 1800)
    }

    @Test func emptyWorkoutCantBeATemplate() {
        #expect(throws: FormProblem(message: "add at least one exercise.")) {
            try TemplateRules.makeTemplate(from: WorkoutForm(), name: "empty")
        }
    }

    // MARK: starting a workout

    @Test func startingFromATemplateFillsEveryExercise() throws {
        let template = WorkoutTemplate(name: "push day", exercises: pushDay)
        let form = WorkoutForm(template: template, date: day)
        #expect(form.workoutId == nil)          // a new workout, not an edit
        #expect(form.name == "push day")
        #expect(form.date == day)
        #expect(form.exercises.map(\.name) == ["bench press", "overhead press", "incline walk"])
        #expect(form.exercises[0].sets.map(\.reps) == ["5", "5"])
        #expect(form.exercises[0].sets[1].time == "1:37")
        #expect(form.exercises[2].kind == .timed)
        #expect(form.exercises[2].minutes == "30")

        // saving it right away gives the same exercises as the template
        #expect(try form.makeWorkout().exercises == pushDay)
    }

    @Test func eachStartIsANewWorkout() throws {
        let template = WorkoutTemplate(name: "push day", exercises: pushDay)
        let first = try WorkoutForm(template: template).makeWorkout()
        let second = try WorkoutForm(template: template).makeWorkout()
        #expect(first.id != second.id)
    }

    // MARK: database

    @Test func templatesSaveAndLoadBack() throws {
        let store = TemplateStore(database: try TestHelpers.makeDatabase())
        let template = WorkoutTemplate(name: "push day", exercises: pushDay)
        try store.save(template)
        #expect(store.templates == [template])
    }

    @Test func renameChangesOnlyTheName() throws {
        let store = TemplateStore(database: try TestHelpers.makeDatabase())
        let template = WorkoutTemplate(name: "push day", exercises: pushDay)
        try store.save(template)
        try store.rename(template, to: " chest and shoulders ")
        #expect(store.templates.count == 1)
        #expect(store.templates[0].name == "chest and shoulders")
        #expect(store.templates[0].exercises == pushDay)
    }

    @Test func renameToBlankIsRejected() throws {
        let store = TemplateStore(database: try TestHelpers.makeDatabase())
        let template = WorkoutTemplate(name: "push day", exercises: pushDay)
        try store.save(template)
        #expect(throws: FormProblem.self) { try store.rename(template, to: "") }
        #expect(store.templates[0].name == "push day")
    }

    @Test func deleteRemovesOnlyThatTemplate() throws {
        let store = TemplateStore(database: try TestHelpers.makeDatabase())
        let push = WorkoutTemplate(name: "push day", exercises: pushDay)
        let pull = WorkoutTemplate(name: "pull day", exercises: pushDay)
        try store.save(push)
        try store.save(pull)
        try store.delete(push)
        #expect(store.templates == [pull])
    }

    @Test func aWholeWeekAndMoreCanBeSaved() throws {
        let store = TemplateStore(database: try TestHelpers.makeDatabase())
        let names = ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday", "extra 1", "extra 2", "extra 3"]
        for name in names {
            try store.save(WorkoutTemplate(name: name, exercises: pushDay))
        }
        #expect(store.templates.count == 10)
        #expect(Set(store.templates.map(\.name)) == Set(names))
    }

    @Test func templatesStayAfterReopening() throws {
        let path = TestHelpers.tempDatabasePath()
        let key = TestHelpers.randomKey()
        let template = WorkoutTemplate(name: "push day", exercises: pushDay)

        let first = try Database(path: path, key: key)
        try AppDatabase.createTables(in: first)
        try TemplateStore(database: first).save(template)
        first.close()

        let second = try Database(path: path, key: key)
        try AppDatabase.createTables(in: second)
        #expect(TemplateStore(database: second).templates == [template])
    }

    @Test func listIsSortedByName() throws {
        let store = TemplateStore(database: try TestHelpers.makeDatabase())
        for name in ["push day", "Legs", "arms"] {
            try store.save(WorkoutTemplate(name: name, exercises: pushDay))
        }
        #expect(store.templates.map(\.name) == ["arms", "Legs", "push day"])
    }
}
