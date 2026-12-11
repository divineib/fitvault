// file: ReminderStore.swift
// what: saves each reminder's on/off switch and time in the encrypted database, and keeps
//       the notifications ios has scheduled matching those settings.
// story: us14

import Foundation

final class ReminderStore: ObservableObject {
    @Published private(set) var meals = ReminderSetting(minutes: ReminderKind.meals.defaultMinutes)
    @Published private(set) var sleep = ReminderSetting(minutes: ReminderKind.sleep.defaultMinutes)

    // true when a reminder is on but notifications are turned off in the iphone's settings
    @Published private(set) var blocked = false

    // shown in an alert when something couldn't be saved or scheduled
    @Published var problem: String?

    private let settings: SettingsStore
    private let scheduler: ReminderScheduling

    init(settings: SettingsStore, scheduler: ReminderScheduling = ReminderScheduler()) {
        self.settings = settings
        self.scheduler = scheduler
        reload()
    }

    func setting(for kind: ReminderKind) -> ReminderSetting {
        switch kind {
        case .meals: return meals
        case .sleep: return sleep
        }
    }

    // reads the settings and schedules to match. this runs each time the app opens, and after
    // deleting all data (nothing is saved then, so every reminder is canceled).
    func reload() {
        for kind in ReminderKind.allCases {
            // if the settings can't be read, leave what's already scheduled alone
            guard let loaded = try? load(kind) else { continue }
            show(loaded, for: kind)
            schedule(kind)
        }
        refreshPermission()
    }

    // the on/off switch. turning one on asks for permission first.
    func setOn(_ on: Bool, for kind: ReminderKind) {
        guard on else {
            change(kind) { $0.isOn = false }
            refreshPermission()
            return
        }
        scheduler.askPermission { [weak self] allowed in
            guard let self else { return }
            if allowed {
                self.change(kind) { $0.isOn = true }
            } else {
                self.problem = "reminders need notifications. you can allow them for fitvault in the iphone's settings app."
            }
            self.refreshPermission()
        }
    }

    // the time picker
    func setMinutes(_ minutes: Int, for kind: ReminderKind) {
        change(kind) { $0.minutes = minutes }
    }

    // checks if notifications were turned off since a reminder was turned on.
    // when they're allowed again, the reminders are scheduled again too.
    func refreshPermission() {
        scheduler.checkPermission { [weak self] allowed in
            guard let self else { return }
            let wasBlocked = self.blocked
            self.blocked = !allowed && (self.meals.isOn || self.sleep.isOn)
            if wasBlocked && allowed { ReminderKind.allCases.forEach(self.schedule) }
        }
    }

    // MARK: helpers

    // reads one reminder's saved settings
    private func load(_ kind: ReminderKind) throws -> ReminderSetting {
        var loaded = ReminderSetting(minutes: kind.defaultMinutes)
        loaded.isOn = try settings.stringOrFail(onKey(kind)) == "1"
        if let minutes = try settings.stringOrFail(timeKey(kind)).flatMap({ Int($0) }), (0..<24 * 60).contains(minutes) {
            loaded.minutes = minutes
        }
        return loaded
    }

    // saves the new setting, then shows and schedules it. if it can't be saved, nothing changes.
    private func change(_ kind: ReminderKind, _ edit: (inout ReminderSetting) -> Void) {
        var new = setting(for: kind)
        edit(&new)
        guard new != setting(for: kind) else { return }
        do {
            try settings.database.transaction {
                try settings.setOrFail(onKey(kind), to: new.isOn ? "1" : "0")
                try settings.setOrFail(timeKey(kind), to: String(new.minutes))
            }
        } catch {
            problem = "the reminder couldn't be saved. please try again."
            return
        }
        show(new, for: kind)
        schedule(kind)
    }

    private func show(_ new: ReminderSetting, for kind: ReminderKind) {
        switch kind {
        case .meals: meals = new
        case .sleep: sleep = new
        }
    }

    private func schedule(_ kind: ReminderKind) {
        let current = setting(for: kind)
        guard current.isOn else {
            scheduler.cancel(kind)
            return
        }
        scheduler.schedule(kind, at: current.time) { [weak self] in
            // without permission the "blocked" note explains it, so no alert then
            self?.scheduler.checkPermission { allowed in
                if allowed { self?.problem = "the reminder couldn't be scheduled. please try again." }
            }
        }
    }

    private func onKey(_ kind: ReminderKind) -> String { "reminder_\(kind.rawValue)_on" }
    private func timeKey(_ kind: ReminderKind) -> String { "reminder_\(kind.rawValue)_minutes" }
}
