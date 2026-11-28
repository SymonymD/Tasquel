//
//  ReviewRegressionLogicTests.swift
//  TasquelTests
//
//  The regression review of the 1.2 fixes (2026-11-27): what the fixes could have disturbed,
//  at the store's level. Days in 2099.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
private final class RegDay {
    let clock: TestClock
    let store: ChecklistStore

    init(_ year: Int, _ month: Int, _ day: Int) {
        clock = TestClock(year, month, day)
        let directory = FileManager.default.temporaryDirectory.appending(path: "ReviewRegression-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let defaults = UserDefaults(suiteName: "ReviewRegression-\(UUID().uuidString)")!
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar },
                               appVersion: "1.2")
    }

    func open(_ year: Int, _ month: Int, _ day: Int) {
        clock.now = clock.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
        store.navigateToDate(clock.now)
    }

    func look(_ year: Int, _ month: Int, _ day: Int) {
        store.navigateToDate(clock.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!)
    }

    var cardName: String { store.weeks.first!.categories[0].name }
    var card: Tasquel.Category { store.selectedWeek!.categories.first { $0.name == cardName }! }
    func task(_ title: String) -> ChecklistTask? { card.tasks.first { $0.title == title } }
    func tasks(_ title: String, inWeek start: DayKey) -> [ChecklistTask] {
        store.weeks.first { $0.startDay == start }?.categories.flatMap(\.tasks).filter { $0.title == title } ?? []
    }

    /// A Day goal of `target` a day, needing `days` days, in `mode`.
    func dayGoal(_ title: String, _ target: Double, days: Int, mode: TaskMode = .repeating, limit: Bool = false) throws -> UUID {
        let id = try #require(store.addTask(categoryID: card.id, title: title, mode: mode, type: .goal))
        store.setGoalTarget(categoryID: card.id, taskID: id, target: target)
        store.setGoalStep(categoryID: card.id, taskID: id, step: nil, days: days, period: .day, limit: limit)
        return id
    }

    func log(_ title: String, _ amount: Double, onWeekday weekday: Int? = nil) throws {
        let id = try #require(task(title)?.id)
        store.logGoal(categoryID: card.id, taskID: id, amount: amount, onWeekday: weekday)
    }
}

private func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }
private let sunday = 1, monday = 2, tuesday = 3, wednesday = 4, thursday = 5

@MainActor
struct ReviewRegressionGoalDoneStateTests {
    /// Weeks start Sunday; a repeating Day goal needing 2 days, met on Sunday and Thursday:
    /// done. Weeks then start Monday: Sunday's amount leaves this week, 1 of 2 days.
    @Test("After a week-start change takes a day away, a Day goal that's no longer met isn't still checked off")
    func dayGoalLosingADayIsNoLongerDone() throws {
        let d = RegDay(2099, 11, 22)                // Sunday; weeks start Sunday (Nov 22 – 28)
        d.store.setWeekStartsOnSunday(true)
        _ = try d.dayGoal("Stretch", 1, days: 2)
        try d.log("Stretch", 1)                     // Sun Nov 22
        d.open(2099, 11, 26)                        // Thursday
        try d.log("Stretch", 1)                     // Thu Nov 26
        let before = try #require(d.task("Stretch"))
        #expect(before.goalDaysMet == 2 && before.isCompleted, "met: 2 of 2 days, checked off")
        d.store.setWeekStartsOnSunday(false)        // Mon Nov 23 – Sun Nov 29
        let after = try #require(d.task("Stretch"))
        print("REVIEW: after switch daysMet=\(after.goalDaysMet)/\(after.goalDaysNeeded) goalIsComplete=\(after.goalIsComplete) isCompleted=\(after.isCompleted)")
        #expect(after.goalDaysMet == 1)
        #expect(after.isCompleted == after.goalIsComplete, "its check follows its days: \(after.goalDaysMet)/\(after.goalDaysNeeded) but isCompleted \(after.isCompleted)")
    }

    /// Weeks start Monday; last week's copy logged on Sunday Nov 22, this week's on
    /// Thursday: 1 of 2. Weeks then start Sunday: Nov 22's date is in this week now, but its
    /// amount stays with the copy it was logged in (the user's rule, 2026-11-27: amounts keep
    /// their dates, nothing moves between weeks), so this week is still 1 of 2, not checked off.
    @Test("After a week-start change brings a day in, a Day goal's check still follows its own days")
    func dayGoalGainingADayIsDone() throws {
        let d = RegDay(2099, 11, 16)                // Monday; weeks start Monday
        _ = try d.dayGoal("Stretch", 1, days: 2)
        d.open(2099, 11, 22)                        // Sunday, same week
        try d.log("Stretch", 1)                     // Sun Nov 22
        d.open(2099, 11, 26)                        // Thursday, next week
        try d.log("Stretch", 1)                     // Thu Nov 26
        #expect(try #require(d.task("Stretch")).isCompleted == false)
        d.store.setWeekStartsOnSunday(true)         // Sun Nov 22 – Sat Nov 28
        let after = try #require(d.task("Stretch"))
        print("REVIEW: after switch daysMet=\(after.goalDaysMet)/\(after.goalDaysNeeded) goalIsComplete=\(after.goalIsComplete) isCompleted=\(after.isCompleted)")
        #expect(after.goalDaysMet == 1, "last week's Sunday stays last week's")
        #expect(after.isCompleted == after.goalIsComplete, "its check follows its days")
    }

    /// Weeks start Monday; on Sunday Nov 29, a repeating Day goal met Mon–Wed (3 of 3). Weeks
    /// then start Sunday: Mon–Wed go to last week's copy; this week (Nov 29 – Dec 5) has none.
    /// Next week, Last Week covers Nov 29 – Dec 5: the goal wasn't met there.
    @Test("On a Sunday switch, the week the days left isn't counted as a goal met in next week's Last Week")
    func sundaySwitchGoalNotMetInLastWeek() throws {
        let d = RegDay(2099, 11, 16)                // Monday: last week's copy exists to receive
        _ = try d.dayGoal("Stretch", 1, days: 3)
        d.open(2099, 11, 23)                        // Monday
        try d.log("Stretch", 1)
        d.open(2099, 11, 24); try d.log("Stretch", 1)
        d.open(2099, 11, 25); try d.log("Stretch", 1)
        d.open(2099, 11, 29)                        // Sunday
        #expect(try #require(d.task("Stretch")).isCompleted)
        d.store.setWeekStartsOnSunday(true)         // this week: Sun Nov 29 – Sat Dec 5
        let now = try #require(d.task("Stretch"))
        print("REVIEW: sunday switch daysMet=\(now.goalDaysMet)/\(now.goalDaysNeeded) isCompleted=\(now.isCompleted)")
        #expect(now.isCompleted == now.goalIsComplete)
        d.open(2099, 12, 7)                         // Monday of the next week (Sun Dec 6 – Sat 12)
        let rollUp = try #require(d.store.weekRollUp())
        let summary = LastWeekSheet.summary(rollUp)
        print("REVIEW: next week's Last Week summary: \(summary)")
        #expect(!summary.contains("goal met"), "Nov 29 – Dec 5 had none of its days: \(summary)")
    }

    /// A carry-over Day goal (Add Task's default mode) met, then a day leaves with a
    /// week-start change: it isn't met any more, so it should carry over to next week.
    @Test("A carry-over Day goal no longer met after a week-start change still carries over")
    func carryOverDayGoalStillCarries() throws {
        let d = RegDay(2099, 11, 22)                // Sunday; weeks start Sunday
        d.store.setWeekStartsOnSunday(true)
        _ = try d.dayGoal("Practice", 1, days: 2, mode: .carryOver)
        try d.log("Practice", 1)                    // Sun Nov 22
        d.open(2099, 11, 26)
        try d.log("Practice", 1)                    // Thu Nov 26: met
        d.store.setWeekStartsOnSunday(false)        // Mon Nov 23 – Sun Nov 29: 1 of 2
        let after = try #require(d.task("Practice"))
        print("REVIEW: carry-over after switch daysMet=\(after.goalDaysMet)/\(after.goalDaysNeeded) isCompleted=\(after.isCompleted)")
        let next = d.store.previewWeek(for: d.clock.calendar.date(from: DateComponents(year: 2099, month: 12, day: 2, hour: 12))!)
        let copies = next.categories.flatMap(\.tasks).filter { $0.title == "Practice" }
        print("REVIEW: next week's Practice copies: \(copies.count)")
        #expect(copies.count == 1, "not met: it carries over")
    }
}

@MainActor
struct ReviewRegressionSummaryTests {
    /// A Day limit kept under on three days, never over, needing all seven: not kept, not over.
    @Test("A Day limit kept on some days, never over, still shows in Last Week's summary (never \"0 done\" after effort)")
    func partlyKeptDayLimitIsInTheSummary() throws {
        let d = RegDay(2099, 11, 23)                // Monday
        _ = try d.dayGoal("Screen time", 120, days: 7, limit: true)
        try d.log("Screen time", 60)                // Mon
        d.open(2099, 11, 24); try d.log("Screen time", 30)
        d.open(2099, 11, 25); try d.log("Screen time", 90)
        d.open(2099, 11, 30)                        // next Monday
        let rollUp = try #require(d.store.weekRollUp())
        let summary = LastWeekSheet.summary(rollUp)
        print("REVIEW: partly kept limit summary: \(summary)")
        #expect(summary != "0 done", "three days kept under read as nothing: \(summary)")
    }

    @Test("Last Week's summary with a limit kept, a limit over, a goal met, a goal partway and a task done")
    func mixedSummary() throws {
        let d = RegDay(2099, 11, 23)                // Monday
        let card = d.card.id
        let admin = try #require(d.store.addTask(categoryID: card, title: "Admin", mode: .repeating, type: .goal))
        d.store.setGoalTarget(categoryID: card, taskID: admin, target: 240, kind: .time)
        d.store.setGoalStep(categoryID: card, taskID: admin, step: nil, limit: true)
        try d.log("Admin", 60)                      // kept
        let snacks = try #require(d.store.addTask(categoryID: card, title: "Snacks", mode: .repeating, type: .goal))
        d.store.setGoalTarget(categoryID: card, taskID: snacks, target: 3)
        d.store.setGoalStep(categoryID: card, taskID: snacks, step: nil, limit: true)
        try d.log("Snacks", 5)                      // over
        let run = try #require(d.store.addTask(categoryID: card, title: "Run", mode: .repeating, type: .goal))
        d.store.setGoalTarget(categoryID: card, taskID: run, target: 10)
        try d.log("Run", 10)                        // met
        let read = try #require(d.store.addTask(categoryID: card, title: "Read", mode: .repeating, type: .goal))
        d.store.setGoalTarget(categoryID: card, taskID: read, target: 10)
        try d.log("Read", 4)                        // partway
        let mail = try #require(d.store.addTask(categoryID: card, title: "Mail the form", mode: .oneTime))
        d.store.toggleTask(categoryID: card, taskID: mail)
        d.open(2099, 11, 30)
        let summary = LastWeekSheet.summary(try #require(d.store.weekRollUp()))
        print("REVIEW: mixed summary: \(summary)")
        #expect(summary.contains("1 goal met"))
        #expect(summary.contains("1 goal partway"))
        #expect(summary.contains("1 limit kept"))
        #expect(summary.contains("1 limit over"))
        #expect(summary.contains("1 done"))
    }
}

@MainActor
struct ReviewRegressionCarryOverDayTests {
    /// Weeks start Monday; on Thursday a carry-over task for Sunday (Nov 29) and one for
    /// Wednesday (gone by: next week, Dec 2), and a pinned one for Saturday. Weeks start
    /// Sunday, then Monday again: each task once, in the week holding its day, and back.
    @Test("Carry-over tasks with days: counted in each week across Monday → Sunday → Monday midweek")
    func carryOverDaysRoundTrip() throws {
        let d = RegDay(2099, 11, 26)                // Thursday; weeks start Monday (Nov 23 – 29)
        let card = d.card.id
        let mom = try #require(d.store.addTask(categoryID: card, title: "Call mom", mode: .carryOver))
        d.store.setTaskDay(categoryID: card, taskID: mom, day: sunday)
        let sat = try #require(d.store.addTask(categoryID: card, title: "Market", mode: .carryOver))
        d.store.setTaskDay(categoryID: card, taskID: sat, day: 7)
        d.store.setTaskPinned(categoryID: card, taskID: sat, pinned: true)
        var gym = ParsedTask(title: "Gym class", mode: .carryOver)
        gym.day = wednesday
        _ = try #require(d.store.addParsedTask(gym, categoryID: card))
        func counts(_ label: String) -> String {
            let weeks = [day(2099, 11, 22), day(2099, 11, 23), day(2099, 11, 29), day(2099, 11, 30), day(2099, 12, 6), day(2099, 12, 7)]
            return ["Call mom", "Market", "Gym class"].map { title in
                "\(title): " + weeks.map { "\($0.month)/\($0.day)=\(d.tasks(title, inWeek: $0).count)" }.joined(separator: " ")
            }.joined(separator: " | ")
        }
        print("REVIEW: before: \(counts("before"))")
        #expect(d.tasks("Call mom", inWeek: day(2099, 11, 23)).count == 1)
        #expect(d.tasks("Gym class", inWeek: day(2099, 11, 30)).count == 1, "Wednesday had gone by: next week")
        d.store.setWeekStartsOnSunday(true)         // Sun Nov 22 – Sat 28
        print("REVIEW: weeks from Sunday: \(counts("sunday"))")
        // Sunday Nov 29 is next week now. Next week was saved (Gym class went there), with
        // Call mom's untouched carried copy, so the task itself isn't moved: it stays here, on
        // this week's Sunday, Nov 22, gone by.
        let stayed = d.tasks("Call mom", inWeek: day(2099, 11, 22)).first
        let late = stayed?.isLate(inWeekStarting: day(2099, 11, 22), firstWeekday: d.store.firstWeekday, today: day(2099, 11, 26)) ?? false
        print("REVIEW: Call mom left in Nov 22 week: \(stayed != nil), late: \(late)")
        #expect(!late, "a task for Sunday Nov 29, still ahead, isn't shown late on Sunday Nov 22")
        #expect(d.tasks("Call mom", inWeek: day(2099, 11, 29)).count == 1)
        #expect(d.tasks("Market", inWeek: day(2099, 11, 22)).count == 1, "Saturday Nov 28 stays")
        #expect(d.tasks("Market", inWeek: day(2099, 11, 22)).first?.isPinned == true, "unmoved, still pinned")
        #expect(d.tasks("Gym class", inWeek: day(2099, 11, 29)).count == 1, "Wed Dec 2 is in the week of Nov 29")
        d.store.setWeekStartsOnSunday(false)        // Mon Nov 23 – Sun 29
        print("REVIEW: back to Monday: \(counts("monday"))")
        #expect(d.tasks("Call mom", inWeek: day(2099, 11, 23)).count == 1, "back on Sunday Nov 29, this week")
        #expect(d.tasks("Call mom", inWeek: day(2099, 11, 30)).count == 1, "next week: its carried copy, as before")
        #expect(d.tasks("Gym class", inWeek: day(2099, 11, 30)).count == 1)
        #expect(d.tasks("Gym class", inWeek: day(2099, 11, 23)).isEmpty)
    }
}
