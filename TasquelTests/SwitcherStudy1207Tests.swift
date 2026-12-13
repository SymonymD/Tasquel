//
//  SwitcherStudy1207Tests.swift
//  TasquelTests
//
//  The switcher study of 2026-12-07 (`reviews/switcher-study-2026-12-07/`): six testers over
//  their first weeks of 1.3. The user's picks (2026-12-08): bugs 1–10, the week staying put when
//  a task goes to another week, deadlines staying until done, Skip beside the trash, per-task
//  alerts a day or a week before, Search in the header. Today is Wednesday, Dec 9 2026, the
//  study's day one.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct SwitcherStudy1207Tests {
    private func phone(_ clock: TestClock = TestClock(2026, 12, 9, hour: 10)) -> LogicPhone {
        let phone = LogicPhone(clock: clock)
        phone.store.addCategory(name: "Orders", symbol: "tray")
        return phone
    }

    private func added(_ typed: String, to p: LogicPhone) throws -> ChecklistTask {
        let placed = try #require(p.smartAdd(typed, in: "Orders"))
        return try #require(p.store.weeks.flatMap(\.categories).flatMap(\.tasks).first { $0.id == placed.id })
    }

    // MARK: Bug 6: a short day just before a time

    @Test("6: a short day just before a time is its day, with words after it (Priya's pickup)")
    func shortDayBeforeATime() throws {
        #expect(TaskTextHints.weekdayNamed("maya birthday cake sat 10am pickup") == 7)
        #expect(TaskTextHints.weekdayNamed("standup mon 9:30am with the team") == 2)
        #expect(TaskTextHints.weekdayNamed("call fri at 2 about the quote") == 6)
        // Not "for SAT" or "the sun".
        #expect(TaskTextHints.weekdayNamed("study for sat 9am session") == nil)
        let p = phone()
        let cake = try added("Maya birthday cake Sat 10am pickup", to: p)
        #expect(cake.dayOfWeek == 7)
        #expect(cake.timeOfDay == 10 * 60)
        #expect(cake.mode == .oneTime)
        #expect(cake.title == "Maya birthday cake pickup")
    }

    @Test("6: a full day before a time mid-words leaves the name too; a day starting the name stays")
    func fullDayBeforeATime() throws {
        let p = phone()
        let lunch = try added("Friday team lunch", to: p)
        #expect(lunch.title == "Friday team lunch")
        let dentist = try added("Dentist Thursday 3pm for Ava", to: p)
        #expect(dentist.dayOfWeek == 5)
        #expect(dentist.title == "Dentist for Ava")
    }

    // MARK: Bug 7: Return reads several weekdays

    @Test("7: Return reads a line naming several weekdays, as ✨ does (Marcus's gym)")
    func returnReadsSeveralWeekdays() {
        let today = DayKey(year: 2026, month: 12, day: 9)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        for typed in ["Gym Mon Wed Fri", "gym mon, wed, fri", "Run Tuesdays and Thursdays", "Stretch weekdays"] {
            #expect(TaskTextHints.readsOnReturn(typed, today: today, firstWeekday: 2, calendar: calendar), "\(typed)")
        }
        #expect(!TaskTextHints.readsOnReturn("Gym bag", today: today, firstWeekday: 2, calendar: calendar))
    }
}

// MARK: Bug 8: next week's list keeps the store's order

@MainActor
struct SwitcherStudy1207OrderTests {
    @Test("8: unchecked items come back to next week's untouched copy in their place, not at the end (Jordan's groceries)")
    func uncheckedItemsKeepTheirPlace() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 9, hour: 10))
        p.store.addCategory(name: "Errands", symbol: "cart")
        let s = p.store
        let list = try #require(s.addTask(categoryID: p.cardID("Errands"), title: "Groceries", mode: .carryOver, type: .list))
        for item in ["Milk", "Eggs", "Bread", "Cheese"] { _ = s.addSubtask(categoryID: p.cardID("Errands"), taskID: list, title: item) }
        func item(_ title: String) -> UUID { p.task("Groceries", in: "Errands")!.subtasks.first { $0.title == title }!.id }
        s.toggleSubtask(categoryID: p.cardID("Errands"), taskID: list, subtaskID: item("Eggs"))
        s.toggleSubtask(categoryID: p.cardID("Errands"), taskID: list, subtaskID: item("Cheese"))
        // Next week saved (something added there), its list an untouched copy without the checked ones.
        p.view(weeksAhead: 1)
        _ = s.addTask(categoryID: p.cardID("Errands"), title: "Birthday cake")
        #expect(p.task("Groceries", in: "Errands")?.subtasks.map(\.title) == ["Milk", "Bread"])
        // Unchecked here: Eggs goes back between Milk and Bread next week.
        p.viewToday()
        s.toggleSubtask(categoryID: p.cardID("Errands"), taskID: list, subtaskID: item("Eggs"))
        p.view(weeksAhead: 1)
        #expect(p.task("Groceries", in: "Errands")?.subtasks.map(\.title) == ["Milk", "Eggs", "Bread"])
        // Uncheck All: every item in the store's order.
        p.viewToday()
        s.uncheckAll(categoryID: p.cardID("Errands"), taskID: list)
        p.view(weeksAhead: 1)
        #expect(p.task("Groceries", in: "Errands")?.subtasks.map(\.title) == ["Milk", "Eggs", "Bread", "Cheese"])
    }
}

// MARK: Bug 9: one section a card in Last Week

@MainActor
struct SwitcherStudy1207LastWeekTests {
    @Test("9: after a break, one card's rows from two weeks are one section (Priya's two Orders)")
    func oneSectionACard() {
        let weekOne = UUID(), weekTwo = UUID(), market = UUID()
        func item(_ title: String, _ card: UUID, _ name: String) -> WeekOverview.Item {
            WeekOverview.Item(categoryID: card, categoryName: name, symbol: "tray", task: ChecklistTask(title: title))
        }
        let cards = LastWeekSheet.byCard([item("Patel", weekOne, "Orders"), item("Setup", market, "Market"),
                                          item("Okafor", weekTwo, "Orders")])
        #expect(cards.map(\.name) == ["Orders", "Market"])
        #expect(cards.first?.items.map(\.task.title) == ["Patel", "Okafor"])
    }
}

// MARK: Deadlines stay until done (the user's pick (a), 2026-12-08)

/// Every Carry Over task with a date stays past it, late, until it's checked off, as a bill
/// does; a One-Time task dated still goes after its day, its mark saying "was", not "ran out"
/// (Dana's "Return library books by Thu" ran out while she was away; the switcher study
/// 2026-12-07). No setting: "settings is already getting a little bloated".
@MainActor
struct DeadlinesStayTests {
    private func phone() -> LogicPhone {
        let p = LogicPhone(clock: TestClock(2026, 12, 9, hour: 10))  // Wednesday
        p.store.addCategory(name: "Home", symbol: "house")
        return p
    }

    private func dated(_ title: String, _ mode: TaskMode, _ day: DayKey, in p: LogicPhone) throws -> UUID {
        let id = try #require(p.store.addTask(categoryID: p.cardID("Home"), title: title, mode: mode))
        p.store.setTaskDate(categoryID: p.cardID("Home"), taskID: id, lastDay: day)
        return id
    }

    @Test("a carry-over task with a date stays past it, late, and carries over until done")
    func carryOverStaysLate() throws {
        let p = phone()
        _ = try dated("Return library books", .carryOver, p.day(2026, 12, 10), in: p)
        p.pass(days: 2)  // Friday
        let late = try #require(p.task("Return library books", in: "Home"), "still in its card past its date")
        let today = p.store.currentDay, start = p.store.selectedWeek!.startDay
        #expect(late.isLate(inWeekStarting: start, firstWeekday: p.store.firstWeekday, today: today))
        #expect(late.isOverdue(today: today))
        #expect(!late.hasRunOut(inWeekStarting: start, today: today), "late, not ran out")
        p.check("Friday")
        p.pass(days: 3)  // next Monday
        let carried = try #require(p.task("Return library books", in: "Home"), "carried into the next week")
        #expect(carried.isOverdue(today: p.store.currentDay))
        p.check("next Monday")
        p.store.toggleTask(categoryID: p.cardID("Home"), taskID: carried.id)
        p.pass(days: 7)
        #expect(p.task("Return library books", in: "Home") == nil, "done, it doesn't carry")
        p.checkSurvivesRelaunch("a week after")
    }

    @Test("a carry-over goal with a date stays until it's met too")
    func carryOverGoalStays() throws {
        let p = phone()
        let id = try #require(p.store.addTask(categoryID: p.cardID("Home"), title: "Read 90 pages", mode: .carryOver, type: .goal))
        p.store.setGoalTarget(categoryID: p.cardID("Home"), taskID: id, target: 90, kind: .custom, unit: "pages")
        p.store.setTaskDate(categoryID: p.cardID("Home"), taskID: id, lastDay: p.day(2026, 12, 11))
        p.pass(days: 5)  // Monday
        #expect(p.task("Read 90 pages", in: "Home") != nil)
    }

    @Test("a one-time task with a date still goes after its week")
    func oneTimeGoes() throws {
        let p = phone()
        _ = try dated("Dentist", .oneTime, p.day(2026, 12, 10), in: p)
        p.pass(days: 2)
        let gone = try #require(p.task("Dentist", in: "Home"), "it stays in its week")
        #expect(gone.hasRunOut(inWeekStarting: p.store.selectedWeek!.startDay, today: p.store.currentDay))
        p.pass(days: 5)
        #expect(p.task("Dentist", in: "Home") == nil)
    }

    @Test("Last Week lists a late deadline as carried over, not left behind")
    func lastWeekCarried() throws {
        let p = phone()
        _ = try dated("Return library books", .carryOver, p.day(2026, 12, 10), in: p)
        let rollUp = try #require(p.pass(days: 5))
        #expect(rollUp.carriedOver.map(\.task.title) == ["Return library books"])
        #expect(rollUp.leftBehind.isEmpty)
        #expect(rollUp.ranOut.isEmpty)
    }

    /// Late beside its next one until the switcher study of 2026-12-12, whose pick (b) has it
    /// give way once its next one comes (every 2 weeks: a week before its date), missed in Last
    /// Week; bills still stay until paid.
    @Test("a date that repeats, left undone, is late until its next one comes, then gives way, missed in Last Week")
    func repeatingDateStaysLate() throws {
        let p = phone()
        let id = try #require(p.store.addTask(categoryID: p.cardID("Home"), title: "Budget review", mode: .carryOver))
        p.store.setTaskDate(categoryID: p.cardID("Home"), taskID: id, lastDay: p.day(2026, 12, 10), repeats: .everyTwoWeeks)
        p.pass(days: 2)   // Saturday Dec 12: late in its week
        let late = p.tasks("Home").first { $0.title == "Budget review" && $0.expiresOn == p.day(2026, 12, 10) }
        #expect(late?.isOverdue(today: p.store.currentDay) == true, "late until its next one comes")
        let rollUp = p.pass(days: 4)  // Wednesday Dec 16: Dec 24's comes back this week
        let here = p.tasks("Home").filter { $0.title == "Budget review" }
        #expect(here.compactMap(\.expiresOn) == [p.day(2026, 12, 24)])
        #expect(rollUp?.leftBehind.contains { $0.task.title == "Budget review" } == true, "missed, in Last Week")
        p.check("Dec 16")
    }

    @Test("its reminder says it's due, not that it expires")
    func reminderSaysDue() throws {
        let p = phone()
        _ = try dated("Return library books", .carryOver, p.day(2026, 12, 12), in: p)
        _ = try dated("Dentist", .oneTime, p.day(2026, 12, 12), in: p)
        let titles = p.store.expiryReminders.map(\.title).sorted()
        #expect(titles == ["Dentist is tomorrow", "Return library books is due tomorrow"])
    }
}
