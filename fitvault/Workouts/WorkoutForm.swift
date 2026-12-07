// file: WorkoutForm.swift
// what: the editable version of a workout used by the editor screen.
//       numbers are kept as text while typing, then checked and turned into a real workout on save.
//       an exercise can be lifting (sets) or timed (minutes, plus speed and incline for cardio).
// story: us03, us18, us19

import Foundation

// a problem with what the user typed, shown in an alert
struct FormProblem: Error, Equatable {
    let message: String
}

// one set row in the editor
struct SetForm: Identifiable, Equatable {
    let id = UUID()
    var reps = ""
    var weight = ""
    // us19: optional, how long the set took, like "2:39"
    var time = ""

    var isBlank: Bool { reps.isEmpty && weight.isEmpty && time.isEmpty }
}

// one exercise section in the editor
struct ExerciseForm: Identifiable, Equatable {
    let id = UUID()
    var name = ""
    var sets: [SetForm] = [SetForm()]

    // us19: timed exercises (cardio, stretching) use these instead of sets
    var kind: ExerciseKind = .lifting
    var minutes = ""
    var speed = ""
    var incline = ""

    // adds a set that copies the last set's reps, weight, and time, so similar sets are one tap
    mutating func addSet() {
        let last = sets.last ?? SetForm()
        sets.append(SetForm(reps: last.reps, weight: last.weight, time: last.time))
    }

    // true if the user never typed anything here
    var isUntouched: Bool {
        name.trimmingCharacters(in: .whitespaces).isEmpty && sets.allSatisfy(\.isBlank)
            && minutes.isEmpty && speed.isEmpty && incline.isEmpty
    }
}

struct WorkoutForm: Equatable {
    // limits that catch typos (like 1350 instead of 135)
    static let maxReps = 999
    static let maxWeight = 2000.0
    // us19 limits
    static let maxMinutes = 600.0
    static let maxSetSeconds = 60 * 60
    static let maxSpeed = 30.0
    static let maxIncline = 30.0

    // nil for a new workout, or the id of the workout being edited
    var workoutId: String?
    var name = ""
    var date = Date()
    var exercises: [ExerciseForm] = [ExerciseForm()]

    var isEditing: Bool { workoutId != nil }

    // a blank form for a new workout
    init() {}

    // a form filled in from a saved workout, for editing
    init(workout: Workout) {
        workoutId = workout.id
        name = workout.name
        date = workout.date
        exercises = workout.exercises.map { exercise in
            ExerciseForm(
                name: exercise.name,
                sets: exercise.kind == .timed ? [SetForm()] : exercise.sets.map { set in
                    SetForm(
                        reps: String(set.reps),
                        weight: WeightText.format(set.weight),
                        time: set.seconds.map(TimeText.clock) ?? ""
                    )
                },
                kind: exercise.kind,
                minutes: exercise.durationSeconds.map { WeightText.format(Double($0) / 60) } ?? "",
                speed: exercise.speedMph.map(WeightText.format) ?? "",
                incline: exercise.inclinePercent.map(WeightText.format) ?? ""
            )
        }
    }

    mutating func addExercise() {
        exercises.append(ExerciseForm())
    }

    // checks everything and builds the workout to save. throws a FormProblem if something is wrong.
    func makeWorkout(now: Date = Date(), calendar: Calendar = .current) throws -> Workout {
        // us18: a workout can be today or earlier, not on a day that hasn't come yet
        let startOfTomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
        guard date < startOfTomorrow else {
            throw FormProblem(message: "the workout date can't be in the future.")
        }

        // skip exercise sections the user never touched
        let filledIn = exercises.filter { !$0.isUntouched }
        guard !filledIn.isEmpty else {
            throw FormProblem(message: "add at least one exercise.")
        }

        var result: [Exercise] = []
        for (index, exercise) in filledIn.enumerated() {
            let exerciseName = exercise.name.trimmingCharacters(in: .whitespaces)
            guard !exerciseName.isEmpty else {
                throw FormProblem(message: "exercise \(index + 1) needs a name.")
            }
            // us19: a timed exercise has a length of time instead of sets
            if exercise.kind == .timed {
                result.append(try parseTimed(exercise, name: exerciseName))
                continue
            }
            guard !exercise.sets.isEmpty else {
                throw FormProblem(message: "\(exerciseName) needs at least one set.")
            }

            var sets: [WorkoutSet] = []
            for (setIndex, set) in exercise.sets.enumerated() {
                let label = "\(exerciseName), set \(setIndex + 1)"
                sets.append(try parse(set, label: label))
            }
            result.append(Exercise(name: exerciseName, sets: sets))
        }

        let workoutName = name.trimmingCharacters(in: .whitespaces)
        return Workout(
            id: workoutId ?? UUID().uuidString,
            name: workoutName.isEmpty ? "workout" : workoutName,
            date: date,
            exercises: result
        )
    }

    // turns the typed text for one set into numbers
    private func parse(_ set: SetForm, label: String) throws -> WorkoutSet {
        guard let reps = Int(set.reps), reps >= 1, reps <= WorkoutForm.maxReps else {
            throw FormProblem(message: "\(label): reps must be a whole number from 1 to \(WorkoutForm.maxReps).")
        }

        // blank weight means bodyweight (0 lbs). accept a comma as the decimal point too.
        let weightText = set.weight.replacingOccurrences(of: ",", with: ".")
        let weight = weightText.isEmpty ? 0 : Double(weightText)
        guard let weight, weight >= 0, weight <= WorkoutForm.maxWeight else {
            throw FormProblem(message: "\(label): weight must be a number from 0 to \(Int(WorkoutForm.maxWeight)) lbs.")
        }

        // us19: blank time is fine. otherwise it must be minutes:seconds, like 2:39.
        let timeText = set.time.trimmingCharacters(in: .whitespaces)
        var seconds: Int? = nil
        if !timeText.isEmpty {
            guard let parsed = TimeText.parseClock(timeText), parsed > 0, parsed <= WorkoutForm.maxSetSeconds else {
                throw FormProblem(message: "\(label): time must look like 2:39 (minutes:seconds), up to 60:00.")
            }
            seconds = parsed
        }
        return WorkoutSet(reps: reps, weight: weight, seconds: seconds)
    }

    // us19: a timed exercise needs minutes. speed and incline are optional.
    private func parseTimed(_ exercise: ExerciseForm, name: String) throws -> Exercise {
        guard let minutes = number(exercise.minutes), minutes > 0, minutes <= WorkoutForm.maxMinutes else {
            throw FormProblem(message: "\(name): minutes must be a number from more than 0 up to \(Int(WorkoutForm.maxMinutes)).")
        }
        let speed = try optionalNumber(exercise.speed, max: WorkoutForm.maxSpeed,
                                       problem: "\(name): speed must be a number from 0 to \(Int(WorkoutForm.maxSpeed)) mph.")
        let incline = try optionalNumber(exercise.incline, max: WorkoutForm.maxIncline,
                                         problem: "\(name): incline must be a number from 0 to \(Int(WorkoutForm.maxIncline)) percent.")
        return Exercise(
            name: name,
            sets: [],
            kind: .timed,
            durationSeconds: Int((minutes * 60).rounded()),
            speedMph: speed,
            inclinePercent: incline
        )
    }

    // text to a number, accepting a comma as the decimal point. nil if blank or not a number.
    private func number(_ text: String) -> Double? {
        Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
    }

    // blank is fine (nil). otherwise a number from 0 to max.
    private func optionalNumber(_ text: String, max: Double, problem: String) throws -> Double? {
        if text.trimmingCharacters(in: .whitespaces).isEmpty { return nil }
        guard let value = number(text), value >= 0, value <= max else {
            throw FormProblem(message: problem)
        }
        return value
    }
}
