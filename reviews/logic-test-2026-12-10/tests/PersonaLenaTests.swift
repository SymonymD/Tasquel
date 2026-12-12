//
//  PersonaLenaTests.swift
//  TasquelTests
//
//  /logic-test, 2026-12-10, on Tasquel 1.3 (release-1.3 at f52ac0e plus the uncommitted 1.3 work).
//  Lena's weeks through the store. The harness is shared and not to be changed:
//  LogicTestHarness.swift, LogicTest13Harness.swift and LogicTest13LateHarness.swift.
//  Your own helpers go in this file, inside `LenaLife` (or a `private extension LogicPhone`
//  whose names start with `lena`), so another tester's file can run beside it.
//
//  Lena's four scenarios overlap in time (1: Sep 30–Oct 18, 2: Oct 1–Oct 21), so her life is
//  one timeline, each event tagged with its scenario: a test runs every event up to its own
//  scenario in date order, with checks on only for its own scenario's events.
//

import Testing
import Foundation
@testable import Tasquel

/// Lena's life as one timeline. Day one: noon, Wed Sep 30, 2099, Chicago (America/Chicago).
@MainActor
final class LenaLife {
    let phone = LogicPhone(clock: TestClock(2099, 9, 30, timeZone: "America/Chicago"))
    var live = false
    /// The scenario the test is for: events of later scenarios don't happen.
    var through = 1
    var s: ChecklistStore { phone.store }

    init(through: Int) { self.through = through }

    /// After every step: every invariant (only while this scenario is the live one).
    func step(_ name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkAll(name, sourceLocation: sourceLocation) }
    }
    func expect(_ ok: Bool, _ message: @autoclosure () -> String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { #expect(ok, "\(message())", sourceLocation: sourceLocation) }
    }
    func log(_ text: String) { if live { print("LENA \(phone.today): \(text)") } }

    /// An event of scenario `n`: it happens only when the test goes that far; checked only
    /// when it's the test's own scenario.
    func part(_ n: Int, _ body: () -> Void) {
        guard n <= through else { return }
        let was = live
        live = n == through
        body()
        live = was
    }

    func day(_ m: Int, _ d: Int) -> DayKey { DayKey(year: 2099, month: m, day: d) }

    /// Forward to that day and hour (Lena opens the app then). Never back.
    @discardableResult
    func go(_ m: Int, _ d: Int, hour: Int) -> WeekRollUp? {
        let days = phone.today.days(to: day(m, d))
        let nowHour = phone.clock.calendar.component(.hour, from: phone.clock.now)
        if days < 0 || (days == 0 && hour <= nowHour) { return phone.comeBack() }
        return phone.pass(days: days, hour: hour)
    }

    // MARK: Lena's own helpers

    /// The soccer practice on that weekday (two tasks of one name, Tue and Thu).
    func soccer(_ weekday: Int) -> ChecklistTask? {
        phone.tasks("Kids").first { $0.title == "Soccer practice" && $0.dayOfWeek == weekday }
    }
    /// Skip (swipe ▸ Skip) on one of the two soccer tasks, as `skipThisWeek` from its row.
    func lenaSkipSoccer(_ weekday: Int) {
        guard let t = soccer(weekday), t.mode == .repeating else { Issue.record("no repeating soccer on \(weekday)"); return }
        s.skipThisWeek(categoryID: phone.cardID("Kids"), taskID: t.id)
    }
    /// The task with that ID, wherever it is (saved weeks, then the week on screen).
    func lenaFind(_ id: UUID?) -> (task: ChecklistTask, card: String, week: DayKey)? {
        guard let id else { return nil }
        var all = s.weeks
        if let viewed = s.selectedWeek, !all.contains(where: { $0.id == viewed.id }) { all.append(viewed) }
        for w in all { for c in w.categories { if let t = c.tasks.first(where: { $0.id == id }) { return (t, c.name, w.startDay) } } }
        return nil
    }
    func describe(_ t: ChecklistTask?) -> String {
        guard let t else { return "nil" }
        return "“\(t.title)” \(t.taskType) \(t.mode) day:\(t.dayOfWeek.map(String.init) ?? "-") date:\(t.expiresOn.map(\.description) ?? "-")"
            + " repeat:\(t.dateRepeat.map { "\($0)" } ?? "-") w:\(t.dateRepeatWeek.map(String.init) ?? "-") d:\(t.dateRepeatDay.map(String.init) ?? "-")"
            + " shows:\(t.dateRepeatShows.map { "\($0)" } ?? "-") asks:\(t.asksHideUntil == true) time:\(t.timeOfDay.map(String.init) ?? "-")"
            + " alert:\(t.alertMinutesBefore.map(String.init) ?? "-") at:\(t.alertAt.map { "\($0.day) \($0.minute)" } ?? "-")"
            + " goal:\(t.goalTarget.map { "\($0)" } ?? "-") \(t.goalUnit ?? "") items:\(t.subtasks.map(\.title)) offered:\(t.offeredDate.map { "\($0.day)" } ?? "-")"
    }
    func rollUpText(_ r: WeekRollUp?) -> String {
        guard let r else { return "no Last Week" }
        return "Last Week \(r.weekStart)…\(r.throughWeek): done \(r.done.map(\.task.title)), carried \(r.carriedOver.map(\.task.title)), left behind \(r.leftBehind.map(\.task.title))"
    }
    func hourOf(_ d: Date) -> Int { phone.clock.calendar.component(.hour, from: d) }
    func minuteOf(_ d: Date) -> Int { phone.clock.calendar.component(.minute, from: d) }

    // MARK: The timeline

    var ptaID: UUID?, scoutsID: UUID?, pianoID: UUID?, invoiceID: UUID?

    func run() {
        // ── Wed Sep 30, noon ─────────────────────────────────────────────
        part(1) {
            s.addCategory(name: "Home", symbol: "house")
            s.addCategory(name: "Kids", symbol: "figure.and.child.holdinghands")
            s.addCategory(name: "Clients", symbol: "briefcase")
            step("S1 Sep 30, cards")
            phone.addTyped("Groceries", in: "Home", type: .list, mode: .repeating)
            for item in ["Milk", "Eggs", "Apples", "Bread", "Coffee", "Bananas"] { phone.addItem(item, to: "Groceries", in: "Home") }
            step("S1 Sep 30, grocery list")
            // Soccer Tue and Thu at 4:30 with a 15-minute alert, Repeating. Tuesday has gone by:
            // that one goes to next week (the pop-up; the screen stays).
            let tue = phone.addTyped("Soccer practice", in: "Kids", mode: .repeating, day: 3, time: 16 * 60 + 30, alert: 15)
            expect(tue?.weekStart == day(10, 5), "Soccer Tue went to \(tue?.weekStart.description ?? "nowhere"), expected next week")
            phone.addTyped("Soccer practice", in: "Kids", mode: .repeating, day: 5, time: 16 * 60 + 30, alert: 15)
            step("S1 Sep 30, soccer")
            for title in ["Pay water bill", "Call pediatrician", "Return library books", "Order school photos", "Schedule dentist"] {
                phone.addTyped(title, in: title.hasPrefix("Order") || title.hasPrefix("Call") ? "Kids" : "Home")
            }
            // In the store: eggs, milk, bread, in that order.
            for item in ["Eggs", "Milk", "Bread"] { phone.tickItem(item, of: "Groceries", in: "Home") }
            let shown = phone.shownItems("Groceries", in: "Home")
            expect(shown == ["Apples", "Coffee", "Bananas", "Bread", "Milk", "Eggs"], "grocery list shown \(shown)")
            phone.tick("Pay water bill", in: "Home")
            step("S1 Sep 30, shopping")
        }
        // ── Thu Oct 1, 8:00: the monthly kid things ─────────────────────
        part(2) {
            go(10, 1, hour: 8)
            let typedPTA = "PTA meeting 1st tuesday of the month 6:30pm"
            let pta = phone.pressReturn(typedPTA, in: "Kids")
            if live { phone.checkKept(typed: typedPTA, pta, "S2 PTA") }
            ptaID = pta?.id
            log("PTA: \(describe(lenaFind(ptaID)?.task)) in week \(pta?.weekStart.description ?? "-")")
            step("S2 Oct 1, PTA typed")
            let typedScouts = "scouts 2nd and 4th monday"
            let scouts = phone.smartAdd(typedScouts, in: "Kids")
            if live { phone.checkKept(typed: typedScouts, scouts, "S2 scouts") }
            scoutsID = scouts?.id
            log("Scouts: \(describe(lenaFind(scoutsID)?.task)) in week \(scouts?.weekStart.description ?? "-")")
            phone.showAddedElsewhere()  // wherever it went, she looks, then comes back
            phone.viewToday()
            step("S2 Oct 1, scouts typed")
            let typedPiano = "piano lesson every 4 weeks"
            let piano = phone.smartAdd(typedPiano, in: "Kids")
            if live { phone.checkKept(typed: typedPiano, piano, "S2 piano") }
            pianoID = piano?.id
            log("Piano: \(describe(lenaFind(pianoID)?.task)) in week \(piano?.weekStart.description ?? "-")")
            step("S2 Oct 1, piano typed")
            // Hide Until on the PTA: 1 Week Before (its date, Oct 6, is this week or next: it stays).
            if let t = lenaFind(ptaID), t.week == phone.week.startDay {
                let moved = phone.answerHideUntil(t.task.title, in: "Kids", .weekBefore)
                log("PTA answered 1 Week Before, moved: \(moved); now \(describe(lenaFind(ptaID)?.task)) week \(lenaFind(ptaID)?.week.description ?? "-")")
            } else {
                expect(false, "PTA isn't in this week to answer: \(lenaFind(ptaID).map { "\($0.week)" } ?? "gone")")
            }
            step("S2 Oct 1, PTA hides until a week before")
            expect(lenaFind(pianoID)?.task.asksHideUntil == true, "piano should ask Hide Until (Every Month)")
        }
        // ── Thu Oct 1, 16:15: soccer's alert; Mark Done ─────────────────
        part(1) {
            go(10, 1, hour: 16)
            let alert = phone.alerts(for: "Soccer practice").first { $0.day == day(10, 1) }
            expect(alert != nil, "no soccer alert for Thu Oct 1: \(phone.alerts.map { "\($0.title) \($0.day)" })")
            if let alert {
                expect(hourOf(alert.moment) == 16 && minuteOf(alert.moment) == 15, "soccer alert at \(alert.moment)")
                phone.waitFor(alert)
                expect(phone.markDone(alert), "Mark Done on soccer Thu didn't check it off")
            }
            step("S1 Oct 1, soccer Thu marked done from its alert")
            phone.tick("Call pediatrician", in: "Kids")
            step("S1 Oct 1, pediatrician")
        }
        part(1) {
            go(10, 2, hour: 18)
            phone.tick("Return library books", in: "Home")
            phone.tick("Order school photos", in: "Kids")
            step("S1 Oct 2")
            go(10, 3, hour: 10)
            for item in ["Apples", "Coffee"] { phone.tickItem(item, of: "Groceries", in: "Home") }
            step("S1 Oct 3")
            go(10, 4, hour: 10)
            phone.tickItem("Bananas", of: "Groceries", in: "Home")
            step("S1 Oct 4")
        }
        // ── Mon Oct 5, 8:00: a new week ─────────────────────────────────
        part(1) {
            let rollUp = go(10, 5, hour: 8)
            log(rollUpText(rollUp))
            let list = phone.find("Groceries", in: "Home")
            expect(list?.subtasks.allSatisfy(\.isCompleted) == true, "the grocery list came back without its checks: \(list?.subtasks.map { "\($0.title) \($0.isCompleted)" } ?? [])")
            step("S1 Oct 5, new week")
            phone.uncheckAll("Groceries", in: "Home")
            phone.closeCard("Home")
            expect(phone.find("Groceries", in: "Home")?.isListFolded == true, "closing Home didn't fold the list")
            step("S1 Oct 5, list unchecked and folded")
            // Practice off this Tuesday: Skip, Undo, then Skip for real. Since 2026-12-12 a Skip
            // counts down under the task with its own Undo (`beginSkip`, `cancelSkip`); it sets
            // no delete's Undo.
            expect(phone.alerts(for: "Soccer practice").contains { $0.day == day(10, 6) }, "no soccer alert Tue Oct 6 before the skip")
            if let t = soccer(3) {
                s.beginSkip(categoryID: phone.cardID("Kids"), taskID: t.id)
                step("S1 Oct 5, soccer Tue's Skip counting down")
                s.cancelSkip(t.id)
            }
            expect(soccer(3) != nil, "Undo didn't bring Soccer Tue back")
            expect(phone.alerts(for: "Soccer practice").contains { $0.day == day(10, 6) }, "Undo didn't bring soccer Tue's alert back")
            step("S1 Oct 5, skip undone")
            lenaSkipSoccer(3)
            expect(soccer(3) == nil, "Soccer Tue still here after Skip")
            expect(!phone.alerts(for: "Soccer practice").contains { $0.day == day(10, 6) }, "soccer Tue still alerts after Skip")
            step("S1 Oct 5, soccer Tue skipped for real")
        }
        // ── Mon Oct 5: Kids just this week, then not; PTA moved and back ───
        part(2) {
            log("Kids before Just this week: \(phone.tasks("Kids").map(describe))")
            s.setCategoryThisWeekOnly(phone.cardID("Kids"), true)
            let ptaNow = phone.find("PTA", in: "Kids")
            log("PTA in a Just this week card: \(describe(ptaNow))")
            let pianoNow = phone.find("piano", in: "Kids")
            log("Piano in a Just this week card: \(describe(pianoNow))")
            step("S2 Oct 5, Kids just this week")
            phone.view(weeksAhead: 1)
            log("next week while Kids is just this week: cards \(phone.week.categories.map(\.name))")
            phone.viewToday()
            s.setCategoryThisWeekOnly(phone.cardID("Kids"), false)
            let back = phone.find("PTA", in: "Kids")
            expect(back?.mode == .carryOver && back?.dateRepeat == .monthlyWeekday && back?.dateRepeatWeek == 1,
                   "PTA after Just this week off: \(describe(back))")
            expect(phone.find("piano", in: "Kids")?.asksHideUntil == true, "piano lost its Hide Until question: \(describe(phone.find("piano", in: "Kids")))")
            expect(soccer(5)?.mode == .repeating, "soccer Thu not Repeating again: \(describe(soccer(5)))")
            step("S2 Oct 5, Kids every week again")
            phone.moveTo("PTA", from: "Kids", to: "Home")
            step("S2 Oct 5, PTA moved to Home")
            phone.moveTo("PTA", from: "Home", to: "Kids")
            let moved = phone.find("PTA", in: "Kids")
            expect(moved?.mode == .carryOver && moved?.dateRepeat == .monthlyWeekday && moved?.dateRepeatShows == .weekBefore,
                   "PTA after Move to Home and back: \(describe(moved))")
            step("S2 Oct 5, PTA back in Kids")
        }
        // ── Mon Oct 5: next week saved ahead, the grocery run skipped there ─
        part(1) {
            phone.view(weeksAhead: 1)
            phone.addTyped("Bake sale cookies", in: "Kids")
            step("S1 Oct 5, next week saved")
            phone.skip("Groceries", in: "Home")
            expect(phone.find("Groceries", in: "Home") == nil, "Groceries still in the week of Oct 12 after Skip")
            step("S1 Oct 5, groceries skipped next week")
            phone.viewToday()
            phone.addItem("Butter", to: "Groceries", in: "Home")
            phone.tickItem("Milk", of: "Groceries", in: "Home")
            step("S1 Oct 5, Butter added this week")
            phone.view(weeksAhead: 1)
            expect(phone.find("Groceries", in: "Home") == nil, "the skip didn't hold after this week's list changed")
            phone.view(weeksAhead: 2)
            let after = phone.find("Groceries", in: "Home")
            expect(after?.subtasks.contains { $0.title == "Butter" } == true,
                   "the week after the skipped one has the list without Butter: \(after?.subtasks.map(\.title) ?? [])")
            step("S1 Oct 5, the week after the skip")
            phone.viewToday()
        }
        // ── Tue Oct 6, 19:00: PTA ────────────────────────────────────────
        part(2) {
            go(10, 6, hour: 19)
            log("PTA on its day: \(describe(phone.find("PTA", in: "Kids")))")
            phone.tick("PTA", in: "Kids")
            step("S2 Oct 6, PTA done")
        }
        part(1) {
            go(10, 6, hour: 20)
            phone.tick("Schedule dentist", in: "Home")
            step("S1 Oct 6")
        }
        part(2) {
            go(10, 7, hour: 9)
            let later = s.comingUp(after: phone.week).filter { $0.task.title.hasPrefix("PTA") }
            log("PTA in Later: \(later.map { "\($0.task.expiresOn.map(\.description) ?? "-") week \($0.weekStart.map(\.description) ?? "-")" })")
            expect(later.count == 1 && later.first?.task.expiresOn == day(11, 3), "PTA's next one isn't Nov 3 in Later")
            step("S2 Oct 7, PTA's next one")
        }
        // ── Thu Oct 8: soccer Thu snoozed, then practice cancelled ───────
        part(1) {
            go(10, 8, hour: 16)
            if let alert = phone.alerts(for: "Soccer practice").first(where: { $0.day == day(10, 8) }) {
                phone.waitFor(alert)
                phone.snooze(alert, hour: true)
                expect(phone.alerts.contains { $0.id.hasPrefix("snooze|") }, "the snooze isn't listed")
                step("S1 Oct 8, soccer snoozed")
                // Since 2026-12-12 a Skip counts down with its own Undo, and one made can't be
                // undone: she takes it back while it counts (the snooze stays), then ticks it.
                if let t = soccer(5) {
                    s.beginSkip(categoryID: phone.cardID("Kids"), taskID: t.id)
                    step("S1 Oct 8, soccer Thu's Skip counting down after its snooze")
                    s.cancelSkip(t.id)
                }
                expect(soccer(5) != nil, "Undo didn't bring soccer Thu back")
                expect(phone.alerts.contains { $0.id.hasPrefix("snooze|") && $0.title == "Soccer practice" }, "the snooze went with a Skip taken back")
                phone.tick("Soccer practice", in: "Kids")  // the first by prefix: Thu (Tue is skipped)
                step("S1 Oct 8, practice after all")
            } else {
                expect(false, "no soccer alert Thu Oct 8")
            }
        }
        // ── Mon Oct 12: the week the grocery run is skipped ──────────────
        part(1) {
            let rollUp = go(10, 12, hour: 8)
            log(rollUpText(rollUp))
            let titles = (rollUp?.leftBehind ?? []).map(\.task.title) + (rollUp?.done ?? []).map(\.task.title)
            log("skipped soccer Tue in Last Week: \(titles.filter { $0 == "Soccer practice" }.count)")
            expect(phone.find("Groceries", in: "Home") == nil, "Groceries is here in the week it was skipped")
            expect(soccer(3) != nil, "Soccer Tue isn't back the week after its skip")
            step("S1 Oct 12, new week")
        }
        part(2) {
            log("Scouts now: \(describe(phone.find("scouts", in: "Kids"))); Kids: \(phone.tasks("Kids").map(\.title))")
            step("S2 Oct 12, scouts")
        }
        part(1) {
            for d in [13, 14, 15, 16] {
                go(10, d, hour: 18)
                if d == 13, let t = soccer(3) { s.toggleTask(categoryID: phone.cardID("Kids"), taskID: t.id) }
                if d == 15, let t = soccer(5) { s.toggleTask(categoryID: phone.cardID("Kids"), taskID: t.id) }
                if d == 14 { phone.tick("Bake sale cookies", in: "Kids") }
                if d == 16 { phone.addTyped("Pick up dry cleaning", in: "Home"); phone.tick("Pick up dry cleaning", in: "Home") }
                step("S1 Oct \(d)")
            }
        }
        part(2) {
            go(10, 14, hour: 19)
            let piano = phone.find("piano", in: "Kids")
            log("Piano, unanswered: \(describe(piano))")
            expect(piano?.asksHideUntil == true, "piano stopped asking")
            step("S2 Oct 14, piano")
        }
        part(1) {
            go(10, 18, hour: 20)
            log("rating asks so far: \(phone.ratingAsks), active days \(s.ratingActiveDays)")
            step("S1 Oct 18")
            let rollUp = go(10, 19, hour: 8)
            log(rollUpText(rollUp))
            let list = phone.find("Groceries", in: "Home")
            expect(list != nil, "the grocery list isn't back the week after its skip")
            expect(list?.subtasks.contains { $0.title == "Butter" } == true,
                   "the grocery list came back without Butter, added the week before the skip: \(list?.subtasks.map(\.title) ?? [])")
            log("rating asks: \(phone.ratingAsks)")
            step("S1 Oct 19, the list is back")
        }
        part(2) {
            go(10, 21, hour: 9)
            log("Kids Oct 21: \(phone.tasks("Kids").map(describe))")
            step("S2 Oct 21")
        }
        // ── Scenario 3: clients and Denver ───────────────────────────────
        part(3) {
            go(10, 22, hour: 8)
            let okafor = phone.smartAdd("Okafor logo draft by friday", in: "Clients")
            if live { phone.checkKept(typed: "Okafor logo draft by friday", okafor, "S3 Okafor") }
            log("Okafor: \(describe(lenaFind(okafor?.id)?.task))")
            expect(lenaFind(okafor?.id)?.task.expiresOn == day(10, 23) && lenaFind(okafor?.id)?.task.mode == .carryOver,
                   "Okafor not a Carry Over deadline Fri: \(describe(lenaFind(okafor?.id)?.task))")
            step("S3 Oct 22, Okafor")
            phone.addTyped("Patel brand guide", in: "Clients", date: day(10, 30))
            expect(phone.find("Patel", in: "Clients")?.mode == .carryOver, "Patel by-then isn't here, carrying over")
            step("S3 Oct 22, Patel by then")
            let reyes = phone.addTyped("Reyes mood board", in: "Clients", mode: .oneTime, date: day(10, 29))
            expect(reyes?.weekStart == day(10, 26), "Reyes went to \(reyes?.weekStart.description ?? "-")")
            expect(s.leaving.contains { $0.task.id == reyes?.id }, "no leaving row for Reyes")
            step("S3 Oct 22, Reyes one-time next week")
            if let id = reyes?.id { s.undoLeaving(id) }
            expect(lenaFind(reyes?.id) == nil, "Undo on the leaving row left Reyes somewhere")
            step("S3 Oct 22, Reyes undone")
            let again = phone.addTyped("Reyes mood board", in: "Clients", mode: .oneTime, date: day(10, 29))
            phone.view(weeksAhead: 1)  // a week swipe while it's leaving
            expect(s.leaving.isEmpty, "a week swipe left a leaving row")
            step("S3 Oct 22, swiped while Reyes left")
            phone.viewToday()
            phone.addTyped("Hughes invoice reminder", in: "Clients", mode: .oneTime, date: day(10, 28))
            // The pop-up's Show: the add row sets `addedElsewhere` (TaskRowCard.handOver), not the
            // store, so the harness's `showAddedElsewhere()` finds none; go there as Show does.
            phone.view(day(10, 28))
            expect(phone.find("Hughes", in: "Clients") != nil, "Hughes isn't in the week of Oct 26")
            step("S3 Oct 22, Show")
            phone.viewToday()
            _ = again
            let invoice = phone.smartAdd("send invoice to Chen first week of the month", in: "Clients")
            if live { phone.checkKept(typed: "send invoice to Chen first week of the month", invoice, "S3 invoice") }
            invoiceID = invoice?.id
            log("Invoice: \(describe(lenaFind(invoiceID)?.task))")
            if let t = lenaFind(invoiceID)?.task, t.asksHideUntil == true, t.mode != .oneTime {
                phone.answerHideUntil(t.title, in: "Clients", .always)
            }
            if let t = lenaFind(invoiceID)?.task {
                phone.setCustomAlert(t.title, in: "Clients", time: 9 * 60, on: day(11, 2), at: 8 * 60)
            }
            log("Invoice with Custom…: \(describe(lenaFind(invoiceID)?.task))")
            step("S3 Oct 22, invoice with a custom alert")
            phone.fly(to: "America/Denver")
            log("Denver alerts: \(phone.alerts.map { "\($0.title) \($0.day) \($0.moment)" })")
            step("S3 Oct 22, Denver")
        }
        part(3) {
            go(10, 23, hour: 20)
            step("S3 Oct 23, Okafor not done")
            go(10, 24, hour: 10)
            log("Okafor late: \(describe(phone.find("Okafor", in: "Clients")))")
            step("S3 Oct 24")
            go(10, 25, hour: 18)
            phone.fly(to: "America/Chicago")
            step("S3 Oct 25, home")
            let rollUp = go(10, 26, hour: 8)
            log(rollUpText(rollUp))
            expect(phone.find("Okafor", in: "Clients") != nil, "the late Okafor draft didn't carry over")
            log("PTA this week: \(describe(phone.find("PTA", in: "Kids"))); piano: \(describe(phone.find("piano", in: "Kids")))")
            log("Clients Oct 26: \(phone.tasks("Clients").map(describe))")
            step("S3 Oct 26, new week")
            go(10, 27, hour: 10)
            phone.tick("Okafor", in: "Clients")
            step("S3 Oct 27, Okafor done late")
            go(10, 31, hour: 20)
            let custom = phone.alerts.filter { $0.id.hasPrefix("custom|") }
            log("custom alerts Oct 31: \(custom.map { "\($0.title) \($0.day) \($0.moment)" })")
            let tue = phone.alerts(for: "Soccer practice").first { $0.day == day(11, 3) }
            expect(tue.map { hourOf($0.moment) == 16 && minuteOf($0.moment) == 15 } ?? true, "soccer Nov 3 alert at \(tue?.moment.description ?? "-") across DST")
            step("S3 Oct 31")
            go(11, 1, hour: 12)
            step("S3 Nov 1, clocks back")
            go(11, 2, hour: 7)
            let customNow = phone.alerts.filter { $0.id.hasPrefix("custom|") }
            log("custom alerts Nov 2 7:00: \(customNow.map { "\($0.title) \($0.day) \($0.moment) from \($0.from)" })")
            expect(customNow.contains { $0.day == day(11, 2) && hourOf($0.moment) == 8 }, "the invoice's custom alert isn't at 8:00 Nov 2")
            step("S3 Nov 2, new week")
            if let t = lenaFind(invoiceID).flatMap({ _ in phone.find("send invoice", in: "Clients") }) {
                phone.setTime(t.title, in: "Clients", 9 * 60, alert: 24 * 60)
                log("Invoice 1 Day Before: \(describe(phone.find("send invoice", in: "Clients"))); alerts \(phone.alerts(for: t.title).map { "\($0.day) \($0.moment)" })")
            } else {
                expect(false, "no invoice this week: \(phone.tasks("Clients").map(\.title))")
            }
            step("S3 Nov 2, invoice 1 Day Before")
            go(11, 3, hour: 9)
            phone.addTyped("Okafor final files", in: "Clients", date: day(11, 6))
            log("final files: \(describe(phone.find("Okafor final files", in: "Clients")))")
            phone.setDate("Okafor final files", in: "Clients", nil)
            expect(phone.find("Okafor final files", in: "Clients")?.dayOfWeek == nil,
                   "Remove Date left the day: \(describe(phone.find("Okafor final files", in: "Clients")))")
            step("S3 Nov 3, Remove Date")
            go(11, 8, hour: 18)
            step("S3 Nov 8")
        }
        // ── Scenario 4: Thanksgiving ahead, away, back ───────────────────
        part(4) {
            go(11, 10, hour: 9)
            phone.view(day(11, 23))
            phone.addTyped("Brine the turkey", in: "Home", day: 4)
            step("S4 Nov 10, Thanksgiving week saved")
            lenaSkipSoccer(3)
            step("S4 Nov 10, soccer skipped Thanksgiving week")
            phone.tickItem("Eggs", of: "Groceries", in: "Home")
            log("Thanksgiving week's list: \(describe(phone.find("Groceries", in: "Home")))")
            step("S4 Nov 10, list there checked a bit")
            phone.viewToday()
            if let t = phone.find("Groceries", in: "Home") { s.renameTask(categoryID: phone.cardID("Home"), taskID: t.id, newTitle: "Grocery run") }
            phone.addItem("Cranberries", to: "Grocery run", in: "Home")
            phone.tickItem("Milk", of: "Grocery run", in: "Home")  // (Butter was lost by the skip: finding 1)
            phone.uncheckAll("Grocery run", in: "Home")
            step("S4 Nov 10, this week's list renamed and changed")
            phone.addTyped("Order holiday cards", in: "Home")
            phone.setCustomAlert("Order holiday cards", in: "Home", time: 8 * 60, on: day(11, 17), at: 8 * 60)
            step("S4 Nov 10, holiday cards with a custom alert")
            phone.view(day(11, 23))
            log("Thanksgiving week after the changes: \(phone.tasks("Home").map(describe)); Kids \(phone.tasks("Kids").map(describe))")
            phone.viewToday()
        }
        part(4) {
            go(11, 15, hour: 10)
            s.setWeekStartsOnSunday(true)
            log("Sunday weeks: this week \(phone.week.startDay); saved \(s.weeks.map(\.startDay).sorted())")
            log("custom alerts: \(phone.alerts.filter { $0.id.hasPrefix("custom|") }.map { "\($0.title) \($0.day) \($0.moment) from \($0.from)" })")
            expect(phone.alerts.contains { $0.id.hasPrefix("custom|") && $0.title == "Order holiday cards" && $0.day == day(11, 17) },
                   "the holiday cards' custom alert went with Sunday weeks")
            step("S4 Nov 15, Sunday weeks")
            phone.view(day(11, 25))
            expect(soccer(3) == nil, "soccer Tue Nov 24, skipped for Thanksgiving week, is back in it after the switch to Sunday weeks")
            log("Thanksgiving week (Sunday start): \(phone.week.startDay) Home \(phone.tasks("Home").map(describe)) Kids \(phone.tasks("Kids").map(describe)) skipped \(phone.week.skippedTasks?.map(\.task.title) ?? [])")
            phone.view(day(12, 1))
            log("the week after Thanksgiving (Sunday start): \(phone.week.startDay) skipped \(phone.week.skippedTasks?.map { "\($0.task.title) \($0.task.dayOfWeek ?? 0)" } ?? []) Kids \(phone.tasks("Kids").map(describe))")
            phone.viewToday()
            step("S4 Nov 15, Thanksgiving week looked at")
            go(11, 17, hour: 7)
            step("S4 Nov 17")
            go(11, 23, hour: 8)
            log("Nov 23: Home \(phone.tasks("Home").map(describe)) Kids \(phone.tasks("Kids").map(describe))")
            step("S4 Nov 23")
            let rollUp = go(12, 7, hour: 9)
            log(rollUpText(rollUp))
            log("Dec 7: Home \(phone.tasks("Home").map(describe)); Kids \(phone.tasks("Kids").map(describe)); Clients \(phone.tasks("Clients").map(describe))")
            let pta = phone.tasks("Kids").filter { $0.title.hasPrefix("PTA") }
            expect(pta.contains { $0.expiresOn == day(12, 1) }, "PTA's December one (Dec 1, late) isn't here: \(pta.map(describe))")
            step("S4 Dec 7, back from away")
            phone.relaunch()
            step("S4 Dec 7, relaunched")
            go(12, 20, hour: 10)
            step("S4 Dec 20")
        }
    }
}

@MainActor
struct PersonaLenaTests {
    @Test("Lena's family week: the grocery list, soccer skipped and snoozed, a week saved ahead with the list skipped")
    func scenario1() {
        let life = LenaLife(through: 1)
        life.run()
        life.phone.checkAllSurvivesRelaunch("S1, end")
    }

    @Test("Lena's monthly kid things: PTA, scouts, piano typed; Hide Until; Kids just this week; PTA moved and back")
    func scenario2() {
        let life = LenaLife(through: 2)
        life.run()
        life.phone.checkAllSurvivesRelaunch("S2, end")
    }

    @Test("Lena's clients and Denver: deadlines three ways, a custom alert across DST, Remove Date")
    func scenario3() {
        let life = LenaLife(through: 3)
        life.run()
        life.phone.checkAllSurvivesRelaunch("S3, end")
    }

    @Test("Lena's Thanksgiving ahead, Sunday weeks, two weeks away, back")
    func scenario4() {
        let life = LenaLife(through: 4)
        life.run()
        life.phone.checkAllSurvivesRelaunch("S4, end")
    }

    // MARK: Lena's lines, typed every way

    static let lines = [
        "PTA meeting 1st tuesday of the month 6:30pm", "PTA first Tue monthly 6:30 PM",
        "scouts 2nd and 4th monday", "Scouts every 2nd monday and 4th monday",
        "piano lesson every 4 weeks", "piano every four weeks",
        "Okafor logo draft by friday", "okafor logo by fri",
        "send invoice to Chen first week of the month", "Invoice Chen - 1st week of each month",
        "soccer practice tues thurs 4:30pm",
    ]

    static func shapes() -> [(String, ((String) -> ParsedTask)?)] {
        func digitsOut(_ w: String) -> String {
            w.split(separator: " ").filter { !$0.contains(where: \.isNumber) }.joined(separator: " ")
        }
        func firstNumber(_ w: String) -> Double? {
            w.split(separator: " ").compactMap { Double($0.filter(\.isNumber)) }.first
        }
        return [
            ("rules", nil),
            ("plain", { ParsedTask(title: $0) }),
            ("goal", { w in var p = ParsedTask(title: digitsOut(w)); if let n = firstNumber(w) { p.type = .goal; p.goalTarget = n }; return p }),
            ("amount-out", { ParsedTask(title: digitsOut($0)) }),
            ("list", { w in
                var p = ParsedTask(title: w.components(separatedBy: " and ").first ?? w)
                let parts = w.components(separatedBy: " and ")
                if parts.count > 1 { p.type = .list; p.items = Array(parts.dropFirst()) } else { p.type = .list; p.items = w.split(separator: " ").suffix(2).map(String.init) }
                return p }),
            ("repeating", { w in var p = ParsedTask(title: w); p.mode = .repeating; return p }),
            ("typo-fixed", { w in ParsedTask(title: w.prefix(1).uppercased() + w.dropFirst()) }),
        ]
    }

    @Test("Lena's lines, by Return and by ✨, with each model answer")
    func typedLines() {
        for line in Self.lines {
            for (shape, model) in Self.shapes() {
                for way in ["return", "smart"] where way == "smart" || shape == "rules" {
                    let p = LogicPhone(clock: TestClock(2099, 10, 1, hour: 8, timeZone: "America/Chicago"))
                    p.store.addCategory(name: "Kids", symbol: "star")
                    let placed = way == "return" ? p.pressReturn(line, in: "Kids") : p.smartAdd(line, in: "Kids", model: model)
                    let label = "“\(line)” \(way) \(shape)"
                    p.checkKept(typed: line, placed, label)
                    var t: ChecklistTask?
                    for w in p.store.weeks { for c in w.categories { if let f = c.tasks.first(where: { $0.id == placed?.id }) { t = f } } }
                    if t == nil, let v = p.store.selectedWeek { t = v.categories.flatMap(\.tasks).first { $0.id == placed?.id } }
                    if let t {
                        print("LENA LINE \(label) → “\(t.title)” \(t.taskType) \(t.mode) week \(placed?.weekStart.description ?? "-") day:\(t.dayOfWeek.map(String.init) ?? "-") date:\(t.expiresOn.map(\.description) ?? "-") repeat:\(t.dateRepeat.map { "\($0)" } ?? "-") w:\(t.dateRepeatWeek.map(String.init) ?? "-") d:\(t.dateRepeatDay.map(String.init) ?? "-") asks:\(t.asksHideUntil == true) time:\(t.timeOfDay.map(String.init) ?? "-") goal:\(t.goalTarget.map { "\($0)" } ?? "-") \(t.goalUnit ?? "") period:\(t.goalPeriod.map { "\($0)" } ?? "-") wd:\(t.goalWeekdays ?? []) items:\(t.subtasks.map(\.title)) offered:\(t.offeredDate.map { "\($0.day) \($0.repeats.map { "\($0)" } ?? "")" } ?? "-")")
                    } else {
                        print("LENA LINE \(label) → nothing")
                    }
                    p.checkAll(label)
                }
            }
        }
    }
}

// MARK: - Repros and probes

@MainActor
struct PersonaLenaRepros {
    /// Monday Oct 5, 2099, Chicago: a repeating grocery list, next week saved ahead, the list
    /// skipped there (the family's away that weekend).
    static func listSkippedInWeekSavedAhead() -> LogicPhone {
        let p = LogicPhone(clock: TestClock(2099, 10, 5, hour: 8, timeZone: "America/Chicago"))
        p.store.addCategory(name: "Home", symbol: "house")
        p.addTyped("Groceries", in: "Home", type: .list, mode: .repeating)
        for item in ["Milk", "Eggs"] { p.addItem(item, to: "Groceries", in: "Home") }
        p.view(weeksAhead: 1)
        p.addTyped("Bake sale cookies", in: "Home")  // next week saved
        p.skip("Groceries", in: "Home")
        p.viewToday()
        return p
    }

    @Test("Repro: an item added to this week's list after it was skipped in a week saved ahead is missing the week after the skip")
    func skipFreezesItems() {
        let p = Self.listSkippedInWeekSavedAhead()
        p.addItem("Butter", to: "Groceries", in: "Home")
        p.view(weeksAhead: 2)
        let items = p.find("Groceries", in: "Home")?.subtasks.map(\.title) ?? []
        #expect(items.contains("Butter"), "the week after the skipped one: \(items)")
        p.viewToday()
        p.pass(days: 14)
        let back = p.find("Groceries", in: "Home")?.subtasks.map(\.title) ?? []
        #expect(back.contains("Butter"), "two weeks on, the list came back as it was at the skip: \(back)")
    }

    @Test("Repro: a list renamed this week comes back under its old name the week after a skip in a week saved ahead")
    func skipFreezesName() {
        let p = Self.listSkippedInWeekSavedAhead()
        p.store.renameTask(categoryID: p.cardID("Home"), taskID: p.find("Groceries", in: "Home")!.id, newTitle: "Grocery run")
        p.view(weeksAhead: 2)
        #expect(p.tasks("Home").map(\.title).contains("Grocery run"), "the week after the skip: \(p.tasks("Home").map(\.title))")
    }

    @Test("Repro: a repeating list deleted this week still comes back the week after a skip in a week saved ahead")
    func skipBringsBackDeleted() {
        let p = Self.listSkippedInWeekSavedAhead()
        p.delete("Groceries", in: "Home")
        p.view(weeksAhead: 2)
        #expect(p.find("Groceries", in: "Home") == nil, "deleted (it stops repeating), but the week after the skip has it")
        p.viewToday()
        p.pass(days: 14)
        #expect(p.find("Groceries", in: "Home") == nil, "deleted two weeks ago, the list is back")
    }

    @Test("Repro: a card made Just this week with a monthly task dated next week loses the task before its date, and the month's repeat with it")
    func justThisWeekDropsLaterDate() {
        let p = LogicPhone(clock: TestClock(2099, 10, 26, hour: 9, timeZone: "America/Chicago"))
        p.store.addCategory(name: "Kids", symbol: "star")
        let placed = p.pressReturn("PTA meeting 1st tuesday of the month 6:30pm", in: "Kids")
        let pta = p.find("PTA", in: "Kids")
        #expect(pta?.expiresOn == p.day(2099, 11, 3) && placed?.weekStart == p.day(2099, 10, 26), "set-up: PTA Nov 3, here")
        p.answerHideUntil("PTA", in: "Kids", .always)  // stays here, carrying over until Nov 3
        p.store.setCategoryThisWeekOnly(p.cardID("Kids"), true)
        let now = p.find("PTA", in: "Kids")
        #expect(now?.mode != .oneTime || now?.expiresOn.map { $0 <= p.week.startDay.adding(days: 6) } == true,
                "a One-Time task dated after its week: \(String(describing: now?.mode)) \(String(describing: now?.expiresOn))")
        p.pass(days: 8)  // Tue Nov 3
        let all = p.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.filter { $0.title.hasPrefix("PTA") }
        let here = p.week.categories.flatMap(\.tasks).filter { $0.title.hasPrefix("PTA") }
        #expect(!here.isEmpty, "on Nov 3, its day, no PTA in this week (cards \(p.week.categories.map(\.name))); PTA in saved weeks: \(all.map { "\($0.mode) \($0.expiresOn?.description ?? "-")" })")
        p.pass(days: 2)
        let later = p.store.comingUp(after: p.week).filter { $0.task.title.hasPrefix("PTA") }
        #expect(!later.isEmpty || p.find("PTA", in: "Kids") != nil, "the PTA line ended: no December meeting anywhere")
    }

    @Test("Repro: “soccer practice tues thurs 4:30pm” loses Tuesday and Thursday")
    func soccerDaysLost() {
        let p = LogicPhone(clock: TestClock(2099, 10, 1, hour: 8, timeZone: "America/Chicago"))
        p.store.addCategory(name: "Kids", symbol: "star")
        let placed = p.smartAdd("soccer practice tues thurs 4:30pm", in: "Kids")
        p.checkKept(typed: "soccer practice tues thurs 4:30pm", placed, "soccer")
    }

    @Test("Repro: “scouts 2nd and 4th monday” is dated the 1st Monday, once")
    func scoutsWrongMonday() {
        let p = LogicPhone(clock: TestClock(2099, 10, 1, hour: 8, timeZone: "America/Chicago"))
        p.store.addCategory(name: "Kids", symbol: "star")
        let placed = p.smartAdd("scouts 2nd and 4th monday", in: "Kids")
        // Oct 2099: Mondays 5, 12, 19, 26; the 2nd and 4th are the 12th and the 26th.
        let monday = placed.map { $0.weekStart }  // a Monday task in that week: its Monday
        #expect(monday != p.day(2099, 10, 5), "scouts went to the week of the 1st Monday, Oct 5, One-Time")
    }

    @Test("Repro: soccer skipped in Thanksgiving week (saved ahead) is skipped the week after instead, once weeks start on Sunday (switched on a Sunday)")
    func skipMovesWithSundayWeeks() {
        let p = LogicPhone(clock: TestClock(2099, 11, 10, hour: 9, timeZone: "America/Chicago"))  // Tue, Monday weeks
        p.store.addCategory(name: "Kids", symbol: "star")
        p.addTyped("Soccer practice", in: "Kids", mode: .repeating, day: 3)
        p.view(p.day(2099, 11, 24))
        p.addTyped("Brine the turkey", in: "Kids", day: 4)  // Thanksgiving week (Nov 23–29) saved
        p.skip("Soccer practice", in: "Kids")
        p.viewToday()
        p.pass(days: 5)  // Sun Nov 15
        p.store.setWeekStartsOnSunday(true)
        p.view(p.day(2099, 11, 24))  // Thanksgiving week, now Sun Nov 22
        #expect(p.find("Brine", in: "Kids") != nil, "Brine the turkey kept its Wednesday, Nov 25")
        #expect(p.find("Soccer practice", in: "Kids") == nil, "Tue Nov 24's practice, skipped, is back in Thanksgiving week")
        p.view(p.day(2099, 12, 1))
        #expect(p.find("Soccer practice", in: "Kids") != nil,
                "Tue Dec 1's practice is gone: the skip moved six days with the saved week (skipped \(p.week.skippedTasks?.map(\.task.title) ?? []))")
        p.checkAll("skip and Sunday weeks")
    }

    @Test("Repro: a Repeating task with an Every Month date, skipped in its date's week, never comes back: no next month")
    func skipRepeatingMonthly() {
        let p = LogicPhone(clock: TestClock(2099, 10, 5, hour: 9, timeZone: "America/Chicago"))  // Mon
        p.store.addCategory(name: "Kids", symbol: "star")
        p.addTyped("Bring PTA snacks", in: "Kids", mode: .repeating, day: 3, date: p.day(2099, 10, 6), repeats: .monthlyWeekday, repeatWeek: 1)
        print("LENA SNACKS set: \(p.find("Bring PTA snacks", in: "Kids").map { "\($0.mode) \($0.expiresOn?.description ?? "-") \($0.dateRepeat.map { "\($0)" } ?? "-") w\($0.dateRepeatWeek ?? 0) asks \($0.asksHideUntil == true)" } ?? "none")")
        p.skip("Bring PTA snacks", in: "Kids")
        p.checkAll("snacks skipped")
        for d in [2, 7, 7, 7, 7] {
            p.pass(days: d)
            p.checkAll("snacks, \(p.today)")
        }
        let all = p.store.weeks.flatMap { w in w.categories.flatMap(\.tasks).filter { $0.title == "Bring PTA snacks" }.map { "\(w.startDay): \($0.mode) \($0.expiresOn?.description ?? "-") \($0.dateRepeat.map { "\($0)" } ?? "-")" } }
        print("LENA SNACKS after: \(all)")
        #expect(all.contains { $0.contains("2099-11-03") }, "no Nov 3 snacks after the October one was skipped: \(all)")
    }

    @Test("Probe (control): the same Repeating task with an Every Month date, not skipped")
    func repeatingMonthlyControl() {
        let p = LogicPhone(clock: TestClock(2099, 10, 5, hour: 9, timeZone: "America/Chicago"))
        p.store.addCategory(name: "Kids", symbol: "star")
        p.addTyped("Bring PTA snacks", in: "Kids", mode: .repeating, day: 3, date: p.day(2099, 10, 6), repeats: .monthlyWeekday, repeatWeek: 1)
        for d in [2, 7, 7, 7, 7] { p.pass(days: d); p.checkAll("control, \(p.today)") }
        let all = p.store.weeks.flatMap { w in w.categories.flatMap(\.tasks).filter { $0.title == "Bring PTA snacks" }.map { "\(w.startDay): \($0.mode) \($0.expiresOn?.description ?? "-") \($0.dateRepeat.map { "\($0)" } ?? "-")" } }
        print("LENA CONTROL after: \(all)")
        #expect(all.contains { $0.contains("2099-11-03") }, "control: no Nov 3 snacks: \(all)")
    }

    @Test("Probe: the week's title, with the store's clock in 2099 and the real one in 2026")
    func titleYear() {
        let p = LogicPhone(clock: TestClock(2099, 10, 5, hour: 9, timeZone: "America/Chicago"))
        print("LENA TITLE \(p.week.displayTitle) / with the store's now: \(p.week.displayTitle(now: p.clock.now))")
    }

    @Test("Probe: Lena's soccer and scouts lines, other ways")
    func probe() {
        let lines = ["soccer practice tues thurs", "soccer practice tue thu 4:30pm", "soccer practice Tue, Thu 4:30pm",
                     "soccer practice tues and thurs at 4:30", "soccer practice tuesdays and thursdays 4:30pm",
                     "Soccer practice Tue Thu", "gym mon wed fri 6am", "soccer tues/thurs 4:30",
                     "scouts 2nd and 4th mondays", "scouts on the 2nd and 4th monday of the month",
                     "scouts 2nd monday of the month", "PTA meeting 1st tues of the month 6:30", "piano lesson every 4 weeks on thursday"]
        for line in lines {
            let p = LogicPhone(clock: TestClock(2099, 10, 1, hour: 8, timeZone: "America/Chicago"))
            p.store.addCategory(name: "Kids", symbol: "star")
            let placed = p.smartAdd(line, in: "Kids")
            var t: ChecklistTask?
            for w in p.store.weeks { for c in w.categories { if let f = c.tasks.first(where: { $0.id == placed?.id }) { t = f } } }
            if let t {
                print("LENA PROBE “\(line)” → “\(t.title)” \(t.taskType) \(t.mode) week \(placed!.weekStart) day:\(t.dayOfWeek.map(String.init) ?? "-") date:\(t.expiresOn.map(\.description) ?? "-") repeat:\(t.dateRepeat.map { "\($0)" } ?? "-") w:\(t.dateRepeatWeek.map(String.init) ?? "-") time:\(t.timeOfDay.map(String.init) ?? "-") goal:\(t.goalTarget.map { "\($0)" } ?? "-") period:\(t.goalPeriod.map { "\($0)" } ?? "-") wd:\(t.goalWeekdays ?? [])")
            }
        }
    }
}
