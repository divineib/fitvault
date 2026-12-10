// file: RemindersView.swift
// what: turn the meals and sleep reminders on or off, and pick a time for each.
// story: us14

import SwiftUI

struct RemindersView: View {
    @EnvironmentObject var reminders: ReminderStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        List {
            Section {
                ForEach(ReminderKind.allCases) { kind in
                    let setting = reminders.setting(for: kind)

                    Toggle(kind.rawValue, isOn: Binding(
                        get: { setting.isOn },
                        set: { reminders.setOn($0, for: kind) }
                    ))

                    if setting.isOn {
                        DatePicker("\(kind.rawValue) time", selection: Binding(
                            get: { setting.date() },
                            set: { reminders.setMinutes(ReminderSetting.minutes(from: $0), for: kind) }
                        ), displayedComponents: .hourAndMinute)
                    }
                }
            } footer: {
                Text("you'll get one reminder a day for each. reminders never show your numbers.")
            }

            if reminders.blocked {
                Section {
                    Label("notifications are off for fitvault, so reminders won't show. you can allow them in the iphone's settings app.", systemImage: "bell.slash")
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("reminders")
        .problemAlert($reminders.problem)
        .onAppear { reminders.refreshPermission() }
        // check again after coming back from the iphone's settings app
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { reminders.refreshPermission() }
        }
    }
}
