//
//  WeekOverviewTests.swift
//  TasquelTests
//
//  1.2 step 5: the week's drop-down groups (`WeekOverview`, `WeekPanel`) and last week's
//  roll-up (`WeekRollUp`), worked out by the store.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
private func makeIsolatedStore(clock: TestClock) -> ChecklistStore {
    let directory = FileManager.default.temporaryDirectory.appending(path: "WeekOverviewTests-\(UUID().uuidString)")
    try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let defaults = UserDefaults(suiteName: "WeekOverviewTests-\(UUID().uuidString)")!
    return ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
}

@MainActor
struct WeekOverviewTests {

    @Test("The drop-down's groups: Dates (this week's, soonest first), Goals not met, One-Time and Carry Over still to do")
    func groups() throws {
        let clock = TestClock(2099, 3, 4)   // a Wednesday
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        let today = store.currentDay
        func add(_ title: String, _ mode: TaskMode, type: TaskType = .checkbox) -> UUID {
            store.addTask(categoryID: card.id, title: title, mode: mode, type: type)!
        }
        let party = add("Book the party room", .carryOver)
        store.setTaskDate(categoryID: card.id, taskID: party, lastDay: today.adding(days: 2))
        let dentist = add("Dentist", .oneTime)
        store.setTaskDate(categoryID: card.id, taskID: dentist, lastDay: today)
        let passport = add("Renew passport", .carryOver)
        store.setTaskDate(categoryID: card.id, taskID: passport, lastDay: today.adding(days: 20))
        let gate = add("Fix the gate", .oneTime)
        let form = add("Mail the form", .oneTime)
        store.toggleTask(categoryID: card.id, taskID: form)
        let read = add("Read", .repeating, type: .goal)
        store.setGoalTarget(categoryID: card.id, taskID: read, target: 50, kind: .custom, unit: "pages")
        let run = add("Run", .carryOver, type: .goal)
        store.setGoalTarget(categoryID: card.id, taskID: run, target: 5, kind: .custom, unit: "km")
        store.updateGoalProgress(categoryID: card.id, taskID: run, progress: 5)
        _ = add("Water plants", .repeating)

        let overview = store.weekOverview(for: store.selectedWeek!)
        #expect(overview.dates.map(\.task.title) == ["Dentist", "Book the party room"], "soonest first; not a date weeks off")
        #expect(overview.goals.map(\.task.title) == ["Read"], "a met goal isn't listed")
        #expect(overview.oneTime.map(\.task.title) == ["Dentist", "Fix the gate"], "not one checked off")
        #expect(overview.carryOver.map(\.task.title) == ["Book the party room", "Renew passport"])
        #expect(!overview.items(.oneTime).contains { $0.task.taskType == .goal }, "goals are under Goals")
        #expect(!(overview.oneTime + overview.carryOver).contains { $0.task.title == "Water plants" }, "weekly repeating isn't one of the groups")

        // Checked off in the drop-down: still listed while it's open, checked.
        store.toggleTask(categoryID: card.id, taskID: gate)
        #expect(!store.weekOverview(for: store.selectedWeek!).oneTime.contains { $0.id == gate })
        let kept = store.weekOverview(for: store.selectedWeek!, keeping: [gate])
        #expect(kept.oneTime.first { $0.id == gate }?.task.isCompleted == true)
    }

    @Test("Dates in this week start today, late ones on top: the day after its date, a task is there, ran out")
    func datesFromToday() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        let call = try #require(store.addTask(categoryID: card.id, title: "Call the bank", mode: .carryOver))
        store.setTaskDate(categoryID: card.id, taskID: call, lastDay: store.currentDay)
        #expect(store.weekOverview(for: store.selectedWeek!).dates.map(\.task.title) == ["Call the bank"])
        let later = try #require(store.addTask(categoryID: card.id, title: "Pick up the cake", mode: .carryOver))
        store.setTaskDate(categoryID: card.id, taskID: later, lastDay: store.currentDay.adding(days: 2))
        clock.now = clock.calendar.date(byAdding: .day, value: 1, to: clock.now)!
        store.navigateToDate(clock.now)
        store.removeExpiredTasks()
        #expect(store.weekOverview(for: store.selectedWeek!).dates.map(\.task.title) == ["Call the bank", "Pick up the cake"],
                "ran out, on top (the dates study, 2026-11-23: it was gone)")
        store.toggleTask(categoryID: card.id, taskID: call)
        #expect(store.weekOverview(for: store.selectedWeek!).dates.map(\.task.title) == ["Pick up the cake"], "done: off the list")
    }

    @Test("A date that runs out mid-week, the app opened every day, stays until the week ends and is in next week's Last Week")
    func ranOutOpenedDaily() throws {
        let clock = TestClock(2099, 3, 4)   // a Wednesday
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        // One-Time: a Carry Over task's date is a deadline, carrying over late (2026-12-08).
        let roadmap = try #require(store.addTask(categoryID: card.id, title: "Draft the roadmap", mode: .oneTime))
        store.setTaskDate(categoryID: card.id, taskID: roadmap, lastDay: DayKey(year: 2099, month: 3, day: 5))  // Thursday
        // Opened every day through Sunday, as on a phone used daily.
        for _ in 0..<4 {
            clock.now = clock.calendar.date(byAdding: .day, value: 1, to: clock.now)!
            store.navigateToDate(clock.now)
            store.removeExpiredTasks()
            #expect(store.viewedTask(card.id, roadmap) != nil, "still here on \(store.currentDay), ran out")
        }
        clock.now = clock.calendar.date(byAdding: .day, value: 1, to: clock.now)!  // Monday
        store.navigateToDate(clock.now)
        #expect(!store.selectedWeek!.categories.flatMap(\.tasks).contains { $0.title == "Draft the roadmap" }, "not carried past its date")
        let rollUp = try #require(store.weekRollUp())
        #expect(rollUp.leftBehind.map(\.task.title) == ["Draft the roadmap"])
        #expect(rollUp.ranOut == [roadmap])
    }

    @Test("A whole week's date (\"next week\") is in that week's Dates, after its days")
    func wholeWeekInDates() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        let mice = try #require(store.addTask(categoryID: card.id, title: "Order lab mice", mode: .carryOver))
        let nextSunday = store.selectedWeek!.startDay.adding(days: 13)
        store.setTaskExpiry(categoryID: card.id, taskID: mice, lastDay: nextSunday, wholeWeek: true)
        let dentist = try #require(store.addTask(categoryID: card.id, title: "Dentist", mode: .carryOver))
        store.setTaskDate(categoryID: card.id, taskID: dentist, lastDay: store.selectedWeek!.startDay.adding(days: 9))
        #expect(!store.weekOverview(for: store.selectedWeek!).dates.contains { $0.task.title == "Order lab mice" }, "not this week's")
        let next = store.previewWeek(for: clock.weeks(1, from: clock.now))
        #expect(store.weekOverview(for: next).dates.map(\.task.title) == ["Dentist", "Order lab mice"])
    }

    @Test("Another week's Dates are its own")
    func otherWeek() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        let drill = try #require(store.addTask(categoryID: card.id, title: "Return the drill", mode: .carryOver))
        store.setTaskDate(categoryID: card.id, taskID: drill, lastDay: store.currentDay.adding(days: 7))
        #expect(store.weekOverview(for: store.selectedWeek!).dates.isEmpty, "next week's date")
        let next = store.previewWeek(for: clock.weeks(1, from: clock.now))
        #expect(store.weekOverview(for: next).dates.map(\.task.title) == ["Return the drill"])
    }

    @Test("A day is a date in its week: Dates has the tasks for a day, late ones first, then from today, with this week's dates")
    func daysAreDates() throws {
        let clock = TestClock(2099, 3, 2)   // a Monday
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        func add(_ title: String, _ mode: TaskMode, day: Int? = nil) -> UUID {
            let id = store.addTask(categoryID: card.id, title: title, mode: mode)!
            if let day { store.setTaskDay(categoryID: card.id, taskID: id, day: day) }
            return id
        }
        _ = add("Trash out", .repeating, day: 3)        // Tuesday, every week
        _ = add("Call Mom", .oneTime, day: 4)           // Wednesday
        _ = add("Gym", .carryOver, day: 6)              // Friday
        let thu = add("Pick up the cake", .oneTime)
        store.setTaskDate(categoryID: card.id, taskID: thu, lastDay: DayKey(year: 2099, month: 3, day: 5))
        let done = add("Return the books", .oneTime, day: 5)
        store.toggleTask(categoryID: card.id, taskID: done)
        _ = add("Paint the fence", .carryOver)          // no day

        clock.now = TestClock(2099, 3, 4).now           // Wednesday: Tuesday's has gone by
        store.navigateToDate(clock.now)
        let overview = store.weekOverview(for: store.selectedWeek!)
        #expect(overview.dates.map(\.task.title) == ["Trash out", "Call Mom", "Pick up the cake", "Gym"],
                "late first, then today's, Thursday's date, Friday's; not one done, not one with no day")
        let trash = try #require(overview.dates.first?.task)
        #expect(trash.isLate(inWeekStarting: store.selectedWeek!.startDay, firstWeekday: store.firstWeekday, today: store.currentDay))

        let next = store.previewWeek(for: clock.weeks(1, from: clock.now))
        // A day is a date off Repeating (2026-12-13): the carried Gym is this Friday's deadline,
        // not late yet, so not one of next week's dates.
        #expect(store.weekOverview(for: next).dates.map(\.task.title) == ["Trash out"],
                "next week: the repeating one on its Tuesday")
        #expect(next.categories[0].tasks.first { $0.title == "Trash out" }?
            .dueDay(inWeekStarting: next.startDay, firstWeekday: store.firstWeekday) == DayKey(year: 2099, month: 3, day: 10))
    }

    // MARK: Roll-up

    @Test("Last week: what got done (goals met too), what carried over, what was left behind")
    func rollUp() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        func add(_ title: String, _ mode: TaskMode, type: TaskType = .checkbox) -> UUID {
            store.addTask(categoryID: card.id, title: title, mode: mode, type: type)!
        }
        let done = add("Mail the form", .oneTime)
        store.toggleTask(categoryID: card.id, taskID: done)
        let goal = add("Run", .repeating, type: .goal)
        store.setGoalTarget(categoryID: card.id, taskID: goal, target: 20, kind: .custom, unit: "km")
        store.updateGoalProgress(categoryID: card.id, taskID: goal, progress: 20)
        _ = add("Paint the fence", .carryOver)
        _ = add("Call the plumber", .oneTime)
        _ = add("Water plants", .repeating)

        clock.now = clock.weeks(1, from: clock.now)
        store.navigateToDate(clock.now)
        let rollUp = try #require(store.weekRollUp())
        #expect(Set(rollUp.done.map(\.task.title)) == ["Mail the form", "Run"])
        #expect(rollUp.goalsMet.map(\.task.title) == ["Run"])
        #expect(rollUp.carriedOver.map(\.task.title) == ["Paint the fence"])
        #expect(rollUp.leftBehind.map(\.task.title) == ["Call the plumber"])
        #expect(rollUp.carriedOver.first?.categoryID == store.selectedWeek!.categories[0].id, "this week's copy, to drop")
    }

    @Test("Brought to this week, a task left behind isn't left behind any more; dropped, a carried task is gone")
    func rollUpActions() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        _ = store.addTask(categoryID: card.id, title: "Call the plumber", mode: .oneTime)
        _ = store.addTask(categoryID: card.id, title: "Paint the fence", mode: .carryOver)
        clock.now = clock.weeks(1, from: clock.now)
        store.navigateToDate(clock.now)
        var rollUp = try #require(store.weekRollUp())
        let left = try #require(rollUp.leftBehind.first)
        _ = store.bringIntoCurrentWeek(categoryID: left.categoryID, taskID: left.id, fromWeekStarting: rollUp.weekStart, mode: .carryOver)
        let carried = try #require(rollUp.carriedOver.first)
        store.deleteTask(categoryID: carried.categoryID, taskID: carried.id)

        rollUp = try #require(store.weekRollUp())
        #expect(rollUp.leftBehind.isEmpty)
        #expect(rollUp.carriedOver.map(\.task.title) == ["Call the plumber"], "it carries over now")
        #expect(!store.selectedWeek!.categories.flatMap(\.tasks).contains { $0.title == "Paint the fence" })
    }

    @Test("A dated task that ran out unfinished is left behind, saying when it's back; brought, it comes without its date")
    func rollUpRanOut() throws {
        let clock = TestClock(2099, 3, 4)   // a Wednesday
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        // One-Time: a Carry Over task's date is a deadline, carrying over late (2026-12-08).
        let roadmap = try #require(store.addTask(categoryID: card.id, title: "Draft the roadmap", mode: .oneTime))
        store.setTaskDate(categoryID: card.id, taskID: roadmap, lastDay: DayKey(year: 2099, month: 3, day: 5))
        let bill = try #require(store.addTask(categoryID: card.id, title: "Water bill", mode: .oneTime))
        // (Every 2 weeks: an Every Month one unpaid carries over instead, `unpaidBillCarriesOver`.)
        store.setTaskDate(categoryID: card.id, taskID: bill, lastDay: DayKey(year: 2099, month: 3, day: 6), repeats: .everyTwoWeeks)
        _ = store.addTask(categoryID: card.id, title: "Call the plumber", mode: .oneTime)
        let lastWeek = store.selectedWeek!.startDay

        clock.now = clock.weeks(1, from: clock.now)
        store.navigateToDate(clock.now)
        var rollUp = try #require(store.weekRollUp())
        #expect(rollUp.leftBehind.map(\.task.title) == ["Draft the roadmap", "Water bill", "Call the plumber"],
                "its date ran out: left behind, not gone without a word")
        #expect(rollUp.ranOut == [roadmap, bill])
        #expect(rollUp.backOn[bill] == DayKey(year: 2099, month: 3, day: 20), "the next one is in its week")
        #expect(rollUp.backOn[roadmap] == nil)

        let brought = try #require(store.bringIntoCurrentWeek(categoryID: card.id, taskID: roadmap, fromWeekStarting: lastWeek,
                                                              mode: .carryOver))
        let copy = try #require(store.selectedWeek!.categories.flatMap(\.tasks).first { $0.id == brought })
        #expect(copy.expiresOn == nil && copy.dayOfWeek == nil && copy.dateRepeat == nil, "without the date that ran out")
        #expect(copy.mode == .carryOver)
        rollUp = try #require(store.weekRollUp())
        #expect(!rollUp.leftBehind.contains { $0.id == roadmap })
        #expect(rollUp.carriedOver.map(\.task.title) == ["Draft the roadmap"])
    }

    @Test("A week the app wasn't opened in doesn't skip the roll-up: it's the latest saved week before this one")
    func rollUpAfterASkippedWeek() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        _ = store.addTask(categoryID: card.id, title: "Call the plumber", mode: .oneTime)
        _ = store.addTask(categoryID: card.id, title: "Paint the fence", mode: .carryOver)
        let first = store.selectedWeek!.startDay

        clock.now = clock.weeks(2, from: clock.now)
        store.navigateToDate(clock.now)
        #expect(!store.weeks.contains { $0.startDay == first.adding(days: 7) }, "the week between was never saved")
        let rollUp = try #require(store.weekRollUp())
        #expect(rollUp.weekStart == first)
        #expect(rollUp.leftBehind.map(\.task.title) == ["Call the plumber"])
        #expect(rollUp.carriedOver.map(\.task.title) == ["Paint the fence"])
    }

    @Test("Dates said from this week, or as a weekday of a month, and the words without them", arguments: [
        // Monday Nov 23, 2026 (weeks from Monday): next week is Nov 30 to Dec 6.
        ("test 2 next thursday", "test 2", DayKey(year: 2026, month: 12, day: 3), false),
        ("Call mom by next Mon", "Call mom", DayKey(year: 2026, month: 11, day: 30), false),
        ("Dentist thursday after next", "Dentist", DayKey(year: 2026, month: 12, day: 10), false),
        ("Plan meals for next week", "Plan meals", DayKey(year: 2026, month: 12, day: 6), true),
        ("test the week after next", "test", DayKey(year: 2026, month: 12, day: 13), true),
        ("test last thursday of december", "test", DayKey(year: 2026, month: 12, day: 31), false),
        ("Book club the first Monday in March", "Book club", DayKey(year: 2027, month: 3, day: 1), false),
        ("Party on the 2nd Sat of Jan", "Party", DayKey(year: 2027, month: 1, day: 9), false),
        // Already gone by this year: next year's.
        ("Leaves last Friday of October", "Leaves", DayKey(year: 2027, month: 10, day: 29), false),
        // From today.
        ("Test 5 in two weeks", "Test 5", DayKey(year: 2026, month: 12, day: 7), false),
        ("Dentist in 3 days", "Dentist", DayKey(year: 2026, month: 11, day: 26), false),
        ("Renew passport within a month", "Renew passport", DayKey(year: 2026, month: 12, day: 23), false),
        ("Pay Sam back in a fortnight", "Pay Sam back", DayKey(year: 2026, month: 12, day: 7), false),
        ("Call the vet in a couple of weeks", "Call the vet", DayKey(year: 2026, month: 12, day: 7), false),
    ])
    func relativeDates(text: String, title: String, day: DayKey, isWeek: Bool) throws {
        let clock = TestClock(2026, 11, 23)
        let found = try #require(RelativeDate.find(in: text, today: DayKey(year: 2026, month: 11, day: 23), firstWeekday: 2,
                                                   calendar: clock.calendar))
        #expect(found.day == day)
        #expect(found.isWholeWeek == isWeek)
        #expect(found.titleWithoutDate == title)
    }

    @Test("\"Test 5 in two weeks\": the date out first, \"Test 5\" is a name, not a goal of 5")
    func inTwoWeeksIsNotAGoal() throws {
        let found = try #require(RelativeDate.find(in: "Test 5 in two weeks", today: DayKey(year: 2026, month: 11, day: 23),
                                                   firstWeekday: 2, calendar: TestClock(2026, 11, 23).calendar))
        let parsed = TaskTextHints.refine(ParsedTask(title: found.titleWithoutDate), from: found.titleWithoutDate)
        #expect(parsed.type == .checkbox)
        #expect(parsed.title == "Test 5")
    }

    @Test("Not dates: a day alone is this week's, a name with \"next week's\", a fifth that isn't there, only a date")
    func notRelativeDates() {
        let clock = TestClock(2026, 11, 23)
        let today = DayKey(year: 2026, month: 11, day: 23)
        for text in ["Buy a turtle Thursday", "Plan next week's menu", "Next weekend trip", "Trip fifth Monday of February",
                     "next thursday"] {
            #expect(RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: clock.calendar) == nil, "\(text)")
        }
        // Weeks from Sunday: next week is Nov 29 to Dec 5.
        #expect(RelativeDate.find(in: "Swim next week", today: today, firstWeekday: 1, calendar: clock.calendar)?.day
                == DayKey(year: 2026, month: 12, day: 5))
    }

    @Test("A task dated next Thursday, carrying over, stays in this week until then")
    func relativeDatePlaced() throws {
        let clock = TestClock(2099, 3, 2)   // a Monday
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        var parsed = ParsedTask(title: "test 2", mode: .carryOver)
        parsed.lastDay = DayKey(year: 2099, month: 3, day: 12)  // next Thursday
        let placed = try #require(store.placeParsedTask(parsed, categoryID: card.id))
        #expect(placed.weekStart == store.selectedWeek!.startDay, "in this week")
        let task = try #require(store.selectedWeek!.categories[0].tasks.first { $0.id == placed.id })
        #expect(task.mode == .carryOver && task.expiresOn == DayKey(year: 2099, month: 3, day: 12) && task.dayOfWeek == nil)
    }

    // MARK: Carry Over by default

    @Test("Smart Add: words that say no mode take the add row's default (Carry Over); words that say one keep it", arguments: [
        ("Call mom", false), ("Fix the gate", false), ("Read 50 pages", false),
        ("Fix the bike when I can", true), ("Gym every Monday", true), ("Call the bank on Friday", true),
        ("Run 3x per week", true), ("Groceries today", true), ("Water plants again", true),
        ("Pay rent monthly", true), ("Finish the report this week", true),
    ])
    func saysMode(text: String, says: Bool) {
        #expect(TaskTextHints.saysMode(text) == says)
    }

    @Test("The roll-up opens by itself once a week, and not without a last week")
    func rollUpOncePerWeek() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        #expect(store.takeRollUpForNewWeek() == nil, "no week before this one")
        let card = store.selectedWeek!.categories[0]
        _ = store.addTask(categoryID: card.id, title: "Call the plumber", mode: .oneTime)
        clock.now = clock.weeks(1, from: clock.now)
        store.navigateToDate(clock.now)
        #expect(store.takeRollUpForNewWeek() != nil)
        #expect(store.takeRollUpForNewWeek() == nil, "once")
        #expect(store.weekRollUp() != nil, "still there in the sheet")
    }
}
