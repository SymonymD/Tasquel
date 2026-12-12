//
//  PersonaRuthTests.swift
//  TasquelTests
//
//  /logic-test, 2026-12-12, on Tasquel 1.3 (release-1.3 at 9b886ae). Ruth's weeks through the
//  store. The harness is shared and not to be changed: LogicTestHarness.swift,
//  LogicTest13Harness.swift, LogicTest13LateHarness.swift and LogicTestDec12Harness.swift.
//  Your own helpers go in this file, inside your own types (`RuthLife`, or a
//  `private extension LogicPhone` whose names start with `ruth`), so another
//  tester's file can run beside it.
//
//  Ruth Okafor, 71, retired schoolteacher in New York, blind, VoiceOver: her Skips never count
//  down, each waits for Undo or Confirm. Cards: Errands, Health, Church, Home (the starters keep
//  Errands, Fitness, Appointments; she adds Health, Church and Home and deletes Work and Study).
//  Day one: noon, Thu Jan 7, 2100. Away Mar 8 → Mar 29 (DST Sun Mar 14).
//

import Testing
import Foundation
@testable import Tasquel

/// Ruth's life as one timeline: each scenario replays the ones before it (checks off, so a
/// failure is reported once, by the scenario it belongs to) and then lives its own steps with
/// checks on.
@MainActor
final class RuthLife {
    let phone = LogicPhone(clock: TestClock(2100, 1, 7, timeZone: "America/New_York"))
    var live = false
    var s: ChecklistStore { phone.store }
    private(set) var stepsChecked = 0

    /// After every step: every invariant (only while this scenario is the live one).
    func step(_ name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        guard live else { return }
        stepsChecked += 1
        phone.checkEvery(name, sourceLocation: sourceLocation)
    }
    func expect(_ ok: Bool, _ message: @autoclosure () -> String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { #expect(ok, "\(message())", sourceLocation: sourceLocation) }
    }
    func log(_ text: String) { if live { print("RUTH \(phone.today): \(text)") } }
    func kept(_ typed: String, _ placed: (id: UUID, weekStart: DayKey)?, _ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkKept(typed: typed, placed, step, sourceLocation: sourceLocation) }
    }

    // MARK: Ruth's helpers

    func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }

    /// Every saved copy whose name starts with `prefix`, oldest week first.
    func everywhere(_ prefix: String) -> [(week: DayKey, card: String, task: ChecklistTask)] {
        s.weeks.sorted { $0.startDay < $1.startDay }.flatMap { w in
            w.categories.flatMap { c in
                c.tasks.filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }.map { (w.startDay, c.name, $0) }
            }
        }
    }

    /// The task with this ID anywhere saved (or on screen), with its week and card.
    func byID(_ id: UUID?) -> (week: DayKey, card: String, task: ChecklistTask)? {
        guard let id else { return nil }
        var all = s.weeks
        if let viewed = s.selectedWeek, !all.contains(where: { $0.id == viewed.id }) { all.append(viewed) }
        for w in all { for c in w.categories { if let t = c.tasks.first(where: { $0.id == id }) { return (w.startDay, c.name, t) } } }
        return nil
    }

    func describe(_ t: ChecklistTask) -> String {
        let rep = t.dateRepeat.map { "\($0)" } ?? "-"
        let goal = t.taskType == .goal ? " goal \(t.goalTarget.map { "\($0)" } ?? "-") days \(t.goalWeekdays ?? []) open \(t.goalOpenWeekdays ?? []) prog \(t.goalDayProgress ?? []) daysTask \(t.isDaysTask) met \(t.goalIsComplete)" : ""
        return "“\(t.title)” \(t.taskType) \(t.mode) \(t.isCompleted ? "✓" : "○") date \(t.expiresOn?.description ?? "-") rep \(rep)/\(t.dateRepeatWeek.map(String.init) ?? "-")/\(t.dateRepeatDay.map(String.init) ?? "-") shows \(t.dateRepeatShows?.rawValue ?? "-") asks \(t.asksHideUntil == true) late \(t.isPastDue == true) day \(t.dayOfWeek.map(String.init) ?? "-") time \(t.timeOfDay.map(String.init) ?? "-") alert \(t.alertMinutesBefore.map(String.init) ?? "-") items \(t.subtasks.map(\.title)) copy \(t.carriedFrom != nil || t.repeatsFrom != nil)\(goal)"
    }

    /// Every task in the saved weeks from last week on, for the log.
    func dump(_ label: String) {
        guard live else { return }
        let from = s.weekStartDay(containing: phone.clock.now).adding(days: -7)
        print("RUTH \(phone.today) DUMP \(label) (week on screen \(s.selectedWeek?.startDay.description ?? "?"), firstWeekday \(s.firstWeekday), pending skips \(s.pendingSkips.count))")
        for w in s.weeks.sorted(by: { $0.startDay < $1.startDay }) where w.startDay >= from {
            for c in w.categories where !c.tasks.isEmpty {
                for t in c.tasks { print("   \(w.startDay) \(c.name): \(describe(t))") }
            }
            for sk in w.skippedTasks ?? [] { print("   \(w.startDay) SKIPPED “\(sk.task.title)”") }
        }
        for r in s.expiryReminders.sorted(by: { $0.day < $1.day }) { print("   REMINDER \(r.day) \(r.time / 60):\(String(format: "%02d", r.time % 60)) \(r.title)") }
        for a in s.timeAlerts { print("   ALERT \(a.day) at \(s.calendar.dateComponents([.month, .day, .hour, .minute], from: a.moment)) “\(a.title)”") }
    }

    /// The order of a card's tasks in each saved week from `from` on, for the log.
    func orders(_ card: String, from: DayKey) {
        guard live else { return }
        for w in s.weeks.sorted(by: { $0.startDay < $1.startDay }) where w.startDay >= from {
            let names = w.categories.first { $0.name == card }?.tasks.map { "\($0.title)\($0.expiresOn.map { "@\($0.month)/\($0.day)" } ?? "")" } ?? []
            print("RUTH ORDER \(card) week of \(w.startDay): \(names)")
        }
        if let viewed = s.selectedWeek {
            let preview = s.previewWeek(for: phone.clock.weeks(1, from: s.selectedDate))
            let names = preview.categories.first { $0.name == card }?.tasks.map { "\($0.title)\($0.expiresOn.map { "@\($0.month)/\($0.day)" } ?? "")" } ?? []
            print("RUTH ORDER \(card) preview after \(viewed.startDay): \(names)")
        }
    }

    /// Hide Until's pop-up (ContentView's `hideUntilAsker`, no Cancel), answered as soon as the
    /// screen is calm, as Ruth would: 1 Week Before for bills and errands, Don't Hide for bridge.
    func answerPopUps(_ label: String) {
        var count = 0
        while let q = s.hideUntilQuestion, count < 10 {
            count += 1
            let wantsAlways = q.title.lowercased().contains("bridge")
            let choice: RepeatShows = wantsAlways && q.choices.contains(.always) ? .always
                : q.choices.contains(.weekBefore) ? .weekBefore : q.choices[0]
            let moved = s.setHideUntil(categoryID: q.categoryID, taskID: q.taskID, choice)
            log("\(label): Hide “\(q.title)” Until… [\(q.choices.map(\.rawValue).joined(separator: ", "))] → \(choice.rawValue)\(moved ? " (moved)" : "")")
        }
    }

    func tick(_ card: String, _ t: ChecklistTask?) {
        guard let t else { if live { Issue.record("nothing to tick in \(card)") }; return }
        s.toggleTask(categoryID: phone.cardID(card), taskID: t.id)
    }

    /// In the week on screen: the task of that name in that card, dated `date` if given.
    func task(_ card: String, _ prefix: String, on date: DayKey? = nil) -> ChecklistTask? {
        phone.tasks(card).first { $0.title.lowercased().hasPrefix(prefix.lowercased()) && (date == nil || $0.expiresOn == date) }
    }

    func calendarLine(_ monday: DayKey) -> String {
        let w = phone.calendarWeek(of: monday)
        return "rings \(w.days.sorted().map { "\($0.month)/\($0.day)" }) chips \(w.cards.map { "\($0.name)(\($0.dates.count))" })"
    }

    // MARK: Scenario 1: her monthly life typed, Thu Jan 7 → Thu Feb 4, 2100

    func s1() {
        for (name, symbol) in [("Health", "heart"), ("Church", "building.columns"), ("Home", "house")] where !phone.hasCard(name) {
            s.addCategory(name: name, symbol: symbol)
        }
        // Retired: the bottom bar's Edit ▸ a card's delete badge (CategoryCard → deleteCategory).
        for name in ["Work", "Study"] where phone.hasCard(name) { s.deleteCategory(phone.cardID(name)) }
        step("S1.1 cards: + Health, Church, Home; − Work, Study")

        let council = phone.smartAdd("church council 2nd and 4th tuesday", in: "Church")
        kept("church council 2nd and 4th tuesday", council, "S1.2"); answerPopUps("S1.2")
        step("S1.2 council by ✨")
        let bridge = phone.pressReturn("bridge club the 1st & 3rd thursday", in: "Church")
        kept("bridge club the 1st & 3rd thursday", bridge, "S1.3"); answerPopUps("S1.3")
        step("S1.3 bridge by Return")
        let refill = phone.smartAdd("refill blood pressure pills every 90 days", in: "Health")
        kept("refill blood pressure pills every 90 days", refill, "S1.4")
        let refillAsked = byID(refill?.id)?.task.asksHideUntil == true
        answerPopUps("S1.4")
        step("S1.4 refill by ✨")
        let hair = phone.smartAdd("hair appointment every 6 weeks", in: "Errands")
        kept("hair appointment every 6 weeks", hair, "S1.5"); answerPopUps("S1.5")
        step("S1.5 hair by ✨")
        let water = phone.smartAdd("pay water bill every 3 months", in: "Errands")
        kept("pay water bill every 3 months", water, "S1.6"); answerPopUps("S1.6")
        step("S1.6 water bill by ✨")
        // (By Return it's a plain checkbox with no date: Repro "Return doesn't read …". She uses ✨.)
        let rent = phone.smartAdd("pay rent first of every month", in: "Errands")
        kept("pay rent first of every month", rent, "S1.7"); answerPopUps("S1.7")
        step("S1.7 rent by ✨")
        let garden = phone.pressReturn("water garden mon thu", in: "Home")
        kept("water garden mon thu", garden, "S1.8"); answerPopUps("S1.8")
        step("S1.8 water garden by Return")
        let grandson = phone.smartAdd("call grandson every sunday", in: "Home")
        kept("call grandson every sunday", grandson, "S1.9"); answerPopUps("S1.9")
        step("S1.9 call grandson by ✨")
        dump("after typing")

        // Each repeat's kind and number, and each first date (every N starts one period on).
        let c = byID(council?.id)?.task, b = byID(bridge?.id)?.task, r = byID(refill?.id)?.task
        let h = byID(hair?.id)?.task, w = byID(water?.id)?.task, rn = byID(rent?.id)?.task
        expect(c?.dateRepeat == .monthlyWeekday && c?.dateRepeatWeek == 24 && c?.expiresOn == day(2100, 1, 12),
               "council: two a month (24) from Tue Jan 12, got \(c.map(describe) ?? "nothing")")
        expect(b?.dateRepeat == .monthlyWeekday && b?.dateRepeatWeek == 13 && b?.expiresOn == day(2100, 1, 7),
               "bridge: two a month (13) from today, Thu Jan 7 (its soonest on or after today), got \(b.map(describe) ?? "nothing")")
        expect(r?.dateRepeat == .everyDays && r?.dateRepeatWeek == 90 && r?.expiresOn == day(2100, 4, 7),
               "refill: every 90 days, first Apr 7, got \(r.map(describe) ?? "nothing")")
        expect(refillAsked, "refill (every 90 days) should have asked Hide Until (three choices from 60 days)")
        expect(h?.dateRepeat == .everyDays && h?.dateRepeatWeek == 42 && h?.expiresOn == day(2100, 2, 18),
               "hair: every 6 weeks (42 days), first Feb 18, got \(h.map(describe) ?? "nothing")")
        expect(w?.dateRepeat == .everyMonths && w?.dateRepeatWeek == 3 && w?.expiresOn == day(2100, 4, 7),
               "water bill: every 3 months, first Apr 7, got \(w.map(describe) ?? "nothing")")
        expect(rn?.dateRepeat == .monthly && rn?.expiresOn == day(2100, 2, 1),
               "rent: Every Month from Feb 1, got \(rn.map(describe) ?? "nothing")")
        // Hide Until 1 Week Before moved each to the week its date comes back in.
        expect(byID(refill?.id)?.week == day(2100, 3, 29), "refill hidden until the week of Mar 29, is in \(byID(refill?.id)?.week.description ?? "-")")
        expect(byID(hair?.id)?.week == day(2100, 2, 8), "hair hidden until the week of Feb 8, is in \(byID(hair?.id)?.week.description ?? "-")")
        expect(byID(rent?.id)?.week == day(2100, 1, 25), "rent hidden until the week of Jan 25, is in \(byID(rent?.id)?.week.description ?? "-")")

        // The drop-down's Later.
        let later = s.comingUp(after: phone.week)
        log("Later: \(later.map { "\($0.task.title) \($0.task.expiresOn?.description ?? "-")" })")
        for (name, date) in [("Pay rent", day(2100, 2, 1)), ("Hair appointment", day(2100, 2, 18)), ("Refill", day(2100, 4, 7)),
                             ("Pay water bill", day(2100, 4, 7))] {
            expect(later.contains { $0.task.title.lowercased().hasPrefix(name.lowercased()) && $0.task.expiresOn == date },
                   "the drop-down's Later lacks “\(name)” on \(date)")
        }

        // The Weeks calendar for the next eight weeks: council's two Tuesdays, bridge's two Thursdays.
        let tuesdays = [day(2100, 1, 12), day(2100, 1, 26), day(2100, 2, 9), day(2100, 2, 23)]
        let thursdays = [day(2100, 1, 21), day(2100, 2, 4), day(2100, 2, 18)]
        for k in 0..<9 {
            let monday = day(2100, 1, 4).adding(days: 7 * k)
            let week = phone.calendarWeek(of: monday)
            log("calendar week of \(monday): \(calendarLine(monday))")
            for d in tuesdays + thursdays where d >= monday && d <= monday.adding(days: 6) {
                expect(week.days.contains(d), "the Weeks calendar has no ring on \(d) (council 2nd & 4th Tue / bridge 1st & 3rd Thu), week of \(monday): \(calendarLine(monday))")
            }
        }
        step("S1.10 Later and the Weeks calendar looked at")

        // Her water bill's real due date is Jan 20 (the paper bill): she searches "water", opens
        // it (its week), and sets Jan 20 in its calendar, Every 3 Months kept (the menu's `.every`).
        if let hit = phone.search("water bill").first {
            phone.open(hit)
            log("search “water bill” opened the week of \(s.selectedWeek?.startDay.description ?? "-")")
            phone.setDate("Pay water", in: "Errands", day(2100, 1, 20), repeats: .everyMonths, repeatWeek: 3)
            answerPopUps("S1.11")
            step("S1.11 water bill's date set to Jan 20, from its week")
            phone.viewToday()
        } else {
            expect(false, "search “water bill” found nothing")
        }
        log("water bill now: \(everywhere("pay water").map { "\($0.week) \($0.card) \(describe($0.task))" })")
        step("S1.11b back on this week")
        let waterNow = everywhere("pay water")
        expect(waterNow.contains { $0.task.expiresOn == day(2100, 1, 20) && $0.week <= day(2100, 1, 18) },
               "the water bill dated Jan 20 should be in a week up to its date's (Jan 18), got \(waterNow.map { "\($0.week) \($0.task.expiresOn?.description ?? "-")" })")
        if waterNow.isEmpty {
            // Gone (Repro "re-dated before the week Hide Until moved it to"): she types it again.
            // (Typed with its date, "pay water bill jan 20 every 3 months", it's named "pay water bill
            // jan 20" and dated Apr 7: the lab's last line.) So the words again, Don't Hide this time,
            // and the date set in this week's calendar.
            let again = phone.smartAdd("pay water bill every 3 months", in: "Errands")
            kept("pay water bill every 3 months", again, "S1.11c")
            if let q = s.hideUntilQuestion, q.choices.contains(.always) { _ = s.setHideUntil(categoryID: q.categoryID, taskID: q.taskID, .always) }
            phone.setDate("Pay water", in: "Errands", day(2100, 1, 20), repeats: .everyMonths, repeatWeek: 3)
            answerPopUps("S1.11c")
            log("water bill typed again: \(byID(again?.id).map { "\($0.week) \(describe($0.task))" } ?? "nothing")")
            step("S1.11c water bill typed again, Don't Hide, dated Jan 20 here")
        }
        // Bridge today: she went.
        tick("Church", task("Church", "bridge", on: day(2100, 1, 7)))
        step("S1.12 bridge Jan 7 ticked")

        phone.pass(days: 4)                      // Mon Jan 11
        step("S1.13 Mon Jan 11")
        phone.pass(days: 1)                      // Tue Jan 12: council
        tick("Church", task("Church", "church council", on: day(2100, 1, 12)))
        step("S1.14 council Jan 12 ticked")
        phone.pass(days: 6)                      // Mon Jan 18
        dump("Jan 18")
        step("S1.15 Mon Jan 18")
        phone.pass(days: 3)                      // Thu Jan 21: bridge; the water bill went by on Jan 20 unpaid
        tick("Church", task("Church", "bridge", on: day(2100, 1, 21)))
        let lateWater = task("Errands", "pay water", on: day(2100, 1, 20))
        log("water bill on Jan 21: \(lateWater.map(describe) ?? "gone")")
        expect(lateWater != nil && lateWater!.isOverdue(today: phone.today),
               "S4: the water bill, every 3 months, unpaid past Jan 20, should stay, late, as a bill does; got \(lateWater.map(describe) ?? "gone")")
        step("S1.16 Thu Jan 21, water bill unpaid since Jan 20")
        phone.pass(days: 4)                      // Mon Jan 25: rent comes back
        expect(task("Errands", "pay rent") != nil, "rent (Feb 1, 1 Week Before) isn't in the week of Jan 25")
        expect(task("Errands", "pay water", on: day(2100, 1, 20)) != nil, "S4: the unpaid water bill didn't carry into the week of Jan 25")
        step("S1.17 Mon Jan 25")
        phone.pass(days: 1)                      // Tue Jan 26: council
        tick("Church", task("Church", "church council", on: day(2100, 1, 26)))
        step("S1.18 council Jan 26 ticked")
        phone.pass(days: 6)                      // Mon Feb 1: rent day, she pays it
        tick("Errands", task("Errands", "pay rent", on: day(2100, 2, 1)))
        step("S1.19 rent paid Feb 1")
        phone.pass(days: 3)                      // Thu Feb 4: bridge
        tick("Church", task("Church", "bridge", on: day(2100, 2, 4)))
        dump("Feb 4")
        orders("Errands", from: day(2100, 1, 4))
        orders("Church", from: day(2100, 1, 4))
        step("S1.20 Thu Feb 4, bridge ticked")
        expect(task("Errands", "pay water", on: day(2100, 1, 20))?.isOverdue(today: phone.today) == true,
               "S4: on Feb 4 the water bill unpaid since Jan 20 should still be here, late")
        phone.relaunch()
        step("S1.21 relaunch")
    }

    // MARK: Scenario 2: VoiceOver skips, Thu Feb 4 → Thu Feb 25

    func s2() {
        for name in ["Water garden", "Call grandson"] {
            if let t = phone.find(name, in: "Home"), t.mode != .repeating { phone.pickMode(.repeating, name, in: "Home") }
        }
        log("Home: \(phone.tasks("Home").map(describe))")
        step("S2.1 Water garden and Call grandson Repeating")

        // (a) S1: a Skip waiting for VoiceOver, then Settings ▸ Week ▸ Sunday, then Confirm.
        phone.startSkip("Call grandson", in: "Home", voiceOver: true)
        step("S2.2 Call grandson's Skip waits (VoiceOver)")
        phone.setSundayWeeks(true)
        log("after Sunday weeks: week on screen \(phone.week.startDay), pending \(s.pendingSkips.map { "\($0.weekStart)" })")
        step("S2.3 Settings ▸ Week ▸ Sunday while it waits")
        // Since the fixes (2026-12-12) the switch makes a waiting Skip first: Confirm only if it waits.
        if s.pendingSkips.contains(where: { $0.taskID == phone.find("Call grandson", in: "Home")?.id }) {
            phone.confirmSkip("Call grandson", in: "Home")
        }
        let stillThere = phone.find("Call grandson", in: "Home")
        log("after Confirm: Call grandson \(stillThere.map(describe) ?? "skipped"), skipped \(phone.week.skippedTasks?.map(\.task.title) ?? [])")
        // A Sunday task's skip keeps its day across the switch (`keepSkipsAfterWeekShift`):
        // Sunday Feb 7 is in the week of Feb 7 now, which has it skipped, and this week, whose
        // Sunday was Jan 31, has it back.
        let feb7 = s.weeks.first { $0.startDay == day(2100, 2, 7) } ?? s.previewWeek(for: phone.clock.weeks(1, from: phone.clock.now))
        let skippedOnItsDay = feb7.skippedTasks?.contains { $0.task.title == "Call grandson" } == true
        log("week of \(feb7.startDay) skipped \(feb7.skippedTasks?.map(\.task.title) ?? [])")
        expect(stillThere == nil || skippedOnItsDay, "S1: Confirm on Call grandson's Skip after the week-start switch didn't skip it: it's still in the week of \(phone.week.startDay), and not skipped in the week of its Sunday")
        step("S2.4 Confirm")

        // (b) S2: a Skip waits on a task in a card she then deletes from the bottom bar's Edit.
        _ = phone.addTyped("Chair yoga", in: "Fitness", mode: .repeating)
        step("S2.5 Chair yoga, Repeating, in Fitness")
        phone.startSkip("Chair yoga", in: "Fitness", voiceOver: true)
        step("S2.6 Chair yoga's Skip waits")
        s.deleteCategory(phone.cardID("Fitness"))
        log("after deleting Fitness: pending \(s.pendingSkips.map { "\($0.taskID)" })")
        expect(s.pendingSkips.isEmpty, "S2: deleting Fitness left Chair yoga's Skip waiting with no card or task")
        step("S2.7 Fitness deleted while the Skip waits")
        phone.undo()
        log("after Undo: Fitness \(phone.hasCard("Fitness")), pending \(s.pendingSkips.count)")
        step("S2.8 the delete's Undo")
        if phone.hasCard("Fitness"), s.pendingSkips.contains(where: { $0.taskID == phone.find("Chair yoga", in: "Fitness")?.id }) {
            phone.confirmSkip("Chair yoga", in: "Fitness")
        }
        step("S2.9 Confirm on Chair yoga (if it still waits)")
        // Back to Monday weeks: her church week reads Monday to Sunday.
        phone.setSundayWeeks(false)
        step("S2.10 Settings ▸ Week ▸ Monday")

        // (e) S5: the council, Repeating, skipped in the week of its 2nd Tuesday (Feb 9).
        phone.pass(days: 4)                      // Mon Feb 8
        dump("Feb 8")
        step("S2.11 Mon Feb 8")
        if let c = task("Church", "church council") {
            log("council on Feb 8: \(describe(c))")
            phone.pickMode(.repeating, c.title, in: "Church")
            step("S2.12 council made Repeating")
            phone.startSkip(c.title, in: "Church", voiceOver: true)
            phone.confirmSkip(c.title, in: "Church")
            step("S2.13 council skipped, week of its 2nd Tuesday")
        } else {
            expect(false, "no council in the week of Feb 8 (its 2nd Tuesday, Feb 9)")
        }
        let preview = s.previewWeek(for: phone.clock.weeks(1, from: phone.clock.now))
        log("week of Feb 15 as previewed: Church \(preview.categories.first { $0.name == "Church" }?.tasks.map(describe) ?? [])")

        // (c) S3: Sunday evening, a Skip waiting; she falls asleep with the app open, past midnight.
        phone.pass(days: 6, hour: 20)            // Sun Feb 14, 8 PM
        step("S2.14 Sun Feb 14, 8 PM")
        phone.startSkip("Call grandson", in: "Home", voiceOver: true)
        // And Water garden by a sighted helper at 11:59:57 PM: its 5 real seconds outlive the
        // store's week (the store's day changes at midnight while the countdown runs on).
        phone.startSkip("Water garden", in: "Home")
        step("S2.15 two Skips waiting, Sunday night")
        let lastWeek = phone.week.startDay
        phone.passWhileOpen(hours: 5)            // Mon Feb 15, 1 AM, app on screen
        let old = s.weeks.first { $0.startDay == lastWeek }
        log("after midnight: week on screen \(phone.week.startDay), week of \(lastWeek) skipped \(old?.skippedTasks?.map(\.task.title) ?? []), Home there \(old?.categories.first { $0.name == "Home" }?.tasks.map(\.title) ?? [])")
        expect(old?.skippedTasks?.contains { $0.task.title.hasPrefix("Call grandson") } == true,
               "S3: Call grandson's waiting Skip (week of \(lastWeek)) was dropped at midnight: the week isn't marked skipped")
        expect(old?.skippedTasks?.contains { $0.task.title.hasPrefix("Water garden") } == true,
               "S3: Water garden's counting Skip (week of \(lastWeek)) was dropped at midnight: the week isn't marked skipped")
        if let roll = phone.store.weekRollUp() {
            log("Last Week: done \(roll.done.map(\.task.title)) left \(roll.leftBehind.map(\.task.title)) goals \(roll.goals.map(\.task.title))")
        }
        step("S2.16 Mon Feb 15, 1 AM, app open across midnight")

        // (d) Undo on one, Confirm on another.
        phone.pass(days: 0, hour: 9)
        phone.startSkip("Water garden", in: "Home", voiceOver: true)
        phone.undoSkip("Water garden", in: "Home")
        expect(phone.find("Water garden", in: "Home") != nil, "Undo on Water garden's Skip took it away")
        step("S2.17 Water garden: Skip, Undo")
        phone.startSkip("Call grandson", in: "Home", voiceOver: true)
        phone.confirmSkip("Call grandson", in: "Home")
        expect(phone.find("Call grandson", in: "Home") == nil, "Confirm on Call grandson's Skip left it in the week")
        step("S2.18 Call grandson: Skip, Confirm")
        let council15 = phone.tasks("Church").filter { $0.title.lowercased().hasPrefix("church council") }
        log("council in the week of Feb 15: \(council15.map(describe))")
        expect(council15.contains { $0.expiresOn == day(2100, 2, 23) },
               "S5: the council skipped in its 2nd Tuesday's week should come back for its 4th Tuesday (Feb 23) in the week of Feb 15; got \(council15.map(describe))")

        phone.pass(days: 7)                      // Mon Feb 22
        let council22 = phone.tasks("Church").filter { $0.title.lowercased().hasPrefix("church council") }
        expect(council22.contains { $0.expiresOn == day(2100, 2, 23) }, "S5: no council for Feb 23 in its own week; got \(council22.map(describe))")
        dump("Feb 22")
        step("S2.19 Mon Feb 22")
        phone.pass(days: 1)                      // Tue Feb 23
        tick("Church", task("Church", "church council", on: day(2100, 2, 23)))
        step("S2.20 council Feb 23 ticked")
        phone.pass(days: 2)                      // Thu Feb 25
        let ahead = s.previewWeek(for: phone.clock.weeks(1, from: phone.clock.now))
        log("week of Mar 1 as previewed: Church \(ahead.categories.first { $0.name == "Church" }?.tasks.map(describe) ?? [])")
        let march = everywhere("church council").filter { $0.task.expiresOn == day(2100, 3, 9) }
        log("council for Mar 9 saved: \(march.map { "\($0.week)" }); calendar week of Mar 8: \(calendarLine(day(2100, 3, 8)))")
        expect(!march.isEmpty || phone.calendarWeek(of: day(2100, 3, 8)).days.contains(day(2100, 3, 9)),
               "S5: next month's council (Tue Mar 9) is nowhere: not saved, no ring")
        step("S2.21 Thu Feb 25")
        phone.relaunch()
        step("S2.22 relaunch")
    }

    // MARK: Scenario 3: days tasks and a daily alarm, Thu Feb 25 → Sun Mar 7

    func s3() {
        let walk = phone.smartAdd("walk every day at 9am", in: "Health")
        kept("walk every day at 9am", walk, "S3.1"); answerPopUps("S3.1")
        log("walk: \(byID(walk?.id).map { describe($0.task) } ?? "nothing")")
        let w = byID(walk?.id)?.task
        expect(w?.isDaysTask == true && w?.timeOfDay == 9 * 60, "walk every day at 9am should be a days task at 9:00, got \(w.map(describe) ?? "nothing")")
        expect(w?.goalOpenWeekdays.map(Set.init) == Set([5, 6, 7, 1]), "walk set up on Thursday should count Thu–Sun this week, got open \(w?.goalOpenWeekdays ?? [])")
        step("S3.1 walk every day at 9am by ✨")
        // Water garden's goal editor: Time 7:00 AM, Alert at the time, Save Goal (`setTime`).
        phone.setTime("Water garden", in: "Home", 7 * 60, alert: 0)
        step("S3.2 water garden's Time 7 AM in its goal editor")
        dump("Feb 25 set up")

        // Ticks: today (Thu); then the days she walked before setting it up (faint dots).
        phone.tick("Walk", in: "Health", weekday: 5)
        step("S3.3 walk Thu ticked")
        for weekday in [2, 3, 4] { phone.tick("Walk", in: "Health", weekday: weekday) }
        let walkNow = phone.find("Walk", in: "Health")
        log("walk after faint ticks: \(walkNow.map(describe) ?? "-")")
        expect(walkNow?.goalIsComplete == false,
               "walk set up Thursday counts only Thu–Sun (`goalOpenWeekdays`), but ticking Mon–Wed (faint, before set-up) met the week's goal on Thursday: \(walkNow.map(describe) ?? "-")")
        let walkAlerts = phone.alerts.filter { $0.title.lowercased().hasPrefix("walk") }
        log("walk alerts: \(walkAlerts.map { "\($0.day)" })")
        for d in [day(2100, 2, 26), day(2100, 2, 27), day(2100, 2, 28)] {
            expect(walkAlerts.contains { $0.day == d }, "no 9 AM walk alarm on \(d), a day she hasn't walked yet (the faint days met the goal)")
        }
        step("S3.4 walk Mon–Wed ticked (faint, before set-up)")
        phone.tick("Walk", in: "Health", weekday: 3)
        step("S3.5 walk Tue unticked")
        // Water garden: Thursday's dot; alerts only on her days.
        phone.tick("Water garden", in: "Home", weekday: 5)
        let gardenAlerts = phone.alerts.filter { $0.title.lowercased().hasPrefix("water garden") }
        log("garden alerts: \(gardenAlerts.map { "\($0.day)" })")
        for a in gardenAlerts {
            let wd = s.calendar.component(.weekday, from: a.day.date(in: s.calendar))
            expect(wd == 2 || wd == 5, "a water garden alarm on \(a.day), not a Monday or Thursday")
        }
        expect(gardenAlerts.contains { $0.day == day(2100, 3, 1) }, "no 7 AM water garden alarm on Mon Mar 1")
        step("S3.6 water garden Thu ticked; alerts on Mon/Thu only")

        phone.pass(days: 1, hour: 8)             // Fri Feb 26, 8 AM
        let fri = phone.alerts.filter { $0.title.lowercased().hasPrefix("walk") }
        log("Fri 8 AM walk alerts: \(fri.map { "\($0.day) \(s.calendar.dateComponents([.hour, .minute], from: $0.moment))" })")
        expect(fri.contains { $0.day == day(2100, 2, 26) }, "no walk alarm at 9 this Friday morning")
        phone.tick("Walk", in: "Health", weekday: 6)
        expect(!phone.alerts.contains { $0.title.lowercased().hasPrefix("walk") && $0.day == day(2100, 2, 26) },
               "Friday's walk alarm still comes after Friday's dot was ticked")
        step("S3.7 Fri: walk ticked, its alarm goes")
        phone.pass(days: 1, hour: 10)            // Sat
        phone.tick("Walk", in: "Health", weekday: 7)
        step("S3.8 Sat walk ticked")
        phone.pass(days: 1, hour: 18)            // Sun Feb 28, evening: no walk today
        step("S3.9 Sun, no walk")

        // Mon Mar 1: a new week, Last Week by itself; rent paid; Water garden skipped this week.
        let roll = phone.pass(days: 1, hour: 8)
        if let roll {
            let wr = roll.goals.first { $0.task.title.lowercased().hasPrefix("walk") }?.task
            log("Last Week: goals \(roll.goals.map { "\($0.task.title) days \($0.task.goalDaysMet)/\($0.task.goalDaysNeeded) met \($0.task.goalWasMet)" }) done \(roll.done.map(\.task.title))")
            expect(wr != nil, "Last Week doesn't list the walk among its goals")
        } else {
            expect(false, "Last Week didn't open on Monday Mar 1")
        }
        let walkMon = phone.find("Walk", in: "Health")
        log("walk Mar 1: \(walkMon.map(describe) ?? "-")")
        expect(walkMon != nil && (walkMon?.goalDayProgress ?? []).allSatisfy { $0 == 0 } && walkMon?.goalOpenWeekdays == nil,
               "this week's walk should start empty with every day open, got \(walkMon.map(describe) ?? "-")")
        step("S3.10 Mon Mar 1, Last Week")
        tick("Errands", task("Errands", "pay rent", on: day(2100, 3, 1)))
        step("S3.11 March rent paid")
        phone.startSkip("Water garden", in: "Home", voiceOver: true)
        phone.confirmSkip("Water garden", in: "Home")
        let skippedAlerts = phone.alerts.filter { $0.title.lowercased().hasPrefix("water garden") }
        log("garden alerts in its skipped week: \(skippedAlerts.map { "\($0.day)" })")
        expect(!skippedAlerts.contains { $0.day == day(2100, 3, 4) }, "a water garden alarm on Thu Mar 4, the week it's skipped")
        step("S3.12 Water garden skipped this week (rain all week)")
        phone.tick("Walk", in: "Health", weekday: 2)
        step("S3.13 walk Mon ticked")
        phone.pass(days: 3, hour: 8)             // Thu Mar 4
        let gardenNext = phone.alerts.filter { $0.title.lowercased().hasPrefix("water garden") }
        log("Thu Mar 4 garden alerts: \(gardenNext.map { "\($0.day)" })")
        expect(gardenNext.contains { $0.day == day(2100, 3, 8) }, "Water garden's Mon Mar 8 alarm doesn't come back the week after its skip")
        step("S3.14 Thu Mar 4")
        phone.pass(days: 3, hour: 19)            // Sun Mar 7, evening, packing
        dump("Mar 7")
        step("S3.15 Sun Mar 7")
        phone.relaunch()
        step("S3.16 relaunch")
    }

    // MARK: Scenario 4: away Mar 8 → Mar 29 over DST, then to mid-April

    func s4() {
        phone.pass(days: 1, hour: 7)             // Mon Mar 8, 7 AM, before the train
        let before = phone.alerts.filter { $0.title.lowercased().hasPrefix("walk") }
        log("walk alarms as she leaves: \(before.map { "\($0.day) \(s.calendar.dateComponents([.hour, .minute], from: $0.moment))" })")
        expect(before.allSatisfy { s.calendar.component(.hour, from: $0.moment) == 9 }, "a walk alarm not at 9 AM local (DST Mar 14)")
        expect(before.contains { $0.day == day(2100, 3, 14) }, "no walk alarm on Sun Mar 14 (DST day)")
        orders("Errands", from: day(2100, 3, 1))
        orders("Church", from: day(2100, 3, 1))
        step("S4.1 Mon Mar 8, leaving")
        let roll = phone.pass(days: 21, hour: 12) // Mon Mar 29, noon
        if let roll { log("Last Week (since \(roll.weekStart), break \(roll.isSinceBreak)): left \(roll.leftBehind.map { "\($0.task.title) \($0.task.expiresOn?.description ?? "")" }) back \(roll.backOn.map { "\($0.value)" })") }
        dump("Mar 29 back")
        orders("Errands", from: day(2100, 3, 22))
        orders("Church", from: day(2100, 3, 22))
        let bridge = phone.tasks("Church").filter { $0.title.lowercased().hasPrefix("bridge") }
        expect(bridge.contains { $0.expiresOn == day(2100, 4, 1) }, "bridge's next (Thu Apr 1, 1st Thursday) isn't in the week of Mar 29: \(bridge.map(describe))")
        let council = everywhere("church council").filter { $0.task.expiresOn.map { $0 >= phone.today } ?? false }
        expect(council.contains { $0.task.expiresOn == day(2100, 4, 13) } || phone.calendarWeek(of: day(2100, 4, 12)).days.contains(day(2100, 4, 13)),
               "the council's next after the gap should be Tue Apr 13 (2nd Tuesday): \(council.map { "\($0.week) \(describe($0.task))" })")
        let refill = phone.tasks("Health").filter { $0.title.lowercased().hasPrefix("refill") }
        expect(refill.contains { $0.expiresOn == day(2100, 4, 7) }, "the refill (Apr 7, 1 Week Before) isn't in the week of Mar 29: \(refill.map(describe))")
        let hair = phone.tasks("Errands").filter { $0.title.lowercased().hasPrefix("hair") }
        expect(hair.contains { $0.expiresOn == day(2100, 4, 1) }, "hair's next (Feb 18 + 6 weeks = Apr 1) isn't in the week of Mar 29: \(hair.map(describe))")
        let rent = phone.tasks("Errands").filter { $0.title.lowercased().hasPrefix("pay rent") }
        expect(rent.contains { $0.expiresOn == day(2100, 4, 1) }, "April's rent isn't in the week of Mar 29: \(rent.map(describe))")
        let water = phone.tasks("Errands").filter { $0.title.lowercased().hasPrefix("pay water") }
        log("water bill on return: \(water.map(describe))")
        expect(water.contains { $0.expiresOn == day(2100, 1, 20) && $0.isOverdue(today: phone.today) },
               "S4: the water bill unpaid since Jan 20 should still be here, late, after the gap: \(water.map(describe))")
        let walkAlerts = phone.alerts.filter { $0.title.lowercased().hasPrefix("walk") }
        log("walk alarms on return: \(walkAlerts.map { "\($0.day) \(s.calendar.dateComponents([.hour, .minute], from: $0.moment))" })")
        expect(walkAlerts.count >= 6 && walkAlerts.allSatisfy { s.calendar.component(.hour, from: $0.moment) == 9 },
               "after three weeks away the walk should alarm at 9 AM EDT each day from tomorrow (back at noon): \(walkAlerts.map { "\($0.day)" })")
        step("S4.2 Mon Mar 29, back")
        // She pays the water bill at last.
        if let w = water.first(where: { $0.expiresOn == day(2100, 1, 20) }) { tick("Errands", w) }
        step("S4.3 water bill paid (late)")
        let waterNext = everywhere("pay water").filter { !$0.task.isCompleted }
        log("water bill after paying: \(waterNext.map { "\($0.week) \(describe($0.task))" }); calendar Apr 19: \(calendarLine(day(2100, 4, 19)))")
        expect(waterNext.contains { $0.task.expiresOn == day(2100, 4, 20) } || phone.calendarWeek(of: day(2100, 4, 19)).days.contains(day(2100, 4, 20)),
               "the water bill's next (Apr 20) is nowhere after paying January's")
        phone.pass(days: 3, hour: 15)            // Thu Apr 1: bridge, rent, hair
        tick("Church", task("Church", "bridge", on: day(2100, 4, 1)))
        tick("Errands", task("Errands", "pay rent", on: day(2100, 4, 1)))
        tick("Errands", task("Errands", "hair", on: day(2100, 4, 1)))
        step("S4.4 Thu Apr 1: bridge, rent, hair done")
        phone.pass(days: 4)                      // Mon Apr 5
        orders("Errands", from: day(2100, 3, 22))
        orders("Church", from: day(2100, 3, 22))
        dump("Apr 5")
        step("S4.5 Mon Apr 5")
        phone.pass(days: 2)                      // Wed Apr 7: refill
        tick("Health", task("Health", "refill", on: day(2100, 4, 7)))
        step("S4.6 refill picked up Apr 7")
        phone.pass(days: 5)                      // Mon Apr 12
        let council12 = phone.tasks("Church").filter { $0.title.lowercased().hasPrefix("church council") }
        expect(council12.contains { $0.expiresOn == day(2100, 4, 13) }, "no council for Tue Apr 13 in its week: \(council12.map(describe))")
        orders("Errands", from: day(2100, 3, 29))
        orders("Church", from: day(2100, 3, 29))
        dump("Apr 12")
        step("S4.7 Mon Apr 12")
        phone.pass(days: 3)                      // Thu Apr 15: bridge
        tick("Church", task("Church", "bridge", on: day(2100, 4, 15)))
        step("S4.8 Thu Apr 15, bridge")
        phone.relaunch()
        step("S4.9 relaunch")
    }
}

@MainActor
@Suite(.serialized)
struct PersonaRuthTests {
    @Test("Ruth's monthly life typed: two a month, every N, Hide Until, bills, the Weeks calendar (F1×F7, F2×Hide Until, F2×bills)")
    func scenario1() {
        let life = RuthLife()
        life.live = true
        life.s1()
        life.phone.checkEverySurvivesRelaunch("S1 end")
        print("RUTH S1 steps checked: \(life.stepsChecked)")
    }

    @Test("Ruth's VoiceOver skips: Sunday weeks, a card deleted, midnight with the app open, two a month skipped (F4×O1, F4×O10, F4×midnight, F4×F1)")
    func scenario2() {
        let life = RuthLife()
        life.s1()
        life.live = true
        life.s2()
        life.phone.checkEverySurvivesRelaunch("S2 end")
        print("RUTH S2 steps checked: \(life.stepsChecked)")
    }

    @Test("Ruth's days tasks and a daily alarm: faint dots, alerts on met days, a skipped week, Last Week (F5×O9, F6×N3, F5×F4)")
    func scenario3() {
        let life = RuthLife()
        life.s1(); life.s2()
        life.live = true
        life.s3()
        life.phone.checkEverySurvivesRelaunch("S3 end")
        print("RUTH S3 steps checked: \(life.stepsChecked)")
    }

    @Test("Ruth away three weeks over DST, then to mid-April: next dates after a gap, card order, alarms (F1/F2×gap, F3, F6×O7)")
    func scenario4() {
        let life = RuthLife()
        life.s1(); life.s2(); life.s3()
        life.live = true
        life.s4()
        life.phone.checkEverySurvivesRelaunch("S4 end")
        print("RUTH S4 steps checked: \(life.stepsChecked)")
    }

    /// Each of Ruth's lines, typed every way on a fresh phone on Jan 7: ✨, Return, and the model's
    /// two shapes (the words back as a checkbox; a list of the parts, or a goal of 9 for the walk).
    @Test("Ruth's lines typed every way: ✨, Return, the model's shapes (F1, F2, F5, F6, Diaz)")
    func linesTypedEveryWay() {
        struct Line { let text: String; let card: String; let check: (ChecklistTask) -> Bool; let want: String }
        let d = { (m: Int, day: Int) in DayKey(year: 2100, month: m, day: day) }
        let lines: [Line] = [
            Line(text: "church council 2nd and 4th tuesday", card: "Church",
                 check: { $0.dateRepeat == .monthlyWeekday && $0.dateRepeatWeek == 24 && $0.expiresOn == d(1, 12) && $0.taskType == .checkbox }, want: "two a month 24 from Jan 12, a checkbox"),
            Line(text: "bridge club the 1st & 3rd thursday", card: "Church",
                 check: { $0.dateRepeat == .monthlyWeekday && $0.dateRepeatWeek == 13 && $0.expiresOn == d(1, 7) && $0.taskType == .checkbox }, want: "two a month 13 from Jan 7, a checkbox"),
            Line(text: "refill blood pressure pills every 90 days", card: "Health",
                 check: { $0.dateRepeat == .everyDays && $0.dateRepeatWeek == 90 && $0.expiresOn == d(4, 7) }, want: "every 90 days from Apr 7"),
            Line(text: "hair appointment every 6 weeks", card: "Errands",
                 check: { $0.dateRepeat == .everyDays && $0.dateRepeatWeek == 42 && $0.expiresOn == d(2, 18) }, want: "every 42 days from Feb 18"),
            Line(text: "pay water bill every 3 months", card: "Errands",
                 check: { $0.dateRepeat == .everyMonths && $0.dateRepeatWeek == 3 && $0.expiresOn == d(4, 7) && $0.taskType == .checkbox }, want: "every 3 months from Apr 7"),
            Line(text: "pay rent first of every month", card: "Errands",
                 check: { $0.dateRepeat == .monthly && $0.expiresOn == d(2, 1) && $0.taskType == .checkbox }, want: "Every Month from Feb 1"),
            Line(text: "walk every day at 9am", card: "Health",
                 check: { $0.isDaysTask && $0.timeOfDay == 540 && $0.alertMinutesBefore != nil }, want: "a days task at 9:00 with an alert"),
            Line(text: "water garden mon thu", card: "Home",
                 check: { $0.isDaysTask && Set($0.goalWeekdays ?? []) == [2, 5] }, want: "a days task on Mon, Thu"),
            Line(text: "call grandson every sunday", card: "Home",
                 check: { $0.dayOfWeek == 1 && $0.mode == .repeating && $0.taskType == .checkbox }, want: "a Repeating checkbox on Sunday"),
            Line(text: "pay water bill jan 20 every 3 months", card: "Errands",
                 check: { $0.dateRepeat == .everyMonths && $0.dateRepeatWeek == 3 && $0.expiresOn == d(1, 20) && !$0.title.lowercased().contains("jan") }, want: "every 3 months from Jan 20, named without the date"),
            Line(text: "pay water bill quarterly", card: "Errands",
                 check: { $0.dateRepeat == .everyMonths && $0.dateRepeatWeek == 3 && $0.expiresOn == d(4, 7) }, want: "every 3 months from Apr 7"),
        ]
        let plain: (String) -> ParsedTask = { ParsedTask(title: $0) }
        func listModel(_ name: String, _ items: [String]) -> (String) -> ParsedTask {
            { _ in var p = ParsedTask(title: name, type: .list); p.items = items; return p }
        }
        let walkGoal: (String) -> ParsedTask = { _ in var p = ParsedTask(title: "Walk every day", type: .goal); p.goalTarget = 9; return p }
        var ways: [(String, String, (LogicPhone, String, String) -> (id: UUID, weekStart: DayKey)?)] = []
        for line in lines {
            ways.append((line.text, "✨", { $0.smartAdd($1, in: $2) }))
            ways.append((line.text, "Return", { $0.pressReturn($1, in: $2) }))
        }
        for (text, name, items) in [("church council 2nd and 4th tuesday", "Church council", ["2nd", "4th tuesday"]),
                                    ("bridge club the 1st & 3rd thursday", "Bridge club", ["1st", "3rd thursday"])] {
            ways.append((text, "✨ model: words back", { $0.smartAdd($1, in: $2, model: plain) }))
            ways.append((text, "✨ model: list of parts", { $0.smartAdd($1, in: $2, model: listModel(name, items)) }))
        }
        ways.append(("walk every day at 9am", "✨ model: words back", { $0.smartAdd($1, in: $2, model: plain) }))
        ways.append(("walk every day at 9am", "✨ model: goal of 9", { $0.smartAdd($1, in: $2, model: walkGoal) }))
        for (text, way, add) in ways {
            let line = lines.first { $0.text == text }!
            let phone = LogicPhone(clock: TestClock(2100, 1, 7, timeZone: "America/New_York"))
            for (name, symbol) in [("Health", "heart"), ("Church", "building.columns"), ("Home", "house")] { phone.store.addCategory(name: name, symbol: symbol) }
            let placed = add(phone, text, line.card)
            phone.checkKept(typed: text, placed, "Typed “\(text)” by \(way)")
            let found = placed.flatMap { p in
                (phone.store.weeks + [phone.week]).first { $0.startDay == p.weekStart }?.categories.flatMap(\.tasks).first { $0.id == p.id }
            }
            let asked = found?.asksHideUntil == true
            print("RUTH LAB “\(text)” by \(way): \(found.map { "“\($0.title)” \($0.taskType) \($0.mode) date \($0.expiresOn?.description ?? "-") rep \($0.dateRepeat.map { "\($0)" } ?? "-")/\($0.dateRepeatWeek.map(String.init) ?? "-") day \($0.dayOfWeek.map(String.init) ?? "-") time \($0.timeOfDay.map(String.init) ?? "-") alert \($0.alertMinutesBefore.map(String.init) ?? "-") goal \($0.goalTarget.map { "\($0)" } ?? "-") days \($0.goalWeekdays ?? []) items \($0.subtasks.map(\.title)) asks \(asked) bill \($0.staysUntilPaid) deadline \($0.staysUntilDone)" } ?? "nothing")")
            #expect(found.map(line.check) == true, "“\(text)” by \(way) should be \(line.want), got \(found.map { "“\($0.title)” \($0.taskType) \($0.mode) \($0.expiresOn?.description ?? "-") \($0.dateRepeat.map { "\($0)" } ?? "-")/\($0.dateRepeatWeek.map(String.init) ?? "-")" } ?? "nothing")")
            phone.checkEvery("Typed “\(text)” by \(way)")
        }
    }

    // MARK: Minimal repros

    private static func d(_ m: Int, _ day: Int) -> DayKey { DayKey(year: 2100, month: m, day: day) }
    private func allTasks(_ phone: LogicPhone, _ prefix: String) -> [(DayKey, ChecklistTask)] {
        phone.store.weeks.flatMap { w in w.categories.flatMap(\.tasks).filter { $0.title.lowercased().hasPrefix(prefix) }.map { (w.startDay, $0) } }
    }

    @Test("Repro: a bill Hide Until moved to a later week, re-dated there to a day before that week, is gone from every week")
    func reproRedatedAfterHideUntilVanishes() {
        let phone = LogicPhone(clock: TestClock(2100, 1, 7, timeZone: "America/New_York"))   // Thu
        let placed = phone.smartAdd("pay rent first of every month", in: "Errands")           // Feb 1, Every Month
        #expect(phone.store.setHideUntil(categoryID: phone.cardID("Errands"), taskID: placed!.id, .weekBefore))  // → week of Jan 25
        phone.view(Self.d(1, 28))                                     // its week, where it now is
        phone.setDate("pay rent", in: "Errands", Self.d(1, 15), repeats: .monthly)  // the landlord's new day
        let rightAfter = allTasks(phone, "pay rent")
        phone.viewToday()
        let back = allTasks(phone, "pay rent")
        #expect(!back.isEmpty, "rent re-dated to Jan 15 from the week of Jan 25 is in no week (right after Set: \(rightAfter.map { "\($0.0) \($0.1.expiresOn?.description ?? "-")" }))")
    }

    @Test("Repro: Settings ▸ Week ▸ Sunday while a Skip waits (VoiceOver), then Confirm: nothing is skipped")
    func reproSkipThroughWeekStartSwitch() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 4, timeZone: "America/New_York"))   // Thu
        _ = phone.addTyped("Call grandson", in: "Errands", mode: .repeating)
        phone.startSkip("Call grandson", in: "Errands", voiceOver: true)
        phone.setSundayWeeks(true)
        // Since the fixes (2026-12-12) the switch makes the waiting Skip first.
        if phone.store.pendingSkips.contains(where: { $0.taskID == phone.find("Call grandson", in: "Errands")?.id }) {
            phone.confirmSkip("Call grandson", in: "Errands")
        }
        #expect(phone.find("Call grandson", in: "Errands") == nil, "Confirm after the switch left “Call grandson” in the week: the Skip kept the old week's first day")
    }

    @Test("Repro: a card deleted while one of its tasks' Skip waits leaves the Skip pending")
    func reproSkipOfDeletedCard() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 4, timeZone: "America/New_York"))
        _ = phone.addTyped("Chair yoga", in: "Fitness", mode: .repeating)
        phone.startSkip("Chair yoga", in: "Fitness", voiceOver: true)
        phone.store.deleteCategory(phone.cardID("Fitness"))
        #expect(phone.store.pendingSkips.isEmpty, "a Skip still waits for a task whose card is gone")
    }

    @Test("Repro: a card deleted and brought back by Undo, then its task's Skip confirmed: the task isn't back the week after")
    func reproSkipAfterCardUndo() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 4, timeZone: "America/New_York"))
        _ = phone.addTyped("Chair yoga", in: "Fitness", mode: .repeating)
        phone.startSkip("Chair yoga", in: "Fitness", voiceOver: true)
        phone.store.deleteCategory(phone.cardID("Fitness"))
        phone.undo()
        // Since the fixes (2026-12-12) the delete makes the waiting Skip first, and Undo brings
        // the card back with it skipped.
        if phone.store.pendingSkips.contains(where: { $0.taskID == phone.find("Chair yoga", in: "Fitness")?.id }) {
            phone.confirmSkip("Chair yoga", in: "Fitness")
        }
        let next = phone.store.previewWeek(for: phone.clock.weeks(1, from: phone.clock.now))
        let fitness = next.categories.first { $0.name == "Fitness" }
        #expect(fitness?.tasks.contains { $0.title == "Chair yoga" } == true,
                "the week after has \(fitness.map { "Fitness with \($0.tasks.map(\.title))" } ?? "no Fitness"); dismissed \(next.dismissedCarryOvers ?? []) \(next.dismissedRepeating ?? [])")
        // The same without the delete and Undo, for comparison.
        let plain = LogicPhone(clock: TestClock(2100, 2, 4, timeZone: "America/New_York"))
        _ = plain.addTyped("Chair yoga", in: "Fitness", mode: .repeating)
        plain.skip("Chair yoga", in: "Fitness")
        let plainNext = plain.store.previewWeek(for: plain.clock.weeks(1, from: plain.clock.now))
        #expect(plainNext.categories.first { $0.name == "Fitness" }?.tasks.contains { $0.title == "Chair yoga" } == true,
                "without the delete: the week after has no Chair yoga either")
    }

    @Test("Check: a Repeating task added and skipped while next week is saved is back there once that week is viewed (invariant 20 on the raw saved week)")
    func checkSkipWithSavedLaterWeek() {
        let phone = LogicPhone(clock: TestClock(2100, 1, 7, timeZone: "America/New_York"))   // Thu
        let rent = phone.smartAdd("pay rent first of every month", in: "Errands")             // Feb 1
        _ = phone.store.setHideUntil(categoryID: phone.cardID("Errands"), taskID: rent!.id, .weekBefore)  // saves the week of Jan 25
        phone.pass(days: 11)                                           // Mon Jan 18: next week (Jan 25) is saved
        _ = phone.addTyped("Chair yoga", in: "Fitness", mode: .repeating)
        phone.skip("Chair yoga", in: "Fitness")
        let raw = phone.store.weeks.first { $0.startDay == Self.d(1, 25) }?.categories.first { $0.name == "Fitness" }?.tasks.map(\.title) ?? []
        phone.view(weeksAhead: 1)
        let seen = phone.tasks("Fitness").map(\.title)
        print("RUTH CHECK saved later week: raw \(raw), viewed \(seen)")
        #expect(seen.contains("Chair yoga"), "the week after the skip, viewed, has no Chair yoga")
    }

    @Test("Repro: a Skip waiting (VoiceOver) on Sunday night, the app open past midnight: the skip is lost")
    func reproSkipAcrossMidnightOpen() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 14, hour: 20, timeZone: "America/New_York"))   // Sun 8 PM
        _ = phone.addTyped("Call grandson", in: "Errands", mode: .repeating)
        phone.startSkip("Call grandson", in: "Errands", voiceOver: true)
        phone.passWhileOpen(hours: 5)                                  // Mon 1 AM, new week
        let last = phone.store.weeks.first { $0.startDay == Self.d(2, 8) }
        #expect(last?.skippedTasks?.contains { $0.task.title == "Call grandson" } == true,
                "the week of Feb 8 doesn't hold the skip: it still has \(last?.categories.first { $0.name == "Errands" }?.tasks.map(\.title) ?? [])")
        #expect(phone.store.weekRollUp()?.done.contains { $0.task.title == "Call grandson" } != true)
    }

    @Test("Repro: a days task set up Thursday, the days before ticked (faint dots): the week's goal is met, and Friday–Sunday's alarms go")
    func reproFaintDotsMeetTheGoal() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 25, timeZone: "America/New_York"))   // Thu
        _ = phone.smartAdd("walk every day at 9am", in: "Fitness")
        for weekday in [2, 3, 4, 5] { phone.tick("Walk", in: "Fitness", weekday: weekday) }   // Mon–Wed faint, Thu today
        let walk = phone.find("Walk", in: "Fitness")
        #expect(walk?.goalIsComplete == false, "met with \(walk?.goalDaysMet ?? 0) of \(walk?.goalDaysNeeded ?? 0) days, open \(walk?.goalOpenWeekdays ?? [])")
        #expect(phone.alerts.contains { $0.title == "Walk" && $0.day == Self.d(2, 26) }, "no 9 AM walk alarm on Friday")
    }

    @Test("Repro: a carried task made Repeating and skipped comes back to the same week at the next week change")
    func reproSkippedCopyCarriedBack() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 4, timeZone: "America/New_York"))   // Thu
        _ = phone.addTyped("Clean gutters", in: "Errands")             // Carry Over
        phone.pass(days: 4)                                            // Mon Feb 8: carried
        phone.pickMode(.repeating, "Clean gutters", in: "Errands")
        phone.skip("Clean gutters", in: "Errands")
        #expect(phone.find("Clean gutters", in: "Errands") == nil)
        phone.view(weeksAhead: 1)
        phone.viewToday()
        #expect(phone.find("Clean gutters", in: "Errands") == nil, "skipped “Clean gutters” is back in this week after a swipe to next week and back")
    }

    @Test("Repro: a two-a-month meeting typed by Smart Add (Carry Over) stays, late, after its day")
    func reproTwoAMonthStaysLate() {
        let phone = LogicPhone(clock: TestClock(2100, 1, 7, timeZone: "America/New_York"))   // Thu
        _ = phone.smartAdd("church council 2nd and 4th tuesday", in: "Appointments")   // Tue Jan 12
        phone.pass(days: 6)                                            // Wed Jan 13
        // Since the fixes (2026-12-12, pick 16a): it runs out on its day as a One-Time task does,
        // shown as ran out for the rest of its week (not late), and is gone from the week after.
        let late = phone.tasks("Appointments").filter { $0.expiresOn == Self.d(1, 12) && $0.isOverdue(today: phone.today) }
        #expect(late.isEmpty, "Jan 12's council is late on Jan 13 (\(late.map { "\($0.mode)" })): two a month “runs out on its day”")
        phone.pass(days: 5)                                            // Mon Jan 18
        let left = phone.tasks("Appointments").filter { $0.expiresOn == Self.d(1, 12) }
        #expect(left.isEmpty, "Jan 12's council is still here the week after (\(left.map { "\($0.mode)" }))")
        #expect(phone.tasks("Appointments").contains { $0.expiresOn == Self.d(1, 26) }, "no council for Jan 26")
    }

    @Test("Repro: Return doesn't read “first of every month” (✨ does): the rent is a plain checkbox")
    func reproReturnFirstOfEveryMonth() {
        let phone = LogicPhone(clock: TestClock(2100, 1, 7, timeZone: "America/New_York"))
        let placed = phone.pressReturn("pay rent first of every month", in: "Errands")
        let t = phone.tasks("Errands").first { $0.id == placed?.id }
        #expect(t?.dateRepeat == .monthly && t?.expiresOn == Self.d(2, 1), "Return made “\(t?.title ?? "-")”, date \(t?.expiresOn?.description ?? "none"), repeat \(t?.dateRepeat.map { "\($0)" } ?? "none")")
    }
}
