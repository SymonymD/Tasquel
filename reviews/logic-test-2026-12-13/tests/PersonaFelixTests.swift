import Testing
import Foundation
@testable import Tasquel

/// Felix's scenarios for the logic test of 2026-12-13, on the shared harness
/// (`LogicTestDec13Harness.swift` and the four before it).
///
/// Felix Moreau, Denver; day one Thu Oct 1, 2099, noon. His life is one timeline, each event
/// tagged with its scenario: a test plays every event up to its own scenario, with the checks on
/// only for its own scenario's events (`FelixLife.part`).
@MainActor
final class FelixLife {
    let phone = LogicPhone(clock: TestClock(2099, 10, 1, timeZone: "America/Denver"))
    var live = false
    let through: Int
    var s: ChecklistStore { phone.store }
    init(through: Int) { self.through = through }

    func step(_ name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkToday(name, sourceLocation: sourceLocation) }
    }
    func expect(_ ok: Bool, _ message: @autoclosure () -> String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { #expect(ok, "\(message())", sourceLocation: sourceLocation) }
    }
    func log(_ text: String) { if live { print("FELIX \(phone.today): \(text)") } }
    func part(_ n: Int, _ body: () -> Void) {
        guard n <= through else { return }
        let was = live
        live = n == through
        body()
        live = was
    }
    func day(_ m: Int, _ d: Int) -> DayKey { DayKey(year: 2099, month: m, day: d) }

    /// Forward to that day and hour; Felix opens the app then.
    @discardableResult
    func go(_ m: Int, _ d: Int, hour: Int = 12) -> WeekRollUp? {
        let days = phone.today.days(to: day(m, d))
        precondition(days >= 0)
        return phone.pass(days: days, hour: hour)
    }

    // MARK: Felix's helpers

    func felixDescribe(_ t: ChecklistTask) -> String {
        "“\(t.title)” \(t.mode) day:\(t.dayOfWeek.map(String.init) ?? "-") date:\(t.expiresOn.map(\.description) ?? "-")\(t.expiresWithWeek ? "(wk)" : "") rep:\(t.dateRepeat.map { "\($0)" } ?? "-")/\(t.dateRepeatWeek.map(String.init) ?? "-") shows:\(t.dateRepeatShows.map { "\($0)" } ?? "-") time:\(t.timeOfDay.map(String.init) ?? "-") late:\(t.isPastDue == true) givesWay:\(t.givesWayIn.map(\.description) ?? "-") skips:\(t.skipsDates?.map(\.description) ?? []) done:\(t.isCompleted) type:\(t.taskType)\(t.goalWeekdays.map { " days:\($0)" } ?? "")"
    }
    /// Every task of that name in that card, in the weeks from this one to `ahead` weeks on, as
    /// the screen shows them (paging there), then back to today.
    @discardableResult
    func felixWhere(_ prefix: String, in card: String, ahead: Int = 3) -> [DayKey: [ChecklistTask]] {
        var out: [DayKey: [ChecklistTask]] = [:]
        for w in 0...ahead {
            phone.view(weeksAhead: w)
            let found = phone.tasks(card).filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }
            out[phone.week.startDay] = found
            log("  \(prefix) wk \(phone.week.startDay): " + (found.isEmpty ? "none" : found.map { felixDescribe($0) + (s.isForeseen($0.id) ? " [ahead]" : "") }.joined(separator: " | ")))
        }
        phone.viewToday()
        return out
    }
    @discardableResult
    func felixAlerts(_ prefix: String) -> [TimeAlert] {
        let found = s.timeAlerts.filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }
        let cal = phone.clock.calendar
        log("  alerts \(prefix): " + found.map { a in
            let c = cal.dateComponents([.month, .day, .hour, .minute, .weekday], from: a.moment)
            return "\(a.day) @\(c.month!)/\(c.day!) \(c.hour!):\(String(format: "%02d", c.minute!)) wd\(c.weekday!)"
        }.joined(separator: ", "))
        return found
    }
    func felixLocalHour(_ a: TimeAlert) -> Int { phone.clock.calendar.component(.hour, from: a.moment) }
    func felixWeekday(_ d: DayKey) -> Int { phone.clock.calendar.component(.weekday, from: d.date(in: phone.clock.calendar)) }
    func felixSkipped() { log("  Skipped (wk \(phone.week.startDay)): " + phone.skippedLines.map { "\($0.title) \($0.date.map(\.description) ?? "week") back:\($0.canBringBack)" }.joined(separator: ", ")) }
    func felixDups(_ card: String) -> [String] {
        let c = phone.card(card)
        return c.tasks.filter { c.duplicateTaskIDs.contains($0.id) }.map(\.title)
    }

    // MARK: The timeline

    func live(_ upTo: Int) {
        // ---------------- Scenario 1: the kids' weeks, Oct 1 → Oct 21 ----------------
        part(1) {
            for (name, symbol) in [("Kids", "figure.2.and.child.holdinghands"), ("Home", "house"), ("Money", "dollarsign.circle")] where !phone.hasCard(name) {
                s.addCategory(name: name, symbol: symbol)
            }
            step("S1 cards, step 1")
            // Typed, ✨.
            let lines: [(String, String)] = [("soccer every saturday", "Kids"), ("piano every tuesday at 4pm", "Kids"),
                                             ("school pickup weekdays 3pm", "Kids"), ("kids every other weekend", "Kids"),
                                             ("kids' dentist november 18", "Kids"), ("pay child support on the 5th", "Money")]
            for (i, (line, card)) in lines.enumerated() {
                let placed = phone.smartAdd(line, in: card)
                if live { phone.checkKept(typed: line, placed, "S1 typed “\(line)”") }
                step("S1 typed “\(line)”, step \(2 + i)")
            }
            for t in phone.tasks("Kids") + phone.tasks("Money") { log("typed → " + felixDescribe(t)) }
            // Child support every month on the 5th (the line read only a date): its calendar's Every Month.
            phone.setDate("Pay child", in: "Money", day(10, 5), repeats: .monthly)
            if let c = phone.find("Pay child", in: "Money") { log("child support: " + felixDescribe(c)) }
            step("S1 child support Every Month, step 8a")
            // Soccer made Repeating (the type/mode popup); Piano was added into next week (its Tuesday gone by).
            phone.pickMode(.repeating, "Soccer", in: "Kids")
            step("S1 Repeating, step 8")
            // Soccer's first game Sat Oct 17: Set asks "Hide until the week of Oct 12?" ▸ Hide Until.
            phone.setEveryWeek("Soccer", in: "Kids", day(10, 17), hide: .weekOf)
            step("S1 Soccer Oct 17 Week Of, step 9")
            // Soccer gets 9 AM, alert at the time (the options' Time page), on the copy where it is.
            phone.view(day(10, 17))
            phone.setTime("Soccer", in: "Kids", 9 * 60, alert: 0)
            phone.viewToday()
            step("S1 Soccer 9am, step 10")
            // Piano Tue Oct 6, in the week it was added to (next week): Set asks; Don't Hide.
            phone.view(day(10, 6))
            phone.pickMode(.repeating, "Piano", in: "Kids")
            phone.setEveryWeek("Piano", in: "Kids", day(10, 6), hide: .always)
            if let p = phone.find("Piano", in: "Kids") { log("Piano right after Set (wk Oct 5 on screen): " + felixDescribe(p) + (s.isForeseen(p.id) ? " [ahead]" : "")) }
            phone.viewToday()
            step("S1 Piano Oct 6, step 11")
            // Swim lessons, in the add row with its calendar: Sat Oct 24, Every Week, Hide Until Week Of.
            let swim = phone.addTyped("Swim lessons", in: "Kids", mode: .repeating, date: day(10, 24), repeats: .everyDays, repeatWeek: 7, hideUntil: .weekOf)
            log("swim placed in week \(swim?.weekStart.description ?? "nil")")
            step("S1 Swim lessons, step 12")
            for name in ["Soccer", "Piano", "Swim", "School", "Kids every", "Kids' dentist"] { felixWhere(name, in: "Kids", ahead: 3) }
            felixWhere("Pay child", in: "Money", ahead: 1)
            let soccerAlerts = felixAlerts("Soccer")
            expect(soccerAlerts.allSatisfy { $0.day >= day(10, 12) }, "Soccer hides until the week of Oct 12, but an alert comes before: \(soccerAlerts.map(\.day))")
            felixAlerts("Piano")
            felixAlerts("School")
            // The coordinator's step: Piano moves to Wednesdays (an Every Week date on Wed Oct 7, from this week's row), then 5 PM.
            phone.setEveryWeek("Piano", in: "Kids", day(10, 7), hide: .always)
            step("S1 Piano to Wed Oct 7, step 13")
            if let p = phone.find("Piano", in: "Kids") {
                log("Piano after Wed: " + felixDescribe(p))
                expect(p.dayOfWeek == 4, "Piano's Every Week date is Wed Oct 7, but its day is \(p.dayOfWeek.map(String.init) ?? "none")")
            }
            phone.setTime("Piano", in: "Kids", 17 * 60, alert: 15)
            step("S1 Piano 5pm, step 14")
            felixWhere("Piano", in: "Kids", ahead: 3)
            let pa = felixAlerts("Piano")
            expect(pa.allSatisfy { felixWeekday($0.day) == 4 }, "Piano is on Wednesdays, but alerts come on \(pa.map(\.day))")
            expect(!pa.isEmpty && pa.allSatisfy { felixLocalHour($0) == 16 && phone.clock.calendar.component(.minute, from: $0.moment) == 45 }, "Piano's alert is 15 min before 5 PM, but comes at \(pa.map { felixLocalHour($0) })")
            log("Kids duplicates: \(felixDups("Kids"))")
            // A date in a later week on a task with a day this week, and Remove Date on one with a day and a time.
            _ = phone.addTyped("Call grandma", in: "Home", day: 6, time: 18 * 60)
            phone.setDate("Call grandma", in: "Home", day(10, 30))
            if let g = phone.find("Call grandma", in: "Home") { log("Call grandma after Oct 30 date: " + felixDescribe(g)) }
            step("S1 grandma dated Oct 30, step 15")
            phone.setDate("Call grandma", in: "Home", nil)
            if let g = phone.find("Call grandma", in: "Home") { log("Call grandma after Remove Date: " + felixDescribe(g)) }
            felixAlerts("Call grandma")
            step("S1 grandma Remove Date, step 16")
            // The week goes by. Child support on the 5th.
            go(10, 5, hour: 18)
            step("S1 Oct 5, step 17")
            felixWhere("Pay child", in: "Money", ahead: 0)
            go(10, 6, hour: 9)
            step("S1 Oct 6 (support unpaid), step 18")
            felixWhere("Pay child", in: "Money", ahead: 1)
            phone.tick("Pay child", in: "Money")
            step("S1 support paid, step 19")
            felixWhere("Pay child", in: "Money", ahead: 1)
            go(10, 12, hour: 8)
            step("S1 Oct 12, step 20")
            for name in ["Soccer", "Piano", "Swim"] { felixWhere(name, in: "Kids", ahead: 2) }
            log("rings wk Oct 12: \(phone.calendarWeek(of: day(10, 17)).days.sorted().map(\.description)) cards \(phone.calendarWeek(of: day(10, 17)).cards.map { "\($0.name) \($0.dates)" })")
            log("rings wk Oct 19: \(phone.calendarWeek(of: day(10, 24)).days.sorted().map(\.description))")
            go(10, 18, hour: 10)
            step("S1 Oct 18 (after the first game), step 21")
            for name in ["Soccer", "Piano"] { felixWhere(name, in: "Kids", ahead: 1) }
            log("Kids duplicates Oct 18: \(felixDups("Kids"))")
            go(10, 21, hour: 12)
            step("S1 Oct 21, step 22")
            for name in ["Soccer", "Piano", "Swim", "School"] { felixWhere(name, in: "Kids", ahead: 1) }
            felixAlerts("Piano"); felixAlerts("Soccer"); felixAlerts("School")
            phone.relaunch()
            if live { phone.checkTodaySurvivesRelaunch("S1 relaunch") }
        }
        // ---------------- Scenario 2: Sunday weeks midway, Oct 21 → Nov 8 ----------------
        part(2) {
            // Plans ahead: the week of Nov 2 saved (a task added there), Soccer's Nov 7 skipped there.
            phone.view(day(11, 4))
            _ = phone.addTyped("Halloween candy for school party", in: "Kids")
            step("S2 week of Nov 2 saved, step 1")
            if let soc = phone.find("Soccer", in: "Kids") {
                log("Soccer in wk Nov 2: " + felixDescribe(soc) + (s.isForeseen(soc.id) ? " [ahead]" : ""))
                if s.isForeseen(soc.id) { phone.skipAhead("Soccer", in: "Kids") }
                else { phone.startSkip("Soccer", in: "Kids"); phone.confirmSkip("Soccer", in: "Kids") }
            }
            step("S2 Soccer Nov 7 skipped ahead, step 2")
            felixSkipped()
            phone.viewToday()
            // A Week Of task given a later date before the switch: Ski lessons from Sat Dec 5.
            _ = phone.addTyped("Ski lessons", in: "Kids", mode: .repeating, day: 7)
            phone.setEveryWeek("Ski lessons", in: "Kids", day(12, 5), hide: .weekOf)
            step("S2 Ski lessons Dec 5 Week Of, step 3")
            felixWhere("Ski", in: "Kids", ahead: 6)
            log("Kids order before switch: \(phone.tasks("Kids").map(\.title))")
            // Child support in December is paid early (bonus): in the week of Nov 30 (saved), Skip its Dec 5.
            phone.view(day(12, 2))
            _ = phone.addTyped("Christmas gifts for the kids", in: "Money")
            felixWhere("Pay child", in: "Money", ahead: 0)
            phone.view(day(12, 2))
            if let c = phone.find("Pay child", in: "Money") {
                log("support in wk Nov 30: " + felixDescribe(c) + (s.isForeseen(c.id) ? " [ahead]" : ""))
                if s.isForeseen(c.id) { phone.skipAhead("Pay child", in: "Money") }
                else { phone.startSkip("Pay child", in: "Money"); phone.confirmSkip("Pay child", in: "Money") }
            }
            felixSkipped()
            phone.viewToday()
            step("S2 support's Dec 5 skipped in wk Nov 30, step 3b")
            // Ski's first lesson Dec 5 is off (the resort opens late): Skip it in its week, saved ahead.
            phone.view(day(12, 2))
            if let k = phone.find("Ski", in: "Kids") { log("Ski in wk Nov 30: " + felixDescribe(k) + (s.isForeseen(k.id) ? " [ahead]" : "")) }
            phone.startSkip("Ski", in: "Kids"); phone.confirmSkip("Ski", in: "Kids")
            felixSkipped()
            phone.viewToday()
            step("S2 Ski's Dec 5 skipped in wk Nov 30, step 3c")
            go(10, 22, hour: 12)
            step("S2 Oct 22, step 4")
            phone.setSundayWeeks(true)
            step("S2 Sunday weeks, step 5")
            log("Kids order after switch: \(phone.tasks("Kids").map(\.title))")
            for name in ["Soccer", "Piano", "School"] { felixWhere(name, in: "Kids", ahead: 2) }
            felixWhere("Ski", in: "Kids", ahead: 7)
            felixAlerts("School"); felixAlerts("Piano")
            phone.view(day(11, 4))
            felixSkipped()
            log("weeks saved: \(s.weeks.map { "\($0.startDay)" + (($0.skippedDates ?? []).isEmpty ? "" : " skipped:\($0.skippedDates!.map { "\($0.title) \($0.date) from \($0.movedFrom.map(\.description) ?? "-")" })") })")
            phone.viewToday()
            // Changed his mind on December's support: Bring Back in its week (now Sun Nov 29).
            phone.view(day(12, 2))
            felixSkipped()
            if phone.skippedLines.contains(where: { $0.title.lowercased().hasPrefix("pay child") }) {
                phone.bringBack("Pay child")
                step("S2 support's Dec 5 brought back after Sunday weeks, step 5b")
                let here = phone.tasks("Money").filter { $0.title.lowercased().hasPrefix("pay child") }
                log("support in wk \(phone.week.startDay) after Bring Back: \(here.map { felixDescribe($0) })")
                expect(here.contains { $0.expiresOn == day(12, 5) }, "Bring Back of Dec 5 after Sunday weeks: the week of \(phone.week.startDay) has no support dated Dec 5")
            } else { expect(false, "after Sunday weeks, the week holding Dec 5 lists no support skip") }
            log("weeks saved: \(s.weeks.map(\.startDay.description).sorted())")
            // And Ski's Dec 5 back too (the resort opened after all).
            phone.view(day(12, 2))
            if phone.skippedLines.contains(where: { $0.title.hasPrefix("Ski") }) {
                phone.bringBack("Ski")
                step("S2 Ski's Dec 5 brought back after Sunday weeks, step 5c")
                let ski = phone.tasks("Kids").filter { $0.title.hasPrefix("Ski") }
                log("Ski in wk \(phone.week.startDay) after Bring Back: \(ski.map { felixDescribe($0) }); weeks: \(s.weeks.map(\.startDay.description).sorted())")
                expect(ski.contains { $0.expiresOn == day(12, 5) }, "Bring Back of Ski's Dec 5 after Sunday weeks: the week of \(phone.week.startDay) has no Ski dated Dec 5")
                expect(s.weeks.allSatisfy { s.calendar.component(.weekday, from: $0.startDay.date(in: s.calendar)) == 1 }, "after Sunday weeks and Bring Back, a saved week starts on a Monday: \(s.weeks.map(\.startDay.description).sorted())")
            } else { expect(false, "after Sunday weeks, the week holding Dec 5 lists no Ski skip") }
            felixWhere("Ski", in: "Kids", ahead: 7)
            felixWhere("Pay child", in: "Money", ahead: 6)
            // DST ends Sunday Nov 1.
            go(11, 1, hour: 10)
            step("S2 DST Nov 1, step 6")
            felixAlerts("Soccer"); felixAlerts("School")
            let piano = felixAlerts("Piano")
            expect(piano.allSatisfy { felixLocalHour($0) == 16 && phone.clock.calendar.component(.minute, from: $0.moment) == 45 }, "Piano's alert after DST comes at \(piano.map { felixLocalHour($0) })h, not 4:45 PM")
            // Bring Back the Nov 7 game (the tournament was cancelled).
            phone.view(day(11, 4))
            felixSkipped()
            if phone.skippedLines.contains(where: { $0.title.hasPrefix("Soccer") }) {
                phone.bringBack("Soccer")
                step("S2 Soccer brought back, step 7")
            } else { expect(false, "after Sunday weeks, the week holding Nov 7 lists no Soccer skip") }
            felixWhere("Soccer", in: "Kids", ahead: 2)
            log("Kids order wk Nov 1: \(phone.tasks("Kids").map(\.title))")
            go(11, 8, hour: 12)
            step("S2 Nov 8, step 8")
            for name in ["Soccer", "Piano", "School", "Ski"] { felixWhere(name, in: "Kids", ahead: 1) }
            phone.relaunch()
            if live { phone.checkTodaySurvivesRelaunch("S2 relaunch") }
        }
        // ---------------- Scenario 3: holidays planned, Nov 8 → Nov 23 ----------------
        part(3) {
            _ = phone.addTyped("Pack the kids' bags", in: "Kids", mode: .repeating, day: 6)
            _ = phone.addTyped("Bedtime story", in: "Kids", mode: .repeating, day: 7)
            step("S3 two weekly tasks, step 1")
            log("Kids order: \(phone.tasks("Kids").map(\.title))")
            // Piano's Wednesday this week is off (teacher sick): Skip on its swipe.
            if let p = phone.find("Piano", in: "Kids") { log("Piano before skip: " + felixDescribe(p) + " canSkip:\(ChecklistStore.canSkip(p)) byDate:\(p.skipsByDate)") }
            phone.startSkip("Piano", in: "Kids")
            log("pending: \(s.pendingSkips.map { "\($0.date.map(\.description) ?? "week")" })")
            phone.countdownEnds()
            step("S3 Piano skipped, step 2")
            felixSkipped()
            let thisWeek = phone.week.startDay
            let afterSkip = felixWhere("Piano", in: "Kids", ahead: 2)
            let here = afterSkip[thisWeek] ?? []
            expect(here.allSatisfy { $0.expiresOn.map { $0 > thisWeek.adding(days: 6) } ?? false },
                   "Piano skipped this week, but this week still has a Piano due here: \(here.map { felixDescribe($0) })")
            felixAlerts("Piano")
            // A later week saved: the week of Nov 22, Pack the kids' bags skipped there (Thanksgiving trip).
            phone.view(day(11, 25))
            _ = phone.addTyped("Book airport parking", in: "Home")
            step("S3 week of Nov 22 saved, step 3")
            felixWhere("Piano", in: "Kids", ahead: 3)
            phone.view(day(11, 25))
            phone.startSkip("Pack the kids", in: "Kids")
            phone.confirmSkip("Pack the kids", in: "Kids")
            step("S3 bags skipped in wk Nov 22, step 4")
            felixSkipped()
            // This week: rename it and give it a time.
            phone.viewToday()
            if let t = phone.find("Pack the kids", in: "Kids") { s.renameTask(categoryID: phone.cardID("Kids"), taskID: t.id, newTitle: "Pack the kids' bags and homework") }
            phone.setTime("Pack the kids", in: "Kids", 19 * 60, alert: 0)
            step("S3 bags renamed and timed, step 5")
            felixWhere("Pack the kids", in: "Kids", ahead: 2)
            // Changed his mind: Bring Back in the week of Nov 22.
            phone.view(day(11, 25))
            felixSkipped()
            phone.bringBack("Pack the kids")
            step("S3 bags brought back, step 6")
            let bags = phone.tasks("Kids").filter { $0.title.hasPrefix("Pack the kids") }
            log("bags in wk Nov 22 after Bring Back: \(bags.map { felixDescribe($0) })")
            expect(bags.count == 1, "the week of Nov 22 has \(bags.count) bags tasks after Bring Back: \(bags.map(\.title))")
            expect(bags.allSatisfy { $0.title == "Pack the kids' bags and homework" && $0.timeOfDay == 19 * 60 }, "Bring Back in the week of Nov 22 brought the old bags task back, not this week's renamed and timed one: \(bags.map { felixDescribe($0) })")
            log("Kids order wk Nov 22: \(phone.tasks("Kids").map(\.title))")
            phone.viewToday()
            // A Skip counting down, then a week change.
            phone.startSkip("Bedtime story", in: "Kids")
            phone.view(weeksAhead: 1)
            step("S3 week change while Bedtime story counts, step 7")
            phone.viewToday()
            felixSkipped()
            log("Bedtime story here: \(phone.find("Bedtime", in: "Kids").map { felixDescribe($0) } ?? "none")")
            // A delete and its Undo while a Skip counts.
            phone.startSkip("Soccer", in: "Kids")
            log("pending before delete: \(s.pendingSkips.count)")
            phone.delete("Kids every", in: "Kids")
            phone.undo()
            log("pending after Undo: \(s.pendingSkips.count); kids every here: \(phone.find("Kids every", in: "Kids") != nil)")
            step("S3 delete and Undo while Soccer counts, step 8")
            // Bring Back while another counts: Piano's skip back while Soccer counts.
            felixSkipped()
            if phone.skippedLines.contains(where: { $0.title.hasPrefix("Piano") && $0.canBringBack }) {
                phone.bringBack("Piano")
                step("S3 Piano brought back while Soccer counts, step 9")
            }
            log("pending after Bring Back: \(s.pendingSkips.count)")
            phone.countdownEnds()
            step("S3 countdown ends, step 10")
            felixSkipped()
            for name in ["Soccer", "Piano", "Kids every", "Bedtime"] { felixWhere(name, in: "Kids", ahead: 1) }
            log("Kids order: \(phone.tasks("Kids").map(\.title))")
            go(11, 15, hour: 12)
            step("S3 Nov 15, step 11")
            log("Kids order: \(phone.tasks("Kids").map(\.title))")
            go(11, 23, hour: 20)
            step("S3 Nov 23, step 12")
            for name in ["Soccer", "Piano", "Pack the kids", "Bedtime"] { felixWhere(name, in: "Kids", ahead: 1) }
            log("Kids order: \(phone.tasks("Kids").map(\.title))")
            phone.relaunch()
            if live { phone.checkTodaySurvivesRelaunch("S3 relaunch") }
        }
        // ---------------- Scenario 4: away at Thanksgiving, then to late December ----------------
        part(4) {
            go(11, 24, hour: 7)
            step("S4 Nov 24 morning, step 1")
            // Flies to Chicago, doesn't open the app for 13 days (the phone's clock follows).
            phone.clock.calendar.timeZone = TimeZone(identifier: "America/Chicago")!
            let rollUp = phone.pass(days: 13, hour: 12)
            step("S4 back Dec 7 (in Chicago), step 2")
            if let r = rollUp {
                log("roll-up since \(r.weekStart) through \(r.throughWeek); left: \(r.leftBehind.map { $0.task.title })")
                for item in r.leftBehind { log("  left \(item.task.title): missed \(r.missed[item.id]?.map(\.description) ?? []) noted:\(r.notedMissed.contains(item.id))") }
            } else { log("roll-up: none") }
            log("missedDates noted: \(s.weeks.flatMap { w in (w.missedDates ?? []).map { "\(w.startDay): \($0.task.title) \($0.dates)" } })")
            for name in ["Soccer", "Piano", "Kids' dentist", "Swim", "Ski"] { felixWhere(name, in: "Kids", ahead: 1) }
            felixWhere("Pay child", in: "Money", ahead: 1)
            felixAlerts("Piano"); felixAlerts("Soccer")
            log("reminders child support: \(phone.reminders(for: "Pay child").map(\.title)); dentist: \(phone.reminders(for: "Kids' dentist").map(\.title))")
            if let rollUp, rollUp.leftBehind.contains(where: { $0.task.title.hasPrefix("Soccer") }) {
                let id = phone.bringFromLastWeek("Soccer", rollUp)
                log("brought Soccer: \(id?.uuidString ?? "nil")")
                step("S4 Soccer brought from Last Week, step 3")
                log("Kids dups: \(felixDups("Kids"))")
                felixWhere("Soccer", in: "Kids", ahead: 0)
            }
            phone.tick("Pay child", in: "Money")
            step("S4 support paid, step 4")
            _ = phone.fly(to: "America/Denver")
            step("S4 flown home, step 5")
            felixAlerts("Piano")
            go(12, 13, hour: 12)
            step("S4 Dec 13, step 6")
            go(12, 21, hour: 12)
            step("S4 Dec 21, step 7")
            for name in ["Soccer", "Piano", "Ski", "Kids' dentist"] { felixWhere(name, in: "Kids", ahead: 1) }
            go(12, 28, hour: 12)
            step("S4 Dec 28, step 8")
            phone.relaunch()
            if live { phone.checkTodaySurvivesRelaunch("S4 relaunch") }
        }
    }
}

@MainActor
struct PersonaFelixTests {
    @Test("Felix's kids' weeks, Oct 1 → 21: Every Week and Week Of, a bill, K1's effects")
    func scenario1() { let f = FelixLife(through: 1); f.live(1) }

    @Test("Felix switches to Sunday weeks midway, Oct 21 → Nov 8: a skip in a saved later week, Week Of, DST")
    func scenario2() { let f = FelixLife(through: 2); f.live(2) }

    @Test("Felix plans the holidays, Nov 8 → 23: Skip on Every Week, Bring Back after edits, countdowns")
    func scenario3() { let f = FelixLife(through: 3); f.live(3) }

    @Test("Felix away at Thanksgiving in Chicago, Nov 24 → Dec 28: missed dates, Week Of after a gap")
    func scenario4() { let f = FelixLife(through: 4); f.live(4) }

    /// Felix's lines typed both ways (✨ and Return) and with two model shapes, on phones of
    /// their own so the copies don't land in his timeline.
    @Test("Felix's lines typed through ✨, Return, and two Apple Intelligence shapes")
    func typing() {
        let lines = ["kids every other weekend", "soccer every saturday", "piano every tuesday at 4pm",
                     "school pickup weekdays 3pm", "pay child support on the 5th", "kids' dentist november 18"]
        func show(_ p: LogicPhone, _ id: UUID?, _ label: String) {
            if let t = p.store.weeks.flatMap(\.categories).flatMap(\.tasks).first(where: { $0.id == id }) {
                print("FELIX typed \(label) → “\(t.title)” \(t.taskType) \(t.mode) items:\(t.subtasks.map(\.title)) day:\(t.dayOfWeek.map(String.init) ?? "-") date:\(t.expiresOn.map(\.description) ?? "-") rep:\(t.dateRepeat.map { "\($0)" } ?? "-") time:\(t.timeOfDay.map(String.init) ?? "-") days:\(t.goalWeekdays ?? [])")
            } else { print("FELIX typed \(label) → nothing found") }
        }
        for line in lines {
            let a = LogicPhone(clock: TestClock(2099, 10, 1, timeZone: "America/Denver"))
            let placedA = a.smartAdd(line, in: "Errands")
            a.checkKept(typed: line, placedA, "✨ “\(line)”"); a.checkToday("✨ “\(line)”")
            show(a, placedA?.id, "✨ “\(line)”")
            let b = LogicPhone(clock: TestClock(2099, 10, 1, timeZone: "America/Denver"))
            let placedB = b.pressReturn(line, in: "Errands")
            b.checkKept(typed: line, placedB, "Return “\(line)”"); b.checkToday("Return “\(line)”")
            show(b, placedB?.id, "Return “\(line)”")
        }
        // Two model shapes: the words back as a plain checkbox, and a list made of the parts.
        let shapes: [(String, (String) -> ParsedTask)] = [
            ("plain", { ParsedTask(title: $0) }),
            ("list", { words in
                var t = ParsedTask(title: words.split(separator: " ").first.map { $0.capitalized } ?? words, type: .list, mode: .carryOver)
                t.items = words.split(separator: " ").dropFirst().map(String.init)
                return t })]
        for line in ["soccer every saturday", "pay child support on the 5th"] {
            for (name, model) in shapes {
                let p = LogicPhone(clock: TestClock(2099, 10, 1, timeZone: "America/Denver"))
                let placed = p.smartAdd(line, in: "Errands", model: model)
                p.checkKept(typed: line, placed, "✨ model \(name) “\(line)”"); p.checkToday("✨ model \(name) “\(line)”")
                show(p, placed?.id, "model \(name) “\(line)”")
            }
        }
    }

    // MARK: Minimal repros

    static func felixPhone() -> LogicPhone { LogicPhone(clock: TestClock(2099, 10, 1, timeZone: "America/Denver")) }
    static func d(_ m: Int, _ day: Int) -> DayKey { DayKey(year: 2099, month: m, day: day) }

    @Test("Repro: a Repeating task's skipped Every Week date still alerts at its time that day")
    func reproSkippedDateStillAlerts() {
        let p = Self.felixPhone()   // Thu Oct 1
        p.addTyped("Piano", in: "Errands", mode: .repeating, day: 6, time: 16 * 60)
        p.setEveryWeek("Piano", in: "Errands", Self.d(10, 2))   // this week's Friday: no question
        p.checkToday("piano Every Week Fri")
        #expect(p.alerts(for: "Piano").contains { $0.day == Self.d(10, 2) })
        p.startSkip("Piano", in: "Errands")   // "Skipping Fri, Oct 2"
        p.countdownEnds()
        p.checkToday("piano's Oct 2 skipped")
        let piano = p.find("Piano", in: "Errands")
        #expect(piano?.expiresOn == Self.d(10, 9))
        #expect(!p.alerts(for: "Piano").contains { $0.day == Self.d(10, 2) },
                "Oct 2 was skipped, but its 4 PM alert still comes: \(p.alerts(for: "Piano").map(\.day))")
    }

    @Test("Repro: Bring Back of a date skipped ahead, once its week has come, brings nothing back")
    func reproBringBackSkippedAheadAfterItsWeekCame() {
        let p = Self.felixPhone()   // Thu Oct 1
        p.addTyped("Soccer", in: "Errands", mode: .repeating, day: 7)
        p.setEveryWeek("Soccer", in: "Errands", Self.d(10, 3))   // this Saturday, every week
        p.view(weeksAhead: 1)
        p.skipAhead("Soccer", in: "Errands")   // "Skip Oct 10"
        p.checkToday("Oct 10 skipped ahead")
        p.viewToday()
        p.tick("Soccer", in: "Errands")   // Oct 3's game played
        p.pass(days: 4)   // Mon Oct 5: the week holding Oct 10
        p.checkToday("Oct 5")
        #expect(p.skippedLines.contains { $0.title == "Soccer" && $0.date == Self.d(10, 10) && $0.canBringBack })
        p.bringBack("Soccer", date: Self.d(10, 10))
        p.checkToday("Oct 10 brought back")
        let here = p.tasks("Errands").filter { $0.title == "Soccer" }
        #expect(here.contains { $0.expiresOn == Self.d(10, 10) },
                "Bring Back of Oct 10 left Soccer at \(here.map { $0.expiresOn?.description ?? "-" }): the game doesn't come back")
    }

    @Test("Repro: Set on a later week's copy (Every Week, Don't Hide) shows the date after it there")
    func reproSetInLaterWeekShowsNextDate() {
        let p = Self.felixPhone()   // Thu Oct 1
        p.view(Self.d(10, 6))
        p.addTyped("Piano", in: "Errands", mode: .repeating, day: 3)   // added into the week of Oct 5
        p.setEveryWeek("Piano", in: "Errands", Self.d(10, 7), hide: .always)   // Wed Oct 7, Don't Hide
        p.checkToday("Piano Wed Oct 7 set from the week of Oct 5")
        let shown = p.find("Piano", in: "Errands")
        #expect(shown?.expiresOn == Self.d(10, 7),
                "the week of Oct 5 shows Piano dated \(shown?.expiresOn?.description ?? "-") right after Set, not Oct 7")
    }

    @Test("Repro check (passes; scenario 1 step 13 shows it, not yet minimal): an Every Week date changed from this week, a later saved copy keeps its N")
    func reproEveryWeekCopyLosesItsNumber() {
        let p = Self.felixPhone()   // Thu Oct 1
        p.smartAdd("piano every tuesday at 4pm", in: "Errands")   // Tuesday gone by: into the week of Oct 5
        p.view(Self.d(10, 6))
        p.setEveryWeek("Piano", in: "Errands", Self.d(10, 6), hide: .always)   // Tue Oct 6, Don't Hide: here from this week
        p.viewToday()
        p.checkToday("Piano Tue Oct 6")
        p.setEveryWeek("Piano", in: "Errands", Self.d(10, 7), hide: .always)   // lessons move to Wednesdays
        p.checkToday("Piano Wed Oct 7, from this week")
        let copies = p.store.weeks.filter { $0.startDay == Self.d(10, 5) }.flatMap(\.categories).flatMap(\.tasks).filter { $0.title == "Piano" }
        #expect(copies.allSatisfy { $0.dateRepeat != .everyDays || $0.dateRepeatWeek == 7 },
                "the week of Oct 5's saved Piano: \(copies.map { "\($0.expiresOn?.description ?? "-") \(String(describing: $0.dateRepeat)) N=\(String(describing: $0.dateRepeatWeek))" })")
    }

    @Test("Repro: Bring Back of a date skipped in a saved later week, after Sunday weeks, makes a second week and loses the task")
    func reproBringBackAfterSundayWeeks() {
        let p = LogicPhone(clock: TestClock(2099, 10, 21, timeZone: "America/Denver"))   // Wed Oct 21, Monday weeks
        p.addTyped("Ski lessons", in: "Errands", mode: .repeating, day: 7)
        p.setEveryWeek("Ski lessons", in: "Errands", Self.d(12, 5), hide: .weekOf)   // hides until the week of Nov 30
        p.view(Self.d(12, 2))
        p.startSkip("Ski", in: "Errands"); p.confirmSkip("Ski", in: "Errands")      // "Skipping Sat, Dec 5"
        p.viewToday()
        p.checkToday("Dec 5 skipped in the week of Nov 30")
        p.setSundayWeeks(true)
        p.checkToday("Sunday weeks")
        p.view(Self.d(12, 2))   // the week of Sun Nov 29
        p.bringBack("Ski", date: Self.d(12, 5))
        p.checkToday("Dec 5 brought back")
        let starts = p.store.weeks.map(\.startDay)
        #expect(Set(starts).count == starts.count, "two saved weeks start on the same day: \(starts.map(\.description).sorted())")
        #expect(p.tasks("Errands").contains { $0.title == "Ski lessons" && $0.expiresOn == Self.d(12, 5) },
                "the week of Nov 29 shows \(p.tasks("Errands").map { "\($0.title) \($0.expiresOn?.description ?? "-")" }) after Bring Back")
    }

    @Test("Repro check: a bill's date skipped ahead in a saved later week and brought back, then away past it")
    func reproBillSkippedAheadBroughtBackThenAway() {
        let p = LogicPhone(clock: TestClock(2099, 10, 21, timeZone: "America/Denver"))   // Wed Oct 21, Monday weeks
        p.addTyped("Pay child support", in: "Errands", date: Self.d(11, 5), repeats: .monthly)
        p.view(Self.d(12, 2))
        p.addTyped("Christmas gifts", in: "Errands")   // the week of Nov 30 saved
        p.skipAhead("Pay child", in: "Errands")
        p.bringBack("Pay child", date: Self.d(12, 5))
        p.viewToday()
        p.checkToday("Dec 5 skipped ahead and brought back")
        p.pass(days: 16)   // Fri Nov 6: Nov 5 paid late
        p.tick("Pay child", in: "Errands")
        p.checkToday("Nov 5 paid")
        p.pass(days: 31)   // Mon Dec 7, away since Nov 6
        p.checkToday("back Dec 7")
    }

    @Test("Repro: a Friday 6 PM task given a later date, then Remove Date, alerts every day")
    func reproRemoveDateLeavesEveryDayAlerts() {
        let p = Self.felixPhone()   // Thu Oct 1
        p.addTyped("Call grandma", in: "Errands", day: 6, time: 18 * 60)
        #expect(p.alerts(for: "Call grandma").map(\.day) == [Self.d(10, 2)])
        p.setDate("Call grandma", in: "Errands", Self.d(10, 30))   // "by Oct 30"
        p.setDate("Call grandma", in: "Errands", nil)              // never mind: Remove Date
        p.checkToday("grandma Remove Date")
        let g = p.find("Call grandma", in: "Errands")
        #expect(g?.dayOfWeek == 6 || p.alerts(for: "Call grandma").count <= 1,
                "after Remove Date, Call grandma has day \(g?.dayOfWeek.map(String.init) ?? "none") and alerts \(p.alerts(for: "Call grandma").map(\.day))")
    }
}
