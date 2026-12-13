import Foundation
import Testing
@testable import Tasquel

// The code review of the 1.2 review's fixes (2026-11-27), and what the user picked from it
// (2026-11-28). Dates in 2099; the clock is the store's.

@MainActor
private final class CRDay {
    let clock: TestClock
    let store: ChecklistStore
    let directory: URL
    let defaults: UserDefaults

    init(_ year: Int, _ month: Int, _ day: Int, appVersion: String = "1.2") {
        clock = TestClock(year, month, day)
        directory = FileManager.default.temporaryDirectory.appending(path: "CodeReview12FixTests-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defaults = UserDefaults(suiteName: "CodeReview12FixTests-\(UUID().uuidString)")!
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar },
                               appVersion: appVersion)
    }

    /// The app launched again over the same data, as `appVersion`.
    func relaunch(appVersion: String = "1.2") -> ChecklistStore {
        let clock = clock
        return ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar },
                              appVersion: appVersion)
    }

    func open(_ year: Int, _ month: Int, _ day: Int) {
        clock.now = clock.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
        store.navigateToDate(clock.now)
    }

    var cardName: String { store.weeks.first!.categories[0].name }
    var card: Tasquel.Category { store.selectedWeek!.categories.first { $0.name == cardName }! }
    func task(_ title: String) -> ChecklistTask? { card.tasks.first { $0.title == title } }
    func tasks(_ title: String, inWeek start: DayKey) -> [ChecklistTask] {
        store.weeks.first { $0.startDay == start }?.categories.flatMap(\.tasks).filter { $0.title == title } ?? []
    }
    func log(_ title: String, _ amount: Double) throws {
        let id = try #require(task(title)?.id)
        store.logGoal(categoryID: card.id, taskID: id, amount: amount)
    }
    /// A Day goal: `target` a day, on `days` days.
    func dayGoal(_ title: String, mode: TaskMode, target: Double = 1, days: Int = 7) throws -> UUID {
        let id = try #require(store.addTask(categoryID: card.id, title: title, mode: mode, type: .goal))
        store.setGoalTarget(categoryID: card.id, taskID: id, target: target)
        store.setGoalStep(categoryID: card.id, taskID: id, step: nil, days: days, period: .day)
        return id
    }
    /// A Week goal with Step on Auto.
    func weekGoal(_ title: String, target: Double, kind: GoalUnitKind = .quantity) throws -> UUID {
        let id = try #require(store.addTask(categoryID: card.id, title: title, mode: .repeating, type: .goal))
        store.setGoalTarget(categoryID: card.id, taskID: id, target: target, kind: kind)
        return id
    }
}

private func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }
private let sunday = 1, monday = 2, wednesday = 4

// MARK: - The week-start switch (findings 1–4)

/// The rules: a switch never changes what a past week finished; only a task's own original
/// moves to the week of its date (never a carried copy); a moved task's amounts keep their
/// dates; whether a Day goal is met is decided last, from its days and open days.
@MainActor
struct CodeReviewWeekStartTests {
    @Test("CR1: a switch and back doesn't leave last week's finished Day goal carried into this week")
    func finishedGoalNotCarriedBySwitchAndBack() throws {
        let d = CRDay(2099, 11, 15)                 // Sunday; weeks start Sunday (Nov 15 – 21)
        d.store.setWeekStartsOnSunday(true)
        _ = try d.dayGoal("Stretch", mode: .carryOver, days: 2)
        try d.log("Stretch", 1)                     // Sun Nov 15
        d.open(2099, 11, 19)
        try d.log("Stretch", 1)                     // Thu Nov 19
        #expect(d.task("Stretch")?.isCompleted == true)
        d.open(2099, 11, 26)                        // Thursday, next week
        #expect(d.tasks("Stretch", inWeek: day(2099, 11, 22)).isEmpty, "done: not carried")
        d.store.setWeekStartsOnSunday(false)
        #expect(d.tasks("Stretch", inWeek: day(2099, 11, 23)).isEmpty, "last week keeps what it finished: nothing carried")
        #expect(d.tasks("Stretch", inWeek: day(2099, 11, 16)).first?.isCompleted == true, "still finished")
        d.store.setWeekStartsOnSunday(true)
        #expect(d.tasks("Stretch", inWeek: day(2099, 11, 22)).isEmpty, "switched back, this week has no Stretch")
    }

    @Test("CR2: a carried task given a day isn't there twice after a switch")
    func editedCarriedCopyNotDoubled() throws {
        let d = CRDay(2099, 11, 16)                 // Monday; weeks start Monday
        _ = try #require(d.store.addTask(categoryID: d.card.id, title: "Call mom", mode: .carryOver))
        d.open(2099, 11, 26)                        // Thursday, next week: carried in
        let copy = try #require(d.task("Call mom"))
        d.store.setTaskDay(categoryID: d.card.id, taskID: copy.id, day: sunday)   // Sun Nov 29
        d.store.setWeekStartsOnSunday(true)
        let here = d.tasks("Call mom", inWeek: day(2099, 11, 22)).count
        let next = d.tasks("Call mom", inWeek: day(2099, 11, 29)).count
        #expect(here == 1 && next == 0, "a carried copy stays in its week: \(here) this week, \(next) next week")
    }

    @Test("CR3: a Day goal met on all its open days after a switch is checked off")
    func doneAfterOpenDaysRecomputed() throws {
        let d = CRDay(2099, 11, 25)                 // Wednesday; weeks start Monday (Nov 23 – 29)
        _ = try d.dayGoal("Water", mode: .repeating)
        try d.log("Water", 1)                       // Wed
        d.open(2099, 11, 26); try d.log("Water", 1)
        d.open(2099, 11, 27); try d.log("Water", 1)
        d.open(2099, 11, 28); try d.log("Water", 1) // Sat
        d.store.setWeekStartsOnSunday(true)         // Sun Nov 22 – Sat Nov 28: Wed–Sat open
        let water = try #require(d.task("Water"))
        #expect(water.goalDaysMet == 4 && water.goalDaysNeeded == 4)
        #expect(water.isCompleted, "4 of 4: checked off")
    }

    @Test("CR4: a dated Day goal moved by a switch shows no day ahead done, and keeps its amounts in its total")
    func movedGoalNoDayAhead() throws {
        let d = CRDay(2099, 11, 23)                 // Monday; weeks start Monday (Nov 23 – 29)
        let id = try d.dayGoal("Water", mode: .oneTime)
        d.store.setTaskDay(categoryID: d.card.id, taskID: id, day: sunday)       // Sun Nov 29
        try d.log("Water", 1)                       // Mon Nov 23
        d.open(2099, 11, 25); try d.log("Water", 1) // Wed Nov 25
        d.open(2099, 11, 26)                        // Thursday
        d.store.setWeekStartsOnSunday(true)         // Nov 29 is in the week of Nov 29 now
        let water = try #require(d.tasks("Water", inWeek: day(2099, 11, 29)).first, "moved to its date's week")
        #expect(water.goalProgress(onWeekday: monday) == 0, "Mon Nov 30 is still to come")
        #expect(water.goalProgress(onWeekday: wednesday) == 0, "Wed Dec 2 is still to come")
        #expect(water.goalDaysMet == 0)
        #expect(water.goalOffWeekProgress?["2099-11-23"] == 1 && water.goalOffWeekProgress?["2099-11-25"] == 1,
                "kept on their dates, off its new week: \(String(describing: water.goalOffWeekProgress))")
    }
}

// MARK: - The update from 1.1.1 (findings 5 and 9)

@MainActor
struct CodeReviewUpdateTests {
    @Test("CR5: an updater's Week goal on Auto keeps 1.1.1's step; where 1.2's easy step is the same, it stays Auto")
    func updaterKeepsWeekGoalStep() throws {
        let d = CRDay(2099, 11, 26, appVersion: "1.1.1")
        _ = try d.weekGoal("Read", target: 300)                  // 1.1.1: +43; 1.2's easy step: +50
        _ = try d.weekGoal("Glasses", target: 14)                // 1.1.1: +2; 1.2: +1
        _ = try d.weekGoal("Practice", target: 70, kind: .time)  // both +10m
        let store = d.relaunch()
        let tasks = store.selectedWeek!.categories.flatMap(\.tasks)
        func step(_ title: String) -> (shown: Double?, typed: Double?) {
            let task = tasks.first { $0.title == title }
            return (task?.goalStepOrAutomatic, task?.goalStep)
        }
        #expect(step("Read").shown == 43, "+43 as in 1.1.1")
        #expect(step("Glasses").shown == 2)
        #expect(step("Practice").shown == 10 && step("Practice").typed == nil, "the same step stays Auto")
        // Later launches leave a goal as it is.
        let again = d.relaunch()
        #expect(again.selectedWeek!.categories.flatMap(\.tasks).first { $0.title == "Read" }?.goalStepOrAutomatic == 43)
    }

    @Test("CR5: a new install's Week goal on Auto takes 1.2's easy step")
    func newInstallEasyStep() throws {
        let d = CRDay(2099, 11, 26)
        _ = try d.weekGoal("Read", target: 300)
        let store = d.relaunch()
        let read = store.selectedWeek!.categories.flatMap(\.tasks).first { $0.title == "Read" }
        #expect(read?.goalStepOrAutomatic == 50 && read?.goalStep == nil)
    }

    @Test("CR9: a first 1.2 launch that can't load its weeks doesn't count as the update; Retry does it then")
    func failedLoadKeepsUpdatePending() throws {
        let d = CRDay(2099, 11, 26, appVersion: "1.1.1")
        for title in ["Fix faucet", "Trash out"] { _ = d.store.addTask(categoryID: d.card.id, title: title, mode: .carryOver) }
        let trash = try #require(d.task("Trash out"))
        d.store.setTaskDay(categoryID: d.card.id, taskID: trash.id, day: 5)
        let file = d.directory.appending(path: "checklist.json")
        let saved = try Data(contentsOf: file)
        try Data("not a week".utf8).write(to: file)
        let failed = d.relaunch()
        #expect(failed.weekLoadError != nil)
        #expect(d.defaults.string(forKey: "lastLaunchedVersion") == "1.1.1", "not recorded while nothing loaded")
        try saved.write(to: file)
        failed.retryLoadingData()
        #expect(failed.weekLoadError == nil)
        #expect(failed.selectedWeek!.categories[0].tasks.map(\.title).suffix(2) == ["Trash out", "Fix faucet"], "1.1.1's order kept")
        #expect(d.defaults.string(forKey: "lastLaunchedVersion") == "1.2", "recorded once loaded")
    }
}

// MARK: - Last Week opens by itself after a clock set ahead (finding 6)

@MainActor
struct CodeReviewRollUpTests {
    @Test("CR6: after the clock was set weeks ahead and back, Last Week opens by itself again")
    func clockSetAheadAndBack() throws {
        let d = CRDay(2099, 11, 19)                 // Thursday
        _ = try #require(d.store.addTask(categoryID: d.card.id, title: "Call the plumber", mode: .oneTime))
        d.open(2099, 12, 31)                        // the clock set ahead by mistake
        _ = d.store.takeRollUpForNewWeek()
        d.open(2099, 11, 26)                        // set right: the week after the plumber's
        #expect(d.store.takeRollUpForNewWeek() != nil)
    }
}

// MARK: - A reminder says "due" only for a date that stays until done (finding 7)

@MainActor
struct CodeReviewReminderTests {
    @Test("CR7: a monthly bill and a Carry Over date that doesn't repeat are \"due\"; other dates are a day they're on")
    func dueOnlyForBills() throws {
        let d = CRDay(2099, 11, 26)
        func dated(_ title: String, mode: TaskMode = .carryOver, type: TaskType = .checkbox, repeats: DateRepeat) throws {
            let id = try #require(d.store.addTask(categoryID: d.card.id, title: title, mode: mode, type: type))
            if type == .goal { d.store.setGoalTarget(categoryID: d.card.id, taskID: id, target: 10) }
            d.store.setTaskDate(categoryID: d.card.id, taskID: id, lastDay: day(2099, 11, 28), repeats: repeats)
        }
        try dated("Rent", repeats: .monthly)
        try dated("Gift", repeats: .yearly)
        try dated("Savings", type: .goal, repeats: .monthly)
        try dated("Water filter", mode: .repeating, repeats: .monthly)
        let titles = d.store.expiryReminders.map(\.title)
        #expect(titles.contains("Rent is due tomorrow"))
        // A Carry Over date that repeats and isn't a bill gives way to its next one, so it's a
        // day it's on (the user, 2026-12-13: "Jack's birthday is due tomorrow"), a goal's too.
        #expect(titles.contains("Gift is tomorrow"), "\(titles)")
        #expect(titles.contains("Savings is tomorrow"), "\(titles)")
        try dated("Card", mode: .oneTime, repeats: .yearly)
        #expect(d.store.expiryReminders.map(\.title).contains("Card is tomorrow"))
        #expect(titles.contains("Water filter is tomorrow"), "\(titles)")
    }
}

// MARK: - A unit switch keeps amounts off the week on their dates (finding 8)

@MainActor
struct CodeReviewUnitSwitchTests {
    @Test("CR8: a unit switch keeps a goal's amounts off the week, converted, on their dates")
    func unitSwitchKeepsOffWeekDates() throws {
        let d = CRDay(2099, 11, 22)                 // Sunday; weeks start Sunday
        d.store.setWeekStartsOnSunday(true)
        let id = try d.dayGoal("Walk", mode: .repeating, target: 2)
        try d.log("Walk", 1)                        // Sun Nov 22
        d.open(2099, 11, 26)
        d.store.setWeekStartsOnSunday(false)        // Sunday's amount off the week
        #expect(d.task("Walk")?.goalOffWeekProgress?["2099-11-22"] == 1)
        // The goal editor switches it to Time: 1 → 1h (60 minutes), passed converted.
        d.store.updateGoalProgress(categoryID: d.card.id, taskID: id, progress: 60,
                                   days: Array(repeating: 0, count: 7), offWeek: ["2099-11-22": 60])
        #expect(d.task("Walk")?.goalOffWeekProgress?["2099-11-22"] == 60, "converted, still on its date")
        d.store.setWeekStartsOnSunday(true)
        #expect(d.task("Walk")?.goalProgress(onWeekday: sunday) == 60, "back on its Sunday")
    }
}

// MARK: - Done's empty text follows the summary's groups (finding 14)

@MainActor
struct CodeReviewDoneTextTests {
    @Test("CR14: Done points to Goals only when the summary has a goal or limit partway or over")
    func doneEmptyTextFollowsGroups() throws {
        let d = CRDay(2099, 11, 19)                 // Thursday
        let id = try #require(d.store.addTask(categoryID: d.card.id, title: "Read", mode: .repeating, type: .goal))
        d.store.setGoalTarget(categoryID: d.card.id, taskID: id, target: 100)
        try d.log("Read", 30)
        d.open(2099, 11, 26)
        let rollUp = try #require(d.store.weekRollUp())
        #expect(LastWeekSheet.doneEmptyText(rollUp) == "Nothing checked off; Goals has how far each one got")
        #expect(rollUp.goalsPartway.count == 1)
    }
}
