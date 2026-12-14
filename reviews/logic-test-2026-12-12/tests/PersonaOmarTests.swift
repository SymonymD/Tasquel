//
//  PersonaOmarTests.swift
//  TasquelTests
//
//  /logic-test, 2026-12-07, on Tasquel 1.3 (release-1.3 at f52ac0e plus uncommitted work).
//  Omar's weeks through the store. The harness is shared and not to be changed:
//  LogicTestHarness.swift (LogicPhone: the phone, pass(days:), comeBack(), fly(to:), relaunch(),
//  pressReturn, addTyped, smartAdd(model:), check) and LogicTest13Harness.swift (1.3's controls,
//  check13, checkAll, checkAllSurvivesRelaunch, checkKept). Your own helpers go in this file,
//  inside `private extension LogicPhone` or `OmarLife`, so another tester's file can run beside it.
//

import Testing
import Foundation
@testable import Tasquel

/// Omar's life as one timeline: each scenario replays the ones before it (checks off, so a
/// failure is reported once, by the scenario it belongs to) and then lives its own steps with
/// checks on. Day one: noon, Mon Nov 30, 2099, New York.
@MainActor
final class OmarLife {
    let phone = LogicPhone(clock: TestClock(2099, 11, 30))
    var live = false
    var s: ChecklistStore { phone.store }

    /// After every step: every invariant (only while this scenario is the live one).
    func step(_ name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkAll(name, sourceLocation: sourceLocation) }
    }
    func expect(_ ok: Bool, _ message: @autoclosure () -> String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { #expect(ok, "\(message())", sourceLocation: sourceLocation) }
    }
    func log(_ text: String) { if live { print("OMAR \(phone.today): \(text)") } }

    /// The viewed week, card by card, for the log.
    func dump(_ label: String) {
        guard live else { return }
        var out = "OMAR \(phone.today) [\(label)] week of \(phone.week.startDay)\(s.isCurrentWeek(phone.week) ? " (this week)" : "")\n"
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
    func dumpAlerts() {
        guard live else { return }
        print("OMAR \(phone.today) alerts: " + s.timeAlerts.map { "\($0.day) \($0.moment) \($0.title)\($0.id.hasPrefix("snooze|") ? " (snoozed)" : "")" }.joined(separator: "; "))
    }

    // MARK: Omar's own helpers

    var p: LogicPhone { phone }
    /// The card as shown: pinned first, then the rest, each in saved order.
    func order(_ card: String) -> [String] { p.card(card).orderedTasks(firstWeekday: s.firstWeekday).map(\.title) }
    func saved(_ start: DayKey) -> Week? { s.weeks.first { $0.startDay == start } }
    /// Every task in the saved week of `start` in the same line as `id`, with its card.
    func copies(of id: UUID, in start: DayKey) -> [(card: String, task: ChecklistTask)] {
        let lines = TaskLines(s.weeks)
        let line = lines.first(of: id)
        return (saved(start)?.categories ?? []).flatMap { c in c.tasks.filter { lines.first(of: $0.id) == line }.map { (c.name, $0) } }
    }
    func named(_ title: String, in start: DayKey) -> [(card: String, task: ChecklistTask)] {
        (saved(start)?.categories ?? []).flatMap { c in c.tasks.filter { $0.title == title }.map { (c.name, $0) } }
    }
    func exact(_ title: String, in card: String) -> ChecklistTask? { p.tasks(card).first { $0.title == title } }
    var thisWeek: DayKey { s.weekStartDay(containing: p.clock.now) }
    func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { p.day(y, m, d) }

    // MARK: S1, packing lists pasted in (Mon Nov 30 → Sun Dec 6)

    func s1() {
        s.addCategory(name: "Move", symbol: "shippingbox")
        step("S1, step 1: Move card")
        let books = p.addTyped("Pack books", in: "Move")!
        let clothes = p.addTyped("Pack winter clothes", in: "Move")!
        s.setTaskPinned(categoryID: p.cardID("Move"), taskID: books.id, pinned: true)
        s.setTaskPinned(categoryID: p.cardID("Move"), taskID: clothes.id, pinned: true)
        p.addTyped("Label boxes", in: "Move")
        step("S1, step 2: two pinned, one single add")
        // Pasted from Notes: four lines, each after the one before (`submitTyped`, `lineAnchor`).
        var anchor: UUID? = nil
        for line in ["Bubble wrap", "Tape", "Kitchen box", "Bathroom bag"] {
            anchor = p.addTyped(line, in: "Move", after: anchor)?.id
        }
        step("S1, step 3: four lines pasted")
        log("Move after paste: \(order("Move"))")
        expect(Array(order("Move").dropFirst(2)) == ["Bubble wrap", "Tape", "Kitchen box", "Bathroom bag", "Label boxes"],
               "S1: pasted lines first among the unpinned, in pasted order: \(order("Move"))")
        p.addTyped("Return library books", in: "Move")
        step("S1, step 4: a single add after the paste")
        expect(order("Move").dropFirst(2).first == "Return library books", "S1: a later single add goes above the pasted ones: \(order("Move"))")
        // Pasted again, with a line already there: Tape.
        anchor = nil
        for line in ["Sharpies", "tape"] { anchor = p.addTyped(line, in: "Move", after: anchor)?.id }
        step("S1, step 5: a duplicate pasted")
        let dups = p.card("Move").duplicateTaskIDs
        expect(dups.count == 2, "S1: Tape and tape both marked Duplicate (\(dups.count))")
        s.keepDuplicates(categoryID: p.cardID("Move"), taskID: anchor!)
        step("S1, step 6: Keep Both")
        expect(p.card("Move").duplicateTaskIDs.isEmpty, "S1: Keep Both leaves no Duplicate mark")
        log("Move after second paste: \(order("Move"))")
        // Kitchen box becomes a list of what goes in it.
        let box = exact("Kitchen box", in: "Move")!
        s.updateTaskType(categoryID: p.cardID("Move"), taskID: box.id, type: .list)
        for item in ["Plates", "Mugs", "Pans", "Knives", "Spices"] { p.addItem(item, to: "Kitchen box", in: "Move") }
        step("S1, step 7: Kitchen box a list")
        p.pass(days: 1, hour: 19)  // Tue Dec 1, packing the kitchen
        step("S1, step 8: Tuesday")
        for item in ["Mugs", "Knives", "Plates"] { p.tickItem(item, of: "Kitchen box", in: "Move") }
        step("S1, step 9: three items checked")
        expect(p.shownItems("Kitchen box", in: "Move") == ["Pans", "Spices", "Plates", "Knives", "Mugs"],
               "S1: checked items last, latest first: \(p.shownItems("Kitchen box", in: "Move"))")
        p.uncheckAll("Kitchen box", in: "Move")
        step("S1, step 10: Uncheck All")
        expect(p.shownItems("Kitchen box", in: "Move") == ["Plates", "Mugs", "Pans", "Knives", "Spices"], "S1: Uncheck All puts items back in order")
        p.undo()
        step("S1, step 11: Undo the Uncheck All")
        expect(p.shownItems("Kitchen box", in: "Move") == ["Pans", "Spices", "Plates", "Knives", "Mugs"],
               "S1: Undo puts the checks and their order back: \(p.shownItems("Kitchen box", in: "Move"))")
        s.setSortsCheckedItems(false)
        step("S1, step 12: Sort Checked Items off")
        expect(p.shownItems("Kitchen box", in: "Move") == ["Plates", "Mugs", "Pans", "Knives", "Spices"], "S1: sort off shows saved order")
        p.tickItem("Pans", of: "Kitchen box", in: "Move")
        s.setSortsCheckedItems(true)
        step("S1, step 13: one more check, sort on again")
        expect(p.shownItems("Kitchen box", in: "Move") == ["Spices", "Pans", "Plates", "Knives", "Mugs"],
               "S1: a check made while sorting was off is still the latest: \(p.shownItems("Kitchen box", in: "Move"))")
        // The whole list checked by its own box, then one item unchecked.
        p.tick("Kitchen box", in: "Move")
        step("S1, step 14: the list checked off")
        log("Kitchen box checked: \(p.shownItems("Kitchen box", in: "Move")) numbers \(exact("Kitchen box", in: "Move")!.subtasks.map { "\($0.title)=\($0.checkNumber.map(String.init) ?? "-")" })")
        p.tickItem("Plates", of: "Kitchen box", in: "Move")
        step("S1, step 15: Plates unchecked again")
        p.closeCard("Move")
        step("S1, step 16: Move card closed")
        expect(exact("Kitchen box", in: "Move")!.isListFolded, "S1: closing the card folds Kitchen box")
        p.pass(days: 2, hour: 9)  // Thu Dec 3
        step("S1, step 17: Thursday, card reopened")
        expect(exact("Kitchen box", in: "Move")!.isListFolded, "S1: reopened, the list is still folded")
        p.pass(days: 3, hour: 20)  // Sun Dec 6
        step("S1, step 18: Sunday")
        dump("S1 end")
    }

    // MARK: S2, reorganizing cards with Move to… (Mon Dec 7 → Wed Dec 9)

    func s2() {
        p.pass(days: 1, hour: 8)  // Mon Dec 7
        step("S2, step 1: Monday Dec 7")
        let week = thisWeek
        let next = week.adding(days: 7)
        p.addTyped("Email landlord about deposit", in: "Errands")
        p.addTyped("Return router to Comcast", in: "Errands")
        let tapeID = p.addTyped("Buy packing tape", in: "Errands")!.id
        s.setTaskPinned(categoryID: p.cardID("Errands"), taskID: tapeID, pinned: true)
        p.addTyped("Call movers", in: "Errands", time: 10 * 60, alert: 15)
        step("S2, step 2: Errands filled, one pinned, one with a time")
        // Next week saved ahead, and the deposit email's copy there renamed.
        p.view(weeksAhead: 1)
        p.addTyped("Book freight elevator", in: "Move")
        step("S2, step 3: next week saved ahead")
        if let copy = p.task("Email landlord about deposit", in: "Errands") {
            s.renameTask(categoryID: p.cardID("Errands"), taskID: copy.id, newTitle: "Email landlord re: deposit")
        } else { expect(false, "S2: no copy of the deposit email next week") }
        step("S2, step 4: next week's copy renamed")
        p.viewToday()
        let deposit = exact("Email landlord about deposit", in: "Errands")!
        p.moveTo("Email landlord about deposit", from: "Errands", to: "Move")
        step("S2, step 5: deposit email moved to Move")
        let there = copies(of: deposit.id, in: next)
        log("next week after the move: \(there.map { "\($0.card): \($0.task.title)" })")
        expect(there.count == 1 && there.first?.card == "Move" && there.first?.task.title == "Email landlord re: deposit",
               "S2: the renamed (untouched) copy next week moves with it, keeping its name: \(there.map { "\($0.card): \($0.task.title)" })")
        // A pinned task into a card with two pins.
        p.moveTo("Buy packing tape", from: "Errands", to: "Move")
        step("S2, step 6: pinned tape moved into Move (two pins)")
        expect(exact("Buy packing tape", in: "Move")?.isPinned == false, "S2: arrives unpinned in a card with two pins")
        // Moving day: a normal card first, with a carry-over task, then made Just this week.
        s.addCategory(name: "Moving day", symbol: "truck.box")
        p.addTyped("Confirm movers", in: "Moving day")
        s.setCategoryThisWeekOnly(p.cardID("Moving day"), true)
        step("S2, step 7: Moving day made Just this week")
        expect(exact("Confirm movers", in: "Moving day")?.mode == .oneTime, "S2: Just this week makes its tasks One-Time")
        p.smartAdd("Movers arrive Saturday 8am", in: "Moving day")
        p.smartAdd("return U-Haul by Sunday 6pm", in: "Moving day")
        step("S2, step 8: Saturday's movers and Sunday's U-Haul")
        dumpAlerts()
        // A carry-over task moved into the Just this week card.
        p.moveTo("Return router to Comcast", from: "Errands", to: "Moving day")
        step("S2, step 9: router moved into Moving day")
        expect(exact("Return router to Comcast", in: "Moving day")?.mode == .oneTime, "S2: One-Time in a Just this week card")
        s.setCategoryThisWeekOnly(p.cardID("Moving day"), false)
        step("S2, step 10: Just this week off")
        let router = exact("Return router to Comcast", in: "Moving day")
        log("after Just this week off: router \(router.map { "\($0.mode)" } ?? "gone"), Confirm movers \(exact("Confirm movers", in: "Moving day").map { "\($0.mode)" } ?? "gone")")
        expect(exact("Confirm movers", in: "Moving day")?.mode == .carryOver, "S2: the card's own task gets Carry Over back")
        expect(router?.mode == .carryOver,
               "S2: the router, carry-over until moved into the Just this week card, gets Carry Over back as the card's own tasks do (it's \(router.map { "\($0.mode)" } ?? "gone"))")
        s.setCategoryThisWeekOnly(p.cardID("Moving day"), true)
        step("S2, step 11: Just this week on again")
        // A task moved out of the Just this week card.
        p.moveTo("Confirm movers", from: "Moving day", to: "Move")
        step("S2, step 12: Confirm movers moved out to Move")
        let confirm = exact("Confirm movers", in: "Move")
        log("Confirm movers out of Moving day: \(confirm.map { "\($0.mode), remembers \(String(describing: $0.modeBeforeThisWeekOnly))" } ?? "gone")")
        // A list with checked items moved (this week's copy has only what was left unchecked).
        for item in ["Bowls", "Glasses", "Cutting board"] { p.addItem(item, to: "Kitchen box", in: "Move") }
        for item in ["Glasses", "Plates", "Cutting board"] { p.tickItem(item, of: "Kitchen box", in: "Move") }
        step("S2, step 12b: kitchen items checked")
        let shownBefore = p.shownItems("Kitchen box", in: "Move")
        let numbersBefore = exact("Kitchen box", in: "Move")!.subtasks.map(\.checkNumber)
        p.moveTo("Kitchen box", from: "Move", to: "Errands")
        step("S2, step 13: Kitchen box moved to Errands")
        expect(p.shownItems("Kitchen box", in: "Errands") == shownBefore
               && exact("Kitchen box", in: "Errands")!.subtasks.map(\.checkNumber) == numbersBefore,
               "S2: a moved list keeps its checks and their order")
        // A task with a time and alert moved.
        let alertsBefore = p.alerts(for: "Call movers")
        p.moveTo("Call movers", from: "Errands", to: "Appointments")
        step("S2, step 14: Call movers moved to Appointments")
        let alertsAfter = p.alerts(for: "Call movers")
        expect(alertsBefore.map(\.moment) == alertsAfter.map(\.moment) && alertsBefore.map(\.line) == alertsAfter.map(\.line),
               "S2: a moved task's alerts stay (\(alertsBefore.count) → \(alertsAfter.count))")
        expect(alertsAfter.first?.body.contains("Appointments") ?? false, "S2: the alert names its new card: \(alertsAfter.first?.body ?? "none")")
        // Undo a move after a fold and a rename.
        p.moveTo("Kitchen box", from: "Errands", to: "Move")
        step("S2, step 15: Kitchen box back to Move")
        p.fold("Kitchen box", in: "Move", false)
        p.fold("Kitchen box", in: "Move", true)
        let boxID = exact("Kitchen box", in: "Move")!.id
        s.renameTask(categoryID: p.cardID("Move"), taskID: boxID, newTitle: "Kitchen boxes")
        step("S2, step 16: folded and renamed")
        p.undo()
        step("S2, step 17: Undo the move")
        let back = p.tasks("Errands").first { $0.id == boxID }
        log("after Undo: \(back.map { "Errands: \($0.title), folded \($0.isListFolded)" } ?? "not in Errands"); Move holds \(p.tasks("Move").contains { $0.id == boxID })")
        expect(back?.title == "Kitchen boxes" && back?.isListFolded == true,
               "S2: Undo puts Kitchen box back in Errands, keeping the rename and the fold made since")
        p.pass(days: 2, hour: 21)  // Wed Dec 9
        step("S2, step 18: Wednesday")
        dump("S2 end")
        p.view(weeksAhead: 1)
        dump("S2 end, next week")
        p.viewToday()
    }

    // MARK: S3, cancelling the old place's services (Wed Dec 9 → Tue Dec 15)

    func describe(_ t: ChecklistTask?) -> String {
        guard let t else { return "nothing" }
        return "“\(t.title)” \(t.mode) link \(t.link?.absoluteString ?? "none") offers \(t.offersCancelLink) date \(t.expiresOn.map(\.description) ?? "-") offered \(t.offeredDate.map { "\($0.day)" } ?? "-") time \(t.timeOfDay.map(String.init) ?? "-")"
    }

    func s3() {
        let next = thisWeek.adding(days: 7)
        let comcast = "Cancel Comcast internet before the 15th"
        var placed = p.pressReturn(comcast, in: "Errands")
        p.checkKept(typed: comcast, placed, "S3, step 1")
        step("S3, step 1: Comcast by Return")
        log("Comcast: \(describe(p.tasks("Errands").first { $0.id == placed?.id }))")
        placed = p.smartAdd("cancel spotify premium", in: "Errands")
        p.checkKept(typed: "cancel spotify premium", placed, "S3, step 2")
        step("S3, step 2: Spotify by ✨")
        let spotify = p.tasks("Errands").first { $0.id == placed?.id }
        log("Spotify: \(describe(spotify))")
        expect(spotify?.link != nil && CancelLink.isPage(spotify!.link!), "S3: cancel spotify premium gets Spotify's cancel page")
        placed = p.pressReturn("Cancel Planet Fitness membership", in: "Errands")
        step("S3, step 3: Planet Fitness by Return")
        expect(p.tasks("Errands").first { $0.id == placed?.id }?.offersCancelLink == true, "S3: Planet Fitness membership offers Add Cancel Link")
        placed = p.smartAdd("Cancel Hulu trial by Thursday", in: "Errands")
        p.checkKept(typed: "Cancel Hulu trial by Thursday", placed, "S3, step 4")
        step("S3, step 4: Hulu trial by Thursday")
        log("Hulu: \(describe(p.tasks("Errands").first { $0.id == placed?.id }))")
        placed = p.smartAdd("Cancel gym membership by Thursday", in: "Errands")
        step("S3, step 5: gym by Thursday")
        log("gym: \(describe(p.tasks("Errands").first { $0.id == placed?.id }))")
        // Next week (saved in S2) catches up, then ✕ on Planet Fitness's offer.
        p.view(weeksAhead: 1)
        p.viewToday()
        p.skipCancelLink("Cancel Planet Fitness", in: "Errands")
        step("S3, step 6: ✕ on Planet Fitness's offer")
        let pf = exact("Cancel Planet Fitness membership", in: "Errands")!
        let pfNext = copies(of: pf.id, in: next)
        expect(pfNext.allSatisfy { $0.task.skipsCancelLink } && !pfNext.isEmpty, "S3: next week's copy stops offering too (\(pfNext.count) copies)")
        // A cancel task moved.
        p.moveTo("cancel spotify premium", from: "Errands", to: "Move")
        step("S3, step 7: Spotify moved to Move")
        expect(exact("cancel spotify premium", in: "Move")?.link == spotify?.link, "S3: the moved cancel task keeps its page")
        // The same service twice in one card.
        let again = p.pressReturn("Cancel Spotify premium", in: "Move")
        step("S3, step 8: Spotify again")
        log("second Spotify: \(describe(p.tasks("Move").first { $0.id == again?.id }))")
        expect(p.card("Move").duplicateTaskIDs.count == 2, "S3: two Spotify cancels in one card are Duplicates (\(p.card("Move").duplicateTaskIDs.count))")
        // Search.
        for words in ["cancel", "comcast", "Spotify"] {
            let found = p.search(words)
            log("search “\(words)”: \(found.map { "\($0.item.task.title) [\($0.item.categoryName), \($0.item.weekStart.map(\.description) ?? "?")]" })")
        }
        expect(p.search("comcast").count == 2, "S3: “comcast” finds the cancel and the router, once each")
        // Saturday: the movers' alert, snoozed an hour, then Mark Done.
        p.pass(days: 3, hour: 7)  // Sat Dec 12
        step("S3, step 9: Saturday morning")
        dumpAlerts()
        if let movers = p.alerts(for: "Movers arrive").first {
            p.waitFor(movers)
            p.snooze(movers, hour: true)
            step("S3, step 10: movers' alert snoozed an hour")
            if let snoozed = p.alerts.first(where: { $0.id.hasPrefix("snooze|") && $0.line == movers.line }) {
                p.waitFor(snoozed)
                expect(p.markDone(snoozed), "S3: Mark Done on the snoozed alert checks the movers off")
                step("S3, step 11: Mark Done")
            } else { expect(false, "S3: no snoozed alert for the movers") }
        } else { expect(false, "S3: no alert for Movers arrive Saturday 8am") }
        dumpAlerts()
        // Sunday: the U-Haul's alert tapped.
        p.pass(days: 1, hour: 12)  // Sun Dec 13
        step("S3, step 12: Sunday")
        let uhaul = p.alerts.first { $0.title.lowercased().contains("u-haul") }
        expect(uhaul != nil, "S3: return U-Haul by Sunday 6pm has an alert today")
        if let uhaul {
            p.waitFor(uhaul)
            let lit = p.tapAlert(uhaul)
            expect(lit != nil, "S3: tapping the U-Haul alert finds the task")
            step("S3, step 13: U-Haul alert tapped")
            p.tick("return U-Haul", in: "Moving day")
            step("S3, step 14: U-Haul returned")
        }
        // Sunday 5pm: keys to the old landlord, a one-time task; Remind Me Tomorrow.
        let keys = p.smartAdd("Drop keys at old place 9pm", in: "Moving day")
        p.checkKept(typed: "Drop keys at old place 9pm", keys, "S3, step 14b")
        step("S3, step 14b: keys at 9pm")
        if let alert = p.alerts(for: "Drop keys at old place").first {
            p.waitFor(alert)
            p.snooze(alert, hour: false)
            step("S3, step 14c: Remind Me Tomorrow (Monday)")
            let again = p.alerts.filter { $0.id.hasPrefix("snooze|") && $0.line == alert.line }
            log("keys snoozed to Monday: \(again.map { "\($0.moment)" }); snoozes saved \(s.snoozedAlerts.count)")
            expect(!again.isEmpty, "S3: Remind Me Tomorrow on Sunday's one-time task comes Monday")
        } else { expect(false, "S3: no alert for Drop keys at old place 9pm") }
        // Monday: Last Week. Hulu and the gym ran out Thursday, not cancelled.
        let rollUp = p.pass(days: 1, hour: 9)  // Mon Dec 14
        step("S3, step 15: Monday Dec 14, Last Week")
        log("Last Week: left behind \(rollUp?.leftBehind.map { "\($0.task.title) (\($0.categoryName))" } ?? []); carried \(rollUp?.carriedOver.map(\.task.title) ?? [])")
        // A Carry Over date is a deadline: late, it carried over with its date (2026-12-12), so
        // these are Carried Over, not Left Behind, and there's nothing to Bring.
        for name in ["Cancel Hulu trial", "Cancel gym membership"] where rollUp?.carriedOver.contains(where: { $0.task.title.hasPrefix(name) }) != true {
            guard let rollUp, let item = rollUp.leftBehind.first(where: { $0.task.title.hasPrefix(name) }) else {
                expect(false, "S3: \(name) isn't in Last Week's Left Behind"); continue
            }
            let id = s.bringIntoCurrentWeek(categoryID: item.categoryID, taskID: item.id, fromWeekStarting: item.weekStart ?? rollUp.weekStart, mode: .carryOver)
            s.addedElsewhere = nil
            step("S3, step 16: Bring \(name)")
            let brought = p.tasks(item.categoryName).first { $0.id == id }
            log("brought: \(describe(brought))")
            expect(brought?.link == item.task.link, "S3: \(name) brought keeps its link")
            expect(brought?.expiresOn == nil, "S3: \(name) brought comes without its date")
        }
        for words in ["cancel", "comcast"] {
            log("search “\(words)” Dec 14: \(p.search(words).map { "\($0.item.task.title) [\($0.item.categoryName), \($0.item.weekStart.map(\.description) ?? "?")]" })")
        }
        p.pass(days: 1, hour: 9)  // Tue Dec 15
        step("S3, step 17: Tuesday")
        dump("S3 end")
    }

    // MARK: S4, planning January, then winter break (Tue Dec 15 → Mon Jan 11, 2100)

    func s4() {
        // Bathroom bag becomes a list before January is saved ahead.
        if let bag = exact("Bathroom bag", in: "Move") {
            s.updateTaskType(categoryID: p.cardID("Move"), taskID: bag.id, type: .list)
            for item in ["Toothbrush", "Razor", "Towels"] { p.addItem(item, to: "Bathroom bag", in: "Move") }
        }
        step("S4, step 1: Bathroom bag a list")
        let lease = p.smartAdd("sign lease 12/18 10am", in: "Errands")
        p.checkKept(typed: "sign lease 12/18 10am", lease, "S4, step 2")
        if let lease { s.setOfferedDate(categoryID: p.cardID("Errands"), taskID: lease.id) }
        step("S4, step 2: sublease signing Dec 18, 10am")
        log("sign lease: \(describe(p.tasks("Errands").first { $0.id == lease?.id }))")
        // January, saved ahead.
        p.view(weeksAhead: 3)  // week of Jan 4
        let newLease = p.smartAdd("Sign new lease 1/8 10am", in: "Move")
        if let newLease { s.setOfferedDate(categoryID: p.cardID("Move"), taskID: newLease.id) }
        step("S4, step 3: new lease Jan 8, saved ahead")
        log("new lease: \(describe(p.tasks("Move").first { $0.id == newLease?.id })) in week \(p.week.startDay)")
        p.view(weeksAhead: 4)
        p.addTyped("Unpack kitchen", in: "Move")
        p.view(weeksAhead: 5)
        p.addTyped("Change address at DMV", in: "Errands")
        p.viewToday()
        step("S4, step 4: January's weeks saved")
        let jan = [thisWeek.adding(days: 21), thisWeek.adding(days: 28), thisWeek.adding(days: 35)]
        let deposit = p.find("Email landlord", in: "Move")
        log("deposit this week: \(describe(deposit)); in January: \(jan.map { j in copies(of: deposit!.id, in: j).map { "\(j) \($0.card)" } })")
        p.moveTo("Email landlord", from: "Move", to: "Errands")
        step("S4, step 5: deposit email moved back to Errands")
        for j in jan {
            let there = copies(of: deposit!.id, in: j)
            expect(there.count == 1 && there.first?.card == "Errands", "S4: the deposit email's copy in the week of \(j) moves too: \(there.map(\.card))")
        }
        // In the week of Jan 4 (saved), Omar moves Book freight elevator's copy to Errands.
        p.view(weeksAhead: 3)
        let elevator = p.find("Book freight elevator", in: "Move")
        p.moveTo("Book freight elevator", from: "Move", to: "Errands")
        step("S4, step 5b: a copy moved in the week of Jan 4")
        let movedThere = elevator.map { copies(of: $0.id, in: jan[0]) } ?? []
        p.viewToday()
        p.view(weeksAhead: 3)
        let afterLook = elevator.map { copies(of: $0.id, in: jan[0]) } ?? []
        log("Jan 4 elevator: right after the move \(movedThere.map(\.card)), looked at again \(afterLook.map(\.card))")
        expect(afterLook.map(\.card) == ["Errands"], "S4: a task moved in a saved later week stays in its new card: \(afterLook.map(\.card))")
        p.viewToday()
        p.closeCard("Move")
        step("S4, step 6: Move closed (folds)")
        if let bag = exact("Bathroom bag", in: "Move") {
            for j in jan {
                let there = copies(of: bag.id, in: j)
                expect(there.allSatisfy { $0.task.isListFolded }, "S4: Bathroom bag folded in the week of \(j) too: \(there.map { "\($0.task.taskType) \($0.task.isListFolded)" })")
            }
        }
        // Christmas and New Year's looks, seen ahead.
        p.view(weeksAhead: 1)
        let xmas = p.holidayLook()
        p.view(weeksAhead: 2)
        let ny = p.holidayLook()
        p.viewToday()
        log("looks ahead: Christmas week \(String(describing: xmas)), New Year's week \(String(describing: ny))")
        expect(xmas.mark == .holidaySeason && xmas.cameo == .raccoon, "S4: Christmas week ahead has its look and the raccoon")
        expect(ny.mark == .newYear, "S4: New Year's week ahead has confetti")
        p.pass(days: 3, hour: 8)  // Fri Dec 18, leaving
        step("S4, step 7: Friday, off to his parents'")
        dumpAlerts()
        let rollUp = p.pass(days: 24, hour: 10)  // Mon Jan 11, 2100
        step("S4, step 8: back Jan 11")
        log("Last Week after the break: \(rollUp.map { "\($0.weekStart)…\($0.throughWeek) since break \($0.isSinceBreak); left behind \($0.leftBehind.map { "\($0.task.title) \($0.weekStart.map(\.description) ?? "")" }); carried \($0.carriedOver.map(\.task.title)); done \($0.done.map(\.task.title))" } ?? "didn't open")")
        expect(rollUp != nil, "S4: Last Week opens after the break")
        // Search: only in past weeks, only in later weeks.
        let movers = p.search("Movers arrive")
        expect(movers.count == 1 && movers.first?.item.weekStart == day(2099, 12, 7), "S4: “Movers arrive” (Dec 7 week only) found there: \(movers.map { $0.item.weekStart.map(\.description) ?? "?" })")
        let dmv = p.search("DMV")
        expect(dmv.count == 1 && dmv.first?.item.weekStart == day(2100, 1, 18), "S4: “DMV” (Jan 18 week only) found there: \(dmv.map { $0.item.weekStart.map(\.description) ?? "?" })")
        for words in ["lease", "deposit", "Bathroom"] {
            log("search “\(words)” Jan 11: \(p.search(words).map { "\($0.item.task.title) [\($0.item.categoryName), \($0.item.weekStart.map(\.description) ?? "?")]" })")
        }
        // A past week's result tapped; Move to… and closing cards there.
        if let hit = movers.first {
            p.open(hit)
            step("S4, step 9: a past week's result tapped")
            expect(p.week.startDay == day(2099, 12, 7), "S4: the screen goes to the week of Dec 7")
            let before = s.weeks
            p.moveTo("Movers arrive", from: "Moving day", to: "Move")
            expect(s.weeks == before, "S4: Move to… in a past week changes nothing")
            for card in p.week.categories { p.closeCard(card.name) }
            expect(s.weeks == before, "S4: closing cards in a past week folds nothing")
            step("S4, step 10: Move and close in a past week")
        }
        p.view(day(2099, 12, 23))
        let pastXmas = p.holidayLook()
        p.view(day(2099, 12, 30))
        let pastNY = p.holidayLook()
        p.viewToday()
        expect(pastXmas.mark == nil && pastXmas.cameo == nil && pastNY.mark == nil, "S4: holiday looks gone from those weeks once over: \(String(describing: pastXmas)) \(String(describing: pastNY))")
        step("S4, step 11: back to this week")
        dump("S4 end")
    }

    // MARK: S5, the same name twice (Mon Jan 11 → Mon Jan 25)

    func s5() {
        let next = thisWeek.adding(days: 7)
        let a = p.addTyped("Lease", in: "Move")!
        let b = p.addTyped("Lease", in: "Errands")!
        step("S5, step 1: Lease in Move and in Errands")
        p.view(weeksAhead: 1)
        if let copy = p.tasks("Move").first(where: { $0.title == "Lease" }) {
            s.renameTask(categoryID: p.cardID("Move"), taskID: copy.id, newTitle: "Lease paperwork")
        } else { expect(false, "S5: no copy of Move's Lease next week") }
        p.viewToday()
        step("S5, step 2: next week's copy renamed Lease paperwork")
        p.moveTo("Lease", from: "Move", to: "Errands")
        step("S5, step 3: Move's Lease moved into Errands, which has one")
        let leases = p.tasks("Errands").filter { $0.title == "Lease" }
        expect(leases.count == 2, "S5: two Leases in Errands")
        log("Errands' Leases duplicates: \(p.card("Errands").duplicateTaskIDs.count)")
        let nextA = copies(of: a.id, in: next), nextB = copies(of: b.id, in: next)
        log("next week: Move's line \(nextA.map { "\($0.card) \($0.task.title)" }), Errands' line \(nextB.map { "\($0.card) \($0.task.title)" })")
        expect(nextA.count == 1 && nextA.first?.card == "Errands" && nextA.first?.task.title == "Lease paperwork", "S5: the renamed copy moves with its task")
        expect(nextB.count == 1 && nextB.first?.card == "Errands", "S5: Errands' own Lease stays one copy")
        let found = p.search("lease")
        log("search “lease”: \(found.map { "\($0.item.task.title) [\($0.item.categoryName), \($0.item.weekStart.map(\.description) ?? "?")]" })")
        expect(found.filter { $0.item.weekStart == thisWeek && $0.item.task.title == "Lease" }.count == 2, "S5: both Leases found this week, once each")
        // A delete, then a search tap that unfolds a list, then Undo.
        p.delete("Unpack kitchen", in: "Move")
        step("S5, step 4: Unpack kitchen deleted")
        let box = p.tasks("Errands").first { $0.taskType == .list && $0.title.hasPrefix("Kitchen box") }
        if box != nil && !box!.isListFolded { p.fold(box!.title, in: "Errands", true) }
        let plates = p.search("Plates") + p.search("Bowls")
        log("search “Plates”: \(plates.map { "\($0.item.task.title) item \($0.matchedItem ?? "-") [\($0.item.weekStart.map(\.description) ?? "?")]" })")
        for hit in plates.reversed() { p.open(hit) }  // Plates (a past week's) last, after Bowls (this week's)
        step("S5, step 5: search taps, one opening the kitchen list")
        let deleteWeek = s.lastDelete?.week
        p.undo()
        if let deleteWeek, deleteWeek != p.week.startDay { p.view(deleteWeek) }  // `undoDelete`: back to the delete's week
        step("S5, step 6: Undo the delete")
        expect(p.find("Unpack kitchen", in: "Move") != nil, "S5: Undo brings Unpack kitchen back")
        let boxAfter = p.tasks("Errands").first { $0.id == box?.id }
        expect(boxAfter?.isListFolded == false, "S5: the list opened by the search tap stays open after Undo")
        p.relaunch()
        step("S5, step 7: relaunch")
        p.pass(days: 7, hour: 9)
        step("S5, step 8: Jan 18")
        p.pass(days: 7, hour: 9)
        step("S5, step 9: Jan 25")
        log("rating asks: \(p.ratingAsks)")
        // Settings ▸ App Icon: Notepad, then the Retro theme; then Match Theme.
        p.pickIcon(.notepad)
        s.setAppearance(.retro)
        expect(p.iconAskedFor == "AppIconNotepad", "S5: a picked icon stays through a theme change: \(p.iconAskedFor ?? "nil")")
        p.pickIcon(.matchTheme)
        expect(p.iconAskedFor == AppIconChoice.retroIconName, "S5: Match Theme in Retro asks for Retro's icon")
        p.relaunch()
        expect(p.iconAskedFor == AppIconChoice.retroIconName, "S5: the icon choice survives a relaunch")
        s.setAppearance(.system)
        step("S5, step 10: app icon picked")
        dump("S5 end")
    }
}

@MainActor
struct PersonaOmarTests {
    @Test("S1: Omar pastes packing lists into Move beside pinned tasks, checks a list, Uncheck All, Sort Checked Items")
    func scenario1() {
        let life = OmarLife()
        life.live = true
        life.s1()
        life.phone.checkAllSurvivesRelaunch("S1, end")
    }

    @Test("S2: Omar reorganizes with Move to…: saved next week, renamed copy, pins, Just this week, lists, alerts, Undo")
    func scenario2() {
        let life = OmarLife()
        life.s1()
        life.live = true
        life.s2()
        life.phone.checkAllSurvivesRelaunch("S2, end")
    }

    @Test("S3: Omar cancels the old place's services: cancel pages, offers, ✕, Move, run out, Bring, duplicates, search, alerts")
    func scenario3() {
        let life = OmarLife()
        life.s1(); life.s2()
        life.live = true
        life.s3()
        life.phone.checkAllSurvivesRelaunch("S3, end")
    }

    @Test("S4: Omar plans January ahead, moves and folds, leaves Dec 18, back Jan 11: Last Week, search, past weeks")
    func scenario4() {
        let life = OmarLife()
        life.s1(); life.s2(); life.s3()
        life.live = true
        life.s4()
        life.phone.checkAllSurvivesRelaunch("S4, end")
    }

    @Test("S5: Omar's two Leases: renamed copy, Move into a namesake, search, Undo after a search tap, relaunch")
    func scenario5() {
        let life = OmarLife()
        life.s1(); life.s2(); life.s3(); life.s4()
        life.live = true
        life.s5()
        life.phone.checkAllSurvivesRelaunch("S5, end")
    }
    // @Test("Omar's …: what happens, over which weeks")
    // func scenario1() {
    //     let life = OmarLife()
    //     life.live = true
    //     life.s1()
    //     life.phone.checkAllSurvivesRelaunch("S1, end")
    // }

    // MARK: Omar's lines, every way he types them

    @Test("Omar's typed lines by Return and ✨, in his spellings and Apple Intelligence's shapes: what each becomes")
    func typedLines() {
        let lines: [(String, [String])] = [
            ("Cancel Comcast internet before the 15th", ["cancel comcast internet before the 15th", "Cancel Comcast internet before Dec 15", "cancel Comcast internet by the 15th"]),
            ("cancel spotify premium", ["Cancel Spotify Premium", "cancel spotify premium today", "Cancel Spotify premium by Friday"]),
            ("sign lease 12/18 10am", ["sign lease 12/18 10 AM", "Sign lease 12/18 at 10", "sign lease 12/18 10:00am", "sign lease dec 18 10am"]),
            ("Movers arrive Saturday 8am", ["movers arrive sat 8am", "Movers arrive Saturday at 8", "Movers arrive Saturday 8:00 AM", "Movers arrive 8am Saturday"]),
            ("return U-Haul by Sunday 6pm", ["Return U-Haul by Sun 6pm", "return uhaul by sunday 6 PM", "return U-Haul by Sunday at 6", "return U-Haul Sunday by 6pm"]),
        ]
        func show(_ p: LogicPhone, _ placed: (id: UUID, weekStart: DayKey)?) -> String {
            guard let placed, let t = (p.store.weeks.first { $0.startDay == placed.weekStart })?.categories.flatMap(\.tasks).first(where: { $0.id == placed.id }) else { return "nothing" }
            return "“\(t.title)” \(t.taskType) \(t.mode) day \(t.dayOfWeek.map(String.init) ?? "-") date \(t.expiresOn.map(\.description) ?? "-") offered \(t.offeredDate.map { "\($0.day)" } ?? "-") time \(t.timeOfDay.map { "\($0 / 60):\(String(format: "%02d", $0 % 60))" } ?? "-") link \(t.link?.host() ?? "-") offersCancel \(t.offersCancelLink) items \(t.subtasks.map(\.title)) week \(placed.weekStart)"
        }
        for (line, spellings) in lines {
            for typed in [line] + spellings {
                for how in ["Return", "✨", "AI plain", "AI goal", "AI list", "AI repeating"] {
                    let p = LogicPhone(clock: TestClock(2099, 12, 7, hour: 9))
                    let placed: (id: UUID, weekStart: DayKey)?
                    switch how {
                    case "Return": placed = p.pressReturn(typed, in: "Errands")
                    case "✨": placed = p.smartAdd(typed, in: "Errands")
                    case "AI plain": placed = p.smartAdd(typed, in: "Errands", model: { ParsedTask(title: $0) })
                    case "AI goal":
                        placed = p.smartAdd(typed, in: "Errands", model: { words in
                            var t = ParsedTask(title: words.replacingOccurrences(of: #"\d+"#, with: "", options: .regularExpression).trimmingCharacters(in: .whitespaces), type: .goal, mode: .oneTime)
                            t.goalTarget = Double(words.split(separator: " ").compactMap { Int($0.filter(\.isNumber)) }.first ?? 1)
                            return t
                        })
                    case "AI list":
                        placed = p.smartAdd(typed, in: "Errands", model: { words in
                            let parts = words.split(separator: " ").map(String.init)
                            var t = ParsedTask(title: parts.prefix(2).joined(separator: " "), type: .list, mode: .oneTime)
                            t.items = Array(parts.dropFirst(2))
                            return t
                        })
                    default:
                        placed = p.smartAdd(typed, in: "Errands", model: { ParsedTask(title: $0, type: .checkbox, mode: .repeating) })
                    }
                    print("OMAR LINE [\(how)] “\(typed)” → \(show(p, placed))")
                    p.checkKept(typed: typed, placed, "Lines, \(how) “\(typed)”")
                    p.checkAll("Lines, \(how) “\(typed)”")
                }
            }
        }
    }

    // MARK: Repros

    @Test("Repro: a carry-over task moved into a Just this week card stays One-Time when the switch is turned off")
    func reproMovedIntoJustThisWeek() {
        let p = LogicPhone(clock: TestClock(2099, 11, 30))
        p.store.addCategory(name: "Moving day", symbol: "truck.box", thisWeekOnly: true)
        p.addTyped("Return router", in: "Errands")
        p.moveTo("Return router", from: "Errands", to: "Moving day")
        #expect(p.find("Return router", in: "Moving day")?.mode == .oneTime)
        p.store.setCategoryThisWeekOnly(p.cardID("Moving day"), false)
        #expect(p.find("Return router", in: "Moving day")?.mode == .carryOver,
                "a carry-over task moved into a Just this week card gets Carry Over back when the card stops being just this week, as the card's own tasks do")
    }

    @Test("Repro: Move to… in a saved later week doesn't stick: the copy leaves its new card when that week syncs")
    func reproMoveInSavedLaterWeek() {
        let p = LogicPhone(clock: TestClock(2099, 11, 30))
        p.addTyped("Pack desk", in: "Errands")
        p.view(weeksAhead: 1)
        p.addTyped("Book elevator", in: "Study")  // next week saved, with Pack desk's copy
        p.moveTo("Pack desk", from: "Errands", to: "Study")
        #expect(p.find("Pack desk", in: "Study") != nil)
        p.viewToday()
        p.view(weeksAhead: 1)
        let where1 = p.week.categories.filter { $0.tasks.contains { $0.title == "Pack desk" } }.map(\.name)
        p.viewToday()
        p.view(weeksAhead: 1)
        let where2 = p.week.categories.filter { $0.tasks.contains { $0.title == "Pack desk" } }.map(\.name)
        print("OMAR REPRO move in later week: looked at again \(where1), and again \(where2)")
        #expect(where1 == ["Study"] && where2 == ["Study"], "moved to Study next week; looked at again it's in \(where1), then \(where2)")
    }

    @Test("Check: a task moved into a card the saved next week doesn't have yet keeps next week's copy and alerts")
    func reproMoveIntoCardNextWeekLacks() {
        let p = LogicPhone(clock: TestClock(2099, 12, 3))  // Thursday: the coming seven days reach Mon–Wed of next week
        p.addTyped("Call movers", in: "Errands", time: 10 * 60, alert: 15)
        p.view(weeksAhead: 1)
        p.addTyped("Book elevator", in: "Study")  // next week saved
        p.viewToday()
        let before = p.alerts(for: "Call movers").filter { $0.day >= DayKey(year: 2099, month: 12, day: 7) }.count
        p.store.addCategory(name: "Move", symbol: "shippingbox")
        p.moveTo("Call movers", from: "Errands", to: "Move")
        let after = p.alerts(for: "Call movers").filter { $0.day >= DayKey(year: 2099, month: 12, day: 7) }.count
        p.view(weeksAhead: 1)
        let shown = p.week.categories.filter { $0.tasks.contains { $0.title == "Call movers" } }.map(\.name)
        print("OMAR REPRO move into card next week lacks: next week's alerts \(before) → \(after); next week shows it in \(shown)")
        #expect(after == before, "next week's alerts for the moved task: \(before) before the move, \(after) after")
        #expect(!shown.isEmpty, "next week (saved ahead) still has the moved task somewhere")
    }

    @Test("Repro: Remind Me Tomorrow on a one-time task's Sunday alert never comes on Monday")
    func reproSnoozeAcrossWeekEnd() {
        let p = LogicPhone(clock: TestClock(2099, 12, 6, hour: 12))  // Sunday
        p.addTyped("Drop keys", in: "Errands", mode: .oneTime, time: 17 * 60)
        guard let alert = p.alerts(for: "Drop keys").first else { Issue.record("no alert"); return }
        p.waitFor(alert)
        p.snooze(alert, hour: false)
        #expect(p.store.snoozedAlerts.count == 1)
        #expect(p.alerts.contains { $0.id.hasPrefix("snooze|") }, "Remind Me Tomorrow: the snoozed alert is scheduled for Monday 5 PM")
    }

    // Updated after the fixes (2026-12-07): `TaskNotifications.snoozeUntil` is gone; the store
    // works a snooze out with its own clock, and Tomorrow is a day and a clock time that follows
    // the zone (the user's pick 7a).
    @Test("Probe: Remind Me Tomorrow at 10:30 PM in New York, then a flight to L.A.: 10:30 PM there")
    func probeSnoozeCalendarMismatch() {
        let p = LogicPhone(clock: TestClock(2099, 12, 6, hour: 21))
        p.addTyped("Lock up shop", in: "Errands", mode: .oneTime, time: 22 * 60 + 30, alert: 0)
        guard let alert = p.alerts(for: "Lock up shop").first else { Issue.record("no alert"); return }
        p.waitFor(alert)
        p.snooze(alert, hour: false)
        p.fly(to: "America/Los_Angeles")
        var la = Calendar(identifier: .gregorian); la.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        let snoozed = p.alerts(for: "Lock up shop").first { $0.id.hasPrefix("snooze|") }
        print("OMAR PROBE snooze tomorrow after a flight: \(String(describing: snoozed?.moment))")
        #expect(snoozed?.moment == la.date(from: DateComponents(year: 2099, month: 12, day: 7, hour: 22, minute: 30)))
    }

    @Test("Repro: “return U-Haul by Sunday 6pm” with Apple Intelligence's goal of 6 stays a goal of 6 (the time read as an amount)")
    func reproDeadlineKeepsTimeAsGoal() {
        let p = LogicPhone(clock: TestClock(2099, 12, 7, hour: 9))
        let placed = p.smartAdd("return U-Haul by Sunday 6pm", in: "Errands", model: { _ in
            var t = ParsedTask(title: "Return U-Haul", type: .goal, mode: .oneTime)
            t.goalTarget = 6
            t.goalUnit = "pm"
            return t
        })
        let task = p.tasks("Errands").first { $0.id == placed?.id }
        print("OMAR REPRO U-Haul goal: \(task.map { "“\($0.title)” \($0.taskType) \($0.mode) target \($0.goalTarget.map { "\($0)" } ?? "-") \($0.goalUnit ?? "") time \($0.timeOfDay.map(String.init) ?? "-")" } ?? "nothing")")
        #expect(task?.taskType == .checkbox, "6pm is the task's time, not a goal of 6")
        #expect(task?.timeOfDay == 18 * 60)
    }

    @Test("Repro: a task moved out of a Just this week card keeps the mode it had before that card; its new card's Just this week on and off then changes it")
    func reproMovedOutOfJustThisWeek() {
        let p = LogicPhone(clock: TestClock(2099, 11, 30))
        p.store.addCategory(name: "Moving day", symbol: "truck.box")
        p.addTyped("Confirm movers", in: "Moving day")
        p.store.setCategoryThisWeekOnly(p.cardID("Moving day"), true)
        p.moveTo("Confirm movers", from: "Moving day", to: "Errands")
        let moved = p.find("Confirm movers", in: "Errands")
        print("OMAR REPRO moved out: \(moved.map { "\($0.mode), remembers \(String(describing: $0.modeBeforeThisWeekOnly?.mode))" } ?? "gone")")
        let before = moved?.mode
        p.store.setCategoryThisWeekOnly(p.cardID("Errands"), true)
        p.store.setCategoryThisWeekOnly(p.cardID("Errands"), false)
        let after = p.find("Confirm movers", in: "Errands")?.mode
        #expect(after == before, "Just this week on, then off, puts modes back exactly as before: \(String(describing: before)) became \(String(describing: after))")
    }
}
