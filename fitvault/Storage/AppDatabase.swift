// file: AppDatabase.swift
// what: knows where the app's database file lives and creates its tables.
// story: us01, us03, us04, us08, us09, us10, us13, us19

import Foundation

enum AppDatabase {
    // the database file inside the app's private "application support" folder
    static func fileURL() throws -> URL {
        let folder = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return folder.appendingPathComponent("fitvault.sqlite")
    }

    // opens the real app database with the key from the keychain
    static func openDefault() throws -> Database {
        let key = try DatabaseKey.loadOrCreate()
        var url = try fileURL()
        let db = try Database(path: url.path, key: key)

        // extra apple file protection on top of sqlcipher
        try? FileManager.default.setAttributes(
            [.protectionKey: FileProtectionType.complete],
            ofItemAtPath: url.path
        )

        // keep it out of backups. the key never leaves this phone, so a restored copy
        // could never be opened on another one.
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)

        try createTables(in: db)
        return db
    }

    // makes the tables if they do not exist yet
    static func createTables(in db: Database) throws {
        // simple name/value pairs for app settings
        try db.execute("""
            CREATE TABLE IF NOT EXISTS settings (
                name TEXT PRIMARY KEY,
                value TEXT NOT NULL
            );
            """)

        // us03: a workout has exercises, an exercise has sets.
        // "on delete cascade" means deleting a workout also deletes its exercises and sets.
        try db.execute("""
            CREATE TABLE IF NOT EXISTS workouts (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                date REAL NOT NULL
            );
            """)
        try db.execute("""
            CREATE TABLE IF NOT EXISTS exercises (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                workout_id TEXT NOT NULL REFERENCES workouts(id) ON DELETE CASCADE,
                position INTEGER NOT NULL,
                name TEXT NOT NULL
            );
            """)
        try db.execute("""
            CREATE TABLE IF NOT EXISTS workout_sets (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                exercise_id INTEGER NOT NULL REFERENCES exercises(id) ON DELETE CASCADE,
                position INTEGER NOT NULL,
                reps INTEGER NOT NULL,
                weight_lbs REAL NOT NULL
            );
            """)

        // us04: meals. carbs and fat can be empty (null).
        try db.execute("""
            CREATE TABLE IF NOT EXISTS meals (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                date REAL NOT NULL,
                calories INTEGER NOT NULL,
                protein_g REAL NOT NULL,
                carbs_g REAL,
                fat_g REAL
            );
            """)

        // us09: sleep. the date ("2026-11-30") is the key, so each date has only one entry.
        try db.execute("""
            CREATE TABLE IF NOT EXISTS sleep (
                day TEXT PRIMARY KEY,
                hours REAL NOT NULL,
                rating INTEGER NOT NULL
            );
            """)

        // us19: timed exercises and set times. these columns are added to tables that may
        // already hold workouts, so old workouts keep working (they count as lifting).
        try addColumnIfMissing("kind", type: "TEXT NOT NULL DEFAULT 'lifting'", to: "exercises", in: db)
        try addColumnIfMissing("duration_seconds", type: "INTEGER", to: "exercises", in: db)
        try addColumnIfMissing("speed_mph", type: "REAL", to: "exercises", in: db)
        try addColumnIfMissing("incline_percent", type: "REAL", to: "exercises", in: db)
        try addColumnIfMissing("seconds", type: "INTEGER", to: "workout_sets", in: db)

        // us08: workout templates. the exercises are saved as json text.
        try db.execute("""
            CREATE TABLE IF NOT EXISTS templates (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                exercises_json TEXT NOT NULL
            );
            """)

        // us10: body weight, always saved in lbs
        try db.execute("""
            CREATE TABLE IF NOT EXISTS weights (
                id TEXT PRIMARY KEY,
                date REAL NOT NULL,
                pounds REAL NOT NULL
            );
            """)
    }

    // adds a column to a table only if it isn't there yet (sqlite has no "if not exists" for columns)
    static func addColumnIfMissing(_ column: String, type: String, to table: String, in db: Database) throws {
        let columns = try db.query("PRAGMA table_info(\(table));").compactMap { $0.text("name") }
        if !columns.contains(column) {
            try db.execute("ALTER TABLE \(table) ADD COLUMN \(column) \(type);")
        }
    }

    // us13: every table the app keeps data in. sets and exercises come before workouts.
    static let allTables = ["workout_sets", "exercises", "workouts", "meals", "sleep", "weights", "templates", "settings"]

    // us13: erases every row in every table (including the pin), then vacuums the file
    // so the freed space is rewritten too. the tables stay, empty, ready for first-time setup.
    // if this throws, the delete was rolled back and nothing was erased. the vacuum is only a
    // tidy-up after the delete is saved, so a failed vacuum doesn't count as a failed delete.
    static func deleteAllData(in db: Database) throws {
        try db.transaction {
            for table in allTables {
                try db.execute("DELETE FROM \(table);")
            }
        }
        try? db.execute("VACUUM;")
    }

    // us13: how many rows are left in all tables together (0 after deleting everything)
    static func rowCount(in db: Database) throws -> Int {
        try allTables.reduce(0) { total, table in
            total + (try db.query("SELECT COUNT(*) AS n FROM \(table);").first?.int("n") ?? 0)
        }
    }
}
