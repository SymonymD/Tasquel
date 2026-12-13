//
//  PersonaMarcoTests.swift
//  TasquelTests
//
//  /logic-test, 2026-12-12, on Tasquel 1.3 (release-1.3 at 9b886ae). Marco's weeks through the
//  store. The harness is shared and not to be changed: LogicTestHarness.swift,
//  LogicTest13Harness.swift, LogicTest13LateHarness.swift and LogicTestDec12Harness.swift.
//  Your own helpers go in this file, inside your own types (`MarcoLife`, or a
//  `private extension LogicPhone` whose names start with `marco`), so another
//  tester's file can run beside it.
//

import Testing
import Foundation
@testable import Tasquel

/// Marco's life as one timeline: each scenario replays the ones before it (checks off, so a
/// failure is reported once, by the scenario it belongs to) and then lives its own steps with
/// checks on. Day one: noon, Tue Sep 15, 2099, Chicago.
@MainActor
final class MarcoLife {
    let phone = LogicPhone(clock: TestClock(2099, 9, 15, timeZone: "America/Chicago"))
    var live = false
    var s: ChecklistStore { phone.store }

    // MARK: Checks and logs

    /// After every step: every invariant (only while this scenario is the live one).
    func step(_ name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkEvery(name, sourceLocation: sourceLocation) }
    }
    func expect(_ ok: Bool, _ message: @autoclosure () -> String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { #expect(ok, "\(message())", sourceLocation: sourceLocation) }
    }
    func log(_ text: String) { if live { print("MARCO \(phone.today): \(text)") } }
    func kept(_ typed: String, _ placed: (id: UUID, weekStart: DayKey)?, _ name: String,
              sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkKept(typed: typed, placed, name, sourceLocation: sourceLocation) }
    }
    func d(_ month: Int, _ day: Int, _ year: Int = 2099) -> DayKey { DayKey(year: year, month: month, day: day) }

    static func describe(_ t: ChecklistTask) -> String {
        var parts = ["“\(t.title)”", "\(t.taskType)", "\(t.mode)"]
        if t.isCompleted { parts.append("DONE") }
        if let d = t.dayOfWeek { parts.append("day \(d)") }
        if let e = t.expiresOn { parts.append("date \(e)\(t.expiresWithWeek ? "(wk)" : "")") }
        if let r = t.dateRepeat { parts.append("rep \(r)\(t.dateRepeatWeek.map { "#\($0)" } ?? "")\(t.dateRepeatDay.map { " d\($0)" } ?? "")") }
        if let h = t.dateRepeatShows { parts.append("hide \(h)") }
        if t.asksHideUntil == true { parts.append("ASKS") }
        if let o = t.offeredDate { parts.append("offer \(o.day)\(o.repeats.map { " \($0)" } ?? "")") }
        if let tm = t.timeOfDay { parts.append("time \(tm / 60):\(String(format: "%02d", tm % 60))") }
        if let g = t.goalTarget { parts.append("goal \(g) \(t.goalUnit ?? "") \(t.goalPeriod.map { "\($0)" } ?? "week") prog \(t.goalProgress ?? 0)") }
        if !t.subtasks.isEmpty { parts.append("items \(t.subtasks.map(\.title))") }
        if t.isPastDue == true { parts.append("PASTDUE") }
        if t.carriedFrom != nil { parts.append("carried") }
        if t.repeatsFrom != nil { parts.append("repeatCopy") }
        if t.isUserEdited { parts.append("edited") }
        return parts.joined(separator: " · ")
    }

    /// Every saved week from two weeks back (and the one on screen, if it's a page), card by card.
    func dump(_ title: String, cards: Set<String> = ["Prep", "Vendors", "Staff", "Admin"]) {
        guard live else { return }
        var out = "MARCO DUMP \(title) — today \(phone.today), viewing \(s.selectedWeek?.startDay.description ?? "?"), Sunday weeks \(s.weekStartsOnSunday), pending skips \(s.pendingSkips.count)\n"
        var weeks = s.weeks.sorted { $0.startDay < $1.startDay }
        if let v = s.selectedWeek, !weeks.contains(where: { $0.startDay == v.startDay }) { weeks.append(v) }
        for w in weeks where w.startDay >= phone.today.adding(days: -14) {
            let shown = s.selectedWeek?.startDay == w.startDay ? (s.selectedWeek ?? w) : w
            out += "  week \(w.startDay)\(s.weeks.contains { $0.id == w.id } ? "" : " (page)")\((w.skippedTasks ?? []).isEmpty ? "" : " skipped \((w.skippedTasks ?? []).map(\.task.title))")\((w.userOrderedCategories ?? []).isEmpty ? "" : " dragged \(w.userOrderedCategories ?? [])")\n"
            for c in shown.categories where cards.contains(c.name) && !c.tasks.isEmpty {
                out += "    [\(c.name)]\n"
                for t in c.tasks { out += "      \(Self.describe(t))\n" }
            }
        }
        print(out)
    }

    /// A task by its ID, in the saved weeks or the week on screen.
    func task(_ id: UUID) -> ChecklistTask? {
        for w in s.weeks + [s.selectedWeek].compactMap({ $0 }) {
            for c in w.categories { if let t = c.tasks.first(where: { $0.id == id }) { return t } }
        }
        return nil
    }

    /// Every task in the card on screen whose name starts so.
    func all(_ prefix: String, in card: String) -> [ChecklistTask] {
        phone.tasks(card).filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }
    }
    /// The one still to come (not late, not done) of this name in the card on screen.
    func upcoming(_ prefix: String, in card: String) -> ChecklistTask? {
        all(prefix, in: card).first { $0.isPastDue != true && !$0.isCompleted && ($0.expiresOn.map { $0 >= phone.today } ?? true) }
    }
    func order(_ card: String) -> [String] { phone.tasks(card).map(\.title) }

    /// The checkbox, on one row (by the task, not its name: a late copy of a name comes first).
    func tick(_ t: ChecklistTask?, in card: String, _ name: String) {
        guard let t else { expect(false, "\(name): nothing to check off in \(card)"); return }
        s.toggleTask(categoryID: phone.cardID(card), taskID: t.id)
        step(name)
    }

    /// The Hide Until pop-up (ContentView's `hideUntilAlert`, asked as soon as the screen is
    /// calm, no Cancel): `store.hideUntilQuestion`, answered with `setHideUntil`, as
    /// `answerHideUntil` does. (The harness's `answerHideUntil` reads the choices without the
    /// repeat's count, so it offers none for every N months; this reads them as the pop-up does.)
    @discardableResult
    func answer(_ choice: RepeatShows, _ name: String, expecting title: String? = nil) -> Bool {
        guard let q = s.hideUntilQuestion else { log("\(name): no Hide Until pop-up"); return false }
        if let title { expect(q.title.lowercased().hasPrefix(title.lowercased()), "\(name): the pop-up asks for “\(q.title)”, not “\(title)”") }
        let pick = q.choices.contains(choice) ? choice : q.choices[0]
        let moved = s.setHideUntil(categoryID: q.categoryID, taskID: q.taskID, pick)
        log("\(name): Hide Until pop-up for “\(q.title)” (\(q.choices.map(\.label)), “\(q.when)”) → \(pick.label), moved \(moved)")
        step(name + " (answered)")
        return moved
    }

    /// Typed in the card's add row: ✨ (`smart`) or Return; then the Diaz check and every invariant.
    @discardableResult
    func type(_ text: String, in card: String, smart: Bool, _ name: String,
              model: ((String) -> ParsedTask)? = nil, sourceLocation: SourceLocation = #_sourceLocation) -> ChecklistTask? {
        let placed = smart ? phone.smartAdd(text, in: card, model: model) : phone.pressReturn(text, in: card)
        kept(text, placed, name, sourceLocation: sourceLocation)
        step(name, sourceLocation: sourceLocation)
        let t = placed.flatMap { task($0.id) }
        log("typed “\(text)” (\(smart ? "✨" : "Return")) → \(t.map(Self.describe) ?? "nothing") in the week of \(placed?.weekStart.description ?? "-")")
        return t
    }

    /// The date's calendar on one row (as the harness's `setDate`, by the task).
    func setDate(_ t: ChecklistTask, in card: String, _ day: DayKey?, repeats: DateRepeat? = nil,
                 repeatWeek: Int? = nil, hideUntil pick: RepeatShows? = nil) {
        let id = phone.cardID(card)
        let unchanged = day != nil && day == t.expiresOn && !t.expiresWithWeek && repeats == t.dateRepeat
            && (repeatWeek == nil || repeatWeek == t.dateRepeatWeek)
        if !unchanged {
            s.setTaskDate(categoryID: id, taskID: t.id, lastDay: day, wholeWeek: false, repeats: repeats, repeatWeek: repeatWeek)
        }
        guard let pick, t.mode != .oneTime,
              let now = s.selectedWeek?.categories.first(where: { $0.id == id })?.tasks.first(where: { $0.id == t.id }) else { return }
        if now.calendarPickAnswers(pick, repeatChanged: repeats != t.dateRepeat) {
            s.setHideUntil(categoryID: id, taskID: t.id, pick)
        }
    }

    /// The calendar's rows: this week, the next six and two past, as "rings | chips".
    func calendarLog(_ title: String) {
        guard live else { return }
        var out = "MARCO CALENDAR \(title) — today \(phone.today)\n"
        let start = s.weekStartDay(containing: phone.clock.now)
        for k in -2...6 {
            let wk = start.adding(days: 7 * k)
            let row = phone.calendarWeek(of: wk)
            out += "  \(wk)\(k == 0 ? " (this)" : ""): rings \(row.days.sorted().map(\.description)) chips \(row.cards.map { "\($0.name) \($0.dates.map(\.description))" })\n"
        }
        print(out)
    }

    // MARK: Scenario 1: vendors typed, Tue Sep 15 → Tue Oct 20

    func s1() {
        step("S1.0 day one")
        for (n, sym) in [("Prep", "frying.pan"), ("Vendors", "shippingbox"), ("Staff", "person.3"), ("Admin", "folder")] {
            s.addCategory(name: n, symbol: sym)
        }
        step("S1.1 his four cards")

        // Vendors, typed as he'd text them.
        let l = type("linen service every other monday", in: "Vendors", smart: true, "S1.2 linen")
        expect(l?.dateRepeat == .everyTwoWeeks, "S1.2: “linen service every other monday” isn't Every 2 Weeks: \(l.map(Self.describe) ?? "nothing")")
        expect(l?.expiresOn == d(9, 21), "S1.2: linen's first date is \(l?.expiresOn?.description ?? "none"), not Mon Sep 21")
        answer(.weekBefore, "S1.2 linen")

        let g = type("grease trap cleaning every 3 months", in: "Vendors", smart: true, "S1.3 grease trap")
        expect(g?.dateRepeat == .everyMonths && g?.dateRepeatWeek == 3, "S1.3: grease trap isn't Every 3 Months: \(g.map(Self.describe) ?? "nothing")")
        expect(g?.expiresOn == d(12, 15), "S1.3: grease trap's first date is \(g?.expiresOn?.description ?? "none"), not one period on (Dec 15)")
        // He wants it in sight: Don't Hide.
        answer(.always, "S1.3 grease trap", expecting: "grease")
        // The last cleaning was Jul 1: the next is due Oct 1. He moves the date in the calendar.
        if let g = upcoming("grease", in: "Vendors") {
            setDate(g, in: "Vendors", d(10, 1), repeats: g.dateRepeat, repeatWeek: g.dateRepeatWeek)
            step("S1.3b grease trap dated Oct 1")
            log("grease after the calendar: \(upcoming("grease", in: "Vendors").map(Self.describe) ?? "gone")")
        }

        let h = type("hood cleaning quarterly", in: "Vendors", smart: true, "S1.4 hood")
        expect(h?.dateRepeat == .everyMonths && h?.dateRepeatWeek == 3, "S1.4: “hood cleaning quarterly” isn't Every 3 Months: \(h.map(Self.describe) ?? "nothing")")
        expect(h?.expiresOn == d(12, 15), "S1.4: hood cleaning's first date is \(h?.expiresOn?.description ?? "none"), not Dec 15")
        answer(.weekBefore, "S1.4 hood", expecting: "hood")

        let p = type("health permit renewal every year oct 15", in: "Admin", smart: false, "S1.5 health permit")
        expect(p?.dateRepeat == .yearly && p?.expiresOn == d(10, 15), "S1.5: the health permit isn't Every Year on Oct 15: \(p.map(Self.describe) ?? "nothing")")
        answer(.monthBefore, "S1.5 health permit", expecting: "health")

        type("pay produce invoice every 2 weeks", in: "Vendors", smart: true, "S1.6 produce invoice")
        answer(.weekBefore, "S1.6 produce invoice")

        type("payroll 1st and 15th", in: "Admin", smart: false, "S1.7 payroll")
        answer(.weekBefore, "S1.7 payroll")

        let st = type("staff meeting 1st and 3rd wednesday", in: "Staff", smart: false, "S1.8 staff meeting")
        expect(st?.dateRepeat == .monthlyWeekday && st?.dateRepeatWeek == 13, "S1.8: the staff meeting isn't two a month (1st & 3rd): \(st.map(Self.describe) ?? "nothing")")
        expect(st?.expiresOn == d(9, 16), "S1.8: the staff meeting's first date is \(st?.expiresOn?.description ?? "none"), not Wed Sep 16 (the 3rd)")
        answer(.weekBefore, "S1.8 staff meeting")

        let inv = type("inventory count last friday of every month", in: "Admin", smart: false, "S1.9 inventory")
        expect(inv?.dateRepeat == .monthlyWeekday && inv?.dateRepeatWeek == -1 && inv?.expiresOn == d(9, 25),
               "S1.9: inventory isn't the last Friday (Sep 25): \(inv.map(Self.describe) ?? "nothing")")
        answer(.weekBefore, "S1.9 inventory", expecting: "inventory")

        let tk = type("order turkeys by nov 20", in: "Vendors", smart: false, "S1.10 turkeys")
        expect(tk?.expiresOn == d(11, 20) && tk?.mode == .carryOver, "S1.10: turkeys isn't a deadline Nov 20: \(tk.map(Self.describe) ?? "nothing")")

        let wi = type("deep clean walk-in every 40 days", in: "Prep", smart: true, "S1.11 walk-in")
        expect(wi?.dateRepeat == .everyDays && wi?.dateRepeatWeek == 40 && wi?.expiresOn == d(10, 25),
               "S1.11: the walk-in isn't every 40 days from Oct 25: \(wi.map(Self.describe) ?? "nothing")")
        answer(.weekBefore, "S1.11 walk-in", expecting: "deep")
        expect(s.hideUntilQuestion == nil, "S1: a Hide Until pop-up is still waiting: \(s.hideUntilQuestion?.title ?? "")")
        dump("S1 after typing")
        calendarLog("S1 after typing")

        // The days go by. He opens the app every morning at 7.
        while phone.today < d(10, 20) {
            phone.pass(days: 1, hour: 7)
            let today = phone.today
            step("S1 day \(today)")
            switch today {
            case d(9, 16): tick(all("staff", in: "Staff").first { $0.expiresOn == d(9, 16) }, in: "Staff", "S1 staff meeting held Sep 16")
            case d(9, 21), d(10, 5), d(10, 19):
                let lt = all("linen", in: "Vendors").first { $0.expiresOn == today }
                expect(lt != nil, "S1 \(today): no linen service dated today in Vendors: \(all("linen", in: "Vendors").map(Self.describe))")
                tick(lt, in: "Vendors", "S1 linen picked up \(today)")
            case d(9, 25): tick(all("inventory", in: "Admin").first { $0.expiresOn == d(9, 25) }, in: "Admin", "S1 inventory counted Sep 25")
            case d(9, 28), d(10, 12):
                // The week between: the next linen pickup is here already, "Next Mon".
                let next = today.adding(days: 7)
                expect(all("linen", in: "Vendors").contains { $0.expiresOn == next },
                       "S1 \(today): the week before its date, Vendors has no linen service for \(next) (“Next Mon”): \(all("linen", in: "Vendors").map(Self.describe))")
            case d(10, 1), d(10, 15):
                if let pay = all("payroll", in: "Admin").first(where: { !$0.isCompleted }) { tick(pay, in: "Admin", "S1 payroll run \(today)") }
            case d(10, 7): tick(all("staff", in: "Staff").first { $0.expiresOn == d(10, 7) }, in: "Staff", "S1 staff meeting held Oct 7")
            case d(10, 13): tick(all("health", in: "Admin").first { $0.expiresOn == d(10, 15) }, in: "Admin", "S1 permit renewed Oct 13")
            default: break
            }
            if today == d(10, 2) || today == d(10, 9) {
                // S4: the grease trap, Every 3 Months, unpaid since Oct 1.
                let late = all("grease", in: "Vendors").filter { $0.expiresOn == d(10, 1) }
                expect(!late.isEmpty, "S1 \(today): the grease trap cleaning due Oct 1, unpaid, is gone from Vendors (S4): \(all("grease", in: "Vendors").map(Self.describe))")
                log("grease trap rows: \(all("grease", in: "Vendors").map(Self.describe))")
                log("produce rows: \(all("pay produce", in: "Vendors").map(Self.describe))")
            }
            if [d(9, 21), d(9, 28), d(10, 1), d(10, 2), d(10, 15), d(10, 16)].contains(today) {
                dump("S1 \(today)")
            }
        }
        dump("S1 end")
        calendarLog("S1 end")
        for name in ["grease", "pay produce", "payroll", "linen", "hood", "health", "staff", "inventory", "deep"] {
            for r in s.search(name) { log("search “\(name)”: week \(r.item.weekStart?.description ?? "?") [\(r.item.categoryName)] \(Self.describe(r.item.task))") }
        }
    }

    // MARK: Scenario 2: his Prep card's order, Tue Oct 20 → Mon Nov 16

    static let prep = ["Stocks", "Mise en place", "Bread dough", "Sauces", "Desserts", "Line check"]

    /// A saved week's card, by the week's first day.
    func savedCard(_ name: String, week start: DayKey) -> [ChecklistTask]? {
        s.weeks.first { $0.startDay == start }?.categories.first { $0.name == name }?.tasks
    }
    /// The names of `want` in the order `have` lists them.
    static func relative(_ have: [String], _ want: [String]) -> [String] {
        have.compactMap { h in want.first { h.lowercased().hasPrefix($0.lowercased()) } }
    }
    func logPrep(_ title: String) {
        guard live else { return }
        let start = s.weekStartDay(containing: phone.clock.now)
        var out = "MARCO PREP \(title) — today \(phone.today), viewing \(s.selectedWeek?.startDay.description ?? "?")\n"
        for k in -1...3 {
            let wk = start.adding(days: 7 * k)
            if let c = savedCard("Prep", week: wk) {
                out += "  \(wk) saved\((s.weeks.first { $0.startDay == wk }?.userOrderedCategories ?? []).contains("Prep") ? " (dragged)" : ""): \(c.map(\.title))\n"
            } else {
                let page = s.previewWeek(for: wk.adding(days: 3).date(in: s.calendar))
                out += "  \(wk) page: \(page.categories.first { $0.name == "Prep" }?.tasks.map(\.title) ?? [])\n"
            }
        }
        print(out)
    }

    var dragged: [String] = []
    var draggedWeek: DayKey?

    func s2() {
        // Tue Oct 20, 7 AM, the week of Oct 19. Prep, in the order the line works: Add Task puts
        // each new one on top, so he types them bottom first, Repeating picked.
        for name in Self.prep.reversed() {
            phone.addTyped(name, in: "Prep", mode: .repeating)
            step("S2.1 Prep: \(name)")
        }
        expect(Self.relative(order("Prep"), Self.prep) == Self.prep, "S2.1: Prep reads \(order("Prep"))")
        logPrep("S2.1 built")

        // Next week, saved ahead by editing it: a one-off braise, Desserts renamed.
        phone.view(weeksAhead: 1)
        step("S2.2 paged to next week")
        phone.addTyped("Braise short ribs", in: "Prep", mode: .oneTime)
        step("S2.3 next week: short ribs")
        if let t = phone.find("Desserts", in: "Prep") {
            s.renameTask(categoryID: phone.cardID("Prep"), taskID: t.id, newTitle: "Desserts & pastry")
            step("S2.4 next week: Desserts renamed")
        }
        logPrep("S2.4 next week saved")
        phone.viewToday()
        step("S2.5 back to this week")

        // This week: a new prep task (new go first), Sauces moved to Admin and back, Bread dough skipped.
        phone.addTyped("Pickle onions", in: "Prep")
        step("S2.6 pickle onions")
        expect(order("Prep").first == "Pickle onions", "S2.6: a new task isn't first in Prep: \(order("Prep"))")
        logPrep("S2.6 pickle onions")
        let beforeMove = order("Prep")
        phone.moveTo("Sauces", from: "Prep", to: "Admin")
        step("S2.7 Sauces moved to Admin")
        phone.moveTo("Sauces", from: "Admin", to: "Prep")
        step("S2.8 Sauces moved back to Prep")
        log("Prep before the move \(beforeMove), after it and back \(order("Prep"))")
        logPrep("S2.8 after Move to… and back")
        phone.skip("Bread dough", in: "Prep")
        step("S2.9 bread dough skipped this week")
        logPrep("S2.9 bread dough skipped")

        // A Hide Until that moves a new task ahead.
        type("sharpen knives every 6 weeks", in: "Prep", smart: true, "S2.10 knives")
        answer(.weekBefore, "S2.10 knives", expecting: "sharpen")
        logPrep("S2.10 knives answered")

        // A drag two weeks on: Line check above Desserts that week.
        phone.view(weeksAhead: 2)
        step("S2.11 paged two weeks on")
        draggedWeek = phone.week.startDay
        phone.drag("Line check", in: "Prep", by: -1)
        step("S2.12 Line check dragged up in the week of \(phone.week.startDay)")
        dragged = order("Prep")
        log("dragged Prep \(dragged)")
        phone.viewToday()
        step("S2.13 back to this week")
        logPrep("S2.13 after the drag")
        let earlyCalendar = phone.calendarWeek(of: d(11, 2))

        while phone.today < d(11, 16) {
            let today = phone.today.adding(days: 1)
            if today == d(11, 9) {
                // Mon Nov 9: flies to Los Angeles in the morning, opens the app there.
                phone.pass(days: 1, hour: 6)
                step("S2 \(today) before the flight")
                let before = phone.calendarWeek(of: today)
                phone.fly(to: "America/Los_Angeles")
                step("S2 \(today) landed in Los Angeles")
                expect(phone.calendarWeek(of: phone.today) == before, "S2 \(today): the Weeks calendar's row for this week changed with the flight: \(before.days.sorted()) → \(phone.calendarWeek(of: phone.today).days.sorted())")
                calendarLog("S2 in Los Angeles")
                continue
            }
            if today == d(11, 13) {
                phone.pass(days: 1, hour: 20)
                step("S2 \(today) evening in LA")
                phone.fly(to: "America/Chicago")
                step("S2 \(today) home in Chicago")
                calendarLog("S2 home from LA")
                continue
            }
            phone.pass(days: 1, hour: 7)
            step("S2 day \(today)")
            switch today {
            case d(10, 21), d(11, 4): tick(all("staff", in: "Staff").first { $0.expiresOn == today }, in: "Staff", "S2 staff meeting \(today)")
            case d(11, 2): tick(all("linen", in: "Vendors").first { $0.expiresOn == today }, in: "Vendors", "S2 linen \(today)")
            case d(10, 26):
                // The new week: Bread dough is back after its skip.
                let names = Self.relative(order("Prep"), Self.prep + ["Desserts & pastry"])
                log("Prep on \(today): \(order("Prep"))")
                if let m = names.firstIndex(of: "Mise en place") {
                    expect(names.indices.contains(m + 1) && names[m + 1] == "Bread dough",
                           "S2 \(today): Bread dough, back after its skip, isn't under Mise en place: \(order("Prep"))")
                }
                let walkIn = all("deep clean", in: "Prep")
                log("walk-in rows on \(today): \(walkIn.map(Self.describe))")
            case d(10, 31):
                log("inventory rows: \(all("inventory", in: "Admin").map(Self.describe))")
                // Every Month on a weekday isn't a bill (the user, 2026-12-13): missed, it's late
                // until its next one comes, never marked unpaid.
                expect(all("inventory", in: "Admin").contains { $0.expiresOn == d(10, 30) && $0.isPastDue != true },
                       "S2 \(today): the missed inventory count (last Friday, Oct 30) isn't late in Admin")
            default: break
            }
            if today == d(11, 1) {
                // DST ended at 2 AM: the week of Nov 2's row is as it was.
                log("calendar week of Nov 2 before DST \(earlyCalendar.days.sorted()) after \(phone.calendarWeek(of: d(11, 2)).days.sorted())")
                calendarLog("S2 DST night")
            }
            if [d(10, 26), d(11, 2), d(11, 9), d(11, 16)].contains(today) || today == d(10, 28) {
                logPrep("S2 \(today)")
            }
            if let dw = draggedWeek, today >= dw, let c = savedCard("Prep", week: dw) {
                let rel = Self.relative(c.map(\.title), ["Desserts", "Line check"])
                expect(rel == ["Line check", "Desserts"], "S2 \(today): the drag in the week of \(dw) is undone: \(c.map(\.title))")
            }
        }
        dump("S2 end")
        calendarLog("S2 end")
    }

    // MARK: Scenario 3: the countdown in busy weeks, Mon Nov 16 → Mon Dec 7

    func skipped(_ prefix: String, week start: DayKey) -> Bool {
        (s.weeks.first { $0.startDay == start }?.skippedTasks ?? []).contains { $0.task.title.lowercased().hasPrefix(prefix.lowercased()) }
    }

    func s3() {
        // Mon Nov 16: the staff meeting and the linen service are every week's now: Repeating.
        if let st = upcoming("staff", in: "Staff") {
            s.updateTaskMode(categoryID: phone.cardID("Staff"), taskID: st.id, mode: .repeating)
            step("S3.0 staff meeting made Repeating")
        }
        if let ln = all("linen", in: "Vendors").first(where: { !$0.isCompleted }) {
            s.updateTaskMode(categoryID: phone.cardID("Vendors"), taskID: ln.id, mode: .repeating)
            step("S3.0 linen made Repeating")
        }
        tick(all("linen", in: "Vendors").first { $0.expiresOn == d(11, 16) }, in: "Vendors", "S3.0 linen picked up Nov 16")
        dump("S3 start")
        logPrep("S3 start")

        phone.pass(days: 1, hour: 11)  // Tue Nov 17, mid-morning prep
        step("S3.1 Tue Nov 17")
        let start = phone.week.startDay
        let prepBefore = order("Prep")

        // a. Skip, then Undo: nothing changes.
        phone.startSkip("Stocks", in: "Prep")
        step("S3.2 Stocks counting down")
        expect(s.pendingSkips.count == 1 && phone.find("Stocks", in: "Prep") != nil, "S3.2: Stocks should stay, counting down")
        log("countdown ends \(s.pendingSkips.first?.ends?.description ?? "-") (the real clock), the store's now \(phone.clock.now)")
        phone.undoSkip("Stocks", in: "Prep")
        step("S3.3 Stocks Undo")
        expect(order("Prep") == prepBefore, "S3.3: Undo changed Prep: \(prepBefore) → \(order("Prep"))")

        // b. Confirm.
        phone.startSkip("Mise en place", in: "Prep")
        step("S3.4 Mise en place counting down")
        phone.confirmSkip("Mise en place", in: "Prep")
        step("S3.5 Mise en place confirmed")
        expect(phone.find("Mise en place", in: "Prep") == nil && skipped("Mise", week: start), "S3.5: Mise en place wasn't skipped")

        // c. The countdown ends.
        phone.startSkip("Line check", in: "Prep")
        step("S3.6 Line check counting down")
        phone.countdownEnds()
        step("S3.7 Line check's countdown over")
        expect(phone.find("Line check", in: "Prep") == nil && skipped("Line check", week: start), "S3.7: Line check wasn't skipped")

        // d. A Skip, then a chip in the calendar takes him to next week mid-count.
        phone.startSkip("Sauces", in: "Prep")
        step("S3.8 Sauces counting down")
        let nextWeek = start.adding(days: 7)
        let chips = phone.calendarWeek(of: nextWeek).cards
        log("next week's chips: \(chips.map { "\($0.name) \($0.dates)" })")
        if let chip = chips.first {
            phone.tapChip(chip.name, weekOf: nextWeek)
        } else {
            phone.view(weeksAhead: 1)
        }
        step("S3.9 a chip tapped mid-count")
        expect(s.pendingSkips.isEmpty && skipped("Sauces", week: start), "S3.9: the week change didn't skip Sauces first (pending \(s.pendingSkips.count))")
        phone.viewToday()
        step("S3.10 back to this week")

        // e. A Skip in a later week (it saves that week), then back to this week.
        phone.view(weeksAhead: 1)
        step("S3.11 next week")
        phone.startSkip("Desserts", in: "Prep")
        step("S3.12 Desserts counting down next week")
        phone.viewToday()
        step("S3.13 back to this week: Desserts skipped next week")
        expect(skipped("Desserts", week: nextWeek), "S3.13: Desserts isn't skipped in the week of \(nextWeek)")
        expect(phone.find("Desserts", in: "Prep") != nil, "S3.13: Desserts left this week too")

        // f. A Skip, then a short trip away.
        phone.startSkip("Bread dough", in: "Prep")
        step("S3.14 Bread dough counting down")
        phone.comeBack()
        step("S3.15 back from a minute away")
        expect(skipped("Bread dough", week: start), "S3.15: leaving didn't skip Bread dough")

        // g. A delete and its Undo while a Skip counts down.
        phone.startSkip("Stocks", in: "Prep")
        step("S3.16 Stocks counting down again")
        phone.delete("Pickle onions", in: "Prep")
        step("S3.17 pickle onions deleted")
        phone.undo()
        step("S3.18 the delete undone")
        expect(phone.find("Pickle onions", in: "Prep") != nil, "S3.18: Undo didn't bring Pickle onions back")
        expect(s.pendingSkips.count == 1 && phone.find("Stocks", in: "Prep") != nil, "S3.18: the Skip counting down didn't survive the delete's Undo (pending \(s.pendingSkips.count))")
        phone.countdownEnds()
        step("S3.19 Stocks' countdown over")
        expect(skipped("Stocks", week: start), "S3.19: Stocks wasn't skipped after the Undo")

        // h. A delete, then a Skip's countdown ends, then Undo (within the message's 5 s).
        phone.startSkip("Desserts", in: "Prep")
        step("S3.20 Desserts counting down")
        phone.delete("Pickle onions", in: "Prep")
        step("S3.21 pickle onions deleted again")
        phone.countdownEnds()
        step("S3.22 Desserts' countdown over, Undo still on screen")
        let undoAvailable = s.lastDelete != nil
        phone.undo()
        step("S3.23 Undo tapped")
        log("after a countdown ended under the delete's Undo: Undo available \(undoAvailable), pickle onions back \(phone.find("Pickle onions", in: "Prep") != nil)")
        // Pick 14b (2026-12-12): the countdown's end ended the Undo, so Pickle onions stays deleted.
        let pickleKept = phone.find("Pickle onions", in: "Prep") != nil
        logPrep("S3 after the countdowns")
        dump("S3 Nov 17")

        while phone.today < d(12, 7) {
            phone.pass(days: 1, hour: 7)
            let today = phone.today
            step("S3 day \(today)")
            switch today {
            case d(11, 18): tick(all("staff", in: "Staff").first { $0.expiresOn == today }, in: "Staff", "S3 staff meeting Nov 18")
            case d(11, 20): tick(all("order turkeys", in: "Vendors").first, in: "Vendors", "S3 turkeys ordered Nov 20")
            case d(11, 23):
                // The week after the skips: each back in its place.
                logPrep("S3 \(today)")
                let names = Self.prep + ["Desserts & pastry"] + (pickleKept ? ["Pickle onions"] : [])
                let want = Self.relative(prepBefore, names)
                let have = Self.relative(order("Prep"), names)
                expect(have == want.filter { !$0.hasPrefix("Desserts") }, "S3 \(today): after the skips Prep reads \(order("Prep")), not \(prepBefore) (less Desserts, skipped this week)")
            case d(11, 30):
                // The staff meeting's 1st Wednesday (Dec 2) and the linen's Monday (Nov 30): both skipped.
                dump("S3 Nov 30 before the skips", cards: ["Staff", "Vendors"])
                phone.startSkip("staff", in: "Staff")
                step("S3 staff meeting counting down, week of Dec 2")
                phone.countdownEnds()
                step("S3 staff meeting skipped the week of Dec 2")
                if let ln = all("linen", in: "Vendors").first(where: { $0.mode == .repeating }) {
                    log("linen this week: \(Self.describe(ln))")
                    phone.startSkip("linen", in: "Vendors")
                    phone.confirmSkip("linen", in: "Vendors")
                    step("S3 linen skipped the week of Nov 30")
                }
            default: break
            }
        }
        dump("S3 end")
        // S5: their next dates came.
        log("staff rows: \(all("staff", in: "Staff").map(Self.describe)); linen rows: \(all("linen", in: "Vendors").map(Self.describe))")
        expect(all("staff", in: "Staff").contains { $0.expiresOn == d(12, 16) },
               "S3 Dec 7: the staff meeting skipped the week of its 1st Wednesday has no 3rd Wednesday (Dec 16) here, “Next Wed”: \(all("staff", in: "Staff").map(Self.describe))")
        expect(all("linen", in: "Vendors").contains { $0.expiresOn == d(12, 14) },
               "S3 Dec 7: the linen service skipped in its date's week has no next one (Dec 14) here, “Next Mon”: \(all("linen", in: "Vendors").map(Self.describe))")
        calendarLog("S3 end")
    }

    // MARK: Scenario 4: the Weeks calendar through the holidays, Mon Dec 7 → Mon Dec 28

    func s4() {
        calendarLog("S4.0 Dec 7")
        // Tue Dec 8: the liquor license, every year Jan 15, a month's notice: moved ahead.
        phone.pass(days: 1, hour: 7)
        step("S4.1 Tue Dec 8")
        type("renew liquor license every year jan 15", in: "Admin", smart: true, "S4.2 liquor license")
        answer(.monthBefore, "S4.2 liquor license", expecting: "renew")
        calendarLog("S4.2 liquor license moved")

        while phone.today < d(12, 28) {
            phone.pass(days: 1, hour: 7)
            let today = phone.today
            step("S4 day \(today)")
            switch today {
            case d(12, 14):
                // The linen's Monday: a Skip counting down, then done.
                let wk = phone.week.startDay
                log("linen rows: \(all("linen", in: "Vendors").map(Self.describe))")
                if all("linen", in: "Vendors").contains(where: { $0.mode == .repeating }) {
                    phone.startSkip("linen", in: "Vendors")
                    step("S4 linen counting down")
                    let ringed = phone.calendarWeek(of: wk)
                    log("pending: rings \(ringed.days.sorted()) chips \(ringed.cards.map { "\($0.name) \($0.dates)" })")
                    phone.countdownEnds()
                    step("S4 linen skipped")
                    let after = phone.calendarWeek(of: wk)
                    log("skipped: rings \(after.days.sorted()) chips \(after.cards.map { "\($0.name) \($0.dates)" })")
                }
                calendarLog("S4 linen skipped")
            case d(12, 16):
                tick(all("staff", in: "Staff").first { $0.expiresOn == today }, in: "Staff", "S4 staff meeting held Dec 16")
                log("hood rows (due Dec 15, unpaid): \(all("hood", in: "Vendors").map(Self.describe))")
                expect(all("hood", in: "Vendors").contains { $0.expiresOn == d(12, 15) },
                       "S4 \(today): the hood cleaning (quarterly) due Dec 15, unpaid, is gone from Vendors (S4)")
                calendarLog("S4 staff meeting done")
            case d(12, 18):
                // Fri Dec 18: Sunday weeks, as the restaurant's schedule runs.
                let before = phone.calendarWeek(of: d(12, 21))
                phone.setSundayWeeks(true)
                step("S4 Sunday weeks")
                log("week of Dec 21 before \(before.days.sorted()); the Sunday week of Dec 20 after \(phone.calendarWeek(of: d(12, 21)).days.sorted())")
                calendarLog("S4 Sunday weeks")
            default: break
            }
        }
        dump("S4 end")
        calendarLog("S4 end")
        phone.relaunch()
        step("S4 relaunched")
        calendarLog("S4 after relaunch")
    }
}

/// The lines Marco types, and the model's answers to replay.
enum MarcoTyping {
    static let lines: [(text: String, card: String)] = [
        ("linen service every other monday", "Vendors"),
        ("grease trap cleaning every 3 months", "Vendors"),
        ("hood cleaning quarterly", "Vendors"),
        ("health permit renewal every year oct 15", "Admin"),
        ("pay produce invoice every 2 weeks", "Vendors"),
        ("payroll 1st and 15th", "Admin"),
        ("staff meeting 1st and 3rd wednesday", "Staff"),
        ("inventory count last friday of every month", "Admin"),
        ("order turkeys by nov 20", "Vendors"),
        ("deep clean walk-in every 40 days", "Prep"),
    ]

    /// The words back as a plain checkbox, and a goal or list the model might make.
    static func shapes(for text: String) -> [(String, ((String) -> ParsedTask)?)] {
        var out: [(String, ((String) -> ParsedTask)?)] = [("✨ rules", nil)]
        guard ["linen", "grease", "hood", "payroll"].contains(where: { text.hasPrefix($0) }) else { return out }
        out.append(("✨ model: plain", { ParsedTask(title: $0) }))
        if text.hasPrefix("linen") {
            out.append(("✨ model: repeating Monday checkbox", { _ in
                var p = ParsedTask(title: "Linen service", type: .checkbox, mode: .repeating); p.day = 2; return p }))
        } else if text.hasPrefix("grease") {
            out.append(("✨ model: goal of 3", { _ in
                var p = ParsedTask(title: "Grease trap cleaning", type: .goal, mode: .carryOver); p.goalTarget = 3; return p }))
        } else if text.hasPrefix("hood") {
            out.append(("✨ model: goal of 4", { _ in
                var p = ParsedTask(title: "Hood cleaning", type: .goal, mode: .repeating); p.goalTarget = 4; return p }))
        } else if text.hasPrefix("payroll") {
            out.append(("✨ model: list 1st, 15th", { _ in
                var p = ParsedTask(title: "Payroll", type: .list, mode: .carryOver); p.items = ["1st", "15th"]; return p }))
        }
        return out
    }
}

@MainActor
struct PersonaMarcoTests {
    @Test("Marco's vendors typed, Sep 15 → Oct 20: every N, two a month, every 2 weeks, bills paid and not, Hide Until")
    func scenario1() {
        let life = MarcoLife()
        life.live = true
        life.s1()
        life.phone.checkEverySurvivesRelaunch("S1, end")
    }

    @Test("Marco's Prep order, Oct 20 → Nov 16: next ones, late bills, Hide Until, Move to… and back, a skip, a week saved ahead, a drag, LA and DST")
    func scenario2() {
        let life = MarcoLife()
        life.s1()
        life.live = true
        life.s2()
        life.phone.checkEverySurvivesRelaunch("S2, end")
    }

    @Test("Marco's countdown in busy weeks, Nov 16 → Dec 7: Undo, Confirm, a chip, a later week, a trip, two a month and every 2 weeks skipped, a delete's Undo")
    func scenario3() {
        let life = MarcoLife()
        life.s1(); life.s2()
        life.live = true
        life.s3()
        life.phone.checkEverySurvivesRelaunch("S3, end")
    }

    @Test("Marco's Weeks calendar through the holidays, Dec 7 → Dec 28: next ones, skips, a Hide Until move, done tasks, Sunday weeks, relaunch")
    func scenario4() {
        let life = MarcoLife()
        life.s1(); life.s2(); life.s3()
        life.live = true
        life.s4()
        life.phone.checkEverySurvivesRelaunch("S4, end")
    }

    @Test("Marco's lines, by Return and by ✨, with every model shape")
    func everyWay() {
        for (line, card) in MarcoTyping.lines {
            for (how, model) in [("Return", nil)] + MarcoTyping.shapes(for: line) {
                let phone = LogicPhone(clock: TestClock(2099, 9, 15, timeZone: "America/Chicago"))
                for n in ["Prep", "Vendors", "Staff", "Admin"] { phone.store.addCategory(name: n, symbol: "folder") }
                let placed = how == "Return" ? phone.pressReturn(line, in: card) : phone.smartAdd(line, in: card, model: model)
                let step = "“\(line)” by \(how)"
                phone.checkKept(typed: line, placed, step)
                phone.checkEvery(step)
                let task = placed.flatMap { p in ((phone.store.weeks.first { $0.startDay == p.weekStart } ?? phone.store.selectedWeek)?.categories.flatMap(\.tasks) ?? []).first { $0.id == p.id } }
                print("MARCO TYPED \(step) → \(task.map(MarcoLife.describe) ?? "nothing") (week \(placed?.weekStart.description ?? "-")), asks: \(phone.store.hideUntilQuestion?.choices.map(\.label) ?? [])")
            }
        }
    }

    // MARK: Minimal repros

    private static func marcoPhone(_ m: Int, _ d: Int, hour: Int = 12, cards: [String]) -> LogicPhone {
        let phone = LogicPhone(clock: TestClock(2099, m, d, hour: hour, timeZone: "America/Chicago"))
        for n in cards { phone.store.addCategory(name: n, symbol: "folder") }
        return phone
    }

    @Test("Repro: two prep tasks skipped in one week come back next week out of order (Bread dough above Mise en place)")
    func reproTwoSkipsComeBackOutOfOrder() {
        let phone = Self.marcoPhone(11, 17, cards: ["Prep"])
        for name in ["Sauces", "Bread dough", "Mise en place", "Stocks"] { phone.addTyped(name, in: "Prep", mode: .repeating) }
        #expect(phone.tasks("Prep").map(\.title) == ["Stocks", "Mise en place", "Bread dough", "Sauces"])
        phone.skip("Mise en place", in: "Prep")
        phone.skip("Stocks", in: "Prep")
        phone.view(weeksAhead: 1)
        #expect(phone.tasks("Prep").map(\.title) == ["Stocks", "Mise en place", "Bread dough", "Sauces"],
                "next week's Prep, after two skips: \(phone.tasks("Prep").map(\.title))")
        phone.checkEvery("two skips, next week")
    }

    @Test("Repro: a task skipped, then a new one added on top: next week the skipped one comes back a place too high")
    func reproSkipThenNewTaskOnTop() {
        let phone = Self.marcoPhone(11, 17, cards: ["Prep"])
        for name in ["Bread dough", "Mise en place", "Stocks"] { phone.addTyped(name, in: "Prep", mode: .repeating) }
        phone.skip("Mise en place", in: "Prep")
        phone.addTyped("Pickle onions", in: "Prep")
        #expect(phone.tasks("Prep").map(\.title) == ["Pickle onions", "Stocks", "Bread dough"])
        phone.view(weeksAhead: 1)
        #expect(phone.tasks("Prep").map(\.title) == ["Pickle onions", "Stocks", "Mise en place", "Bread dough"],
                "next week's Prep: \(phone.tasks("Prep").map(\.title))")
    }

    // Kept as it is by the user's pick 14b (2026-12-12): a Skip's end ends a delete's Undo as
    // any change does. The checks below say so now.
    @Test("Repro: a delete's Undo goes when another task's Skip countdown ends under it (pick 14b: kept)")
    func reproSkipCountdownEndsDeleteUndo() {
        let phone = Self.marcoPhone(11, 17, hour: 11, cards: ["Prep"])
        phone.addTyped("Stocks", in: "Prep", mode: .repeating)
        phone.addTyped("Pickle onions", in: "Prep")
        phone.startSkip("Stocks", in: "Prep")
        phone.delete("Pickle onions", in: "Prep")
        #expect(phone.store.lastDelete != nil)
        // A second or two later Stocks' five seconds run out; the "Deleted … · Undo" message
        // has three seconds left.
        phone.countdownEnds()
        #expect(phone.store.lastDelete == nil, "the delete's Undo outlived Stocks' countdown (pick 14b: it ends)")
        #expect(phone.find("Pickle onions", in: "Prep") == nil)
        #expect(phone.find("Stocks", in: "Prep") == nil, "Stocks wasn't skipped")
    }

    @Test("Repro: a quarterly vendor bill set One-Time runs out unpaid, where a monthly one stays late (S4)")
    func reproQuarterlyOneTimeBillRunsOut() {
        let phone = Self.marcoPhone(9, 15, cards: ["Vendors"])
        let hood = phone.smartAdd("hood cleaning quarterly", in: "Vendors")
        let rent = phone.smartAdd("pay hood vendor bill dec 15", in: "Vendors")
        func row(_ id: UUID?) -> ChecklistTask? { id.flatMap { id in phone.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.id == id } } }
        #expect(row(hood?.id)?.dateRepeat == .everyMonths && row(hood?.id)?.expiresOn == DayKey(year: 2099, month: 12, day: 15))
        #expect(row(rent?.id)?.dateRepeat == .monthly && row(rent?.id)?.expiresOn == DayKey(year: 2099, month: 12, day: 15))
        // Both picked One-Time in their options: each goes into the week of Dec 15.
        phone.pickMode(.oneTime, "hood", in: "Vendors")
        phone.pickMode(.oneTime, "pay hood", in: "Vendors")
        // Neither paid: a week after Dec 15.
        phone.pass(days: 98)
        let monthly = phone.tasks("Vendors").filter { $0.title.hasPrefix("pay hood") && $0.expiresOn == DayKey(year: 2099, month: 12, day: 15) }
        let quarterly = phone.tasks("Vendors").filter { $0.title.hasPrefix("hood") && $0.expiresOn == DayKey(year: 2099, month: 12, day: 15) }
        #expect(!monthly.isEmpty, "the monthly bill isn't late in Vendors")
        #expect(!quarterly.isEmpty, "the quarterly bill (Every 3 Months) ran out unpaid: \(phone.tasks("Vendors").map(MarcoLife.describe))")
        phone.checkEvery("a week after Dec 15")
    }

    @Test("Repro: the model's list “Payroll” of “1st” and “15th” becomes “Payroll 1st” holding only “15th”")
    func reproPayrollListZooRule() {
        let phone = Self.marcoPhone(9, 15, cards: ["Admin"])
        let typed = "payroll 1st and 15th"
        let placed = phone.smartAdd(typed, in: "Admin", model: { _ in
            var p = ParsedTask(title: "Payroll", type: .list, mode: .carryOver); p.items = ["1st", "15th"]; return p })
        phone.checkKept(typed: typed, placed, "the model's list")
        let t = phone.tasks("Admin").first
        #expect(t?.title == "Payroll" && t?.subtasks.map(\.title) == ["1st", "15th"], "\(t.map(MarcoLife.describe) ?? "nothing")")
    }
}
