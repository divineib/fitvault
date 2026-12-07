// file: DataExport.swift
// what: turns every log into csv text (one file per log type: workouts, meals, sleep,
//       and body weight) and writes the files to a private temporary folder for sharing.
// story: us13

import Foundation

struct ExportFile: Equatable {
    var name: String      // like "fitvault-meals.csv"
    var text: String
}

enum DataExport {
    // one csv file for each kind of log
    static func makeFiles(workouts: [Workout], meals: [Meal], sleep: [SleepEntry], weights: [WeightEntry]) -> [ExportFile] {
        [
            ExportFile(name: "fitvault-workouts.csv", text: workoutsCSV(workouts)),
            ExportFile(name: "fitvault-meals.csv", text: mealsCSV(meals)),
            ExportFile(name: "fitvault-sleep.csv", text: sleepCSV(sleep)),
            ExportFile(name: "fitvault-weight.csv", text: weightCSV(weights)),
        ]
    }

    // one row per set. a timed exercise (cardio, stretching) is one row with its minutes.
    static func workoutsCSV(_ workouts: [Workout]) -> String {
        var rows = [["date", "workout", "exercise", "type", "set", "reps", "weight_lbs", "set_time", "minutes", "speed_mph", "incline_percent"]]
        for workout in workouts.sorted(by: { $0.date < $1.date }) {
            let date = day(workout.date)
            for exercise in workout.exercises {
                if exercise.kind == .timed {
                    rows.append([date, workout.name, exercise.name, "timed", "", "", "", "",
                                 exercise.durationSeconds.map { number(Double($0) / 60) } ?? "",
                                 exercise.speedMph.map(number) ?? "",
                                 exercise.inclinePercent.map(number) ?? ""])
                } else {
                    for (index, set) in exercise.sets.enumerated() {
                        rows.append([date, workout.name, exercise.name, "lifting", String(index + 1),
                                     String(set.reps), number(set.weight),
                                     set.seconds.map(TimeText.clock) ?? "", "", "", ""])
                    }
                }
            }
        }
        return csv(rows)
    }

    static func mealsCSV(_ meals: [Meal]) -> String {
        var rows = [["date", "time", "meal", "calories", "protein_g", "carbs_g", "fat_g"]]
        for meal in meals.sorted(by: { $0.date < $1.date }) {
            rows.append([day(meal.date), time(meal.date), meal.name, String(meal.calories),
                         number(meal.proteinGrams), meal.carbsGrams.map(number) ?? "", meal.fatGrams.map(number) ?? ""])
        }
        return csv(rows)
    }

    static func sleepCSV(_ entries: [SleepEntry]) -> String {
        var rows = [["date", "hours", "rating"]]
        for entry in entries.sorted(by: { $0.day < $1.day }) {
            rows.append([entry.day, number(entry.hours), String(entry.rating)])
        }
        return csv(rows)
    }

    static func weightCSV(_ entries: [WeightEntry]) -> String {
        var rows = [["date", "weight_lbs", "weight_kg"]]
        for entry in entries.sorted(by: { $0.date < $1.date }) {
            rows.append([day(entry.date), number(entry.pounds), number(WeightUnit.kg.fromPounds(entry.pounds))])
        }
        return csv(rows)
    }

    // writes the files to a new private folder in the app's temp folder and returns their urls.
    // the share sheet deletes the folder when it closes.
    static func write(_ files: [ExportFile]) throws -> [URL] {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("export-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return try files.map { file in
            let url = folder.appendingPathComponent(file.name)
            try Data(file.text.utf8).write(to: url, options: [.atomic, .completeFileProtection])
            return url
        }
    }

    // removes the temporary export folder
    static func cleanUp(_ urls: [URL]) {
        guard let folder = urls.first?.deletingLastPathComponent() else { return }
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: csv helpers

    // rows joined with commas and new lines. a value with a comma, quote, or line break
    // goes in quotes, with any quote inside doubled, so spreadsheets read it right.
    // a name starting with = + - or @ gets a ' in front, so a spreadsheet shows it as text
    // instead of running it as a formula. numbers are never changed.
    static func csv(_ rows: [[String]]) -> String {
        rows.map { row in row.map(escape).joined(separator: ",") }.joined(separator: "\n") + "\n"
    }

    static func escape(_ value: String) -> String {
        var text = value
        if let first = text.first, "=+-@".contains(first), Double(text) == nil {
            text = "'" + text
        }
        guard text.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" || $0 == "\r" }) else { return text }
        return "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    // removes any export folders left behind (for example if the app closed while the
    // share sheet was open). run when the app starts.
    static func cleanUpLeftovers() {
        let temp = FileManager.default.temporaryDirectory
        let names = (try? FileManager.default.contentsOfDirectory(atPath: temp.path)) ?? []
        for name in names where name.hasPrefix("export-") {
            try? FileManager.default.removeItem(at: temp.appendingPathComponent(name))
        }
    }

    private static func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...2)).grouping(.never).locale(Locale(identifier: "en_US_POSIX")))
    }

    private static func day(_ date: Date) -> String { DayKey.text(for: date) }

    private static func time(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
    }
}
