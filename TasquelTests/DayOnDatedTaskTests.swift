import Testing
import Foundation
@testable import Tasquel

/// A day picked in a dated task's options (JB, 2026-12-14, after the UI tests of cad118d): a
/// day off Repeating is that day's date (`setTaskDay`), so the options mustn't then clear the
/// date as "a day takes the date away" did: the task ended with no date and no day, and
/// Clear Date's rule took its time and alert too.
@MainActor
struct DayOnDatedTaskTests {
    @Test("A day picked on a task whose day is a date keeps the date that day gives it")
    func dayIsADateKeepsIt() {
        #expect(!TaskOptionsPicker.dayClearsDate(dateIsTheDay: true, day: 7, dayIsADate: true))
    }

    @Test("Any still takes the date away; so does a day where a day isn't a date (the add row)")
    func anyAndAddRowClear() {
        #expect(TaskOptionsPicker.dayClearsDate(dateIsTheDay: true, day: nil, dayIsADate: true))
        #expect(TaskOptionsPicker.dayClearsDate(dateIsTheDay: true, day: 7, dayIsADate: false))
        #expect(!TaskOptionsPicker.dayClearsDate(dateIsTheDay: false, day: 7, dayIsADate: true))
    }

    /// The store's half: Saturday's date in place of the date the task had, its time and alert kept.
    @Test("setTaskDay on a dated Carry Over task gives it the day's date and keeps its time")
    func storeKeepsTimeAndAlert() throws {
        let phone = LogicPhone(clock: TestClock(2026, 12, 14, hour: 9))   // Monday
        let store = phone.store
        let card = try #require(store.selectedWeek?.categories.first)
        let id = try #require(store.addTask(categoryID: card.id, title: "Birthday party", mode: .carryOver))
        store.setTaskDate(categoryID: card.id, taskID: id, lastDay: DayKey(year: 2026, month: 12, day: 24))
        store.setTaskTime(categoryID: card.id, taskID: id, time: 9 * 60, alertMinutesBefore: 0)
        store.setTaskDay(categoryID: card.id, taskID: id, day: 7)   // Saturday
        let after = try #require(store.selectedWeek?.categories.first?.tasks.first { $0.id == id })
        #expect(after.expiresOn == DayKey(year: 2026, month: 12, day: 19))
        #expect(after.timeOfDay == 9 * 60)
        #expect(after.alertMinutesBefore == 0)
    }
}

/// The day row's Weekly (JB, 2026-12-14: "bring back the Weekly toggle"): shown whenever one
/// weekday is picked, in any mode. Off Repeating a weekday picked is a date (`dateIsDay`), and
/// cad118d hid Weekly there.
struct WeeklyOnTheDayRowTests {
    @Test("Weekly shows for a day, or a date a weekday made; not for a date from the calendar or one that repeats otherwise")
    func offersWeekly() {
        // Repeating, its day.
        #expect(TaskOptionsPicker.offersWeekly(day: 5, dateIsTheDay: false, dateIsADay: false, dateRepeats: false,
                                               isEveryTwoWeeks: false, pastWeek: false))
        // Carry Over, Thursday picked: a date that is the day.
        #expect(TaskOptionsPicker.offersWeekly(day: nil, dateIsTheDay: true, dateIsADay: true, dateRepeats: false,
                                               isEveryTwoWeeks: false, pastWeek: false))
        // A date from the calendar.
        #expect(!TaskOptionsPicker.offersWeekly(day: nil, dateIsTheDay: true, dateIsADay: false, dateRepeats: false,
                                                isEveryTwoWeeks: false, pastWeek: false))
        // A day's date made Every Month.
        #expect(!TaskOptionsPicker.offersWeekly(day: nil, dateIsTheDay: true, dateIsADay: true, dateRepeats: true,
                                                isEveryTwoWeeks: false, pastWeek: false))
        // Every 2 Weeks.
        #expect(TaskOptionsPicker.offersWeekly(day: nil, dateIsTheDay: true, dateIsADay: false, dateRepeats: true,
                                               isEveryTwoWeeks: true, pastWeek: false))
        // Any day; a past week.
        #expect(!TaskOptionsPicker.offersWeekly(day: nil, dateIsTheDay: false, dateIsADay: false, dateRepeats: false,
                                                isEveryTwoWeeks: false, pastWeek: false))
        #expect(!TaskOptionsPicker.offersWeekly(day: 5, dateIsTheDay: false, dateIsADay: false, dateRepeats: false,
                                                isEveryTwoWeeks: false, pastWeek: true))
    }

    @Test("Every Week on a Carry Over task's Thursday makes it Repeating on Thursdays; Off puts the Thursday date back")
    @MainActor
    func everyWeekAndOff() throws {
        let phone = LogicPhone(clock: TestClock(2026, 12, 14, hour: 9))  // a Monday
        let store = phone.store
        let card = try #require(store.selectedWeek?.categories.first)
        let id = try #require(store.addTask(categoryID: card.id, title: "Take out the trash", mode: .carryOver))
        store.setTaskDay(categoryID: card.id, taskID: id, day: 5)
        var task = try #require(store.selectedWeek?.categories.first?.tasks.first { $0.id == id })
        #expect(task.dateIsDay == true && task.expiresOn == DayKey(year: 2026, month: 12, day: 17))
        store.updateTaskMode(categoryID: card.id, taskID: id, mode: .repeating)
        task = try #require(store.selectedWeek?.categories.first?.tasks.first { $0.id == id })
        #expect(task.mode == .repeating && task.dayOfWeek == 5 && task.expiresOn == nil)
        store.updateTaskMode(categoryID: card.id, taskID: id, mode: .carryOver)
        task = try #require(store.selectedWeek?.categories.first?.tasks.first { $0.id == id })
        #expect(task.mode == .carryOver && task.dateIsDay == true && task.expiresOn == DayKey(year: 2026, month: 12, day: 17))
    }
}
