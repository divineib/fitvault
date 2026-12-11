// file: ReminderTests.swift
// what: tests the reminders: on/off and times are saved, the schedule matches,
//       and the words never include numbers. a pretend scheduler stands in for ios.
// story: us14

import Foundation
import Testing
import UserNotifications
@testable import fitvault

// stands in for ios, and remembers what it was asked to do
final class FakeScheduler: ReminderScheduling {
    var allowed = true
    var fails = false
    var timesAsked = 0
    var scheduled: [ReminderKind: DateComponents] = [:]

    func askPermission(done: @escaping (Bool) -> Void) { timesAsked += 1; done(allowed) }
    func checkPermission(done: @escaping (Bool) -> Void) { done(allowed) }
    func schedule(_ kind: ReminderKind, at time: DateComponents, failed: @escaping () -> Void) {
        if fails { failed() } else { scheduled[kind] = time }
    }
    func cancel(_ kind: ReminderKind) { scheduled[kind] = nil }
}

struct ReminderTests {
    let database: Database
    let ios = FakeScheduler()
    let store: ReminderStore

    init() throws {
        database = try TestHelpers.makeDatabase()
        store = ReminderStore(settings: SettingsStore(database: database), scheduler: ios)
    }

    // the store as it would be after closing and reopening the app
    func reopened() -> ReminderStore {
        ReminderStore(settings: SettingsStore(database: database), scheduler: ios)
    }

    @Test func remindersStartOffAndDontAsk() {
        #expect(!store.meals.isOn && !store.sleep.isOn)
        #expect(ios.scheduled.isEmpty)
        #expect(ios.timesAsked == 0)
    }

    @Test func eachOneTurnsOnByItself() {
        store.setOn(true, for: .meals)
        #expect(store.meals.isOn && !store.sleep.isOn)
        #expect(ios.scheduled == [.meals: DateComponents(hour: 19, minute: 0)])
    }

    @Test func turningOffCancels() {
        store.setOn(true, for: .meals)
        store.setOn(true, for: .sleep)
        store.setOn(false, for: .meals)
        #expect(Array(ios.scheduled.keys) == [.sleep])
        #expect(!reopened().meals.isOn)
    }

    @Test func theTimeCanBeChanged() {
        store.setOn(true, for: .sleep)
        store.setMinutes(7 * 60 + 45, for: .sleep)
        #expect(ios.scheduled[.sleep] == DateComponents(hour: 7, minute: 45))
    }

    @Test func midnightAndTheLastMinuteWork() {
        store.setOn(true, for: .meals)
        store.setMinutes(0, for: .meals)
        #expect(ios.scheduled[.meals] == DateComponents(hour: 0, minute: 0))
        store.setMinutes(23 * 60 + 59, for: .meals)
        #expect(ios.scheduled[.meals] == DateComponents(hour: 23, minute: 59))
    }

    @Test func settingsAreKeptAndScheduledAgainOnOpening() {
        store.setOn(true, for: .meals)
        store.setMinutes(18 * 60 + 30, for: .meals)
        ios.scheduled = [:]   // as if ios had lost it
        let again = reopened()
        #expect(again.meals == ReminderSetting(isOn: true, minutes: 18 * 60 + 30))
        #expect(ios.scheduled == [.meals: DateComponents(hour: 18, minute: 30)])
    }

    @Test func sayingNoToNotificationsLeavesItOff() {
        ios.allowed = false
        store.setOn(true, for: .meals)
        #expect(!store.meals.isOn)
        #expect(store.problem != nil)
        #expect(ios.scheduled.isEmpty)
    }

    @Test func turningNotificationsOffLaterShowsANote() {
        store.setOn(true, for: .meals)
        #expect(!store.blocked)
        ios.allowed = false
        store.refreshPermission()
        #expect(store.blocked)
        store.setOn(false, for: .meals)
        #expect(!store.blocked)
    }

    @Test func allowingNotificationsAgainSchedulesTheNewTime() {
        store.setOn(true, for: .meals)
        ios.allowed = false
        ios.fails = true
        store.refreshPermission()
        store.setMinutes(20 * 60, for: .meals)
        ios.allowed = true
        ios.fails = false
        store.refreshPermission()
        #expect(!store.blocked)
        #expect(ios.scheduled[.meals] == DateComponents(hour: 20, minute: 0))
    }

    @Test func unreadableSettingsLeaveTheScheduleAlone() {
        store.setOn(true, for: .meals)
        database.close()
        store.reload()
        #expect(store.meals.isOn)
        #expect(ios.scheduled[.meals] != nil)
    }

    @Test func aSchedulingProblemIsShown() {
        ios.fails = true
        store.setOn(true, for: .meals)
        #expect(store.problem != nil)
    }

    @Test func aBadSavedTimeFallsBackToTheUsualOne() {
        SettingsStore(database: database).set("reminder_meals_minutes", to: "99999")
        #expect(reopened().meals.minutes == ReminderKind.meals.defaultMinutes)
    }

    @Test func deletingAllDataCancelsReminders() throws {
        store.setOn(true, for: .meals)
        store.setOn(true, for: .sleep)
        try AppDatabase.deleteAllData(in: database)
        store.reload()
        #expect(!store.meals.isOn && !store.sleep.isOn)
        #expect(ios.scheduled.isEmpty)
    }

    @Test func notificationsNeverShowNumbers() {
        for kind in ReminderKind.allCases {
            let content = ReminderScheduler.request(for: kind, at: DateComponents(hour: 9, minute: 5)).content
            let words = content.title + content.subtitle + content.body
            #expect(!words.contains { $0.isNumber })
            #expect(content.badge == nil)
            #expect(content.userInfo.isEmpty)
        }
    }

    @Test func notificationsRepeatEveryDayAtTheTime() throws {
        let request = ReminderScheduler.request(for: .sleep, at: DateComponents(hour: 9, minute: 5))
        let trigger = try #require(request.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.repeats)
        #expect(trigger.dateComponents.hour == 9 && trigger.dateComponents.minute == 5)
        #expect(trigger.dateComponents.day == nil)
    }

    @Test func thePickerTimeConvertsBothWays() {
        for minutes in [0, 61, 570, 1439] {
            let setting = ReminderSetting(isOn: true, minutes: minutes)
            #expect(ReminderSetting.minutes(from: setting.date()) == minutes)
        }
    }
}
