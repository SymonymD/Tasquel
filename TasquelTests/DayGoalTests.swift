//
//  DayGoalTests.swift
//  TasquelTests
//
//  Week and Day goals (2026-11-23, the user: "I have 49 pullups as a goal for the week,
//  working out to 7 a day ... make up for it the next day", and dots for "meditate on mon,
//  wed, fri"). A Week goal is a total for the week; a Day goal is a day's amount on its days,
//  met when that many days reach it. Progress is kept per day (`goalDayProgress`), the total
//  (`goalProgress`) as before.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
private func makeIsolatedStore(clock: TestClock) -> ChecklistStore {
    let directory = FileManager.default.temporaryDirectory.appending(path: "DayGoalTests-\(UUID().uuidString)")
    try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let defaults = UserDefaults(suiteName: "DayGoalTests-\(UUID().uuidString)")!
    return ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
}

/// Smart Add's rules on the words, the model having given them back as a one-time checkbox.
private func rules(_ text: String) -> ParsedTask {
    TaskTextHints.refine(TaskTextHints.dropInvented(ParsedTask(title: text), from: text), from: text)
}

/// A goal of `target`, Week unless `period` says Day.
private func goal(_ target: Double, kind: GoalUnitKind = .quantity, period: GoalPeriod? = nil, days: Int? = nil) -> ChecklistTask {
    var task = ChecklistTask(title: "Pull-ups", mode: .repeating)
    task.taskType = .goal
    task.goalTarget = target
    task.goalUnitKind = kind
    task.goalPeriod = period
    task.goalDays = days
    return task
}

// Weekdays as the calendar numbers them: 1 Sunday … 7 Saturday.
private let sunday = 1, monday = 2, tuesday = 3, wednesday = 4, thursday = 5, friday = 6, saturday = 7

@MainActor
struct DayGoalTests {

    // MARK: Logging by day

    @Test("+ goes on the day it's logged; with no day (another week), only the total")
    func logOnADay() {
        var task = goal(49)
        task.logGoal(7, onWeekday: wednesday)
        #expect(task.goalProgress == 7)
        #expect(task.goalProgress(onWeekday: wednesday) == 7)
        #expect(task.goalDayProgress == [0, 0, 0, 7, 0, 0, 0], "Sunday first")
        task.logGoal(5, onWeekday: nil)
        #expect(task.goalProgress == 12)
        #expect(task.goalDayProgress?.reduce(0, +) == 7, "no day for it")
        task.logGoal(.infinity, onWeekday: monday)
        #expect(task.goalProgress == 12, "infinity is refused")
        task.logGoal(GoalUnitKind.maxValue, onWeekday: monday)
        #expect(task.goalProgress == GoalUnitKind.maxValue, "kept to the maximum")
        #expect((task.goalDayProgress?.reduce(0, +) ?? 0) <= GoalUnitKind.maxValue)
    }

    @Test("− takes from today first, then the days before it, then what has no day; never below zero")
    func takeBackOrder() {
        var task = goal(49)
        task.logGoal(7, onWeekday: monday)
        task.logGoal(7, onWeekday: tuesday)
        task.logGoal(3, onWeekday: nil)
        task.logGoal(4, onWeekday: wednesday)
        #expect(task.goalProgress == 21)
        task.logGoal(-5, onWeekday: wednesday)
        #expect(task.goalProgress == 16)
        #expect(task.goalProgress(onWeekday: wednesday) == 0, "today's 4 first")
        #expect(task.goalProgress(onWeekday: tuesday) == 6, "then the day before")
        #expect(task.goalProgress(onWeekday: monday) == 7)
        task.logGoal(-13, onWeekday: wednesday)
        #expect(task.goalProgress == 3, "what has no day is left")
        #expect(task.goalDayProgress == nil, "no day has any")
        task.logGoal(-10, onWeekday: wednesday)
        #expect(task.goalProgress == 0, "never below zero")
        #expect(task.goalDayProgress == nil)
    }

    @Test("− with no day takes what has no day first, then from the latest days; the days never add up to more than the total")
    func takeBackWithNoDay() {
        var task = goal(49)
        task.logGoal(5, onWeekday: monday)
        task.logGoal(4, onWeekday: tuesday)
        task.logGoal(2, onWeekday: nil)
        task.logGoal(-4, onWeekday: nil)
        #expect(task.goalProgress == 7)
        #expect(task.goalProgress(onWeekday: tuesday) == 2, "the 2 with no day, then Tuesday's")
        #expect(task.goalProgress(onWeekday: monday) == 5)
        #expect((task.goalDayProgress?.reduce(0, +) ?? 0) <= (task.goalProgress ?? 0))
    }

    @Test("In a week from Monday, Sunday is its last day: − there takes from the days before it, Saturday back to Monday, before what has no day")
    func takeBackInAWeekFromMonday() {
        var task = goal(49)
        task.logGoal(7, onWeekday: monday, firstWeekday: monday)
        task.logGoal(3, onWeekday: nil, firstWeekday: monday)
        task.logGoal(-5, onWeekday: sunday, firstWeekday: monday)
        #expect(task.goalProgress == 5)
        #expect(task.goalProgress(onWeekday: monday) == 2, "Monday is before Sunday in this week")
        let total: Double = task.goalProgress ?? 0
        let dated: Double = task.goalDayProgress?.reduce(0, +) ?? 0
        #expect(total - dated == 3, "what has no day is kept")
    }

    // MARK: From the goals study, 2026-11-23 (second run)

    @Test("Set up on a Wednesday, a Day goal needs no more than the days left; next week, its days again")
    func firstWeekCountsFromSetUp() throws {
        let clock = TestClock(2099, 3, 4)  // a Wednesday; weeks from Monday
        let store = makeIsolatedStore(clock: clock)
        let name = store.selectedWeek!.categories[0].name
        func card() -> Tasquel.Category { store.selectedWeek!.categories.first { $0.name == name }! }
        func walk() -> ChecklistTask? { card().tasks.first { $0.title == "Walk" } }
        let id = try #require(store.addTask(categoryID: card().id, title: "Walk", mode: .repeating, type: .goal))
        store.setGoalTarget(categoryID: card().id, taskID: id, target: 30, kind: .time)
        store.setGoalStep(categoryID: card().id, taskID: id, step: nil, days: 7, period: .day)
        #expect(walk()?.goalOpenWeekdays == [1, 4, 5, 6, 7], "Wednesday to Sunday")
        #expect(walk()?.goalFraction == "0/5 days", "Monday and Tuesday don't count against it")
        store.setGoalStep(categoryID: card().id, taskID: id, step: 10, days: 3, period: .day)
        #expect(walk()?.goalDaysNeeded == 3, "fewer days than are left")
        store.setGoalStep(categoryID: card().id, taskID: id, step: nil, days: 7, period: .day)
        #expect(walk()?.goalDaysNeeded == 5, "still the days left that week")
        store.setGoalStep(categoryID: card().id, taskID: id, step: nil, period: .week)
        #expect(walk()?.goalOpenWeekdays == nil, "a Week goal has none")
        store.setGoalStep(categoryID: card().id, taskID: id, step: nil, days: 7, period: .day)
        store.navigateToDate(clock.calendar.date(byAdding: .day, value: 7, to: clock.now)!)
        #expect(walk()?.goalOpenWeekdays == nil, "next week's copy has the whole week")
        #expect(walk()?.goalDaysNeeded == 7)
    }

    @Test("Smart Add: nothing but the amount is named for what's counted; one day a week is the week's amount")
    func smartAddStudyFixes() {
        #expect(rules("49 pull-ups a week").title == "Pull-ups")
        #expect(rules("49 pull-ups a week").goalTarget == 49)
        let transfer = rules("Transfer $150 to savings every Friday")
        #expect(transfer.goalPeriod == nil, "not a Day goal on 1 day")
        #expect(transfer.goalTarget == 150)
        #expect(transfer.goalDays == nil)
        var one = goal(1, period: .day, days: 1)
        #expect(one.goalFraction == "0/1 day")
        one.goalDays = 2
        #expect(one.goalFraction == "0/2 days")
    }

    @Test("Last Week lists every goal with how far it got, and opens on them when one wasn't met")
    func lastWeekListsGoals() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let name = store.selectedWeek!.categories[0].name
        func card() -> Tasquel.Category { store.selectedWeek!.categories.first { $0.name == name }! }
        let walk = try #require(store.addTask(categoryID: card().id, title: "Walk", mode: .repeating, type: .goal))
        store.setGoalTarget(categoryID: card().id, taskID: walk, target: 30, kind: .time)
        store.setGoalStep(categoryID: card().id, taskID: walk, step: nil, days: 5, period: .day)
        store.logGoal(categoryID: card().id, taskID: walk, amount: 35)
        let run = try #require(store.addTask(categoryID: card().id, title: "Run", mode: .repeating, type: .goal))
        store.setGoalTarget(categoryID: card().id, taskID: run, target: 25, kind: .custom, unit: "km")
        store.logGoal(categoryID: card().id, taskID: run, amount: 16.5)
        let pushups = try #require(store.addTask(categoryID: card().id, title: "Push-ups", mode: .repeating, type: .goal))
        store.setGoalTarget(categoryID: card().id, taskID: pushups, target: 10)
        store.logGoal(categoryID: card().id, taskID: pushups, amount: 10)
        clock.now = clock.calendar.date(byAdding: .day, value: 5, to: clock.now)!  // the next Monday
        store.navigateToDate(clock.now)
        let rollUp = try #require(store.weekRollUp(), "goals make a Last Week, met or not")
        #expect(rollUp.goals.map(\.task.title) == ["Walk", "Run", "Push-ups"])
        #expect(rollUp.goals.map { LastWeekSheet.howFar($0.task) } == ["1 of 5 days", "16.5 of 25 km", "met · 10 of 10"])
        #expect(rollUp.goalsPartway.count == 2)
        #expect(RollUpGroup.opening(rollUp) == .goals)
    }

    // MARK: From the goals study with new uses, 2026-11-24

    @Test("A limit: never checked off; a Week limit kept while under, over past it; a Day limit's day kept with something logged, no more than the most")
    func limits() {
        var admin = goal(240, kind: .time)
        admin.goalLimit = true
        #expect(admin.isLimitGoal && !admin.goalIsComplete)
        #expect(admin.goalIsKept, "nothing logged is under")
        admin.logGoal(150, onWeekday: tuesday)
        #expect(admin.goalIsKept && !admin.goalIsOver)
        #expect(admin.goalFraction == "2h 30m / 4h max")
        admin.logGoal(120, onWeekday: wednesday)
        #expect(!admin.goalIsKept && admin.goalIsOver && !admin.goalIsComplete, "over: not done")
        #expect(admin.goalWasMet == false)
        var calories = goal(2300, kind: .custom, period: .day, days: 7)
        calories.goalUnit = "cal"
        calories.goalLimit = true
        calories.logGoal(2150, onWeekday: tuesday)
        calories.logGoal(2600, onWeekday: wednesday)
        #expect(calories.goalIsMet(onWeekday: tuesday), "a day kept")
        #expect(!calories.goalIsMet(onWeekday: wednesday) && calories.goalIsOver(onWeekday: wednesday), "a day over")
        #expect(!calories.goalIsMet(onWeekday: thursday), "nothing logged isn't kept")
        #expect(calories.goalDaysMet == 1)
    }

    @Test("Planned days: as many days needed as named; a day off the plan still counts")
    func plannedDays() {
        var podcast = goal(1, period: .day, days: 3)
        podcast.goalWeekdays = [monday, wednesday, friday]
        #expect(podcast.goalDaysNeeded == 3)
        #expect(podcast.goalPlans(weekday: monday) && !podcast.goalPlans(weekday: tuesday))
        podcast.logGoal(1, onWeekday: tuesday)
        #expect(podcast.goalDaysMet == 1, "Tuesday instead of Monday counts")
        #expect(TaskRowCard.dayList([2, 4, 6], firstWeekday: 2) == "Mon, Wed, Fri")
        #expect(TaskRowCard.dayList([2, 3, 4, 5, 6], firstWeekday: 2) == "Mon–Fri")
        #expect(TaskRowCard.dayList([1, 7], firstWeekday: 2) == "Sat, Sun")
    }

    @Test("Week → Day: two places under 10 (3 L a week was 1 L a day); a count of 14 or fewer steps by 1")
    func roundingAndSmallCounts() {
        #expect(ChecklistTask.target(3, from: .week, to: .day, days: 7, kind: .custom) == 0.43)
        #expect(ChecklistTask.target(49, from: .week, to: .day, days: 7, kind: .custom) == 7)
        #expect(ChecklistTask.target(150, from: .week, to: .day, days: 7, kind: .custom) == 22)
        #expect(ChecklistTask.automaticStep(forTarget: 10) == 1)
        #expect(ChecklistTask.automaticStep(forTarget: 14) == 1)
        #expect(ChecklistTask.automaticStep(forTarget: 15) == 3)
        #expect(ChecklistTask.automaticStep(forTarget: 600, kind: .time) == 90, "time isn't counted one at a time")
    }

    @Test("An amount for a past day goes to that day")
    func amountForAPastDay() throws {
        // Set up on Monday, so Wednesday counts (a day before set-up takes nothing, the logic
        // test of 2026-12-12), then Friday.
        let clock = TestClock(2099, 3, 2)
        let store = makeIsolatedStore(clock: clock)
        let name = store.selectedWeek!.categories[0].name
        func card() -> Tasquel.Category { store.selectedWeek!.categories.first { $0.name == name }! }
        let id = try #require(store.addTask(categoryID: card().id, title: "Steps", mode: .repeating, type: .goal))
        store.setGoalTarget(categoryID: card().id, taskID: id, target: 10_000, kind: .custom, unit: "steps")
        store.setGoalStep(categoryID: card().id, taskID: id, step: nil, days: 7, period: .day)
        clock.now = clock.calendar.date(byAdding: .day, value: 4, to: clock.now)!  // Friday
        store.logGoal(categoryID: card().id, taskID: id, amount: 11_300, onWeekday: wednesday)
        let steps = try #require(card().tasks.first { $0.id == id })
        #expect(steps.goalProgress(onWeekday: wednesday) == 11_300, "Wednesday's, not today's")
        #expect(steps.goalProgress(onWeekday: friday) == 0)
    }

    @Test("Smart Add: limits, planned days, short and two-word units, no count of 1 from an unread number, names")
    func smartAddNewUses() {
        let admin = rules("Admin no more than 4 hours this week")
        #expect(admin.goalLimit == true && admin.goalTarget == 240 && admin.goalKind == .time)
        #expect(admin.title == "Admin")
        let calories = rules("Calories under 2,300 a day")
        #expect(calories.goalLimit == true && calories.goalTarget == 2300 && calories.goalPeriod == .day)
        #expect(calories.title == "Calories")
        #expect(rules("Max 2300 calories a day").goalLimit == true)
        #expect(rules("Read 20 pages a day").goalLimit == nil, "a goal to reach")
        let protein = rules("Protein 150 g a day")
        #expect(protein.goalTarget == 150 && protein.goalUnit == "g" && protein.goalPeriod == .day)
        let logged = rules("Log protein 150g every day")
        #expect(logged.goalTarget == 150 && logged.goalUnit == "g", "not a goal of 1")
        #expect(rules("Water 3 L a day").goalUnit == "L")
        let chats = rules("3 coffee chats this week")
        #expect(chats.type == .goal && chats.goalTarget == 3 && chats.goalUnit == "coffee chats")
        let messages = rules("5 LinkedIn messages a day on weekdays")
        #expect(messages.goalTarget == 5 && messages.goalPeriod == .day && messages.goalWeekdays == [2, 3, 4, 5, 6])
        let podcast = rules("Podcast episode Mon, Wed, Fri")
        #expect(podcast.goalWeekdays == [2, 4, 6] && podcast.goalDays == 3)
        // The model's list of days (on the user's phone, 2026-11-24) is a Day goal on those days.
        var modelList = ParsedTask(title: "Podcast episode mon", type: .list, mode: .repeating)
        modelList.items = ["wed", "fri"]
        let text = "Podcast episode mon, wed, fri"
        let fromModel = TaskTextHints.refine(TaskTextHints.dropInvented(modelList, from: text), from: text)
        #expect(fromModel.type == .goal && fromModel.goalPeriod == .day && fromModel.goalWeekdays == [2, 4, 6])
        #expect(fromModel.title == "Podcast episode" && fromModel.items.isEmpty)
        #expect(rules("Apply to 10 jobs a week").title == "Apply to jobs")
        #expect(rules("Close my exercise ring every day (30 min)").title == "Close my exercise ring")
        #expect(rules("Dentist every other Tuesday").type == .checkbox, "unchanged")
    }

    @Test("A Day goal's dot marks its day done (at least its amount) or not (nothing), and the total follows")
    func dotOnTheModel() {
        var task = goal(7, period: .day, days: 3)
        task.setGoal(done: true, onWeekday: monday)
        #expect(task.goalProgress(onWeekday: monday) == 7)
        #expect(task.goalProgress == 7)
        task.logGoal(10, onWeekday: tuesday)
        task.setGoal(done: true, onWeekday: tuesday)
        #expect(task.goalProgress(onWeekday: tuesday) == 10, "done already: more than its amount stays")
        task.setGoal(done: false, onWeekday: monday)
        #expect(task.goalProgress(onWeekday: monday) == 0)
        #expect(task.goalProgress == 10)
    }

    // MARK: Met

    @Test("A Day goal on 3 days is met by any 3 days that reach its amount")
    func dayGoalMetByAnyDays() {
        var task = goal(7, period: .day, days: 3)
        #expect(task.goalFraction == "0/3 days")
        task.logGoal(7, onWeekday: sunday)
        task.logGoal(5, onWeekday: thursday)  // short of 7: not a day met
        task.logGoal(9, onWeekday: saturday)
        #expect(task.goalDaysMet == 2)
        #expect(!task.goalIsComplete)
        #expect(task.goalFraction == "2/3 days")
        #expect(abs(task.doneShare - 2.0 / 3) < 1e-9)
        task.logGoal(2, onWeekday: thursday)
        #expect(task.goalDaysMet == 3)
        #expect(task.goalIsComplete)
        #expect(task.doneShare == 1)
        #expect(task.goalProgress == 23, "the total is still the week's")
    }

    @Test("A Week goal is met by its total, made up on any day (two sets of 7 on Thursday)")
    func weekGoalMetByTotal() {
        var task = goal(49)
        for day in [monday, tuesday, wednesday] { task.logGoal(7, onWeekday: day) }
        task.logGoal(14, onWeekday: thursday)
        task.logGoal(14, onWeekday: saturday)
        #expect(task.goalIsComplete)
        #expect(task.goalFraction == "49/49")
        #expect(!task.isDayGoal)
    }

    @Test("A Day goal with no days set needs 7; days outside 1–7 read as 7")
    func daysNeeded() {
        #expect(goal(1, period: .day).goalDaysNeeded == 7)
        #expect(goal(1, period: .day, days: 9).goalDaysNeeded == 7)
        #expect(goal(1, period: .day, days: 5).goalDaysNeeded == 5)
    }

    // MARK: Week ↔ Day

    @Test("Switching Week and Day changes the target by the days")
    func targetConversion() {
        #expect(ChecklistTask.target(7, from: .day, to: .week, days: 7, kind: .quantity) == 49)
        #expect(ChecklistTask.target(49, from: .week, to: .day, days: 7, kind: .quantity) == 7)
        #expect(ChecklistTask.target(150, from: .week, to: .day, days: 7, kind: .custom) == 22, "150 pages ÷ 7, rounded up to a whole page")
        #expect(ChecklistTask.target(150, from: .week, to: .day, days: 7, kind: .time) == 22, "150 minutes ÷ 7: 22 whole minutes")
        #expect(ChecklistTask.target(30, from: .day, to: .week, days: 3, kind: .time) == 90, "30 minutes on 3 days")
        #expect(ChecklistTask.target(7.5, from: .week, to: .day, days: 7, kind: .custom) == 1.08, "a target with decimals keeps two")
        #expect(ChecklistTask.target(500_000, from: .day, to: .week, days: 7, kind: .quantity) == GoalUnitKind.maxValue)
        #expect(ChecklistTask.target(49, from: .week, to: .week, days: 7, kind: .quantity) == 49, "no switch, no change")
    }

    // MARK: The store

    @Test("The store logs + on today in the current week, and with no day in another week")
    func storeLogsOnToday() throws {
        let clock = TestClock(2099, 3, 4)  // a Wednesday
        let store = makeIsolatedStore(clock: clock)
        let name = store.selectedWeek!.categories[0].name
        func card() -> Tasquel.Category { store.selectedWeek!.categories.first { $0.name == name }! }
        func task() -> ChecklistTask? { card().tasks.first { $0.title == "Pull-ups" } }
        let id = try #require(store.addTask(categoryID: card().id, title: "Pull-ups", mode: .repeating, type: .goal))
        store.setGoalTarget(categoryID: card().id, taskID: id, target: 49)
        store.logGoal(categoryID: card().id, taskID: id, amount: 7)
        #expect(task()?.goalProgress(onWeekday: wednesday) == 7)
        store.logGoal(categoryID: card().id, taskID: id, amount: -7)
        #expect(task()?.goalProgress == 0)
        #expect(task()?.goalDayProgress == nil)
        // Next week's copy, logged ahead: no day yet.
        store.navigateToDate(clock.weeks(1, from: clock.now))
        let copy = try #require(task())
        store.logGoal(categoryID: card().id, taskID: copy.id, amount: 7)
        #expect(task()?.goalProgress == 7)
        #expect(task()?.goalDayProgress == nil)
    }

    @Test("A Day goal's dots mark days done in the current week, and it's met (checked off) by its days")
    func storeMarksDays() throws {
        // Set up on Monday, so Monday and Tuesday count (a day before set-up takes nothing, the
        // logic test of 2026-12-12), then Wednesday.
        let clock = TestClock(2099, 3, 2)
        let store = makeIsolatedStore(clock: clock)
        let name = store.selectedWeek!.categories[0].name
        func card() -> Tasquel.Category { store.selectedWeek!.categories.first { $0.name == name }! }
        func task() -> ChecklistTask { card().tasks.first { $0.title == "Meditate" }! }
        let id = try #require(store.addTask(categoryID: card().id, title: "Meditate", mode: .repeating, type: .goal))
        store.setGoalTarget(categoryID: card().id, taskID: id, target: 10, kind: .time)
        store.setGoalStep(categoryID: card().id, taskID: id, step: nil, days: 3, period: .day)
        clock.now = clock.calendar.date(byAdding: .day, value: 2, to: clock.now)!  // Wednesday
        #expect(task().isDayGoal)
        #expect(task().goalStepOrAutomatic == 10, "one tap does a day")
        store.setGoalDay(categoryID: card().id, taskID: id, weekday: monday, done: true)  // forgot to log Monday
        #expect(task().goalProgress == 10)
        #expect(task().goalFraction == "1/3 days")
        store.logGoal(categoryID: card().id, taskID: id, amount: 5)  // today, half
        #expect(task().goalDaysMet == 1)
        store.setGoalDay(categoryID: card().id, taskID: id, weekday: wednesday, done: true)
        #expect(task().goalProgress == 20)
        #expect(task().goalDaysMet == 2)
        #expect(task().isCompleted == false)
        store.setGoalDay(categoryID: card().id, taskID: id, weekday: tuesday, done: true)
        #expect(task().goalIsComplete)
        #expect(task().isCompleted, "checked off by its days")
        store.setGoalDay(categoryID: card().id, taskID: id, weekday: monday, done: false)
        #expect(task().goalProgress == 20)
        #expect(task().isCompleted == false, "and unchecked when a day is taken back")
        // Next week (a preview of it): its dots aren't this week's to mark.
        store.navigateToDate(clock.weeks(1, from: clock.now))
        let copy = try #require(card().tasks.first { $0.title == "Meditate" })
        store.setGoalDay(categoryID: card().id, taskID: copy.id, weekday: monday, done: true)
        #expect(card().tasks.first { $0.title == "Meditate" }?.goalProgress ?? 0 == 0)
    }

    @Test("Saved as Week, a Day goal's days go; met or not is decided again")
    func storeSwitchesPeriod() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let name = store.selectedWeek!.categories[0].name
        func card() -> Tasquel.Category { store.selectedWeek!.categories.first { $0.name == name }! }
        func task() -> ChecklistTask { card().tasks.first { $0.title == "Pull-ups" }! }
        let id = try #require(store.addTask(categoryID: card().id, title: "Pull-ups", mode: .repeating, type: .goal))
        store.setGoalTarget(categoryID: card().id, taskID: id, target: 7)
        store.setGoalStep(categoryID: card().id, taskID: id, step: nil, days: 1, period: .day)
        store.logGoal(categoryID: card().id, taskID: id, amount: 7)
        #expect(task().isCompleted, "7 today, on its 1 day")
        // Switched to the week (the editor's 7 a day on 7 days is 49).
        store.setGoalTarget(categoryID: card().id, taskID: id, target: 49)
        store.setGoalStep(categoryID: card().id, taskID: id, step: nil, days: 1, period: .week)
        #expect(task().goalPeriod == nil)
        #expect(task().goalDays == nil, "a Week goal has no days")
        #expect(task().goalProgress == 7, "the progress stays")
        #expect(task().isCompleted == false, "7 of 49")
        #expect(task().goalStepOrAutomatic == 7)
    }

    // MARK: Copies

    @Test("Into next week: a Week goal carries its total (no days); a Day goal starts with none; a repeating Day goal keeps its days")
    func copies() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let name = store.selectedWeek!.categories[0].name
        func card() -> Tasquel.Category { store.selectedWeek!.categories.first { $0.name == name }! }
        func task(_ title: String) -> ChecklistTask? { card().tasks.first { $0.title == title } }
        func add(_ title: String, _ mode: TaskMode, target: Double, period: GoalPeriod?, days: Int?) throws {
            let id = try #require(store.addTask(categoryID: card().id, title: title, mode: mode, type: .goal))
            store.setGoalTarget(categoryID: card().id, taskID: id, target: target)
            if period != nil { store.setGoalStep(categoryID: card().id, taskID: id, step: nil, days: days, period: period) }
            store.logGoal(categoryID: card().id, taskID: id, amount: 7)
        }
        try add("Week total", .carryOver, target: 49, period: nil, days: nil)
        try add("Day carried", .carryOver, target: 7, period: .day, days: 3)
        try add("Day repeating", .repeating, target: 7, period: .day, days: 3)
        clock.now = clock.weeks(1, from: clock.now)
        store.navigateToDate(clock.now)
        let week = try #require(task("Week total"))
        #expect(week.goalProgress == 7)
        #expect(week.goalDayProgress == nil, "last week's days aren't this week's")
        let carried = try #require(task("Day carried"))
        #expect(carried.goalProgress == 0)
        #expect(carried.goalDayProgress == nil)
        #expect(carried.goalPeriod == .day && carried.goalDays == 3)
        #expect(carried.goalFraction == "0/3 days")
        let repeating = try #require(task("Day repeating"))
        #expect(repeating.goalProgress == 0)
        #expect(repeating.goalDayProgress == nil)
        #expect(repeating.goalPeriod == .day && repeating.goalDays == 3)
    }

    @Test("Made a checkbox, a goal loses its period and days")
    func checkboxLosesPeriod() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let cardID = store.selectedWeek!.categories[0].id
        let id = try #require(store.addTask(categoryID: cardID, title: "Water", mode: .repeating, type: .goal))
        store.setGoalTarget(categoryID: cardID, taskID: id, target: 8)
        store.setGoalStep(categoryID: cardID, taskID: id, step: 1, days: 7, period: .day)
        store.logGoal(categoryID: cardID, taskID: id, amount: 1)
        store.updateTaskType(categoryID: cardID, taskID: id, type: .checkbox)
        let task = try #require(store.selectedWeek!.categories[0].tasks.first { $0.id == id })
        #expect(task.goalPeriod == nil && task.goalDayProgress == nil && task.goalDays == nil)
    }

    // MARK: Saved files

    @Test("goalPeriod and goalDayProgress decode leniently, and round-trip")
    func decoding() throws {
        func decode(_ extra: String) throws -> ChecklistTask {
            let json = #"{"title":"Read","taskType":"goal","goalTarget":7"# + extra + "}"
            return try JSONDecoder().decode(ChecklistTask.self, from: Data(json.utf8))
        }
        #expect(try decode("").goalPeriod == nil, "1.1.1's goals: Week")
        #expect(try decode(#","goalPeriod":"day""#).goalPeriod == .day)
        let unknown = try decode(#","goalPeriod":"fortnight""#)
        #expect(!unknown.isDayGoal, "a period this version doesn't know reads as Week")
        #expect(try decode(#","goalDayProgress":[1,2,3]"#).goalDayProgress == nil, "not seven days")
        #expect(try decode(#","goalDayProgress":[0,0,-1,0,0,0,0]"#).goalDayProgress == nil, "a negative amount")
        #expect(try decode(#","goalDayProgress":"seven""#).goalDayProgress == nil, "not numbers")
        #expect(try decode(#","goalDayProgress":[0,0,7,0,0,0,0]"#).goalDayProgress == [0, 0, 7, 0, 0, 0, 0])
        // 1.1.1's Smart Add saved days with a step on a Week goal: kept, unused.
        let old = try decode(#","goalStep":10,"goalDays":5"#)
        #expect(old.goalDays == 5 && !old.isDayGoal)
        #expect(old.goalStepOrAutomatic == 10)

        var task = goal(7, period: .day, days: 3)
        task.logGoal(7, onWeekday: friday)
        let again = try JSONDecoder().decode(ChecklistTask.self, from: JSONEncoder().encode(task))
        #expect(again.goalPeriod == .day)
        #expect(again.goalDays == 3)
        #expect(again.goalDayProgress == task.goalDayProgress)
        #expect(again.goalProgress == 7)
    }

    // MARK: Smart Add

    @Test("Smart Add: a day's amount or day words make a Day goal; the week's amount or times a week a Week goal")
    func smartAdd() {
        let pullups = rules("7 pull-ups a day")
        #expect(pullups.type == .goal)
        #expect(pullups.goalPeriod == .day)
        #expect(pullups.goalTarget == 7)
        #expect(pullups.goalDays == 7)
        #expect(pullups.goalStep == nil)

        let meditate = rules("meditate on mon, wed, fri")
        #expect(meditate.type == .goal)
        #expect(meditate.goalPeriod == .day)
        #expect(meditate.goalTarget == 1)
        #expect(meditate.goalDays == 3)
        #expect(meditate.title == "Meditate")

        let week = rules("49 pull-ups this week")
        #expect(week.type == .goal)
        #expect(week.goalPeriod == nil)
        #expect(week.goalTarget == 49)
        #expect(week.goalDays == nil)

        let gym = rules("gym 3x a week")
        #expect(gym.type == .goal)
        #expect(gym.goalPeriod == nil, "3 times: any days, two in one day too")
        #expect(gym.goalTarget == 3)
    }

    @Test("Smart Add's day words win over a model's count for the week")
    func dayWordsWinOverModel() {
        let model = ParsedTask(title: "Meditate", type: .goal, mode: .repeating, goalTarget: 7)
        let parsed = TaskTextHints.refine(TaskTextHints.dropInvented(model, from: "meditate daily"), from: "meditate daily")
        #expect(parsed.goalPeriod == .day)
        #expect(parsed.goalTarget == 1)
        #expect(parsed.goalDays == 7)
    }

    @Test("A Day goal Smart Add made is added as one: its period and days on the task")
    func smartAddPlacesDayGoal() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let cardID = store.selectedWeek!.categories[0].id
        let id = try #require(store.addParsedTask(rules("7 pull-ups a day"), categoryID: cardID))
        let task = try #require(store.selectedWeek!.categories[0].tasks.first { $0.id == id })
        #expect(task.isDayGoal)
        #expect(task.goalDays == 7)
        #expect(task.goalDaysNeeded == 5, "added on a Wednesday: the 5 days left")
        #expect(task.goalTarget == 7)
        #expect(task.goalStepOrAutomatic == 1, "a few a day, one at a time (the conflicts study, 2026-11-25)")
    }
}
