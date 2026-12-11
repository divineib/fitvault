// file: ChartSeries.swift
// what: turns the logs into one point per day for the progress charts.
//       a day with nothing logged has no value (nil), so the chart shows a gap, not a zero.
// story: us11

import Foundation

// how far back the charts look
enum ChartRange: Int, CaseIterable, Identifiable {
    case week = 7
    case month = 30

    var id: Int { rawValue }
    var label: String { self == .week ? "7 days" : "30 days" }
}

// what a chart shows
enum ChartMetric: CaseIterable, Identifiable {
    case calories, protein, sleep, weight

    var id: Self { self }
    var title: String {
        switch self {
        case .calories: return "calories"
        case .protein: return "protein"
        case .sleep: return "sleep"
        case .weight: return "weight"
        }
    }
}

// one day on a chart. value is nil when nothing was logged that day.
struct DayPoint: Identifiable, Equatable {
    var day: Date
    var value: Double?
    var id: Date { day }
}

enum ChartSeries {
    // the days in the range, oldest first, ending today
    static func days(_ range: ChartRange, today: Date, calendar: Calendar = .current) -> [Date] {
        let last = calendar.startOfDay(for: today)
        return (0..<range.rawValue).reversed().compactMap { back in
            // startOfDay again, for days when the clocks change at midnight
            calendar.date(byAdding: .day, value: -back, to: last).map { calendar.startOfDay(for: $0) }
        }
    }

    // calories or protein: the total of each day's meals (nil if no meals that day)
    static func meals(_ meals: [Meal], metric: ChartMetric, range: ChartRange, today: Date,
                      calendar: Calendar = .current) -> [DayPoint] {
        var totals: [Date: Double] = [:]
        for meal in meals {
            let day = calendar.startOfDay(for: meal.date)
            let amount = metric == .calories ? Double(meal.calories) : meal.proteinGrams
            totals[day, default: 0] += amount
        }
        return days(range, today: today, calendar: calendar).map { DayPoint(day: $0, value: totals[$0]) }
    }

    // sleep: the hours logged for each date (nil if none)
    static func sleep(_ entries: [SleepEntry], range: ChartRange, today: Date,
                      calendar: Calendar = .current) -> [DayPoint] {
        var hours: [String: Double] = [:]
        for entry in entries { hours[entry.day] = entry.hours }
        return days(range, today: today, calendar: calendar).map { day in
            DayPoint(day: day, value: hours[DayKey.text(for: day, calendar: calendar)])
        }
    }

    // weight: the last reading of each day, in the chosen unit (nil if none)
    static func weight(_ entries: [WeightEntry], unit: WeightUnit, range: ChartRange, today: Date,
                       calendar: Calendar = .current) -> [DayPoint] {
        var latest: [Date: WeightEntry] = [:]
        for entry in entries {
            let day = calendar.startOfDay(for: entry.date)
            if let saved = latest[day], saved.date >= entry.date { continue }
            latest[day] = entry
        }
        return days(range, today: today, calendar: calendar).map { day in
            DayPoint(day: day, value: latest[day].map { unit.fromPounds($0.pounds) })
        }
    }

    // splits the points into runs of days that all have a value. each run is drawn as its
    // own line, so the line stops at a day with no data instead of dropping to zero.
    static func segments(_ points: [DayPoint]) -> [[DayPoint]] {
        var runs: [[DayPoint]] = []
        var current: [DayPoint] = []
        for point in points {
            if point.value == nil {
                if !current.isEmpty { runs.append(current); current = [] }
            } else {
                current.append(point)
            }
        }
        if !current.isEmpty { runs.append(current) }
        return runs
    }

    // how many days in the range have something logged
    static func loggedDays(_ points: [DayPoint]) -> Int {
        points.filter { $0.value != nil }.count
    }
}
