// file: WeightTests.swift
// what: tests weight rules, lbs/kg conversion, the change from the last reading,
//       the saved unit, and saving/loading/deleting weights in the database.
// story: us10

import Foundation
import Testing
@testable import fitvault

struct WeightTests {
    let day: TimeInterval = 86_400
    let start = Date(timeIntervalSince1970: 1_780_000_000)   // a fixed time in the past (may 2026) for repeatable tests

    func form(_ weight: String) -> WeightForm {
        var form = WeightForm()
        form.date = start
        form.weight = weight
        return form
    }

    // MARK: conversion

    @Test func poundsTurnIntoKilograms() {
        #expect(WeightUnit.kg.fromPounds(100) == 45.359237)
        #expect(WeightUnit.lbs.fromPounds(100) == 100)
    }

    @Test func kilogramsTurnIntoPounds() {
        #expect(abs(WeightUnit.kg.toPounds(45.359237) - 100) < 0.000001)
        #expect(WeightUnit.lbs.toPounds(180) == 180)
    }

    @Test func roundTripKeepsTheValue() {
        for pounds in [20.0, 150.5, 182.4, 999.9] {
            let back = WeightUnit.kg.toPounds(WeightUnit.kg.fromPounds(pounds))
            #expect(abs(back - pounds) < 0.000001)
        }
    }

    @Test func weightTextShowsOneDecimal() {
        #expect(BodyWeightText.weight(182.4, unit: .lbs) == "182.4 lbs")
        #expect(BodyWeightText.weight(180, unit: .lbs) == "180.0 lbs")
        #expect(BodyWeightText.weight(180, unit: .kg) == "81.6 kg")
    }

    // MARK: rules

    @Test func poundsAreSavedAsTyped() throws {
        let entry = try form("182.4").makeEntry(unit: .lbs)
        #expect(entry.pounds == 182.4)
        #expect(entry.date == start)
    }

    @Test func kilogramsAreSavedAsPounds() throws {
        let entry = try form("80").makeEntry(unit: .kg)
        #expect(abs(entry.pounds - 176.369809) < 0.00001)
        #expect(BodyWeightText.weight(entry.pounds, unit: .kg) == "80.0 kg")
    }

    @Test func commaDecimalIsAllowed() throws {
        #expect(try form("82,5").makeEntry(unit: .kg).pounds > 181)
    }

    @Test func blankWeightIsRejected() {
        #expect(throws: FormProblem(message: "enter your weight.")) { try form("").makeEntry(unit: .lbs) }
    }

    @Test func badPoundsAreRejected() {
        for bad in ["abc", "0", "-150", "19", "1001"] {
            #expect(throws: FormProblem(message: "weight must be a number from 20 to 1000 lbs.")) {
                try form(bad).makeEntry(unit: .lbs)
            }
        }
    }

    @Test func badKilogramsAreRejected() {
        for bad in ["9", "451"] {
            #expect(throws: FormProblem(message: "weight must be a number from 10 to 450 kg.")) {
                try form(bad).makeEntry(unit: .kg)
            }
        }
    }

    // MARK: change from the last reading

    @Test func changeTextShowsUpDownAndSame() {
        #expect(BodyWeightText.change(1.25, unit: .lbs) == "+1.3 lbs since last")
        #expect(BodyWeightText.change(-2, unit: .lbs) == "-2.0 lbs since last")
        #expect(BodyWeightText.change(-2, unit: .kg) == "-0.9 kg since last")
        #expect(BodyWeightText.change(0, unit: .lbs) == "no change")
        #expect(BodyWeightText.change(0.01, unit: .kg) == "no change")
        #expect(BodyWeightText.change(nil, unit: .lbs) == "first entry")
    }

    @Test func eachReadingComparesToTheOneBefore() {
        let newest = WeightEntry(date: start.addingTimeInterval(2 * day), pounds: 181)
        let middle = WeightEntry(date: start.addingTimeInterval(day), pounds: 182.5)
        let oldest = WeightEntry(date: start, pounds: 180)
        let changes = WeightChanges.fromLast([newest, middle, oldest])
        #expect(changes[newest.id] == -1.5)
        #expect(changes[middle.id] == 2.5)
        #expect(changes[oldest.id] == nil)
    }

    // MARK: database

    @Test func savedReadingsLoadNewestFirstWithChanges() throws {
        let store = WeightStore(database: try TestHelpers.makeDatabase())
        let older = WeightEntry(date: start, pounds: 182)
        let newer = WeightEntry(date: start.addingTimeInterval(day), pounds: 180.5)
        try store.save(newer)
        try store.save(older)
        #expect(store.entries == [newer, older])
        #expect(store.change(for: newer) == -1.5)
        #expect(store.change(for: older) == nil)
    }

    @Test func switchingUnitsKeepsSavedValuesAndConvertsAll() throws {
        let store = WeightStore(database: try TestHelpers.makeDatabase())
        try store.save(WeightEntry(date: start, pounds: 200))
        try store.save(WeightEntry(date: start.addingTimeInterval(day), pounds: 180))
        #expect(store.unit == .lbs)

        store.setUnit(.kg)
        #expect(store.entries.map(\.pounds) == [180, 200])
        #expect(store.entries.map { BodyWeightText.weight($0.pounds, unit: store.unit) } == ["81.6 kg", "90.7 kg"])
        #expect(BodyWeightText.change(store.change(for: store.entries[0]), unit: store.unit) == "-9.1 kg since last")

        store.setUnit(.lbs)
        #expect(store.entries.map { BodyWeightText.weight($0.pounds, unit: store.unit) } == ["180.0 lbs", "200.0 lbs"])
    }

    @Test func unitAndReadingsStayAfterReopening() throws {
        let path = TestHelpers.tempDatabasePath()
        let key = TestHelpers.randomKey()
        let entry = WeightEntry(date: start, pounds: 182.4)

        let first = try Database(path: path, key: key)
        try AppDatabase.createTables(in: first)
        let store = WeightStore(database: first)
        try store.save(entry)
        store.setUnit(.kg)
        first.close()

        let second = try Database(path: path, key: key)
        try AppDatabase.createTables(in: second)
        let reopened = WeightStore(database: second)
        #expect(reopened.unit == .kg)
        #expect(reopened.entries == [entry])
    }

    @Test func deleteRemovesOnlyThatReading() throws {
        let store = WeightStore(database: try TestHelpers.makeDatabase())
        let keep = WeightEntry(date: start, pounds: 182)
        let remove = WeightEntry(date: start.addingTimeInterval(day), pounds: 181)
        try store.save(keep)
        try store.save(remove)
        try store.delete(remove)
        #expect(store.entries == [keep])
        #expect(store.change(for: keep) == nil)
    }
}
