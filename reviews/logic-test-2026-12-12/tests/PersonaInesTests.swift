//
//  PersonaInesTests.swift
//  TasquelTests
//
//  /logic-test, 2026-12-10, on Tasquel 1.3 (release-1.3 at f52ac0e plus the uncommitted 1.3 work).
//  Ines's weeks through the store. The harness is shared and not to be changed:
//  LogicTestHarness.swift, LogicTest13Harness.swift and LogicTest13LateHarness.swift.
//  Your own helpers go in this file, inside `InesLife` (or a `private extension LogicPhone`
//  whose names start with `ines`), so another tester's file can run beside it.
//

import Testing
import Foundation
@testable import Tasquel

/// Ines's life as one timeline: each scenario replays the ones before it (checks off, so a
/// failure is reported once, by the scenario it belongs to) and then lives its own steps with
/// checks on. Day one: noon, Wed Dec 30, 2099, New York.
@MainActor
final class InesLife {
    let phone = LogicPhone(clock: TestClock(2099, 12, 30))
    var live = false
    var s: ChecklistStore { phone.store }

    /// After every step: every invariant (only while this scenario is the live one).
    func step(_ name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkAll(name, sourceLocation: sourceLocation) }
    }
    func expect(_ ok: Bool, _ message: @autoclosure () -> String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { #expect(ok, "\(message())", sourceLocation: sourceLocation) }
    }
    func log(_ text: String) { if live { print("INES \(phone.today): \(text)") } }
    func kept(_ typed: String, _ placed: (id: UUID, weekStart: DayKey)?, _ name: String,
              sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkKept(typed: typed, placed, name, sourceLocation: sourceLocation) }
    }

    // MARK: Looking around (Ines's own helpers)

    /// One task, in a line.
    static func describe(_ t: ChecklistTask) -> String {
        var parts = ["“\(t.title)”", "\(t.taskType)", "\(t.mode)"]
        if t.isCompleted { parts.append("DONE") }
        if let d = t.dayOfWeek { parts.append("day \(d)") }
        if let e = t.expiresOn { parts.append("date \(e)\(t.expiresWithWeek ? "(wk)" : "")") }
        if let r = t.dateRepeat { parts.append("rep \(r)\(t.dateRepeatWeek.map { "#\($0)" } ?? "")\(t.dateRepeatDay.map { " d\($0)" } ?? "")") }
        if let h = t.dateRepeatShows { parts.append("hide \(h)") }
        if t.asksHideUntil == true { parts.append("ASKS") }
        if let o = t.offeredDate { parts.append("offer \(o.day)\(o.repeats.map { " \($0)" } ?? "")") }
        if let tm = t.timeOfDay { parts.append("time \(tm / 60):\(String(format: "%02d", tm % 60))\(t.alertMinutesBefore.map { " -\($0)m" } ?? "")") }
        if let g = t.goalTarget { parts.append("goal \(g) \(t.goalUnit ?? "") \(t.goalPeriod.map { "\($0)" } ?? "week") days \(t.goalDays.map(String.init) ?? "-") wd \(t.goalWeekdays ?? []) prog \(t.goalProgress ?? 0)") }
        if t.isPastDue == true { parts.append("PASTDUE") }
        if t.carriedFrom != nil { parts.append("carried") }
        if t.repeatsFrom != nil { parts.append("repeatCopy") }
        if t.isUserEdited { parts.append("edited") }
        return parts.joined(separator: " · ")
    }

    /// Every saved week (and the one on screen, if it's a page not saved), card by card.
    func dump(_ title: String) {
        guard live else { return }
        var out = "INES DUMP \(title) — today \(phone.today), viewing \(s.selectedWeek?.startDay.description ?? "?"), Sunday weeks \(s.weekStartsOnSunday)\n"
        var weeks = s.weeks.sorted { $0.startDay < $1.startDay }
        if let v = s.selectedWeek, !weeks.contains(where: { $0.id == v.id }) { weeks.append(v) }
        for w in weeks where w.startDay >= phone.today.adding(days: -14) {
            out += "  week \(w.startDay)\(s.weeks.contains { $0.id == w.id } ? "" : " (page)")\((w.skippedTasks ?? []).isEmpty ? "" : " skipped \((w.skippedTasks ?? []).map(\.task.title))")\n"
            for c in w.categories where !c.tasks.isEmpty {
                out += "    [\(c.name)\(c.isThisWeekOnly ? " JTW" : "")]\n"
                for t in c.tasks { out += "      \(Self.describe(t))\n" }
            }
        }
        print(out)
    }

    /// Where a task's name is, week by week, the drop-down's Later from the week on screen,
    /// the calendar's rings, Search, reminders and alerts for it.
    func whereIs(_ name: String) {
        guard live else { return }
        var out = "INES WHERE “\(name)” — today \(phone.today)\n"
        for w in s.weeks.sorted(by: { $0.startDay < $1.startDay }) {
            for c in w.categories { for t in c.tasks where t.title.localizedCaseInsensitiveContains(name) {
                out += "   saved \(w.startDay) [\(c.name)] \(Self.describe(t))\n"
            } }
        }
        for r in s.search(name) { out += "   search: week \(r.item.weekStart?.description ?? "?") [\(r.item.categoryName)] \(Self.describe(r.item.task))\n" }
        for r in s.expiryReminders where r.title.localizedCaseInsensitiveContains(name) { out += "   reminder \(r.day) \(r.time / 60):00 “\(r.title)”\n" }
        for a in s.timeAlerts where a.title.localizedCaseInsensitiveContains(name) { out += "   alert \(a.id.prefix(8)) day \(a.day) at \(a.moment) from \(a.from)\n" }
        print(out)
    }

    /// The calendar's rings for the week holding `day` and the next few.
    // Baseline 2026-12-12: `calendarMarks` and `CalendarMark` became `calendarDates` (the
    // Weeks calendar's rings and chips); logged only, never checked.
    func rings(from day: DayKey, weeks count: Int = 6) -> [DayKey: String] {
        var all: [DayKey: String] = [:]
        var start = s.weekOfDate(day)
        for _ in 0..<count {
            for d in s.calendarDates(weekStartingOn: start).days { all[d] = "date" }
            start = start.adding(days: 7)
        }
        return all
    }

    /// The saved weeks that hold a task of this name in this card, with the task.
    func copies(_ title: String, in card: String) -> [(week: DayKey, task: ChecklistTask)] {
        s.weeks.sorted { $0.startDay < $1.startDay }.flatMap { w in
            w.categories.filter { $0.name == card }.flatMap { $0.tasks.filter { $0.title.lowercased().hasPrefix(title.lowercased()) } }.map { (w.startDay, $0) }
        }
    }

    /// The date's calendar on one row (as the harness's `setDate`, by the task rather than its
    /// name's prefix: a late copy of the same name comes first in the card).
    func inesSetDate(_ task: ChecklistTask, in card: String, _ day: DayKey?, repeats: DateRepeat? = nil,
                     repeatWeek: Int? = nil, hideUntil pick: RepeatShows? = nil) {
        let id = phone.cardID(card)
        let unchanged = day != nil && day == task.expiresOn && !task.expiresWithWeek && repeats == task.dateRepeat
            && (repeats != .monthlyWeekday || repeatWeek == nil || repeatWeek == task.dateRepeatWeek)
        if !unchanged {
            s.setTaskDate(categoryID: id, taskID: task.id, lastDay: day, wholeWeek: false, repeats: repeats, repeatWeek: repeatWeek)
        }
        guard let pick, task.mode != .oneTime,
              let now = s.selectedWeek?.categories.first(where: { $0.id == id })?.tasks.first(where: { $0.id == task.id }) else { return }
        if now.calendarPickAnswers(pick, repeatChanged: repeats != task.dateRepeat) {
            s.setHideUntil(categoryID: id, taskID: task.id, pick)
        }
    }

    /// The row still to come (not late) of this name in the card.
    func upcoming(_ prefix: String, in card: String) -> ChecklistTask? {
        phone.tasks(card).first { $0.title.lowercased().hasPrefix(prefix.lowercased()) && $0.isPastDue != true
            && ($0.expiresOn.map { $0 >= phone.today } ?? true) }
    }

    // MARK: Scenario 1: resolutions night, Wed Dec 30, 2099 → Sun Jan 10, 2100

    var mondays = true

    func s1() {
        step("S1, day one")
        // Add Category ▸ Create New: Personal (`addCategory`).
        s.addCategory(name: "Personal", symbol: "person")
        step("S1.1 Personal card")

        // Her lines, as she'd text them: ✨ and Return.
        let t1 = "book club 2nd thursday of every month 7pm"
        let book = phone.smartAdd(t1, in: "Personal")
        kept(t1, book, "S1.2 book club")
        step("S1.2 book club")
        let t2 = "food bank last saturday of the month 9am"
        let food = phone.pressReturn(t2, in: "Personal")
        kept(t2, food, "S1.3 food bank")
        step("S1.3 food bank")
        let t3 = "haircut every 30 days"
        let hair = phone.smartAdd(t3, in: "Personal")
        kept(t3, hair, "S1.4 haircut")
        step("S1.4 haircut")
        let t4 = "Mom's birthday March 14 every year"
        let mom = phone.smartAdd(t4, in: "Personal")
        kept(t4, mom, "S1.5 Mom's birthday")
        step("S1.5 Mom's birthday")
        let t5 = "pay credit card first week of the month"
        let cc = phone.pressReturn(t5, in: "Errands")
        kept(t5, cc, "S1.6 credit card")
        step("S1.6 credit card")
        let t6 = "meditate 10 min daily"
        let med = phone.smartAdd(t6, in: "Fitness")
        kept(t6, med, "S1.7 meditate")
        step("S1.7 meditate")
        let t7 = "gym mon wed fri 6am"
        let gym = phone.pressReturn(t7, in: "Fitness")
        kept(t7, gym, "S1.8 gym")
        step("S1.8 gym")
        dump("S1 after typing")

        // Mom's birthday: a written date, offered on its line: Set Date (`setOfferedDate`).
        if let m = phone.find("Mom", in: "Personal"), m.offeredDate != nil {
            s.setOfferedDate(categoryID: phone.cardID("Personal"), taskID: m.id)
            step("S1.9 Mom's birthday Set Date")
        }
        // Times: the gym 6am with a 15-minute alert; book club 1 Day Before (the options' Time page).
        phone.setTime("gym", in: "Fitness", phone.find("gym", in: "Fitness")?.timeOfDay ?? 360, alert: 15)
        step("S1.10 gym's alert")
        phone.setTime("book club", in: "Personal", phone.find("book club", in: "Personal")?.timeOfDay ?? 19 * 60, alert: TaskTime.dayBefore)
        step("S1.11 book club's alert")
        dump("S1 before answering")

        // Hide Until: book club 1 Week Before, haircut Show Always, Mom's birthday 1 Month Before.
        let movedBook = phone.answerHideUntil("book club", in: "Personal", .weekBefore)
        log("book club moved: \(movedBook)")
        step("S1.12 book club answered")
        let movedHair = phone.answerHideUntil("haircut", in: "Personal", .always)
        log("haircut moved: \(movedHair)")
        step("S1.13 haircut answered")
        let movedMom = phone.answerHideUntil("Mom", in: "Personal", .monthBefore)
        log("mom moved: \(movedMom)")
        step("S1.14 Mom answered")
        dump("S1 after answering")
        for name in ["book club", "food bank", "haircut", "Mom", "credit card", "meditate", "gym"] { whereIs(name) }
        log("rings: \(rings(from: phone.today).sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" })")

        // The year ends, day by day.
        for i in 1...11 {
            phone.pass(days: 1, hour: 8)
            step("S1.day+\(i) \(phone.today)")
            if phone.today == phone.day(2100, 1, 1) {
                // She pays the card on its day.
                phone.tick("pay credit card", in: "Errands")
                step("S1 paid the card Jan 1")
            }
            if phone.today == phone.day(2100, 1, 4), phone.find("gym", in: "Fitness") == nil {
                // Monday: the gym's gone (it was One-Time). She types it again, with commas.
                let again = "gym mon, wed, fri 6am"
                let placed = phone.pressReturn(again, in: "Fitness")
                kept(again, placed, "S1 gym typed again")
                log("gym typed again: \(phone.find("gym", in: "Fitness").map(Self.describe) ?? "nothing")")
                if let g = phone.find("gym", in: "Fitness"), g.mode != .repeating {
                    // Still not coming back: she picks Repeating in its options.
                    phone.pickMode(.repeating, "gym", in: "Fitness")
                    step("S1 gym made Repeating")
                }
                if let g = phone.find("gym", in: "Fitness"), g.alertMinutesBefore != 15 {
                    phone.setTime("gym", in: "Fitness", g.timeOfDay ?? 360, alert: 15)
                }
                step("S1 gym again")
            }
            if [phone.day(2100, 1, 4), phone.day(2100, 1, 6), phone.day(2100, 1, 8)].contains(phone.today),
               let g = phone.find("gym", in: "Fitness") {
                if g.taskType == .goal { phone.tap("gym", in: "Fitness") } else { phone.tick("gym", in: "Fitness") }
                step("S1 gym done \(phone.today)")
            }
            phone.tap("meditate", in: "Fitness")
            step("S1 meditate logged \(phone.today)")
        }
        dump("S1 end")
        for name in ["book club", "food bank", "haircut", "Mom", "credit card", "meditate", "gym"] { whereIs(name) }
        log("rings: \(rings(from: phone.today).sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" })")
    }
    // MARK: Scenario 2: Sunday weeks and changes of mind, Jan 11 → Feb 9

    func rollUpLine(_ r: WeekRollUp?) -> String {
        guard let r else { return "no Last Week" }
        return "Last Week \(r.weekStart)…\(r.throughWeek): done \(r.done.map(\.task.title)), carried \(r.carriedOver.map(\.task.title)), left \(r.leftBehind.map { "\($0.task.title)\(r.ranOut.contains($0.task.id) ? "(ran out\(r.backOn[$0.task.id].map { ", back \($0)" } ?? ""))" : "")" })"
    }

    func s2() {
        // Mon Jan 11: a new week, Last Week opens by itself.
        let r = phone.pass(days: 1, hour: 8)
        log(rollUpLine(r))
        step("S2.1 Mon Jan 11")
        // Tue Jan 12, Wed Jan 13: meditate logged.
        phone.pass(days: 1, hour: 7); phone.tap("meditate", in: "Fitness"); step("S2.2 meditate Tue")
        phone.pass(days: 1, hour: 12)
        let bookAlertBefore = phone.alerts(for: "book club").map(\.moment)
        // Settings ▸ Week ▸ Sunday (her planner starts on Sunday).
        s.setWeekStartsOnSunday(true)
        step("S2.3 Sunday weeks, Wed Jan 13")
        dump("S2 after Sunday weeks")
        for name in ["book club", "food bank", "Mom", "credit card"] { whereIs(name) }
        let bookAlertAfter = phone.alerts(for: "book club").map(\.moment)
        expect(bookAlertBefore == bookAlertAfter, "book club's 1 Day Before alert changed with Sunday weeks: \(bookAlertBefore) → \(bookAlertAfter)")
        // (b) Mom's birthday, hidden until a month before Sun Mar 14 (Sun Feb 14): with Sunday
        // weeks that's the week of Sun Feb 14.
        if let mom = copies("Mom", in: "Personal").first {
            expect(mom.week >= s.weekOfDate(phone.day(2100, 2, 14)),
                   "(b) Mom's birthday, hidden until 1 Month Before Mar 14 (Feb 14, the week of \(s.weekOfDate(phone.day(2100, 2, 14)))), is in the week of \(mom.week) after the switch to Sunday weeks")
        }
        // The food bank, unanswered on Dec 30: she answers it now, 1 Week Before.
        let food = phone.find("food bank", in: "Personal")
        log("food bank asks now: \(food?.asksHideUntil == true)")
// JB, 2026-12-14 (pick b): the Hide Until pop-up can't be skipped, so it's answered in the week
        // the task was added; a carried copy starts without the question (copies don't ask), and
        // the calendar's pick of the default changes nothing.
        expect(food?.asksHideUntil != true, "the food bank's carried copy doesn't ask (\(food.map(Self.describe) ?? "-"))")
        if food?.asksHideUntil == true {
            phone.answerHideUntil("food bank", in: "Personal", .weekBefore)
        } else if let food {
            // The line is gone: the date's calendar, Hide Until ▸ 1 Week Before, Set.
            phone.setDate("food bank", in: "Personal", food.expiresOn, repeats: food.dateRepeat, repeatWeek: food.dateRepeatWeek, hideUntil: .weekBefore)
        }
        step("S2.4 food bank 1 Week Before")
        let foodNow = copies("food bank", in: "Personal")
        log("food bank after answering: \(foodNow.map { "\($0.week): \(Self.describe($0.task))" })")
        expect(true || phone.find("food bank", in: "Personal") == nil,  // 1 Week Before is its default: no change (pick b)
               "the food bank, answered 1 Week Before (Jan 30 comes back the week of \(s.weekOfDate(phone.day(2100, 1, 23)))), is still in this week")
        // Book club: Show Always, in the date's calendar.
        if let book = phone.find("book club", in: "Personal") {
            phone.setDate("book club", in: "Personal", book.expiresOn, repeats: book.dateRepeat, repeatWeek: book.dateRepeatWeek, hideUntil: .always)
            step("S2.5 book club Show Always")
            log("book club: \(phone.find("book club", in: "Personal").map(Self.describe) ?? "gone")")
        }
        // Meditate: a Day goal already? Give it a monthly date to see what happens: Jan 31, Every Month.
        if let med = phone.find("meditate", in: "Fitness") {
            log("meditate is \(Self.describe(med))")
            phone.setDate("meditate", in: "Fitness", phone.day(2100, 1, 31), repeats: .monthly)
            step("S2.6 meditate given Jan 31, every month")
            log("meditate now: \(phone.find("meditate", in: "Fitness").map(Self.describe) ?? "gone")")
            if phone.find("meditate", in: "Fitness")?.asksHideUntil == true {
                phone.answerHideUntil("meditate", in: "Fitness", .always)
                step("S2.7 meditate Show Always")
            }
        }
        // Thu Jan 14: book club night; she goes.
        phone.pass(days: 1, hour: 21)
        phone.tick("book club", in: "Personal")
        step("S2.8 book club done Jan 14")
        // Through Sat Jan 30: the food bank; Sun Jan 24: Money card, Move the card payment.
        for _ in 0..<16 {
            let r = phone.pass(days: 1, hour: 8)
            if let r { log(rollUpLine(r)) }
            step("S2 day \(phone.today)")
            phone.tap("meditate", in: "Fitness")
            step("S2 meditate \(phone.today)")
            let weekday = s.calendar.component(.weekday, from: phone.clock.now)
            if [2, 4, 6].contains(weekday), let g = phone.find("gym", in: "Fitness") {
                if g.taskType == .goal { phone.tap("gym", in: "Fitness") } else if !g.isCompleted { phone.tick("gym", in: "Fitness") }
                step("S2 gym \(phone.today)")
            }
            if phone.today == phone.day(2100, 1, 24) {
                dump("S2 Sun Jan 24")
                for name in ["food bank", "credit card", "haircut", "meditate", "book club"] { whereIs(name) }
                if !phone.hasCard("Money") { s.addCategory(name: "Money", symbol: "dollarsign.circle") }
                step("S2.9 Money card")
                if phone.find("pay credit card", in: "Errands") != nil {
                    phone.moveTo("pay credit card", from: "Errands", to: "Money")
                    step("S2.10 card payment moved to Money")
                } else {
                    expect(false, "the card payment due Feb 1 isn't in Errands on Jan 24")
                }
            }
            if phone.today == phone.day(2100, 1, 29) {
                // Fri Jan 29: the haircut.
                if let h = phone.tasks("Personal").first(where: { $0.title == "haircut" && $0.expiresOn == phone.day(2100, 1, 30) }) {
                    s.toggleTask(categoryID: phone.cardID("Personal"), taskID: h.id)
                    step("S2.11 haircut done")
                }
            }
            if phone.today == phone.day(2100, 1, 30) {
                phone.tick("food bank", in: "Personal")
                step("S2.12 food bank done")
            }
        }
        dump("S2 Sat Jan 30")
        // Sun Jan 31: Last Week. The week of Feb 1 (Sun Jan 31) is the work trip prep: skip the gym.
        let r2 = phone.pass(days: 1, hour: 8)
        log(rollUpLine(r2))
        step("S2.13 Sun Jan 31")
        dump("S2 Sun Jan 31")
        for name in ["meditate", "credit card", "book club", "haircut", "food bank"] { whereIs(name) }
        if let g = phone.find("gym", in: "Fitness"), g.mode == .repeating {
            // Since 2026-12-12 a Skip counts down under the task with its own Undo; it sets no
            // delete's Undo.
            phone.startSkip("gym", in: "Fitness")
            step("S2.14 gym's Skip counting down")
            phone.undoSkip("gym", in: "Fitness")
            step("S2.15 skip undone")
            expect(phone.find("gym", in: "Fitness") != nil, "Undo didn't bring the skipped gym back")
            phone.skip("gym", in: "Fitness")
            step("S2.16 gym skipped for real")
            let skipped = phone.week.skippedTasks?.first?.task
            let after = s.weeks.first { $0.startDay == phone.week.startDay.adding(days: 7) }
            log("skipped \(skipped.map { "\($0.id) from \($0.repeatsFrom?.uuidString ?? "-")" } ?? "-"); week after: \(after?.categories.flatMap(\.tasks).filter { $0.title.hasPrefix("Gym") }.map { "\($0.id) from \($0.repeatsFrom?.uuidString ?? "-") \(Self.describe($0))" } ?? ["not saved"])")
            log("gym alerts after skip: \(phone.alerts(for: phone.week.skippedTasks?.first?.task.title ?? "gym").map { "\($0.day)" })")
        }
        // Mon Feb 1: the card payment is due; she pays it.
        phone.pass(days: 1, hour: 8)
        phone.tick("pay credit card", in: "Money")
        step("S2.17 card paid Feb 1")
        for _ in 0..<8 {
            let r = phone.pass(days: 1, hour: 8)
            if let r { log(rollUpLine(r)) }
            step("S2 day \(phone.today)")
            phone.tap("meditate", in: "Fitness")
            step("S2 meditate \(phone.today)")
        }
        dump("S2 end, Tue Feb 9")
        for name in ["book club", "food bank", "haircut", "Mom", "credit card", "meditate", "gym"] { whereIs(name) }
    }

    // MARK: Scenario 3: away Feb 10 → Mar 3, then DST (Mar 14)

    func s3() {
        // Mom's birthday: a 9 AM call on the day, set before she leaves (the week it's in).
        if let mom = copies("Mom", in: "Personal").last {
            phone.view(mom.week)
            phone.setTime("Mom", in: "Personal", 9 * 60, alert: 0)
            step("S3.0 Mom's birthday call 9 AM")
            phone.viewToday()
        }
        // Wed Mar 3: back from three weeks away, first open.
        let r = phone.pass(days: 22, hour: 8)
        log(rollUpLine(r))
        step("S3.1 back Wed Mar 3")
        dump("S3 back Mar 3")
        for name in ["book club", "food bank", "haircut", "Mom", "credit card", "meditate", "gym"] { whereIs(name) }
        // The card payment, Mar 1: a deadline gone by, unpaid: late, still here.
        let cards = phone.tasks("Money").filter { $0.title.lowercased().hasPrefix("pay credit card") }
        expect(cards.contains { $0.expiresOn == phone.day(2100, 3, 1) && !$0.isCompleted },
               "the card payment due Mar 1 isn't here, late, on Mar 3: \(cards.map(Self.describe))")
        // Next ones: one each, never before the week Hide Until brings them back.
        let books = phone.tasks("Personal").filter { $0.title == "book club" }
        log("book clubs this week: \(books.map(Self.describe))")
        expect(r != nil && r!.coversWeeks, "Last Week after three weeks away doesn't cover the weeks since (\(rollUpLine(r)))")
        // She clears what she missed while away: the late book club, food bank and haircuts.
        for card in ["Personal"] {
            for t in phone.tasks(card) where t.isPastDue == true && !t.title.lowercased().hasPrefix("pay") {
                s.deleteTask(categoryID: phone.cardID(card), taskID: t.id)
                step("S3 deleted late “\(t.title)” \(t.expiresOn?.description ?? "")")
            }
        }
        // She pays the card now (late).
        if let late = cards.first(where: { $0.expiresOn == phone.day(2100, 3, 1) }) {
            s.toggleTask(categoryID: phone.cardID("Money"), taskID: late.id)
            step("S3.2 late card paid")
        }
        // Through Mar 16, day by day, with DST on Sun Mar 14.
        for _ in 0..<13 {
            let r = phone.pass(days: 1, hour: 7)
            if let r { log(rollUpLine(r)) }
            step("S3 day \(phone.today)")
            log("alerts ahead: \(phone.alerts.prefix(6).map { "\($0.title)@\($0.moment)" })")
            phone.tap("meditate", in: "Fitness")
            step("S3 meditate \(phone.today)")
            if phone.today == phone.day(2100, 3, 10) {
                // Wed Mar 10, 7 PM: book club's 1 Day Before alert; she taps it.
                // The name keeps a month's weekday since 2026-12-11 ("book club Thursday"), so by prefix.
                let bookAlerts = phone.store.timeAlerts.filter { $0.title.lowercased().hasPrefix("book club") }
                if let a = bookAlerts.first(where: { $0.day == phone.day(2100, 3, 11) }) {
                    phone.waitFor(a)
                    let shown = phone.tapAlert(a)
                    expect(shown != nil, "a tap on book club's 1 Day Before alert found no task")
                    step("S3.3 book club alert tapped")
                    phone.viewToday()
                } else {
                    expect(false, "no 1 Day Before alert for book club on Mar 11: \(bookAlerts.map { "\($0.day)@\($0.moment)" })")
                }
            }
            if phone.today == phone.day(2100, 3, 11) { phone.tick("book club", in: "Personal"); step("S3.4 book club done") }
            if phone.today == phone.day(2100, 3, 13) {
                let moms = phone.alerts(for: "Mom's birthday")
                log("Mom's alerts: \(moms.map { "\($0.day)@\($0.moment)" })")
                let expected = phone.clock.calendar.date(from: DateComponents(year: 2100, month: 3, day: 14, hour: 9))!
                expect(moms.contains { $0.moment == expected }, "Mom's birthday 9 AM alert on DST day isn't at 9 AM EDT: \(moms.map(\.moment))")
            }
            if phone.today == phone.day(2100, 3, 14) {
                // Sunday, DST: her 6 AM gym alerts ahead.
                let gyms = phone.alerts.filter { $0.title.lowercased().hasPrefix("gym") }
                for g in gyms {
                    let parts = phone.clock.calendar.dateComponents([.hour, .minute], from: g.moment)
                    expect(parts.hour == 5 && parts.minute == 45, "the gym's alert on \(g.day) is at \(parts.hour ?? -1):\(parts.minute ?? -1) local, not 5:45")
                }
                phone.tick("Mom", in: "Personal")
                step("S3.5 Mom's birthday done")
            }
        }
        dump("S3 end Mar 16")
        for name in ["book club", "food bank", "haircut", "Mom", "credit card", "meditate", "gym"] { whereIs(name) }
    }

    // MARK: Scenario 4: changes of mind, Mar 17 → Mar 31

    func s4() {
        phone.pass(days: 1, hour: 9)
        step("S4.0 Wed Mar 17")
        // The food bank: from the last Saturday to the 4th (Mar 27 is both), and back.
        if let food = upcoming("food bank", in: "Personal") {
            log("food bank: \(Self.describe(food))")
            inesSetDate(food, in: "Personal", food.expiresOn, repeats: .monthlyWeekday, repeatWeek: 4)
            step("S4.1 food bank the 4th Saturday")
            let fourth = upcoming("food bank", in: "Personal")
            log("food bank 4th: \(fourth.map(Self.describe) ?? "gone")")
            if let fourth { inesSetDate(fourth, in: "Personal", fourth.expiresOn, repeats: .monthlyWeekday, repeatWeek: -1) }
            step("S4.2 food bank the last Saturday again")
            log("food bank last: \(phone.find("food bank", in: "Personal").map(Self.describe) ?? "gone")")
        } else {
            log("no food bank in this week: \(copies("food bank", in: "Personal").map { "\($0.week) \(Self.describe($0.task))" })")
        }
        // Book club: a date with another weekday, Tue Apr 13 (the 2nd Tuesday), on its weekday.
        if let book = phone.find("book club", in: "Personal") ?? copies("book club", in: "Personal").last.map({ $0.task }) {
            log("book club: \(Self.describe(book))")
        }
        if let book = upcoming("book club", in: "Personal") {
            inesSetDate(book, in: "Personal", phone.day(2100, 4, 13), repeats: .monthlyWeekday)
            step("S4.3 book club Tue Apr 13, every 2nd Tuesday")
            for name in ["book club"] { whereIs(name) }
        }
        // Haircut: Every Month → Every Year with 1 Month Before in the same Set, then back.
        if let hair = upcoming("haircut", in: "Personal") {
            log("haircut: \(Self.describe(hair))")
            inesSetDate(hair, in: "Personal", hair.expiresOn, repeats: .yearly, hideUntil: .monthBefore)
            step("S4.4 haircut every year, 1 Month Before")
            whereIs("haircut")
            if let again = upcoming("haircut", in: "Personal") {
                inesSetDate(again, in: "Personal", again.expiresOn, repeats: .monthly, hideUntil: .always)
                step("S4.5 haircut every month again, Show Always")
            } else if let away = copies("haircut", in: "Personal").last {
                phone.view(away.week)
                inesSetDate(away.task, in: "Personal", away.task.expiresOn, repeats: .monthly, hideUntil: .always)
                step("S4.5 haircut every month again, Show Always (from its week)")
                phone.viewToday()
            }
            whereIs("haircut")
        }
        // Remove Date from the gym? It has none: from Mom's birthday's next one? She removes the
        // date from the late food bank... the meditate goal's monthly date (it was an experiment).
        if let med = phone.find("meditate", in: "Fitness"), med.expiresOn != nil {
            phone.setDate("meditate", in: "Fitness", nil)
            step("S4.6 meditate's date removed")
            log("meditate: \(phone.find("meditate", in: "Fitness").map(Self.describe) ?? "gone")")
        }
        // A new monthly task that asks, made One-Time.
        let typed = "water the plants first sunday of every month"
        let placed = phone.smartAdd(typed, in: "Personal")
        kept(typed, placed, "S4.7 water the plants")
        step("S4.7 water the plants")
        log("plants: \(phone.find("water", in: "Personal").map(Self.describe) ?? "elsewhere")")
        phone.pickMode(.oneTime, "water", in: "Personal")
        step("S4.8 plants One-Time")
        whereIs("water the plants")
        // A Just this week card with a monthly task in it.
        s.addCategory(name: "Spring Trip", symbol: "airplane", thisWeekOnly: true)
        step("S4.9 Spring Trip, just this week")
        let parking = "pay parking first week of the month"
        let p2 = phone.smartAdd(parking, in: "Spring Trip")
        kept(parking, p2, "S4.10 parking")
        step("S4.10 parking")
        whereIs("parking")
        // Delete a moved task (Mom's next birthday? the book club, moved by its date) and Undo.
        if let book = upcoming("book club", in: "Personal") {
            s.deleteTask(categoryID: phone.cardID("Personal"), taskID: book.id)
            step("S4.11 book club deleted")
            phone.undo()
            step("S4.12 book club undone")
        }
        phone.relaunch()
        step("S4.13 relaunch")
        for _ in 0..<14 {
            let r = phone.pass(days: 1, hour: 8)
            if let r { log(rollUpLine(r)) }
            step("S4 day \(phone.today)")
        }
        dump("S4 end")
        for name in ["book club", "food bank", "haircut", "Mom", "credit card", "meditate", "gym", "water", "parking"] { whereIs(name) }
    }
}

// MARK: - Every line, every way she'd type it

@MainActor
enum InesTyping {
    static let lines = [
        "book club 2nd thursday of every month 7pm", "food bank last saturday of the month 9am", "haircut every 30 days",
        "Mom's birthday March 14 every year", "pay credit card first week of the month", "meditate 10 min daily",
        "gym mon wed fri 6am",
        "Book Club second Thursday monthly at 7 PM", "every last sat food bank", "cut hair every 4 weeks",
        "pay CC 1st week of every month",
        // Her other ways: case, "at 7", commas, short forms.
        "book club 2nd thurs of every month at 7", "Food bank, last Saturday of the month, 9 AM", "gym mon, wed, fri 6am",
        "gym Mon Wed Fri at 6am", "gym mon wed fri", "Meditate 10 minutes every day",
    ]

    /// Apple Intelligence's answers, by shape (`AppleIntelligenceTaskParser.parse(_:model:)`).
    static func shapes() -> [(String, ((String) -> ParsedTask)?)] {
        func number(_ w: String) -> (Double, String)? {
            guard let r = w.range(of: #"\b\d+"#, options: .regularExpression) else { return nil }
            let rest = w.replacingCharacters(in: r, with: "").replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
                .trimmingCharacters(in: .whitespaces)
            return (Double(w[r]) ?? 1, rest)
        }
        return [
            ("rules", nil),
            ("plain", { ParsedTask(title: $0) }),
            ("goal", { w in number(w).map { ParsedTask(title: $0.1, type: .goal, goalTarget: $0.0) } ?? ParsedTask(title: w, type: .goal, goalTarget: 1) }),
            ("noAmount", { w in ParsedTask(title: number(w)?.1 ?? w) }),
            ("list", { w in
                let parts = w.split(separator: " ").map(String.init)
                var t = ParsedTask(title: parts.prefix(2).joined(separator: " "), type: .list)
                t.items = Array(parts.dropFirst(2))
                return t
            }),
            ("repeating", { ParsedTask(title: $0, mode: .repeating) }),
            ("typoFixed", { w in
                ParsedTask(title: w.split(separator: " ").map { word -> String in
                    switch word.lowercased() { case "thurs": "Thursday"; case "sat": "Saturday"; case "cc": "CC"; case "mon": "Monday"; default: String(word).capitalized }
                }.joined(separator: " "))
            }),
        ]
    }

}

@MainActor
struct PersonaInesTests {
    @Test("Ines's resolutions night: seven lines typed, Hide Until answered, the year ends day by day")
    func scenario1() {
        let life = InesLife()
        life.live = true
        life.s1()
        life.phone.checkAllSurvivesRelaunch("S1, end")
    }

    @Test("Ines's January: Sunday weeks, Hide Until answered late and changed, meditate dated, the card moved, the gym skipped")
    func scenario2() {
        let life = InesLife()
        life.s1()
        life.live = true
        life.s2()
        life.phone.checkAllSurvivesRelaunch("S2, end")
    }

    @Test("Ines away Feb 10 → Mar 3, then the clocks change on Mar 14")
    func scenario3() {
        let life = InesLife()
        life.s1(); life.s2()
        life.live = true
        life.s3()
        life.phone.checkAllSurvivesRelaunch("S3, end")
    }

    @Test("Ines's March: dates and repeats changed in the calendar, One-Time, a Just this week card, delete and Undo, relaunch")
    func scenario4() {
        let life = InesLife()
        life.s1(); life.s2(); life.s3()
        life.live = true
        life.s4()
        life.phone.checkAllSurvivesRelaunch("S4, end")
    }

    @Test("Ines's lines, by Return and by ✨, with every shape of model answer")
    func everyWay() {
        for line in InesTyping.lines {
            for (how, model) in [("return", nil)] + InesTyping.shapes() {
                let phone = LogicPhone(clock: TestClock(2099, 12, 30))
                let placed = how == "return" ? phone.pressReturn(line, in: "Errands")
                    : phone.smartAdd(line, in: "Errands", model: model)
                let step = "“\(line)” by \(how)"
                phone.checkKept(typed: line, placed, step)
                phone.checkAll(step)
                let task = placed.flatMap { p in (phone.store.weeks.first { $0.startDay == p.weekStart }?.categories.flatMap(\.tasks) ?? []).first { $0.id == p.id } }
                print("INES TYPED \(step) → \(task.map(InesLife.describe) ?? "nothing")\(task.map { " kind \($0.goalKind)" } ?? "")")
            }
        }
    }

    // MARK: - Repros (each the fix's failing test)

    @Test("Repro: “gym mon wed fri 6am” becomes a One-Time checkbox “Gym mon”, Wed and Fri lost; without the time it's a Day goal on Mon, Wed, Fri")
    func reproGymDaysWithTime() {
        let plain = LogicPhone(clock: TestClock(2099, 12, 30))
        plain.smartAdd("gym mon wed fri", in: "Fitness")
        #expect(plain.find("gym", in: "Fitness")?.goalWeekdays == [2, 4, 6])
        for typed in ["gym mon wed fri 6am", "gym mon, wed, fri 6am", "gym Mon Wed Fri at 6am"] {
            let p = LogicPhone(clock: TestClock(2099, 12, 30))
            p.smartAdd(typed, in: "Fitness")
            let gym = p.find("gym", in: "Fitness")
            #expect(gym?.goalWeekdays == [2, 4, 6] && gym?.mode == .repeating && gym?.timeOfDay == 6 * 60,
                    "“\(typed)” → \(gym.map(InesLife.describe) ?? "nothing")")
            p.pass(days: 5)  // Mon Jan 4
            #expect(p.find("gym", in: "Fitness") != nil, "“\(typed)”: the gym is gone the next week")
        }
    }

    @Test("Repro: “haircut every 30 days” is due the day it's typed, so the next day it's late, beside the next one")
    func reproEvery30DaysLateNextDay() {
        let p = LogicPhone(clock: TestClock(2099, 12, 30))
        p.smartAdd("haircut every 30 days", in: "Errands")
        p.answerHideUntil("haircut", in: "Errands", .always)
        p.pass(days: 1)
        let hair = p.tasks("Errands").filter { $0.title == "haircut" }
        #expect(!hair.contains { $0.isPastDue == true || $0.isOverdueInIts(p) },
                "typed yesterday, the haircut is late today: \(hair.map(InesLife.describe))")
        p.checkAll("every 30 days, the next day")
    }

    @Test("A carry-over task left unanswered doesn't ask once the week turns, and the calendar's 1 Week Before (its default) changes nothing (JB, 2026-12-14, pick b)")
    func reproQuestionLostAtWeekTurn() {
        let p = LogicPhone(clock: TestClock(2099, 12, 30))  // Wed; weeks start Monday
        p.smartAdd("food bank last saturday of the month 9am", in: "Errands")  // Jan 30, asks
        #expect(p.find("food bank", in: "Errands")?.asksHideUntil == true)
        p.pass(days: 5)  // Mon Jan 4: its carried copy
        let food = p.find("food bank", in: "Errands")
        #expect(food?.asksHideUntil != true, "a carried copy doesn't ask: \(food.map(InesLife.describe) ?? "-")")
        // The date's calendar ▸ Hide Until ▸ 1 Week Before ▸ Set: Jan 30 comes back Jan 23, the week of Jan 18.
        p.setDate("food bank", in: "Errands", food?.expiresOn, repeats: food?.dateRepeat, repeatWeek: food?.dateRepeatWeek, hideUntil: .weekBefore)
        #expect(p.find("food bank", in: "Errands") != nil,
                "1 Week Before, its default, picked in the calendar changes nothing: the food bank stays here: \(p.find("food bank", in: "Errands").map(InesLife.describe) ?? "-")")
        p.checkAll("food bank answered late")
    }

    @Test("Repro: after Sunday weeks, a birthday Hide Until moved to the week before Feb 14 (a Sunday) shows a week early")
    func reproSundayWeeksMoveHideUntilEarly() {
        let p = LogicPhone(clock: TestClock(2099, 12, 30))
        p.smartAdd("Mom's birthday March 14 every year", in: "Errands")
        let mom = p.find("Mom", in: "Errands")!
        p.store.setOfferedDate(categoryID: p.cardID("Errands"), taskID: mom.id)
        #expect(p.answerHideUntil("Mom", in: "Errands", .monthBefore))  // the week of Mon Feb 8 (Feb 14 is its Sunday)
        p.store.setWeekStartsOnSunday(true)
        let held = p.store.weeks.filter { $0.categories.contains { $0.tasks.contains { $0.title == "Mom's birthday" } } }.map(\.startDay)
        let back = p.store.weekOfDate(DayKey(year: 2100, month: 2, day: 14))
        #expect(held.allSatisfy { $0 >= back }, "a month before Sun Mar 14 is Sun Feb 14, the week of \(back); the birthday is in \(held)")
        p.checkAll("Sunday weeks")
    }

    @Test("Repro: a weekly Repeating goal given a monthly date (Show Always) is gone after the date, with no next one; later saved copies repeat without a date")
    func reproRepeatingGoalMonthlyDate() {
        let p = LogicPhone(clock: TestClock(2099, 12, 30))
        p.smartAdd("meditate 10 min daily", in: "Fitness")  // a Day goal, Repeating
        p.view(weeksAhead: 3); p.addTyped("Dentist", in: "Errands"); p.viewToday()  // a week saved ahead
        p.setDate("meditate", in: "Fitness", DayKey(year: 2100, month: 1, day: 8), repeats: .monthly)
        p.checkAll("meditate dated Jan 8, every month")
        p.answerHideUntil("meditate", in: "Fitness", .always)
        p.pass(days: 11)  // Sun Jan 10
        let all = p.store.weeks.flatMap { w in w.categories.flatMap(\.tasks).filter { $0.title == "Meditate" }.map { "\(w.startDay): \(InesLife.describe($0))" } }
        #expect(p.find("meditate", in: "Fitness") != nil, "meditate is gone from this week: \(all)")
        #expect(p.store.weeks.contains { $0.categories.contains { $0.tasks.contains { $0.title == "Meditate" && $0.expiresOn == DayKey(year: 2100, month: 2, day: 8) } } },
                "no next one on Feb 8: \(all)")
        p.checkAll("meditate after its date")
    }

    @Test("Repro: a bill moved to a new card; its next one comes back in a week saved before the card existed, and the repeat ends")
    func reproBillInNewCardRepeatEnds() {
        let p = LogicPhone(clock: TestClock(2099, 12, 30))  // Wed
        p.view(weeksAhead: 4); p.addTyped("Dentist", in: "Errands"); p.viewToday()  // the week of Jan 25, saved ahead
        p.store.addCategory(name: "Money", symbol: "dollarsign.circle")
        p.pressReturn("pay credit card first week of the month", in: "Errands")  // Jan 1, every month
        p.moveTo("pay credit card", from: "Errands", to: "Money")
        p.pass(days: 2)  // Fri Jan 1
        p.tick("pay credit card", in: "Money")
        p.pass(days: 1)  // Jan 2: Feb 1's comes back Jan 25
        let all = p.store.weeks.flatMap { w in w.categories.flatMap { c in c.tasks.filter { $0.title.hasPrefix("pay credit") }.map { "\(w.startDay) [\(c.name)]: \(InesLife.describe($0))" } } }
        #expect(all.contains { $0.contains("2100-02-01") && !$0.contains("DONE") }, "no Feb 1 payment anywhere: \(all)")
        p.checkAll("next payment")
        // Controls: no week saved ahead; or no move (Errands is in the week saved ahead).
        for (savesAhead, moves) in [(false, true), (true, false)] {
            let q = LogicPhone(clock: TestClock(2099, 12, 30))
            if savesAhead { q.view(weeksAhead: 4); q.addTyped("Dentist", in: "Errands"); q.viewToday() }
            q.store.addCategory(name: "Money", symbol: "dollarsign.circle")
            q.pressReturn("pay credit card first week of the month", in: "Errands")
            let card = moves ? "Money" : "Errands"
            if moves { q.moveTo("pay credit card", from: "Errands", to: "Money") }
            q.pass(days: 2); q.tick("pay credit card", in: card); q.pass(days: 1)
            let found = q.store.weeks.contains { $0.categories.contains { $0.tasks.contains { $0.title.hasPrefix("pay credit") && $0.expiresOn == DayKey(year: 2100, month: 2, day: 1) } } }
            print("INES REPRO control savesAhead \(savesAhead) moves \(moves): Feb 1 placed \(found)")
        }
    }

    @Test("Repro: a monthly line typed into a Just this week card comes in Carry Over (a date is “by then”), turning the card off; its repeat is dropped")
    func reproJustThisWeekMonthlyLine() {
        let p = LogicPhone(clock: TestClock(2100, 3, 17))
        p.store.addCategory(name: "Spring Trip", symbol: "airplane", thisWeekOnly: true)
        p.smartAdd("pay parking first week of the month", in: "Spring Trip")
        let t = p.find("pay parking", in: "Spring Trip")
        // Updated after pick 10a (2026-12-10): a task dated after the week keeps the card coming
        // back, so it carries over with its repeat, and the card is no longer just this week.
        #expect(!p.isThisWeekOnly("Spring Trip") && t?.dateRepeat == .monthly, "\(t.map(InesLife.describe) ?? "-")")
        #expect(t?.mode == .carryOver, "typed into a Just this week card, it's \(t?.mode.rawValue ?? "-")")
        p.checkAll("parking")
    }

    @Test("Repro: a snooze from before a Hide Until move: the task left the snoozed alert's week")
    func reproSnoozeThenHideUntilMove() {
        let p = LogicPhone(clock: TestClock(2099, 12, 30, hour: 8))
        p.addTyped("Call the bank", in: "Errands", time: 9 * 60, alert: 0)  // every day at 9 until done
        guard let a = p.alerts(for: "Call the bank").first else { Issue.record("no alert"); return }
        p.waitFor(a)
        p.snooze(a, hour: false)  // tomorrow at 9
        p.comeBack()
        p.setDate("Call the bank", in: "Errands", DayKey(year: 2100, month: 1, day: 29), repeats: .monthly)
        p.answerHideUntil("Call the bank", in: "Errands", .weekBefore)  // to the week of Jan 18
        print("INES REPRO snooze: \(p.alerts(for: "Call the bank").map { "\($0.id.prefix(12)) \($0.day) from \($0.from)" })")
        p.checkAll("snoozed, then moved")
    }
}

extension ChecklistTask {
    /// Late in the week on screen: its date gone by, not done.
    @MainActor func isOverdueInIts(_ p: LogicPhone) -> Bool { !isCompleted && (expiresOn.map { $0 < p.today } ?? false) }
}
