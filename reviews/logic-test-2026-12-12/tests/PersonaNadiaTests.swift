//
//  PersonaNadiaTests.swift
//  TasquelTests
//
//  /logic-test, 2026-12-07, on Tasquel 1.3 (release-1.3 at f52ac0e plus uncommitted work).
//  Nadia's weeks through the store. The harness is shared and not to be changed:
//  LogicTestHarness.swift (LogicPhone: the phone, pass(days:), comeBack(), fly(to:), relaunch(),
//  pressReturn, addTyped, smartAdd(model:), check) and LogicTest13Harness.swift (1.3's controls,
//  check13, checkAll, checkAllSurvivesRelaunch, checkKept). Your own helpers go in this file,
//  inside `private extension LogicPhone` or `NadiaLife`, so another tester's file can run beside it.
//

import Testing
import Foundation
@testable import Tasquel

/// Nadia's life as one timeline: each scenario replays the ones before it (checks off, so a
/// failure is reported once, by the scenario it belongs to) and then lives its own steps with
/// checks on. Day one: noon, Mon Oct 26, 2099, New York.
@MainActor
final class NadiaLife {
    let phone = LogicPhone(clock: TestClock(2099, 10, 26))
    var live = false
    var s: ChecklistStore { phone.store }

    /// After every step: every invariant (only while this scenario is the live one).
    func step(_ name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live {
            phone.checkAll(name, sourceLocation: sourceLocation)
            nadiaChecks(name, sourceLocation: sourceLocation)
        }
    }
    func expect(_ ok: Bool, _ message: @autoclosure () -> String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { #expect(ok, "\(message())", sourceLocation: sourceLocation) }
    }
    func log(_ text: String) { if live { print("NADIA \(phone.today): \(text)") } }

    /// Nadia's own checks, on top of `checkAll`: (N1) every alert's moment reads as its time
    /// on the phone's clock, in the phone's zone (DST, flights); (N2) a task alerts at most
    /// once at any one moment, and a snooze never lands within the hour of that task's own
    /// alert that day (the spec: "not where it alerts at that moment anyway").
    func nadiaChecks(_ name: String, sourceLocation: SourceLocation) {
        let alerts = s.timeAlerts
        for a in alerts where !a.id.hasPrefix("snooze|") {
            let parts = s.calendar.dateComponents([.hour, .minute], from: a.moment)
            let shown = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            #expect(DayKey(a.moment, in: s.calendar) == a.day || shown > 23 * 60,
                    "\(name): the alert for “\(a.title)” on \(a.day) falls on \(DayKey(a.moment, in: s.calendar))", sourceLocation: sourceLocation)
        }
        for a in alerts where a.id.hasPrefix("snooze|") {
            let twin = alerts.first { !$0.id.hasPrefix("snooze|") && $0.line == a.line && $0.day == a.day
                && abs($0.moment.timeIntervalSince(a.moment)) < 6 * 3600 }
            #expect(twin == nil, "\(name): “\(a.title)” alerts twice on \(a.day): snoozed at \(a.moment), and its own alert at \(twin?.moment.description ?? "")",
                    sourceLocation: sourceLocation)
        }
    }

    /// The viewed week, card by card, for the log.
    func dump(_ label: String) {
        guard live else { return }
        var out = "NADIA \(phone.today) [\(label)] week of \(phone.week.startDay)\(s.isCurrentWeek(phone.week) ? " (this week)" : "")\n"
        for card in phone.week.categories where !card.tasks.isEmpty {
            out += "  \(card.name)\(card.isThisWeekOnly ? " (just this week)" : ""):\n"
            for t in card.tasks {
                var bits: [String] = [String(describing: t.mode), String(describing: t.taskType)]
                if let d = t.expiresOn { bits.append("date \(d)") }
                if let r = t.dateRepeat { bits.append("repeats \(r)") }
                if let d = t.dayOfWeek { bits.append("day \(d)") }
                if let m = t.timeOfDay { bits.append("time \(m / 60):\(String(format: "%02d", m % 60)) alert \(t.alertMinutesBefore.map(String.init) ?? "none")") }
                if t.taskType == .goal { bits.append("goal \(t.goalProgress ?? 0)/\(t.goalTarget ?? 0) \(t.goalPeriod.map { "\($0)" } ?? "week") days \(t.goalDays ?? 7) weekdays \(t.goalWeekdays ?? [])") }
                if t.isPinned { bits.append("pinned") }
                if t.isCompleted { bits.append("DONE") }
                if t.isPastDue == true { bits.append("PAST DUE") }
                if t.taskType == .list { bits.append(t.isListFolded ? "folded" : "open") }
                if let o = t.offeredDate { bits.append("offered \(o.day)") }
                if let l = t.link { bits.append("link \(l.host() ?? "")") }
                if t.skipsCancelLink { bits.append("skips cancel link") }
                if t.carriedFrom != nil { bits.append("carried") }
                if t.repeatsFrom != nil { bits.append("repeats from") }
                if t.isUserEdited { bits.append("edited") }
                out += "    “\(t.title)” \(bits.joined(separator: ", "))\n"
                for item in t.subtasks { out += "       - \(item.isCompleted ? "[x]" : "[ ]") \(item.title)\(item.checkNumber.map { " #\($0)" } ?? "")\n" }
            }
        }
        print(out)
    }
    func dumpAlerts(_ label: String = "") {
        guard live else { return }
        let f = DateFormatter()
        f.timeZone = s.calendar.timeZone
        f.dateFormat = "EEE MMM d HH:mm zzz"
        print("NADIA \(phone.today) alerts \(label): " + s.timeAlerts.map { "\($0.day) \(f.string(from: $0.moment)) \($0.title)\($0.id.hasPrefix("snooze|") ? " (snoozed)" : "")" }.joined(separator: "; "))
    }
    func dumpReminders(_ label: String = "") {
        guard live else { return }
        print("NADIA \(phone.today) reminders \(label): " + s.expiryReminders.map { "\($0.day) \($0.time / 60):\(String(format: "%02d", $0.time % 60)) \($0.title)" }.joined(separator: "; "))
    }

    // MARK: Helpers

    func saved(_ start: DayKey) -> Week? { s.weeks.first { $0.startDay == start } }
    func found(_ prefix: String, inWeek start: DayKey) -> (card: String, task: ChecklistTask)? {
        guard let week = saved(start) else { return nil }
        for card in week.categories {
            if let t = card.tasks.first(where: { $0.title.lowercased().hasPrefix(prefix.lowercased()) }) { return (card.name, t) }
        }
        return nil
    }
    func alerts(_ prefix: String) -> [TimeAlert] { s.timeAlerts.filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) } }
    var thisWeek: DayKey { s.weekStartDay(containing: phone.clock.now) }
    func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }
    func hourMinute(_ date: Date, _ cal: Calendar? = nil) -> Int {
        let parts = (cal ?? s.calendar).dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }
    /// A goal as the goal editor saves it (Target, then Per: Day, Days or Pick Days).
    func makeDayGoal(_ prefix: String, in card: String, target: Double, weekdays: [Int]? = nil) {
        guard let t = phone.find(prefix, in: card) else { Issue.record("no \(prefix)"); return }
        s.setGoalTarget(categoryID: phone.cardID(card), taskID: t.id, target: target)
        s.setGoalStep(categoryID: phone.cardID(card), taskID: t.id, step: 1, days: weekdays?.count, period: .day, weekdays: weekdays)
    }

    // MARK: S1. Dad's pills across the clock change (Oct 26 → Nov 8)

    var nextWeekS1: DayKey = DayKey(year: 2099, month: 11, day: 2)

    func s1() {
        let p = phone
        s.addCategory(name: "Dad", symbol: "pills")
        step("S1, step 1: a Dad card")
        // (a) A repeating checkbox with a time and no day: "every day until it's done".
        p.addTyped("Morning pills", in: "Dad", mode: .repeating, time: 8 * 60, alert: 0)
        // (b) A Day goal of 2 a day with a time; and one on planned days (Mon, Wed, Fri).
        p.addTyped("Evening pills", in: "Dad", type: .goal, mode: .repeating, time: 20 * 60, alert: 0)
        makeDayGoal("Evening pills", in: "Dad", target: 2)
        p.addTyped("Eye drops", in: "Dad", type: .goal, mode: .repeating, time: 10 * 60, alert: 0)
        makeDayGoal("Eye drops", in: "Dad", target: 2, weekdays: [2, 4, 6])
        // (c) Tasks with days.
        p.addTyped("Insulin pen change", in: "Dad", mode: .repeating, day: 4, time: 8 * 60, alert: 15)
        p.addTyped("B12 shot", in: "Dad", mode: .repeating, day: 5, time: 8 * 60, alert: 0)
        // Sunday 1:30 AM: the hour that comes twice on Nov 1.
        p.addTyped("Overnight check", in: "Dad", mode: .repeating, day: 1, time: 90, alert: 0)
        step("S1, step 2: pills set up three ways")
        // The typed line, by Return (a time: Smart Add).
        let typed = p.pressReturn("Dad's pills 8am daily", in: "Dad")
        if live { p.checkKept(typed: "Dad's pills 8am daily", typed, "S1, step 3") }
        step("S1, step 3: Dad's pills 8am daily, by Return")
        dump("S1 set up")
        dumpAlerts("S1 set up")

        // Monday: the morning pills checked at noon. A repeating checkbox with no day alerts
        // "every day until it's done": no more this week.
        p.tick("Morning pills", in: "Dad")
        step("S1, step 4: morning pills checked Monday")
        let morning = alerts("Morning pills")
        log("Morning pills alerts after Monday's check: \(morning.map { "\($0.day)" })")
        expect(morning.allSatisfy { $0.day >= day(2099, 11, 2) }, "morning pills alert again this week after Monday's check")

        // Tuesday 19:00: the evening pills' two logged before 8 PM. Does today's alert still come?
        p.pass(days: 1, hour: 19)
        p.tap("Evening pills", in: "Dad", times: 2)
        step("S1, step 5: Tuesday's two evening pills logged at 7 PM")
        let evening = alerts("Evening pills")
        log("Evening pills (today met, 2 of 2) alerts: \(evening.map { "\($0.day) \(hourMinute($0.moment) / 60)h" })")
        log("Eye drops (Mon/Wed/Fri) alerts: \(alerts("Eye drops").map { "\($0.day)" })")

        // Wednesday 7:00: next week paged to, an appointment added there (it's saved), and the
        // insulin alert's Mark Done from the notification while next week is on screen.
        p.pass(days: 1, hour: 7)
        p.view(weeksAhead: 1)
        p.addTyped("Cardiology follow-up", in: "Appointments", day: 5, time: 11 * 60, alert: 60)
        step("S1, step 6: next week saved, with an appointment")
        let onScreen = p.week.startDay
        nextWeekS1 = onScreen
        guard let insulin = alerts("Insulin pen change").first(where: { $0.day == p.today }) else {
            expect(false, "no insulin alert today"); return
        }
        expect(hourMinute(insulin.moment) == 7 * 60 + 45, "insulin's alert isn't at 7:45")
        p.waitFor(insulin)
        let marked = p.markDone(insulin)
        step("S1, step 7: Mark Done on the insulin alert, next week on screen")
        expect(marked, "Mark Done didn't check the insulin off")
        expect(p.week.startDay == onScreen, "Mark Done moved the screen from next week (\(onScreen)) to \(p.week.startDay)")
        expect(found("Insulin", inWeek: thisWeek)?.task.isCompleted == true, "this week's insulin isn't checked")
        expect(found("Insulin", inWeek: onScreen)?.task.isCompleted == false, "next week's saved insulin copy came checked")
        expect(alerts("Insulin pen change").allSatisfy { $0.day > p.today }, "insulin still alerts today")
        // The goal's alert offers no Mark Done.
        if let goalAlert = alerts("Evening pills").first { expect(!goalAlert.canMarkDone, "a goal's alert offers Mark Done") }
        p.viewToday()

        // Thursday: the B12 alert snoozed for an hour, then for tomorrow; checked off before either.
        p.pass(days: 1, hour: 7)
        guard let b12 = alerts("B12 shot").first(where: { $0.day == p.today }) else { expect(false, "no B12 alert today"); return }
        p.waitFor(b12)
        p.snooze(b12, hour: true)
        step("S1, step 8: B12 snoozed an hour")
        expect(alerts("B12 shot").contains { $0.id.hasPrefix("snooze|") && hourMinute($0.moment) == 9 * 60 }, "the hour's snooze isn't listed at 9:00")
        p.snooze(b12, hour: false)
        step("S1, step 9: B12 snoozed for tomorrow too")
        dumpAlerts("S1 snoozes")
        expect(alerts("B12 shot").contains { $0.id.hasPrefix("snooze|") && $0.day == p.today.adding(days: 1) }, "the Tomorrow snooze isn't listed")
        p.tick("B12 shot", in: "Dad")
        step("S1, step 10: B12 checked off before the snoozes come")
        expect(alerts("B12 shot").allSatisfy { !$0.id.hasPrefix("snooze|") }, "a snooze stays for a B12 shot already given")

        // Saturday night, then Sunday Nov 1 (2 AM falls back to 1 AM).
        p.pass(days: 2, hour: 19)
        step("S1, step 11: Saturday night before the clock change")
        dumpAlerts("Sat Oct 31")
        let sunday = day(2099, 11, 1)
        let overnight = alerts("Overnight check").filter { $0.day == sunday }
        expect(overnight.count == 1, "the 1:30 AM check on Nov 1 is listed \(overnight.count) times")
        for a in s.timeAlerts where a.day == sunday {
            let (h, m) = (hourMinute(a.moment) / 60, hourMinute(a.moment) % 60)
            log("Nov 1 alert “\(a.title)” at \(h):\(String(format: "%02d", m)) (\(a.moment))")
        }
        if let ev = alerts("Evening pills").first(where: { $0.day == sunday }) {
            expect(hourMinute(ev.moment) == 20 * 60, "Sunday's evening pills alert isn't at 8 PM local after the change")
        }
        if let ev = alerts("Evening pills").first(where: { $0.day == p.today }) {
            // (Its 8 PM alert hasn't come: at 20:00 it's due now; wait for it.)
            p.waitFor(ev)
            p.snooze(ev, hour: false)
            step("S1, step 11b: Saturday's 8 PM evening pills snoozed for tomorrow, across the clock change")
            let sun = alerts("Evening pills").filter { $0.day == sunday }
            log("Sunday's evening pills after a Tomorrow snooze across the change: \(sun.map { "\($0.id.hasPrefix("snooze|") ? "snoozed" : "own") \(hourMinute($0.moment) / 60):\(String(format: "%02d", hourMinute($0.moment) % 60))" })")
            expect(sun.count == 1, "Sunday has \(sun.count) evening-pills alerts after a Tomorrow snooze across the clock change")
        }
        p.pass(days: 1, hour: 9)
        step("S1, step 12: Sunday Nov 1, 9 AM, after the clock change")
        dumpAlerts("Sun Nov 1")

        // The new week's first alert, Monday 8:00 EST, marked done from the notification before
        // the app has been opened that week; then the app opens.
        guard let monday = alerts("Morning pills").first(where: { $0.day == day(2099, 11, 2) }) else { expect(false, "no Monday morning pills alert"); return }
        expect(hourMinute(monday.moment) == 8 * 60, "Monday's morning pills alert isn't at 8:00 EST")
        p.waitFor(monday)
        expect(p.markDone(monday), "Mark Done on Monday's first alert, before the app opened that week, did nothing")
        step("S1, step 13: Mark Done on Monday Nov 2, app not yet opened that week")
        p.comeBack()
        step("S1, step 13b: the app opens Monday")
        expect(p.find("Morning pills", in: "Dad")?.isCompleted == true, "Monday's Mark Done didn't stick once the app opened")
        p.tap("Evening pills", in: "Dad", times: 2)
        step("S1, step 14: Monday's pills")
        p.pass(days: 6, hour: 12)
        step("S1, step 15: Sunday Nov 8")
        dump("S1 end")
    }

    // MARK: S2. Appointments and a trip to L.A. (Nov 9 → Nov 29)

    func s2() {
        let p = phone
        p.pass(days: 1, hour: 9)
        step("S2, step 1: Monday Nov 9")
        let lines: [(String, String, Bool)] = [
            ("Dr. Patel appointment Thursday 2:30pm", "Errands", false),
            ("refill lisinopril by friday", "Errands", false),
            ("call pharmacy tmrw at 9", "Errands", true),
            ("pick up dad 5:15 pm sat", "Errands", false),
            ("Dermatology Nov 24 10am", "Appointments", false),
        ]
        for (i, (text, card, sparkle)) in lines.enumerated() {
            let placed = sparkle ? p.smartAdd(text, in: card) : p.pressReturn(text, in: card)
            if live { p.checkKept(typed: text, placed, "S2, step 2.\(i)") }
            step("S2, step 2.\(i): \(text)")
        }
        p.viewToday()
        // The dermatology date offered: Set Date.
        if let derm = p.find("Dermatology", in: "Appointments"), derm.offeredDate != nil {
            s.setOfferedDate(categoryID: p.cardID("Appointments"), taskID: derm.id)
            p.viewToday()
        }
        step("S2, step 3: Set Date on dermatology")
        if let derm = p.find("Dermatology", in: "Appointments"), derm.timeOfDay == nil {
            p.setTime("Dermatology", in: "Appointments", 10 * 60, alert: 60)
        }
        dump("S2 typed")
        // Settings ▸ Reminders: 2 days before, at 7 AM.
        s.setExpiryReminder(daysBefore: 2, time: 7 * 60)
        step("S2, step 4: reminders 2 days before at 7 AM")
        dumpReminders("S2")
        for r in s.expiryReminders { expect(r.time == 7 * 60, "reminder “\(r.title)” isn't at 7 AM") }
        // Next week saved ahead.
        p.view(weeksAhead: 1)
        let nextWeek = p.week.startDay
        p.addTyped("Bring dad's med list", in: "Appointments")
        p.viewToday()
        step("S2, step 5: next week saved, with the med list")
        dumpAlerts("S2 Mon")

        // Thursday 14:00: Dr. Patel's alert is listed; moved to Appointments; Mark Done from
        // the alert listed before the move.
        p.pass(days: 3, hour: 14)
        step("S2, step 6: Thursday 2 PM")
        let patelBefore = alerts("Dr. Patel").first { $0.day == p.today }
        expect(patelBefore != nil, "no Dr. Patel alert today")
        let patelID = p.find("Dr. Patel", in: "Errands")?.id
        p.moveTo("Dr. Patel", from: "Errands", to: "Appointments")
        step("S2, step 7: Dr. Patel moved to Appointments")
        let patelAfter = alerts("Dr. Patel").first { $0.day == p.today }
        expect(patelAfter?.id == patelBefore?.id, "the alert's id changed with the move (\(patelBefore?.id ?? "") → \(patelAfter?.id ?? ""))")
        expect(p.find("Dr. Patel", in: "Appointments")?.id == patelID, "the moved task changed its ID")
        if let copy = found("Dr. Patel", inWeek: nextWeek) {
            log("next week's Dr. Patel copy is in \(copy.card)")
            expect(copy.card == "Appointments", "next week's untouched Dr. Patel copy stayed in \(copy.card)")
        }
        if let patelBefore {
            p.waitFor(patelBefore)
            expect(p.markDone(patelBefore), "Mark Done on the alert from before the move did nothing")
            step("S2, step 8: Mark Done from the pre-move alert")
            expect(p.find("Dr. Patel", in: "Appointments")?.isCompleted == true, "Dr. Patel isn't checked in Appointments")
        }
        // A carry-over appointment with a time, in every week since: moved to Dad, next week saved.
        let cardioBefore = alerts("Cardiology").first
        p.moveTo("Cardiology follow-up", from: "Appointments", to: "Dad")
        step("S2, step 8b: the cardiology follow-up moved to Dad")
        expect(alerts("Cardiology").first?.id == cardioBefore?.id, "the cardiology alert's id changed with the move")
        p.view(weeksAhead: 1)
        let cardioNext = p.week.categories.compactMap { c in c.tasks.first { $0.title.hasPrefix("Cardiology") }.map { _ in c.name } }
        p.viewToday()
        log("next week's cardiology follow-up is in \(cardioNext)")
        expect(cardioNext == ["Dad"], "next week's cardiology follow-up is in \(cardioNext)")
        // Rename after Mark Done, then Undo the move: Undo ended with the check.
        if let t = p.find("Dr. Patel", in: "Appointments") {
            s.renameTask(categoryID: p.cardID("Appointments"), taskID: t.id, newTitle: "Dr. Patel cardiology")
        }
        p.undo()
        step("S2, step 9: renamed, Undo tapped (Undo had ended)")
        expect(p.find("Dr. Patel cardiology", in: "Appointments") != nil, "Undo after Mark Done took the move back")
        // Move, rename, Undo: the move goes back, the rename stays.
        p.moveTo("pick up dad", from: "Errands", to: "Appointments")
        if let t = p.find("pick up dad", in: "Appointments") {
            s.renameTask(categoryID: p.cardID("Appointments"), taskID: t.id, newTitle: "Pick up Dad from dialysis")
        }
        step("S2, step 10: pick up dad moved and renamed")
        p.undo()
        step("S2, step 11: Undo the move")
        let back = p.find("Pick up Dad", in: "Errands")
        log("after Undo: Errands has “\(back?.title ?? "-")”, Appointments has “\(p.find("Pick up", in: "Appointments")?.title ?? "-")”")
        expect(back?.title == "Pick up Dad from dialysis", "Undo of the move lost the rename (Errands has “\(back?.title ?? "nothing")”)")

        // Saturday Nov 21, 7 AM: the daily pills' 8 AM alert snoozed for tomorrow, then she flies to L.A.
        p.pass(days: 9, hour: 7)
        step("S2, step 12: Saturday Nov 21")
        if let pills = alerts("Dad's pills").first(where: { $0.day == p.today }) ?? alerts("Evening pills").first(where: { $0.day == p.today }) {
            p.waitFor(pills)
            p.snooze(pills, hour: false)
            step("S2, step 13: “\(pills.title)” snoozed for tomorrow, in New York")
            dumpAlerts("Sat NY after snooze")
        } else { log("no daily pills alert on Nov 21") }
        p.pass(days: 0, hour: 12)
        p.fly(to: "America/Los_Angeles")
        step("S2, step 14: landed in L.A.")
        dumpAlerts("Sat LA")
        dumpReminders("Sat LA")
        for r in s.expiryReminders { expect(r.time == 7 * 60, "reminder “\(r.title)” isn't at 7 AM") }
        p.pass(days: 1, hour: 9)
        step("S2, step 15: Sunday in L.A.")
        dumpAlerts("Sun LA")
        if let derm = alerts("Dermatology").first {
            expect(hourMinute(derm.moment) == 10 * 60, "dermatology's alert isn't at 10 AM L.A. time (\(hourMinute(derm.moment)))")
        }

        // Thanksgiving: Friday and Saturday, in L.A.; and New York's day at Friday 10 PM.
        p.pass(days: 5, hour: 12)
        step("S2, step 16: Thanksgiving Friday in L.A.")
        let fri = p.holidayLook()
        log("Fri Nov 27 noon L.A.: mark \(fri.mark.map { "\($0)" } ?? "none"), cameo \(fri.cameo.map { "\($0)" } ?? "none")")
        expect(fri.mark == .thanksgiving && fri.cameo == .turkey, "no Thanksgiving look on its Friday")
        p.pass(days: 0, hour: 22)
        let late = p.holidayLook()
        var ny = Calendar(identifier: .gregorian); ny.timeZone = TimeZone(identifier: "America/New_York")!
        let nyToday = DayKey(p.clock.now, in: ny)
        let nyMark = HolidayMark.of(p.week.startDay, firstWeekday: s.firstWeekday, calendar: ny, region: "US", today: nyToday)
        log("Fri 10 PM L.A. (\(nyToday) in New York): L.A. mark \(late.mark.map { "\($0)" } ?? "none"), New York's would be \(nyMark.map { "\($0)" } ?? "none")")
        expect(late.mark == .thanksgiving, "the look went at 10 PM Friday in L.A.")
        p.pass(days: 1, hour: 10)
        step("S2, step 17: Saturday after Thanksgiving")
        let sat = p.holidayLook()
        expect(sat.mark == nil && sat.cameo == nil, "the Thanksgiving look stayed on Saturday")
        // Home on Sunday.
        p.pass(days: 1, hour: 9)
        p.fly(to: "America/New_York")
        step("S2, step 18: home in New York, Sunday Nov 29")
        dumpAlerts("Sun NY")
    }

    // MARK: S3. The weekly pill organizer (Nov 30 → Dec 13)

    func s3() {
        let p = phone
        p.pass(days: 1, hour: 8)
        step("S3, step 1: Monday Nov 30")
        p.addTyped("Pill organizer", in: "Dad", type: .list, mode: .repeating, day: 1, time: 18 * 60, alert: 0)
        for d in ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"] { p.addItem(d, to: "Pill organizer", in: "Dad") }
        p.addTyped("Pharmacy pickup", in: "Dad", type: .list)
        p.addItem("lisinopril 10mg", to: "Pharmacy pickup", in: "Dad")
        p.addItem("metformin 500mg", to: "Pharmacy pickup", in: "Dad")
        step("S3, step 2: the organizer and the pharmacy list")
        expect(alerts("Pill organizer").contains { $0.day == day(2099, 12, 6) && hourMinute($0.moment) == 18 * 60 },
               "no Sunday 6 PM refill alert for the organizer")
        func checkItem(_ d: String, _ label: String) {
            p.tickItem(d, of: "Pill organizer", in: "Dad")
            step("S3, \(label): \(d) checked")
            log("organizer shows \(p.shownItems("Pill organizer", in: "Dad"))")
        }
        checkItem("Mon", "step 3")
        p.pass(days: 1, hour: 8); checkItem("Tue", "step 4")
        p.pass(days: 2, hour: 8); checkItem("Thu", "step 5"); checkItem("Wed", "step 6")
        expect(p.shownItems("Pill organizer", in: "Dad") == ["Fri", "Sat", "Sun", "Wed", "Thu", "Tue", "Mon"],
               "the organizer's order after Wed checked late: \(p.shownItems("Pill organizer", in: "Dad"))")
        // Next week saved ahead, with a podiatrist appointment.
        p.view(weeksAhead: 1)
        let nextWeek = p.week.startDay
        p.addTyped("Podiatrist", in: "Appointments", day: 3, time: 13 * 60, alert: 30)
        p.viewToday()
        step("S3, step 7: next week saved")
        let copy = found("Pill organizer", inWeek: nextWeek)?.task
        log("next week's organizer: \(copy?.subtasks.map { "\($0.title)\($0.isCompleted ? "✓" : "")" } ?? [])")
        p.pass(days: 1, hour: 8); checkItem("Fri", "step 8")
        p.pass(days: 1, hour: 8); checkItem("Sat", "step 9")
        // Sunday morning: the last slot given; the organizer is empty, and the list checks itself.
        p.pass(days: 1, hour: 9); checkItem("Sun", "step 10")
        let refill = alerts("Pill organizer").filter { $0.day == p.today }
        log("Sunday 9 AM, every slot given: the organizer is \(p.find("Pill organizer", in: "Dad")?.isCompleted == true ? "checked off" : "open"); refill alerts today: \(refill.count)")
        // Sunday 6 PM: refilled, Uncheck All, Undo straight away (a mis-swipe), Uncheck All again;
        // then the evening slot given; then Undo.
        p.pass(days: 0, hour: 18)
        let beforeUncheck = p.find("Pill organizer", in: "Dad")?.subtasks.map { "\($0.title)\($0.checkNumber.map { "#\($0)" } ?? "")" }
        p.uncheckAll("Pill organizer", in: "Dad")
        p.undo()
        step("S3, step 10b: Uncheck All, then Undo")
        let restored = p.find("Pill organizer", in: "Dad")?.subtasks.map { "\($0.title)\($0.checkNumber.map { "#\($0)" } ?? "")" }
        expect(restored == beforeUncheck, "Undo of Uncheck All brought back \(restored ?? []), not \(beforeUncheck ?? [])")
        expect(p.shownItems("Pill organizer", in: "Dad") == ["Sun", "Sat", "Fri", "Wed", "Thu", "Tue", "Mon"], "after Undo the order is \(p.shownItems("Pill organizer", in: "Dad"))")
        p.uncheckAll("Pill organizer", in: "Dad")
        step("S3, step 11: Uncheck All after the refill")
        expect(p.shownItems("Pill organizer", in: "Dad") == ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"], "Uncheck All left the order \(p.shownItems("Pill organizer", in: "Dad"))")
        let raw = found("Pill organizer", inWeek: nextWeek)?.task
        p.view(weeksAhead: 1)
        let nextAfter = p.find("Pill organizer", in: "Dad")
        p.viewToday()
        log("next week's organizer after Uncheck All: as saved \(raw?.subtasks.map { "\($0.title)\($0.isCompleted ? "✓" : "")" } ?? []), paged to \(nextAfter?.subtasks.map { "\($0.title)\($0.isCompleted ? "✓" : "")" } ?? [])")
        expect(nextAfter?.subtasks.allSatisfy { !$0.isCompleted } == true, "next week's saved organizer, paged to, kept its checks after Uncheck All")
        checkItem("Sun", "step 12")
        p.undo()
        step("S3, step 13: Undo after an item was checked")
        log("after Undo: \(p.find("Pill organizer", in: "Dad")?.subtasks.map { "\($0.title)\($0.isCompleted ? "✓" : "")" } ?? [])")
        let organizer = p.find("Pill organizer", in: "Dad")
        expect(organizer?.subtasks.filter(\.isCompleted).map(\.title) == ["Sun"], "Undo after a check brought back \(organizer?.subtasks.filter(\.isCompleted).map(\.title) ?? [])")
        // The Dad card closed: its lists fold, here and in next week's saved copy.
        p.closeCard("Dad")
        step("S3, step 14: the Dad card closed")
        expect(p.find("Pill organizer", in: "Dad")?.isListFolded == true, "the organizer didn't fold")
        expect(found("Pill organizer", inWeek: nextWeek)?.task.isListFolded == true, "next week's organizer didn't fold")
        // Search lisinopril, tap the list's result.
        let results = p.search("lisinopril")
        log("search lisinopril: \(results.map { "“\($0.item.task.title)” \($0.item.categoryName) \($0.item.weekStart.map(\.description) ?? "?")\($0.matchedItem.map { " (item \($0))" } ?? "")" })")
        if let hit = results.first(where: { $0.matchedItem != nil }) {
            p.open(hit)
            step("S3, step 15: the list's result tapped")
            expect(p.find("Pharmacy pickup", in: "Dad")?.isListFolded == false, "the tapped list stayed folded")
            expect(p.week.startDay == thisWeek, "the tap went to the week of \(p.week.startDay)")
        } else { expect(false, "search lisinopril didn't find the pharmacy list's item") }
        // Next week: the copy's checks and order.
        p.pass(days: 1, hour: 8)
        step("S3, step 16: Monday Dec 7")
        let mine = p.find("Pill organizer", in: "Dad")
        log("Dec 7 organizer: \(mine?.subtasks.map { "\($0.title)\($0.isCompleted ? "✓#\($0.checkNumber ?? -1)" : "")" } ?? []) shown \(p.shownItems("Pill organizer", in: "Dad")) folded \(mine?.isListFolded == true)")
        checkItem("Mon", "step 17")
        p.pass(days: 6, hour: 12)
        step("S3, step 18: Sunday Dec 13")
    }

    // MARK: S4. Sunday weeks, bills and the holidays (Dec 14 → Dec 19)

    func s4() {
        let p = phone
        p.pass(days: 1, hour: 8)
        step("S4, step 1: Monday Dec 14")
        p.addTyped("Call Dad's nurse", in: "Dad", time: 9 * 60, alert: 0)
        p.addTyped("Pharmacy delivery", in: "Dad", mode: .oneTime, day: 7, time: 10 * 60, alert: 0)
        let dentist = p.pressReturn("Dentist for dad Dec 18 10am", in: "Appointments")
        if live { p.checkKept(typed: "Dentist for dad Dec 18 10am", dentist, "S4, step 2") }
        if let t = p.find("Dentist", in: "Appointments"), t.offeredDate != nil {
            s.setOfferedDate(categoryID: p.cardID("Appointments"), taskID: t.id)
        }
        let typed = "Dad's Medicare premium on the 21st of every month"
        let premium = p.smartAdd(typed, in: "Errands")
        if live { p.checkKept(typed: typed, premium, "S4, step 2") }
        p.viewToday()
        if let t = p.find("Dad's Medicare", in: "Errands"), t.offeredDate != nil {
            s.setOfferedDate(categoryID: p.cardID("Errands"), taskID: t.id)
        }
        p.viewToday()
        p.setTime("Dad's Medicare", in: "Errands", 10 * 60, alert: 0)
        step("S4, step 2: the nurse, a delivery, the dentist and the premium")
        dump("S4 set up")
        dumpAlerts("S4 Mon")
        dumpReminders("S4 Mon")
        let prem = p.find("Dad's Medicare", in: "Errands")
        expect(prem?.dateRepeat == .monthly && prem?.expiresOn == day(2099, 12, 21), "the premium isn't monthly on Dec 21 (\(prem?.expiresOn.map(\.description) ?? "-"), \(prem?.dateRepeat.map { "\($0)" } ?? "-"))")
        expect(s.expiryReminders.contains { $0.title.contains("Medicare") && $0.day == day(2099, 12, 19) && $0.time == 7 * 60 },
               "no reminder for the premium on Dec 19 at 7 AM")

        // Wednesday: Sunday weeks.
        p.pass(days: 2, hour: 12)
        let before = s.timeAlerts.filter { !$0.id.hasPrefix("snooze|") }.map { "\($0.title) \($0.moment)" }.sorted()
        s.setWeekStartsOnSunday(true)
        p.comeBack()
        step("S4, step 3: weeks start on Sunday")
        let after = s.timeAlerts.filter { !$0.id.hasPrefix("snooze|") }.map { "\($0.title) \($0.moment)" }.sorted()
        log("alerts gone with the switch: \(Set(before).subtracting(after).sorted()); new: \(Set(after).subtracting(before).sorted())")
        expect(Set(before) == Set(after), "the week start changed the alerts")
        dumpAlerts("S4 after Sunday weeks")
        dump("S4 after Sunday weeks")

        // Holiday looks, Sunday weeks: this week (Dec 13–19) is the week before Christmas's.
        let now = p.holidayLook()
        expect(now.mark == .holidaySeason, "no lights in the week before Christmas's week")
        p.view(weeksAhead: 1)
        let xmas = p.holidayLook()
        expect(xmas.mark == .holidaySeason && xmas.cameo == .raccoon, "Christmas's week paged ahead to has no lights or raccoon")
        p.view(weeksAhead: 2)
        expect(p.holidayLook().mark == .newYear, "New Year's week paged ahead to has no confetti")
        p.view(day(2099, 11, 26))
        let tg = p.holidayLook()
        expect(tg.mark == nil && tg.cameo == nil, "Thanksgiving's week paged back to from December still has its look")
        p.viewToday()
        // On Dec 26 and 27 (the header's today), the two weeks of lights and the week after.
        let cal = s.calendar
        for today in [day(2099, 12, 26), day(2099, 12, 27), day(2100, 1, 2), day(2100, 1, 3)] {
            let looks = [day(2099, 12, 13), day(2099, 12, 20), day(2099, 12, 27)].map {
                HolidayMark.of($0, firstWeekday: Week.sunday, calendar: cal, region: "US", today: today).map { "\($0)" } ?? "none"
            }
            let cameo = CameoKind.of(day(2099, 12, 20), firstWeekday: Week.sunday, calendar: cal, region: "US", today: today)
            log("today \(today): weeks of Dec 13, 20, 27 show \(looks); Christmas week's cameo \(cameo.map { "\($0)" } ?? "none")")
        }
        p.pass(days: 3, hour: 8)
        step("S4, step 4: Saturday Dec 19")
        dumpAlerts("Sat Dec 19")
    }

    // MARK: S5. Away for Christmas (Dec 19 → Jan 4, 2100)

    var oldAlert: TimeAlert?

    func s5() {
        let p = phone
        // Saturday Dec 19: two alerts snoozed for tomorrow, then the phone stays shut.
        guard let nurse = alerts("Call Dad's nurse").first(where: { $0.day == p.today }) else { expect(false, "no nurse alert today"); return }
        oldAlert = alerts("Call Dad's nurse").first { $0.day == p.today.adding(days: 1) }
        p.waitFor(nurse)
        p.snooze(nurse, hour: false)
        step("S5, step 1: the nurse call snoozed for tomorrow")
        guard let delivery = alerts("Pharmacy delivery").first(where: { $0.day == p.today }) else { expect(false, "no delivery alert today"); return }
        p.waitFor(delivery)
        p.snooze(delivery, hour: false)
        step("S5, step 2: the delivery snoozed for tomorrow (Sunday: next week)")
        dumpAlerts("Sat Dec 19 snoozed")
        log("snoozes saved: \(s.snoozedAlerts.map { "\($0.until)" })")
        expect(alerts("Pharmacy delivery").contains { $0.id.hasPrefix("snooze|") },
               "Remind Me Tomorrow on Saturday's delivery (one-time, not done) lists nothing: tomorrow is next week")

        // Away until Mon Jan 4, 2100.
        let rollUp = p.pass(days: 16, hour: 9)
        step("S5, step 3: back on Monday Jan 4, 2100")
        dump("S5 Jan 4")
        dumpAlerts("Jan 4")
        dumpReminders("Jan 4")
        log("Last Week: weeks \(rollUp.map { "\($0.weekStart)…\($0.throughWeek)" } ?? "none"); done \(rollUp?.done.map(\.task.title) ?? []); carried \(rollUp?.carriedOver.map(\.task.title) ?? []); left \(rollUp?.leftBehind.map(\.task.title) ?? [])")
        expect(s.timeAlerts.allSatisfy { !$0.id.hasPrefix("snooze|") }, "a snooze from Dec 20 is still listed")
        let prem = p.find("Dad's Medicare", in: "Errands")
        log("premium: \(prem.map { "\($0.title) date \($0.expiresOn.map(\.description) ?? "-") pastDue \($0.isPastDue == true) mode \($0.mode)" } ?? "missing")")
        expect(prem?.isPastDue == true, "the unpaid premium isn't late")
        expect(s.expiryReminders.contains { $0.title.contains("Medicare") && $0.day == day(2100, 1, 19) }, "no reminder for January's premium on Jan 19")
        // Mark Done on the old notification of Dec 20.
        if let oldAlert {
            let did = p.markDone(oldAlert)
            step("S5, step 4: Mark Done on Dec 20's notification")
            expect(!did, "Mark Done on a notification from Dec 20 checked something off")
        }
        // A tap on a fresh alert for a task in next week.
        let start = thisWeek
        if let later = s.timeAlerts.first(where: { s.weekStartDay(containing: $0.day.date(in: s.calendar)) > start }) {
            let lit = p.tapAlert(later, wasAway: false)
            step("S5, step 5: a tap on \(later.title)'s alert for \(later.day)")
            expect(lit?.title == later.title, "the tap on \(later.title)'s alert lit \(lit?.title ?? "nothing")")
            p.viewToday()
        } else { log("no alert in a later week") }
        p.relaunch()
        step("S5, step 6: relaunched")
    }
}

@MainActor
struct PersonaNadiaTests {
    @Test("Nadia's pills across the clock change: three set-ups, Mark Done with next week on screen, snoozes, Oct 26 → Nov 8")
    func scenario1() {
        let life = NadiaLife()
        life.live = true
        life.s1()
        life.phone.checkAllSurvivesRelaunch("S1, end")
    }

    @Test("Nadia's appointments and a trip to L.A.: typed lines, reminders 2 days before at 7, Move to… and Mark Done, Thanksgiving, Nov 9 → Nov 29")
    func scenario2() {
        let life = NadiaLife()
        life.s1()
        life.live = true
        life.s2()
        life.phone.checkAllSurvivesRelaunch("S2, end")
    }

    @Test("Nadia's weekly pill organizer: checked order, Uncheck All and Undo, folding, search, Nov 30 → Dec 13")
    func scenario3() {
        let life = NadiaLife()
        life.s1(); life.s2()
        life.live = true
        life.s3()
        life.phone.checkAllSurvivesRelaunch("S3, end")
    }

    @Test("Nadia switches to Sunday weeks with timed tasks, the Medicare premium, holiday looks, Dec 14 → Dec 19")
    func scenario4() {
        let life = NadiaLife()
        life.s1(); life.s2(); life.s3()
        life.live = true
        life.s4()
        life.phone.checkAllSurvivesRelaunch("S4, end")
    }

    @Test("Nadia away for Christmas: snoozes, a long gap, Mark Done on an old notification, Dec 19 → Jan 4, 2100")
    func scenario5() {
        let life = NadiaLife()
        life.s1(); life.s2(); life.s3(); life.s4()
        life.live = true
        life.s5()
        life.phone.checkAllSurvivesRelaunch("S5, end")
    }

    // MARK: Typed lines, every way

    @Test("Nadia's typed lines, by Return, by ✨ and with four model answers: every word kept")
    func typedLines() {
        let lines = [
            "Dad's pills 8am daily", "dad's pills 8 AM daily", "Dad's pills daily at 8:00am", "Dad's pills at 8 daily",
            "Dr. Patel appointment Thursday 2:30pm", "dr. patel appointment thu 2:30 PM", "Dr. Patel appointment Thursday at 2:30",
            "refill lisinopril by friday", "Refill Lisinopril by Fri", "refill lisinopril, by friday",
            "call pharmacy tmrw at 9", "Call pharmacy tomorrow 9am", "call pharmacy tmrw 9:00 AM",
            "pick up dad 5:15 pm sat", "Pick up Dad Sat 5:15pm", "pick up dad saturday at 5:15 PM",
        ]
        func number(_ s: String) -> Double? {
            s.split(whereSeparator: { !$0.isNumber && $0 != "." }).compactMap { Double($0) }.first
        }
        let models: [(String, (String) -> ParsedTask)] = [
            ("plain", { ParsedTask(title: $0) }),
            ("goal", { words in
                var t = ParsedTask(title: words.split(separator: " ").filter { $0.rangeOfCharacter(from: .decimalDigits) == nil }.joined(separator: " "), type: .goal, mode: .oneTime)
                t.goalTarget = number(words) ?? 2
                return t
            }),
            ("list", { words in
                let parts = words.split(separator: " ").map(String.init)
                var t = ParsedTask(title: parts.prefix(2).joined(separator: " "), type: .list, mode: .oneTime)
                t.items = Array(parts.dropFirst(2))
                return t
            }),
            ("repeating", { ParsedTask(title: $0, type: .checkbox, mode: .repeating) }),
        ]
        for line in lines {
            var ways: [(String, (LogicPhone) -> (id: UUID, weekStart: DayKey)?)] = [
                ("Return", { $0.pressReturn(line, in: "Errands") }),
                ("✨", { $0.smartAdd(line, in: "Errands") }),
            ]
            for (name, model) in models { ways.append(("✨ model \(name)", { $0.smartAdd(line, in: "Errands", model: model) })) }
            for (way, add) in ways {
                let phone = LogicPhone(clock: TestClock(2099, 11, 9, hour: 7))
                let placed = add(phone)
                phone.checkKept(typed: line, placed, "“\(line)” by \(way)")
                let task = placed.flatMap { p in phone.store.weeks.first { $0.startDay == p.weekStart }?.categories.flatMap(\.tasks).first { $0.id == p.id } }
                print("NADIA typed “\(line)” by \(way): “\(task?.title ?? "-")” \(task.map { "\($0.taskType) \($0.mode) day \($0.dayOfWeek.map(String.init) ?? "-") date \($0.expiresOn.map(\.description) ?? "-") offered \($0.offeredDate.map { "\($0.day)" } ?? "-") time \($0.timeOfDay.map { "\($0 / 60):\(String(format: "%02d", $0 % 60))" } ?? "-") goal \($0.goalTarget.map { "\($0)" } ?? "-") items \($0.subtasks.map(\.title))" } ?? "")")
                phone.checkAll("“\(line)” by \(way)")
            }
        }
    }

    // MARK: Repros

    @Test("Repro: Remind Me Tomorrow on Sunday's repeating task, then checked off: the snooze still comes Monday")
    func reproSnoozeRepeatingAcrossWeekEnd() {
        let phone = LogicPhone(clock: TestClock(2099, 11, 8, hour: 7))  // Sunday, the last day of a Monday week
        phone.addTyped("Refill pill organizer", in: "Errands", mode: .repeating, day: 1, time: 8 * 60, alert: 0)
        let alert = phone.alerts(for: "Refill pill organizer").first { $0.day == phone.today }!
        phone.waitFor(alert)
        phone.snooze(alert, hour: false)  // Monday 8:00
        phone.tick("Refill pill organizer", in: "Errands")  // done Sunday, after all
        let left = phone.alerts(for: "Refill pill organizer").filter { $0.id.hasPrefix("snooze|") }
        #expect(left.isEmpty, "the snooze still comes \(left.map { "\($0.day)" }) for a task checked off: next week's repeating copy is unchecked")
    }

    @Test("Collision (updated after fix 8): no Mark Done on the organizer's Sunday refill alert; next week's copy comes back unchecked, with its refill alert")
    func collisionMarkDoneRepeatingList() {
        let phone = LogicPhone(clock: TestClock(2099, 12, 6, hour: 9))  // Sunday, the last day of a Monday week
        phone.addTyped("Pill organizer", in: "Errands", type: .list, mode: .repeating, day: 1, time: 18 * 60, alert: 0)
        for d in ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"] { phone.addItem(d, to: "Pill organizer", in: "Errands") }
        let refill = phone.alerts(for: "Pill organizer").first!
        // Updated after the fixes (2026-12-07): a list's notification has no Mark Done (fix 8,
        // the user's pick 8a), and an old one's does nothing.
        #expect(!refill.canMarkDone)
        phone.waitFor(refill)
        #expect(!phone.markDone(refill))
        phone.pass(days: 1, hour: 8)  // Monday: the new week
        let copy = phone.find("Pill organizer", in: "Errands")
        print("NADIA collision Mark Done list: Monday's organizer \(copy?.subtasks.map { "\($0.title)\($0.isCompleted ? "✓" : "")" } ?? []), done \(copy?.isCompleted == true); alerts \(phone.alerts(for: "Pill organizer").map { "\($0.day)" })")
        phone.checkAll("Mark Done on a list, next week")
        #expect(copy?.subtasks.contains { !$0.isCompleted } == true, "after Mark Done on the refill alert, next week's organizer came back with every slot checked")
        #expect(!phone.alerts(for: "Pill organizer").isEmpty, "no refill alert next Sunday")
    }

    @Test("Probe: a timed carry-over task moved into a Just this week card, with next week saved")
    func probeMoveIntoJustThisWeek() {
        let phone = LogicPhone(clock: TestClock(2099, 11, 23, hour: 9))  // Monday of Thanksgiving week
        phone.addTyped("Call Medicare", in: "Errands", time: 9 * 60 + 30, alert: 0)  // carry-over, every day until done
        phone.view(weeksAhead: 1)
        phone.addTyped("Bring dad's med list", in: "Appointments")
        phone.viewToday()
        phone.store.addCategory(name: "Thanksgiving in L.A.", symbol: "airplane", thisWeekOnly: true)
        phone.checkAll("probe, set up")
        phone.moveTo("Call Medicare", from: "Errands", to: "Thanksgiving in L.A.")
        phone.checkAll("probe, moved")
        let moved = phone.find("Call Medicare", in: "Thanksgiving in L.A.")
        phone.view(weeksAhead: 1)
        let next = phone.week.categories.flatMap { c in c.tasks.filter { $0.title == "Call Medicare" }.map { "\(c.name) \($0.mode)" } }
        phone.viewToday()
        let nextWeekAlerts = phone.alerts(for: "Call Medicare").filter { $0.day >= DayKey(year: 2099, month: 11, day: 30) }
        print("NADIA probe move: this week \(moved.map { "\($0.mode)" } ?? "-"); next week \(next); next week's alerts \(nextWeekAlerts.map { "\($0.day)" })")
        #expect(moved?.mode == .oneTime)
        #expect(next.isEmpty, "a task moved into a Just this week card (One-Time there) still comes next week: \(next)")
        phone.pass(days: 7, hour: 9)
        phone.checkAll("probe, next week")
        let after = phone.week.categories.flatMap { c in c.tasks.filter { $0.title == "Call Medicare" }.map { "\(c.name) \($0.mode)" } }
        print("NADIA probe move, next Monday: \(after)")
    }

    @Test("Repro: Remind Me Tomorrow in New York, then a flight west: the task alerts twice the next morning")
    func reproSnoozeThenFlight() {
        let phone = LogicPhone(clock: TestClock(2099, 11, 21, hour: 7))  // Saturday, New York
        phone.addTyped("Call Dad's nurse", in: "Errands", time: 8 * 60, alert: 0)  // carry-over, no day: every day
        let alert = phone.alerts(for: "Call Dad's nurse").first { $0.day == phone.today }!
        phone.waitFor(alert)
        phone.snooze(alert, hour: false)  // tomorrow, 8:00 EST: deduped, it alerts then anyway
        let sunday = DayKey(year: 2099, month: 11, day: 22)
        #expect(phone.alerts(for: "Call Dad's nurse").filter { $0.day == sunday }.count == 1)
        phone.fly(to: "America/Los_Angeles")
        let after = phone.alerts(for: "Call Dad's nurse").filter { $0.day == sunday }
        print("NADIA repro flight: \(after.map { "\($0.id.hasPrefix("snooze|") ? "snoozed" : "own") \($0.moment)" })")
        #expect(after.count == 1, "Sunday has \(after.count) alerts for one task: the snooze at 5 AM L.A. (8 AM New York) and its own at 8 AM L.A.")
    }

    @Test("Repro: Remind Me Tomorrow on the week's last day, on a one-time task still to do: it never comes")
    func reproSnoozeAcrossWeekEnd() {
        let phone = LogicPhone(clock: TestClock(2099, 11, 1, hour: 9))  // Sunday, the last day of a Monday week
        phone.addTyped("Pharmacy delivery", in: "Errands", mode: .oneTime, time: 10 * 60, alert: 0)
        let alert = phone.alerts(for: "Pharmacy delivery").first!
        phone.waitFor(alert)
        phone.snooze(alert, hour: false)
        #expect(phone.store.snoozedAlerts.count == 1)
        #expect(phone.alerts(for: "Pharmacy delivery").contains { $0.id.hasPrefix("snooze|") },
                "the snooze for Monday 10:00 isn't listed: Monday is next week, where a one-time task isn't")
    }

    @Test("Collision: the pill organizer's refill alert goes once its last slot is checked (a list checks itself off)")
    func collisionListRefillAlert() {
        let phone = LogicPhone(clock: TestClock(2099, 12, 6, hour: 9))  // Sunday
        phone.addTyped("Pill organizer", in: "Errands", type: .list, mode: .repeating, day: 1, time: 18 * 60, alert: 0)
        for d in ["Mon", "Sun"] { phone.addItem(d, to: "Pill organizer", in: "Errands") }
        phone.tickItem("Mon", of: "Pill organizer", in: "Errands")
        #expect(phone.alerts(for: "Pill organizer").count == 1)
        phone.tickItem("Sun", of: "Pill organizer", in: "Errands")  // the last slot: the list is done
        // Updated after the fixes (2026-12-07): the user's decision 8a left "none once done" as it
        // is for a list that checks itself off; only Mark Done on a list's notification went.
        #expect(phone.alerts(for: "Pill organizer").isEmpty, "a done list still alerts")
    }

    @Test("Repro: Mark Done on a goal's alert (a notification delivered while it was a checkbox) checks the goal off with nothing logged")
    func reproMarkDoneGoal() {
        let phone = LogicPhone(clock: TestClock(2099, 10, 26, hour: 7))
        phone.addTyped("Evening pills", in: "Errands", mode: .repeating, time: 8 * 60, alert: 0)
        let alert = phone.alerts(for: "Evening pills").first { $0.day == phone.today }!
        #expect(alert.canMarkDone)  // a checkbox's: Mark Done offered
        phone.waitFor(alert)
        // Before tapping the delivered notification, she makes it a goal of 2.
        let t = phone.find("Evening pills", in: "Errands")!
        phone.store.updateTaskType(categoryID: phone.cardID("Errands"), taskID: t.id, type: .goal)
        phone.store.setGoalTarget(categoryID: phone.cardID("Errands"), taskID: t.id, target: 2)
        let did = phone.markDone(alert)
        let goal = phone.find("Evening pills", in: "Errands")!
        print("NADIA repro goal Mark Done: returned \(did), isCompleted \(goal.isCompleted), progress \(goal.goalProgress ?? 0), goalIsComplete \(goal.goalIsComplete), alerts left \(phone.alerts(for: "Evening pills").count)")
        #expect(!(goal.isCompleted && !goal.goalIsComplete), "Mark Done set the goal checked with \(goal.goalProgress ?? 0) of 2 logged")
    }

    @Test("Repro: Remind Me Tomorrow on a dated appointment on its date: a snooze past its last day")
    func reproSnoozePastLastDay() {
        let phone = LogicPhone(clock: TestClock(2099, 11, 10, hour: 9))  // Tuesday
        phone.addTyped("Dermatology", in: "Appointments", mode: .oneTime, date: DayKey(year: 2099, month: 11, day: 10), time: 10 * 60, alert: 0)
        let alert = phone.alerts(for: "Dermatology").first!
        phone.waitFor(alert)
        phone.snooze(alert, hour: false)
        let snoozed = phone.alerts(for: "Dermatology").filter { $0.id.hasPrefix("snooze|") }
        print("NADIA repro snooze past last day: \(snoozed.map { "\($0.day)" })")
        phone.checkAll("snooze past its last day")
    }

    @Test("Collision: a Day goal met for today still alerts today, and a goal on Mon/Wed/Fri alerts every day")
    func collisionDayGoalAlerts() {
        let phone = LogicPhone(clock: TestClock(2099, 10, 27, hour: 7))  // Tuesday
        phone.addTyped("Evening pills", in: "Errands", type: .goal, mode: .repeating, time: 20 * 60, alert: 0)
        let t = phone.find("Evening pills", in: "Errands")!
        phone.store.setGoalTarget(categoryID: phone.cardID("Errands"), taskID: t.id, target: 2)
        phone.store.setGoalStep(categoryID: phone.cardID("Errands"), taskID: t.id, step: 1, days: 3, period: .day, weekdays: [2, 4, 6])
        phone.tap("Evening pills", in: "Errands", times: 2)  // Tuesday: off its days, two logged anyway
        let today = phone.alerts(for: "Evening pills").filter { $0.day == phone.today }
        #expect(today.isEmpty, "Tuesday's 8 PM alert stays: today is off its planned days (Mon, Wed, Fri) and 2 of 2 are logged")
    }

    // Updated after the fixes (2026-12-07): `TaskNotifications.snoozeUntil` is gone; the store
    // works a snooze out with its own clock and calendar.
    @Test("Repro: Remind Me Tomorrow on an 8 AM alert in New York is 8 AM the next day there")
    func snoozeZoneMismatch() {
        var ny = Calendar(identifier: .gregorian); ny.timeZone = TimeZone(identifier: "America/New_York")!
        let phone = LogicPhone(clock: TestClock(2099, 11, 21, hour: 8))
        let alertMoment = ny.date(from: DateComponents(year: 2099, month: 11, day: 21, hour: 8))!
        phone.store.snoozeAlert(line: UUID(), from: phone.today, hour: false, alertMoment: alertMoment)
        let at = phone.store.snoozedAlerts.first.map { phone.store.moment(of: $0) }
        #expect(at == ny.date(from: DateComponents(year: 2099, month: 11, day: 22, hour: 8))!)
    }
}
