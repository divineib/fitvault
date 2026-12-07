// file: ExerciseSuggestions.swift
// what: finds exercise names from past workouts that match what the user is typing.
//       it only looks at workouts already saved on the phone. nothing is sent anywhere.
// story: us16

import Foundation

enum ExerciseSuggestions {
    // how many suggestions to show at once
    static let limit = 3

    // names from past workouts that start with the typed letters (or have a word that does,
    // so "pr" finds "bench press"). most used first, then a to z. empty if nothing is typed.
    static func matches(for typed: String, in workouts: [Workout], limit: Int = limit) -> [String] {
        let search = typed.trimmingCharacters(in: .whitespaces).lowercased()
        guard !search.isEmpty else { return [] }

        // count how many times each name was used. names are compared in lowercase,
        // so "Squat" and "squat" count as one, but the spelling used most is what's shown.
        var counts: [String: Int] = [:]
        var spellings: [String: [String: Int]] = [:]
        for workout in workouts {
            for exercise in workout.exercises {
                let key = exercise.name.lowercased()
                counts[key, default: 0] += 1
                spellings[key, default: [:]][exercise.name, default: 0] += 1
            }
        }

        let found = counts.keys.filter { name in
            name != search && (name.hasPrefix(search) || name.split(separator: " ").contains { $0.hasPrefix(search) })
        }

        let sorted = found.sorted { a, b in
            if counts[a] != counts[b] { return counts[a]! > counts[b]! }
            return a < b
        }
        return sorted.prefix(limit).map { key in
            let options = spellings[key] ?? [:]
            return options.max { a, b in a.value != b.value ? a.value < b.value : a.key > b.key }?.key ?? key
        }
    }
}
