// file: Workout.swift
// what: the saved workout data (a workout has exercises, an exercise has sets)
//       and the rule for sorting history newest first.
//       an exercise is either lifting (sets of reps and weight) or timed (cardio or stretching).
// story: us03, us08, us19

import Foundation

// one set: how many reps and how heavy
// codable (us08) so a template can keep its exercises as text in the database
struct WorkoutSet: Equatable, Codable {
    var reps: Int
    // always in pounds
    var weight: Double
    // us19: how long the set took, in seconds (nil if not entered)
    var seconds: Int? = nil
}

// us19: lifting is sets of reps and weight. timed is one length of time, like a 30-minute walk.
enum ExerciseKind: String, Equatable, Codable {
    case lifting, timed
}

// one exercise, like "bench press" or "incline walk"
struct Exercise: Equatable, Codable {
    var name: String
    // lifting sets in order (empty for a timed exercise)
    var sets: [WorkoutSet]
    var kind: ExerciseKind = .lifting
    // timed only: how long, in seconds
    var durationSeconds: Int? = nil
    // timed only, optional: treadmill speed in mph and incline in percent
    var speedMph: Double? = nil
    var inclinePercent: Double? = nil
}

// one workout session
struct Workout: Identifiable, Equatable {
    // a uuid string, also used as the id in the database
    var id: String = UUID().uuidString
    var name: String
    var date: Date
    var exercises: [Exercise]

    // total sets across all exercises (shown in the history list)
    var setCount: Int {
        exercises.reduce(0) { total, exercise in total + exercise.sets.count }
    }
}

enum WorkoutSorting {
    // newest date first. if two have the same date, sort by name so the order never jumps around.
    static func newestFirst(_ workouts: [Workout]) -> [Workout] {
        workouts.sorted { a, b in
            if a.date != b.date { return a.date > b.date }
            return a.name < b.name
        }
    }
}

// us19: times as text, like "2:39" for a set or "30 min" for a walk
enum TimeText {
    // 159 seconds as "2:39"
    static func clock(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    // 1800 seconds as "30 min", 90 seconds as "1:30 min"
    static func minutes(_ seconds: Int) -> String {
        seconds % 60 == 0 ? "\(seconds / 60) min" : "\(clock(seconds)) min"
    }

    // "2:39" as 159 seconds. nil if it isn't minutes:seconds with seconds from 00 to 59.
    static func parseClock(_ text: String) -> Int? {
        let parts = text.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, parts[1].count == 2,
              let minutes = Int(parts[0]), let seconds = Int(parts[1]),
              minutes >= 0, (0...59).contains(seconds) else { return nil }
        return minutes * 60 + seconds
    }

    // the short line shown in history for one exercise, like "incline walk 30 min"
    static func summary(_ exercise: Exercise) -> String {
        guard exercise.kind == .timed, let seconds = exercise.durationSeconds else { return exercise.name }
        return "\(exercise.name) \(minutes(seconds))"
    }
}

enum WeightText {
    // shows 135 as "135" and 52.5 as "52.5" (no commas, so it can go back into a text field)
    static func format(_ weight: Double) -> String {
        weight.formatted(.number.precision(.fractionLength(0...2)).grouping(.never))
    }
}
