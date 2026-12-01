// file: WeightEditorView.swift
// what: the screen for logging body weight: the date and the weight in the chosen unit.
// story: us10

import SwiftUI

struct WeightEditorView: View {
    @EnvironmentObject var weight: WeightStore
    @Environment(\.dismiss) private var dismiss

    @State private var form = WeightForm()
    @State private var problem: String?

    @FocusState private var typing: Bool

    var body: some View {
        NavigationStack {
            Form {
                // no future dates
                DatePicker("date", selection: $form.date, in: ...Date(), displayedComponents: .date)

                HStack {
                    Text("weight")
                    Spacer()
                    TextField("0", text: $form.weight)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 90)
                        .focused($typing)
                    Text(weight.unit.rawValue)
                        .foregroundStyle(.secondary)
                        .frame(width: 30, alignment: .leading)
                }
            }
            .navigationTitle("log weight")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("save", action: save)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("done") { typing = false }
                }
            }
            .alert("can't save yet", isPresented: showingProblem) {
                Button("ok") { problem = nil }
            } message: {
                Text(problem ?? "")
            }
        }
    }

    private func save() {
        do {
            try weight.save(try form.makeEntry(unit: weight.unit))
            dismiss()
        } catch let formProblem as FormProblem {
            problem = formProblem.message
        } catch {
            problem = "something went wrong saving. please try again."
        }
    }

    private var showingProblem: Binding<Bool> {
        Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })
    }
}
