// file: SleepEditorView.swift
// what: the screen for logging a night of sleep: the date, the hours (0 to 24),
//       and a rating from 1 to 5. if the date already has an entry, it asks before replacing it.
// story: us09

import SwiftUI

struct SleepEditorView: View {
    @EnvironmentObject var sleep: SleepStore
    @Environment(\.dismiss) private var dismiss

    @State private var form = SleepForm()
    @State private var problem: String?

    // the new entry and the one it would replace, while the replace question is showing
    @State private var pendingReplace: (new: SleepEntry, old: SleepEntry)?

    @FocusState private var typing: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    // no future dates: you can't have slept tomorrow yet
                    DatePicker("date", selection: $form.date, in: ...Date(), displayedComponents: .date)

                    HStack {
                        Text("hours")
                        Spacer()
                        TextField("0", text: $form.hours)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 90)
                            .focused($typing)
                        Text("h")
                            .foregroundStyle(.secondary)
                            .frame(width: 20, alignment: .leading)
                    }
                }

                Section {
                    Picker("how well did you sleep?", selection: $form.rating) {
                        ForEach(1...5, id: \.self) { number in
                            Text("\(number)").tag(Optional(number))
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("how well did you sleep?")
                } footer: {
                    Text("1 = very badly, 5 = great.")
                }
            }
            .navigationTitle("log sleep")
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
            .alert(
                pendingReplace.map { SleepWords.replaceTitle(for: $0.old) } ?? "",
                isPresented: showingReplace,
                presenting: pendingReplace
            ) { pair in
                Button("replace", role: .destructive) { store(pair.new) }
                Button("cancel", role: .cancel) { pendingReplace = nil }
            } message: { pair in
                Text(SleepWords.replaceMessage(old: pair.old, new: pair.new))
            }
        }
    }

    // checks the form. asks first if the date already has an entry, otherwise saves.
    private func save() {
        do {
            let entry = try form.makeEntry()
            if let old = sleep.entry(on: entry.day) {
                pendingReplace = (entry, old)
            } else {
                store(entry)
            }
        } catch let formProblem as FormProblem {
            problem = formProblem.message
        } catch {
            problem = "something went wrong saving. please try again."
        }
    }

    private func store(_ entry: SleepEntry) {
        do {
            try sleep.save(entry)
            dismiss()
        } catch {
            pendingReplace = nil
            problem = "something went wrong saving. please try again."
        }
    }

    private var showingProblem: Binding<Bool> {
        Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })
    }

    private var showingReplace: Binding<Bool> {
        Binding(get: { pendingReplace != nil }, set: { if !$0 { pendingReplace = nil } })
    }
}
