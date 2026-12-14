import Testing
import Foundation
@testable import Tasquel

/// Owen's scenarios for the logic test of 2026-12-14, on the shared harness
/// (`LogicTestDec14Harness.swift` and the five before it).
///
/// Owen Achebe, night-shift paramedic, Phoenix (no DST); day one Thu Mar 4, 2100, 6 PM. His life
/// is one timeline, each event tagged with its scenario: a test plays every event up to its own
/// scenario, with the checks on only for its own scenario's events (`OwenLife.part`).
@MainActor
final class OwenLife {
    let phone = LogicPhone(clock: TestClock(2100, 3, 4, hour: 18, timeZone: "America/Phoenix"))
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
    func log(_ text: String) { if live { print("OWEN \(phone.today): \(text)") } }
    func part(_ n: Int, _ body: () -> Void) {
        guard n <= through else { return }
        let was = live
        live = n == through
        body()
        live = was
    }
    func day(_ m: Int, _ d: Int) -> DayKey { DayKey(year: 2100, month: m, day: d) }

    /// Forward to that day and hour; Owen opens the app then.
    @discardableResult
    func go(_ m: Int, _ d: Int, hour: Int = 12) -> WeekRollUp? {
        let days = phone.today.days(to: day(m, d))
        precondition(days >= 0)
        return phone.pass(days: days, hour: hour)
    }

    // MARK: Helpers

    func describe(_ t: ChecklistTask) -> String {
        "“\(t.title)” \(t.mode) day:\(t.dayOfWeek.map(String.init) ?? "-") date:\(t.expiresOn.map(\.description) ?? "-")\(t.expiresWithWeek ? "(wk)" : "") isDay:\(t.dateIsDay == true) rep:\(t.dateRepeat.map { "\($0)" } ?? "-") time:\(t.timeOfDay.map(String.init) ?? "-") alert:\(t.alertMinutesBefore.map(String.init) ?? "-") custom:\(t.alertAt.map { "\($0.day)@\($0.minute)" } ?? "-") off:\(t.remindersOff == true) done:\(t.isCompleted) type:\(t.taskType)\(t.goalWeekdays.map { " days:\($0)" } ?? "")"
    }
    func show(_ prefix: String, in card: String) {
        log("  \(prefix) in \(card) wk \(phone.week.startDay): " + phone.tasks(card).filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }.map(describe).joined(separator: " | "))
    }
    func showCard(_ card: String) {
        log("  card \(card) wk \(phone.week.startDay): " + phone.tasks(card).map(describe).joined(separator: " | "))
    }
    @discardableResult
    func alerts(_ prefix: String) -> [TimeAlert] {
        let found = s.timeAlerts.filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }
        let cal = phone.clock.calendar
        log("  alerts \(prefix): " + found.map { a in
            let c = cal.dateComponents([.month, .day, .hour, .minute], from: a.moment)
            return "\(a.id.hasPrefix("snooze") ? "SNOOZE " : a.id.hasPrefix("custom") ? "CUSTOM " : "")\(a.day) @\(c.month!)/\(c.day!) \(c.hour!):\(String(format: "%02d", c.minute!)) from \(a.from) done:\(a.canMarkDone)"
        }.joined(separator: ", "))
        return found
    }
    func snoozes(_ prefix: String) -> [TimeAlert] { alerts(prefix).filter { $0.id.hasPrefix("snooze|") } }
    @discardableResult
    func reminders(_ prefix: String) -> [ExpiryReminder] {
        let found = phone.reminders(for: prefix)
        log("  reminders \(prefix): " + found.map { "\($0.title) on \($0.day)" }.joined(separator: ", "))
        return found
    }
    func local(_ a: TimeAlert) -> (day: Int, hour: Int, minute: Int) {
        let c = phone.clock.calendar.dateComponents([.day, .hour, .minute], from: a.moment)
        return (c.day!, c.hour!, c.minute!)
    }
    /// The alert for `prefix` on `day` (own), waited for.
    func alertOn(_ prefix: String, _ d: DayKey) -> TimeAlert? {
        s.timeAlerts.first { $0.title.lowercased().hasPrefix(prefix.lowercased()) && $0.day == d && !$0.id.hasPrefix("snooze|") && !$0.id.hasPrefix("custom|") }
    }
    /// Waits for the alert (the app in the background), then Remind Me Tomorrow.
    @discardableResult
    func snoozeTomorrow(_ prefix: String, on d: DayKey) -> Bool {
        guard let a = alertOn(prefix, d) else { expect(false, "no alert for “\(prefix)” on \(d) to snooze"); _ = alerts(prefix); return false }
        phone.waitFor(a)
        phone.snooze(a, hour: false)
        return true
    }

    // MARK: The timeline

    func live(_ upTo: Int) {
        // ---------------- Scenario 1: alerts and snoozes, Mar 4 → Mar 22 ----------------
        part(1) {
            for (name, symbol) in [("Health", "heart"), ("Work", "cross.case"), ("Home", "house")] where !phone.hasCard(name) {
                s.addCategory(name: name, symbol: symbol)
            }
            step("S1 cards, step 1")
            // Meds by ✨.
            let m1 = phone.smartAdd("take meds 7am every day", in: "Health")
            phone.checkKept(typed: "take meds 7am every day", m1, "S1 meds 7am")
            show("take meds", in: "Health")
            step("S1 meds am, step 2")
            let m2 = phone.smartAdd("evening meds 7pm every day", in: "Health")
            phone.checkKept(typed: "evening meds 7pm every day", m2, "S1 meds 7pm")
            show("evening meds", in: "Health")
            step("S1 meds pm, step 3")
            // Cert deadline.
            let c = phone.smartAdd("renew paramedic cert by mar 12", in: "Work")
            phone.checkKept(typed: "renew paramedic cert by mar 12", c, "S1 cert")
            show("renew", in: "Work")
            if let t = phone.find("renew", in: "Work") {
                expect(t.mode == .carryOver && t.expiresOn == day(3, 12), "cert: Carry Over deadline Mar 12: \(describe(t))")
            }
            phone.setTime("renew", in: "Work", 8 * 60)
            step("S1 cert time, step 4")
            // Restock bag Sunday: by ✨, then One-Time, a time.
            let r = phone.smartAdd("restock bag sunday", in: "Work")
            phone.checkKept(typed: "restock bag sunday", r, "S1 restock")
            show("restock", in: "Work")
            phone.pickMode(.oneTime, "restock", in: "Work")
            show("restock", in: "Work")
            if let t = phone.find("restock", in: "Work") {
                expect(t.mode == .oneTime && t.expiresOn == day(3, 7) && t.dayOfWeek == 1, "restock: One-Time on Sun Mar 7: \(describe(t))")
            }
            phone.setTime("restock", in: "Work", 16 * 60)
            step("S1 restock, step 5")
            // Team debrief: Repeating Wednesday 9 AM, from the add row.
            phone.addTyped("team debrief", in: "Work", mode: .repeating, day: 4, time: 9 * 60, alert: 0)
            show("team debrief", in: "Work")
            step("S1 debrief, step 6")
            alerts("take meds"); alerts("evening meds"); alerts("renew"); alerts("restock"); alerts("team debrief")
            reminders("renew"); reminders("restock")

            // Sun Mar 7: restock's alert at 4 PM on its own date, the week's last day: Tomorrow.
            go(3, 7, hour: 10)
            step("S1 Sunday, step 7")
            alerts("restock")
            snoozeTomorrow("restock", on: day(3, 7))
            let sn = snoozes("restock")
            expect(sn.count == 1 && sn.first.map { local($0) == (8, 16, 0) } == true, "restock snoozed Sunday comes Mon Mar 8 4 PM: \(sn.map(\.id))")
            step("S1 restock snoozed Sunday, step 8")
            // Evening meds snoozed Sunday 7 PM (Repeating, no date): Monday's own alert then.
            snoozeTomorrow("evening meds", on: day(3, 7))
            alerts("evening meds")
            step("S1 meds snoozed Sunday, step 9")
            // Mon Mar 8, 9 AM: a new week.
            let roll = go(3, 8, hour: 9)
            log("  Last Week: left behind " + (roll?.leftBehind.map { $0.task.title } ?? []).joined(separator: ", "))
            step("S1 Monday, step 10")
            let sn2 = snoozes("restock")
            expect(sn2.count == 1, "restock's snooze from Sunday still comes Monday 4 PM in the new week: \(sn2.map(\.id))")
            if let a = sn2.first { phone.waitFor(a); log("  restock snooze came; Mark Done: \(a.canMarkDone)") }
            step("S1 restock snooze came, step 11")

            // Wed Mar 10: team debrief 9 AM: Tomorrow (Repeating, no date: comes Thu).
            go(3, 10, hour: 8)
            snoozeTomorrow("team debrief", on: day(3, 10))
            let d1 = snoozes("team debrief")
            expect(d1.count == 1, "debrief (Repeating, no date) snoozed Wed comes Thu: \(d1.map(\.id))")
            step("S1 debrief snoozed, step 12")

            // Fri Mar 12: cert's alert at 8 AM on its date: Tomorrow → Sat Mar 13 8 AM.
            go(3, 12, hour: 7)
            alerts("renew")
            snoozeTomorrow("renew", on: day(3, 12))
            let c1 = snoozes("renew")
            expect(c1.count == 1 && c1.first.map { local($0) == (13, 8, 0) } == true, "cert (Carry Over) snoozed on its date comes Sat Mar 13 8 AM: \(c1.map(\.id))")
            step("S1 cert snoozed on its date, step 13")
            go(3, 13, hour: 7)
            let c2 = snoozes("renew")
            expect(c2.count == 1, "cert's snooze still to come Sat: \(c2.map(\.id))")
            show("renew", in: "Work")
            // He renews it before the alert: checked off, the snooze goes.
            phone.tick("renew", in: "Work")
            expect(snoozes("renew").isEmpty, "cert checked off: no snooze")
            step("S1 cert done, step 14")

            // Sun Mar 14: tasks for the week of Mar 15 (One-Time, a day each, a time each).
            go(3, 14, hour: 20)
            phone.view(weeksAhead: 1)
            for (i, name) in ["drop off uniform", "return library book", "call dispatch", "order gloves", "wash truck", "file mileage"].enumerated() {
                phone.addTyped(name, in: "Home", mode: .oneTime, day: 3, time: 10 * 60 + i * 5, alert: 0)
            }
            showCard("Home")
            phone.viewToday()
            step("S1 next week's Tuesday tasks, step 15")
            // A Repeating task with a last day: "cpr refresher" every Tuesday until Tue Mar 16.
            phone.addTyped("cpr refresher", in: "Work", mode: .repeating, day: 3, date: day(3, 16), time: 14 * 60, alert: 0)
            show("cpr", in: "Work")
            step("S1 cpr refresher, step 16")

            // Tue Mar 16: each Tuesday task's alert, Tomorrow.
            go(3, 16, hour: 9)
            showCard("Home")
            for name in ["drop off uniform", "return library book", "call dispatch", "order gloves", "wash truck", "file mileage"] {
                snoozeTomorrow(name, on: day(3, 16))
            }
            snoozeTomorrow("cpr", on: day(3, 16))
            let cpr = snoozes("cpr")
            expect(cpr.isEmpty, "cpr refresher (Repeating) snoozed on its last day must not come past it: \(cpr.map(\.id))")
            step("S1 Tuesday snoozes, step 17")
            for name in ["drop off uniform", "return library book", "call dispatch", "order gloves", "wash truck", "file mileage"] {
                expect(snoozes(name).count == 1, "\(name) snoozed on its date comes Wed")
            }
            // Then: checked off, deleted, moved, date cleared, day changed (Thu), day changed (Mon: gone by).
            phone.tick("drop off uniform", in: "Home")
            expect(snoozes("drop off uniform").isEmpty, "uniform checked off: no snooze")
            step("S1 uniform checked, step 18")
            phone.delete("return library book", in: "Home")
            expect(snoozes("return library book").isEmpty, "library book deleted: no snooze")
            step("S1 library deleted, step 19")
            phone.moveTo("call dispatch", from: "Home", to: "Work")
            show("call dispatch", in: "Work")
            log("  call dispatch moved: snoozes \(snoozes("call dispatch").count)")
            step("S1 dispatch moved, step 20")
            phone.setDate("order gloves", in: "Home", nil)
            show("order gloves", in: "Home")
            log("  gloves date cleared: snoozes \(snoozes("order gloves").count)")
            alerts("order gloves")
            step("S1 gloves Clear Date, step 21")
            phone.pickDay("wash truck", in: "Home", 5)
            show("wash truck", in: "Home")
            log("  wash truck to Thu: snoozes \(snoozes("wash truck").count)")
            alerts("wash truck")
            step("S1 wash truck Thursday, step 22")
            phone.pickDay("file mileage", in: "Home", 2)
            show("file mileage", in: "Home")
            phone.view(weeksAhead: 1); show("file mileage", in: "Home"); phone.viewToday()
            log("  file mileage to Mon (gone by): snoozes \(snoozes("file mileage").count)")
            alerts("file mileage")
            step("S1 mileage Monday, step 23")

            // Wed Mar 17 evening: evening meds snoozed for Thu 7 PM; Thu he flies to Denver.
            go(3, 17, hour: 12)
            snoozeTomorrow("evening meds", on: day(3, 17))
            // And a One-Time task snoozed for Thursday: "pack uniform" Wed 8 PM.
            phone.addTyped("pack uniform", in: "Home", mode: .oneTime, day: 4, time: 20 * 60, alert: 0)
            show("pack uniform", in: "Home")
            snoozeTomorrow("pack uniform", on: day(3, 17))
            let p1 = snoozes("pack uniform")
            expect(p1.count == 1 && p1.first.map { local($0) == (18, 20, 0) } == true, "pack uniform comes Thu 8 PM Phoenix: \(p1.map(\.id))")
            step("S1 pack snoozed, step 24")
            phone.pass(days: 1, hour: 6)
            phone.fly(to: "America/Denver")
            step("S1 Denver, step 25")
            let p2 = snoozes("pack uniform")
            expect(p2.count == 1 && p2.first.map { local($0) == (18, 20, 0) } == true, "pack uniform comes Thu 8 PM Denver time: \(p2.map { "\($0.id) \(local($0))" })")
            alerts("take meds"); alerts("evening meds")
            if let a = alertOn("take meds", day(3, 19)) { expect(local(a).hour == 7, "meds 7 AM Denver time") }
            phone.pass(days: 1, hour: 7)
            step("S1 Denver Fri, step 26")
            // Back Mon Mar 22.
            phone.pass(days: 3, hour: 9)
            phone.fly(to: "America/Phoenix")
            step("S1 back in Phoenix, step 27")
            alerts("take meds"); alerts("team debrief")
        }

        // ---------------- Scenario 2: the Reminder switch, Mar 22 → Apr 4 ----------------
        part(2) {
            // Next week saved first: a task added there; the debrief copy there given 10 AM.
            phone.view(weeksAhead: 1)
            phone.addTyped("pick up new radio", in: "Work", mode: .oneTime, day: 3, time: 11 * 60, alert: 0)
            phone.setTime("team debrief", in: "Work", 10 * 60)
            show("team debrief", in: "Work"); show("take meds", in: "Health")
            phone.viewToday()
            step("S2 next week saved, step 1")
            // Meds (own alert, Repeating) off.
            phone.switchReminders("take meds", in: "Health", on: false)
            show("take meds", in: "Health")
            let ma = alerts("take meds")
            expect(ma.isEmpty, "meds off: no meds alert this week or next: \(ma.map(\.id))")
            phone.view(weeksAhead: 1); show("take meds", in: "Health"); phone.viewToday()
            step("S2 meds off, step 2")
            // Debrief off this week: next week's copy was edited (its time).
            phone.switchReminders("team debrief", in: "Work", on: false)
            let da = alerts("team debrief")
            log("  debrief off this week; next week's edited copy alerts: \(da.map(\.id))")
            phone.view(weeksAhead: 1); show("team debrief", in: "Work"); phone.viewToday()
            step("S2 debrief off, step 3")
            // A date only: "photo of cert card to HR" Carry Over by Fri Mar 26 (Date Reminder Thu 9 AM).
            phone.addTyped("photo of cert card to HR", in: "Work", mode: .carryOver, date: day(3, 26))
            reminders("photo of cert")
            expect(!reminders("photo of cert").isEmpty, "a Date Reminder for the cert card photo")
            phone.switchReminders("photo of cert", in: "Work", on: false)
            expect(reminders("photo of cert").isEmpty, "off: no Date Reminder for the cert card photo")
            step("S2 photo off, step 4")
            // A date that repeats: union dues on Mar 25, Every Month.
            phone.addTyped("pay union dues", in: "Home", mode: .carryOver, date: day(3, 25), repeats: .monthly)
            show("pay union dues", in: "Home")
            reminders("pay union dues")
            phone.switchReminders("pay union dues", in: "Home", on: false)
            expect(reminders("pay union dues").isEmpty, "union dues off: no reminder (this date or the next)")
            step("S2 dues off, step 5")
            // A snooze pending, then off: "call mom" One-Time Mon 8 PM, snoozed to Tue.
            phone.addTyped("call mom", in: "Home", mode: .oneTime, day: 2, time: 20 * 60, alert: 0)
            snoozeTomorrow("call mom", on: day(3, 22))
            expect(snoozes("call mom").count == 1, "call mom snoozed to Tue")
            phone.switchReminders("call mom", in: "Home", on: false)
            expect(alerts("call mom").isEmpty, "call mom off: no snooze")
            step("S2 call mom off with a snooze, step 6")
            // Delete and Undo; Move to…; on again.
            phone.delete("take meds", in: "Health")
            phone.undo()
            show("take meds", in: "Health")
            expect(phone.find("take meds", in: "Health")?.remindersOff == true, "meds after delete + Undo: still off")
            step("S2 meds delete/undo, step 7")
            phone.moveTo("photo of cert", from: "Work", to: "Home")
            show("photo of cert", in: "Home")
            expect(phone.find("photo of cert", in: "Home")?.remindersOff == true, "photo moved to Home: still off")
            expect(reminders("photo of cert").isEmpty, "photo moved: no reminder")
            step("S2 photo moved, step 8")
            // Settings ▸ Reminders off then on.
            s.setRemindsBeforeExpiry(false)
            step("S2 Settings reminders off, step 9")
            s.setRemindsBeforeExpiry(true)
            expect(reminders("photo of cert").isEmpty && reminders("pay union dues").isEmpty, "Settings ▸ Reminders off then on: switched-off tasks still off")
            step("S2 Settings reminders on, step 10")
            // A Custom… alert on a switched-off task.
            phone.setCustomAlert("call mom", in: "Home", time: 20 * 60, on: day(3, 23), at: 18 * 60)
            show("call mom", in: "Home")
            expect(alerts("call mom").isEmpty, "Custom… on a switched-off task: no alert")
            step("S2 custom on off task, step 11")
            // Call mom on again: the Custom… alert comes; the old snooze?
            phone.switchReminders("call mom", in: "Home", on: true)
            alerts("call mom")
            step("S2 call mom on, step 12")
            // Thu Mar 25: dues' date passes; the next one Apr 25 comes once the app opens after it.
            go(3, 26, hour: 10)
            phone.view(weeksAhead: 1); show("team debrief", in: "Work"); show("take meds", in: "Health"); phone.viewToday()
            let ma2 = alerts("take meds")
            expect(ma2.isEmpty, "meds off: no alert next week either (Mon Mar 29 on): \(ma2.map(\.id))")
            show("pay union dues", in: "Home")
            for w in 0...5 { phone.view(weeksAhead: w); show("pay union dues", in: "Home") }
            phone.viewToday()
            reminders("pay union dues")
            step("S2 dues next one, step 13")
            // The dues paid late (checked), and its next one?
            phone.tick("pay union dues", in: "Home")
            for w in 0...5 { phone.view(weeksAhead: w); show("pay union dues", in: "Home") }
            phone.viewToday()
            let dues = reminders("pay union dues")
            expect(dues.isEmpty, "dues' next one keeps reminders off: \(dues.map(\.title))")
            step("S2 dues paid, step 14")
            // Meds on again (Sat Apr 3).
            go(4, 3, hour: 9)
            phone.switchReminders("take meds", in: "Health", on: true)
            expect(!alerts("take meds").isEmpty, "meds on: alerts back")
            step("S2 meds on, step 15")
        }

        // ---------------- Scenario 3: a week away and back, Apr 4 → Apr 25 ----------------
        part(3) {
            // Sun Apr 4: Owen readies the week. A Sunday One-Time task "change smoke alarm batteries" 6 PM.
            go(4, 4, hour: 9)
            phone.addTyped("change smoke alarm batteries", in: "Home", mode: .oneTime, day: 1, time: 18 * 60, alert: 0)
            phone.addTyped("clean fridge", in: "Home", mode: .carryOver, day: 1, time: 17 * 60, alert: 0)
            phone.addTyped("defrost freezer", in: "Home", mode: .oneTime, day: 1, time: 19 * 60, alert: 0)
            showCard("Home")
            phone.switchReminders("defrost freezer", in: "Home", on: false)
            phone.switchReminders("clean fridge", in: "Home", on: false)
            step("S3 Sunday tasks, step 1")
            snoozeTomorrow("change smoke", on: day(4, 4))
            expect(snoozes("change smoke").count == 1, "smoke alarm snoozed Sunday → Mon Apr 5")
            step("S3 snoozed, step 2")
            // Away Apr 5–12 without opening.
            let roll = go(4, 12, hour: 8)
            log("  Last Week (since break \(roll?.isSinceBreak ?? false)): left behind " + (roll?.leftBehind.map { "\($0.task.title) [\(describe($0.task))]" } ?? []).joined(separator: "; "))
            log("  carried over " + (roll?.carriedOver.map { $0.task.title } ?? []).joined(separator: ", "))
            showCard("Home")
            step("S3 back Apr 12, step 3")
            // Bring the switched-off defrost freezer.
            if roll?.leftBehind.contains(where: { $0.task.title.hasPrefix("defrost") }) == true {
                phone.bringFromLastWeek("defrost", roll)
                show("defrost", in: "Home")
                expect(phone.find("defrost", in: "Home")?.remindersOff == true, "brought defrost keeps its reminders off")
                alerts("defrost")
                step("S3 brought defrost, step 4")
            } else {
                expect(false, "Last Week lists no defrost freezer")
            }
            show("clean fridge", in: "Home")
            if let f = phone.find("clean fridge", in: "Home") {
                expect(f.remindersOff == true, "carried clean fridge keeps reminders off: \(describe(f))")
            }
            alerts("clean fridge"); reminders("clean fridge")
            step("S3 fridge, step 5")
            // A day task this week: "service AC thursday" by ✨; the switch off; Thursday passes.
            let ac = phone.smartAdd("service AC thursday", in: "Home")
            phone.checkKept(typed: "service AC thursday", ac, "S3 AC")
            show("service AC", in: "Home")
            reminders("service AC")
            phone.switchReminders("service AC", in: "Home", on: false)
            step("S3 AC off, step 6")
            go(4, 19, hour: 9)
            let r2 = go(4, 19, hour: 10)
            _ = r2
            showCard("Home")
            reminders("service AC")
            step("S3 Apr 19, step 7")
            go(4, 25, hour: 20)
            showCard("Home"); showCard("Health"); showCard("Work")
            step("S3 Apr 25, step 8")
            phone.relaunch()
            step("S3 relaunched, step 9")
            if live { phone.checkTodaySurvivesRelaunch("S3 end") }
        }
    }
}

@MainActor
@Suite(.serialized)
struct PersonaOwenTests {
    @Test("Owen 1: alerts and snoozes, Mar 4 → Mar 22")
    func alertsAndSnoozes() {
        let life = OwenLife(through: 1)
        life.live(1)
        if life.live == false { life.phone.checkTodaySurvivesRelaunch("S1 end") }
    }

    @Test("Owen 2: the Reminder switch, Mar 22 → Apr 4")
    func reminderSwitch() {
        let life = OwenLife(through: 2)
        life.live(2)
        life.phone.checkTodaySurvivesRelaunch("S2 end")
    }

    @Test("Owen 3: a week away and back, Apr 4 → Apr 25")
    func weekAway() {
        let life = OwenLife(through: 3)
        life.live(3)
    }
}

// MARK: - Repros and probes

@MainActor
@Suite(.serialized)
struct PersonaOwenRepros {
    func owenPhone(_ m: Int, _ d: Int, hour: Int) -> LogicPhone {
        let phone = LogicPhone(clock: TestClock(2100, m, d, hour: hour, timeZone: "America/Phoenix"))
        for (name, symbol) in [("Health", "heart"), ("Work", "cross.case"), ("Home", "house")] where !phone.hasCard(name) {
            phone.store.addCategory(name: name, symbol: symbol)
        }
        return phone
    }
    func describe(_ t: ChecklistTask?) -> String {
        guard let t else { return "none" }
        return "“\(t.title)” \(t.mode) day:\(t.dayOfWeek.map(String.init) ?? "-") date:\(t.expiresOn.map(\.description) ?? "-") isDay:\(t.dateIsDay == true) time:\(t.timeOfDay.map(String.init) ?? "-") off:\(t.remindersOff == true)"
    }

    @Test("Repro: Last Week's Bring of a day task gone by leaves it marked dated by its day, with no date")
    func bringLeavesDateIsDay() {
        let phone = owenPhone(4, 4, hour: 9)   // Sun Apr 4, the week's last day
        phone.addTyped("defrost freezer", in: "Home", mode: .oneTime, day: 1)
        #expect(phone.find("defrost", in: "Home")?.dateIsDay == true)
        let roll = phone.pass(days: 1, hour: 9)   // Mon Apr 5: Last Week opens
        phone.bringFromLastWeek("defrost", roll)
        let t = phone.find("defrost", in: "Home")
        print("OWEN REPRO bring: \(describe(t))")
        #expect(t?.expiresOn != nil || t?.dateIsDay != true, "brought: \(describe(t))")
        phone.checkDec14("Repro bring")
    }

    @Test("Repro: a Custom… alert the day after a day task's date comes, past its last day")
    func customAfterDayDate() {
        let phone = owenPhone(3, 22, hour: 9)   // Mon Mar 22
        phone.addTyped("call mom", in: "Home", mode: .oneTime, day: 2, time: 20 * 60, alert: 0)
        let t = phone.find("call mom", in: "Home")
        #expect(t?.expiresOn == DayKey(year: 2100, month: 3, day: 22) && t?.dateIsDay == true, "\(describe(t))")
        phone.setCustomAlert("call mom", in: "Home", time: 20 * 60, on: DayKey(year: 2100, month: 3, day: 23), at: 18 * 60)
        let custom = phone.store.timeAlerts.filter { $0.id.hasPrefix("custom|") && $0.title == "call mom" }
        print("OWEN REPRO custom: \(custom.map(\.id))")
        // JB's pick 5b (2026-12-14): a Custom… alert set past a One-Time task's date comes.
        #expect(custom.contains { $0.day == DayKey(year: 2100, month: 3, day: 23) }, "the Custom… alert set for Mar 23 doesn't come: \(custom.map(\.id))")
    }

    @Test("Repro: a carried Carry Over day task keeps its weekday in a week after its date")
    func carriedDayTaskKeepsWeekday() {
        let phone = owenPhone(4, 4, hour: 9)   // Sun Apr 4
        phone.addTyped("clean fridge", in: "Home", mode: .carryOver, day: 1)
        phone.addTyped("wipe counters", in: "Home", mode: .carryOver, date: DayKey(year: 2100, month: 4, day: 4))
        print("OWEN REPRO carried before: \(describe(phone.find("clean fridge", in: "Home"))) / \(describe(phone.find("wipe", in: "Home")))")
        phone.pass(days: 1, hour: 9)   // Mon Apr 5
        let t = phone.find("clean fridge", in: "Home"), w = phone.find("wipe", in: "Home")
        print("OWEN REPRO carried after: \(describe(t)) / \(describe(w))")
        let start = phone.week.startDay
        let due = t?.dueDay(inWeekStarting: start, firstWeekday: phone.store.firstWeekday)
        print("OWEN REPRO carried dueDay \(due.map(\.description) ?? "-"), wipe dueDay \(w?.dueDay(inWeekStarting: start, firstWeekday: phone.store.firstWeekday).map(\.description) ?? "-")")
        print("OWEN REPRO overview: \(phone.store.weekOverview(for: phone.week))")
        // CLAUDE.md, A day and a date are one choice: "A later week's date clears the task's day";
        // `giveDaysTheirDates` drops the day when the date is outside the week.
        #expect(t?.dayOfWeek == nil, "carried late from Apr 4, it still reads Sunday (due \(due.map(\.description) ?? "-")): \(describe(t))")
        phone.checkToday("Repro carried")
    }

    @Test("Probe: Reminders off this week; next week's edited copy still rings")
    func editedCopyStillRings() {
        let phone = owenPhone(3, 22, hour: 9)   // Mon Mar 22
        phone.addTyped("team debrief", in: "Work", mode: .repeating, day: 4, time: 9 * 60, alert: 0)
        phone.view(weeksAhead: 1)
        phone.setTime("team debrief", in: "Work", 10 * 60)
        phone.viewToday()
        phone.switchReminders("team debrief", in: "Work", on: false)
        phone.pass(days: 5, hour: 9)   // Sat Mar 27
        let a = phone.alerts(for: "team debrief")
        print("OWEN PROBE edited copy: \(a.map(\.id))")
        phone.checkToday("Probe edited copy")
    }

    @Test("Probe: a snooze, Reminders off, then on: does the snooze come back?")
    func snoozeOffOn() {
        let phone = owenPhone(3, 22, hour: 9)
        phone.addTyped("call dispatch", in: "Work", mode: .oneTime, day: 2, time: 20 * 60, alert: 0)
        guard let a = phone.alerts(for: "call dispatch").first else { Issue.record("no alert"); return }
        phone.waitFor(a); phone.snooze(a, hour: false)
        phone.switchReminders("call dispatch", in: "Work", on: false)
        let off = phone.store.timeAlerts.filter { $0.title == "call dispatch" }
        phone.switchReminders("call dispatch", in: "Work", on: true)
        let on = phone.store.timeAlerts.filter { $0.title == "call dispatch" }
        print("OWEN PROBE snooze off→on: off \(off.map(\.id)) on \(on.map(\.id))")
        phone.checkToday("Probe snooze off/on")
    }

    @Test("Probe: snoozed Sunday into Monday, then brought from Last Week and checked off")
    func snoozeThenBringAndCheck() {
        let phone = owenPhone(3, 7, hour: 9)   // Sun Mar 7
        phone.addTyped("restock bag", in: "Work", mode: .oneTime, day: 1, time: 16 * 60, alert: 0)
        phone.addTyped("clean rig", in: "Work", mode: .carryOver, day: 1, time: 17 * 60, alert: 0)
        for name in ["restock bag", "clean rig"] {
            guard let a = phone.alerts(for: name).first else { Issue.record("no alert for \(name)"); return }
            phone.waitFor(a); phone.snooze(a, hour: false)
        }
        let roll = phone.pass(days: 1, hour: 8)   // Mon Mar 8
        print("OWEN PROBE bring: before \(phone.store.timeAlerts.filter { $0.id.hasPrefix("snooze|") }.map { "\($0.title) \($0.day)" })")
        phone.bringFromLastWeek("restock", roll)
        phone.tick("restock", in: "Work")
        phone.tick("clean rig", in: "Work")
        let left = phone.store.timeAlerts.filter { $0.id.hasPrefix("snooze|") }
        print("OWEN PROBE bring: after both checked \(left.map { "\($0.title) \($0.day)" }) restock: \(describe(phone.find("restock", in: "Work")))")
        #expect(left.isEmpty, "checked off Monday, their Sunday snoozes still come Monday: \(left.map(\.title))")
        phone.checkToday("Probe bring + check")
    }
}
