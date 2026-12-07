// file: WeightListView.swift
// what: the weight log. a lbs/kg switch at the top, then every reading, newest first,
//       with the change from the reading before it. + adds a reading, swipe to delete.
// story: us10, us18

import SwiftUI

struct WeightListView: View {
    @EnvironmentObject var weight: WeightStore

    @State private var adding = false

    // the reading waiting for a yes or no before it's deleted (nil = no question showing)
    @State private var pendingDelete: WeightEntry?
    // us18: the alert title is kept separately, so it doesn't go blank while the alert closes
    @State private var deleteTitle = ""
    @State private var problem: String?

    private var showingDeleteAlert: Binding<Bool> {
        Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } })
    }

    var body: some View {
        List {
            Section {
                Picker("unit", selection: Binding(get: { weight.unit }, set: { weight.setUnit($0) })) {
                    ForEach(WeightUnit.allCases) { unit in
                        Text(unit.rawValue).tag(unit)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section {
                ForEach(weight.entries) { entry in
                    WeightRow(entry: entry, change: weight.change(for: entry), unit: weight.unit)
                        .swipeActions {
                            Button("delete") {
                                deleteTitle = "delete \(BodyWeightText.weight(entry.pounds, unit: weight.unit)) from \(DayName.text(for: entry.date))?"
                                pendingDelete = entry
                            }
                                .tint(.red)
                        }
                }
            }
        }
        .overlay {
            if weight.entries.isEmpty {
                ContentUnavailableView(
                    "no weights yet",
                    systemImage: "scalemass",
                    description: Text("tap + to log your weight.")
                )
            }
        }
        .navigationTitle("weight")
        .problemAlert($problem)
        .toolbar {
            Button {
                adding = true
            } label: {
                Label("log weight", systemImage: "plus")
            }
        }
        .sheet(isPresented: $adding) {
            WeightEditorView()
        }
        .alert(
            deleteTitle,
            isPresented: showingDeleteAlert,
            presenting: pendingDelete
        ) { entry in
            Button("delete", role: .destructive) {
                do { try weight.delete(entry) } catch { problem = DeleteProblem.message }
                pendingDelete = nil
            }
            Button("cancel", role: .cancel) { pendingDelete = nil }
        } message: { _ in
            Text("this can't be undone.")
        }
    }
}

// one reading in the list
struct WeightRow: View {
    let entry: WeightEntry
    let change: Double?
    let unit: WeightUnit

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(DayName.text(for: entry.date)).font(.headline)
                Text(BodyWeightText.change(change, unit: unit))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(BodyWeightText.weight(entry.pounds, unit: unit))
                .font(.headline)
        }
        .padding(.vertical, 2)
    }
}
