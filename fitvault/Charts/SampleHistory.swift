// file: SampleHistory.swift
// what: made-up history for testing the charts: 90 days of meals, sleep, and weight,
//       with some days left empty on purpose. only in debug builds, never in the real app.
//       start the app with the "-sample-history" launch argument to add it.
// story: us11

#if DEBUG
import Foundation

enum SampleHistory {
    struct Logs {
        var meals: [Meal] = []
        var sleep: [SleepEntry] = []
        var weights: [WeightEntry] = []
    }

    // made-up numbers that change a little each day. every 5th day has no meals,
    // every 7th day has no sleep, and weight is only logged every other day.
    static func make(days: Int = 90, endingOn today: Date = Date(), calendar: Calendar = .current) -> Logs {
        var logs = Logs()
        let start = calendar.startOfDay(for: today)
        for back in 0..<days {
            guard let day = calendar.date(byAdding: .day, value: -back, to: start) else { continue }
            let noon = day.addingTimeInterval(12 * 3600)
            if back % 5 != 3 {
                for (index, name) in ["breakfast", "lunch", "dinner"].enumerated() {
                    logs.meals.append(Meal(
                        name: "sample \(name)",
                        date: noon.addingTimeInterval(Double(index - 1) * 4 * 3600),
                        calories: 500 + (back * 37 + index * 91) % 350,
                        proteinGrams: Double(35 + (back * 13 + index * 7) % 30)
                    ))
                }
            }
            if back % 7 != 2 {
                logs.sleep.append(SleepEntry(day: DayKey.text(for: day, calendar: calendar),
                                             hours: 6 + Double((back * 3) % 5) * 0.5,
                                             rating: 1 + (back % 5)))
            }
            if back % 2 == 0 {
                logs.weights.append(WeightEntry(date: noon, pounds: 185 - Double(days - back) * 0.04 + Double(back % 3) * 0.3))
            }
        }
        return logs
    }

    // saves the made-up history into the app's stores
    static func add(to meals: MealStore, sleep: SleepStore, weight: WeightStore) {
        // already added on an earlier launch, so don't double everything
        guard meals.days.count < 30 else { return }
        let logs = make()
        for meal in logs.meals { try? meals.save(meal) }
        for entry in logs.sleep { try? sleep.save(entry) }
        for entry in logs.weights { try? weight.save(entry) }
    }
}
#endif
