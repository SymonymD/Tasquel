//
//  AppleReview12FixTests.swift
//  TasquelTests
//
//  The pre-ship review of 1.2 (2026-11-26, `reviews/applereview-2026-11-26/`): the findings the
//  user chose to fix, 1–8, 10, 13 and 22, each as the review met it, and what each fix must not
//  change. Findings 1, 6 and 22 are one change (the week-start switch). The days are in 2099,
//  so nothing here is near a real today.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
private final class ReviewDay {
    let clock: TestClock
    let store: ChecklistStore
    let defaults: UserDefaults
    let directory: URL

    init(_ year: Int, _ month: Int, _ day: Int, appVersion: String = "1.2") {
        clock = TestClock(year, month, day)
        directory = FileManager.default.temporaryDirectory.appending(path: "AppleReview12FixTests-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defaults = UserDefaults(suiteName: "AppleReview12FixTests-\(UUID().uuidString)")!
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar },
                               appVersion: appVersion)
    }

    /// The app opened at noon that day: this week on screen.
    func open(_ year: Int, _ month: Int, _ day: Int) {
        clock.now = clock.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
        store.navigateToDate(clock.now)
    }

    /// Another week on screen, the clock where it is.
    func look(_ year: Int, _ month: Int, _ day: Int) {
        store.navigateToDate(clock.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!)
    }

    var cardName: String { store.weeks.first!.categories[0].name }
    var card: Tasquel.Category { store.selectedWeek!.categories.first { $0.name == cardName }! }

    func task(_ title: String) -> ChecklistTask? { card.tasks.first { $0.title == title } }

    /// The tasks named `title` in the saved week starting `start`.
    func tasks(_ title: String, inWeek start: DayKey) -> [ChecklistTask] {
        store.weeks.first { $0.startDay == start }?.categories.flatMap(\.tasks).filter { $0.title == title } ?? []
    }

    /// A repeating Day goal: `target` a day, on every day.
    func dayGoal(_ title: String, _ target: Double, limit: Bool = false, kind: GoalUnitKind = .quantity) throws -> UUID {
        let id = try #require(store.addTask(categoryID: card.id, title: title, mode: .repeating, type: .goal))
        store.setGoalTarget(categoryID: card.id, taskID: id, target: target, kind: kind)
        store.setGoalStep(categoryID: card.id, taskID: id, step: nil, days: 7, period: .day, limit: limit)
        return id
    }

    /// Logs on today (in the current week) the goal named `title`.
    func log(_ title: String, _ amount: Double) throws {
        let id = try #require(task(title)?.id)
        store.logGoal(categoryID: card.id, taskID: id, amount: amount)
    }
}

private func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }

private let sunday = 1, monday = 2, wednesday = 4, thursday = 5

// MARK: - 1: a week-start change keeps a goal's amounts on their dates

/// The user's rule (2026-11-27): amounts keep their dates. One whose date leaves its task's
/// week is kept off the week, in the total; switching back puts it on its day again. Nothing
/// moves between weeks.
@MainActor
struct WeekStartKeepsGoalDaysTests {
    @Test("Sunday → Monday midweek: Sunday's glass isn't on the coming Sunday; switching back puts it on its Sunday again")
    func sundayToMondayAndBack() throws {
        let d = ReviewDay(2099, 11, 15)            // Sunday; weeks start Sunday
        d.store.setWeekStartsOnSunday(true)
        _ = try d.dayGoal("Water", 8)
        try d.log("Water", 1)                       // Sun Nov 15
        d.open(2099, 11, 22)                        // Sunday, the next week: its repeating copy
        try d.log("Water", 1)                       // Sun Nov 22
        d.open(2099, 11, 26)                        // Thursday
        try d.log("Water", 2)                       // Thu Nov 26
        d.store.setWeekStartsOnSunday(false)
        // This week is now Mon Nov 23 – Sun Nov 29: its Sunday hasn't come.
        var water = try #require(d.task("Water"))
        #expect(water.goalProgress(onWeekday: sunday) == 0, "the coming Sunday, Nov 29, has nothing logged")
        #expect(water.goalProgress(onWeekday: thursday) == 2, "Thursday's stay")
        #expect(water.goalProgress == 3, "Nov 22's glass still counts in its week's total")
        #expect(water.goalOffWeekProgress == ["2099-11-22": 1], "kept by its date")
        var before = try #require(d.tasks("Water", inWeek: day(2099, 11, 16)).first)
        #expect(before.goalProgress(onWeekday: sunday) == 0, "Nov 22 isn't moved into last week's copy")
        d.store.setWeekStartsOnSunday(true)
        water = try #require(d.tasks("Water", inWeek: day(2099, 11, 22)).first)
        #expect(water.goalProgress(onWeekday: sunday) == 1, "back on Sunday Nov 22")
        #expect(water.goalProgress(onWeekday: thursday) == 2)
        #expect(water.goalOffWeekProgress == nil)
        before = try #require(d.tasks("Water", inWeek: day(2099, 11, 15)).first)
        #expect(before.goalProgress(onWeekday: sunday) == 1, "and Nov 15's on Sunday Nov 15")
    }

    @Test("Monday → Sunday midweek: last week's Sunday glass stays last week's, off its days, and comes back on a switch back")
    func mondayToSundayMidweek() throws {
        let d = ReviewDay(2099, 11, 16)             // Monday; weeks start Monday
        _ = try d.dayGoal("Water", 8)
        d.open(2099, 11, 22)                        // Sunday, the same week
        try d.log("Water", 1)                       // Sun Nov 22
        d.open(2099, 11, 26)                        // Thursday, the next week
        try d.log("Water", 2)
        d.store.setWeekStartsOnSunday(true)
        // This week is now Sun Nov 22 – Sat Nov 28; last week Sun Nov 15 – Sat Nov 21.
        let water = try #require(d.task("Water"))
        #expect(water.goalProgress(onWeekday: thursday) == 2)
        #expect(water.goalProgress == 2, "nothing moved into this week")
        var before = try #require(d.tasks("Water", inWeek: day(2099, 11, 15)).first)
        #expect(before.goalProgress(onWeekday: sunday) == 0, "Sunday Nov 15 had nothing")
        #expect(before.goalOffWeekProgress == ["2099-11-22": 1])
        d.store.setWeekStartsOnSunday(false)
        before = try #require(d.tasks("Water", inWeek: day(2099, 11, 16)).first)
        #expect(before.goalProgress(onWeekday: sunday) == 1, "back on Sunday Nov 22")
    }

    @Test("Monday → Sunday on a Sunday and back: no day ahead done meanwhile, and every day back as it was")
    func mondayToSundayOnSundayAndBack() throws {
        let d = ReviewDay(2099, 11, 23)             // Monday; weeks start Monday; the goal's first week
        _ = try d.dayGoal("Water", 1)
        try d.log("Water", 1)                       // Mon Nov 23
        d.open(2099, 11, 25)
        try d.log("Water", 1)                       // Wed Nov 25
        d.open(2099, 11, 29)                        // Sunday
        try d.log("Water", 1)                       // Sun Nov 29
        d.store.setWeekStartsOnSunday(true)
        // This week is now Sun Nov 29 – Sat Dec 5: only today has anything.
        var water = try #require(d.task("Water"))
        #expect(water.goalProgress(onWeekday: sunday) == 1)
        #expect(water.goalProgress(onWeekday: monday) == 0, "Monday Nov 30 is still to come")
        #expect(water.goalProgress(onWeekday: wednesday) == 0, "so is Wednesday Dec 2")
        #expect(water.goalDaysMet == 1, "one day done, not three")
        d.store.setWeekStartsOnSunday(false)
        water = try #require(d.task("Water"))
        #expect(water.goalProgress(onWeekday: monday) == 1, "Monday Nov 23 done again")
        #expect(water.goalProgress(onWeekday: wednesday) == 1)
        #expect(water.goalDaysMet == 3)
        #expect(water.goalOffWeekProgress == nil)
    }

    @Test("A Week goal's total stays its week's after a week-start change; only its days move off")
    func weekGoalKeepsItsTotal() throws {
        let d = ReviewDay(2099, 11, 22)             // Sunday; weeks start Sunday
        d.store.setWeekStartsOnSunday(true)
        let id = try #require(d.store.addTask(categoryID: d.card.id, title: "Run", mode: .repeating, type: .goal))
        d.store.setGoalTarget(categoryID: d.card.id, taskID: id, target: 20)
        try d.log("Run", 5)                         // Sun Nov 22
        d.open(2099, 11, 26)
        try d.log("Run", 4)                         // Thu Nov 26
        d.store.setWeekStartsOnSunday(false)
        let run = try #require(d.task("Run"))
        #expect(run.goalProgress == 9, "the week's total is kept: 9 of 20 km")
        #expect(run.goalProgress(onWeekday: sunday) == 0, "not on the coming Sunday")
    }

    @Test("A Day goal met before a switch isn't checked off once its days no longer meet it, and is again after switching back")
    func doneStateFollowsItsDays() throws {
        let d = ReviewDay(2099, 11, 22)             // Sunday; weeks start Sunday
        d.store.setWeekStartsOnSunday(true)
        let id = try #require(d.store.addTask(categoryID: d.card.id, title: "Stretch", mode: .carryOver, type: .goal))
        d.store.setGoalTarget(categoryID: d.card.id, taskID: id, target: 1)
        d.store.setGoalStep(categoryID: d.card.id, taskID: id, step: nil, days: 2, period: .day)
        try d.log("Stretch", 1)                     // Sun Nov 22
        d.open(2099, 11, 26)
        try d.log("Stretch", 1)                     // Thu Nov 26
        #expect(d.task("Stretch")?.isCompleted == true, "2 of 2 days")
        d.store.setWeekStartsOnSunday(false)
        let stretch = try #require(d.task("Stretch"))
        #expect(stretch.goalDaysMet == 1)
        #expect(!stretch.isCompleted, "1 of 2 days: not checked off")
        #expect(d.card.completedCount == 0, "the card doesn't count it done")
        d.store.setWeekStartsOnSunday(true)
        #expect(d.task("Stretch")?.isCompleted == true, "2 of 2 again")
    }

    /// − on a Day goal takes back only its own day's amount (the user, on the phone,
    /// 2026-11-28: past a day's zero it emptied another day); a smaller total typed in its
    /// settings takes from what's off the week too.
    @Test("A switch back never brings more than the total holds")
    func takeBackKeepsOffWeekWithinTotal() throws {
        let d = ReviewDay(2099, 11, 22)             // Sunday; weeks start Sunday
        d.store.setWeekStartsOnSunday(true)
        let id = try d.dayGoal("Water", 8)
        try d.log("Water", 1)                       // Sun Nov 22
        d.open(2099, 11, 26)
        try d.log("Water", 2)                       // Thu Nov 26
        d.store.setWeekStartsOnSunday(false)
        try d.log("Water", -3)                      // today's two only: Sunday's is another day's
        var water = try #require(d.task("Water"))
        #expect(water.goalProgress == 1)
        #expect(water.goalOffWeekProgress?.values.reduce(0, +) == 1, "Sunday's glass, kept on its date")
        d.store.updateGoalProgress(categoryID: d.card.id, taskID: id, progress: 0)
        water = try #require(d.task("Water"))
        #expect((water.goalProgress ?? 0) == 0)
        #expect(water.goalOffWeekProgress == nil)
        d.store.setWeekStartsOnSunday(true)
        #expect(d.task("Water")?.goalProgress(onWeekday: sunday) == 0, "nothing comes back")
    }

    @Test("A later week's copy starts without the amounts kept off its source's week")
    func copiesStartWithout() throws {
        let d = ReviewDay(2099, 11, 22)
        d.store.setWeekStartsOnSunday(true)
        _ = try d.dayGoal("Water", 8)
        try d.log("Water", 1)
        d.open(2099, 11, 26)
        d.store.setWeekStartsOnSunday(false)
        #expect(d.task("Water")?.goalOffWeekProgress != nil)
        d.look(2099, 12, 3)
        let next = try #require(d.task("Water"))
        #expect(next.goalOffWeekProgress == nil && (next.goalProgress ?? 0) == 0)
    }
}

// MARK: - 6: Last Week opens by itself once a week, also across a week-start change

@MainActor
struct WeekStartKeepsRollUpWeekTests {
    /// Last week has something to say (a one-time task left behind), and this week's
    /// roll-up has already opened by itself.
    private func rollUpTaken(sundayStart: Bool = false) throws -> ReviewDay {
        let d = ReviewDay(2099, 11, 19)             // Thursday
        if sundayStart { d.store.setWeekStartsOnSunday(true) }
        _ = try #require(d.store.addTask(categoryID: d.card.id, title: "Call the plumber", mode: .oneTime))
        d.open(2099, 11, 26)
        #expect(d.store.takeRollUpForNewWeek() != nil, "the first open in the new week")
        #expect(d.store.takeRollUpForNewWeek() == nil, "once")
        return d
    }

    @Test("Weeks switched to start on Sunday midweek: Last Week doesn't open by itself again that week")
    func noSecondRollUpAfterSwitchToSunday() throws {
        let d = try rollUpTaken()
        d.store.setWeekStartsOnSunday(true)
        #expect(d.store.takeRollUpForNewWeek() == nil)
    }

    @Test("Weeks switched to start on Monday midweek: Last Week doesn't open by itself again that week")
    func noSecondRollUpAfterSwitchToMonday() throws {
        let d = try rollUpTaken(sundayStart: true)
        d.store.setWeekStartsOnSunday(false)
        #expect(d.store.takeRollUpForNewWeek() == nil)
    }

    @Test("After the switch, Last Week still covers the week it covered, and opens by itself next week")
    func rollUpStillCoversItsWeek() throws {
        let d = try rollUpTaken()
        d.store.setWeekStartsOnSunday(true)
        let rollUp = try #require(d.store.weekRollUp())
        #expect(rollUp.weekStart == day(2099, 11, 15), "the week before this one, as weeks start now")
        #expect(!rollUp.coversWeeks, "one week, not \"since\"")
        _ = try #require(d.store.addTask(categoryID: d.card.id, title: "Return library books", mode: .oneTime))
        d.open(2099, 12, 3)
        #expect(d.store.takeRollUpForNewWeek() != nil, "a new week")
    }

    @Test("Flying west across Monday midnight and back doesn't reopen Last Week (an earlier week there)")
    func noRollUpAfterFlyingWestAndBack() throws {
        let d = ReviewDay(2099, 11, 25)             // Wednesday
        _ = try #require(d.store.addTask(categoryID: d.card.id, title: "Call the plumber", mode: .oneTime))
        d.clock.now = d.clock.calendar.date(from: DateComponents(year: 2099, month: 11, day: 30, hour: 1))!  // 1 AM Monday
        d.store.navigateToDate(d.clock.now)
        #expect(d.store.takeRollUpForNewWeek() != nil, "the first open in the new week")
        d.clock.calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!  // 10 PM Sunday there
        d.store.navigateToDate(d.clock.now)
        #expect(d.store.takeRollUpForNewWeek() == nil, "an earlier week than the one it last opened in")
        d.clock.calendar.timeZone = TimeZone(identifier: "America/New_York")!
        d.clock.now = d.clock.calendar.date(from: DateComponents(year: 2099, month: 11, day: 30, hour: 9))!
        d.store.navigateToDate(d.clock.now)
        #expect(d.store.takeRollUpForNewWeek() == nil, "already opened by itself this week")
    }
}

// MARK: - 22: a carry-over task keeps its day's date across a week-start change

@MainActor
struct WeekStartKeepsCarryOverDatesTests {
    @Test("On a Sunday, a new carry-over task for Thursday goes into next week; weeks from Sunday bring it into this week",
          .disabled("A day is a date off Repeating since 2026-12-13 (JB's try-out): a carry-over task for a gone-by day stays here, dated next week"))
    func carryOverDayTaskComesIntoTheWeekHoldingItsDate() throws {
        let d = ReviewDay(2099, 11, 15)             // Sunday; weeks start Monday (Nov 9 – 15)
        var gym = ParsedTask(title: "Gym class", mode: .carryOver)
        gym.day = thursday
        _ = try #require(d.store.addParsedTask(gym, categoryID: d.card.id))
        #expect(d.tasks("Gym class", inWeek: day(2099, 11, 16)).count == 1, "Thursday had gone by: next week, Thu Nov 19")
        d.store.setWeekStartsOnSunday(true)
        // This week is Sun Nov 15 – Sat Nov 21 now, and holds Thursday Nov 19.
        d.look(2099, 11, 15)
        let here = try #require(d.task("Gym class"), "in this week now")
        #expect(here.carriedFrom == nil, "the task itself, not a copy")
        #expect(!here.isLate(inWeekStarting: day(2099, 11, 15), firstWeekday: d.store.firstWeekday, today: day(2099, 11, 15)))
        let next = d.tasks("Gym class", inWeek: day(2099, 11, 22))
        #expect(next.allSatisfy { $0.carriedFrom == here.id }, "next week has at most its carried copy")
    }

    @Test("A carry-over task with a day and its untouched copy in a saved later week stay one each",
          .disabled("A day is a date off Repeating since 2026-12-13 (JB's try-out): a carry-over day is a deadline, not in weeks past its date until overdue"))
    func carryOverCopiesStayPut() throws {
        let d = ReviewDay(2099, 11, 26)             // Thursday; weeks start Sunday (Nov 22 – 28)
        d.store.setWeekStartsOnSunday(true)
        let id = try #require(d.store.addTask(categoryID: d.card.id, title: "Call mom", mode: .carryOver))
        d.store.setTaskDay(categoryID: d.card.id, taskID: id, day: sunday)
        d.look(2099, 11, 29)                        // next week, saved by an edit there
        _ = try #require(d.store.addTask(categoryID: d.card.id, title: "Rake leaves", mode: .oneTime))
        #expect(d.tasks("Call mom", inWeek: day(2099, 11, 29)).count == 1, "its copy")
        d.store.setWeekStartsOnSunday(false)
        #expect(d.tasks("Call mom", inWeek: day(2099, 11, 23)).count == 1, "this week: one")
        #expect(d.tasks("Call mom", inWeek: day(2099, 11, 30)).count == 1, "next week: its copy, still one: \(d.tasks("Call mom", inWeek: day(2099, 11, 30)).map { ($0.expiresOn, $0.carriedFrom == id) })")
    }

    @Test("A one-time task still keeps its date as before")
    func oneTimeStillMoves() throws {
        let d = ReviewDay(2099, 11, 15)             // Sunday; weeks start Monday
        var gym = ParsedTask(title: "Gym class", mode: .oneTime)
        gym.day = thursday
        _ = try #require(d.store.addParsedTask(gym, categoryID: d.card.id))
        d.store.setWeekStartsOnSunday(true)
        #expect(d.tasks("Gym class", inWeek: day(2099, 11, 15)).count == 1)
        #expect(d.tasks("Gym class", inWeek: day(2099, 11, 22)).isEmpty, "one-time: nothing carried")
    }
}

// MARK: - 2: a Day limit's dots tell VoiceOver what the screen shows

@MainActor
struct DayLimitDotValueTests {
    private func limit(_ logged: [Int: Double]) -> ChecklistTask {
        var task = ChecklistTask(title: "Calories", mode: .repeating)
        task.taskType = .goal
        task.goalTarget = 2_300
        task.goalPeriod = .day
        task.goalLimit = true
        for (weekday, amount) in logged { task.logGoal(amount, onWeekday: weekday) }
        return task
    }

    @Test("Today under the most: what's left, not \"done\"")
    func todayUnderSaysLeft() {
        let value = TaskRowCard.goalDotValue(limit([thursday: 750]), weekday: thursday, isToday: true, isLater: false)
        #expect(!value.contains("done"), "\(value)")
        #expect(value.contains("1,550 left"), "\(value)")
        #expect(value.hasPrefix("today"))
    }

    @Test("Over the most: \"over by\", today or a day gone by")
    func overSaysOver() {
        let task = limit([thursday: 3_750, monday: 2_500])
        #expect(TaskRowCard.goalDotValue(task, weekday: thursday, isToday: true, isLater: false).contains("over by 1,450"))
        #expect(TaskRowCard.goalDotValue(task, weekday: monday, isToday: false, isLater: false).contains("over by 200"))
    }

    @Test("A day gone by kept under says so; one with nothing, \"nothing logged\"; a later one, \"not yet\"")
    func goneByAndLater() {
        let task = limit([monday: 1_800])
        #expect(TaskRowCard.goalDotValue(task, weekday: monday, isToday: false, isLater: false).hasPrefix("kept under"))
        #expect(TaskRowCard.goalDotValue(task, weekday: 3, isToday: false, isLater: false) == "nothing logged")
        #expect(TaskRowCard.goalDotValue(task, weekday: 6, isToday: false, isLater: true) == "not yet")
    }

    @Test("A Day goal to reach still says \"done\", \"5 of 8\", \"not done\"")
    func goalToReachUnchanged() {
        var task = limit([:])
        task.goalLimit = nil
        task.goalTarget = 8
        task.logGoal(8, onWeekday: monday)
        task.logGoal(5, onWeekday: thursday)
        #expect(TaskRowCard.goalDotValue(task, weekday: monday, isToday: false, isLater: false) == "done")
        #expect(TaskRowCard.goalDotValue(task, weekday: thursday, isToday: true, isLater: false) == "today, 5 of 8")
        #expect(TaskRowCard.goalDotValue(task, weekday: 3, isToday: false, isLater: false) == "not done")
    }
}

// MARK: - 7: Last Week's summary counts limits as limits

@MainActor
struct LastWeekSummaryLimitTests {
    @Test("A Day limit gone over isn't a goal \"partway\", and its days aren't \"days hit\"")
    func limitOverIsALimitOver() throws {
        let d = ReviewDay(2099, 11, 23)             // Monday
        _ = try d.dayGoal("Screen time", 120, limit: true, kind: .time)
        try d.log("Screen time", 150)
        d.open(2099, 11, 30)
        let rollUp = try #require(d.store.weekRollUp())
        let summary = LastWeekSheet.summary(rollUp)
        #expect(!summary.contains("partway"), "\(summary)")
        #expect(!summary.contains("days hit"), "\(summary)")
        #expect(summary.contains("1 limit over"), "\(summary)")
    }

    @Test("A limit kept is a limit kept, not a goal met; goals still count as before")
    func limitKeptAndGoals() throws {
        let d = ReviewDay(2099, 11, 23)
        let admin = try #require(d.store.addTask(categoryID: d.card.id, title: "Admin", mode: .repeating, type: .goal))
        d.store.setGoalTarget(categoryID: d.card.id, taskID: admin, target: 240, kind: .time)
        d.store.setGoalStep(categoryID: d.card.id, taskID: admin, step: nil, limit: true)
        try d.log("Admin", 60)
        _ = try d.dayGoal("Water", 8)
        try d.log("Water", 3)
        d.open(2099, 11, 30)
        let summary = LastWeekSheet.summary(try #require(d.store.weekRollUp()))
        #expect(summary.contains("1 limit kept"), "\(summary)")
        #expect(!summary.contains("goal met"), "\(summary)")
        #expect(summary.contains("1 goal partway"), "\(summary)")
        #expect(summary.contains("0 of 7 days hit"), "\(summary)")
    }

    @Test("A Day limit kept on some days, never over, is in the summary, not \"0 done\"")
    func limitKeptOnSomeDays() throws {
        let d = ReviewDay(2099, 11, 23)             // Monday
        _ = try d.dayGoal("Screen time", 120, limit: true, kind: .time)
        try d.log("Screen time", 60)
        d.open(2099, 11, 30)
        let summary = LastWeekSheet.summary(try #require(d.store.weekRollUp()))
        #expect(summary == "1 limit kept on 1 of 7 days", "\(summary)")
    }
}

// MARK: - 10: a date that repeats is due, not expiring

@MainActor
struct RepeatingDateReminderTests {
    @Test("A monthly bill's reminder says it's due tomorrow; a One-Time date still expires")
    func monthlyBillIsDue() throws {
        let d = ReviewDay(2099, 11, 26)
        let rent = try #require(d.store.addTask(categoryID: d.card.id, title: "Rent", mode: .carryOver))
        d.store.setTaskDate(categoryID: d.card.id, taskID: rent, lastDay: day(2099, 11, 28), repeats: .monthly)
        // (A Carry Over task's date is a deadline, "due", since 2026-12-08: `DeadlinesStayTests`.)
        let gifts = try #require(d.store.addTask(categoryID: d.card.id, title: "Gifts", mode: .oneTime))
        d.store.setTaskDate(categoryID: d.card.id, taskID: gifts, lastDay: day(2099, 11, 28))
        let reminders = d.store.expiryReminders
        let rentReminder = try #require(reminders.first { $0.title.hasPrefix("Rent") })
        #expect(rentReminder.title == "Rent is due tomorrow")
        #expect(!rentReminder.body.contains("last day"), "\(rentReminder.body)")
        #expect(reminders.first { $0.title.hasPrefix("Gifts") }?.title == "Gifts is tomorrow")
    }
}

// MARK: - 4 and 5: an update from 1.1.1 changes nothing on screen

@MainActor
struct UpdateFrom111Tests {
    /// Tasks as 1.1.1 saved them (the update reviewer's, from its checklist.json: set up in its
    /// goal editor with Days 5 and Step on Auto, shown as "Target ÷ 5 days = 60 a step").
    static let read111 = #"{"taskType": "goal", "goalDays": 5, "id": "750FE6DC-D1CD-41B3-87AE-2673975EE99B", "isUserEdited": false, "expiresWithWeek": false, "goalProgress": 180, "goalUnitKind": "custom", "goalUnit": "pages", "isCompleted": false, "title": "Read", "goalTarget": 300, "isListFolded": false, "hasOwnTitle": false, "mode": "carryOver", "subtasks": [], "isPinned": false}"#
    static let piano111 = #"{"taskType": "goal", "goalDays": 5, "id": "90EC4408-6438-477F-8DBA-0DCBA41BD0DC", "isUserEdited": false, "expiresWithWeek": false, "goalProgress": 0, "goalUnitKind": "time", "isCompleted": false, "title": "Practice piano", "goalTarget": 300, "isListFolded": false, "hasOwnTitle": false, "mode": "repeating", "subtasks": [], "isPinned": false}"#

    private func decode(_ json: String) throws -> ChecklistTask {
        try JSONDecoder().decode(ChecklistTask.self, from: Data(json.utf8))
    }

    @Test("A 1.1.1 Week goal with Days 5 and Step on Auto keeps its step (300 pages: 60; 5 hours: 1h), as a typed Step")
    func daysFiveGoalKeepsItsStep() throws {
        let read = try decode(Self.read111)
        #expect(read.goalStepOrAutomatic == 60)
        #expect(read.goalStep == 60, "typed, since Days is gone from a Week goal")
        #expect(read.goalDays == nil)
        #expect(read.goalTarget == 300 && read.goalProgress == 180, "target and progress kept")
        #expect(try decode(Self.piano111).goalStepOrAutomatic == 60)
    }

    @Test("A Week goal with a typed step, and a Day goal's days, are read as saved")
    func otherGoalsUnchanged() throws {
        var typed = try decode(Self.read111)
        typed.goalStep = 25
        let again = try JSONDecoder().decode(ChecklistTask.self, from: JSONEncoder().encode(typed))
        #expect(again.goalStep == 25)
        var dayGoal = try decode(Self.read111)
        dayGoal.goalPeriod = .day
        dayGoal.goalDays = 5
        dayGoal.goalStep = nil
        let read = try JSONDecoder().decode(ChecklistTask.self, from: JSONEncoder().encode(dayGoal))
        #expect(read.goalDays == 5 && read.goalStep == nil, "a Day goal's days are its own")
    }

    /// 1.1.1 showed a card's tasks with a day first, in the week's order of days.
    @Test("An updated card shows its tasks in the order 1.1.1 showed them; later launches keep the saved order")
    func cardKeepsItsShownOrder() throws {
        let d = ReviewDay(2099, 11, 26, appVersion: "1.1.1")
        for title in ["Fix faucet", "Packing list", "Water plants", "Trash out"] {
            _ = d.store.addTask(categoryID: d.card.id, title: title, mode: .carryOver)
        }
        let tasks = d.card.tasks
        d.store.setTaskDay(categoryID: d.card.id, taskID: tasks[2].id, day: 7)
        d.store.setTaskDay(categoryID: d.card.id, taskID: tasks[3].id, day: 5)
        let clock = d.clock
        var store = ChecklistStore(directory: d.directory, defaults: d.defaults, now: { clock.now }, calendar: { clock.calendar },
                                   appVersion: "1.2")
        func shown() -> [String] { store.selectedWeek!.categories[0].orderedTasks(firstWeekday: store.firstWeekday).map(\.title) }
        #expect(shown() == ["Trash out", "Water plants", "Fix faucet", "Packing list"], "as 1.1.1 showed it")
        // In 1.2 a day moves nothing: one given now stays where it is, launch after launch.
        let faucet = try #require(store.selectedWeek!.categories[0].tasks.first { $0.title == "Fix faucet" })
        store.setTaskDay(categoryID: store.selectedWeek!.categories[0].id, taskID: faucet.id, day: 2)
        store = ChecklistStore(directory: d.directory, defaults: d.defaults, now: { clock.now }, calendar: { clock.calendar },
                               appVersion: "1.2")
        #expect(shown() == ["Trash out", "Water plants", "Fix faucet", "Packing list"], "not sorted again")
    }

    @Test("A new install's tasks keep the order they were added in")
    func newInstallUnsorted() throws {
        let d = ReviewDay(2099, 11, 26)
        for title in ["Fix faucet", "Trash out"] { _ = d.store.addTask(categoryID: d.card.id, title: title, mode: .carryOver) }
        let trash = try #require(d.task("Trash out"))
        d.store.setTaskDay(categoryID: d.card.id, taskID: trash.id, day: 5)
        let clock = d.clock
        let store = ChecklistStore(directory: d.directory, defaults: d.defaults, now: { clock.now }, calendar: { clock.calendar },
                                   appVersion: "1.2")
        #expect(store.selectedWeek!.categories[0].tasks.suffix(2).map(\.title) == ["Fix faucet", "Trash out"])
    }
}
