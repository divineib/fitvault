// file: WeightStore.swift
// what: saves, loads, and deletes weight readings in the encrypted database,
//       and remembers whether the user wants lbs or kg.
// story: us10, us13

import Foundation

final class WeightStore: ObservableObject {
    // every reading, newest first
    @Published private(set) var entries: [WeightEntry] = []

    // the unit weights are shown in
    @Published private(set) var unit: WeightUnit = .lbs

    private let database: Database
    private let settings: SettingsStore
    private static let unitKey = "weight_unit"

    init(database: Database) {
        self.database = database
        settings = SettingsStore(database: database)
        reload()
    }

    // reads all readings (and the unit) from the database
    func reload() {
        unit = settings.string(WeightStore.unitKey).flatMap(WeightUnit.init) ?? .lbs
        let rows = (try? database.query("SELECT id, date, pounds FROM weights ORDER BY date DESC;")) ?? []
        entries = rows.map { row in
            WeightEntry(
                id: row.text("id") ?? "",
                date: Date(timeIntervalSince1970: row.double("date") ?? 0),
                pounds: row.double("pounds") ?? 0
            )
        }
    }

    // the change in lbs from the reading before this one (nil for the first reading)
    func change(for entry: WeightEntry) -> Double? {
        WeightChanges.fromLast(entries)[entry.id]
    }

    // switches between lbs and kg. saved readings stay the same; only how they're shown changes.
    func setUnit(_ newUnit: WeightUnit) {
        settings.set(WeightStore.unitKey, to: newUnit.rawValue)
        unit = newUnit
    }

    func save(_ entry: WeightEntry) throws {
        try database.execute(
            "INSERT OR REPLACE INTO weights (id, date, pounds) VALUES (?, ?, ?);",
            [.text(entry.id), .double(entry.date.timeIntervalSince1970), .double(entry.pounds)]
        )
        reload()
    }

    func delete(_ entry: WeightEntry) throws {
        try database.execute("DELETE FROM weights WHERE id = ?;", [.text(entry.id)])
        reload()
    }
}
