// file: TemplateListView.swift
// what: the saved workout templates. tap one to start a workout with all its exercises.
//       swipe to rename or delete (delete asks first). templates are made in the workout
//       editor with "save as template".
// story: us08, us18

import SwiftUI

struct TemplateListView: View {
    @EnvironmentObject var templates: TemplateStore
    @Environment(\.dismiss) private var dismiss

    // called with the template the user picked, to open a new workout from it
    var onStart: (WorkoutTemplate) -> Void

    // the template being renamed, and the name being typed (nil = no rename showing)
    @State private var renaming: WorkoutTemplate?
    @State private var newName = ""

    // the template waiting for a yes or no before it's deleted
    @State private var pendingDelete: WorkoutTemplate?
    // us18: the alert title is kept separately, so it doesn't go blank while the alert closes
    @State private var deleteTitle = ""
    @State private var deleteProblem: String?

    @State private var problem: String?

    var body: some View {
        List {
            ForEach(templates.templates) { template in
                Button {
                    onStart(template)
                    dismiss()
                } label: {
                    TemplateRow(template: template)
                }
                .foregroundStyle(.primary)
                .swipeActions {
                    Button("delete") {
                        deleteTitle = "delete \"\(template.name)\"?"
                        pendingDelete = template
                    }
                        .tint(.red)
                    Button("rename") {
                        newName = template.name
                        renaming = template
                    }
                    .tint(.brown)
                }
            }
        }
        .overlay {
            if templates.templates.isEmpty {
                ContentUnavailableView(
                    "no templates yet",
                    systemImage: "list.bullet.rectangle",
                    description: Text("in a workout, tap \"save as template\" to keep it for next time.")
                )
            }
        }
        .navigationTitle("templates")
        .problemAlert($deleteProblem)
        .alert("rename template", isPresented: showing($renaming)) {
            TextField("name", text: $newName)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()   // so names like "deload" aren't changed while typing
            Button("save") { rename() }
            Button("cancel", role: .cancel) { renaming = nil }
        }
        .alert(
            deleteTitle,
            isPresented: showing($pendingDelete),
            presenting: pendingDelete
        ) { template in
            Button("delete", role: .destructive) {
                do { try templates.delete(template) } catch { deleteProblem = DeleteProblem.message }
                pendingDelete = nil
            }
            Button("cancel", role: .cancel) { pendingDelete = nil }
        } message: { _ in
            Text("workouts already logged from it stay. this can't be undone.")
        }
        .alert("can't rename", isPresented: showing($problem)) {
            Button("ok") { problem = nil }
        } message: {
            Text(problem ?? "")
        }
    }

    private func rename() {
        guard let template = renaming else { return }
        do {
            try templates.rename(template, to: newName)
            renaming = nil
        } catch let formProblem as FormProblem {
            renaming = nil
            problem = formProblem.message
        } catch {
            renaming = nil
            problem = "something went wrong saving. please try again."
        }
    }

    // turns "is something waiting?" into the yes/no an alert needs
    private func showing<T>(_ value: Binding<T?>) -> Binding<Bool> {
        Binding(get: { value.wrappedValue != nil }, set: { if !$0 { value.wrappedValue = nil } })
    }
}

// one template in the list: its name and its exercises
struct TemplateRow: View {
    let template: WorkoutTemplate

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(template.name).font(.headline)
            Text(template.exercises.map(TimeText.summary).joined(separator: ", "))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(.vertical, 2)
    }
}
