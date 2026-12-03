// file: TemplateStore.swift
// what: saves, loads, renames, and deletes workout templates in the encrypted database.
//       a template's exercises are kept as json text in one column, which keeps the table simple.
// story: us08

import Foundation

final class TemplateStore: ObservableObject {
    // every template, a to z
    @Published private(set) var templates: [WorkoutTemplate] = []

    private let database: Database

    init(database: Database) {
        self.database = database
        reload()
    }

    func reload() {
        let rows = (try? database.query("SELECT id, name, exercises_json FROM templates;")) ?? []
        templates = rows.compactMap { row in
            guard let json = row.text("exercises_json")?.data(using: .utf8),
                  let exercises = try? JSONDecoder().decode([Exercise].self, from: json) else { return nil }
            return WorkoutTemplate(id: row.text("id") ?? "", name: row.text("name") ?? "", exercises: exercises)
        }
        .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // saves a new template, or replaces one with the same id
    func save(_ template: WorkoutTemplate) throws {
        let json = String(decoding: try JSONEncoder().encode(template.exercises), as: UTF8.self)
        try database.execute(
            "INSERT OR REPLACE INTO templates (id, name, exercises_json) VALUES (?, ?, ?);",
            [.text(template.id), .text(template.name), .text(json)]
        )
        reload()
    }

    // gives a template a new name. throws a FormProblem if the name is blank or too long.
    func rename(_ template: WorkoutTemplate, to newName: String) throws {
        let name = try TemplateRules.checkedName(newName)
        try database.execute("UPDATE templates SET name = ? WHERE id = ?;", [.text(name), .text(template.id)])
        reload()
    }

    func delete(_ template: WorkoutTemplate) throws {
        try database.execute("DELETE FROM templates WHERE id = ?;", [.text(template.id)])
        reload()
    }
}
