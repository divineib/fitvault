// file: WorkoutTemplate.swift
// what: a saved workout plan (like "push day") that a new workout can start from,
//       and the rules for a template's name.
// story: us08

import Foundation

struct WorkoutTemplate: Identifiable, Equatable {
    var id: String = UUID().uuidString
    var name: String
    // the exercises, with their sets or minutes, copied into a new workout when it starts
    var exercises: [Exercise]
}

enum TemplateRules {
    static let maxNameLength = 40

    // a trimmed name that isn't blank and isn't too long. throws a FormProblem if it is.
    static func checkedName(_ text: String) throws -> String {
        let name = text.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else {
            throw FormProblem(message: "give the template a name, like push day.")
        }
        guard name.count <= maxNameLength else {
            throw FormProblem(message: "template names can be up to \(maxNameLength) letters.")
        }
        return name
    }

    // builds a template from what's in the workout editor. the exercises are checked
    // the same way as when saving a workout, so a template can't hold a broken set.
    static func makeTemplate(from form: WorkoutForm, name: String) throws -> WorkoutTemplate {
        let checked = try checkedName(name)
        let workout = try form.makeWorkout()
        return WorkoutTemplate(name: checked, exercises: workout.exercises)
    }
}

extension WorkoutForm {
    // us08: a new workout that starts with every exercise from a template, dated now
    init(template: WorkoutTemplate, date: Date = Date()) {
        let filled = WorkoutForm(workout: Workout(name: template.name, date: date, exercises: template.exercises))
        self = filled
        workoutId = nil
    }
}
