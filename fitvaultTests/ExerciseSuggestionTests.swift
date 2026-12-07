// file: ExerciseSuggestionTests.swift
// what: tests that exercise name suggestions match the first letters typed,
//       put the most used names first, and only use saved workouts.
// story: us16

import Foundation
import Testing
@testable import fitvault

struct ExerciseSuggestionTests {
    let day = Date(timeIntervalSince1970: 1_780_000_000)

    func workout(_ names: [String]) -> Workout {
        Workout(name: "workout", date: day, exercises: names.map { Exercise(name: $0, sets: [WorkoutSet(reps: 5, weight: 100)]) })
    }

    var history: [Workout] {
        [
            workout(["squat", "bench press", "dumbbell row"]),
            workout(["squat", "dumbbell shoulder press", "incline walk"]),
            workout(["Squat", "stretching"]),
        ]
    }

    @Test func firstLettersFindMatchingNames() {
        #expect(ExerciseSuggestions.matches(for: "du", in: history) == ["dumbbell row", "dumbbell shoulder press"])
        #expect(ExerciseSuggestions.matches(for: "inc", in: history) == ["incline walk"])
    }

    @Test func aWordInsideTheNameAlsoMatches() {
        #expect(ExerciseSuggestions.matches(for: "pr", in: history) == ["bench press", "dumbbell shoulder press"])
    }

    @Test func matchingIgnoresCapitalsAndCountsThemAsOne() {
        // "squat" and "Squat" are the same exercise, used 3 times
        #expect(ExerciseSuggestions.matches(for: "SQ", in: history) == ["squat"])
    }

    @Test func mostUsedComesFirst() {
        let workouts = history + [workout(["stretching"]), workout(["stretching"])]
        #expect(ExerciseSuggestions.matches(for: "s", in: workouts) == ["squat", "stretching", "dumbbell shoulder press"])
    }

    @Test func atMostThreeAreShown() {
        let many = [workout(["s1", "s2", "s3", "s4", "s5"])]
        #expect(ExerciseSuggestions.matches(for: "s", in: many).count == 3)
    }

    @Test func blankOrNoMatchGivesNothing() {
        #expect(ExerciseSuggestions.matches(for: "", in: history).isEmpty)
        #expect(ExerciseSuggestions.matches(for: "   ", in: history).isEmpty)
        #expect(ExerciseSuggestions.matches(for: "deadlift", in: history).isEmpty)
        #expect(ExerciseSuggestions.matches(for: "sq", in: []).isEmpty)
    }

    @Test func aFullyTypedNameStopsSuggestingItself() {
        // after tapping a suggestion the box holds the whole name, so the list goes away
        #expect(ExerciseSuggestions.matches(for: "incline walk", in: history).isEmpty)
    }

    @Test func suggestionsComeFromSavedWorkouts() throws {
        let store = WorkoutStore(database: try TestHelpers.makeDatabase())
        #expect(ExerciseSuggestions.matches(for: "ben", in: store.workouts).isEmpty)
        try store.save(workout(["bench press"]))
        #expect(ExerciseSuggestions.matches(for: "ben", in: store.workouts) == ["bench press"])
    }
}
