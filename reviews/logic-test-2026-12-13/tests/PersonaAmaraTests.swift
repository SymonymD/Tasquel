//
//  PersonaAmaraTests.swift
//  TasquelTests
//
//  /logic-test, 2026-12-13, on Tasquel 1.3 (release-1.3 at 07e3f59). Amara Okoye, a freelance
//  bookkeeper in Atlanta: her weeks through the store, Mon Nov 30, 2099 → late Feb 2100, away
//  Dec 21 → Jan 11 over the year's end. The harness is shared and not changed; Amara's own
//  helpers live in `AmaraLife`.
//

import Testing
import Foundation
@testable import Tasquel

/// Amara's life as one timeline: each scenario replays the ones before it with checks off (a
/// failure is reported once, by its own scenario), then lives its own steps with checks on.
@MainActor
final class AmaraLife {
    let phone = LogicPhone(clock: TestClock(2099, 11, 30, timeZone: "America/New_York"))
    var live = false
    var s: ChecklistStore { phone.store }
    /// Last Week as it opened on her way back (scenario 3).
    var backRollUp: WeekRollUp?

    // MARK: Checks and logs

    func step(_ name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkToday(name, sourceLocation: sourceLocation) }
    }
    func expect(_ ok: Bool, _ message: @autoclosure () -> String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { #expect(ok, "\(message())", sourceLocation: sourceLocation) }
    }
    func log(_ text: String) { if live { print("AMARA \(phone.today): \(text)") } }
    func d(_ month: Int, _ day: Int, _ year: Int = 2099) -> DayKey { DayKey(year: year, month: month, day: day) }
    func j(_ month: Int, _ day: Int) -> DayKey { DayKey(year: 2100, month: month, day: day) }

    static func describe(_ t: ChecklistTask) -> String {
        var parts = ["“\(t.title)”", "\(t.taskType)", "\(t.mode)"]
        if t.isCompleted { parts.append("DONE") }
        if let d = t.dayOfWeek { parts.append("day \(d)") }
        if let e = t.expiresOn { parts.append("date \(e)\(t.expiresWithWeek ? "(wk)" : "")") }
        if let r = t.dateRepeat { parts.append("rep \(r)\(t.dateRepeatWeek.map { "#\($0)" } ?? "")\(t.dateRepeatDay.map { " d\($0)" } ?? "")") }
        if let h = t.dateRepeatShows { parts.append("hide \(h)") }
        if t.asksHideUntil == true { parts.append("ASKS") }
        if let o = t.offeredDate { parts.append("offer \(o.day)") }
        if let tm = t.timeOfDay { parts.append("time \(tm / 60):\(String(format: "%02d", tm % 60))") }
        if let a = t.alertMinutesBefore, t.timeOfDay != nil { parts.append("alert -\(a)") }
        if let g = t.goalTarget { parts.append("goal \(g) \(t.goalUnit ?? "") \(t.goalPeriod.map { "\($0)" } ?? "week") prog \(t.goalProgress ?? 0)\(t.goalWeekdays.map { " days \($0)" } ?? "")") }
        if !t.subtasks.isEmpty { parts.append("items \(t.subtasks.map(\.title))") }
        if t.isPastDue == true { parts.append("PASTDUE") }
        if let g = t.givesWayIn { parts.append("givesWay \(g)") }
        if let k = t.skipsDates, !k.isEmpty { parts.append("skips \(k)") }
        if t.carriedFrom != nil { parts.append("carried") }
        if t.repeatsFrom != nil { parts.append("repeatCopy") }
        return parts.joined(separator: " · ")
    }

    func dump(_ title: String, from: Int = -7, to: Int = 35) {
        guard live else { return }
        var out = "AMARA DUMP \(title) — today \(phone.today), viewing \(s.selectedWeek?.startDay.description ?? "?")\n"
        var weeks = s.weeks.sorted { $0.startDay < $1.startDay }
        if let v = s.selectedWeek, !weeks.contains(where: { $0.startDay == v.startDay }) { weeks.append(v) }
        for w in weeks where w.startDay >= phone.today.adding(days: from) && w.startDay <= phone.today.adding(days: to) {
            let shown = s.selectedWeek?.startDay == w.startDay ? (s.selectedWeek ?? w) : w
            out += "  week \(w.startDay)\(s.weeks.contains { $0.id == w.id } ? "" : " (page)")"
            if let sk = w.skippedDates, !sk.isEmpty { out += " skippedDates \(sk.map { "\($0.title)@\($0.date)" })" }
            if let m = w.missedDates, !m.isEmpty { out += " missed \(m.map { "\($0.task.title) \($0.dates)" })" }
            out += "\n"
            for c in shown.categories where !c.tasks.isEmpty {
                out += "    [\(c.name)]\n"
                for t in c.tasks { out += "      \(Self.describe(t))\(s.isForeseen(t.id) ? " · AHEAD" : "")\n" }
            }
        }
        print(out)
    }

    func task(_ id: UUID) -> ChecklistTask? {
        for w in [s.selectedWeek].compactMap({ $0 }) + s.weeks {
            for c in w.categories { if let t = c.tasks.first(where: { $0.id == id }) { return t } }
        }
        return nil
    }
    func all(_ prefix: String, in card: String) -> [ChecklistTask] {
        phone.tasks(card).filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }
    }

    @discardableResult
    func answer(_ choice: RepeatShows, _ name: String) -> Bool {
        guard let q = s.hideUntilQuestion else { log("\(name): no Hide Until pop-up"); return false }
        let pick = q.choices.contains(choice) ? choice : q.choices[0]
        let moved = s.setHideUntil(categoryID: q.categoryID, taskID: q.taskID, pick)
        log("\(name): Hide Until pop-up for “\(q.title)” (\(q.choices.map(\.label)), “\(q.when)”) → \(pick.label), moved \(moved)")
        step(name + " (answered)")
        return moved
    }

    @discardableResult
    func type(_ text: String, in card: String, smart: Bool, _ name: String,
              model: ((String) -> ParsedTask)? = nil, sourceLocation: SourceLocation = #_sourceLocation) -> ChecklistTask? {
        let placed = smart ? phone.smartAdd(text, in: card, model: model) : phone.pressReturn(text, in: card)
        if live { phone.checkKept(typed: text, placed, name, sourceLocation: sourceLocation) }
        step(name, sourceLocation: sourceLocation)
        let t = placed.flatMap { p in s.weeks.first { $0.startDay == p.weekStart }?.categories.flatMap(\.tasks).first { $0.id == p.id } ?? task(p.id) }
        log("typed “\(text)” (\(smart ? "✨" : "Return")) → \(t.map(Self.describe) ?? "nothing") in the week of \(placed?.weekStart.description ?? "-")")
        return t
    }

    func tick(_ t: ChecklistTask?, in card: String, _ name: String) {
        guard let t else { expect(false, "\(name): nothing to check off in \(card)"); return }
        s.toggleTask(categoryID: phone.cardID(card), taskID: t.id)
        step(name)
    }

    func remindersLog(_ title: String) {
        guard live else { return }
        print("AMARA REMINDERS \(title) — today \(phone.today)\n" + s.expiryReminders.map { "  \($0.day) \($0.time / 60):00 \($0.title) | \($0.body)" }.joined(separator: "\n"))
    }
    func alertsLog(_ title: String) {
        guard live else { return }
        print("AMARA ALERTS \(title) — today \(phone.today)\n" + s.timeAlerts.map { "  \($0.day) \($0.title) | \($0.body)" }.joined(separator: "\n"))
    }
    func calendarLog(_ title: String, weeks: ClosedRange<Int> = -1...6) {
        guard live else { return }
        var out = "AMARA CALENDAR \(title) — today \(phone.today)\n"
        let start = s.weekStartDay(containing: phone.clock.now)
        for k in weeks {
            let wk = start.adding(days: 7 * k)
            let row = phone.calendarWeek(of: wk)
            out += "  \(wk): rings \(row.days.sorted().map(\.description)) chips \(row.cards.map { "\($0.name) \($0.dates.map(\.description))" })\n"
        }
        print(out)
    }
    func datesLog(_ title: String) {
        guard live, let w = s.selectedWeek else { return }
        let o = s.weekOverview(for: w)
        print("AMARA DATES \(title) — week \(w.startDay): " + o.dates.map { "\($0.categoryName): \(Self.describe($0.task))" }.joined(separator: "\n    "))
    }
    func skippedLog(_ title: String) {
        guard live else { return }
        print("AMARA SKIPPED \(title) — week \(phone.week.startDay): \(phone.skippedLines.map { "\($0.title) \($0.date?.description ?? "this week") bringBack=\($0.canBringBack)" })")
    }
    func rollUpLog(_ r: WeekRollUp?) {
        guard live else { return }
        guard let r else { print("AMARA ROLLUP none"); return }
        var out = "AMARA ROLLUP \(r.weekStart)…\(r.throughWeek) sinceBreak \(r.isSinceBreak)\n"
        out += "  done: \(r.done.map(\.task.title))\n  carried: \(r.carriedOver.map(\.task.title))\n"
        for i in r.leftBehind {
            out += "  left: \(i.categoryName) \(Self.describe(i.task)) week \(i.weekStart?.description ?? "-")\(r.ranOut.contains(i.id) ? " RANOUT" : "")\(r.backOn[i.id].map { " back \($0)" } ?? "")\(r.missed[i.id].map { " missed \($0)" } ?? "")\(r.notedMissed.contains(i.id) ? " NOTED" : "")\n"
        }
        print(out)
    }

    /// A row of the card on screen by its task, not its name.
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

    // MARK: Scenario 1: her clients typed, Mon Nov 30 → Mon Dec 7

    func s1() {
        step("S1.0 day one")
        for (n, sym) in [("Clients", "person.2"), ("Taxes", "building.columns"), ("Admin", "tray")] {
            s.addCategory(name: n, symbol: sym)
        }
        step("S1.1 her three cards")

        let inv = type("client invoices 1st and 3rd monday", in: "Clients", smart: true, "S1.2 invoices")
        expect(inv?.dateRepeat == .monthlyWeekday && inv?.dateRepeatWeek == 13, "S1.2: invoices aren't two a month on the 1st & 3rd Monday: \(inv.map(Self.describe) ?? "nothing")")
        expect(inv?.expiresOn == d(12, 7), "S1.2: invoices' first date is \(inv?.expiresOn?.description ?? "none"), not Mon Dec 7 (the 1st Monday)")
        answer(.weekBefore, "S1.2 invoices")

        // "quarterly" mid-line isn't read (the spec: only ending the words, or "every quarter"):
        // a plain Carry Over. The Q4 estimate is due Jan 15: she sets it in the calendar.
        let tax = type("pay quarterly estimated taxes", in: "Taxes", smart: true, "S1.3 quarterly taxes")
        log("quarterly taxes typed: \(tax.map(Self.describe) ?? "nothing")")
        if let tax {
            setDate(tax, in: "Taxes", j(1, 15), repeats: .everyMonths, repeatWeek: 3)
            step("S1.3b taxes Every 3 Months from Jan 15")
            answer(.weekBefore, "S1.3b quarterly taxes")
        }

        let tax2 = type("estimated taxes every 3 months", in: "Taxes", smart: true, "S1.4 taxes every 3 months")
        expect(tax2?.dateRepeat == .everyMonths && tax2?.dateRepeatWeek == 3 && tax2?.expiresOn == j(2, 28),
               "S1.4: “estimated taxes every 3 months” isn't Every 3 Months from Feb 28: \(tax2.map(Self.describe) ?? "nothing")")
        answer(.always, "S1.4 taxes every 3 months")
        // Two lines for one bill: she keeps the first and deletes the second.
        if let t2 = tax2 { s.deleteTask(categoryID: phone.cardID("Taxes"), taskID: t2.id); step("S1.4b second taxes line deleted") }

        let pay = type("run payroll every 14 days", in: "Admin", smart: true, "S1.5 payroll")
        expect(pay?.dateRepeat == .everyTwoWeeks, "S1.5: payroll isn't Every 2 Weeks (the spec reads every 14 days so): \(pay.map(Self.describe) ?? "nothing")")
        expect(pay?.expiresOn == d(12, 14), "S1.5: payroll's first date is \(pay?.expiresOn?.description ?? "none"), not Dec 14")
        answer(.weekBefore, "S1.5 payroll")

        let dom = type("renew domain every year feb 3", in: "Clients", smart: true, "S1.6 domain")
        expect(dom?.dateRepeat == .yearly && dom?.expiresOn == j(2, 3), "S1.6: the domain isn't Every Year on Feb 3, 2100: \(dom.map(Self.describe) ?? "nothing")")
        answer(.monthBefore, "S1.6 domain")

        let lap = type("back up laptop every week", in: "Admin", smart: true, "S1.7 laptop")
        expect(lap?.mode == .repeating, "S1.7: “back up laptop every week” isn't Repeating: \(lap.map(Self.describe) ?? "nothing")")

        let rec = type("bank rec every month on the 5th", in: "Admin", smart: true, "S1.8 bank rec")
        expect(rec?.dateRepeat == .monthly && rec?.expiresOn == d(12, 5), "S1.8: bank rec isn't Every Month from Dec 5: \(rec.map(Self.describe) ?? "nothing")")
        answer(.weekBefore, "S1.8 bank rec")

        let calls = type("client calls 3 days a week", in: "Clients", smart: false, "S1.9 client calls (Return)")
        log("client calls goalDays \(calls?.goalDays.map(String.init) ?? "-")")
        expect(calls?.isDayGoal == true && calls?.goalDays == 3, "S1.9: “client calls 3 days a week” by Return isn't a days goal of 3: \(calls.map(Self.describe) ?? "nothing")")

        let acme = type("invoice acme 2 weeks from friday", in: "Clients", smart: true, "S1.10 acme")
        expect(acme?.expiresOn == d(12, 18), "S1.10: “invoice acme 2 weeks from friday” is dated \(acme?.expiresOn?.description ?? "none"), not Fri Dec 18")
        // She fixes the date in the calendar.
        if let acme { setDate(acme, in: "Clients", d(12, 18)); step("S1.10b acme dated Dec 18") }

        // Laptop: Carry Over, and an Every Week date on Friday: a deadline every week (S7).
        phone.pickMode(.carryOver, "back up laptop", in: "Admin")
        step("S1.11 laptop Carry Over")
        phone.setDate("back up laptop", in: "Admin", d(12, 4), repeats: .everyDays, repeatWeek: 7)
        step("S1.12 laptop Every Week from Fri Dec 4")
        let lap2 = phone.find("back up laptop", in: "Admin")
        expect(lap2?.dateRepeat == .everyDays && lap2?.dateRepeatWeek == 7 && lap2?.expiresOn == d(12, 4) && lap2?.mode == .carryOver,
               "S1.12: laptop isn't a Carry Over deadline every week from Dec 4: \(lap2.map(Self.describe) ?? "gone")")
        log("laptop reminder: \(phone.reminders(for: "back up").map { "\($0.day) \($0.title)" })")
        if s.hideUntilQuestion != nil { answer(.always, "S1.12 laptop") }

        // Duplicates: the bank rec typed again (same date: marked), Acme on another Friday (not).
        let rec2 = type("bank rec every month on the 5th", in: "Admin", smart: true, "S1.13 bank rec again")
        if s.hideUntilQuestion != nil { answer(.weekBefore, "S1.13 bank rec again") }
        let dupes = phone.week.categories.first { $0.name == "Admin" }?.duplicateTaskIDs ?? []
        expect(rec2.map { dupes.contains($0.id) } == true, "S1.13: the bank rec typed twice on the same date isn't marked Duplicate")
        if let rec2 { s.deleteTask(categoryID: phone.cardID("Admin"), taskID: rec2.id); step("S1.13b second bank rec deleted") }
        let acme2 = type("invoice acme friday", in: "Clients", smart: true, "S1.14 acme on Friday")
        let cdupes = phone.week.categories.first { $0.name == "Clients" }?.duplicateTaskIDs ?? []
        expect(acme2.map { !cdupes.contains($0.id) } == true, "S1.14: “invoice acme” on Dec 4 and on Dec 18 is marked Duplicate: \(acme2.map(Self.describe) ?? "")")
        if let acme2 { s.deleteTask(categoryID: phone.cardID("Clients"), taskID: acme2.id); step("S1.14b acme Friday deleted") }
        dump("S1 typed")
        remindersLog("S1 typed")

        // Friday: the backup done. Then Monday Dec 7 (the bank rec's Dec 5 unpaid over the weekend).
        phone.pass(days: 4)
        step("S1.15 Fri Dec 4")
        tick(phone.find("back up laptop", in: "Admin"), in: "Admin", "S1.15b laptop backed up")
        let r = phone.pass(days: 3)
        rollUpLog(r)
        step("S1.16 Mon Dec 7")
        dump("S1 Dec 7")
        let late = all("bank rec", in: "Admin")
        expect(late.count == 1 && late.first?.expiresOn == d(12, 5), "S1.16: the unpaid bank rec (a bill) isn't one row, late, on Dec 5: \(late.map(Self.describe))")
        tick(late.first, in: "Admin", "S1.17 bank rec done late")
        tick(all("client invoices", in: "Clients").first { $0.expiresOn == d(12, 7) }, in: "Clients", "S1.18 Dec 7 invoices sent")
        let lapNow = all("back up laptop", in: "Admin")
        expect(lapNow.count == 1 && lapNow.first?.expiresOn == d(12, 11), "S1.18: laptop this week isn't one row on Fri Dec 11: \(lapNow.map(Self.describe))")
        phone.relaunch()
        step("S1.19 relaunched")
    }

    // MARK: Scenario 2: holiday skips planned, Mon Dec 7 → Fri Dec 18

    func s2() {
        dump("S2 start")
        // Looking ahead: the week of Dec 21.
        phone.view(weeksAhead: 2)
        dump("S2 ahead Dec 21", from: 0, to: 21)
        if let inv = phone.find("client invoices", in: "Clients"), s.isForeseen(inv.id) {
            expect(inv.expiresOn == d(12, 21), "S2.2: the invoices shown ahead in the week of Dec 21 are dated \(inv.expiresOn?.description ?? "none")")
            phone.skipAhead("client invoices", in: "Clients")
            step("S2.2 Dec 21 invoices skipped ahead")
        } else { expect(false, "S2.2: no invoices shown ahead in the week of Dec 21: \(all("client", in: "Clients").map(Self.describe))") }
        if let lap = phone.find("back up laptop", in: "Admin"), s.isForeseen(lap.id) {
            phone.skipAhead("back up laptop", in: "Admin")
            step("S2.3 Dec 25 laptop skipped ahead")
        } else { log("S2.3: laptop in the week of Dec 21: \(all("back up", in: "Admin").map(Self.describe))") }
        skippedLog("S2.3 week of Dec 21")
        phone.view(weeksAhead: 3)
        dump("S2 ahead Dec 28", from: 0, to: 28)
        if let p = phone.find("run payroll", in: "Admin"), s.isForeseen(p.id) {
            expect(p.expiresOn == d(12, 28), "S2.4: payroll shown ahead in the week of Dec 28 is dated \(p.expiresOn?.description ?? "none")")
            phone.skipAhead("run payroll", in: "Admin")
            step("S2.4 Dec 28 payroll skipped ahead")
        } else { log("S2.4: payroll in the week of Dec 28: \(all("run payroll", in: "Admin").map(Self.describe))") }
        if let lap = phone.find("back up laptop", in: "Admin"), s.isForeseen(lap.id) {
            expect(lap.expiresOn == j(1, 1), "S2.5: laptop shown ahead in the week of Dec 28 is dated \(lap.expiresOn?.description ?? "none"), not Jan 1 (Dec 25 skipped)")
            phone.skipAhead("back up laptop", in: "Admin")
            step("S2.5 Jan 1 laptop skipped ahead")
        } else { log("S2.5: laptop in the week of Dec 28: \(all("back up", in: "Admin").map(Self.describe))") }
        skippedLog("S2.5 week of Dec 28")
        // Bring Back the Jan 1 backup (she might be home that day), then skip it again.
        if phone.skippedLines.contains(where: { $0.title.lowercased().hasPrefix("back up") }) {
            phone.bringBack("back up laptop")
            step("S2.6 Jan 1 laptop brought back")
            dump("S2 after bring back", from: 0, to: 28)
            skippedLog("S2.6")
            if let lap = phone.find("back up laptop", in: "Admin"), s.isForeseen(lap.id) {
                expect(lap.expiresOn == j(1, 1), "S2.6: brought back, laptop ahead isn't Jan 1: \(Self.describe(lap))")
                phone.skipAhead("back up laptop", in: "Admin")
                step("S2.7 Jan 1 laptop skipped again")
            } else { expect(false, "S2.6: brought back, no laptop shown ahead in the week of Dec 28: \(all("back up", in: "Admin").map(Self.describe))") }
        }
        // (She forgets the Jan 4 invoices and the Jan 8 backup: not shown ahead yet.)
        phone.view(weeksAhead: 4)
        dump("S2 ahead Jan 4", from: 0, to: 42)

        // The Q4 taxes (hidden until the week of Jan 4): she'll pay with her return by Jan 31,
        // so she skips the Jan 15 payment there (S9).
        if let t = phone.find("pay quarterly", in: "Taxes") {
            log("taxes before skip: \(Self.describe(t)), canSkip \(ChecklistStore.canSkip(t))")
            phone.startSkip("pay quarterly", in: "Taxes")
            phone.confirmSkip("pay quarterly", in: "Taxes")
            step("S2.8 Jan 15 taxes skipped")
            skippedLog("S2.8")
            dump("S2 taxes skipped", from: 0, to: 140)
            log("taxes reminders after skip: \(phone.reminders(for: "pay quarterly").map { "\($0.day) \($0.title)" })")
        } else { expect(false, "S2.8: no taxes row in the week of Jan 4: \(phone.tasks("Taxes").map(Self.describe))") }
        phone.viewToday()

        // Hide Until on the monthly one: the bank rec Don't Hide.
        if let b = phone.find("bank rec", in: "Admin") {
            setDate(b, in: "Admin", b.expiresOn, repeats: b.dateRepeat, repeatWeek: b.dateRepeatWeek, hideUntil: .always)
            step("S2.9 bank rec Don't Hide")
        } else { log("S2.9: no bank rec row this week") }
        dump("S2 Dec 7 end", from: 0, to: 35)
        for name in ["client invoices", "back up laptop", "run payroll", "pay quarterly", "bank rec", "renew domain"] {
            log("reminders \(name): \(phone.reminders(for: name).map { "\($0.day) \($0.title) — \($0.body)" })")
        }
        expect(!phone.reminders(for: "client invoices").contains { $0.body.contains("December 21") }, "S2.10: a reminder comes for the Dec 21 invoices she skipped")
        expect(!phone.reminders(for: "run payroll").contains { $0.body.contains("December 28") }, "S2.10: a reminder comes for the Dec 28 payroll she skipped")

        phone.pass(days: 7)
        step("S2.11 Mon Dec 14")
        tick(all("run payroll", in: "Admin").first { $0.expiresOn == d(12, 14) }, in: "Admin", "S2.12 Dec 14 payroll run")
        dump("S2 Dec 14", from: 0, to: 35)
        skippedLog("S2.12 week of Dec 14")
        phone.view(weeksAhead: 1); skippedLog("S2.12 week of Dec 21"); dump("S2 Dec 14 ahead +1", from: 0, to: 14)
        phone.view(weeksAhead: 2); skippedLog("S2.12 week of Dec 28"); dump("S2 Dec 14 ahead +2", from: 0, to: 21)
        phone.viewToday()
        phone.pass(days: 4)
        step("S2.13 Fri Dec 18")
        tick(phone.find("back up laptop", in: "Admin"), in: "Admin", "S2.14 laptop backed up Dec 18")
        tick(phone.find("invoice acme", in: "Clients"), in: "Clients", "S2.15 Acme invoiced")
        remindersLog("S2 Dec 18")
        dump("S2 Dec 18", from: 0, to: 35)
        phone.relaunch()
        step("S2.16 relaunched")
    }

    // MARK: Scenario 3: away over the year end, Fri Dec 18 → Mon Jan 11

    func s3() {
        // She leaves Dec 21 and opens the app again on Mon Jan 11.
        let r = phone.pass(days: 24)
        backRollUp = r ?? phone.lastRollUp
        rollUpLog(r)
        step("S3.1 back Mon Jan 11")
        dump("S3 back", from: -28, to: 35)
        // Noted while away: the Jan 4 invoices and the Jan 8 backup; never a skipped date.
        let noted = phone.week.missedDates ?? []
        log("noted missed: \(noted.map { "\($0.categoryName) \($0.task.title) \($0.dates)" })")
        let notedDates = Set(noted.flatMap(\.dates))
        for skipped in [d(12, 21), d(12, 25), d(12, 28), j(1, 1)] {
            expect(!notedDates.contains(skipped), "S3.2: \(skipped), a date she skipped ahead, is noted missed: \(noted.map { "\($0.task.title) \($0.dates)" })")
        }
        let invMissed = backRollUp?.leftBehind.first { $0.task.title.lowercased().hasPrefix("client invoices") }
        expect(invMissed.flatMap { backRollUp?.missed[$0.id] } == [j(1, 4)], "S3.2: Last Week doesn't say the Jan 4 invoices were missed (placed before she left, given way to Jan 18)")
        expect(notedDates.contains(j(1, 8)), "S3.2: the Jan 8 backup (not skipped, missed while away) isn't noted missed: \(noted.map { "\($0.task.title) \($0.dates)" })")
        // The bank rec (a bill) stays late, one row; Jan 5 unpaid.
        let rec = all("bank rec", in: "Admin")
        expect(rec.count == 1 && rec.first?.expiresOn == j(1, 5), "S3.3: the unpaid bank rec isn't one row late on Jan 5: \(rec.map(Self.describe))")
        // The invoices: next Jan 18, alone.
        let inv = all("client invoices", in: "Clients")
        expect(inv.count == 1 && inv.first?.expiresOn == j(1, 18), "S3.4: the invoices after the gap aren't one row on Jan 18: \(inv.map(Self.describe))")
        // Laptop: the Jan 8 deadline gave way to Jan 15.
        let lap = all("back up laptop", in: "Admin")
        expect(lap.count == 1 && lap.first?.expiresOn == j(1, 15), "S3.5: laptop isn't one row on Jan 15: \(lap.map(Self.describe))")
        // Payroll Jan 11 (today), Dec 28 skipped.
        let pay = all("run payroll", in: "Admin")
        expect(pay.count == 1 && pay.first?.expiresOn == j(1, 11), "S3.6: payroll isn't one row on Jan 11: \(pay.map(Self.describe))")
        // Taxes: Jan 15 skipped → Apr 15; not here.
        expect(all("pay quarterly", in: "Taxes").isEmpty, "S3.7: the taxes she skipped for Jan 15 are here: \(phone.tasks("Taxes").map(Self.describe))")
        skippedLog("S3.7 week of Jan 11")

        // Bring the Jan 4 invoices from Last Week: she sends them late.
        let brought = phone.bringFromLastWeek("client invoices", backRollUp)
        expect(brought != nil, "S3.8: Last Week's Bring on “client invoices · missed Jan 4 · next Jan 18” brought nothing")
        if let id = brought {
            step("S3.8 Jan 4 invoices brought")
            let b = task(id)
            log("brought: \(b.map(Self.describe) ?? "?")")
            let dupes = phone.week.categories.first { $0.name == "Clients" }?.duplicateTaskIDs ?? []
            expect(!dupes.contains(id), "S3.8: the brought Jan 4 invoices are marked Duplicate beside the Jan 18 one (S8)")
            tick(b, in: "Clients", "S3.9 late invoices sent")
        }
        // The Jan 8 backup, noted while away: Bring makes it here with no date, beside Jan 15's (S8).
        if let id = phone.bringFromLastWeek("back up laptop", backRollUp) {
            step("S3.9b Jan 8 backup brought")
            let dupes = phone.week.categories.first { $0.name == "Admin" }?.duplicateTaskIDs ?? []
            log("brought backup: \(task(id).map(Self.describe) ?? "?"), duplicate \(dupes.contains(id))")
            tick(task(id), in: "Admin", "S3.9c late backup done")
        }
        dump("S3 after bring", from: 0, to: 14)
        tick(all("run payroll", in: "Admin").first, in: "Admin", "S3.10 Jan 11 payroll run")
        // A one-off deadline: 1099s by Jan 29.
        let ten99 = type("send 1099s by jan 29", in: "Taxes", smart: true, "S3.11 1099s")
        log("1099s: \(ten99.map(Self.describe) ?? "nothing")")
        remindersLog("S3 Jan 11")
        for r in s.expiryReminders {
            let low = r.title.lowercased()
            let isBillOrDeadline = low.hasPrefix("bank rec") || low.hasPrefix("pay quarterly") || low.hasPrefix("estimated taxes") || low.hasPrefix("send 1099")
            if r.title.contains(" is due ") { expect(isBillOrDeadline, "S3.12: “\(r.title)” says due, but it's a date that repeats, not a bill") }
            else if isBillOrDeadline { expect(false, "S3.12: “\(r.title)” isn't “is due”, but it's a bill or a one-off deadline") }
        }
        phone.relaunch()
        step("S3.13 relaunched")
    }

    // MARK: Scenario 4: days, dates and times against each other, Jan 11 → late Feb

    func s4() {
        // a. A Monday task given a Thursday date.
        let callAcme = type("call acme monday", in: "Clients", smart: false, "S4.1 call acme monday")
        log("call acme: \(callAcme.map(Self.describe) ?? "nothing")")
        phone.setDate("call acme", in: "Clients", j(1, 14))
        step("S4.2 call acme dated Thu Jan 14")
        let ca = phone.find("call acme", in: "Clients")
        log("call acme dated: \(ca.map(Self.describe) ?? "gone")")
        expect(ca?.dayOfWeek == nil || ca?.dayOfWeek == 5, "S4.2: “call acme” dated Thu Jan 14 still has day \(ca?.dayOfWeek.map(String.init) ?? "-") (Monday): its day and date disagree")

        // b. A task with a day this week given a date in a later week.
        _ = type("review contracts wednesday", in: "Clients", smart: false, "S4.3 review contracts")
        phone.setDate("review contracts", in: "Clients", j(1, 27))
        step("S4.4 review contracts dated Wed Jan 27")
        let rc = phone.find("review contracts", in: "Clients")
        log("review contracts dated: \(rc.map(Self.describe) ?? "not in this week") · addedElsewhere \(s.addedElsewhere.map { "\($0.weekStart)" } ?? "-")")

        // c. Remove Date on a task with a day and a time.
        let fr = type("file receipts friday 3pm", in: "Admin", smart: false, "S4.5 file receipts")
        log("file receipts: \(fr.map(Self.describe) ?? "nothing")")
        phone.setDate("file receipts", in: "Admin", nil)
        step("S4.6 file receipts Remove Date")
        let fr2 = phone.find("file receipts", in: "Admin")
        log("file receipts after Remove Date: \(fr2.map(Self.describe) ?? "gone")")
        // JB's pick 8a (2026-12-14): Clear Date takes the time off too.
        expect(fr2?.timeOfDay == nil, "S4.6: Clear Date left the 3 PM time on “file receipts”: \(fr2.map(Self.describe) ?? "gone")")
        alertsLog("S4.6")

        // d. Client calls at 2 PM: Any day + a time.
        phone.setTime("client calls", in: "Clients", 14 * 60, alert: 15)
        step("S4.7 client calls at 2 PM")
        log("client calls alerts: \(phone.store.timeAlerts.filter { $0.title.lowercased().hasPrefix("client calls") }.map { "\($0.day)" })")

        // e. Every Week on a task that already has a different day: team sync Tuesday → Thu Jan 14.
        _ = type("team sync tuesday", in: "Clients", smart: false, "S4.8 team sync")
        phone.pickMode(.repeating, "team sync", in: "Clients")
        step("S4.8b team sync Repeating")
        phone.setEveryWeek("team sync", in: "Clients", j(1, 14))
        step("S4.9 team sync Every Week from Thu Jan 14")
        let ts = phone.find("team sync", in: "Clients")
        log("team sync: \(ts.map(Self.describe) ?? "gone")")
        expect(ts?.dayOfWeek == 5, "S4.9: team sync on Every Week from Thursday has day \(ts?.dayOfWeek.map(String.init) ?? "-")")
        // The options' Day row on it: Tuesday again.
        if let ts { s.setTaskDay(categoryID: phone.cardID("Clients"), taskID: ts.id, day: 3) }
        step("S4.10 team sync's Day row: Tuesday")
        log("team sync after Day row: \(phone.find("team sync", in: "Clients").map(Self.describe) ?? "gone")")
        // She sees “Tue” beside a Thursday date and puts Thursday back.
        if let ts = phone.find("team sync", in: "Clients") { s.setTaskDay(categoryID: phone.cardID("Clients"), taskID: ts.id, day: 5) }
        step("S4.10b team sync back on Thursday")

        // f. Two calls with one client on one date: different times (not duplicates), same time (duplicates).
        let c1 = phone.addTyped("client call bright co", in: "Clients", date: j(1, 21), time: 10 * 60)
        step("S4.11 Bright Co call 10 AM Jan 21")
        let c2 = phone.addTyped("client call bright co", in: "Clients", date: j(1, 21), time: 15 * 60)
        step("S4.12 Bright Co call 3 PM Jan 21")
        let dupesA = phone.week.categories.first { $0.name == "Clients" }?.duplicateTaskIDs ?? []
        expect(c1.map { !dupesA.contains($0.id) } == true && c2.map { !dupesA.contains($0.id) } == true, "S4.12: two Bright Co calls at 10 and 3 on Jan 21 are marked Duplicate")
        let c3 = phone.addTyped("client call bright co", in: "Clients", date: j(1, 21), time: 10 * 60)
        step("S4.13 Bright Co call 10 AM again")
        let dupesB = phone.week.categories.first { $0.name == "Clients" }?.duplicateTaskIDs ?? []
        expect(c3.map { dupesB.contains($0.id) } == true, "S4.13: a second Bright Co call at 10 AM on Jan 21 isn't marked Duplicate")
        if let c3 { s.deleteTask(categoryID: phone.cardID("Clients"), taskID: c3.id); step("S4.13b deleted") }

        // g. A time past 11 PM on a date, its alert the day before: e-file by midnight Feb 1.
        let ef = phone.addTyped("e-file w-2s", in: "Taxes", date: j(2, 1), time: 23 * 60 + 30, alert: TaskTime.dayBefore)
        step("S4.14 e-file 11:30 PM Feb 1, alert the day before")
        log("e-file: \(ef.flatMap { task($0.id) }.map(Self.describe) ?? "?")")
        dump("S4 Jan 11", from: 0, to: 21)
        calendarLog("S4 Jan 11")
        datesLog("S4 Jan 11")
        alertsLog("S4 Jan 11")
        remindersLog("S4 Jan 11")

        // h. Payroll: a time and an alert, then Skip its Jan 25 date, then missed, then given way.
        phone.pass(days: 7)
        step("S4.15 Mon Jan 18")
        tick(all("client invoices", in: "Clients").first { $0.expiresOn == j(1, 18) }, in: "Clients", "S4.15b Jan 18 invoices")
        let p25 = all("run payroll", in: "Admin").first { $0.expiresOn == j(1, 25) }
        expect(p25 != nil, "S4.16: no Jan 25 payroll in the week of Jan 18: \(all("run payroll", in: "Admin").map(Self.describe))")
        phone.setTime("run payroll", in: "Admin", 10 * 60, alert: 30)
        step("S4.16 payroll at 10 AM, alert 30 min before")
        alertsLog("S4.16 payroll timed")
        remindersLog("S4.16")
        expect(phone.reminders(for: "run payroll").isEmpty, "S4.16: payroll has its own alert, yet a Settings reminder comes too: \(phone.reminders(for: "run payroll").map(\.title))")
        phone.startSkip("run payroll", in: "Admin")
        phone.confirmSkip("run payroll", in: "Admin")
        step("S4.17 Jan 25 payroll skipped")
        dump("S4 payroll skipped", from: 0, to: 28)
        let payAlerts = phone.store.timeAlerts.filter { $0.title.lowercased().hasPrefix("run payroll") }
        alertsLog("S4.17")
        expect(!payAlerts.contains { $0.day == j(1, 25) }, "S4.17: the 10 AM payroll alert still comes on Jan 25, the date she skipped: \(payAlerts.map(\.day))")
        let pr = phone.reminders(for: "run payroll")
        expect(!pr.contains { $0.body.contains("January 25") }, "S4.17: a payroll reminder still comes for Jan 25: \(pr.map(\.body))")

        phone.pass(days: 3)
        step("S4.18 Thu Jan 21")
        alertsLog("S4.18 Jan 21")
        tick(all("client call bright co", in: "Clients").first { $0.timeOfDay == 10 * 60 }, in: "Clients", "S4.18b 10 AM call done")
        calendarLog("S4 Jan 21", weeks: 0...1)
        // Mon Jan 25: the e-file's alert, the day before its 11:30 PM.
        phone.pass(days: 4)
        step("S4.18c Mon Jan 25")
        let efA = phone.store.timeAlerts.filter { $0.title.lowercased().hasPrefix("e-file") }
        log("e-file alerts: \(efA.map { "\($0.day) \($0.body)" })")
        let jan31 = phone.clock.calendar.date(from: DateComponents(year: 2100, month: 1, day: 31, hour: 23, minute: 30))
        expect(efA.map(\.moment) == [jan31].compactMap { $0 }, "S4.18c: the e-file's alert a day before 11:30 PM Feb 1 comes at \(efA.map(\.moment)), not Jan 31 11:30 PM")
        alertsLog("S4.18c Jan 25")
        // Tue Feb 2: payroll's next is Feb 8 (Jan 25 skipped), 9:30 AM.
        phone.pass(days: 8)
        step("S4.19 Tue Feb 2")
        dump("S4 Feb 2", from: -7, to: 21)
        alertsLog("S4.19 Feb 2")
        remindersLog("S4.19 Feb 2")
        calendarLog("S4 Feb 2")
        let payA = phone.store.timeAlerts.filter { $0.title.lowercased().hasPrefix("run payroll") }
        expect(payA.map(\.day) == [j(2, 8)], "S4.19: payroll's alert after skipping Jan 25 comes on \(payA.map(\.day)), not Feb 8 alone")
        // She lets Feb 8 go by (sick week), back Tue Feb 9.
        phone.pass(days: 7)
        step("S4.20 Tue Feb 9: Feb 8 payroll missed")
        dump("S4 Feb 9", from: -7, to: 21)
        alertsLog("S4.20 Feb 9")
        let latePay = phone.store.timeAlerts.filter { $0.title.lowercased().hasPrefix("run payroll") }
        log("payroll alerts after the missed Feb 8: \(latePay.map(\.day))")
        expect(latePay.isEmpty, "S4.20: payroll alerts after its missed Feb 8 come on \(latePay.map(\.day)) (its next is Feb 22, out of the week)")
        // The next one comes (a week before Feb 22): Mon Feb 15. The late Feb 8 gives way.
        phone.pass(days: 6)
        step("S4.21 Mon Feb 15")
        dump("S4 Feb 15", from: -7, to: 21)
        let payNow = all("run payroll", in: "Admin")
        expect(payNow.count == 1 && payNow.first?.expiresOn == j(2, 22), "S4.21: payroll this week isn't one row on Feb 22 (the late Feb 8 gave way): \(payNow.map(Self.describe))")
        alertsLog("S4.21")
        remindersLog("S4.21")
        calendarLog("S4 Feb 15")
        datesLog("S4 Feb 15")

        // i. The store's clock in Tokyo, the simulator's own zone not: a reminder's words.
        phone.fly(to: "Asia/Tokyo")
        step("S4.22 in Tokyo")
        let greg = Calendar(identifier: .gregorian)
        let names = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        let wrong = s.expiryReminders.filter { r in
            let date = r.day.adding(days: s.expiryReminderDaysBefore)
            return !r.body.contains(names[greg.component(.weekday, from: date.date(in: greg)) - 1])
        }
        expect(wrong.isEmpty, "S4.22: in Tokyo (the simulator in \(TimeZone.current.identifier)), \(wrong.count) of \(s.expiryReminders.count) reminders name the day before their date: \(wrong.prefix(3).map { "\($0.title): \($0.body)" })")
        remindersLog("S4.22 Tokyo")
        phone.fly(to: "America/New_York")
        step("S4.23 home")
        phone.pass(days: 10)
        step("S4.24 Thu Feb 25")
        dump("S4 Feb 25", from: -7, to: 21)
        phone.relaunch()
        step("S4.25 relaunched")
    }
}

@MainActor
struct PersonaAmaraTests {
    @Test("Amara's clients typed, Nov 30 → Dec 7: ✨ and Return, every repeat's kind and first date, laptop Carry Over on Every Week (S7), duplicates")
    func scenario1() {
        let life = AmaraLife()
        life.live = true
        life.s1()
        life.phone.checkTodaySurvivesRelaunch("S1 end")
    }

    @Test("Amara plans her holiday skips, Dec 7 → Dec 18: Skip ahead (S5), the taxes bill skipped (S9), Skipped and Bring Back, Hide Until, reminders")
    func scenario2() {
        let life = AmaraLife()
        life.s1()
        life.live = true
        life.s2()
        life.phone.checkTodaySurvivesRelaunch("S2 end")
    }

    @Test("Amara away over the year end, Dec 21 → Jan 11: dates noted missed, bills late, Bring, two a month after the gap (S12), reminders")
    func scenario3() {
        let life = AmaraLife()
        life.s1(); life.s2()
        life.live = true
        life.s3()
        life.phone.checkTodaySurvivesRelaunch("S3 end")
    }

    @Test("Amara's days, dates and times against each other, Jan 11 → Feb 25: day vs date, Remove Date, Every Week vs a day, a skipped timed date, duplicates by time, Tokyo")
    func scenario4() {
        let life = AmaraLife()
        life.s1(); life.s2(); life.s3()
        life.live = true
        life.s4()
        life.phone.checkTodaySurvivesRelaunch("S4 end")
    }

    @Test("Amara's lines by Return and by ✨, with the model's shapes")
    func lines() {
        let lines = ["client invoices 1st and 3rd monday", "pay quarterly estimated taxes", "estimated taxes every 3 months",
                     "run payroll every 14 days", "renew domain every year feb 3", "back up laptop every week",
                     "bank rec every month on the 5th", "client calls 3 days a week", "invoice acme 2 weeks from friday"]
        func fresh() -> LogicPhone {
            let p = LogicPhone(clock: TestClock(2099, 11, 30, timeZone: "America/New_York"))
            p.store.addCategory(name: "Clients", symbol: "person.2")
            return p
        }
        for line in lines {
            for smart in [true, false] {
                let p = fresh()
                let placed = smart ? p.smartAdd(line, in: "Clients") : p.pressReturn(line, in: "Clients")
                p.checkKept(typed: line, placed, "\(smart ? "✨" : "Return") “\(line)”")
                p.checkToday("\(smart ? "✨" : "Return") “\(line)”")
                let t = placed.flatMap { pl in (p.store.weeks + [p.week]).flatMap(\.categories).flatMap(\.tasks).first { $0.id == pl.id } }
                print("AMARA LINE \(smart ? "✨" : "Return") “\(line)” → \(t.map(AmaraLife.describe) ?? "nothing")")
            }
        }
        // The model's shapes: the words back as a plain checkbox; a list made of the parts.
        let shapes: [(String, [(String, (String) -> ParsedTask)])] = [
            ("client invoices 1st and 3rd monday", [
                ("plain", { w in ParsedTask(title: w) }),
                ("list", { _ in var p = ParsedTask(title: "Client invoices", type: .list, mode: .carryOver); p.items = ["1st", "3rd monday"]; return p })]),
            ("pay quarterly estimated taxes", [
                ("plain", { w in ParsedTask(title: w) }),
                ("list", { _ in var p = ParsedTask(title: "Estimated taxes", type: .list, mode: .carryOver); p.items = ["quarterly"]; return p })]),
            ("run payroll every 14 days", [
                ("plain", { w in ParsedTask(title: w) }),
                ("goal", { _ in var p = ParsedTask(title: "Run payroll", type: .goal, mode: .repeating); p.goalTarget = 14; return p })]),
        ]
        for (line, models) in shapes {
            for (shape, model) in models {
                let p = fresh()
                let placed = p.smartAdd(line, in: "Clients", model: model)
                p.checkKept(typed: line, placed, "✨ \(shape) “\(line)”")
                p.checkToday("✨ \(shape) “\(line)”")
                let t = placed.flatMap { pl in (p.store.weeks + [p.week]).flatMap(\.categories).flatMap(\.tasks).first { $0.id == pl.id } }
                print("AMARA MODEL \(shape) “\(line)” → \(t.map(AmaraLife.describe) ?? "nothing")")
            }
        }
    }

    // MARK: Minimal repros

    private func phone(_ y: Int = 2100, _ m: Int = 1, _ d: Int = 11, zone: String = "America/New_York") -> LogicPhone {
        let p = LogicPhone(clock: TestClock(y, m, d, timeZone: zone))
        p.store.addCategory(name: "Clients", symbol: "person.2")
        p.store.addCategory(name: "Admin", symbol: "tray")
        return p
    }

    @Test("Repro: the options' Day row on a Repeating task on Every Week gives it a day its date isn't on (Tue beside Thu, Jan 14)")
    func reproDayRowOnEveryWeek() {
        let p = phone()
        p.addTyped("team sync", in: "Clients", mode: .repeating)
        p.setEveryWeek("team sync", in: "Clients", DayKey(year: 2100, month: 1, day: 14))
        let t = p.find("team sync", in: "Clients")!
        #expect(t.dayOfWeek == 5)
        p.store.setTaskDay(categoryID: p.cardID("Clients"), taskID: t.id, day: 3)
        let after = p.find("team sync", in: "Clients")!
        #expect(after.dayOfWeek == 5 || after.expiresOn.map { Calendar.weekDates().component(.weekday, from: $0.date(in: Calendar.weekDates())) == after.dayOfWeek } == true,
                "Day row Tuesday on an Every Week Thursday: day \(after.dayOfWeek.map(String.init) ?? "-"), date \(after.expiresOn?.description ?? "-")")
        p.checkToday("Day row on Every Week")
    }

    @Test("Repro: Last Week's Bring on a date that gave way (“missed Jan 4 · next Jan 18”) brings nothing, and its “already here” is swallowed")
    func reproBringGivenWay() {
        // Two a month, Carry Over, placed before she left; away past its date and into its next one's week.
        let p = phone(2099, 12, 14)
        let placed = p.smartAdd("client invoices 1st and 3rd monday", in: "Clients")   // Dec 21, then Jan 4
        #expect(placed != nil)
        p.pass(days: 7)                                                           // Dec 21
        if let t = p.find("client invoices", in: "Clients") { p.store.toggleTask(categoryID: p.cardID("Clients"), taskID: t.id) }
        p.pass(days: 1)                                                           // Dec 22: Jan 4 placed in the week of Dec 28
        let r = p.pass(days: 20)                                                  // Jan 11: Jan 4 gave way to Jan 18
        guard let r, let item = r.leftBehind.first(where: { $0.task.title.lowercased().hasPrefix("client invoices") }) else {
            Issue.record("no Left Behind row for the invoices: \(String(describing: r?.leftBehind.map(\.task.title)))"); return
        }
        #expect(r.missed[item.id] != nil, "the row doesn't say missed")
        #expect(!r.notedMissed.contains(item.id))
        let id = p.store.bringIntoCurrentWeek(categoryID: item.categoryID, taskID: item.id,
                                              fromWeekStarting: item.weekStart ?? r.weekStart, mode: .carryOver)
        let note = p.store.addedElsewhere?.message
        #expect(id != nil, "Bring brought nothing (the store said “\(note ?? "-")”, which LastWeekSheet's bring sets to nil)")
    }

    @Test("Repro: “invoice acme 2 weeks from friday” is named “Invoice acme 2 weeks from” and lands on this Friday")
    func reproTwoWeeksFromFriday() {
        let p = phone(2099, 11, 30)
        let placed = p.smartAdd("invoice acme 2 weeks from friday", in: "Clients")
        p.checkKept(typed: "invoice acme 2 weeks from friday", placed, "two weeks from Friday")
        let t = p.week.categories.flatMap(\.tasks).first { $0.id == placed?.id }
        #expect(t?.expiresOn == DayKey(year: 2099, month: 12, day: 18) && t?.title.lowercased() == "invoice acme",
                "got \(t.map(AmaraLife.describe) ?? "nothing")")
    }

    @Test("Repro: the model's list of the parts for “client invoices 1st and 3rd monday” becomes a list with no items")
    func reproEmptyList() {
        let p = phone(2099, 11, 30)
        let placed = p.smartAdd("client invoices 1st and 3rd monday", in: "Clients", model: { _ in
            var m = ParsedTask(title: "Client invoices", type: .list, mode: .carryOver); m.items = ["1st", "3rd monday"]; return m })
        let t = p.week.categories.flatMap(\.tasks).first { $0.id == placed?.id }
        #expect(!(t?.taskType == .list && t?.subtasks.isEmpty == true), "got \(t.map(AmaraLife.describe) ?? "nothing")")
    }

    @Test("Repro: a Repeating task on Every Week has its dates noted missed while the app wasn't opened (spec: not for weekly Repeating tasks)")
    func reproEveryWeekRepeatingNotedMissed() {
        let p = phone()
        p.addTyped("team sync", in: "Clients", mode: .repeating)
        p.setEveryWeek("team sync", in: "Clients", DayKey(year: 2100, month: 1, day: 14))
        p.pass(days: 21)                                                            // Feb 1, not opened since Jan 11
        let noted = (p.week.missedDates ?? []).filter { $0.task.title.lowercased().hasPrefix("team sync") }
        #expect(noted.isEmpty, "noted missed: \(noted.map(\.dates))")
        p.checkToday("Every Week Repeating after 3 weeks")
    }

    @Test("Repro: a reminder's words name the day before its date when the store's zone is ahead of the phone's (real-zone formatting)")
    func reproReminderWordsZone() {
        let p = phone(2100, 2, 15, zone: "Asia/Tokyo")
        p.addTyped("bank rec", in: "Admin", date: DayKey(year: 2100, month: 2, day: 19))   // a Friday
        let r = p.reminders(for: "bank rec")
        #expect(r.first.map { $0.body.contains("Friday") } == true, "\(r.map(\.body)) (the simulator's zone: \(TimeZone.current.identifier))")
    }

    @Test("Repro: a date that repeats typed twice in one card: two tasks share one line (invariant 4), marked Duplicate")
    func reproRepeatTypedTwice() {
        let p = phone(2099, 11, 30)
        p.smartAdd("bank rec every month on the 5th", in: "Admin")
        p.smartAdd("bank rec every month on the 5th", in: "Admin")
        p.checkToday("bank rec twice")
        p.pass(days: 7)
        p.checkToday("bank rec twice, a week on")
        print("AMARA TWICE \(p.tasks("Admin").map(AmaraLife.describe))")
    }
}
