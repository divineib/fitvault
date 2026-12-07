// file: SleepStore.swift
// what: saves, loads, and deletes sleep entries in the encrypted database.
//       the date is the table's key, so a date can only ever have one entry.
// story: us09

import Foundation

final class SleepStore: ObservableObject {
    // every saved entry, newest date first
    @Published private(set) var entries: [SleepEntry] = []

    private let database: Database

    init(database: Database) {
        self.database = database
        reload()
    }

    // reads all entries from the database
    func reload() {
        let rows = (try? database.query("SELECT day, hours, rating FROM sleep ORDER BY day DESC;")) ?? []
        entries = rows.map { row in
            SleepEntry(
                day: row.text("day") ?? "",
                hours: row.double("hours") ?? 0,
                rating: row.int("rating") ?? 0
            )
        }
    }

    // the entry already saved for that date, if there is one.
    // the screen uses this to ask before replacing it.
    func entry(on day: String) -> SleepEntry? {
        entries.first { $0.day == day }
    }

    // saves an entry. if the date already has one, it is replaced (the screen asks first).
    func save(_ entry: SleepEntry) throws {
        try database.execute(
            "INSERT OR REPLACE INTO sleep (day, hours, rating) VALUES (?, ?, ?);",
            [.text(entry.day), .double(entry.hours), .int(Int64(entry.rating))]
        )
        reload()
    }

    func delete(_ entry: SleepEntry) throws {
        try database.execute("DELETE FROM sleep WHERE day = ?;", [.text(entry.day)])
        reload()
    }
}
