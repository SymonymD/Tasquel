//
//  TaskOwnAlertTests.swift
//  TasquelTests
//
//  A task's own reminder (1.3; the user, 2026-12-08, after the switcher study of 2026-12-07:
//  "a reminder set on tasks themselves with a date/time picker that overrides the universal
//  setting in settings"): the Time page's Alert gets 1 Day Before, 1 Week Before and Custom…
//  (a date and a time), and a task with an alert of its own gets no Settings reminder; Settings'
//  Remind gets 1 Week Before. The days are in 2099.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct TaskOwnAlertTests {
    private let clock = TestClock(2099, 3, 4)  // Wednesday noon; the week is Mon Mar 2 – Sun Mar 8
    private let directory: URL
    private let store: ChecklistStore

    init() throws {
        directory = FileManager.default.temporaryDirectory.appending(path: "TaskOwnAlertTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        store = Self.store(in: directory, clock: clock)
    }

    private static func store(in directory: URL, clock: TestClock) -> ChecklistStore {
        ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent)!,
                       now: { clock.now }, calendar: { clock.calendar })
    }

    private var card: Tasquel.Category { store.selectedWeek!.categories[0] }
    private func day(_ d: Int) -> DayKey { DayKey(at(d, 12), in: clock.calendar) }
    private func at(_ d: Int, _ h: Int, _ m: Int = 0) -> Date {
        clock.calendar.date(from: DateComponents(year: 2099, month: 3, day: d, hour: h, minute: m))!
    }

    /// A Carry Over task dated `date`, with a time and an alert.
    private func dated(_ title: String, on date: Int, time: Int? = 9 * 60, before: Int? = nil,
                       custom: AlertMoment? = nil) throws -> UUID {
        let id = try #require(store.addTask(categoryID: card.id, title: title, mode: .carryOver))
        store.setTaskDate(categoryID: card.id, taskID: id, lastDay: day(date))
        if let time { store.setTaskTime(categoryID: card.id, taskID: id, time: time, alertMinutesBefore: before, alertAt: custom) }
        return id
    }

    // MARK: - 1 Day Before, 1 Week Before

    @Test("1 Day Before: the day before its date, at its time; not on the date")
    func dayBefore() throws {
        _ = try dated("Library books", on: 6, before: TaskTime.dayBefore)
        let alerts = store.timeAlerts.filter { $0.title == "Library books" }
        #expect(alerts.map(\.moment) == [at(5, 9)])
        #expect(alerts.first?.body == "Tomorrow at \(TaskTime.text(9 * 60)), in \(card.name)")
    }

    @Test("Mark Done only where the alert comes in its task's own week")
    func markDoneInItsWeek() throws {
        _ = try dated("Library books", on: 6, before: TaskTime.dayBefore)  // Thu, the same week
        _ = try dated("Dentist", on: 9, before: TaskTime.dayBefore)        // Sun Mar 8, the week before
        let alerts = store.timeAlerts
        #expect(alerts.first { $0.title == "Library books" }?.canMarkDone == true)
        #expect(alerts.first { $0.title == "Dentist" }?.canMarkDone == false)
    }

    @Test("1 Week Before: a week before its date, while that's in the week ahead")
    func weekBefore() throws {
        _ = try dated("Passport", on: 10, before: TaskTime.weekBefore)  // next Tuesday
        // A week before is Mar 6, at 9 AM though the clocks go forward on Mar 8.
        _ = try dated("Visa", on: 13, before: TaskTime.weekBefore)
        _ = try dated("Taxes", on: 20, before: TaskTime.weekBefore)     // Mar 13: past the week ahead
        let alerts = store.timeAlerts
        #expect(!alerts.contains { $0.title == "Passport" }, "Mar 3 has gone by")
        #expect(alerts.filter { $0.title == "Visa" }.map(\.moment) == [at(6, 9)])
        #expect(alerts.first { $0.title == "Visa" }?.body == "In 1 week, at \(TaskTime.text(9 * 60)), in \(card.name)")
        #expect(!alerts.contains { $0.title == "Taxes" })
    }

    @Test("Their words")
    func words() {
        #expect(TaskTime.alertWords(TaskTime.dayBefore) == "1 day before")
        #expect(TaskTime.alertWords(TaskTime.weekBefore) == "1 week before")
    }

    // MARK: - Custom…

    @Test("Custom…: once, at its date and time, and not at the task's own time")
    func custom() throws {
        let id = try dated("Gifts", on: 8, custom: AlertMoment(day: day(7), minute: 18 * 60))
        let alerts = store.timeAlerts.filter { $0.title == "Gifts" }
        #expect(alerts.map(\.moment) == [at(7, 18)])
        #expect(alerts.first?.canMarkDone == true)
        store.toggleTask(categoryID: card.id, taskID: id)
        #expect(!store.timeAlerts.contains { $0.title == "Gifts" }, "done: none")
    }

    @Test("Custom… gone by: none")
    func customGoneBy() throws {
        _ = try dated("Gifts", on: 8, custom: AlertMoment(day: day(4), minute: 8 * 60))
        #expect(!store.timeAlerts.contains { $0.title == "Gifts" })
    }

    @Test("A carried copy keeps a Custom… alert that's still to come")
    func customCarries() throws {
        _ = try dated("Gifts", on: 12, custom: AlertMoment(day: day(11), minute: 18 * 60))
        store.navigateToDate(at(9, 12))
        let copy = try #require(store.selectedWeek?.categories[0].tasks.first { $0.title == "Gifts" })
        #expect(copy.alertAt == AlertMoment(day: day(11), minute: 18 * 60))
        #expect(store.timeAlerts.filter { $0.title == "Gifts" }.count == 1, "one alert for the line")
    }

    // MARK: - It replaces the Settings reminder

    @Test("A task with its own alert gets no Settings reminder; with Time Alerts off, it does again")
    func replacesTheSettingsReminder() throws {
        let id = try dated("Library books", on: 6, time: nil)
        #expect(store.expiryReminders.map(\.title) == ["Library books is due tomorrow"])
        store.setTaskTime(categoryID: card.id, taskID: id, time: 9 * 60, alertMinutesBefore: 0)
        #expect(store.expiryReminders.isEmpty, "its own alert instead")
        store.setAlertsAtTaskTimes(false)
        #expect(store.expiryReminders.map(\.title) == ["Library books is due tomorrow"], "its alert is off")
        store.setAlertsAtTaskTimes(true)
        store.setTaskTime(categoryID: card.id, taskID: id, time: 9 * 60, alertMinutesBefore: nil)
        #expect(store.expiryReminders.map(\.title) == ["Library books is due tomorrow"], "a time with no alert")
    }

    // MARK: - Settings: 1 Week Before

    @Test("Settings' Remind: 1 Week Before, kept after a relaunch")
    func settingsWeekBefore() throws {
        _ = try dated("Passport", on: 13, time: nil)
        store.setExpiryReminder(daysBefore: 7, time: 9 * 60)
        let reminder = try #require(store.expiryReminders.first)
        #expect(reminder.day == day(6))
        #expect(reminder.title == "Passport is due in a week")
        let again = Self.store(in: directory, clock: clock)
        #expect(again.expiryReminderDaysBefore == 7)
    }

    // MARK: - Saved

    @Test("Kept after a relaunch: 1 Week Before and Custom…")
    func saved() throws {
        let week = try dated("Visa", on: 13, before: TaskTime.weekBefore)
        let custom = try dated("Gifts", on: 8, custom: AlertMoment(day: day(7), minute: 18 * 60))
        let again = Self.store(in: directory, clock: clock)
        let tasks = again.selectedWeek!.categories[0].tasks
        #expect(tasks.first { $0.id == week }?.alertMinutesBefore == TaskTime.weekBefore)
        #expect(tasks.first { $0.id == custom }?.alertAt == AlertMoment(day: day(7), minute: 18 * 60))
    }

    @Test("Taking the time away takes a Custom… alert with it")
    func noTimeNoAlert() throws {
        let id = try dated("Gifts", on: 8, custom: AlertMoment(day: day(7), minute: 18 * 60))
        store.setTaskTime(categoryID: card.id, taskID: id, time: nil, alertMinutesBefore: nil)
        #expect(store.viewedTask(card.id, id)?.alertAt == nil)
        #expect(!store.timeAlerts.contains { $0.title == "Gifts" })
    }
}
