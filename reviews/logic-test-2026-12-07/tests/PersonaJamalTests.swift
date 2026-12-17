//
//  PersonaJamalTests.swift
//  TasquelTests
//
//  /logic-test, 2026-12-07, on Tasquel 1.3 (release-1.3 at f52ac0e plus uncommitted work).
//  Jamal's weeks through the store. The harness is shared and not to be changed:
//  LogicTestHarness.swift (LogicPhone: the phone, pass(days:), comeBack(), fly(to:), relaunch(),
//  pressReturn, addTyped, smartAdd(model:), check) and LogicTest13Harness.swift (1.3's controls,
//  check13, checkAll, checkAllSurvivesRelaunch, checkKept). Your own helpers go in this file,
//  inside `private extension LogicPhone` or `JamalLife`, so another tester's file can run beside it.
//
//  Scenarios 1 and 2 overlap in time (Sep 7 → Oct 11 and Sep 14 → Oct 25), so they are one
//  timeline (`autumn()`) whose steps are checked only for the scenario that's live.
//

import Testing
import Foundation
@testable import Tasquel

/// Jamal's life as one timeline: each scenario replays the ones before it (checks off, so a
/// failure is reported once, by the scenario it belongs to) and then lives its own steps with
/// checks on. Day one: noon, Mon Sep 7, 2099, New York.
@MainActor
final class JamalLife {
    let phone = LogicPhone(clock: TestClock(2099, 9, 7))
    /// The scenario whose steps are checked (0: none).
    var liveScenario = 0
    var live: Bool { liveScenario != 0 }
    var s: ChecklistStore { phone.store }

    /// After every step: every invariant (only while this scenario is the live one).
    /// How many times every invariant was checked in the live scenario.
    var checksRun = 0
    func step(_ name: String, _ sc: Int, sourceLocation: SourceLocation = #_sourceLocation) {
        if liveScenario == sc { checksRun += 1; phone.checkAll(name, sourceLocation: sourceLocation) }
    }
    /// The typed-words check, for the live scenario only.
    func kept(_ sc: Int, _ typed: String, _ placed: (id: UUID, weekStart: DayKey)?, _ name: String,
              sourceLocation: SourceLocation = #_sourceLocation) {
        if liveScenario == sc { phone.checkKept(typed: typed, placed, name, sourceLocation: sourceLocation) }
    }
    func expect(_ sc: Int, _ ok: Bool, _ message: @autoclosure () -> String, sourceLocation: SourceLocation = #_sourceLocation) {
        if liveScenario == sc { #expect(ok, "\(message())", sourceLocation: sourceLocation) }
    }
    func log(_ sc: Int, _ text: String) { if liveScenario == sc { print("JAMAL S\(sc) \(phone.today): \(text)") } }

    /// The viewed week, card by card, for the log.
    func dump(_ sc: Int, _ label: String) {
        guard liveScenario == sc else { return }
        var out = "JAMAL \(phone.today) [\(label)] week of \(phone.week.startDay)\(s.isCurrentWeek(phone.week) ? " (this week)" : "")\n"
        for card in phone.week.categories where !card.tasks.isEmpty {
            out += "  \(card.name)\(card.isThisWeekOnly ? " (just this week)" : ""):\n"
            for t in card.tasks {
                var bits: [String] = [String(describing: t.mode), String(describing: t.taskType)]
                if let d = t.expiresOn { bits.append("date \(d)") }
                if let r = t.dateRepeat { bits.append("repeats \(r)") }
                if let d = t.dayOfWeek { bits.append("day \(d)") }
                if let m = t.timeOfDay { bits.append("time \(m / 60):\(String(format: "%02d", m % 60)) alert \(t.alertMinutesBefore.map(String.init) ?? "none")") }
                if t.isPinned { bits.append("pinned") }
                if t.isCompleted { bits.append("DONE") }
                if t.taskType == .goal { bits.append("goal \(t.goalProgress ?? 0)/\(t.goalTarget ?? 0) \(t.goalUnit ?? "")\(t.isDayGoal ? " day \(t.goalDaysMet)/\(t.goalDaysNeeded)" : "")\(t.goalLimit == true ? " limit" : "")") }
                if t.taskType == .list { bits.append(t.isListFolded ? "folded" : "open") }
                if let o = t.offeredDate { bits.append("offered \(o.day)") }
                if let l = t.link { bits.append("link \(l.host() ?? "")") }
                if t.skipsCancelLink { bits.append("skips cancel link") }
                if t.carriedFrom != nil { bits.append("carried") }
                if t.repeatsFrom != nil { bits.append("repeats from") }
                if t.isUserEdited { bits.append("edited") }
                if let m = t.modeBeforeThisWeekOnly { bits.append("remembers \(m.mode)") }
                out += "    “\(t.title)” \(bits.joined(separator: ", "))\n"
                for item in t.subtasks { out += "       - \(item.isCompleted ? "[x]" : "[ ]") \(item.title)\(item.checkNumber.map { " #\($0)" } ?? "")\n" }
            }
        }
        print(out)
    }
    func dumpAlerts(_ sc: Int) {
        guard liveScenario == sc else { return }
        print("JAMAL \(phone.today) alerts (\(s.timeAlerts.count)): " + s.timeAlerts.map { "\($0.day) \(hm($0.moment)) \($0.title)\($0.id.hasPrefix("snooze|") ? " (snoozed)" : "")" }.joined(separator: "; "))
    }
    func hm(_ date: Date) -> String {
        let c = phone.clock.calendar.dateComponents([.hour, .minute], from: date)
        return "\(c.hour!):\(String(format: "%02d", c.minute!))"
    }

    // MARK: Helpers

    /// Checks a task off if it isn't already (its checkbox).
    func done(_ prefix: String, _ card: String) {
        if let t = phone.find(prefix, in: card), !t.isCompleted { phone.tick(prefix, in: card) }
    }
    /// A goal set up as the row does: Add Task with Goal picked, the Set row's target (with a
    /// unit), then the editor's Save Goal (step, Week | Day, planned days, Aim).
    @discardableResult
    func goal(_ title: String, in card: String, mode: TaskMode, target: Double, unit: String = "",
              kind: GoalUnitKind? = nil, day: Bool = false, weekdays: [Int]? = nil, limit: Bool = false) -> UUID? {
        guard let placed = phone.addTyped(title, in: card, type: .goal, mode: mode) else { return nil }
        s.setGoalTarget(categoryID: phone.cardID(card), taskID: placed.id, target: target, kind: kind, unit: unit)
        if day || limit || weekdays != nil {
            s.setGoalStep(categoryID: phone.cardID(card), taskID: placed.id, step: nil, days: nil,
                          period: day ? .day : nil, weekdays: weekdays, limit: limit)
        }
        return placed.id
    }
    /// A list with its items, as Add Task (List picked) then Add Item.
    func list(_ title: String, in card: String, mode: TaskMode, items: [String]) {
        phone.addTyped(title, in: card, type: .list, mode: mode)
        for item in items { phone.addItem(item, to: title, in: card) }
    }
    /// Last week (the week before today's), as saved: its tasks and how many count as done
    /// for the rating (checked, or a goal met / a limit kept).
    func lastWeekCounts() -> (tasks: Int, done: Int, detail: String) {
        let start = s.weekStartDay(containing: phone.clock.now).adding(days: -7)
        guard let week = s.weeks.first(where: { $0.startDay == start }) else { return (0, 0, "no week \(start)") }
        let tasks = week.categories.flatMap(\.tasks)
        let done = tasks.filter { $0.isCompleted || ($0.taskType == .goal && $0.goalWasMet) }
        let detail = tasks.map { t -> String in
            let kind = t.repeatsFrom != nil ? "repeat-copy" : t.carriedFrom != nil ? "carried" : "own"
            let isDone = t.isCompleted || (t.taskType == .goal && t.goalWasMet)
            return "\(t.title)[\(kind) \(t.mode) \(t.taskType)\(t.goalLimit == true ? " limit \(t.goalProgress ?? 0)" : "")]=\(isDone ? "done" : "no")"
        }.joined(separator: ", ")
        return (tasks.count, done.count, "week \(start): " + detail)
    }
    func askedOn(_ day: DayKey) -> Bool { phone.ratingAsks.contains(day) }

    // MARK: Scenarios 1 and 2: Sep 7 → Oct 25 (one timeline)

    /// Five good weeks and the rating ask (S1), and the meet bag from Sep 14 (S2).
    func autumn() {
        let p = phone
        // Mon Sep 7: Jamal sets up his first week (the first launch of 1.3: no ask in it).
        p.addTyped("Grade period 2 quizzes", in: "Work", mode: .repeating)
        p.addTyped("Lesson plan Reconstruction", in: "Work")
        p.addTyped("Email parents about the field trip", in: "Work", mode: .oneTime)
        p.addTyped("Copy unit test", in: "Work")
        p.addTyped("Grade DBQ essays", in: "Work")
        p.addTyped("Practice plan", in: "Fitness", mode: .repeating)
        p.addTyped("Order team shirts", in: "Fitness")
        goal("Weekly miles", in: "Fitness", mode: .repeating, target: 20, unit: "miles")
        goal("Coffee", in: "Fitness", mode: .repeating, target: 14, unit: "cups", limit: true)
        list("Groceries", in: "Errands", mode: .carryOver, items: ["Milk", "Eggs", "Oats"])
        step("S1, step 1: week one set up", 1)
        dump(1, "S1 week one")
        expect(1, p.ratingAsks.isEmpty, "asked on a version's first launch")

        // Tue–Sun: a good week, something done every day.
        p.pass(days: 1); done("Grade period", "Work"); done("Practice", "Fitness"); step("S1, step 2: Tue", 1)
        p.pass(days: 1); done("Lesson plan", "Work"); p.typeAmount(6, "Weekly", in: "Fitness"); step("S1, step 3: Wed", 1)
        p.pass(days: 1); done("Email parents", "Work"); p.relaunch(); step("S1, step 4: Thu, relaunched", 1)
        p.pass(days: 1); done("Grade DBQ", "Work"); p.typeAmount(8, "Weekly", in: "Fitness"); step("S1, step 5: Fri", 1)
        p.pass(days: 1); done("Order team", "Fitness"); step("S1, step 6: Sat", 1)
        p.pass(days: 1); done("Groceries", "Errands"); p.typeAmount(6, "Weekly", in: "Fitness"); step("S1, step 7: Sun", 1)
        log(1, "after week one: active days \(s.ratingActiveDays), asks \(p.ratingAsks)")

        // Mon Sep 14: week two. Last Week opens by itself (no ask on a Monday either way).
        let r2 = p.pass(days: 1)
        expect(1, r2 != nil, "Last Week didn't open by itself on Mon Sep 14")
        expect(1, !askedOn(p.today), "asked on Monday Sep 14")
        step("S1, step 8: Mon Sep 14", 1)
        let c2 = lastWeekCounts(); log(1, "rating's count of last week: \(c2.done)/\(c2.tasks) — \(c2.detail)")
        p.addTyped("Lesson plan Industrial Revolution", in: "Work")
        p.addTyped("Bus form for Saturday meet", in: "Fitness", mode: .oneTime)
        p.addTyped("Enter progress grades", in: "Work", mode: .oneTime)
        // S2: the meet bag, a repeating list, checked item by item before each Saturday meet.
        list("Meet bag", in: "Fitness", mode: .repeating, items: ["Spikes", "Bib pins", "Water", "First aid kit", "Cones", "Stopwatch"])
        step("S2, step 1: Meet bag made", 2)
        dump(2, "S2 meet bag made")

        // Tue–Fri of week two.
        p.pass(days: 1); done("Grade period", "Work"); done("Practice", "Fitness"); step("S1, step 9: Tue Sep 15", 1)
        expect(1, p.ratingAsks.isEmpty, "asked with only one past week")
        p.pass(days: 1); done("Lesson plan Industrial", "Work"); p.typeAmount(10, "Weekly", in: "Fitness"); step("S1, step 10: Wed", 1)
        p.pass(days: 1); done("Copy unit", "Work"); done("Enter progress", "Work"); step("S1, step 11: Thu", 1)
        // Fri night, packing for the meet: the bag in one order.
        p.pass(days: 1)
        checkItemsInOrder(["Water", "Spikes", "Cones"], sc: 2, label: "Fri Sep 18")
        done("Bus form", "Fitness")
        // Sat: the rest at the bus.
        p.pass(days: 1, hour: 6)
        checkItemsInOrder(["Bib pins", "First aid kit", "Stopwatch"], sc: 2, label: "Sat Sep 19")
        let bag = p.find("Meet bag", in: "Fitness")
        expect(2, bag?.isCompleted == true, "the meet bag with every item checked isn't checked off")
        p.typeAmount(10, "Weekly", in: "Fitness")
        step("S1, step 12: Sat Sep 19", 1)
        p.pass(days: 1); step("S1, step 13: Sun Sep 20 (no changes)", 1)

        // Week three: Jamal doesn't open the app Monday. Tue Sep 22, 7 AM: Last Week opens by
        // itself, so no ask on that open (it waits for the next).
        let c3before = lastWeekCounts()
        let r3 = p.pass(days: 2, hour: 7)
        log(1, "Tue Sep 22 7 AM: rollup \(r3 != nil), asks \(p.ratingAsks), active days \(s.ratingActiveDays); last week \(c3before.done)/\(c3before.tasks) — \(c3before.detail)")
        expect(1, r3 != nil, "Last Week didn't open on the first open of week three")
        expect(1, !askedOn(p.today), "asked on the open Last Week opened itself")
        step("S1, step 14: Tue Sep 22, 7 AM, Last Week", 1)
        // S2: the bag came back with its checks (a repeating list): log it.
        let bag3 = p.find("Meet bag", in: "Fitness")
        log(2, "Sep 22: the bag came back \(bag3?.isCompleted == true ? "checked off" : "not checked off"), shown \(p.shownItems("Meet bag", in: "Fitness")), numbers \(bag3?.subtasks.map { $0.checkNumber.map(String.init) ?? "-" } ?? [])")
        dump(2, "S2 week three bag")
        // S2: next week saved ahead (the bus form for the Sep 26 meet's week after) before checking.
        p.view(weeksAhead: 1)
        p.addTyped("Invitational entry fee", in: "Fitness", mode: .oneTime)
        p.viewToday()
        step("S2, step 2: next week saved ahead", 2)
        // S2: Uncheck All to start this week's bag over (it came back checked).
        p.uncheckAll("Meet bag", in: "Fitness")
        expect(2, p.shownItems("Meet bag", in: "Fitness") == ["Spikes", "Bib pins", "Water", "First aid kit", "Cones", "Stopwatch"],
               "after Uncheck All the bag isn't in its own order: \(p.shownItems("Meet bag", in: "Fitness"))")
        step("S2, step 3: Uncheck All on Tue", 2)
        // Still 7 AM, same open: a permission-slip task typed by mistake, deleted, Undo; he
        // switches apps and comes back within the minute: no ask.
        p.addTyped("Permission slips", in: "Work", mode: .oneTime)
        p.delete("Permission slips", in: "Work")
        p.undo()
        p.comeBack()
        expect(1, !askedOn(p.today), "asked within a minute of an Undo")
        step("S1, step 15: Tue 7 AM, Undo", 1)
        // 9 AM: the next open asks (Tuesday, after a good week).
        p.pass(days: 0, hour: 9)
        expect(1, askedOn(p.today), "no ask on Tue Sep 22, 9 AM, after a good week (asks \(p.ratingAsks), active days \(s.ratingActiveDays))")
        step("S1, step 16: Tue 9 AM, the ask", 1)
        done("Grade period", "Work"); done("Practice", "Fitness")
        // S2: this week's bag in another order; does next week's saved copy follow?
        p.pass(days: 2)
        checkItemsInOrder(["Cones", "First aid kit", "Spikes"], sc: 2, label: "Thu Sep 24")
        compareNextWeeksBag(label: "Thu Sep 24, saved next week")
        p.pass(days: 1)
        p.typeAmount(20, "Weekly", in: "Fitness"); done("Lesson plan", "Work"); done("Delete", "Work")
        p.pass(days: 1, hour: 6)
        checkItemsInOrder(["Stopwatch", "Water", "Bib pins"], sc: 2, label: "Sat Sep 26")
        compareNextWeeksBag(label: "Sat Sep 26, saved next week")
        step("S1, step 17: Sat Sep 26", 1)
        // Sun Sep 27: Uncheck All after the meet, so next week starts empty; then Undo.
        p.pass(days: 1)
        p.uncheckAll("Meet bag", in: "Fitness")
        p.view(weeksAhead: 1)
        let afterUncheck = p.find("Meet bag", in: "Fitness")
        expect(2, afterUncheck.map { !$0.isCompleted && $0.subtasks.allSatisfy { !$0.isCompleted } } == true,
               "Uncheck All on Sunday: next week's saved bag kept its checks \(afterUncheck?.subtasks.map { "\($0.title)\($0.isCompleted ? "✓" : "")" } ?? [])")
        p.viewToday()
        step("S2, step 4: Uncheck All on Sunday", 2)
        p.undo()
        expect(2, p.find("Meet bag", in: "Fitness")?.isCompleted == true, "Undo of Uncheck All didn't put the checks back")
        p.view(weeksAhead: 1)
        let afterUndo = p.find("Meet bag", in: "Fitness")
        expect(2, afterUndo?.isCompleted == true, "Undo of Uncheck All: next week's saved bag didn't get its checks back")
        p.viewToday()
        step("S2, step 5: Undo", 2)
        // He does want it empty for next week: Uncheck All again, no Undo.
        p.uncheckAll("Meet bag", in: "Fitness")
        step("S2, step 6: Uncheck All again", 2)

        // Week four (Sep 28). Mon: Last Week.
        p.pass(days: 1)
        let c4 = lastWeekCounts(); log(1, "rating's count of last week: \(c4.done)/\(c4.tasks) — \(c4.detail)")
        if let roll = p.lastRollUp {
            log(2, "Last Week on Mon Sep 28: done \(roll.done.map(\.task.title)); the bag, checked off Saturday and unchecked Sunday, is \(roll.done.contains { $0.task.title == "Meet bag" } ? "" : "not ")in Done")
        }
        // A checked item deleted while next week is saved: does next week's copy lose it too?
        p.view(weeksAhead: 1); p.addTyped("Regionals hotel", in: "Fitness", mode: .oneTime); p.viewToday()
        step("S1, step 18: Mon Sep 28", 1)
        // S2: an item added between checks, a checked item deleted, Sort Checked Items off/on.
        p.pass(days: 2)
        checkItemsInOrder(["Bib pins", "Spikes"], sc: 2, label: "Wed Sep 30")
        p.addItem("Safety pins", to: "Meet bag", in: "Fitness")
        let afterAdd = p.shownItems("Meet bag", in: "Fitness")
        log(2, "after adding Safety pins: \(afterAdd)")
        expect(2, afterAdd.firstIndex(of: "Safety pins").map { $0 < afterAdd.firstIndex(of: "Spikes")! } == true,
               "a new item went among the checked: \(afterAdd)")
        checkItemsInOrder(["Water"], sc: 2, label: "Wed Sep 30 after add")
        if let bag = p.find("Meet bag", in: "Fitness"), let pins = bag.subtasks.first(where: { $0.title == "Bib pins" }) {
            s.deleteSubtask(categoryID: p.cardID("Fitness"), taskID: bag.id, subtaskID: pins.id)
        }
        log(2, "after deleting Bib pins (checked): \(p.shownItems("Meet bag", in: "Fitness"))")
        p.view(weeksAhead: 1)
        let nextItems = p.find("Meet bag", in: "Fitness")?.subtasks.map { "\($0.title)\($0.isCompleted ? "✓" : "")" } ?? []
        p.viewToday()
        log(2, "next week's saved bag after the delete: \(nextItems)")
        expect(2, !nextItems.contains { $0.hasPrefix("Bib pins") }, "next week's saved bag kept the deleted, checked “Bib pins”: \(nextItems)")
        step("S2, step 7: item added and deleted", 2)
        s.setSortsCheckedItems(false)
        log(2, "Sort Checked Items off: \(p.shownItems("Meet bag", in: "Fitness"))")
        expect(2, p.shownItems("Meet bag", in: "Fitness") == p.find("Meet bag", in: "Fitness")!.subtasks.map(\.title),
               "Sort Checked Items off: not in the saved order")
        s.setSortsCheckedItems(true)
        log(2, "Sort Checked Items on: \(p.shownItems("Meet bag", in: "Fitness"))")
        step("S2, step 8: Sort Checked Items off then on", 2)
        // Fri Oct 2: the card closed (its lists fold); next week's copy folded too?
        p.pass(days: 2)
        p.closeCard("Fitness")
        expect(2, p.find("Meet bag", in: "Fitness")?.isListFolded == true, "closing Fitness didn't fold the bag")
        p.view(weeksAhead: 1)
        expect(2, p.find("Meet bag", in: "Fitness")?.isListFolded == true, "next week's bag isn't folded after closing the card")
        p.viewToday()
        step("S2, step 9: card closed, lists folded", 2)
        done("Grade period", "Work"); done("Practice", "Fitness"); p.typeAmount(20, "Weekly", in: "Fitness")
        p.pass(days: 1, hour: 6)
        checkItemsInOrder(["Cones", "Water", "First aid kit", "Safety pins", "Stopwatch", "Spikes"], sc: 2, label: "Sat Oct 3")
        step("S1, step 19: Sat Oct 3", 1)
        p.pass(days: 1)

        // Week five (Oct 5) and six (Oct 12): no second ask in this version.
        for (n, d) in [(20, 1), (21, 1), (22, 1), (23, 2), (24, 1), (25, 1)] {
            p.pass(days: d)
            done("Grade period", "Work"); done("Practice", "Fitness")
            step("S1, step \(n): \(p.today)", 1)
        }
        expect(1, p.ratingAsks.count == 1, "asked \(p.ratingAsks.count) times in one version: \(p.ratingAsks)")
        log(1, "asks: \(p.ratingAsks)")
        // Oct 12 → Oct 25: S2 goes on: the bag checked, unchecked each Sunday.
        for _ in 0..<2 {
            p.pass(days: 1)  // Mon
            let shown = p.shownItems("Meet bag", in: "Fitness")
            log(2, "Monday: the bag \(shown)")
            p.pass(days: 4)  // Fri
            checkItemsInOrder(["First aid kit", "Spikes"], sc: 2, label: "Fri \(p.today)")
            p.pass(days: 1, hour: 6)
            checkItemsInOrder(p.shownItems("Meet bag", in: "Fitness").filter { title in p.find("Meet bag", in: "Fitness")!.subtasks.first { $0.title == title }!.isCompleted == false }, sc: 2, label: "Sat \(p.today)")
            p.pass(days: 1)
            p.uncheckAll("Meet bag", in: "Fitness")
            step("S2, step 10: Sunday \(p.today), Uncheck All", 2)
        }
    }

    /// Checks the bag's items one by one; after each, the card shows unchecked first in their
    /// saved order, then checked, latest first.
    func checkItemsInOrder(_ items: [String], sc: Int, label: String) {
        for item in items {
            // (An item already checked, as the bag came back with its checks, is left alone.)
            guard phone.find("Meet bag", in: "Fitness")?.subtasks.first(where: { $0.title == item })?.isCompleted == false else { continue }
            phone.tickItem(item, of: "Meet bag", in: "Fitness")
            guard let bag = phone.find("Meet bag", in: "Fitness") else { return }
            let shown = phone.shownItems("Meet bag", in: "Fitness")
            let unchecked = bag.subtasks.filter { !$0.isCompleted }.map(\.title)
            let checked = bag.subtasks.filter(\.isCompleted).sorted { ($0.checkNumber ?? 0) > ($1.checkNumber ?? 0) }.map(\.title)
            expect(sc, shown == unchecked + checked, "\(label): after checking \(item), shown \(shown)")
            expect(sc, shown.firstIndex(of: item) == unchecked.count, "\(label): \(item), just checked, isn't first among the checked: \(shown)")
            step("S\(sc), \(label): checked \(item)", sc)
        }
        log(sc, "\(label): \(phone.shownItems("Meet bag", in: "Fitness"))")
    }

    /// Next week's saved bag against this week's: checks and their order.
    func compareNextWeeksBag(label: String) {
        let here = phone.find("Meet bag", in: "Fitness")
        let shownHere = phone.shownItems("Meet bag", in: "Fitness")
        phone.view(weeksAhead: 1)
        let there = phone.find("Meet bag", in: "Fitness")
        let shownThere = phone.shownItems("Meet bag", in: "Fitness")
        phone.viewToday()
        let checksHere = here?.subtasks.map { "\($0.title)\($0.isCompleted ? "✓" : "")" } ?? []
        let checksThere = there?.subtasks.map { "\($0.title)\($0.isCompleted ? "✓" : "")" } ?? []
        log(2, "\(label): here \(shownHere) \(checksHere); next week \(shownThere) \(checksThere)")
        expect(2, checksHere == checksThere, "\(label): next week's saved bag didn't follow the checks: \(checksThere) vs \(checksHere)")
        expect(2, shownHere == shownThere, "\(label): next week's saved bag shows another order: \(shownThere) vs \(shownHere)")
    }

    // MARK: Scenario 3: Oct 26 → Nov 15

    func s3() {
        let p = phone
        // Mon Oct 26, 5 AM.
        p.pass(days: 1, hour: 5)
        step("S3, step 1: Mon Oct 26, 5 AM", 3)
        // His lines, typed once each into the real week.
        let practice = p.pressReturn("Practice 3:30pm weekdays", in: "Fitness")
        kept(3, "Practice 3:30pm weekdays", practice, "S3, practice")
        let run = p.smartAdd("Run 20 miles this week", in: "Fitness")
        kept(3, "Run 20 miles this week", run, "S3, run")
        let essays = p.pressReturn("grade 30 essays by friday", in: "Work")
        kept(3, "grade 30 essays by friday", essays, "S3, essays")
        let dinner = p.pressReturn("Team dinner 6pm Thursday", in: "Fitness")
        kept(3, "Team dinner 6pm Thursday", dinner, "S3, dinner")
        let hudl = p.smartAdd("Cancel Hudl trial by Dec 1", in: "Errands")
        kept(3, "Cancel Hudl trial by Dec 1", hudl, "S3, hudl")
        step("S3, step 2: his lines typed", 3)
        dump(3, "S3 lines")
        // The Day goal: Morning run, 3 miles on Mon/Wed/Fri, 6 AM with an alert 10 min before.
        goal("Morning run", in: "Fitness", mode: .repeating, target: 3, unit: "miles", day: true, weekdays: [2, 4, 6])
        p.setTime("Morning run", in: "Fitness", 6 * 60, alert: 10)
        step("S3, step 3: Morning run set up", 3)
        dumpAlerts(3)
        let runDays = p.alerts(for: "Morning run").map(\.day)
        log(3, "Morning run alerts on \(runDays)")
        // 5:50 Mon: the alert; he runs, logs 3 at 7.
        if let first = p.alerts(for: "Morning run").first {
            p.waitFor(first)
            p.pass(days: 0, hour: 7)
            p.typeAmount(3, "Morning run", in: "Fitness")
        }
        step("S3, step 4: Mon run logged", 3)
        log(3, "after Monday's run: Morning run alerts on \(p.alerts(for: "Morning run").map(\.day))")
        // Tue: not a planned day; does it alert?
        p.pass(days: 1, hour: 5)
        let tue = p.alerts(for: "Morning run").first { $0.day == p.today }
        log(3, "Tue (not a planned day): alert today \(tue.map { hm($0.moment) } ?? "none")")
        // Wed: he runs at 5 before the alert; the alert at 5:50 for a day already met?
        p.pass(days: 1, hour: 5)
        p.typeAmount(3, "Morning run", in: "Fitness")
        let wedAfterMet = p.alerts(for: "Morning run").first { $0.day == p.today }
        log(3, "Wed, today met at 5 AM: alert at 5:50 still listed: \(wedAfterMet != nil)")
        step("S3, step 5: Wed met before its alert", 3)
        // Thu: the team dinner at 6 PM: its alert, Mark Done from the notification.
        p.pass(days: 1, hour: 12)
        dumpAlerts(3)
        if let din = p.alerts.first(where: { $0.title.hasPrefix("Team dinner") && $0.day == p.today }) {
            p.waitFor(din)
            p.view(weeksAhead: 1)          // looking at next week when the notification comes
            let shownBefore = p.week.startDay
            let ok = p.markDone(din)
            expect(3, p.week.startDay == shownBefore, "Mark Done moved the screen from \(shownBefore) to \(p.week.startDay)")
            p.viewToday()
            expect(3, ok, "Mark Done on the team dinner's alert didn't check it off")
            expect(3, p.find("Team dinner", in: "Fitness")?.isCompleted == true, "Team dinner not checked off after Mark Done")
        } else {
            expect(3, false, "no alert for the team dinner on Thursday: \(p.alerts.map(\.title))")
        }
        step("S3, step 6: Team dinner Mark Done", 3)
        // Fri: third run: the week's goal met. Alerts for Sat/Sun?
        p.pass(days: 1, hour: 7)
        p.typeAmount(3, "Morning run", in: "Fitness")
        let afterMet = p.alerts(for: "Morning run").map(\.day)
        log(3, "Fri, the week's 3 days met: Morning run alerts on \(afterMet)")
        expect(3, afterMet.allSatisfy { $0 > p.day(2099, 11, 1) }, "alerts after the week's goal is met: \(afterMet)")
        step("S3, step 7: the week's goal met", 3)
        // Sat Oct 31 / Sun Nov 1 (daylight saving ends): next week's runs.
        p.pass(days: 1); step("S3, step 8: Sat Oct 31", 3)
        p.pass(days: 1, hour: 12); step("S3, step 9: Sun Nov 1, DST ends", 3)
        dumpAlerts(3)
        let monAlert = p.alerts(for: "Morning run").first { $0.day == p.day(2099, 11, 2) }
        // Goals take no time (JB, 2026-12-15): the 3-mile Day goal keeps its saved 6 AM but never alerts.
        expect(3, monAlert == nil && p.alerts(for: "Morning run").isEmpty, "a goal alerts though goals take no time: Mon Nov 2 \(monAlert.map { hm($0.moment) } ?? "none")")

        // Week of Nov 2: he skips runs; Sunday Nov 8's alert, snoozed Tomorrow across the week's end.
        p.pass(days: 1); done("Practice", "Fitness")
        p.pass(days: 6, hour: 5)
        step("S3, step 10: Sun Nov 8, 5 AM", 3)
        if let sun = p.alerts(for: "Morning run").first(where: { $0.day == p.today }) {
            p.waitFor(sun)
            p.snooze(sun, hour: false)
            log(3, "snoozed Sunday's run alert Tomorrow: snoozes \(s.snoozedAlerts.map { "\($0.until)" }); alerts \(p.alerts(for: "Morning run").map { "\($0.day) \(hm($0.moment))\($0.id.hasPrefix("snooze|") ? " snoozed" : "")" })")
            // Updated after the fixes (2026-12-07): the store works the snooze out with its own
            // clock (`TaskNotifications.snoozeUntil`, which read the phone's, is gone).
            log(3, "snooze Tomorrow → \(s.snoozedAlerts.map { hm(s.moment(of: $0)) })")
        } else {
            // Updated after the fixes (2026-12-07): Sunday isn't one of the run's days (Mon, Wed,
            // Fri), so it has no alert to snooze (fix 9, the user's pick 9a).
            log(3, "no Morning run alert on Sun Nov 8, off its days")
        }
        step("S3, step 11: Sunday's alert snoozed Tomorrow", 3)

        // Mon Nov 9: ten timed daily tasks for the week, to fill the 48.
        p.pass(days: 1, hour: 5)
        for (i, name) in ["Stretch", "Hydrate", "Foam roll", "Ice bath", "Log splits", "Plank", "Read 20 pages",
                          "Check Hudl", "Pack lunch", "Text captains"].enumerated() {
            p.addTyped(name, in: "Study", time: (7 + i) * 60, alert: 0)
        }
        step("S3, step 12: ten timed tasks", 3)
        dumpAlerts(3)
        let all = p.alerts
        log(3, "with ten daily tasks: \(all.count) alerts, last \(all.last.map { "\($0.day) \(hm($0.moment))" } ?? "-"); days \(Set(all.map(\.day)).sorted())")
        // Snoozes with the list full: one in 1 hour, one Tomorrow.
        if let stretch = p.alerts(for: "Stretch").first {
            p.waitFor(stretch)
            p.snooze(stretch, hour: true)
            let hourSnooze = p.alerts.contains { $0.id.hasPrefix("snooze|") && $0.title == "Stretch" }
            log(3, "Stretch snoozed 1 hour, listed: \(hourSnooze)")
            expect(3, hourSnooze, "a 1-hour snooze isn't listed with 48 alerts pending")
        }
        if let hydrate = p.alerts(for: "Hydrate").first {
            p.waitFor(hydrate)
            p.snooze(hydrate, hour: false)
            let listed = p.alerts.contains { $0.id.hasPrefix("snooze|") && $0.title == "Hydrate" }
            log(3, "Hydrate snoozed Tomorrow, listed: \(listed) (tomorrow at 8 it alerts anyway)")
        }
        step("S3, step 13: snoozes with the list full", 3)
        // Time Alerts off and on.
        s.setAlertsAtTaskTimes(false)
        expect(3, p.alerts.isEmpty, "Time Alerts off, alerts still listed")
        step("S3, step 14: Time Alerts off", 3)
        s.setAlertsAtTaskTimes(true)
        log(3, "Time Alerts on again: \(p.alerts.count), snoozes \(p.alerts.filter { $0.id.hasPrefix("snooze|") }.map(\.title))")
        step("S3, step 15: Time Alerts on", 3)
        // The ten tasks done for the week: delete them (Undo not used).
        for name in ["Stretch", "Hydrate", "Foam roll", "Ice bath", "Log splits", "Plank", "Read 20 pages", "Check Hudl", "Pack lunch", "Text captains"] {
            p.delete(name, in: "Study")
        }
        step("S3, step 16: the ten deleted", 3)

        // Wed Nov 11: next week saved ahead, then the Morning run moved to Study (with its time).
        p.pass(days: 2, hour: 12)
        p.view(weeksAhead: 1); p.addTyped("Season banquet RSVP", in: "Work", mode: .oneTime); p.viewToday()
        let before = p.alerts(for: "Morning run")
        p.moveTo("Morning run", from: "Fitness", to: "Study")
        let moved = p.find("Morning run", in: "Study")
        expect(3, moved?.timeOfDay == 360 && moved?.isDayGoal == true && moved?.goalWeekdays == [2, 4, 6] && moved?.mode == .repeating,
               "Morning run moved: lost its time, goal or mode: \(String(describing: moved?.timeOfDay)) \(String(describing: moved?.goalWeekdays)) \(String(describing: moved?.mode))")
        let after = p.alerts(for: "Morning run")
        expect(3, before.map(\.id) == after.map(\.id), "moving the goal changed its alerts: \(before.map(\.id)) → \(after.map(\.id))")
        log(3, "after the move, alert bodies \(after.map(\.body))")
        p.view(weeksAhead: 1)
        log(3, "next week (saved): Morning run in Study \(p.find("Morning run", in: "Study") != nil), in Fitness \(p.find("Morning run", in: "Fitness") != nil)")
        expect(3, p.find("Morning run", in: "Study") != nil && p.find("Morning run", in: "Fitness") == nil, "next week's saved copy didn't move with it")
        p.viewToday()
        step("S3, step 17: Morning run moved to Study", 3)
        // A tap on its next alert finds it.
        if let next = p.alerts(for: "Morning run").first {
            p.waitFor(next)
            let lit = p.tapAlert(next)
            expect(3, lit?.title == "Morning run", "tapping the moved goal's alert lit nothing")
            p.viewToday()
        }
        step("S3, step 18: its alert tapped", 3)
        // Sun Nov 15: the season's over: Sunday weeks.
        p.pass(days: 3, hour: 12)
        s.setWeekStartsOnSunday(true)
        p.comeBack()
        step("S3, step 19: Sunday weeks", 3)
        dump(3, "S3 after Sunday weeks")
        dumpAlerts(3)
    }

    // MARK: Scenario 4: Nov 16 → Dec 13 (Sunday weeks)

    func s4() {
        let p = phone
        // Updated after the fixes (2026-12-07): fix 9 moved S3's last alert from Thursday to
        // Friday (Thursday isn't one of the run's days), so S3 ends a day later; S4 still
        // starts on Monday, as written.
        p.pass(days: p.today.days(to: p.day(2099, 11, 16)))  // Mon Nov 16
        s.addCategory(name: "Invitational", symbol: "flag.checkered", thisWeekOnly: true)
        p.pressReturn("Pick up bib numbers", in: "Invitational")
        p.pressReturn("Course walk-through", in: "Invitational")
        expect(4, p.find("Pick up bib", in: "Invitational")?.mode == .oneTime, "a task typed in Invitational isn't One-Time")
        step("S4, step 1: Invitational card", 4)
        // The Hudl trial (not a listed service): Add Cancel Link's ✕, then Set Date; moved and back.
        let hudl = p.find("Cancel Hudl", in: "Errands")
        expect(4, hudl?.offersCancelLink == true, "the Hudl trial doesn't offer a cancel link")
        p.skipCancelLink("Cancel Hudl", in: "Errands")
        if let h = p.find("Cancel Hudl", in: "Errands") { s.setOfferedDate(categoryID: p.cardID("Errands"), taskID: h.id) }
        p.moveTo("Cancel Hudl", from: "Errands", to: "Work")
        p.undo()
        let h2 = p.find("Cancel Hudl", in: "Errands")
        log(4, "Hudl after ✕, Set Date, Move and Undo: “\(h2?.title ?? "-")” date \(h2?.expiresOn.map(\.description) ?? "-") skips \(h2?.skipsCancelLink == true) offers \(h2?.offersCancelLink == true)")
        expect(4, h2?.skipsCancelLink == true && h2?.offersCancelLink == false, "after ✕ the Hudl trial offers a cancel link again")
        step("S4, step 1b: Hudl ✕ and Set Date", 4)
        // Search "spikes" with the bag folded (its card closed), and tap the result.
        p.closeCard("Fitness")
        let found = p.search("spikes")
        log(4, "search spikes: \(found.map { "\($0.item.task.title) in \($0.item.categoryName), \($0.item.weekStart.map(\.description) ?? "?") item \($0.matchedItem ?? "-")" })")
        expect(4, found.first?.item.task.title == "Meet bag" && found.first?.matchedItem == "Spikes", "search spikes didn't find the bag first")
        if let first = found.first { p.open(first) }
        expect(4, p.find("Meet bag", in: "Fitness")?.isListFolded == false, "the searched bag didn't open")
        step("S4, step 2: search spikes", 4)
        // A carry-over task and the pinned bag moved into Invitational; a new task on top.
        p.addTyped("Confirm bus times", in: "Fitness")
        p.setTimeIfFound("Confirm bus", in: "Fitness")
        if let bag = p.find("Meet bag", in: "Fitness") { s.setTaskPinned(categoryID: p.cardID("Fitness"), taskID: bag.id, pinned: true) }
        if let bib = p.find("Pick up bib", in: "Invitational") { s.setTaskPinned(categoryID: p.cardID("Invitational"), taskID: bib.id, pinned: true) }
        p.moveTo("Confirm bus", from: "Fitness", to: "Invitational")
        p.moveTo("Meet bag", from: "Fitness", to: "Invitational")
        step("S4, step 3: moved into Invitational", 4)
        p.addTyped("Warm-up schedule", in: "Invitational")
        let order = p.card("Invitational").orderedTasks(firstWeekday: s.firstWeekday).map { "\($0.title)\($0.isPinned ? "📌" : "")" }
        log(4, "Invitational shown: \(order)")
        expect(4, order.first?.hasPrefix("Pick up bib") == true || order.first?.hasPrefix("Meet bag") == true, "pinned tasks aren't first: \(order)")
        expect(4, order.dropFirst(2).first == "Warm-up schedule", "the new task isn't first among the unpinned: \(order)")
        dump(4, "S4 Invitational")
        step("S4, step 4: Warm-up on top", 4)
        // Next week as it will be: the bag (repeating, now One-Time in a Just this week card)?
        p.view(weeksAhead: 1)
        log(4, "next week: bag in Fitness \(p.find("Meet bag", in: "Fitness") != nil), Confirm bus \(p.find("Confirm bus", in: "Fitness") != nil)")
        p.viewToday()
        // After the meet (Sun Nov 22): the bag back to Fitness, and Invitational kept (off).
        p.pass(days: 5, hour: 18)  // Sat Nov 21
        p.moveTo("Meet bag", from: "Invitational", to: "Fitness")
        let back = p.find("Meet bag", in: "Fitness")
        log(4, "bag moved back to Fitness: mode \(String(describing: back?.mode)), remembers \(String(describing: back?.modeBeforeThisWeekOnly?.mode))")
        expect(4, back?.mode == .repeating, "the repeating meet bag, moved into Just this week and back, is \(String(describing: back?.mode))")
        s.setCategoryThisWeekOnly(p.cardID("Invitational"), false)
        let bus = p.find("Confirm bus", in: "Invitational")
        log(4, "Invitational kept: Confirm bus mode \(String(describing: bus?.mode))")
        expect(4, bus?.mode == .carryOver, "Confirm bus (carry over, moved into Just this week) after Just this week is off is \(String(describing: bus?.mode))")
        step("S4, step 5: after the meet", 4)
        dump(4, "S4 after the meet")
        // Thanksgiving week with Sunday weeks (Nov 22–28; Thanksgiving Thu Nov 26).
        p.pass(days: 1)  // Sun Nov 22
        let hudl3 = p.find("Cancel Hudl", in: "Errands")
        log(4, "Sun Nov 22: Hudl “\(hudl3?.title ?? "-")” \(String(describing: hudl3?.mode)) skips \(hudl3?.skipsCancelLink == true) offers \(hudl3?.offersCancelLink == true)")
        let bagNextWeek = p.find("Meet bag", in: "Fitness")
        log(4, "Sun Nov 22: the bag in Fitness \(bagNextWeek != nil)")
        step("S4, step 6: Sun Nov 22", 4)
        for (d, want) in [(3, true), (2, true), (1, false)] {  // Wed 25, Fri 27, Sat 28
            p.pass(days: d)
            let look = p.holidayLook()
            log(4, "\(p.today) look \(String(describing: look.mark)) cameo \(String(describing: look.cameo))")
            expect(4, (look.mark == .thanksgiving) == want && (look.cameo == .turkey) == want, "\(p.today): Thanksgiving look \(String(describing: look.mark)), cameo \(String(describing: look.cameo))")
            step("S4, step 7: \(p.today)", 4)
        }
        // December: paged back to Thanksgiving week, ahead to next year's.
        p.pass(days: 4)  // Wed Dec 2
        p.view(p.day(2099, 11, 25))
        let past = p.holidayLook()
        expect(4, past.mark == nil && past.cameo == nil, "Thanksgiving week paged back to in December: \(String(describing: past.mark)) \(String(describing: past.cameo))")
        p.view(p.day(2100, 11, 24))
        let ahead = p.holidayLook()
        log(4, "next year's Thanksgiving week (\(p.week.startDay)): \(String(describing: ahead.mark)) \(String(describing: ahead.cameo))")
        expect(4, ahead.mark == .thanksgiving && ahead.cameo == .turkey, "next year's Thanksgiving week paged ahead to: \(String(describing: ahead.mark)) \(String(describing: ahead.cameo))")
        p.view(p.day(2099, 12, 30))
        log(4, "New Year's week ahead: \(String(describing: p.holidayLook().mark))")
        expect(4, p.holidayLook().mark == .newYear, "New Year's week paged ahead to has no confetti")
        p.viewToday()
        step("S4, step 8: holidays paged", 4)
        // Sun Dec 13: the week before Christmas's week (lights).
        p.pass(days: 11)
        log(4, "Sun Dec 13: \(String(describing: p.holidayLook().mark))")
        expect(4, p.holidayLook().mark == .holidaySeason, "Dec 13 (week before Christmas week, Sunday weeks): no lights")
        step("S4, step 9: Dec 13", 4)
        // The icon: Retro and Match Theme; relaunch; theme changed.
        s.setAppearance(.retro)
        p.pickIcon(.matchTheme)
        expect(4, p.iconAskedFor == AppIconChoice.retroIconName, "Retro + Match Theme asks for \(String(describing: p.iconAskedFor))")
        p.relaunch()
        expect(4, s.appearanceMode == .retro && p.iconAskedFor == AppIconChoice.retroIconName, "after relaunch: \(s.appearanceMode) \(String(describing: p.iconAskedFor))")
        s.setAppearance(.dark)
        expect(4, p.iconAskedFor == nil, "Dark + Match Theme asks for \(String(describing: p.iconAskedFor))")
        step("S4, step 10: icon", 4)
    }
}

private extension LogicPhone {
    /// A 7 AM time on the bus confirmation (the options' Time page).
    func setTimeIfFound(_ prefix: String, in name: String) {
        if find(prefix, in: name) != nil { setTime(prefix, in: name, 7 * 60, alert: 15) }
    }
}

@MainActor
struct PersonaJamalTests {
    @Test("Jamal's good weeks: when the rating ask comes (Sep 7 → Oct 11)")
    func scenario1() {
        let life = JamalLife()
        life.liveScenario = 1
        life.autumn()
        life.phone.checkAllSurvivesRelaunch("S1, end")
        print("JAMAL S1: \(life.checksRun) checkAll steps")
    }

    @Test("Jamal's meet bag: checked order, saved next week, Uncheck All, fold (Sep 14 → Oct 25)")
    func scenario2() {
        let life = JamalLife()
        life.liveScenario = 2
        life.autumn()
        life.phone.checkAllSurvivesRelaunch("S2, end")
        print("JAMAL S2: \(life.checksRun) checkAll steps")
    }

    @Test("Jamal's practice times and running goals: alerts, snooze, the 48, Move (Oct 26 → Nov 15)")
    func scenario3() {
        let life = JamalLife()
        life.autumn()
        life.liveScenario = 3
        life.s3()
        life.phone.checkAllSurvivesRelaunch("S3, end")
        print("JAMAL S3: \(life.checksRun) checkAll steps")
    }

    @Test("Jamal's Invitational week, the holidays and the icon (Nov 16 → Dec 13)")
    func scenario4() {
        let life = JamalLife()
        life.autumn()
        life.s3()
        life.liveScenario = 4
        life.s4()
        life.phone.checkAllSurvivesRelaunch("S4, end")
        print("JAMAL S4: \(life.checksRun) checkAll steps")
    }

    /// S1's Sunday-weeks half: weeks switched to Sunday mid-run, the ask on the Monday.
    @Test("Jamal's rating ask with Sunday weeks: Monday, not Sunday")
    func ratingWithSundayWeeks() {
        let p = LogicPhone(clock: TestClock(2099, 9, 7))
        func week(_ n: Int) {
            for i in 0..<9 { p.addTyped("Week \(n) task \(i)", in: "Work", mode: .oneTime) }
        }
        var n = 0
        func doAll() {
            n += 1; p.addTyped("Odd job \(n)", in: "Errands", mode: .oneTime)   // a change every day
            for t in p.tasks("Work") where !t.isCompleted { p.store.toggleTask(categoryID: p.cardID("Work"), taskID: t.id) }
            for t in p.tasks("Errands") where !t.isCompleted { p.store.toggleTask(categoryID: p.cardID("Errands"), taskID: t.id) }
        }
        week(1); p.checkAll("Sun weeks, step 1")
        for _ in 0..<6 { p.pass(days: 1); doAll() }
        p.relaunch()
        p.pass(days: 1); week(2)   // Mon Sep 14
        p.pass(days: 1); doAll()
        p.pass(days: 1)            // Wed Sep 16: Sunday weeks
        p.store.setWeekStartsOnSunday(true)
        p.comeBack()
        doAll(); p.checkAll("Sun weeks, step 2: switched")
        for _ in 0..<3 { p.pass(days: 1); doAll() }  // Sat Sep 19
        // Sun Sep 20: the new week's first day: Last Week opens, no ask.
        let r = p.pass(days: 1)
        #expect(r != nil, "Last Week didn't open on Sun Sep 20")
        p.pass(days: 0, hour: 15)
        #expect(!p.ratingAsks.contains(p.today), "asked on Sunday, the week's first day")
        p.checkAll("Sun weeks, step 3: Sunday")
        // Mon Sep 21: the ask.
        p.pass(days: 1)
        print("JAMAL sunday weeks: asks \(p.ratingAsks), active days \(p.store.ratingActiveDays)")
        #expect(p.ratingAsks == [p.day(2099, 9, 21)], "with Sunday weeks the ask came on \(p.ratingAsks), not Mon Sep 21")
        p.checkAll("Sun weeks, step 4: Monday")
        p.checkAllSurvivesRelaunch("Sun weeks, end")
    }

    /// His five lines, typed the ways people type them, by Return and ✨, and with Apple
    /// Intelligence's answers replayed. Each on a fresh phone on Mon Oct 26, 2099.
    @Test("Jamal's typed lines: Return, ✨ and the model's shapes")
    func typedLines() {
        let lines = [
            "Practice 3:30pm weekdays", "practice 3:30 PM weekdays", "Practice at 3:30pm on weekdays", "Practice weekdays 3:30pm",
            "Run 20 miles this week", "run 20 mi this week", "Run 20 miles, this week",
            "grade 30 essays by friday", "Grade 30 essays by Fri", "grade 30 essays due friday",
            "Team dinner 6pm Thursday", "team dinner 6 PM thursday", "Team dinner Thursday at 6pm", "Team dinner thurs 6:00pm",
            "Cancel Hudl trial by Dec 1", "cancel hudl trial by dec 1st", "Hudl trial - cancel by 12/1",
        ]
        for line in lines {
            for way in ["return", "sparkles"] {
                let p = LogicPhone(clock: TestClock(2099, 10, 26, hour: 8))
                let card = line.lowercased().contains("hudl") ? "Errands" : line.lowercased().contains("grade") ? "Work" : "Fitness"
                let placed = way == "return" ? p.pressReturn(line, in: card) : p.smartAdd(line, in: card)
                p.checkKept(typed: line, placed, "\(way): \(line)")
                report(p, placed, "\(way): \(line)")
                p.checkAll("\(way): \(line)")
            }
            // The model's shapes.
            let models: [(String, (String) -> ParsedTask)] = [
                ("plain", { ParsedTask(title: $0) }),
                ("goal", { words in
                    var t = ParsedTask(title: words.components(separatedBy: " ").prefix(1).joined(), type: .goal, mode: .oneTime)
                    t.goalTarget = 20; t.goalKind = .custom; t.goalUnit = "miles"; return t }),
                ("list", { words in
                    var t = ParsedTask(title: words.components(separatedBy: " ").prefix(2).joined(separator: " "), type: .list, mode: .oneTime)
                    t.items = Array(words.components(separatedBy: " ").dropFirst(2)); return t }),
                ("repeating", { ParsedTask(title: $0, type: .checkbox, mode: .repeating) }),
            ]
            for (shape, model) in models {
                let p = LogicPhone(clock: TestClock(2099, 10, 26, hour: 8))
                let card = line.lowercased().contains("hudl") ? "Errands" : line.lowercased().contains("grade") ? "Work" : "Fitness"
                let placed = p.smartAdd(line, in: card, model: model)
                p.checkKept(typed: line, placed, "model \(shape): \(line)")
                report(p, placed, "model \(shape): \(line)")
                p.checkAll("model \(shape): \(line)")
            }
        }
    }

    private func report(_ p: LogicPhone, _ placed: (id: UUID, weekStart: DayKey)?, _ label: String) {
        guard let placed, let week = p.store.weeks.first(where: { $0.startDay == placed.weekStart }) ?? p.store.selectedWeek,
              let t = week.categories.flatMap(\.tasks).first(where: { $0.id == placed.id }) else { print("JAMAL TYPED \(label) → nothing"); return }
        var bits = ["\(t.mode)", "\(t.taskType)"]
        if let d = t.dayOfWeek { bits.append("day \(d)") }
        if let d = t.expiresOn { bits.append("date \(d)") }
        if let o = t.offeredDate { bits.append("offered \(o.day)\(o.isDeadline ? " deadline" : "")") }
        if let m = t.timeOfDay { bits.append("time \(m / 60):\(String(format: "%02d", m % 60))") }
        if t.taskType == .goal { bits.append("goal \(t.goalTarget ?? 0) \(t.goalUnit ?? "") \(t.goalPeriod.map { "\($0)" } ?? "week") wd \(t.goalWeekdays ?? [])") }
        if let l = t.link { bits.append("link \(l.absoluteString)") }
        if t.offersCancelLink { bits.append("offers cancel link") }
        if !t.subtasks.isEmpty { bits.append("items \(t.subtasks.map(\.title))") }
        print("JAMAL TYPED \(label) → “\(t.title)” \(bits.joined(separator: ", ")) week \(placed.weekStart)")
    }
}

// MARK: - Probes and repros (each on a fresh phone)

@MainActor
struct PersonaJamalReproTests {
    /// A snoozed alert (Remind Me Tomorrow) on a task whose date is that day comes the day after
    /// its last day.
    @Test("Repro: Remind Me Tomorrow on a task's last day alerts the day after it ran out")
    func snoozePastLastDay() {
        let p = LogicPhone(clock: TestClock(2099, 10, 26, hour: 8))   // Mon
        p.addTyped("Turn in mileage report", in: "Work", mode: .oneTime, date: p.day(2099, 10, 29), time: 15 * 60, alert: 0)
        p.pass(days: 3, hour: 14)                                     // Thu 2 PM
        guard let alert = p.alerts(for: "Turn in mileage report").first(where: { $0.day == p.today }) else {
            Issue.record("no alert on its date"); return
        }
        p.waitFor(alert)
        p.snooze(alert, hour: false)                                  // Fri 3 PM, the day after its last day
        let snoozed = p.alerts.filter { $0.id.hasPrefix("snooze|") }
        print("JAMAL repro snooze past last day: \(snoozed.map { "\($0.day) \($0.title)" })")
        // JB's pick (b), 2026-12-13: Remind Me Tomorrow past a One-Time date comes.
        #expect(!snoozed.isEmpty, "no snooze; it lists “Turn in mileage report” on \(snoozed.first?.day.description ?? ""), past its last day Oct 29")
        p.checkAll("snooze past last day")
    }

    /// Move to… into a Just this week card makes a task One-Time without remembering its mode, so
    /// neither moving it back nor turning Just this week off gives it back.
    @Test("Repro: a repeating task moved into a Just this week card and back stays One-Time")
    func moveIntoJustThisWeekLosesMode() {
        let p = LogicPhone(clock: TestClock(2099, 11, 16))
        p.store.addCategory(name: "Invitational", symbol: "flag", thisWeekOnly: true)
        p.addTyped("Long run", in: "Fitness", mode: .repeating)
        p.moveTo("Long run", from: "Fitness", to: "Invitational")
        p.moveTo("Long run", from: "Invitational", to: "Fitness")
        #expect(p.find("Long run", in: "Fitness")?.mode == .repeating,
                "moved into Just this week and back, “Long run” is \(String(describing: p.find("Long run", in: "Fitness")?.mode))")
        p.view(weeksAhead: 1)
        #expect(p.find("Long run", in: "Fitness") != nil, "next week has no “Long run”")
        p.viewToday()
        p.checkAll("move into just this week and back")
    }

    @Test("Repro: a carry-over task moved into a Just this week card stays One-Time when the card is kept")
    func moveIntoJustThisWeekThenTurnOff() {
        let p = LogicPhone(clock: TestClock(2099, 11, 16))
        p.store.addCategory(name: "Invitational", symbol: "flag", thisWeekOnly: true)
        p.addTyped("Confirm bus times", in: "Fitness")                 // Carry Over
        p.moveTo("Confirm bus", from: "Fitness", to: "Invitational")
        p.store.setCategoryThisWeekOnly(p.cardID("Invitational"), false)
        #expect(p.find("Confirm bus", in: "Invitational")?.mode == .carryOver,
                "after Just this week is off, the moved-in carry-over task is \(String(describing: p.find("Confirm bus", in: "Invitational")?.mode))")
        p.checkAll("move into just this week, then off")
    }

    /// A checked item deleted from a repeating list stays in next week's saved copy, whose check
    /// only followed this week's.
    @Test("Probe: a checked item deleted from a repeating list leaves next week's saved copy too")
    func deletedCheckedItemStaysInSavedCopy() {
        let p = LogicPhone(clock: TestClock(2099, 9, 28))
        p.addTyped("Meet bag", in: "Fitness", type: .list, mode: .repeating)
        for item in ["Spikes", "Bib pins", "Water"] { p.addItem(item, to: "Meet bag", in: "Fitness") }
        p.view(weeksAhead: 1); p.addTyped("Invitational entry fee", in: "Fitness", mode: .oneTime); p.viewToday()
        p.tickItem("Bib pins", of: "Meet bag", in: "Fitness")
        if let bag = p.find("Meet bag", in: "Fitness"), let pins = bag.subtasks.first(where: { $0.title == "Bib pins" }) {
            p.store.deleteSubtask(categoryID: p.cardID("Fitness"), taskID: bag.id, subtaskID: pins.id)
        }
        p.view(weeksAhead: 1)
        let next = p.find("Meet bag", in: "Fitness")?.subtasks.map(\.title) ?? []
        print("JAMAL repro deleted checked item: next week \(next)")
        #expect(!next.contains("Bib pins"), "next week's saved bag still has the deleted “Bib pins”: \(next)")
        p.viewToday()
        p.checkAll("deleted checked item")
    }
    @Test("Repro: ✨ “Run 20 miles, this week” is named “Run , this week”")
    func commaBeforeThisWeek() {
        let p = LogicPhone(clock: TestClock(2099, 10, 26, hour: 8))
        let placed = p.smartAdd("Run 20 miles, this week", in: "Fitness")
        let task = placed.flatMap { pl in p.tasks("Fitness").first { $0.id == pl.id } }
        #expect(task?.title == "Run", "“Run 20 miles, this week” became “\(task?.title ?? "")”")
        p.checkAll("comma before this week")
    }

    /// A Day goal planned for Mon/Wed/Fri with a time: alerts on days off its plan, and on a day
    /// already met (the spec's "with neither [a day nor a date], every day until it's done").
    @Test("Repro (fixed by goals taking no time): a Day goal planned Mon/Wed/Fri with a 6 AM time never alerts")
    func dayGoalAlertsOffPlan() {
        let p = LogicPhone(clock: TestClock(2099, 10, 26, hour: 4))   // Mon 4 AM
        guard let placed = p.addTyped("Morning run", in: "Fitness", type: .goal, mode: .repeating) else { return }
        p.store.setGoalTarget(categoryID: p.cardID("Fitness"), taskID: placed.id, target: 3, unit: "miles")
        p.store.setGoalStep(categoryID: p.cardID("Fitness"), taskID: placed.id, step: nil, period: .day, weekdays: [2, 4, 6])
        p.setTime("Morning run", in: "Fitness", 6 * 60, alert: 10)
        p.typeAmount(3, "Morning run", in: "Fitness")                  // ran at 4 AM: Monday met
        let days = p.alerts(for: "Morning run").map(\.day)
        print("JAMAL repro day goal alerts: \(days)")
        // Goals take no time (JB, 2026-12-15): a 3-mile goal never alerts, so no day off its plan does.
        #expect(days.isEmpty, "a goal with an amount alerts on \(days), though goals take no time")
        p.checkAll("day goal alerts")
    }

    /// TaskNotifications reads `Date()` and `Calendar.current` for a snooze: with a calendar in
    /// another zone than the store's, Remind Me Tomorrow across the DST change lands an hour off.
    @Test("Probe: Remind Me Tomorrow with a calendar other than the store's, across DST")
    func snoozeCalendarMismatch() {
        let p = LogicPhone(clock: TestClock(2099, 10, 31, hour: 5))   // Sat Oct 31, 5 AM EDT
        p.addTyped("Morning run", in: "Fitness", mode: .repeating, time: 6 * 60, alert: 10)
        guard let alert = p.alerts(for: "Morning run").first else { Issue.record("no alert"); return }
        p.waitFor(alert)
        // Updated after the fixes (2026-12-07): the store works the snooze out with its own clock.
        p.snooze(alert, hour: false)
        print("JAMAL probe snooze across DST: \(p.store.snoozedAlerts.map { p.store.moment(of: $0) })")
        p.checkAll("snooze across DST")
    }
    /// New tasks go on top (1.3): with next week already saved, where does the new carry-over
    /// task's copy go there?
    @Test("Probe: a new task on top this week, next week already saved")
    func newTaskOnTopWithSavedNextWeek() {
        let p = LogicPhone(clock: TestClock(2099, 9, 7))
        for name in ["Grade quizzes", "Lesson plan", "Copy unit test"] { p.addTyped(name, in: "Work") }
        p.view(weeksAhead: 1); p.addTyped("Department meeting", in: "Work", mode: .oneTime); p.viewToday()
        p.addTyped("Call the bus company", in: "Work")
        let here = p.card("Work").orderedTasks(firstWeekday: p.store.firstWeekday).map(\.title)
        p.view(weeksAhead: 1)
        let there = p.card("Work").orderedTasks(firstWeekday: p.store.firstWeekday).map(\.title)
        p.viewToday()
        print("JAMAL probe new on top: this week \(here); next week (saved) \(there)")
        #expect(here.first == "Call the bus company")
        p.checkAll("new task on top, saved next week")
    }

    /// A repeating list fully checked comes back checked off: the next week counts as one with
    /// something done for the rating ask, before anything is done in it.
    @Test("Probe: a repeating list that came back checked counts as done in the new week")
    func repeatingListCountsDoneOnDayOne() {
        let p = LogicPhone(clock: TestClock(2099, 9, 7))
        p.addTyped("Meet bag", in: "Fitness", type: .list, mode: .repeating)
        for item in ["Spikes", "Water"] { p.addItem(item, to: "Meet bag", in: "Fitness") }
        p.tick("Meet bag", in: "Fitness")
        p.pass(days: 7)                                            // Mon Sep 14, nothing done yet
        let bag = p.find("Meet bag", in: "Fitness")
        print("JAMAL probe bag on day one of the next week: checked off \(bag?.isCompleted == true); drop-down lists it \(p.store.weekOverview(for: p.week).items(.carryOver).contains { $0.task.title == "Meet bag" })")
        p.checkAll("bag back checked")
    }
}

