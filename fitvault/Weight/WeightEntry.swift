// file: WeightEntry.swift
// what: one body weight reading, the lbs/kg unit, the form used to add a reading,
//       and the change from the reading before it.
//       weights are always saved in lbs. kg is only worked out for showing,
//       so switching units never changes what's saved.
// story: us10

import Foundation

// one saved reading
struct WeightEntry: Identifiable, Equatable {
    var id: String = UUID().uuidString
    var date: Date
    var pounds: Double
}

// the unit the user wants to see
enum WeightUnit: String, CaseIterable, Identifiable {
    case lbs, kg

    var id: String { rawValue }

    // the exact size of one pound in kilograms
    static let kgPerPound = 0.45359237

    // limits that catch typos, in this unit
    var range: ClosedRange<Double> {
        switch self {
        case .lbs: return 20...1000
        case .kg: return 10...450
        }
    }

    // a weight in lbs, shown in this unit
    func fromPounds(_ pounds: Double) -> Double {
        self == .lbs ? pounds : pounds * WeightUnit.kgPerPound
    }

    // a weight typed in this unit, turned into lbs for saving
    func toPounds(_ value: Double) -> Double {
        self == .lbs ? value : value / WeightUnit.kgPerPound
    }
}

// the editable version used by the add weight screen. the weight stays as text while typing.
struct WeightForm: Equatable {
    var date = Date()
    var weight = ""

    // checks the box and builds the reading (in lbs). throws a FormProblem if something is wrong.
    func makeEntry(unit: WeightUnit, now: Date = Date(), calendar: Calendar = .current) throws -> WeightEntry {
        // no days that haven't happened yet (the date picker stops this too)
        guard calendar.startOfDay(for: date) <= calendar.startOfDay(for: now) else {
            throw FormProblem(message: "the date can't be in the future.")
        }
        let trimmed = weight.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        if trimmed.isEmpty {
            throw FormProblem(message: "enter your weight.")
        }
        let range = unit.range
        guard let value = Double(trimmed), range.contains(value) else {
            throw FormProblem(message: "weight must be a number from \(Int(range.lowerBound)) to \(Int(range.upperBound)) \(unit.rawValue).")
        }
        return WeightEntry(date: date, pounds: unit.toPounds(value))
    }
}

// the words shown for body weights (WeightText is the workout one)
enum BodyWeightText {
    // a weight in the chosen unit with one decimal, like "182.4 lbs" or "82.7 kg"
    static func weight(_ pounds: Double, unit: WeightUnit) -> String {
        "\(number(unit.fromPounds(pounds))) \(unit.rawValue)"
    }

    // the change from the reading before, like "+1.2 lbs", "-0.5 kg", or "no change".
    // nil means this is the first reading, so there's nothing to compare to.
    static func change(_ pounds: Double?, unit: WeightUnit) -> String {
        guard let pounds else { return "first entry" }
        let shown = (unit.fromPounds(pounds) * 10).rounded() / 10
        if shown == 0 { return "no change" }
        let sign = shown > 0 ? "+" : "-"
        return "\(sign)\(number(abs(shown))) \(unit.rawValue) since last"
    }

    // one decimal place, no grouping, like 182.4
    private static func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)).grouping(.never))
    }
}

// works out each reading's change from the one before it
enum WeightChanges {
    // entries must be newest first. returns the change in lbs for each id.
    // the oldest reading has nothing before it, so it isn't in the result.
    static func fromLast(_ entries: [WeightEntry]) -> [String: Double] {
        var changes: [String: Double] = [:]
        for index in 0..<max(entries.count - 1, 0) {
            changes[entries[index].id] = entries[index].pounds - entries[index + 1].pounds
        }
        return changes
    }
}
