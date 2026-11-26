//
//  GoalUseCaseTests.swift
//  TasquelTests
//
//  Goal logic as people use it: quick steps, meeting and un-meeting a goal, unit
//  switches, copies into next week, type changes, Smart Add's amounts, tiny and huge
//  values. Model and store level only (the goal editor's fields are out of scope).
//  Written 2026-11-20 by a use-case audit; the six bugs it found are fixed (each test
//  says "Was a bug").
//

import Testing
import Foundation
@testable import Tasquel

// MARK: - Helpers

/// A store backed by a throwaway directory and defaults suite (as in TasquelTests).
@MainActor
private func makeIsolatedStore(clock: TestClock) -> ChecklistStore {
    let directory = FileManager.default.temporaryDirectory.appending(path: "GoalUseCaseTests-\(UUID().uuidString)")
    try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let defaults = UserDefaults(suiteName: "GoalUseCaseTests-\(UUID().uuidString)")!
    return ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
}

/// One person's week: a store on a Wednesday, goals added to its first card, and the
/// goal row's + and − as the row works them.
@MainActor
private final class GoalBench {
    let clock: TestClock
    let store: ChecklistStore
    let cardName: String
    let start: Date

    init(clock: TestClock = TestClock(2099, 3, 4)) {
        self.clock = clock
        store = makeIsolatedStore(clock: clock)
        cardName = store.selectedWeek!.categories[0].name
        start = clock.now
    }

    /// The card in the viewed week (its ID changes from week to week).
    var cardID: UUID { store.selectedWeek!.categories.first { $0.name == cardName }!.id }
    var card: Tasquel.Category? { store.selectedWeek?.categories.first { $0.name == cardName } }

    @discardableResult
    /// `unit` alone makes a custom goal ("pages"), as the store reads it.
    /// `period` .day makes a Day goal: `target` is a day's amount, on `days` days (a Week goal
    /// has no days since 2026-11-23; its `days` are dropped, as the store drops them).
    func addGoal(_ title: String, mode: TaskMode = .carryOver, target: Double, kind: GoalUnitKind? = nil,
                 unit: String = "", step: Double? = nil, days: Int? = nil, period: GoalPeriod? = nil) -> UUID {
        let id = store.addTask(categoryID: cardID, title: title, mode: mode, type: .goal)!
        store.setGoalTarget(categoryID: cardID, taskID: id, target: target, kind: kind, unit: unit)
        if step != nil || days != nil || period != nil {
            store.setGoalStep(categoryID: cardID, taskID: id, step: step, days: days, period: period)
        }
        return id
    }

    func find(_ title: String) -> (cardID: UUID, task: ChecklistTask)? {
        for card in store.selectedWeek?.categories ?? [] {
            if let task = card.tasks.first(where: { $0.title == title }) { return (card.id, task) }
        }
        return nil
    }

    func task(_ title: String) -> ChecklistTask? { find(title)?.task }
    func all(_ title: String) -> [ChecklistTask] {
        (store.selectedWeek?.categories ?? []).flatMap { $0.tasks.filter { $0.title == title } }
    }

    /// A tap on + (sign 1) or − (sign -1), as `TaskRowCard.addQuickProgress` does it: the
    /// quick step logged (`store.logGoal`: on today in the current week), never below zero.
    /// − is disabled without progress; + is hidden at the maximum.
    func tap(_ title: String, _ sign: Double = 1, times: Int = 1) {
        for _ in 0..<times {
            guard let found = find(title) else { Issue.record("no task \(title)"); return }
            let (cardID, task) = found
            let progress = task.goalProgress ?? 0
            if sign < 0 && progress <= 0 { continue }
            if sign > 0 && progress >= GoalUnitKind.maxValue { continue }
            store.logGoal(categoryID: cardID, taskID: task.id, amount: sign * task.goalStepOrAutomatic)
        }
    }

    /// The next day, the app opened on it (the week on screen follows).
    func nextDay() {
        clock.now = clock.calendar.date(byAdding: .day, value: 1, to: clock.now)!
        store.navigateToDate(clock.now)
    }

    /// Taps + until the goal is met; nil if it never is.
    func tapsToMeet(_ title: String, limit: Int = 100) -> Int? {
        var taps = 0
        while let current = self.task(title), !current.goalIsComplete {
            guard taps < limit else { return nil }
            tap(title)
            taps += 1
        }
        return self.task(title) == nil ? nil : taps
    }

    /// Looks at a week `weeks` after the first one (0: back to this week).
    func view(weeksAhead weeks: Int) { store.navigateToDate(clock.weeks(weeks, from: start)) }

    /// Time moves on a week (or more) and the app opens on the new week.
    func advance(weeks: Int = 1) {
        clock.now = clock.weeks(weeks, from: clock.now)
        store.navigateToDate(clock.now)
    }

    /// Makes the viewed later week a saved one (no longer a preview), as any edit there does.
    func saveViewedWeek() {
        store.addTask(categoryID: cardID, title: "Something else", mode: .oneTime)
    }

    /// The goal editor's Save Goal with another unit, as `TaskRowCard.saveEditedGoal` does it:
    /// the Target and Step as the editor converted them when the unit was switched
    /// (`GoalAmountInput.converted`), then the progress carried over.
    func saveEditor(_ title: String, switchingTo newKind: GoalUnitKind, unit: String = "") {
        guard let found = find(title), let oldTarget = found.task.goalTarget else { Issue.record("no goal"); return }
        let (cardID, task) = found
        let oldKind = task.goalKind
        let targetInput = GoalAmountInput(oldTarget, kind: oldKind).converted(from: oldKind, to: newKind)
        let stepInput = task.goalStep.map { GoalAmountInput($0, kind: oldKind).converted(from: oldKind, to: newKind) } ?? GoalAmountInput()
        guard let target = targetInput.positiveValue(for: newKind) else { Issue.record("target can't be saved"); return }
        let wasMet = task.goalIsComplete
        store.setGoalTarget(categoryID: cardID, taskID: task.id, target: target, kind: newKind, unit: unit)
        if let progress = task.goalProgress, (oldKind == .time) != (newKind == .time),
           var carried = GoalAmountInput(progress, kind: oldKind).converted(from: oldKind, to: newKind).value(for: newKind) {
            if wasMet, !task.isDayGoal, progress >= oldTarget - 1e-9 { carried = max(carried, target) }
            let days = task.goalDayProgress?.map { GoalUnitKind.converted($0, from: oldKind, to: newKind) }
            store.updateGoalProgress(categoryID: cardID, taskID: task.id, progress: carried, days: days)
        }
        store.setGoalStep(categoryID: cardID, taskID: task.id, step: stepInput.positiveValue(for: newKind),
                          days: task.isDayGoal ? task.goalDaysNeeded : nil, period: task.goalPeriod)
    }
}

/// Smart Add without the model: the pipeline `RulesOnlyTaskParser` runs, with `model` as
/// the model's answer (by default, just the words as a checkbox's title).
@MainActor
private func smartAdd(_ text: String, model: @escaping (String) -> ParsedTask = { ParsedTask(title: $0) }) async throws -> ParsedTask {
    try await AppleIntelligenceTaskParser.parse(text) { model($0) }
}

// MARK: - Goal Use Cases

@MainActor
struct GoalUseCaseTests {

    // MARK: 1. Quick steps reach the target

    /// Target, unit, Days (dropped: a Week goal has none since 2026-11-23, so 5 steps by
    /// ÷ 7 like 7), the + it should show, and the taps to meet it.
    @Test("Step on Auto: a day's share of the target, and that many taps meet it", arguments: [
        (70.0, GoalUnitKind.time, Int?.none, 10.0, 7),
        (67, .time, nil, 10, 7),
        (67, .time, 7, 10, 7),
        (67, .time, 5, 10, 7),
        (100, .quantity, nil, 15, 7),
        (3, .quantity, nil, 1, 3),
        (60, .time, 5, 10, 6),
        (120, .time, nil, 20, 6),
        (90, .time, nil, 15, 6),
        (150, .custom, nil, 25, 6),
        (999_999, .quantity, nil, 150_000, 7),
    ] as [(Double, GoalUnitKind, Int?, Double, Int)])
    func automaticStepReachesTarget(target: Double, kind: GoalUnitKind, days: Int?, step: Double, taps: Int) {
        let bench = GoalBench()
        bench.addGoal("Goal", target: target, kind: kind, days: days)
        let goal = bench.task("Goal")!
        #expect(goal.goalStepOrAutomatic == step)
        #expect(goal.goalDays == nil, "a Week goal has no Days")
        bench.tap("Goal", times: taps - 1)
        #expect(bench.task("Goal")?.goalIsComplete == false, "not met one tap early")
        #expect(bench.task("Goal")?.isCompleted == false)
        bench.tap("Goal")
        #expect(bench.task("Goal")?.goalIsComplete == true)
        #expect(bench.task("Goal")?.isCompleted == true)
        #expect(bench.task("Goal")?.goalProgress == min(step * Double(taps), GoalUnitKind.maxValue))
    }

    @Test("Step on Auto never takes more taps than Days, for any target and Days")
    func automaticStepNeverNeedsMoreThanDays() {
        for days in 1...7 {
            for target in [1.0, 2, 3, 5, 8, 10, 13, 20, 45, 59, 60, 61, 67, 70, 90, 100, 150, 299, 600, 1000] {
                for kind in [GoalUnitKind.quantity, .time] {
                    let step = ChecklistTask.automaticStep(forTarget: target, days: days, kind: kind)
                    let taps = Int((target / step).rounded(.up))
                    #expect(step == step.rounded(), "whole steps: \(target) over \(days)")
                    // A count of 14 or fewer goes 1 at a time (Lena's 10 jobs and Grace's 10
                    // stickers went by 2, the goals study, 2026-11-24).
                    if kind == .quantity, target <= 14 {
                        #expect(step == 1, "\(target) counted one at a time")
                        continue
                    }
                    #expect(taps <= days, "\(target) over \(days) days: +\(step) takes \(taps) taps")
                    #expect(step * Double(taps) >= target)
                }
            }
        }
    }

    @Test("A typed 15m step on a 1h goal is done in 4 taps")
    func typedStepDividesTarget() {
        let bench = GoalBench()
        bench.addGoal("Practice", target: 60, kind: .time, step: 15)
        #expect(bench.task("Practice")?.goalStepOrAutomatic == 15)
        #expect(GoalUnitKind.time.format(15) == "15m")
        #expect(bench.tapsToMeet("Practice") == 4)
        #expect(bench.task("Practice")?.goalProgress == 60)
        #expect(bench.task("Practice")?.goalFraction == "1h / 1h")
    }

    @Test("A 25m step on a 1h goal: 3 taps meet it at 1h 15m, and − walks it back to zero")
    func typedStepDoesNotDivideTarget() {
        let bench = GoalBench()
        bench.addGoal("Practice", target: 60, kind: .time, step: 25)
        bench.tap("Practice", times: 2)
        #expect(bench.task("Practice")?.goalProgress == 50)
        #expect(bench.task("Practice")?.isCompleted == false)
        bench.tap("Practice")
        #expect(bench.task("Practice")?.goalProgress == 75)
        #expect(bench.task("Practice")?.isCompleted == true)
        #expect(bench.task("Practice")?.goalFraction == "1h 15m / 1h")
        bench.tap("Practice", -1)
        #expect(bench.task("Practice")?.goalProgress == 50)
        #expect(bench.task("Practice")?.isCompleted == false)
        bench.tap("Practice", -1, times: 2)
        #expect(bench.task("Practice")?.goalProgress == 0)
    }

    // Rewritten 2026-11-23: Days left Week goals (their Auto is ÷ 7); a Day goal's Auto is its whole day.
    @Test("A Week goal's Auto step is the target ÷ 7, whatever days it's given; a Day goal's is the day's amount")
    func daysChangeTheAutomaticStep() {
        let bench = GoalBench()
        bench.addGoal("Walk", target: 100, kind: .time, days: 5)
        #expect(bench.task("Walk")?.goalStepOrAutomatic == 15)
        #expect(bench.task("Walk")?.goalDays == nil, "a Week goal's days are dropped")
        #expect(bench.tapsToMeet("Walk") == 7)
        bench.addGoal("Stretch", target: 20, kind: .time, days: 5, period: .day)
        #expect(bench.task("Stretch")?.goalStepOrAutomatic == 20, "one tap does the day")
        #expect(bench.task("Stretch")?.goalDays == 5)
    }

    @Test("A new target re-picks the automatic step")
    func newTargetNewAutomaticStep() {
        let bench = GoalBench()
        bench.addGoal("Read", target: 70)
        #expect(bench.task("Read")?.goalStepOrAutomatic == 10)
        bench.tap("Read", times: 3)
        bench.store.setGoalTarget(categoryID: bench.cardID, taskID: bench.task("Read")!.id, target: 140)
        #expect(bench.task("Read")?.goalStepOrAutomatic == 20)
        #expect(bench.task("Read")?.goalProgress == 30, "progress is kept")
        #expect(bench.tapsToMeet("Read") == 6)  // 30 → 50 … 150
    }

    // MARK: 2. + and − bounds

    @Test("− never goes below zero, even when the last step was bigger than the progress")
    func minusStopsAtZero() {
        let bench = GoalBench()
        bench.addGoal("Push-ups", target: 50, step: 5)
        bench.tap("Push-ups")
        bench.store.setGoalStep(categoryID: bench.cardID, taskID: bench.task("Push-ups")!.id, step: 10)
        bench.tap("Push-ups", -1)
        #expect(bench.task("Push-ups")?.goalProgress == 0)
        bench.tap("Push-ups", -1)  // dimmed now
        #expect(bench.task("Push-ups")?.goalProgress == 0)
        // The store refuses a negative amount outright.
        bench.store.updateGoalProgress(categoryID: bench.cardID, taskID: bench.task("Push-ups")!.id, progress: -5)
        #expect(bench.task("Push-ups")?.goalProgress == 0)
    }

    @Test("+ goes past the target, the goal stays met, and the card's ring stays full")
    func plusGoesPastTarget() {
        let bench = GoalBench()
        bench.addGoal("Meditate", target: 70, kind: .time, step: 10, days: 7)
        bench.tap("Meditate", times: 9)
        let goal = bench.task("Meditate")!
        #expect(goal.goalProgress == 90)
        #expect(goal.isCompleted)
        #expect(goal.doneShare == 1)
        #expect(goal.goalFraction == "1h 30m / 1h 10m")
        bench.tap("Meditate", -1, times: 2)
        #expect(bench.task("Meditate")?.isCompleted == true, "70 of 70 is still met")
        bench.tap("Meditate", -1)
        #expect(bench.task("Meditate")?.isCompleted == false)
    }

    @Test("+ stops at 999,999 and hides there")
    func plusStopsAtMaximum() {
        let bench = GoalBench()
        bench.addGoal("Steps", target: 999_999, step: 400_000)
        bench.tap("Steps", times: 2)
        #expect(bench.task("Steps")?.goalProgress == 800_000)
        bench.tap("Steps")
        #expect(bench.task("Steps")?.goalProgress == GoalUnitKind.maxValue)
        #expect(bench.task("Steps")?.isCompleted == true)
        bench.tap("Steps")
        #expect(bench.task("Steps")?.goalProgress == GoalUnitKind.maxValue)
    }

    // MARK: 3. Meeting the goal and un-meeting it

    @Test("Meeting and un-meeting: checked, the task's share of the card, and the card's ring")
    func meetAndUnmeet() {
        let bench = GoalBench()
        bench.addGoal("Meditate", target: 70, kind: .time, step: 10, days: 7)
        bench.store.addTask(categoryID: bench.cardID, title: "Call bank", mode: .oneTime)
        bench.tap("Meditate", times: 6)
        #expect(bench.task("Meditate")?.isCompleted == false)
        #expect(abs((bench.task("Meditate")?.doneShare ?? 0) - 6.0 / 7) < 1e-9)
        bench.tap("Meditate")
        #expect(bench.task("Meditate")?.isCompleted == true)
        #expect(bench.task("Meditate")?.doneShare == 1)
        #expect(bench.card?.tasks.count == 2)
        #expect(bench.card?.doneFraction == 0.5, "the goal's whole part of two")
        bench.tap("Meditate", -1)
        #expect(bench.task("Meditate")?.isCompleted == false)
        #expect(abs((bench.task("Meditate")?.doneShare ?? 0) - 6.0 / 7) < 1e-9)
    }

    @Test("Raising the target past the progress un-meets the goal; lowering it meets it again; progress stays")
    func targetMovesPastProgress() {
        let bench = GoalBench()
        let id = bench.addGoal("Read", target: 70, unit: "pages", step: 10)
        bench.tap("Read", times: 7)
        #expect(bench.task("Read")?.isCompleted == true)
        bench.store.setGoalTarget(categoryID: bench.cardID, taskID: id, target: 100, kind: .custom, unit: "pages")
        #expect(bench.task("Read")?.isCompleted == false)
        #expect(bench.task("Read")?.goalProgress == 70)
        #expect(abs((bench.task("Read")?.doneShare ?? 0) - 0.7) < 1e-9)
        bench.store.setGoalTarget(categoryID: bench.cardID, taskID: id, target: 50, kind: .custom, unit: "pages")
        #expect(bench.task("Read")?.isCompleted == true)
        #expect(bench.task("Read")?.goalProgress == 70)
        #expect(bench.task("Read")?.goalFraction == "70/50")
        bench.store.setGoalTarget(categoryID: bench.cardID, taskID: id, target: 70, kind: .custom, unit: "pages")
        #expect(bench.task("Read")?.isCompleted == true, "exactly met")
    }

    // MARK: 4. Switching the unit

    @Test("Count ↔ Time in the editor carries target, progress and step over (2 of 3 → 2h of 3h)")
    func countToTimeAndBack() {
        let bench = GoalBench()
        bench.addGoal("Piano", target: 3, step: 1)
        bench.tap("Piano", times: 2)
        bench.saveEditor("Piano", switchingTo: .time)
        var goal = bench.task("Piano")!
        #expect(goal.goalKind == .time)
        #expect(goal.goalTarget == 180)
        #expect(goal.goalProgress == 120)
        #expect(goal.goalStep == 60)
        #expect(goal.isCompleted == false)
        #expect(bench.tapsToMeet("Piano") == 1)
        bench.tap("Piano", -1)
        bench.saveEditor("Piano", switchingTo: .quantity)
        goal = bench.task("Piano")!
        #expect(goal.goalKind == .quantity)
        #expect(goal.goalTarget == 3)
        #expect(goal.goalProgress == 2)
        #expect(goal.goalStep == 1)
    }

    @Test("Time → count: 30m of 1h 10m by 10m becomes 0.5 of 1.17 by 0.17, and the same 4 taps finish it")
    func timeToCountWithProgress() {
        let bench = GoalBench()
        bench.addGoal("Meditate", target: 70, kind: .time, step: 10, days: 7)
        bench.tap("Meditate", times: 3)
        bench.saveEditor("Meditate", switchingTo: .quantity)
        let goal = bench.task("Meditate")!
        #expect(goal.goalTarget == 1.17)
        #expect(goal.goalProgress == 0.5)
        #expect(goal.goalStep == 0.17)
        #expect(bench.tapsToMeet("Meditate") == 4)
        // And back: whole minutes again.
        bench.saveEditor("Meditate", switchingTo: .time)
        #expect(bench.task("Meditate")?.goalTarget == 70)
        #expect(bench.task("Meditate")?.goalStep == 10)
        #expect(bench.task("Meditate")?.isCompleted == true)
    }

    @Test("A met goal stays met across a switch to or from Time")
    func metGoalStaysMetAcrossSwitch() {
        let bench = GoalBench()
        bench.addGoal("Meditate", target: 67, kind: .time)
        bench.tap("Meditate", times: 7)  // 70 of 67
        bench.saveEditor("Meditate", switchingTo: .quantity)
        #expect(bench.task("Meditate")?.isCompleted == true)
        bench.saveEditor("Meditate", switchingTo: .time)
        #expect(bench.task("Meditate")?.isCompleted == true)
    }

    @Test("Count ↔ a custom unit keeps the numbers as they are")
    func countToCustom() {
        let bench = GoalBench()
        let id = bench.addGoal("Read", target: 100, step: 20)
        bench.tap("Read", times: 2)
        bench.store.setGoalTarget(categoryID: bench.cardID, taskID: id, target: 100, kind: .custom, unit: "pages")
        let goal = bench.task("Read")!
        #expect(goal.goalUnitLabel == "pages")
        #expect(goal.goalProgress == 40)
        #expect(goal.goalStep == 20)
        #expect(goal.goalFraction == "40/100")
    }

    // MARK: 5. Into next week

    @Test("An unfinished carry-over goal comes into next week with its progress, step and unit")
    func carriedGoalKeepsProgress() {
        let bench = GoalBench()
        bench.addGoal("Meditate", mode: .carryOver, target: 70, kind: .time, step: 10, days: 7)
        bench.tap("Meditate", times: 3)
        bench.advance()
        let copy = bench.task("Meditate")
        #expect(copy?.mode == .carryOver)
        #expect(copy?.goalProgress == 30)
        #expect(copy?.goalTarget == 70)
        #expect(copy?.goalStep == 10)
        #expect(copy?.goalDays == nil, "a Week goal has no days")
        #expect(copy?.goalDayProgress == nil, "its days were last week's")
        #expect(copy?.goalKind == .time)
        #expect(copy?.isCompleted == false)
        #expect(bench.tapsToMeet("Meditate") == 4)
    }

    @Test("A met or exceeded carry-over goal doesn't come into next week")
    func metCarriedGoalStays() {
        let bench = GoalBench()
        bench.addGoal("Read", mode: .carryOver, target: 3)
        bench.addGoal("Write", mode: .carryOver, target: 3)
        bench.tap("Read", times: 3)
        bench.tap("Write", times: 5)
        bench.advance()
        #expect(bench.task("Read") == nil)
        #expect(bench.task("Write") == nil)
    }

    @Test("Next week's preview of a carry-over goal follows this week's taps, and leaves once it's met")
    func previewFollowsCarriedProgress() {
        let bench = GoalBench()
        bench.addGoal("Meditate", mode: .carryOver, target: 70, kind: .time, step: 10)
        bench.tap("Meditate", times: 3)
        bench.view(weeksAhead: 1)
        #expect(bench.task("Meditate")?.goalProgress == 30)
        bench.view(weeksAhead: 0)
        bench.tap("Meditate")
        bench.view(weeksAhead: 1)
        #expect(bench.task("Meditate")?.goalProgress == 40)
        bench.view(weeksAhead: 0)
        bench.tap("Meditate", times: 3)
        bench.view(weeksAhead: 1)
        #expect(bench.task("Meditate") == nil)
    }

    @Test("A saved next week's untouched copy follows the progress, leaves when met, comes back when un-met")
    func savedCopyFollowsCarriedProgress() {
        let bench = GoalBench()
        bench.addGoal("Meditate", mode: .carryOver, target: 70, kind: .time, step: 10)
        bench.tap("Meditate", times: 3)
        bench.view(weeksAhead: 1)
        bench.saveViewedWeek()
        bench.view(weeksAhead: 0)
        bench.tap("Meditate", times: 2)
        bench.view(weeksAhead: 1)
        #expect(bench.task("Meditate")?.goalProgress == 50)
        bench.view(weeksAhead: 0)
        bench.tap("Meditate", times: 2)
        bench.view(weeksAhead: 1)
        #expect(bench.task("Meditate") == nil, "met this week: gone from next")
        bench.view(weeksAhead: 0)
        bench.tap("Meditate", -1)
        bench.view(weeksAhead: 1)
        #expect(bench.all("Meditate").count == 1)
        #expect(bench.task("Meditate")?.goalProgress == 60)
        #expect(bench.task("Meditate")?.goalStep == 10)
    }

    @Test("A saved next week gets this week's last progress when it becomes current, even if the app skipped it")
    func finalSyncTakesLastProgress() {
        let bench = GoalBench()
        bench.addGoal("Meditate", mode: .carryOver, target: 70, kind: .time, step: 10)
        bench.tap("Meditate")
        bench.view(weeksAhead: 1)
        bench.saveViewedWeek()
        bench.view(weeksAhead: 0)
        bench.tap("Meditate", times: 4)  // 50, after next week was saved
        bench.advance(weeks: 2)  // the app isn't opened in that week
        #expect(bench.task("Meditate")?.goalProgress == 50)
        #expect(bench.all("Meditate").count == 1)
    }

    // Walk rewritten 2026-11-23: a Day goal (20 minutes on 5 days), as days are a Day goal's now.
    @Test("A repeating goal starts next week from zero, with its step and days")
    func repeatingGoalResets() {
        let bench = GoalBench()
        bench.addGoal("Meditate", mode: .repeating, target: 70, kind: .time, step: 10, days: 7)
        bench.addGoal("Walk", mode: .repeating, target: 20, kind: .time, days: 5, period: .day)
        bench.tap("Meditate", times: 7)
        bench.tap("Walk", times: 2)
        bench.advance()
        let meditate = bench.task("Meditate")
        #expect(meditate?.goalProgress == 0)
        #expect(meditate?.isCompleted == false)
        #expect(meditate?.goalStep == 10)
        #expect(meditate?.goalDays == nil, "a Week goal has no days")
        #expect(meditate?.goalTarget == 70)
        let walk = bench.task("Walk")
        #expect(walk?.goalProgress == 0)
        #expect(walk?.goalDayProgress == nil)
        #expect(walk?.goalPeriod == .day)
        #expect(walk?.goalDays == 5)
        #expect(walk?.goalStepOrAutomatic == 20)
        // A tap a day: Wednesday to Sunday is 5 days (the week starts on Monday).
        for day in 1...5 {
            bench.tap("Walk")
            #expect(bench.task("Walk")?.goalDaysMet == day)
            #expect(bench.task("Walk")?.goalIsComplete == (day == 5))
            if day < 5 { bench.nextDay() }
        }
    }

    @Test("Next week's repeating copy keeps its own progress while following a new target, step and days")
    func repeatingCopyFollowsSetup() {
        let bench = GoalBench()
        let id = bench.addGoal("Meditate", mode: .repeating, target: 70, kind: .time, step: 10, days: 7)
        bench.view(weeksAhead: 1)
        bench.tap("Meditate", times: 2)  // logged ahead, next week
        bench.view(weeksAhead: 0)
        bench.store.setGoalTarget(categoryID: bench.cardID, taskID: id, target: 100, kind: .time)
        // (Days are a Day goal's since 2026-11-23: made one, on 5 days.)
        bench.store.setGoalStep(categoryID: bench.cardID, taskID: id, step: nil, days: 5, period: .day)
        bench.view(weeksAhead: 1)
        let copy = bench.task("Meditate")
        #expect(copy?.goalProgress == 20)
        #expect(copy?.goalTarget == 100)
        #expect(copy?.goalStep == nil)
        #expect(copy?.goalDays == 5)
        #expect(copy?.goalPeriod == .day)
        #expect(copy?.isCompleted == false)
    }

    @Test("Next week's met repeating copy is re-decided when the target changes")
    func repeatingCopyReDecidedOnTarget() {
        let bench = GoalBench()
        let id = bench.addGoal("Read", mode: .repeating, target: 3)
        bench.view(weeksAhead: 1)
        bench.tap("Read", times: 3)
        #expect(bench.task("Read")?.isCompleted == true)
        bench.view(weeksAhead: 0)
        bench.store.setGoalTarget(categoryID: bench.cardID, taskID: id, target: 5)
        bench.view(weeksAhead: 1)
        #expect(bench.task("Read")?.isCompleted == false)
        #expect(bench.task("Read")?.goalProgress == 3)
    }

    // Was a bug (fixed 2026-11-20): next week's repeating copy keeps progress in the old unit when this week's goal switches to or from Time.
    @Test("A unit switch this week carries next week's logged progress over too")
    func repeatingCopyFollowsUnitSwitch() {
        let bench = GoalBench()
        bench.addGoal("Meditate", mode: .repeating, target: 70, kind: .time, step: 10, days: 7)
        bench.view(weeksAhead: 1)
        bench.tap("Meditate", times: 3)  // 30m logged next week
        bench.view(weeksAhead: 0)
        bench.saveEditor("Meditate", switchingTo: .quantity)  // 1.17 hours, by 0.17
        bench.view(weeksAhead: 1)
        let copy = bench.task("Meditate")
        #expect(copy?.goalTarget == 1.17)
        #expect(copy?.goalProgress == 0.5, "30 minutes is half an hour")
        #expect(copy?.isCompleted == false, "30 minutes of 70 isn't done")
    }

    @Test("An untouched carried copy takes a unit switch with its source's progress")
    func carriedCopyFollowsUnitSwitch() {
        let bench = GoalBench()
        bench.addGoal("Meditate", mode: .carryOver, target: 70, kind: .time, step: 10, days: 7)
        bench.tap("Meditate", times: 3)
        bench.view(weeksAhead: 1)
        bench.saveViewedWeek()
        bench.view(weeksAhead: 0)
        bench.saveEditor("Meditate", switchingTo: .quantity)
        bench.view(weeksAhead: 1)
        let copy = bench.task("Meditate")
        #expect(copy?.goalTarget == 1.17)
        #expect(copy?.goalProgress == 0.5)
        #expect(copy?.goalStep == 0.17)
        #expect(copy?.isCompleted == false)
    }

    @Test("A Just this week card's goal doesn't come next week; switched off, it comes with its progress")
    func thisWeekOnlyCardGoal() {
        let bench = GoalBench()
        bench.addGoal("Pack", mode: .carryOver, target: 10, unit: "boxes")  // +1 (14 or fewer, one at a time)
        bench.addGoal("Stretch", mode: .repeating, target: 70, kind: .time, step: 10)
        bench.tap("Pack", times: 3)
        bench.tap("Stretch", times: 2)
        bench.store.setCategoryThisWeekOnly(bench.cardID, true)
        #expect(bench.task("Pack")?.mode == .oneTime)
        bench.tap("Pack")  // progress made while it's this week only
        #expect(bench.task("Pack")?.goalProgress == 4)
        bench.view(weeksAhead: 1)
        #expect(bench.task("Pack") == nil)
        #expect(bench.task("Stretch") == nil)
        bench.view(weeksAhead: 0)
        bench.store.setCategoryThisWeekOnly(bench.cardID, false)
        #expect(bench.task("Pack")?.mode == .carryOver)
        #expect(bench.task("Stretch")?.mode == .repeating)
        bench.advance()
        #expect(bench.task("Pack")?.goalProgress == 4)
        #expect(bench.task("Pack")?.goalUnitLabel == "boxes")
        #expect(bench.task("Stretch")?.goalProgress == 0)
        #expect(bench.task("Stretch")?.goalStep == 10)
    }

    @Test("A repeating goal arriving in next week's Just this week card is one-time there and still follows")
    func repeatingGoalInLaterThisWeekOnlyCard() {
        let bench = GoalBench()
        bench.view(weeksAhead: 1)
        bench.store.setCategoryThisWeekOnly(bench.cardID, true)  // next week's card, before the goal
        bench.view(weeksAhead: 0)
        let id = bench.addGoal("Stretch", mode: .repeating, target: 70, kind: .time, step: 10)
        bench.view(weeksAhead: 1)
        #expect(bench.task("Stretch")?.mode == .oneTime)
        #expect(bench.task("Stretch")?.syncMode == .repeating)
        bench.tap("Stretch", times: 2)
        bench.view(weeksAhead: 0)
        bench.store.setGoalTarget(categoryID: bench.cardID, taskID: id, target: 140, kind: .time)
        bench.view(weeksAhead: 1)
        #expect(bench.task("Stretch")?.goalTarget == 140)
        #expect(bench.task("Stretch")?.goalProgress == 20)
    }

    // Was a bug (fixed 2026-11-20): making this week's card "Just this week" deletes next week's repeating goal copy and the progress logged on it.
    @Test("Turning Just this week on keeps a later week's copy with progress logged on it")
    func thisWeekOnlyKeepsLoggedProgress() {
        let bench = GoalBench()
        bench.addGoal("Stretch", mode: .repeating, target: 70, kind: .time, step: 10)
        bench.store.addTask(categoryID: bench.cardID, title: "Water plants", mode: .repeating)
        bench.view(weeksAhead: 1)
        bench.tap("Stretch", times: 3)  // 30m logged next week
        bench.store.toggleTask(categoryID: bench.cardID, taskID: bench.task("Water plants")!.id)  // checked next week
        bench.view(weeksAhead: 0)
        bench.store.setCategoryThisWeekOnly(bench.cardID, true)
        bench.view(weeksAhead: 1)
        #expect(bench.task("Water plants") != nil, "a checked copy is kept")
        #expect(bench.task("Stretch")?.goalProgress == 30, "a copy with progress is the user's work too")
    }

    @Test("A one-time goal brought back from last week: Carry Over keeps its progress, Repeating starts from zero")
    func bringBackPastGoal() throws {
        let bench = GoalBench()
        bench.addGoal("Read", mode: .oneTime, target: 70, unit: "pages", step: 10, days: 7)
        // (A Day goal since 2026-11-23, so it has its days.)
        bench.addGoal("Write", mode: .oneTime, target: 70, unit: "words", step: 10, days: 5, period: .day)
        bench.tap("Read", times: 3)
        bench.tap("Write", times: 3)
        let lastWeek = try #require(bench.store.selectedWeek)
        let card = try #require(lastWeek.categories.first { $0.name == bench.cardName })
        bench.advance()
        #expect(bench.task("Read") == nil)
        let read = try #require(card.tasks.first { $0.title == "Read" })
        let write = try #require(card.tasks.first { $0.title == "Write" })
        bench.store.bringIntoCurrentWeek(categoryID: card.id, taskID: read.id, fromWeekStarting: lastWeek.startDay, mode: .carryOver)
        bench.store.bringIntoCurrentWeek(categoryID: card.id, taskID: write.id, fromWeekStarting: lastWeek.startDay, mode: .repeating)
        bench.store.navigateToDate(bench.clock.now)
        #expect(bench.task("Read")?.goalProgress == 30)
        #expect(bench.task("Read")?.goalStep == 10)
        #expect(bench.task("Read")?.goalUnitLabel == "pages")
        #expect(bench.task("Write")?.goalProgress == 0)
        #expect(bench.task("Write")?.goalDays == 5)
        #expect(bench.task("Write")?.goalPeriod == .day)
        #expect(bench.task("Write")?.goalDayProgress == nil)
        #expect(bench.task("Write")?.isCompleted == false)
    }

    // MARK: 6. Goal into a checkbox or list and back

    @Test("A goal made a checkbox loses its goal; made a goal again it starts with none")
    func goalToCheckboxAndBack() {
        let bench = GoalBench()
        let id = bench.addGoal("Meditate", target: 70, kind: .time, step: 10, days: 7)
        bench.tap("Meditate", times: 3)
        bench.store.updateTaskType(categoryID: bench.cardID, taskID: id, type: .checkbox)
        var task = bench.task("Meditate")!
        #expect(task.taskType == .checkbox)
        #expect(task.isCompleted == false)
        #expect(task.goalTarget == nil && task.goalProgress == nil && task.goalStep == nil && task.goalDays == nil)
        #expect(task.goalUnitKind == nil)
        bench.store.updateTaskType(categoryID: bench.cardID, taskID: id, type: .goal)
        task = bench.task("Meditate")!
        #expect(task.taskType == .goal)
        #expect(task.goalTarget == nil)
        #expect(task.goalProgress == nil)
        #expect(task.goalKind == .quantity)
        #expect(task.isCompleted == false)
        #expect(task.doneShare == 0)
    }

    @Test("A met goal made a checkbox stays checked; a checked checkbox made a goal is unchecked")
    func completionAcrossTypes() {
        let bench = GoalBench()
        let id = bench.addGoal("Read", target: 3)
        bench.tap("Read", times: 3)
        bench.store.updateTaskType(categoryID: bench.cardID, taskID: id, type: .checkbox)
        #expect(bench.task("Read")?.isCompleted == true)
        let call = bench.store.addTask(categoryID: bench.cardID, title: "Call", mode: .carryOver)!
        bench.store.toggleTask(categoryID: bench.cardID, taskID: call)
        bench.store.updateTaskType(categoryID: bench.cardID, taskID: call, type: .goal)
        #expect(bench.task("Call")?.isCompleted == false)
        #expect(bench.task("Call")?.doneShare == 0)
    }

    @Test("A goal made a list and back keeps nothing of the goal; a list's items wait hidden under a goal")
    func goalToListAndBack() {
        let bench = GoalBench()
        let id = bench.addGoal("Trip", target: 5)
        bench.tap("Trip", times: 2)
        bench.store.updateTaskType(categoryID: bench.cardID, taskID: id, type: .list)
        #expect(bench.task("Trip")?.goalProgress == nil)
        #expect(bench.task("Trip")?.isCompleted == false)
        bench.store.addSubtask(categoryID: bench.cardID, taskID: id, title: "Tickets")
        bench.store.updateTaskType(categoryID: bench.cardID, taskID: id, type: .goal)
        let goal = bench.task("Trip")!
        #expect(goal.goalTarget == nil)
        #expect(goal.subtasks.map(\.title) == ["Tickets"], "items are kept, hidden")
        bench.store.updateTaskType(categoryID: bench.cardID, taskID: id, type: .list)
        #expect(bench.task("Trip")?.subtasks.map(\.title) == ["Tickets"])
    }

    @Test("Next week's untouched copies follow a goal made a checkbox")
    func copiesFollowTypeChange() {
        let bench = GoalBench()
        let carried = bench.addGoal("Read", mode: .carryOver, target: 3)
        let repeating = bench.addGoal("Stretch", mode: .repeating, target: 70, kind: .time)
        bench.tap("Read")
        bench.view(weeksAhead: 1)
        bench.tap("Stretch", times: 2)  // logged ahead (saves next week)
        bench.view(weeksAhead: 0)
        bench.store.updateTaskType(categoryID: bench.cardID, taskID: carried, type: .checkbox)
        bench.store.updateTaskType(categoryID: bench.cardID, taskID: repeating, type: .checkbox)
        bench.view(weeksAhead: 1)
        #expect(bench.task("Read")?.taskType == .checkbox)
        #expect(bench.task("Read")?.goalProgress == nil)
        #expect(bench.task("Stretch")?.taskType == .checkbox)
        #expect(bench.task("Stretch")?.goalProgress == nil)
        #expect(bench.task("Stretch")?.isCompleted == false)
    }

    // MARK: 7. Smart Add amounts

    /// Words → target, unit kind, unit name, step, days, mode, period. An amount a day is a Day
    /// goal (the day's amount on its days, 2026-11-23); sessions and amounts for the week stay
    /// Week goals, with no days.
    @Test("Smart Add turns amounts into a Week goal and its step, or a Day goal and its days", arguments: [
        ("meditate 10 min daily", 10.0, GoalUnitKind.time, "", Double?.none, Int?.some(7), TaskMode.repeating, GoalPeriod?.some(.day)),
        ("gym 3 times 45 min", 135, .time, "", 45, nil, .oneTime, nil),
        ("read 20 pages a day", 20, .custom, "pages", nil, 7, .repeating, .day),
        ("run 5 km 3x a week", 15, .custom, "km", 5, nil, .repeating, nil),
        ("drink water 8 glasses daily", 8, .custom, "glasses", nil, 7, .repeating, .day),
        ("do 100 pushups", 100, .custom, "pushups", nil, nil, .oneTime, nil),
        ("practice piano 2 hours", 120, .time, "", nil, nil, .oneTime, nil),
        ("yoga 30 min on weekdays", 30, .time, "", nil, 5, .repeating, .day),
        ("practice piano 30 min Mon, Wed, Fri", 30, .time, "", nil, 3, .repeating, .day),
        ("swim 45 min twice a week", 90, .time, "", 45, nil, .repeating, nil),
        ("run 3 times 5 km", 15, .custom, "km", 5, nil, .oneTime, nil),
        ("read 1.5 hours daily", 90, .time, "", nil, 7, .repeating, .day),
    ] as [(String, Double, GoalUnitKind, String, Double?, Int?, TaskMode, GoalPeriod?)])
    func smartAddAmounts(text: String, target: Double, kind: GoalUnitKind, unit: String, step: Double?, days: Int?,
                         mode: TaskMode, period: GoalPeriod?) async throws {
        let parsed = try await smartAdd(text)
        #expect(parsed.type == .goal)
        #expect(parsed.goalTarget == target)
        #expect(parsed.goalKind == kind)
        #expect(parsed.goalUnit == unit)
        #expect(parsed.goalStep == step)
        #expect(parsed.goalDays == days)
        #expect(parsed.goalPeriod == period)
        #expect(parsed.mode == mode)

        // Added: a Week goal's + finishes it in its sessions (or a week's share of taps); a Day
        // goal's one + does today, one of its days.
        let bench = GoalBench()
        let id = try #require(bench.store.addParsedTask(parsed, categoryID: bench.cardID))
        let title = try #require(bench.card?.tasks.first { $0.id == id }?.title)
        let added = try #require(bench.task(title))
        #expect(added.goalTarget == target)
        #expect(added.goalStep == step)
        #expect(added.goalDays == days)
        #expect(added.goalPeriod == period)
        #expect(added.goalKind == kind)
        if period == .day {
            // One tap does a day, or for a few things a day, one of them (8 glasses: 8 taps;
            // the conflicts study, 2026-11-25).
            let taps = kind != .time && target <= 14 ? Int(target) : 1
            bench.tap(title, times: taps)
            #expect(bench.task(title)?.goalDaysMet == 1, "\(taps) taps do a day")
            #expect(bench.task(title)?.goalIsComplete == false)
            // Added on a Wednesday: no more than the 5 days left (the goals study, 2026-11-23),
            // and of planned days only the ones left (Wed, Fri of Mon, Wed, Fri; the conflicts study).
            let needed = bench.task(title)?.goalDaysNeeded ?? 0
            #expect(needed <= min(days ?? 7, 5))
            #expect(bench.task(title)?.goalFraction == "1/\(needed) \(needed == 1 ? "day" : "days")")
        } else if let step {
            #expect(bench.tapsToMeet(title) == Int((target / step).rounded(.up)), "one tap a session")
        } else {
            #expect((bench.tapsToMeet(title) ?? 99) <= 7, "Auto: at most a tap a day (a friendly step: 2 hours by 20m)")
        }
    }

    @Test("Smart Add's titles for amounts")
    func smartAddTitles() async throws {
        #expect(try await smartAdd("meditate 10 min daily").title == "Meditate")
        #expect(try await smartAdd("gym 3 times 45 min").title == "Gym")
        #expect(try await smartAdd("read 20 pages a day").title == "Read")
        #expect(try await smartAdd("run 5 km 3x a week").title == "Run")
        #expect(try await smartAdd("drink water 8 glasses daily").title == "Drink water")
        #expect(try await smartAdd("do 100 pushups").title == "Pushups")
    }

    // Rewritten 2026-11-23: a day's amount is a Day goal now, whatever the model's total.
    @Test("A model's amount for \"10 min daily\" (the day's or the week's) gives way to a Day goal of 10m: the rules win")
    func modelsDailyAmountReplaced() async throws {
        for modelTarget in [10.0, 70] {
            let parsed = try await smartAdd("meditate 10 min daily") { _ in
                ParsedTask(title: "Meditate", type: .goal, mode: .repeating, goalTarget: modelTarget, goalKind: .time)
            }
            #expect(parsed.goalTarget == 10)
            #expect(parsed.goalStep == nil)
            #expect(parsed.goalDays == 7)
            #expect(parsed.goalPeriod == .day)
        }
    }

    @Test("\"pushups 100\" (the number after the word) isn't read by the rules: a checkbox, left to the model")
    func trailingNumberIsNotAnAmount() async throws {
        let parsed = try await smartAdd("pushups 100")
        #expect(parsed.type == .checkbox)
        #expect(parsed.goalTarget == nil)
        let modelGoal = try await smartAdd("pushups 100") { _ in
            ParsedTask(title: "Pushups", type: .goal, goalTarget: 100, goalKind: .custom, goalUnit: "pushups")
        }
        #expect(modelGoal.goalTarget == 100, "a model's goal is kept: the words have a number")
    }

    // Was a bug (fixed 2026-11-20): an amount in two parts ("1 hour 30 minutes", "1h 30m") keeps only the first part.
    @Test("Hours and minutes together are one amount", arguments: [
        ("practice piano 1 hour 30 minutes daily", 90.0, Int?.some(7), GoalPeriod?.some(.day)),
        ("practice piano 1h 30m daily", 90, 7, .day),
        ("practice piano 1 hr 15 min", 75, nil, nil),
    ] as [(String, Double, Int?, GoalPeriod?)])
    func hoursAndMinutesTogether(text: String, target: Double, days: Int?, period: GoalPeriod?) async throws {
        let parsed = try await smartAdd(text)
        #expect(parsed.goalKind == .time)
        #expect(parsed.goalTarget == target)
        #expect(parsed.goalStep == nil)
        #expect(parsed.goalDays == days)
        #expect(parsed.goalPeriod == period)
        #expect(parsed.title == "Practice piano")
    }

    // Was a bug (fixed 2026-11-20): an amount with a thousands separator ("10,000 steps") isn't read, so a day's amount isn't made the week's.
    @Test("\"walk 10,000 steps a day\" is a Day goal of 10,000 steps on 7 days")
    func thousandsSeparator() async throws {
        let rules = try await smartAdd("walk 10,000 steps a day")
        #expect(rules.type == .goal)
        #expect(rules.goalTarget == 10_000)
        #expect(rules.goalStep == nil)
        #expect(rules.goalUnit == "steps")
        #expect(rules.goalDays == 7)
        #expect(rules.goalPeriod == .day)
        // What a phone gives: the model's 10,000 (one day's) is the day's amount.
        let withModel = try await smartAdd("walk 10,000 steps a day") { _ in
            ParsedTask(title: "Walk", type: .goal, mode: .repeating, goalTarget: 10_000, goalKind: .custom, goalUnit: "steps")
        }
        #expect(withModel.goalTarget == 10_000)
        #expect(withModel.goalPeriod == .day)
        // Without the comma it works.
        let plain = try await smartAdd("walk 10000 steps a day")
        #expect(plain.goalTarget == 10_000)
    }

    // Was a bug (fixed 2026-11-20): a decimal amount of a named unit ("2.5 km") isn't read; "daily" then makes a goal of 7.
    @Test("\"run 2.5 km daily\" is a Day goal of 2.5 km on 7 days")
    func decimalNamedUnit() async throws {
        let parsed = try await smartAdd("run 2.5 km daily")
        #expect(parsed.goalTarget == 2.5)
        #expect(parsed.goalKind == .custom)
        #expect(parsed.goalUnit == "km")
        #expect(parsed.goalStep == nil)
        #expect(parsed.goalDays == 7)
        #expect(parsed.goalPeriod == .day)
        // What a phone gives: the model's 2.5 km (one day's) is the day's amount.
        let withModel = try await smartAdd("run 2.5 km daily") { _ in
            ParsedTask(title: "Run", type: .goal, mode: .repeating, goalTarget: 2.5, goalKind: .custom, goalUnit: "km")
        }
        #expect(withModel.goalTarget == 2.5)
        // A whole number works.
        #expect(try await smartAdd("run 3 km daily").goalTarget == 3)
    }

    // Was a bug (fixed 2026-11-20): Smart Add keeps fractional minutes ("1.5 min"), so + shows "+2m" but adds 1.5, and the total jumps 2, 3, 5, 6, 8.
    @Test("Smart Add keeps time goals to whole minutes, so + adds what it says")
    func smartAddWholeMinutes() async throws {
        let parsed = try await smartAdd("plank 1.5 min daily")
        let bench = GoalBench()
        let id = try #require(bench.store.addParsedTask(parsed, categoryID: bench.cardID))
        let title = try #require(bench.card?.tasks.first { $0.id == id }?.title)
        let goal = try #require(bench.task(title))
        #expect(goal.goalKind == .time)
        let step = goal.goalStepOrAutomatic
        #expect(step == step.rounded(), "a step of whole minutes")
        #expect((goal.goalTarget ?? 0) == (goal.goalTarget ?? 0).rounded(), "a target of whole minutes")
        // What the row shows: three taps of its + should show three of its steps.
        bench.tap(title, times: 3)
        let shownStep = GoalUnitKind.time.format(step)  // "+2m" on the button
        let shownAfterThree = GoalUnitKind.time.format(bench.task(title)?.goalProgress ?? 0)
        #expect(shownAfterThree == GoalUnitKind.time.format(3 * Double(Int(step.rounded()))),
                "+\(shownStep) three times shows \(shownAfterThree)")
    }

    // MARK: 8. Tiny and huge values

    @Test("Ten 0.1 steps meet a target of 1 on the tenth tap, and ten − taps make exactly 0")
    func tenthsMeetOne() {
        let bench = GoalBench()
        bench.addGoal("Water", target: 1, unit: "litres", step: 0.1)
        bench.tap("Water", times: 9)
        #expect(bench.task("Water")?.isCompleted == false)
        #expect(bench.task("Water")?.goalFraction == "0.9/1")
        bench.tap("Water")
        #expect(bench.task("Water")?.goalProgress == 1)
        #expect(bench.task("Water")?.isCompleted == true)
        bench.tap("Water", -1, times: 10)
        #expect(bench.task("Water")?.goalProgress == 0)
        #expect(bench.task("Water")?.doneShare == 0)
    }

    @Test("0.25, 0.3 and 0.05 steps land on their targets without dust")
    func otherFractions() {
        let bench = GoalBench()
        bench.addGoal("A", target: 1, step: 0.25)
        bench.addGoal("B", target: 0.9, step: 0.3)
        bench.addGoal("C", target: 0.35, step: 0.05)
        #expect(bench.tapsToMeet("A") == 4)
        #expect(bench.tapsToMeet("B") == 3)
        #expect(bench.tapsToMeet("C") == 7)
        bench.tap("B", -1, times: 3)
        #expect(bench.task("B")?.goalProgress == 0)
    }

    @Test("A target under 1 on Auto steps by 1: one tap meets it")
    func tinyTargetAutomaticStep() {
        let bench = GoalBench()
        bench.addGoal("Half", target: 0.5)
        #expect(bench.task("Half")?.goalStepOrAutomatic == 1)
        #expect(bench.tapsToMeet("Half") == 1)
        #expect(bench.task("Half")?.goalFraction == "1/0.5")
    }

    @Test("Amounts over 999,999 are capped: target, step and progress")
    func hugeValuesCapped() {
        let bench = GoalBench()
        let id = bench.addGoal("Big", target: 2_000_000, step: 5_000_000)
        let goal = bench.task("Big")!
        #expect(goal.goalTarget == GoalUnitKind.maxValue)
        #expect(goal.goalStep == GoalUnitKind.maxValue)
        bench.tap("Big")
        #expect(bench.task("Big")?.goalProgress == GoalUnitKind.maxValue)
        #expect(bench.task("Big")?.isCompleted == true)
        bench.store.updateGoalProgress(categoryID: bench.cardID, taskID: id, progress: .infinity)
        #expect(bench.task("Big")?.goalProgress == GoalUnitKind.maxValue, "infinity is refused")
        #expect(GoalUnitKind.time.format(GoalUnitKind.maxValue) == "16666h 39m")
        #expect(GoalUnitKind.quantity.format(GoalUnitKind.maxValue) == "999,999" || GoalUnitKind.quantity.format(GoalUnitKind.maxValue) == "999999")
    }

    @Test("Time shows whole minutes and hours: 59m, 1h, 1h 1m, 10h; small time targets step by whole minutes")
    func minutesAndHours() {
        #expect(GoalUnitKind.time.format(59) == "59m")
        #expect(GoalUnitKind.time.format(60) == "1h")
        #expect(GoalUnitKind.time.format(61) == "1h 1m")
        #expect(GoalUnitKind.time.format(600) == "10h")
        let bench = GoalBench()
        bench.addGoal("Floss", target: 5, kind: .time)
        #expect(bench.task("Floss")?.goalStepOrAutomatic == 1)
        #expect(bench.tapsToMeet("Floss") == 5)
        bench.addGoal("Stretch", target: 10, kind: .time)
        #expect(bench.task("Stretch")?.goalStepOrAutomatic == 2)
        #expect(bench.tapsToMeet("Stretch") == 5, "10m over 7 days: +2m, 5 taps (whole minutes)")
    }

    @Test("A goal saved with Days outside 1–7 reads as 7 days")
    func oddDaysRead() throws {
        let json = #"{"title":"Read","taskType":"goal","goalTarget":70,"goalDays":9}"#
        let task = try JSONDecoder().decode(ChecklistTask.self, from: Data(json.utf8))
        #expect(task.goalDays == nil)
        #expect(task.goalStepOrAutomatic == 10)
    }
}
