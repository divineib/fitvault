// file: SleepListView.swift
// what: the sleep log. one row per date, newest first, with hours (next to the sleep goal
//       when one is set) and the 1 to 5 rating. + logs a night, swipe to delete.
// story: us09

import SwiftUI

struct SleepListView: View {
    @EnvironmentObject var sleep: SleepStore
    @EnvironmentObject var goals: GoalsStore

    @State private var adding = false

    // the entry waiting for a yes or no before it's deleted (nil = no question showing)
    @State private var pendingDelete: SleepEntry?

    private var showingDeleteAlert: Binding<Bool> {
        Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } })
    }

    var body: some View {
        List {
            ForEach(sleep.entries) { entry in
                SleepRow(entry: entry, goal: goals.goals.sleepHours)
                    .swipeActions {
                        Button("delete") { pendingDelete = entry }
                            .tint(.red)
                    }
            }
        }
        .overlay {
            if sleep.entries.isEmpty {
                ContentUnavailableView(
                    "no sleep logged yet",
                    systemImage: "bed.double",
                    description: Text("tap + to log last night.")
                )
            }
        }
        .navigationTitle("sleep")
        .toolbar {
            Button {
                adding = true
            } label: {
                Label("log sleep", systemImage: "plus")
            }
        }
        .sheet(isPresented: $adding) {
            SleepEditorView()
        }
        .alert(
            pendingDelete.map { "delete sleep for \(SleepWords.dayName($0))?" } ?? "",
            isPresented: showingDeleteAlert,
            presenting: pendingDelete
        ) { entry in
            Button("delete", role: .destructive) {
                try? sleep.delete(entry)
                pendingDelete = nil
            }
            Button("cancel", role: .cancel) { pendingDelete = nil }
        } message: { _ in
            Text("this can't be undone.")
        }
    }
}

// one night in the list
struct SleepRow: View {
    let entry: SleepEntry
    let goal: Double?

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(SleepWords.dayName(entry)).font(.headline)
                Text(SleepWords.hours(entry, goal: goal))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(SleepWords.stars(entry.rating))
                .foregroundStyle(.orange)
                .accessibilityLabel("rated \(entry.rating) of 5")
        }
        .padding(.vertical, 2)
    }
}
