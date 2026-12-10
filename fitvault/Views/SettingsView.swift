// file: SettingsView.swift
// what: the settings tab (daily goals, reminders, security screen, face id switch, lock now,
//       and export or delete all data).
// story: us01, us02, us06, us13, us14

import SwiftUI

struct SettingsView: View {
    // us13: makes the csv files and opens the share sheet
    private func export() {
        do {
            exportURLs = try DataExport.write(model.exportFiles())
        } catch {
            exportProblem = "the files couldn't be made. please try again."
        }
    }

    @EnvironmentObject var lock: LockManager
    @EnvironmentObject var goals: GoalsStore
    @EnvironmentObject var model: AppModel

    // us13: the exported files while the share sheet is up, and the delete screen
    @State private var exportURLs: [URL]?
    @State private var deletingAll = false
    @State private var exportProblem: String?

    var body: some View {
        NavigationStack {
            List {
                Section("goals and reminders") {
                    NavigationLink {
                        GoalsView()
                    } label: {
                        LabeledContent("daily goals", value: GoalsSummary.text(for: goals.goals))
                    }
                    // us14: reminders to log meals and sleep
                    NavigationLink("reminders") {
                        RemindersView()
                    }
                }

                Section("privacy") {
                    NavigationLink("security") {
                        SecurityView()
                    }

                    // face id on or off
                    Toggle("unlock with \(Biometrics.name())", isOn: Binding(
                        get: { lock.biometricsEnabled },
                        set: { lock.setBiometrics(enabled: $0) }
                    ))
                    .disabled(!Biometrics.isAvailable() && !lock.biometricsEnabled)

                    Button("lock now") {
                        lock.lock()
                    }
                }

                // us13: the user stays in control of their data
                Section {
                    Button {
                        export()
                    } label: {
                        Label("export all data", systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) {
                        deletingAll = true
                    } label: {
                        Label("delete all data", systemImage: "trash")
                    }
                } header: {
                    Text("your data")
                } footer: {
                    Text("export makes a csv file for workouts, meals, sleep, and weight. the files are made on this phone and only go where you send them.")
                }
            }
            .navigationTitle("settings")
            .sheet(isPresented: Binding(get: { exportURLs != nil }, set: { if !$0 { exportURLs = nil } })) {
                if let urls = exportURLs {
                    ShareSheet(urls: urls) { exportURLs = nil }
                }
            }
            .sheet(isPresented: $deletingAll) {
                DeleteAllView()
            }
            .alert("couldn't export", isPresented: Binding(get: { exportProblem != nil }, set: { if !$0 { exportProblem = nil } })) {
                Button("ok") { exportProblem = nil }
            } message: {
                Text(exportProblem ?? "")
            }
        }
    }
}
