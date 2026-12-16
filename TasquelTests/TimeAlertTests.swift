//
//  TimeAlertTests.swift
//  TasquelTests
//
//  1.3 step 5: a task's time alert as a notification (on its day or date, or with neither
//  every day until it's done), Mark Done from it, Settings ▸ Reminders' options, and the
//  typed time Smart Add reads. The days are in 2099.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct TimeAlertTests {
    private let clock = TestClock(2099, 3, 4)  // Wednesday noon; the week is Mon Mar 2 – Sun Mar 8
    private let directory: URL
    private let store: ChecklistStore

    init() throws {
        directory = FileManager.default.temporaryDirectory.appending(path: "TimeAlertTests-\(UUID().uuidString)")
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
    private func timed(_ title: String, mode: TaskMode = .carryOver, type: TaskType = .checkbox,
                       time: Int, before: Int? = 0) throws -> UUID {
        let id = try #require(store.addTask(categoryID: card.id, title: title, mode: mode, type: type))
        store.setTaskTime(categoryID: card.id, taskID: id, time: time, alertMinutesBefore: before)
        return id
    }

    // MARK: - Which days

    @Test("No day or date: every day until it's done, today's only if its time is still to come")
    func noDayEveryDay() throws {
        _ = try timed("Call Mom", time: 19 * 60)
        let alerts = store.timeAlerts
        // Wednesday through next Tuesday: unfinished, it carries over into next week.
        #expect(alerts.map(\.moment) == (4...10).map { at($0, 19) })
        #expect(alerts.allSatisfy { $0.title == "Call Mom" && $0.canMarkDone })
        #expect(Set(alerts.map(\.id)).count == alerts.count)
    }

    @Test("A one-time task's stop with its week; a time gone by today waits for tomorrow")
    func oneTimeAndGoneByToday() throws {
        _ = try timed("Stretch", mode: .oneTime, time: 9 * 60)
        #expect(store.timeAlerts.map(\.moment) == (5...8).map { at($0, 9) })
    }

    @Test("On its day only, the alert's minutes before its time")
    func onItsDay() throws {
        let id = try timed("Dentist", time: 15 * 60 + 30, before: 15)
        store.setTaskDay(categoryID: card.id, taskID: id, day: 6)  // Friday
        let alerts = store.timeAlerts
        #expect(alerts.map(\.moment) == [at(6, 15, 15)])
        #expect(alerts.first?.body == TaskTime.alertBody(time: 15 * 60 + 30, before: 15, category: card.name))
        #expect(alerts.first?.body.hasPrefix("In 15 minutes, at ") == true)
    }

    @Test("On its date only")
    func onItsDate() throws {
        let id = try timed("Return books", time: 10 * 60)
        store.setTaskExpiry(categoryID: card.id, taskID: id, lastDay: day(7))
        #expect(store.timeAlerts.map(\.moment) == [at(7, 10)])
    }

    @Test("None once it's done, without an alert, or with Time Alerts off (kept after a relaunch)")
    func noneWhenDoneOrOff() throws {
        let id = try timed("Water plants", time: 18 * 60)
        _ = try timed("Quiet one", time: 18 * 60, before: nil)
        #expect(store.timeAlerts.allSatisfy { $0.title == "Water plants" })
        store.toggleTask(categoryID: card.id, taskID: id)
        #expect(store.timeAlerts.isEmpty, "done")
        store.toggleTask(categoryID: card.id, taskID: id)
        #expect(!store.timeAlerts.isEmpty)
        store.setAlertsAtTaskTimes(false)
        #expect(store.timeAlerts.isEmpty, "off")
        let again = Self.store(in: directory, clock: clock)
        #expect(!again.alertsAtTaskTimes)
        #expect(again.timeAlerts.isEmpty)
    }

    @Test("Only days in the task's own week: next week's copy has none today")
    func onlyItsWeek() throws {
        let id = try timed("Call Mom", time: 19 * 60)
        let task = try #require(store.viewedTask(card.id, id))
        #expect(task.alertsOn(day(4), inWeekStarting: day(2), firstWeekday: store.firstWeekday))
        #expect(!task.alertsOn(day(4), inWeekStarting: day(9), firstWeekday: store.firstWeekday))
        #expect(store.alertMoment(of: task, on: day(4), inWeekStarting: day(9)) == nil)
    }

    @Test("A days task's alert has no Mark Done (no other goal takes a time: JB, 2026-12-15)")
    func goalHasNoMarkDone() throws {
        let id = try timed("Read", type: .goal, time: 21 * 60)
        store.setGoalTarget(categoryID: card.id, taskID: id, target: 1)
        store.setGoalStep(categoryID: card.id, taskID: id, step: nil, period: .day)
        #expect(store.viewedTask(card.id, id)?.isDaysTask == true)
        #expect(store.timeAlerts.first.map { !$0.canMarkDone } == true)
    }

    // MARK: - Mark Done

    @Test("Mark Done checks it off, whatever week is on screen, and its later alerts go")
    func markDone() throws {
        let id = try timed("Call Mom", time: 19 * 60)
        let alert = try #require(store.timeAlerts.first)
        store.navigateToDate(at(11, 12))  // next week on screen
        #expect(store.completeFromAlert(line: alert.line, day: alert.day))
        #expect(store.selectedWeek?.startDay == day(9), "the screen stays on next week")
        store.navigateToDate(clock.now)
        #expect(store.viewedTask(card.id, id)?.isCompleted == true)
        #expect(store.timeAlerts.isEmpty)
        #expect(!store.completeFromAlert(line: alert.line, day: alert.day), "already done")
    }

    @Test("Mark Done on a copy carried into a new week finds that week's copy")
    func markDoneOnACarriedCopy() throws {
        let id = try timed("Call Mom", time: 19 * 60)
        let monday = try #require(store.timeAlerts.first { $0.day == day(9) })
        clock.now = at(9, 19, 1)
        store.navigateToDate(clock.now)
        #expect(store.completeFromAlert(line: monday.line, day: monday.day))
        #expect(store.selectedWeek?.categories[0].tasks.first { $0.title == "Call Mom" }?.isCompleted == true)
        store.navigateToDate(at(4, 12))
        #expect(store.viewedTask(card.id, id)?.isCompleted == false, "last week's stays as it was")
    }

    @Test("A tapped alert's task is found by its line in the week on screen, a carried copy too")
    func tappedAlertFindsItsTask() throws {
        let id = try timed("Call Mom", time: 19 * 60)
        let monday = try #require(store.timeAlerts.first { $0.day == day(9) })
        #expect(store.shownTask(ofLine: monday.line)?.taskID == id, "this week on screen: this week's")
        clock.now = at(9, 19, 1)
        store.navigateToDate(clock.now)
        let found = try #require(store.shownTask(ofLine: monday.line))
        #expect(found.taskID != id, "next week's own copy")
        let card = store.selectedWeek?.categories.first { $0.id == found.categoryID }
        #expect(card?.tasks.contains { $0.id == found.taskID && $0.title == "Call Mom" } == true)
        #expect(store.shownTask(ofLine: UUID()) == nil)
    }

    @Test("A notification's response finishes on the main thread, Mark Done first (UIKit asserts it: a tap on a time alert crashed the app, 2026-12-02)")
    func responseFinishesOnMain() async {
        let line = UUID(), alertDay = day(4)
        final class Steps: @unchecked Sendable { var list: [String] = [] }
        let steps = Steps()
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            DispatchQueue.global().async {
                TaskNotifications.finishResponse(markingDone: (line, alertDay), markDone: { l, d in
                    steps.list.append(Thread.isMainThread && l == line && d == alertDay ? "done on main" : "done elsewhere")
                }, completion: {
                    steps.list.append(Thread.isMainThread ? "finished on main" : "finished elsewhere")
                    done.resume()
                })
            }
        }
        #expect(steps.list == ["done on main", "finished on main"])
    }

    // MARK: - Snooze

    @Test("Snoozed, it comes again then, once, while not done; kept after a relaunch")
    func snoozeComesAgain() throws {
        let id = try timed("Water plants", mode: .oneTime, time: 11 * 60)  // gone by at noon
        store.setTaskDay(categoryID: card.id, taskID: id, day: 4)  // today, Wednesday
        #expect(store.timeAlerts.isEmpty, "today's has come")
        let line = try #require(lineOf(id))
        store.snoozeAlert(line: line, until: at(4, 13))
        let alert = try #require(store.timeAlerts.first)
        #expect(store.timeAlerts.count == 1)
        #expect(alert.moment == at(4, 13) && alert.title == "Water plants" && alert.canMarkDone && alert.day == day(4))
        #expect(alert.body == TaskTime.alertBody(time: 11 * 60, before: 0, category: card.name))
        let again = Self.store(in: directory, clock: clock)
        #expect(again.snoozedAlerts == store.snoozedAlerts, "saved")
        #expect(again.timeAlerts.map(\.moment) == [at(4, 13)], "kept")
        store.toggleTask(categoryID: card.id, taskID: id)
        #expect(store.timeAlerts.isEmpty, "done: no snoozed one either")
        store.toggleTask(categoryID: card.id, taskID: id)
        clock.now = at(4, 13, 1)
        #expect(store.timeAlerts.isEmpty, "once its time has passed")
    }

    @Test("Snoozed to when it would alert anyway, it doesn't come twice; deleted, it doesn't come")
    func snoozeNoDoubles() throws {
        let id = try timed("Call Mom", time: 19 * 60)  // no day: every day
        let line = try #require(lineOf(id))
        store.snoozeAlert(line: line, until: at(5, 19))
        #expect(store.timeAlerts.filter { $0.moment == at(5, 19) }.count == 1)
        store.snoozeAlert(line: line, until: at(4, 13))
        #expect(store.timeAlerts.first?.moment == at(4, 13))
        store.deleteTask(categoryID: card.id, taskID: id)
        #expect(store.timeAlerts.isEmpty)
    }

    @Test("Snooze's buttons: in 1 hour from now; tomorrow, the day after today at the alert's time")
    func snoozeTimes() throws {
        let id = try timed("Call Mom", mode: .repeating, time: 19 * 60)
        store.setTaskDay(categoryID: card.id, taskID: id, day: 4)  // today, Wednesday
        let line = try #require(lineOf(id))
        clock.now = at(4, 19, 7)
        store.snoozeAlert(line: line, from: day(4), hour: true, alertMoment: at(4, 19))
        #expect(store.timeAlerts.map(\.moment) == [at(4, 20, 7)])
        store.snoozedAlerts = []
        store.snoozeAlert(line: line, from: day(4), hour: false, alertMoment: at(4, 19))
        #expect(store.timeAlerts.map(\.moment) == [at(5, 19)])
    }

    private func lineOf(_ id: UUID) -> UUID? {
        store.timeAlerts.first?.line ?? TaskLines(store.weeks).first(of: id)
    }

    // MARK: - Expiration reminders' day and time

    @Test("Expiration reminders come the days before and at the time Settings says (kept after a relaunch)")
    func expiryReminderOptions() throws {
        let id = try #require(store.addTask(categoryID: card.id, title: "Plan", mode: .carryOver))
        store.setTaskExpiry(categoryID: card.id, taskID: id, lastDay: day(7))  // Saturday
        #expect(store.expiryReminders.map(\.day) == [day(6)])
        #expect(store.expiryReminders.first?.time == ExpiryReminder.defaultTime)
        store.setExpiryReminder(daysBefore: 0, time: 8 * 60 + 30)
        // A Carry Over task's date is a deadline: "due" (2026-12-08).
        #expect(store.expiryReminders.map(\.title) == ["Plan is due today"])
        #expect(store.expiryReminders.map(\.day) == [day(7)])
        #expect(store.expiryReminders.first?.time == 8 * 60 + 30)
        store.setExpiryReminder(daysBefore: 2, time: 18 * 60)
        #expect(store.expiryReminders.map(\.title) == ["Plan is due Saturday"])
        #expect(store.expiryReminders.map(\.day) == [day(5)])
        let again = Self.store(in: directory, clock: clock)
        #expect(again.expiryReminderDaysBefore == 2 && again.expiryReminderTime == 18 * 60)
    }

    // MARK: - Typed times

    nonisolated static let typedTimes: [(String, Int, String)] = [
        ("Call Mom 7pm", 1140, "Call Mom"),
        ("Dentist at 9:30", 570, "Dentist"),
        ("Pick up kids at 3", 900, "Pick up kids"),
        ("Gym 6am", 360, "Gym"),
        ("Shift 7p-7a", 1140, "Shift"),
    ]

    @Test("A typed time is read and leaves the name", arguments: typedTimes)
    func typedTime(words: String, minutes: Int, name: String) throws {
        let found = try #require(TaskTextHints.timeOfDayFound(words))
        #expect(found.minutes == minutes)
        #expect(TaskTextHints.title(words, withoutTime: found.phrase) == name)
    }

    nonisolated static let returnLines: [(String, Bool)] = [
        ("Call Mom 7pm", true),
        ("Pick up kids at 3", true),
        ("Dentist Friday", true),
        ("Read 40 pages", false),
        ("Run 5k", false),
        ("Buy 2 apples", false),
    ]

    @Test("Return reads a line with a time, as with a day or date; amounts alone aren't times", arguments: returnLines)
    func returnReadsTimes(words: String, reads: Bool) {
        #expect(TaskTextHints.readsOnReturn(words, today: store.currentDay, firstWeekday: store.firstWeekday,
                                            calendar: clock.calendar) == reads)
    }

    @Test("A task's time and alert are kept after a relaunch (they were dropped on loading, 2026-12-02)")
    func timeKeptAfterRelaunch() throws {
        let id = try timed("Call", time: 8 * 60 + 15, before: 15)
        let quiet = try timed("Quiet", time: 7 * 60, before: nil)
        let again = Self.store(in: directory, clock: clock)
        #expect(again.viewedTask(card.id, id)?.timeOfDay == 495)
        #expect(again.viewedTask(card.id, id)?.alertMinutesBefore == 15)
        #expect(again.viewedTask(card.id, quiet)?.timeOfDay == 420)
        #expect(again.viewedTask(card.id, quiet)?.alertMinutesBefore == nil)
    }

    @Test("Setting a time; taking it away takes its alert too")
    func setTime() throws {
        let id = try timed("Call", time: 8 * 60, before: 30)
        #expect(store.viewedTask(card.id, id)?.timeOfDay == 480 && store.viewedTask(card.id, id)?.alertMinutesBefore == 30)
        store.setTaskTime(categoryID: card.id, taskID: id, time: nil, alertMinutesBefore: 30)
        #expect(store.viewedTask(card.id, id)?.timeOfDay == nil && store.viewedTask(card.id, id)?.alertMinutesBefore == nil)
    }
}
