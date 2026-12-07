// file: TestHelpers.swift
// what: small helpers shared by the tests.

import Foundation
@testable import fitvault

enum TestHelpers {
    // one folder for every test database. it's emptied the first time a test run
    // asks for it, so old test files don't pile up in the simulator.
    static let testFolder: URL = {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("fitvault-tests", isDirectory: true)
        try? FileManager.default.removeItem(at: folder)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        // tidy up loose test files left by older versions of these helpers
        let temp = FileManager.default.temporaryDirectory
        let old = (try? FileManager.default.contentsOfDirectory(atPath: temp.path)) ?? []
        for name in old where name.hasPrefix("test-") && name.hasSuffix(".sqlite") {
            try? FileManager.default.removeItem(at: temp.appendingPathComponent(name))
        }
        return folder
    }()

    // a fresh file path in the test folder, so tests never touch real data
    static func tempDatabasePath() -> String {
        testFolder.appendingPathComponent("test-\(UUID().uuidString).sqlite").path
    }

    // a random 32-byte key for test databases
    static func randomKey() -> Data {
        try! DatabaseKey.randomBytes(count: 32)
    }

    // an encrypted test database with the app's tables already made
    static func makeDatabase() throws -> Database {
        let db = try Database(path: tempDatabasePath(), key: randomKey())
        try AppDatabase.createTables(in: db)
        return db
    }
}
