// file: WorkoutEditorView.swift
// what: the screen for logging a new workout or editing a saved one.
//       "add set" copies the last set so a full workout can be logged quickly.
//       while typing an exercise name, names from past workouts show below it (us16).
//       an exercise can be lifting (sets, each with an optional time) or timed (us19).
//       "save as template" keeps the exercises to start from next time (us08).
// story: us03, us08, us16, us17, us18, us19

import SwiftUI

struct WorkoutEditorView: View {
    @EnvironmentObject var store: WorkoutStore
    @EnvironmentObject var templates: TemplateStore
    @Environment(\.dismiss) private var dismiss

    @State var form: WorkoutForm
    @State private var problem: String?
    @State private var confirmingDelete = false
    // us18: the delete alert's title and message, worked out once when delete is tapped
    @State private var deleteTitle = "delete this workout?"
    @State private var deleteMessage = ""
    // us18: true after save is tapped, so a quick double tap can't save twice
    @State private var saving = false

    // us08: the "save as template" name box, and the message after saving
    @State private var namingTemplate = false
    @State private var templateName = ""
    @State private var templateSaved: String?

    // true while the keyboard is up, so we can show a "done" button for the number pad
    @FocusState private var typing: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("name, like push day", text: $form.name)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()   // us18: keep names as typed
                        .focused($typing)
                    // us18: no future dates
                    DatePicker("date", selection: $form.date, in: ...Date(), displayedComponents: .date)
                }

                ForEach($form.exercises) { $exercise in
                    exerciseSection($exercise)
                }

                Section {
                    Button {
                        form.addExercise()
                    } label: {
                        Label("add exercise", systemImage: "plus.circle.fill")
                    }
                }

                // us08: keep these exercises as a template for next time
                Section {
                    Button {
                        templateName = form.name
                        namingTemplate = true
                    } label: {
                        Label("save as template", systemImage: "square.and.arrow.down")
                    }
                }

                if form.isEditing {
                    Section {
                        Button("delete workout", role: .destructive) {
                            if let savedWorkout {
                                deleteTitle = DeleteConfirmation.title(for: savedWorkout)
                                deleteMessage = DeleteConfirmation.message(for: savedWorkout)
                            }
                            confirmingDelete = true
                        }
                    }
                }
            }
            .selectsWholeNumberOnTap()   // us18
            .navigationTitle(form.isEditing ? "edit workout" : "new workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("save", action: save)
                        .disabled(saving)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("done") { typing = false }
                }
            }
            .alert("save as template", isPresented: $namingTemplate) {
                TextField("name, like push day", text: $templateName)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()   // so names like "deload" aren't changed while typing
                Button("save", action: saveTemplate)
                Button("cancel", role: .cancel) {}
            } message: {
                Text("start a workout from it later in workouts > templates.")
            }
            .alert(
                "template saved",
                isPresented: Binding(get: { templateSaved != nil }, set: { if !$0 { templateSaved = nil } })
            ) {
                Button("ok") { templateSaved = nil }
            } message: {
                Text(templateSaved.map { "\"\($0)\" is in your templates." } ?? "")
            }
            .alert("can't save yet", isPresented: showingProblem) {
                Button("ok") { problem = nil }
            } message: {
                Text(problem ?? "")
            }
            // us17: a centered alert, so the cancel button is always visible
            .alert(
                deleteTitle,
                isPresented: $confirmingDelete
            ) {
                Button(DeleteConfirmation.deleteButton, role: .destructive, action: deleteWorkout)
                Button(DeleteConfirmation.cancelButton, role: .cancel) {}
            } message: {
                Text(deleteMessage)
            }
        }
    }

    // MARK: one exercise

    private func exerciseSection(_ exercise: Binding<ExerciseForm>) -> some View {
        Section {
            TextField("exercise, like bench press", text: exercise.name)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($typing)

            // us16: names used before that match what's typed. tapping one fills it in.
            ForEach(ExerciseSuggestions.matches(for: exercise.wrappedValue.name, in: store.workouts), id: \.self) { name in
                Button {
                    exercise.wrappedValue.name = name
                } label: {
                    Label(name, systemImage: "clock.arrow.circlepath")
                }
                .accessibilityHint("fills in the exercise name")
            }

            // us19: lifting uses sets, timed (cardio, stretching) uses minutes
            Picker("type", selection: exercise.kind) {
                Text("lifting").tag(ExerciseKind.lifting)
                Text("timed").tag(ExerciseKind.timed)
            }
            .pickerStyle(.segmented)

            if exercise.wrappedValue.kind == .timed {
                numberRow("minutes", text: exercise.minutes, unit: "min", placeholder: "30")
                numberRow("speed (optional)", text: exercise.speed, unit: "mph", placeholder: "3.0")
                numberRow("incline (optional)", text: exercise.incline, unit: "%", placeholder: "12")
            } else {
                ForEach(exercise.sets) { $set in
                    HStack(spacing: 6) {
                        Text("set \(setNumber(set, in: exercise.wrappedValue))")
                            .foregroundStyle(.secondary)
                            .frame(width: 44, alignment: .leading)
                        TextField("0", text: $set.reps)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 36)
                            .focused($typing)
                        Text("reps").foregroundStyle(.secondary)
                        Spacer()
                        TextField("0", text: $set.weight)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 50)
                            .focused($typing)
                        Text("lbs").foregroundStyle(.secondary)
                        // optional time for the set, like 2:39
                        TextField("m:ss", text: $set.time)
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 48)
                            .focused($typing)
                            .accessibilityLabel("set time, minutes and seconds")
                    }
                }
                .onDelete { offsets in
                    exercise.wrappedValue.sets.remove(atOffsets: offsets)
                }

                Button {
                    exercise.wrappedValue.addSet()
                } label: {
                    Label("add set", systemImage: "plus")
                }
            }
        } header: {
            HStack {
                Text("exercise \(exerciseNumber(exercise.wrappedValue))")
                Spacer()
                // remove the whole exercise
                Button {
                    form.exercises.removeAll { $0.id == exercise.wrappedValue.id }
                } label: {
                    Image(systemName: "trash")
                }
                .accessibilityLabel("remove exercise")
            }
        }
    }

    // us19: one number box with a label and a unit, for timed exercises
    private func numberRow(_ label: String, text: Binding<String>, unit: String, placeholder: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            TextField(placeholder, text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 70)
                .focused($typing)
            Text(unit)
                .foregroundStyle(.secondary)
                .frame(width: 40, alignment: .leading)
        }
    }

    // MARK: actions

    private func save() {
        guard !saving else { return }
        do {
            let workout = try form.makeWorkout()
            saving = true
            try store.save(workout)
            dismiss()
        } catch let formProblem as FormProblem {
            problem = formProblem.message
        } catch {
            saving = false
            problem = "something went wrong saving. please try again."
        }
    }

    // us08: checks the exercises and saves them as a template
    private func saveTemplate() {
        do {
            let template = try TemplateRules.makeTemplate(from: form, name: templateName)
            try templates.save(template)
            templateSaved = template.name
        } catch let formProblem as FormProblem {
            problem = formProblem.message
        } catch {
            problem = "something went wrong saving. please try again."
        }
    }

    // the saved version of the workout being edited (nil for a new workout)
    private var savedWorkout: Workout? {
        guard let id = form.workoutId else { return nil }
        return store.workouts.first(where: { $0.id == id })
    }

    private func deleteWorkout() {
        guard let saved = savedWorkout else { return }
        do {
            try store.delete(saved)
            dismiss()
        } catch {
            problem = DeleteProblem.message
        }
    }

    // MARK: small helpers

    private var showingProblem: Binding<Bool> {
        Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })
    }

    private func exerciseNumber(_ exercise: ExerciseForm) -> Int {
        (form.exercises.firstIndex { $0.id == exercise.id } ?? 0) + 1
    }

    private func setNumber(_ set: SetForm, in exercise: ExerciseForm) -> Int {
        (exercise.sets.firstIndex { $0.id == set.id } ?? 0) + 1
    }
}
