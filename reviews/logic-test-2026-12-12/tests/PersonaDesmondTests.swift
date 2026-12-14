//
//  PersonaDesmondTests.swift
//  TasquelTests
//
//  /logic-test, 2026-12-10, on Tasquel 1.3 (release-1.3 at f52ac0e plus the uncommitted 1.3 work).
//  Desmond's weeks through the store. The harness is shared and not to be changed:
//  LogicTestHarness.swift, LogicTest13Harness.swift and LogicTest13LateHarness.swift.
//  Your own helpers go in this file, inside `DesmondLife` (or a `private extension LogicPhone`
//  whose names start with `desmond`), so another tester's file can run beside it.
//
//  Desmond, 52, a history teacher with a duplex in Columbus (units A and B). Cards: Bills,
//  Unit A, Unit B, House. Settings ▸ Reminders: 1 Week Before at 7 AM.
//

import Testing
import Foundation
@testable import Tasquel

/// Desmond's life as one timeline: each scenario replays the ones before it (checks off, so a
/// failure is reported once, by the scenario it belongs to) and then lives its own steps with
/// checks on. Day one: noon, Wed Nov 18, 2099, New York.
@MainActor
final class DesmondLife {
    let phone = LogicPhone(clock: TestClock(2099, 11, 18))
    var live = false
    var s: ChecklistStore { phone.store }

    /// After every step: every invariant (only while this scenario is the live one).
    func step(_ name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkAll(name, sourceLocation: sourceLocation) }
    }
    func expect(_ ok: Bool, _ message: @autoclosure () -> String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { #expect(ok, "\(message())", sourceLocation: sourceLocation) }
    }
    func log(_ text: String) { if live { print("DESMOND \(phone.today): \(text)") } }
    func kept(_ typed: String, _ placed: (id: UUID, weekStart: DayKey)?, _ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkKept(typed: typed, placed, step, sourceLocation: sourceLocation) }
    }

    // MARK: Desmond's helpers (by ID, since a card can hold two bills of one name: a late one and its next one)

    func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }

    /// Every saved copy whose name starts with `prefix`, oldest week first.
    func everywhere(_ prefix: String) -> [(week: DayKey, card: String, task: ChecklistTask)] {
        s.weeks.sorted { $0.startDay < $1.startDay }.flatMap { w in
            w.categories.flatMap { c in
                c.tasks.filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }.map { (w.startDay, c.name, $0) }
            }
        }
    }

    /// In the week on screen: the task of that name in that card, dated `date` if given.
    func task(_ card: String, _ prefix: String, on date: DayKey? = nil) -> ChecklistTask? {
        phone.tasks(card).first { $0.title.lowercased().hasPrefix(prefix.lowercased()) && (date == nil || $0.expiresOn == date) }
    }

    func describe(_ t: ChecklistTask) -> String {
        let rep = t.dateRepeat.map { "\($0)" } ?? "-"
        return "“\(t.title)” \(t.mode) \(t.isCompleted ? "✓" : "○") date \(t.expiresOn?.description ?? "-") rep \(rep)/\(t.dateRepeatWeek.map(String.init) ?? "-")/\(t.dateRepeatDay.map(String.init) ?? "-") shows \(t.dateRepeatShows?.rawValue ?? "-") asks \(t.asksHideUntil == true) late \(t.isPastDue == true) day \(t.dayOfWeek.map(String.init) ?? "-") time \(t.timeOfDay.map(String.init) ?? "-") alert \(t.alertMinutesBefore.map(String.init) ?? "-") at \(t.alertAt.map { "\($0.day) \($0.minute)" } ?? "-") copy \(t.carriedFrom != nil || t.repeatsFrom != nil)"
    }

    /// Every task in the saved weeks from last week on, for the log.
    func dump(_ label: String) {
        guard live else { return }
        let from = s.weekStartDay(containing: phone.clock.now).adding(days: -7)
        print("DESMOND \(phone.today) DUMP \(label) (week on screen \(s.selectedWeek?.startDay.description ?? "?"), firstWeekday \(s.firstWeekday))")
        for w in s.weeks.sorted(by: { $0.startDay < $1.startDay }) where w.startDay >= from {
            for c in w.categories where !c.tasks.isEmpty {
                for t in c.tasks { print("   \(w.startDay) \(c.name): \(describe(t))") }
            }
        }
        for r in s.expiryReminders.sorted(by: { $0.day < $1.day }) { print("   REMINDER \(r.day) \(r.time / 60):\(String(format: "%02d", r.time % 60)) \(r.title)") }
        for a in s.timeAlerts { print("   ALERT \(a.id.hasPrefix("snooze") ? "snooze " : a.id.hasPrefix("custom") ? "custom " : "")\(a.day) at \(a.moment) “\(a.title)” markDone \(a.canMarkDone)") }
    }

    func reminders(_ prefix: String) -> [ExpiryReminder] {
        s.expiryReminders.filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }
    }
    func alerts(_ prefix: String) -> [TimeAlert] {
        s.timeAlerts.filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }
    }
    func local(_ date: Date) -> DateComponents { s.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date) }

    /// The checkbox (`toggleTask`) of the task with this ID in the week on screen.
    func tick(_ card: String, _ t: ChecklistTask?) {
        guard let t else { if live { Issue.record("nothing to tick in \(card)") }; return }
        s.toggleTask(categoryID: phone.cardID(card), taskID: t.id)
    }

    /// The date's calendar, as the harness's `setDate` saves it, on the task with this ID.
    func setDate(_ card: String, _ t: ChecklistTask?, _ newDay: DayKey?, repeats: DateRepeat? = nil,
                 repeatWeek: Int? = nil, hideUntil pick: RepeatShows? = nil) {
        guard let t else { if live { Issue.record("no task to date in \(card)") }; return }
        let id = phone.cardID(card)
        let unchanged = newDay != nil && newDay == t.expiresOn && !t.expiresWithWeek && repeats == t.dateRepeat
            && (repeats != .monthlyWeekday || repeatWeek == nil || repeatWeek == t.dateRepeatWeek)
        if !unchanged {
            s.setTaskDate(categoryID: id, taskID: t.id, lastDay: newDay, repeats: repeats, repeatWeek: repeatWeek)
        }
        guard let pick, t.mode != .oneTime,
              let now = s.selectedWeek?.categories.first(where: { $0.id == id })?.tasks.first(where: { $0.id == t.id }) else { return }
        if now.calendarPickAnswers(pick, repeatChanged: repeats != t.dateRepeat) {
            s.setHideUntil(categoryID: id, taskID: t.id, pick)
        }
    }

    /// Set Date on a date offered on the task's line (`setOfferedDate`).
    func setOffered(_ card: String, _ placed: (id: UUID, weekStart: DayKey)?) {
        guard let placed else { return }
        s.setOfferedDate(categoryID: phone.cardID(card), taskID: placed.id)
    }

    // MARK: Scenario 1: setting up the building, Wed Nov 18 → Sun Nov 29, 2099

    func s1() {
        // Settings ▸ Reminders: Remind 1 Week Before, At 7 AM (SettingsSheet's two pickers).
        s.setExpiryReminder(daysBefore: 7, time: 7 * 60)
        step("S1.1 Settings ▸ Reminders 1 Week Before, 7 AM")
        for (name, symbol) in [("Bills", "dollarsign.circle"), ("Unit A", "a.circle"), ("Unit B", "b.circle"), ("House", "house")]
        where !phone.hasCard(name) {
            s.addCategory(name: name, symbol: symbol)
        }
        step("S1.2 four cards")

        let mortgage = phone.pressReturn("mortgage first week of the month", in: "Bills")
        kept("mortgage first week of the month", mortgage, "S1.3")
        step("S1.3 mortgage by Return")
        let rentA = phone.smartAdd("collect rent unit A first week of every month", in: "Unit A")
        kept("collect rent unit A first week of every month", rentA, "S1.4")
        step("S1.4 rent A by ✨")
        let rentB = phone.pressReturn("Collect Rent Unit B - first week of each month", in: "Unit B")
        kept("Collect Rent Unit B - first week of each month", rentB, "S1.5")
        step("S1.5 rent B by Return")
        let water = phone.smartAdd("water bill last friday of the month", in: "Bills")
        kept("water bill last friday of the month", water, "S1.6")
        step("S1.6 water bill by ✨")
        let tax = phone.pressReturn("property tax due dec 10 every year", in: "Bills")
        kept("property tax due dec 10 every year", tax, "S1.7")
        setOffered("Bills", tax)
        step("S1.7 property tax, Set Date")
        let insurance = phone.smartAdd("renew landlord insurance annually feb 1", in: "Bills")
        kept("renew landlord insurance annually feb 1", insurance, "S1.8")
        setOffered("Bills", insurance)
        step("S1.8 insurance, Set Date")
        let faucet = phone.pressReturn("Fix Diaz faucet sat 9am", in: "Unit A")
        kept("Fix Diaz faucet sat 9am", faucet, "S1.9")
        step("S1.9 faucet")
        dump("after typing")

        // What he expects of each line.
        if let t = task("Bills", "mortgage") {
            expect(t.expiresOn == day(2099, 12, 1) && t.dateRepeat == .monthly, "mortgage: Dec 1, every month, got \(describe(t))")
            expect(t.asksHideUntil == true, "mortgage asks Hide Until: \(describe(t))")
        } else { expect(false, "no mortgage in Bills") }
        if let t = task("Unit A", "collect rent") {
            expect(t.expiresOn == day(2099, 12, 1) && t.dateRepeat == .monthly, "rent A: Dec 1, every month, got \(describe(t))")
        } else { expect(false, "no rent in Unit A") }
        if let t = task("Unit B", "collect rent") {
            expect(t.expiresOn == day(2099, 12, 1) && t.dateRepeat == .monthly, "rent B: Dec 1, every month, got \(describe(t))")
        } else { expect(false, "no rent in Unit B") }
        if let t = task("Bills", "water bill") {
            expect(t.expiresOn == day(2099, 11, 27) && t.dateRepeat == .monthlyWeekday && t.dateRepeatWeek == -1,
                   "water bill: Nov 27, every last Friday, got \(describe(t))")
        } else { expect(false, "no water bill in Bills") }
        if let t = task("Bills", "property tax") {
            expect(t.expiresOn == day(2099, 12, 10) && t.dateRepeat == .yearly, "property tax: Dec 10 every year, got \(describe(t))")
        } else { expect(false, "no property tax in Bills") }
        if let t = task("Bills", "renew landlord insurance") {
            expect(t.expiresOn == day(2100, 2, 1) && t.dateRepeat == .yearly, "insurance: Feb 1 every year, got \(describe(t))")
        } else { expect(false, "no insurance in Bills") }
        if let t = task("Unit A", "fix diaz faucet") {
            expect(t.dayOfWeek == 7 && t.timeOfDay == 9 * 60, "faucet: Saturday 9 AM, got \(describe(t))")
        } else { expect(false, "no faucet in Unit A") }

        // Hide Until: the mortgage 1 Week Before, the insurance 1 Month Before; the rents, the
        // water bill and the tax left asking.
        let movedMortgage = phone.answerHideUntil("mortgage", in: "Bills", .weekBefore)
        log("mortgage 1 Week Before moved: \(movedMortgage)")
        expect(movedMortgage, "the mortgage (Dec 1) 1 Week Before should move to the week of Nov 23")
        step("S1.10 mortgage Hide Until 1 Week Before")
        let movedInsurance = phone.answerHideUntil("renew landlord insurance", in: "Bills", .monthBefore)
        log("insurance 1 Month Before moved: \(movedInsurance)")
        expect(movedInsurance, "the insurance (Feb 1) 1 Month Before should move to the week of Dec 28")
        step("S1.11 insurance Hide Until 1 Month Before")

        // Own alerts: a Custom… alert for the tax (Dec 8, 8 PM), 1 Day Before on the water bill
        // (6 PM), and 30 minutes before the faucet's 9 AM.
        phone.setCustomAlert("property tax", in: "Bills", time: 17 * 60, on: day(2099, 12, 8), at: 20 * 60)
        step("S1.12 property tax Custom… Dec 8, 8 PM")
        phone.setTime("water bill", in: "Bills", 18 * 60, alert: TaskTime.dayBefore)
        step("S1.13 water bill 6 PM, 1 Day Before")
        phone.setTime("Fix Diaz faucet", in: "Unit A", 9 * 60, alert: 30)
        step("S1.14 faucet 9 AM, 30 min before")

        // A by-then date: "file 1099s", a date picked in January, no mode.
        let filing = phone.addTyped("file 1099s", in: "House", date: day(2100, 1, 29))
        kept("file 1099s", filing, "S1.15")
        if let t = task("House", "file 1099s") {
            expect(t.mode == .carryOver && t.expiresOn == day(2100, 1, 29), "1099s carry over here by Jan 29: \(describe(t))")
        } else { expect(false, "1099s isn't in this week's House (a date with no mode carries over here)") }
        step("S1.15 file 1099s by Jan 29")
        dump("set up")

        // Settings' reminders against own alerts (invariant 21, and by hand).
        expect(reminders("water bill").isEmpty, "the water bill has its own alert (1 Day Before): no Settings reminder, got \(reminders("water bill").map(\.day))")
        expect(reminders("property tax").isEmpty, "the tax has its own Custom… alert: no Settings reminder, got \(reminders("property tax").map(\.day))")
        expect(reminders("mortgage").contains { $0.day == day(2099, 11, 24) && $0.time == 7 * 60 },
               "the mortgage's Settings reminder, Nov 24 at 7 AM: \(reminders("mortgage").map { "\($0.day) \($0.time)" })")
        expect(reminders("file 1099s").contains { $0.day == day(2100, 1, 22) }, "1099s reminder a week before Jan 29")
        expect(reminders("renew landlord").contains { $0.day == day(2100, 1, 25) }, "insurance reminder a week before Feb 1")
        expect(!alerts("fix diaz faucet").isEmpty, "the faucet's 8:30 alert on Saturday")

        // Thanksgiving week goes by.
        phone.pass(days: 1, hour: 18)      // Thu Nov 19
        step("S1.16 Nov 19")
        phone.pass(days: 2, hour: 8)       // Sat Nov 21, 8 AM
        if let a = alerts("fix diaz faucet").first {
            expect(local(a.moment).hour == 8 && local(a.moment).minute == 30, "faucet alert at 8:30: \(a.moment)")
            phone.waitFor(a)
        }
        step("S1.17 Nov 21, the faucet's alert")
        phone.pass(days: 0, hour: 11)
        tick("Unit A", task("Unit A", "fix diaz faucet"))
        step("S1.18 faucet fixed")
        phone.pass(days: 2, hour: 7)       // Mon Nov 23 7 AM: the mortgage's week
        step("S1.19 Nov 23")
        if let t = task("Bills", "mortgage") { log("mortgage here: \(describe(t))") } else { expect(false, "the mortgage isn't in the week of Nov 23, where 1 Week Before put it") }
        phone.pass(days: 3, hour: 9)       // Thu Nov 26, Thanksgiving
        step("S1.20 Thanksgiving")
        if let a = alerts("water bill").first { log("water bill alert: \(a.day) \(a.moment)") }
        phone.pass(days: 1, hour: 9)       // Fri Nov 27: the water bill's last Friday; not paid
        step("S1.21 Nov 27")
        phone.pass(days: 1, hour: 9)       // Sat Nov 28: unpaid
        step("S1.22 Nov 28, water bill late")
        dump("Nov 28")
        let lateWater = phone.tasks("Bills").filter { $0.title.lowercased().hasPrefix("water bill") }
        // Every Month on a weekday isn't a bill (the user, 2026-12-13): missed, it stays late
        // until its next one comes, then gives way (Missed dates), never marked unpaid.
        expect(lateWater.contains { $0.isPastDue != true && $0.expiresOn == day(2099, 11, 27) }, "the water bill (Nov 27), missed, is late here: \(lateWater.map(describe))")
        let nextWater = everywhere("water bill").filter { $0.task.expiresOn == day(2099, 12, 25) }
        expect(nextWater.count == 1, "one next water bill, Dec 25 (December's last Friday): \(nextWater.map { "\($0.week) \(describe($0.task))" })")
        phone.pass(days: 1, hour: 20)      // Sun Nov 29
        step("S1.23 Nov 29")
    }

    // MARK: Scenario 2: paying early, late and not at all, Nov 30 → Dec 9

    func s2() {
        phone.pass(days: 1, hour: 8)       // Mon Nov 30
        step("S2.1 Nov 30, Last Week")
        dump("Nov 30")
        // The mortgage paid early.
        tick("Bills", task("Bills", "mortgage"))
        step("S2.2 mortgage paid early")

        // Next week saved ahead: "Paint Unit B hallway" added there.
        phone.view(weeksAhead: 1)
        let paint = phone.pressReturn("Paint Unit B hallway", in: "Unit B")
        kept("Paint Unit B hallway", paint, "S2.3")
        step("S2.3 next week saved by Paint Unit B hallway")
        let rentBNext = task("Unit B", "collect rent")
        log("Unit B's rent in the saved next week: \(rentBNext.map(describe) ?? "none")")
        phone.viewToday()

        // Dec 1: Unit A's rent collected, then its Hide Until answered (already checked off).
        phone.pass(days: 1, hour: 18)
        tick("Unit A", task("Unit A", "collect rent"))
        step("S2.4 Dec 1 rent A collected")
        // Its line no longer asks (this week's rent is a carried copy, and copies start without
        // the question): he answers in the date's calendar's Hide Until section instead.
// JB, 2026-12-14 (pick b): the Hide Until pop-up can't be skipped, so it's answered in the week
        // the task was added; a carried copy starts without the question (copies don't ask), and
        // the calendar's pick of the default changes nothing.
        expect(task("Unit A", "collect rent")?.asksHideUntil != true, "a carried copy doesn't ask: \(task("Unit A", "collect rent").map(describe) ?? "none")")
        setDate("Unit A", task("Unit A", "collect rent"), day(2099, 12, 1), repeats: .monthly, hideUntil: .weekBefore)
        if let t = task("Unit A", "collect rent") {
            expect(t.isCompleted && (t.dateRepeatShows ?? .weekBefore) == .weekBefore, "rent A here, done, 1 Week Before (its default) kept: \(describe(t))")
        } else { expect(false, "rent A left this week though it was checked off") }
        step("S2.5 rent A Hide Until after paying")

        // Dec 2: the 1st has gone by. Next ones placed; Unit B's rent unpaid, late.
        phone.pass(days: 1, hour: 8)
        step("S2.6 Dec 2")
        dump("Dec 2")
        let rentBs = everywhere("collect rent unit b")
        log("rent B everywhere: \(rentBs.map { "\($0.week) \(describe($0.task))" })")
        expect(task("Unit B", "collect rent")?.isPastDue == true, "rent B unpaid is late here")

        // In the week its next one went to (Dec 21), Unit B's rent picked Show Always in its calendar.
        if let nextB = rentBs.first(where: { $0.task.expiresOn == day(2100, 1, 1) }) {
            s.navigateToDate(nextB.week.adding(days: 3).date(in: s.calendar))
            let copy = task("Unit B", "collect rent", on: day(2100, 1, 1))
            log("rent B's next one, week of \(nextB.week): \(copy.map(describe) ?? "none") asks \(copy?.asksHideUntil == true)")
            setDate("Unit B", copy, day(2100, 1, 1), repeats: .monthly, hideUntil: .always)
            step("S2.7 rent B's next one: Show Always, in the week of \(nextB.week)")
            let after = everywhere("collect rent unit b").filter { $0.task.expiresOn == day(2100, 1, 1) }
            log("rent B Jan 1 after Show Always: \(after.map { "\($0.week) \(describe($0.task))" })")
            phone.viewToday()
        } else { expect(false, "no next rent B (Jan 1) anywhere") }

        // The late water bill goes to the House card (Move to…).
        phone.moveTo("water bill", from: "Bills", to: "House")
        step("S2.8 late water bill to House")

        // (d) and (a): a trash bill on the 21st, a Custom… heads-up on Dec 4, snoozed, then Hide Until moves it.
        phone.pass(days: 1, hour: 8)       // Thu Dec 3
        let trash = phone.addTyped("Trash & recycling bill", in: "Bills", date: day(2099, 12, 21), repeats: .monthly)
        kept("Trash & recycling bill", trash, "S2.9")
        phone.setCustomAlert("Trash & recycling bill", in: "Bills", time: 18 * 60, on: day(2099, 12, 4), at: 9 * 60)
        step("S2.9 trash bill, the 21st monthly, Custom… Dec 4 9 AM")
        // (e) a 1 Week Before alert and a plain date for the week the week start switches.
        let gutters = phone.addTyped("Clean gutters", in: "House", date: day(2099, 12, 19), time: 8 * 60, alert: TaskTime.weekBefore)
        kept("Clean gutters", gutters, "S2.10")
        let snow = phone.addTyped("Pay snow removal invoice", in: "House", date: day(2099, 12, 19))
        kept("Pay snow removal invoice", snow, "S2.10b")
        step("S2.10 gutters Dec 19 8 AM 1 Week Before; snow invoice Dec 19")
        // The faucet drips again: Saturday Dec 5, 9 AM, 30 min before.
        let faucet = phone.pressReturn("Fix Diaz faucet sat 9am", in: "Unit A")
        kept("Fix Diaz faucet sat 9am", faucet, "S2.11")
        if let f = faucet, let t = phone.tasks("Unit A").first(where: { $0.id == f.id }) {
            s.setTaskTime(categoryID: phone.cardID("Unit A"), taskID: t.id, time: 9 * 60, alertMinutesBefore: 30)
        }
        step("S2.11 faucet again, Sat Dec 5")

        phone.pass(days: 1, hour: 8)       // Fri Dec 4, 8 AM
        if let a = alerts("trash & recycling").first(where: { $0.id.hasPrefix("custom|") }) {
            phone.waitFor(a)
            phone.snooze(a, hour: false)
            log("trash bill custom alert snoozed to tomorrow: \(s.snoozedAlerts)")
        } else { expect(false, "no Custom… alert for the trash bill on Dec 4: \(alerts("trash"))") }
        step("S2.12 trash bill's Custom… alert snoozed (Tomorrow)")
        let movedTrash = phone.answerHideUntil("Trash & recycling bill", in: "Bills", .weekBefore)
        expect(movedTrash, "the trash bill (Dec 21) 1 Week Before moves to the week of Dec 14")
        step("S2.13 trash bill Hide Until 1 Week Before")
        dump("Dec 4 after trash move")
        log("trash reminders: \(reminders("trash").map { "\($0.day) \($0.time)" }) alerts: \(alerts("trash").map(\.id))")

        // Sat Dec 5: the faucet's alert, Mark Done while next week is on screen.
        phone.pass(days: 1, hour: 7)
        phone.view(weeksAhead: 1)
        let shown = s.selectedWeek?.startDay
        if let a = alerts("fix diaz faucet").first {
            phone.waitFor(a)
            let done = phone.markDone(a)
            expect(done, "Mark Done on the faucet's alert checks it off")
            expect(s.selectedWeek?.startDay == shown, "the screen stays on next week")
            let current = s.weeks.first { $0.startDay == s.weekStartDay(containing: phone.clock.now) }
            let f = current?.categories.first { $0.name == "Unit A" }?.tasks.first { $0.title.lowercased().hasPrefix("fix diaz") }
            expect(f?.isCompleted == true, "the faucet is checked off in this week: \(f.map(describe) ?? "none")")
        } else { expect(false, "no faucet alert on Dec 5") }
        step("S2.14 faucet Mark Done from next week")
        phone.viewToday()

        // Tue Dec 8: the tax's Custom… alert at 8 PM, Remind Me Tomorrow.
        phone.pass(days: 3, hour: 19)
        if let a = alerts("property tax").first(where: { $0.id.hasPrefix("custom|") }) {
            phone.waitFor(a)
            phone.snooze(a, hour: false)
        } else { expect(false, "no Custom… alert for the tax on Dec 8: \(alerts("property tax").map(\.id))") }
        step("S2.15 tax's Custom… alert snoozed to Dec 9")
        let taxSnooze = alerts("property tax").filter { $0.id.hasPrefix("snooze|") }
        expect(taxSnooze.contains { $0.day == day(2099, 12, 9) && local($0.moment).hour == 20 }, "the tax's snooze, Dec 9 8 PM: \(taxSnooze.map { "\($0.day) \($0.moment)" })")

        // Search for "rent".
        let results = phone.search("rent")
        log("search rent: \(results.map { "\($0.item.categoryName) \($0.item.task.title) \($0.item.weekStart?.description ?? "?") \($0.item.task.expiresOn?.description ?? "-")" })")
        step("S2.16 search rent")
        phone.pass(days: 1, hour: 9)       // Wed Dec 9
        step("S2.17 Dec 9")
        dump("Dec 9")
    }

    // MARK: Scenario 3: Phoenix and Sunday weeks, Dec 10 → Dec 19, then away until Jan 18, 2100

    func s3() {
        phone.pass(days: 1, hour: 9)       // Thu Dec 10, 9 AM
        step("S3.1 Dec 10")
        phone.fly(to: "America/Phoenix")
        step("S3.2 in Phoenix")
        s.setWeekStartsOnSunday(true)
        step("S3.3 Sunday weeks")
        dump("Phoenix, Sunday weeks")
        // (e) the 1 Week Before alert and Settings' reminder for Dec 19, across the switch.
        let gutter = alerts("clean gutters")
        expect(gutter.count == 1 && gutter.first.map { $0.day == day(2099, 12, 19) && local($0.moment).day == 12 && local($0.moment).hour == 8 } == true,
               "the gutters' 1 Week Before alert, Sat Dec 12 at 8 AM where he is: \(gutter.map { "\($0.day) \(local($0.moment))" })")
        let snowReminder = reminders("pay snow removal")
        expect(snowReminder.count == 1 && snowReminder.first?.day == day(2099, 12, 12) && snowReminder.first?.time == 7 * 60,
               "the snow invoice's Settings reminder, Dec 12 at 7 AM: \(snowReminder.map { "\($0.day) \($0.time)" })")
        // The tax paid from Phoenix on its day.
        tick("Bills", task("Bills", "property tax"))
        step("S3.4 tax paid Dec 10")
        phone.pass(days: 1, hour: 9)       // Fri Dec 11: its next one, Dec 10 2100
        step("S3.5 Dec 11")
        let taxes = everywhere("property tax")
        log("taxes: \(taxes.map { "\($0.week) \(describe($0.task))" })")
        let nextTax = taxes.first { $0.task.expiresOn == day(2100, 12, 10) }
        expect(nextTax != nil, "next year's property tax (Dec 10, 2100) placed")
        let taxReminders = reminders("property tax")
        log("tax reminders: \(taxReminders.map { "\($0.day) \($0.time)" }) tax alerts: \(alerts("property tax").map(\.id))")
        // Updated after fix 2 (2026-12-10): its Custom… alert moves with the date, two days
        // before Dec 10, 2100, so it has its own alert, and Settings' reminder makes way for it.
        expect(taxReminders.contains { $0.day == day(2100, 12, 3) } || nextTax?.task.alertAt?.day == day(2100, 12, 8),
               "next year's tax (Dec 10, 2100) should get a reminder (Settings' 1 week before, or its own alert): reminders \(taxReminders.map(\.day)), its Custom… alert \(nextTax.map { $0.task.alertAt.map { "\($0.day)" } ?? "-" } ?? "-")")
        phone.pass(days: 1, hour: 7)       // Sat Dec 12, 7 AM Phoenix
        if let a = alerts("clean gutters").first { phone.waitFor(a) }
        step("S3.6 Dec 12, the gutters' alert")
        phone.pass(days: 2, hour: 10)      // Mon Dec 14
        phone.fly(to: "America/New_York")
        step("S3.7 home, Dec 14")
        dump("home Dec 14")
        let smoke = phone.pressReturn("Replace smoke detector unit B sat 10am", in: "Unit B")
        kept("Replace smoke detector unit B sat 10am", smoke, "S3.8")
        if let sm = smoke, let t = phone.tasks("Unit B").first(where: { $0.id == sm.id }) {
            s.setTaskTime(categoryID: phone.cardID("Unit B"), taskID: t.id, time: 10 * 60, alertMinutesBefore: 0)
        }
        step("S3.8 smoke detector Sat Dec 19, 10 AM")
        phone.pass(days: 5, hour: 9)       // Sat Dec 19
        step("S3.9 Dec 19")
        if let a = alerts("replace smoke detector").first(where: { !$0.id.hasPrefix("snooze") }) {
            phone.waitFor(a)
            phone.snooze(a, hour: true)
            step("S3.10 smoke detector: in 1 Hour")
            if let b = alerts("replace smoke detector").first(where: { $0.id.hasPrefix("snooze") }) {
                phone.waitFor(b)
                phone.snooze(b, hour: false)
            } else { expect(false, "the 1-hour snooze didn't come") }
            step("S3.11 smoke detector: Tomorrow")
            log("snoozes: \(s.snoozedAlerts)")
        } else { expect(false, "no smoke detector alert on Dec 19") }
        dump("leaving Dec 19")

        // Away at his sister's until Jan 18: one long gap across the year end.
        let rollUp = phone.pass(days: 30, hour: 9)   // Mon Jan 18, 2100
        step("S3.12 back Jan 18")
        dump("back Jan 18")
        log("Last Week covers \(s.rollUpWeeks().map(\.startDay)); opened: \(rollUp != nil); carried \(rollUp?.carriedOver.map(\.task.title) ?? []) left \(rollUp?.leftBehind.map(\.task.title) ?? []) done \(rollUp?.done.map(\.task.title) ?? [])")
        // The bills: January's late ones, February's next ones by their Hide Until.
        for (card, name) in [("Bills", "mortgage"), ("Unit A", "collect rent"), ("Unit B", "collect rent")] {
            let all = everywhere(name).filter { $0.card == card && $0.week >= s.weekStartDay(containing: phone.clock.now).adding(days: -7) }
            log("\(card) \(name): \(all.map { "\($0.week) \(describe($0.task))" })")
            expect(phone.tasks(card).contains { $0.title.lowercased().hasPrefix(name) && $0.expiresOn == day(2100, 1, 1) && $0.isPastDue == true },
                   "\(card)'s \(name) of Jan 1, unpaid, is late in this week")
            let feb = everywhere(name).filter { $0.card == card && $0.task.expiresOn == day(2100, 2, 1) }
            expect(feb.count == 1, "\(card)'s \(name) of Feb 1 placed once: \(feb.map(\.week))")
        }
        let waters = everywhere("water bill")
        log("water bills: \(waters.map { "\($0.week) \($0.card) \(describe($0.task))" })")
        expect(!phone.tasks("Bills").contains { $0.title.lowercased().hasPrefix("water bill") && $0.expiresOn == day(2099, 12, 25) },
               "December's water bill (Dec 25), missed, gave way to January's (not a bill since 2026-12-13)")
        expect(phone.tasks("Bills").contains { $0.title.lowercased().hasPrefix("water bill") && $0.expiresOn == day(2100, 1, 29) && $0.dateRepeat == .monthlyWeekday },
               "January's water bill (Jan 29, the last Friday) is here, a week before")
        expect(!phone.tasks("House").contains { $0.title.lowercased().hasPrefix("water bill") && $0.expiresOn == day(2099, 11, 27) },
               "November's water bill, moved to House, gave way to its next one too (not a bill since 2026-12-13)")
        expect(phone.tasks("Bills").contains { $0.title.lowercased().hasPrefix("renew landlord") && $0.expiresOn == day(2100, 2, 1) },
               "the insurance (Feb 1) is here, shown since a month before")
        expect(s.snoozedAlerts.allSatisfy { s.moment(of: $0) > phone.clock.now } || alerts("replace smoke").filter { $0.id.hasPrefix("snooze") }.isEmpty,
               "no snooze from December comes now")
    }

    // MARK: Scenario 4: through March, Jan 19 → Mar 20, 2100

    func s4() {
        phone.pass(days: 1, hour: 8)       // Tue Jan 19
        step("S4.1 Jan 19")
        // The late January bills paid.
        tick("Bills", task("Bills", "mortgage", on: day(2100, 1, 1)))
        tick("Unit A", task("Unit A", "collect rent", on: day(2100, 1, 1)))
        tick("Unit B", task("Unit B", "collect rent", on: day(2100, 1, 1)))
        // December's and November's water bills gave way to January's (Every Month on a weekday
        // isn't a bill, 2026-12-13): nothing of theirs to tick.
        step("S4.2 late bills paid")

        // (f) The water bill: from the last Friday (Jan 29, a fifth Friday) to the 4th (Jan 22).
        let water = task("Bills", "water bill", on: day(2100, 1, 29))
        log("water bill before: \(water.map(describe) ?? "none")")
        setDate("Bills", water, day(2100, 1, 22), repeats: .monthlyWeekday, repeatWeek: 4)
        step("S4.3 water bill to the 4th Friday")
        if let w = water.flatMap({ w in phone.tasks("Bills").first { $0.id == w.id } }) {
            expect(w.expiresOn == day(2100, 1, 22) && w.dateRepeatWeek == 4, "water bill Jan 22, the 4th Friday: \(describe(w))")
            expect(w.nextRepeatDate(after: day(2100, 1, 22)) == day(2100, 2, 26), "after Jan 22 the 4th Friday is Feb 26: \(w.nextRepeatDate(after: day(2100, 1, 22))?.description ?? "-")")
        }

        // The insurance: Every Year → Every Month with 1 Week Before in the same Set, then back.
        let insurance = task("Bills", "renew landlord")
        log("insurance before: \(insurance.map(describe) ?? "none")")
        setDate("Bills", insurance, day(2100, 2, 1), repeats: .monthly, hideUntil: .weekBefore)
        step("S4.4 insurance Every Month, 1 Week Before")
        let insAfter = everywhere("renew landlord").filter { $0.task.expiresOn == day(2100, 2, 1) }
        log("insurance after Every Month: \(insAfter.map { "\($0.week) \(describe($0.task))" })")
        if let there = insAfter.last, there.week != s.selectedWeek?.startDay {
            s.navigateToDate(there.week.adding(days: 3).date(in: s.calendar))
        }
        setDate("Bills", task("Bills", "renew landlord", on: day(2100, 2, 1)), day(2100, 2, 1), repeats: .yearly, hideUntil: .monthBefore)
        step("S4.5 insurance back to Every Year, 1 Month Before")
        phone.viewToday()
        let insBack = everywhere("renew landlord").filter { $0.task.expiresOn == day(2100, 2, 1) }
        log("insurance after Every Year again: \(insBack.map { "\($0.week) \(describe($0.task))" })")
        expect(task("Bills", "renew landlord") != nil,
               "the insurance, Every Year again with 1 Month Before (Jan 1), should be on this week's list: it's in \(insBack.map(\.week))")

        // Remove Date on the 1099s.
        setDate("House", task("House", "file 1099s"), nil)
        step("S4.6 1099s Remove Date")
        expect(task("House", "file 1099s").map { $0.expiresOn == nil && $0.dayOfWeek == nil } == true, "1099s without a date or a day")
        expect(reminders("file 1099s").isEmpty, "no reminder for the 1099s without a date")

        // Thu Jan 21: a tenant's repair set for Tuesday, gone by: next week; the screen stays; Show; Undo.
        phone.pass(days: 2, hour: 17)
        let start = s.selectedWeek?.startDay
        let sink = phone.addTyped("Fix Garcia sink", in: "Unit B", day: 3)
        if let sink, let name = Optional("Unit B") {
            s.addedElsewhere = .init(taskID: sink.id, categoryName: name, weekStart: sink.weekStart, text: "Fix Garcia sink",
                                     message: "Added Fix Garcia sink", isSmartAdd: false, detail: "Tuesday had already gone by this week.")
        }
        expect(s.selectedWeek?.startDay == start, "the screen stays on this week")
        expect(sink.map { $0.weekStart == start?.adding(days: 7) } == true, "the sink went to next week")
        step("S4.7 sink for Tuesday, gone by")
        phone.showAddedElsewhere()
        step("S4.8 Show")
        if let sink { s.removeAddedTask(sink.id, inWeekStarting: sink.weekStart) }
        step("S4.9 Undo")
        expect(everywhere("fix garcia").isEmpty, "the sink is gone after Undo")
        phone.viewToday()

        // Fri Jan 22: water bill paid on its 4th Friday.
        phone.pass(days: 1, hour: 18)
        tick("Bills", task("Bills", "water bill", on: day(2100, 1, 22)))
        step("S4.10 water bill paid Jan 22")
        phone.pass(days: 1, hour: 9)       // Sat Jan 23
        step("S4.11 Jan 23")
        let feb = everywhere("water bill").filter { $0.task.expiresOn.map { $0 > day(2100, 1, 22) } == true }
        log("water bill next: \(feb.map { "\($0.week) \(describe($0.task))" })")
        expect(feb.count == 1 && feb.first?.task.expiresOn == day(2100, 2, 26) && feb.first?.task.dateRepeatWeek == 4,
               "February's water bill, Feb 26 (the 4th Friday), once")

        // February: pay on the 1st.
        phone.pass(days: 9, hour: 18)      // Mon Feb 1
        step("S4.12 Feb 1")
        dump("Feb 1")
        tick("Bills", task("Bills", "mortgage", on: day(2100, 2, 1)))
        tick("Unit A", task("Unit A", "collect rent", on: day(2100, 2, 1)))
        tick("Unit B", task("Unit B", "collect rent", on: day(2100, 2, 1)))
        tick("Bills", task("Bills", "renew landlord", on: day(2100, 2, 1)))
        step("S4.13 Feb 1 paid")
        phone.pass(days: 1, hour: 9)       // Feb 2
        step("S4.14 Feb 2")
        phone.pass(days: 24, hour: 18)     // Fri Feb 26
        tick("Bills", task("Bills", "water bill", on: day(2100, 2, 26)))
        step("S4.15 Feb 26 water bill")

        // Mar 3: a 1 Week Before alert across the clock change (Mar 14), and a reminder on its day.
        phone.pass(days: 5, hour: 9)       // Wed Mar 3
        let inspection = phone.addTyped("Smoke detector inspection", in: "Unit A", date: day(2100, 3, 16), time: 9 * 60, alert: TaskTime.weekBefore)
        kept("Smoke detector inspection", inspection, "S4.16")
        let lease = phone.addTyped("Unit B lease renewal", in: "Unit B", date: day(2100, 3, 21))
        kept("Unit B lease renewal", lease, "S4.16b")
        step("S4.16 inspection Mar 16 9 AM 1 Week Before; lease Mar 21")
        tick("Bills", task("Bills", "mortgage", on: day(2100, 3, 1)))
        tick("Unit A", task("Unit A", "collect rent", on: day(2100, 3, 1)))
        tick("Unit B", task("Unit B", "collect rent", on: day(2100, 3, 1)))
        step("S4.17 March paid late on the 3rd")
        phone.pass(days: 6, hour: 8)       // Tue Mar 9, 8 AM
        let insp = alerts("smoke detector inspection")
        expect(insp.contains { local($0.moment).day == 9 && local($0.moment).hour == 9 }, "the inspection's alert Mar 9 at 9 AM: \(insp.map { local($0.moment) })")
        step("S4.18 Mar 9")
        let leaseReminder = reminders("unit b lease")
        expect(leaseReminder.contains { $0.day == day(2100, 3, 14) && $0.time == 7 * 60 }, "the lease's reminder on Mar 14 (the clock change) at 7 AM: \(leaseReminder.map { "\($0.day) \($0.time)" })")
        phone.pass(days: 5, hour: 6)       // Sun Mar 14, 6 AM EDT
        step("S4.19 Mar 14, the clock change")
        phone.pass(days: 6, hour: 12)      // Sat Mar 20
        step("S4.20 Mar 20")
        dump("Mar 20")
        phone.relaunch()
        step("S4.21 relaunch")
    }
}

@MainActor
struct PersonaDesmondTests {
    @Test("Desmond's scenario 1: sets up the building, Thanksgiving goes by")
    func scenario1() {
        let life = DesmondLife()
        life.live = true
        life.s1()
        life.phone.checkAllSurvivesRelaunch("S1, end")
    }

    @Test("Desmond's scenario 2: pays early, late and not at all")
    func scenario2() {
        let life = DesmondLife()
        life.s1()
        life.live = true
        life.s2()
        life.phone.checkAllSurvivesRelaunch("S2, end")
    }

    @Test("Desmond's scenario 3: Phoenix, Sunday weeks, then away until Jan 18")
    func scenario3() {
        let life = DesmondLife()
        life.s1(); life.s2()
        life.live = true
        life.s3()
        life.phone.checkAllSurvivesRelaunch("S3, end")
    }

    @Test("Desmond's scenario 4: through March, calendar changes, a day gone by, the clock change")
    func scenario4() {
        let life = DesmondLife()
        life.s1(); life.s2(); life.s3()
        life.live = true
        life.s4()
        life.phone.checkAllSurvivesRelaunch("S4, end")
    }

    // MARK: Desmond's lines, every way he types them

    nonisolated static let lines: [(text: String, card: String)] = [
        ("mortgage first week of the month", "Bills"),
        ("collect rent unit A first week of every month", "Unit A"),
        ("water bill last friday of the month", "Bills"),
        ("property tax due dec 10 every year", "Bills"),
        ("renew landlord insurance annually feb 1", "Bills"),
        ("Fix Diaz faucet sat 9am", "Unit A"),
        ("Mortgage 1st week monthly", "Bills"),
        ("Collect Rent Unit B - first week of each month", "Unit B"),
        ("Water bill every last Fri", "Bills"),
        ("prop tax by dec 10 yearly", "Bills"),
        ("Fix Diaz faucet Sat 9 AM", "Unit A"),
        ("fix diaz faucet saturday at 9", "Unit A"),
        ("MORTGAGE FIRST WEEK OF THE MONTH", "Bills"),
        ("water bill, last fri of the month", "Bills"),
    ]

    /// The model's answer shapes (`AppleIntelligenceTaskParser.parse(_:model:)`).
    nonisolated static let shapes: [(name: String, model: ((String) -> ParsedTask)?)] = [
        ("rules", nil),
        ("plain", { ParsedTask(title: $0) }),
        ("goal", { w in
            var p = ParsedTask(title: w)
            if let r = w.range(of: #"\d+"#, options: .regularExpression) {
                p.type = .goal; p.goalTarget = Double(w[r]); p.title = w.replacingCharacters(in: r, with: "").trimmingCharacters(in: .whitespaces)
            }
            return p
        }),
        ("amount out", { w in
            var p = ParsedTask(title: w)
            if let r = w.range(of: #"\d+\w*"#, options: .regularExpression) { p.title = w.replacingCharacters(in: r, with: "").trimmingCharacters(in: .whitespaces) }
            return p
        }),
        ("list", { w in
            let parts = w.split(separator: " ").map(String.init)
            var p = ParsedTask(title: parts.prefix(max(1, parts.count / 2)).joined(separator: " "), type: .list)
            p.items = parts.count > 1 ? [parts.dropFirst(max(1, parts.count / 2)).joined(separator: " ")] : []
            return p
        }),
        ("repeating", { ParsedTask(title: $0, mode: .repeating) }),
        ("typo-fixed", { w in ParsedTask(title: w.prefix(1).uppercased() + w.dropFirst().replacingOccurrences(of: "Diaz", with: "Dias")) }),
    ]

    @Test("Desmond's lines, every way he types them (Return, ✨ and the model's shapes)")
    func linesEveryWay() {
        for line in Self.lines {
            for way in ["return"] + Self.shapes.map(\.name) {
                let phone = LogicPhone(clock: TestClock(2099, 11, 18))
                for name in ["Bills", "Unit A", "Unit B", "House"] where !phone.hasCard(name) {
                    phone.store.addCategory(name: name, symbol: "house")
                }
                let placed = way == "return"
                    ? phone.pressReturn(line.text, in: line.card)
                    : phone.smartAdd(line.text, in: line.card, model: Self.shapes.first { $0.name == way }!.model)
                phone.checkKept(typed: line.text, placed, "“\(line.text)” by \(way)")
                guard let placed,
                      var t = phone.store.weeks.first(where: { $0.startDay == placed.weekStart })?.categories.flatMap(\.tasks).first(where: { $0.id == placed.id })
                else { continue }
                if t.offeredDate != nil {
                    phone.store.navigateToDate(placed.weekStart.adding(days: 3).date(in: phone.store.calendar))
                    phone.store.setOfferedDate(categoryID: phone.cardID(line.card), taskID: t.id)
                    if let now = phone.store.weeks.flatMap(\.categories).flatMap(\.tasks).first(where: { $0.id == t.id }) { t = now }
                }
                print("DESMOND LINE “\(line.text)” \(way): “\(t.title)” \(t.taskType) \(t.mode) date \(t.expiresOn?.description ?? "-") rep \(t.dateRepeat.map { "\($0)" } ?? "-")/\(t.dateRepeatWeek.map(String.init) ?? "-") day \(t.dayOfWeek.map(String.init) ?? "-") time \(t.timeOfDay.map(String.init) ?? "-") asks \(t.asksHideUntil == true) goal \(t.goalTarget.map { "\($0)" } ?? "-") items \(t.subtasks.map(\.title)) week \(placed.weekStart)")
                let lower = line.text.lowercased()
                // What every way should still read from the words (the date is read apart from the model).
                if lower.contains("mortgage") {
                    #expect(t.expiresOn == DayKey(year: 2099, month: 12, day: 1) && t.dateRepeat == .monthly, "“\(line.text)” by \(way): the mortgage is due Dec 1, every month, got \(t.expiresOn?.description ?? "-") \(t.dateRepeat.map { "\($0)" } ?? "-")")
                    #expect(t.taskType != .goal, "“\(line.text)” by \(way): a bill is never a goal")
                } else if lower.contains("rent") {
                    #expect(t.expiresOn == DayKey(year: 2099, month: 12, day: 1) && t.dateRepeat == .monthly, "“\(line.text)” by \(way): rent due Dec 1 every month, got \(t.expiresOn?.description ?? "-") \(t.dateRepeat.map { "\($0)" } ?? "-")")
                } else if lower.contains("water") {
                    #expect(t.expiresOn == DayKey(year: 2099, month: 11, day: 27) && t.dateRepeat == .monthlyWeekday && t.dateRepeatWeek == -1,
                            "“\(line.text)” by \(way): the last Friday, Nov 27, got \(t.expiresOn?.description ?? "-") \(t.dateRepeat.map { "\($0)" } ?? "-")/\(t.dateRepeatWeek.map(String.init) ?? "-")")
                } else if lower.contains("tax") {
                    #expect(t.expiresOn == DayKey(year: 2099, month: 12, day: 10) && t.dateRepeat == .yearly, "“\(line.text)” by \(way): Dec 10 every year, got \(t.expiresOn?.description ?? "-") \(t.dateRepeat.map { "\($0)" } ?? "-")")
                    #expect(t.taskType != .goal, "“\(line.text)” by \(way): a goal of \(t.goalTarget ?? 0)")
                } else if lower.contains("insurance") {
                    #expect(t.expiresOn == DayKey(year: 2100, month: 2, day: 1) && t.dateRepeat == .yearly, "“\(line.text)” by \(way): Feb 1 every year, got \(t.expiresOn?.description ?? "-") \(t.dateRepeat.map { "\($0)" } ?? "-")")
                    #expect(t.taskType != .goal, "“\(line.text)” by \(way): a goal of \(t.goalTarget ?? 0)")
                } else if lower.contains("faucet") {
                    #expect(t.dayOfWeek == 7 && t.timeOfDay == 9 * 60, "“\(line.text)” by \(way): Saturday 9 AM, got day \(t.dayOfWeek.map(String.init) ?? "-") time \(t.timeOfDay.map(String.init) ?? "-")")
                    #expect(t.taskType != .goal, "“\(line.text)” by \(way): a goal of \(t.goalTarget ?? 0)")
                }
            }
        }
    }
}

// MARK: - Repros

@MainActor
struct PersonaDesmondRepros {
    private func phone(_ y: Int, _ m: Int, _ d: Int, cards: [String] = ["Bills"]) -> LogicPhone {
        let phone = LogicPhone(clock: TestClock(y, m, d))
        for name in cards where !phone.hasCard(name) { phone.store.addCategory(name: name, symbol: "house") }
        phone.store.setExpiryReminder(daysBefore: 7, time: 7 * 60)
        return phone
    }
    private func everywhere(_ phone: LogicPhone, _ prefix: String) -> [(week: DayKey, task: ChecklistTask)] {
        phone.store.weeks.sorted { $0.startDay < $1.startDay }.flatMap { w in
            w.categories.flatMap(\.tasks).filter { $0.title.lowercased().hasPrefix(prefix) }.map { (w.startDay, $0) }
        }
    }

    @Test("Repro: a Custom… alert gone by leaves next year's property tax with no reminder at all")
    func customAlertCopiedToNextYear() {
        let phone = phone(2099, 11, 18)
        phone.addTyped("property tax", in: "Bills", date: DayKey(year: 2099, month: 12, day: 10), repeats: .yearly)
        phone.setCustomAlert("property tax", in: "Bills", time: 17 * 60, on: DayKey(year: 2099, month: 12, day: 8), at: 20 * 60)
        phone.pass(days: 23)  // Fri Dec 11: the tax's date has gone by; next year's is placed
        let next = everywhere(phone, "property tax").first { $0.task.expiresOn == DayKey(year: 2100, month: 12, day: 10) }
        #expect(next != nil, "next year's tax is placed")
        let custom = next?.task.alertAt.map { "\($0.day)" } ?? "none"
        // Updated after fix 2 (2026-12-10): the Custom… alert moves with the date.
        #expect(next?.task.alertAt?.day == DayKey(year: 2100, month: 12, day: 8)
                || phone.store.expiryReminders.contains { $0.title.hasPrefix("property tax") && $0.day == DayKey(year: 2100, month: 12, day: 3) },
                "Dec 10, 2100's tax gets no Settings reminder: its own Custom… alert is still \(custom), a year gone by, and counts as its own alert")
    }

    @Test("Repro: a Custom… alert gone by, then Hide Until moves the bill: nothing reminds him before its date")
    func customAlertGoneThenMoved() {
        let phone = phone(2099, 12, 3)
        phone.addTyped("Trash bill", in: "Bills", date: DayKey(year: 2099, month: 12, day: 21), repeats: .monthly)
        phone.setCustomAlert("Trash bill", in: "Bills", time: 18 * 60, on: DayKey(year: 2099, month: 12, day: 4), at: 9 * 60)
        phone.pass(days: 1, hour: 10)  // Dec 4, 10 AM: the heads-up came
        phone.answerHideUntil("Trash bill", in: "Bills", .weekBefore)  // moves to the week of Dec 14
        #expect(!phone.store.expiryReminders.filter { $0.title.hasPrefix("Trash bill") }.isEmpty
                || !phone.store.timeAlerts.filter { $0.title.hasPrefix("Trash bill") }.isEmpty,
                "no Settings reminder (Dec 14) and no alert left for the Dec 21 bill")
    }

    @Test("An unanswered Hide Until question isn't carried: copies don't ask (JB, 2026-12-14, pick b: the pop-up is answered first)")
    func hideUntilQuestionGoneNextWeek() {
        let phone = phone(2099, 11, 18, cards: ["Unit A"])
        phone.smartAdd("collect rent unit A first week of every month", in: "Unit A")
        #expect(phone.find("collect rent", in: "Unit A")?.asksHideUntil == true)
        phone.pass(days: 5)  // Mon Nov 23: carried over, unanswered, its date still ahead
        let t = phone.find("collect rent", in: "Unit A")
        #expect(t?.asksHideUntil != true, "this week's rent, a carried copy, doesn't ask")
    }

    @Test("Repro: a later week saved before an own alert was set: Settings still reminds of next month's water bill")
    func staleSavedWeekReminder() {
        let phone = phone(2099, 11, 18, cards: ["Bills", "House"])
        phone.smartAdd("water bill last friday of the month", in: "Bills")  // Nov 27, every last Friday
        phone.view(weeksAhead: 1)
        phone.pressReturn("Paint Unit B hallway", in: "House")  // next week saved ahead
        phone.viewToday()
        phone.setTime("water bill", in: "Bills", 18 * 60, alert: TaskTime.dayBefore)
        let reminders = phone.store.expiryReminders.filter { $0.title.lowercased().hasPrefix("water bill") }
        #expect(reminders.isEmpty, "the water bill has its own 1 Day Before alert, yet Settings reminds on \(reminders.map(\.day)) (next month's, from next week's copy as saved, without the alert)")
    }

    @Test("Repro: the 4th Friday picked in the calendar: next week's saved copy keeps the old date with the new place")
    func placeChangeLeavesSavedCopy() {
        let phone = phone(2100, 1, 19, cards: ["Bills", "House"])
        phone.addTyped("water bill", in: "Bills", date: DayKey(year: 2100, month: 1, day: 29), repeats: .monthlyWeekday, repeatWeek: -1)
        phone.view(weeksAhead: 1)
        phone.pressReturn("Paint Unit B hallway", in: "House")  // next week (Jan 25) saved, with the water bill's copy
        phone.viewToday()
        phone.setDate("water bill", in: "Bills", DayKey(year: 2100, month: 1, day: 22), repeats: .monthlyWeekday, repeatWeek: 4)
        let copies = everywhere(phone, "water bill")
        for c in copies where c.task.dateRepeat == .monthlyWeekday {
            if let date = c.task.expiresOn, let place = c.task.dateRepeatWeek {
                #expect(place == -1 ? date.day + 7 > 31 : (date.day - 1) / 7 + 1 == place,
                        "week of \(c.week): dated \(date) but repeats on the #\(place) Friday")
            }
        }
        phone.pass(days: 3, hour: 18)  // Fri Jan 22, paid
        phone.tick("water bill", in: "Bills")
        phone.pass(days: 1, hour: 9)   // Sat Jan 23: February's comes
        let feb = everywhere(phone, "water bill").filter { $0.task.expiresOn.map { $0 > DayKey(year: 2100, month: 1, day: 22) } == true }
        #expect(feb.map(\.task.expiresOn) == [DayKey(year: 2100, month: 2, day: 26)],
                "February's water bill (the 4th Friday, Feb 26) once: \(feb.map { "\($0.week) \($0.task.expiresOn?.description ?? "-") #\($0.task.dateRepeatWeek ?? 0)" })")
        phone.pass(days: 28, hour: 9)  // Sat Feb 20: the week of Feb 22 shows it, a week before Feb 26
        phone.view(weeksAhead: 1)
        let later = everywhere(phone, "water bill").filter { $0.task.expiresOn.map { $0 > DayKey(year: 2100, month: 1, day: 29) } == true }
        print("DESMOND REPRO water bill on Feb 20: \(everywhere(phone, "water bill").map { "\($0.week) \($0.task.expiresOn?.description ?? "-") rep \($0.task.dateRepeat.map { "\($0)" } ?? "-") ✓\($0.task.isCompleted)" })")
        #expect(!later.isEmpty, "Feb 20: no water bill after January at all: the line stopped repeating")
    }

    @Test("Repro: Every Month with 1 Week Before moves the insurance ahead; back to Every Year, 1 Month Before, it stays hidden")
    func repeatKindBackLeavesItHidden() {
        let phone = phone(2100, 1, 19)
        phone.addTyped("renew landlord insurance", in: "Bills", date: DayKey(year: 2100, month: 2, day: 1), repeats: .yearly)
        phone.answerHideUntil("renew landlord insurance", in: "Bills", .monthBefore)  // Jan 1: stays, shown now
        #expect(phone.find("renew landlord", in: "Bills") != nil)
        phone.setDate("renew landlord insurance", in: "Bills", DayKey(year: 2100, month: 2, day: 1), repeats: .monthly, hideUntil: .weekBefore)
        #expect(phone.find("renew landlord", in: "Bills") == nil, "Every Month, 1 Week Before: it moved to the week of Jan 25")
        phone.view(weeksAhead: 1)
        phone.setDate("renew landlord insurance", in: "Bills", DayKey(year: 2100, month: 2, day: 1), repeats: .yearly, hideUntil: .monthBefore)
        phone.viewToday()
        #expect(phone.find("renew landlord", in: "Bills") != nil,
                "back to Every Year, 1 Month Before (Jan 1), it stays in next week, hidden from this week's list until Jan 25")
    }

    @Test("Repro: the week's title shows the year by the real clock, not the store's")
    func titleReadsRealClock() {
        let phone = phone(2099, 11, 18)
        let shown = phone.week.displayTitle
        let byStore = phone.week.displayTitle(now: phone.clock.now)
        #expect(shown == byStore, "this week's title “\(shown)” (ContentView's `displayTitle`, Date()) vs “\(byStore)” by the store's clock; search says \(phone.store.weekPhrase(phone.week.startDay))")
    }
}
