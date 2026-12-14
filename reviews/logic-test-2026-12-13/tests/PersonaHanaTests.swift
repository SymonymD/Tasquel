import Testing
import Foundation
@testable import Tasquel

/// Hana's scenarios for the logic test of 2026-12-13, on the shared harness
/// (`LogicTestDec13Harness.swift` and the four before it).
///
/// Hana Sato, ER nurse in Chicago: shifts every 3 days, union meeting 1st & 3rd Wednesday,
/// rent on the 1st, car insurance every 6 months, gym 3 days a week, Meds at 8am and 8pm,
/// mom on Sundays. Day one Mon Feb 1, 2100, noon; away Mar 1 – Mar 19 (DST Mar 14).
/// Each scenario replays the ones before it (checks off while replaying), then plays its own.
@MainActor
struct PersonaHanaTests {

    // MARK: Helpers (Hana's own; inside this type so no shared extension clashes)

    static let zone = "America/Chicago"

    static func say(_ s: String) { print("HANA: \(s)") }

    static func describe(_ t: ChecklistTask) -> String {
        var parts = ["“\(t.title)”", "\(t.taskType)", "\(t.mode)"]
        if let d = t.dayOfWeek { parts.append("day \(d)") }
        if let e = t.expiresOn { parts.append("date \(e)\(t.expiresWithWeek ? " (week)" : "")") }
        if let r = t.dateRepeat { parts.append("repeat \(r)\(t.dateRepeatWeek.map { " n\($0)" } ?? "")") }
        if let s = t.dateRepeatShows { parts.append("shows \(s)") }
        if let m = t.timeOfDay { parts.append("time \(m / 60):\(String(format: "%02d", m % 60))") }
        if t.timeOfDay != nil, let a = t.alertMinutesBefore { parts.append("alert -\(a)") }
        if let g = t.goalTarget { parts.append("goal \(g) \(t.goalUnit ?? "")") }
        if t.isDayGoal { parts.append("days task \(t.goalDays.map(String.init) ?? "-")/wk") }
        if !t.subtasks.isEmpty { parts.append("items \(t.subtasks.map(\.title))") }
        if let g = t.givesWayIn { parts.append("givesWayIn \(g)") }
        if t.isPastDue == true { parts.append("pastDue") }
        if t.isCompleted { parts.append("done") }
        if let s = t.skipsDates, !s.isEmpty { parts.append("skips \(s)") }
        if t.asksHideUntil == true { parts.append("asksHide") }
        return parts.joined(separator: ", ")
    }

    static func dump(_ phone: LogicPhone, _ label: String) {
        say("— \(label): week of \(phone.week.startDay), today \(phone.today)")
        for card in phone.week.categories {
            let dups = card.duplicateTaskIDs
            for t in card.tasks {
                say("   [\(card.name)] \(describe(t))\(dups.contains(t.id) ? " ⧉DUP" : "")\(phone.store.isForeseen(t.id) ? " (ahead)" : "")")
            }
        }
        let skipped = phone.skippedLines
        if !skipped.isEmpty { say("   Skipped: \(skipped.map { "\($0.title) \($0.date.map(\.description) ?? "week") back:\($0.canBringBack)" })") }
    }

    static func dumpRollUp(_ r: WeekRollUp?, _ label: String) {
        guard let r else { say("— \(label): no Last Week sheet"); return }
        say("— \(label): Last Week \(r.weekStart)–\(r.throughWeek)")
        for i in r.leftBehind {
            say("   left: \(describe(i.task)) missed:\(r.missed[i.id]?.map(\.description) ?? []) noted:\(r.notedMissed.contains(i.id)) back:\(r.backOn[i.id]?.description ?? "-") ranOut:\(r.ranOut.contains(i.id))")
        }
        for i in r.carriedOver { say("   carried: \(describe(i.task))") }
    }

    static func dumpAlerts(_ phone: LogicPhone, _ prefix: String) {
        let f = DateFormatter(); f.timeZone = phone.clock.calendar.timeZone; f.dateFormat = "EEE MMM d HH:mm zzz"
        for a in phone.store.timeAlerts where a.title.lowercased().hasPrefix(prefix.lowercased()) {
            say("   alert “\(a.title)” day \(a.day) at \(f.string(from: a.moment)) — \(a.body)")
        }
    }

    static func ensureCards(_ phone: LogicPhone) {
        // The way the app adds a card: the grid's Add Card (`addCategory`).
        for (name, symbol) in [("Work", "briefcase"), ("Home", "house"), ("Health", "heart")] where !phone.hasCard(name) {
            phone.store.addCategory(name: name, symbol: symbol)
        }
    }

    static func isShift(_ t: ChecklistTask) -> Bool { t.title.lowercased().hasPrefix("shift") }

    /// Ticks every unfinished Shift dated today in Work (Hana works it), unless told not to.
    static func workShiftsDueToday(_ phone: LogicPhone, skipToday: Bool = false) {
        guard !skipToday else { return }
        for t in phone.tasks("Work") where isShift(t) && !t.isCompleted && t.expiresOn == phone.today {
            phone.store.toggleTask(categoryID: phone.cardID("Work"), taskID: t.id)
        }
    }

    /// Days pass one at a time; shifts dated each day worked unless the day is in `missing`.
    @discardableResult
    static func live(_ phone: LogicPhone, days: Int, missing: Set<DayKey> = [], _ label: String, check: Bool) -> [WeekRollUp] {
        var sheets: [WeekRollUp] = []
        guard days > 0 else { return sheets }
        for i in 1...days {
            if let r = phone.pass(days: 1) { sheets.append(r); if check { dumpRollUp(r, "\(label) day \(i)") } }
            workShiftsDueToday(phone, skipToday: missing.contains(phone.today))
            if check { phone.checkToday("\(label), day \(i) (\(phone.today))") }
        }
        return sheets
    }

    /// Skip on a task's swipe, its countdown run out (as the Dec 12 harness's `startSkip` +
    /// `countdownEnds`, by id since prefixes are ambiguous among shifts).
    static func skipBySwipe(_ phone: LogicPhone, _ task: ChecklistTask, in card: String) {
        guard ChecklistStore.canSkip(task) else { Issue.record("“\(task.title)” has no Skip on its swipe"); return }
        phone.store.beginSkip(categoryID: phone.cardID(card), taskID: task.id)
        phone.countdownEnds()
    }

    // Model shapes (Apple Intelligence's answers replayed).
    static let plain: (String) -> ParsedTask = { ParsedTask(title: $0) }
    static func listShape(_ name: String, _ items: [String]) -> (String) -> ParsedTask {
        { _ in var p = ParsedTask(title: name, type: .list); p.items = items; return p }
    }
    static func goalShape(_ name: String, _ target: Double) -> (String) -> ParsedTask {
        { _ in var p = ParsedTask(title: name, type: .goal); p.goalTarget = target; return p }
    }

    // MARK: Scenario 1: her life typed, Feb 1 → Feb 14

    static func scenario1(check: Bool) -> LogicPhone {
        let phone = LogicPhone(clock: TestClock(2100, 2, 1, hour: 12, timeZone: zone))
        func step(_ n: Int, _ what: String) { if check { phone.checkToday("Life typed, step \(n): \(what)") } }
        if check { say("cards on day one: \(phone.week.categories.map(\.name))") }
        ensureCards(phone)
        step(1, "cards")

        let shift = phone.smartAdd("shift every 3 days", in: "Work")
        if check { phone.checkKept(typed: "shift every 3 days", shift, "Life typed, shift") }
        step(2, "shift")
        let union = phone.smartAdd("union meeting 1st and 3rd wednesday", in: "Work")
        if check { phone.checkKept(typed: "union meeting 1st and 3rd wednesday", union, "Life typed, union") }
        if let u = phone.find("union", in: "Work"), u.asksHideUntil == true, let k = u.dateRepeat,
           RepeatShows.choices(for: k, week: u.dateRepeatWeek).contains(.always) {
            phone.answerHideUntil("union", in: "Work", .always)
        }
        step(3, "union meeting")
        let rent = phone.smartAdd("pay rent on the 1st", in: "Home")
        if check { phone.checkKept(typed: "pay rent on the 1st", rent, "Life typed, rent") }
        if let r = phone.find("pay rent", in: "Home"), r.asksHideUntil == true { phone.answerHideUntil("pay rent", in: "Home", .weekBefore) }
        step(4, "rent")
        let car = phone.smartAdd("car insurance every 6 months", in: "Home")
        if check { phone.checkKept(typed: "car insurance every 6 months", car, "Life typed, car insurance") }
        if let c = phone.find("car insurance", in: "Home"), c.asksHideUntil == true { phone.answerHideUntil("car insurance", in: "Home", .monthBefore) }
        step(5, "car insurance")
        let gym = phone.pressReturn("gym 3 days a week", in: "Health")
        if check { phone.checkKept(typed: "gym 3 days a week", gym, "Life typed, gym") }
        step(6, "gym")
        let am = phone.pressReturn("meds at 8am", in: "Health")
        if check { phone.checkKept(typed: "meds at 8am", am, "Life typed, meds am") }
        let pm = phone.pressReturn("meds at 8pm", in: "Health")
        if check { phone.checkKept(typed: "meds at 8pm", pm, "Life typed, meds pm") }
        step(7, "meds")
        let mom = phone.smartAdd("call mom every sunday", in: "Home")
        if check { phone.checkKept(typed: "call mom every sunday", mom, "Life typed, mom") }
        step(8, "mom")
        let night = phone.smartAdd("night shift every 4 days", in: "Work")
        if check { phone.checkKept(typed: "night shift every 4 days", night, "Life typed, night shift") }
        step(9, "night shift")
        if check { dump(phone, "after typing her life") }

        if check {
            let s = phone.tasks("Work").first(where: isShift)
            #expect(s?.dateRepeat == .everyDays && s?.dateRepeatWeek == 3, "shift every 3 days: \(s.map(describe) ?? "none")")
            let u = phone.find("union", in: "Work")
            #expect(u?.dateRepeat == .monthlyWeekday && u?.dateRepeatWeek == 13, "union meeting two a month (1st & 3rd Wed): \(u.map(describe) ?? "none")")
            #expect(u?.expiresOn == phone.day(2100, 2, 3), "union meeting's first date is Wed Feb 3: \(u.map(describe) ?? "none")")
            let r = phone.find("pay rent", in: "Home")
            #expect(r?.dateRepeat == .monthly && r?.staysUntilPaid == true, "rent is a monthly bill: \(r.map(describe) ?? "none")")
            let c = phone.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.title.lowercased().hasPrefix("car insurance") }
            #expect(c?.dateRepeat == .everyMonths && c?.dateRepeatWeek == 6, "car insurance every 6 months: \(c.map(describe) ?? "none")")
            let g = phone.find("gym", in: "Health")
            #expect(g?.isDayGoal == true, "gym 3 days a week by Return is a days task (holdsDaysAWeek): \(g.map(describe) ?? "none")")
            let meds = phone.tasks("Health").filter { $0.title.lowercased().hasPrefix("meds") }
            #expect(meds.count == 2 && Set(meds.compactMap(\.timeOfDay)) == [8 * 60, 20 * 60], "two Meds, 8am and 8pm: \(meds.map(describe))")
            let dups = phone.card("Health").duplicateTaskIDs
            #expect(meds.allSatisfy { !dups.contains($0.id) }, "Meds 8am and 8pm aren't Duplicate")
            say("call mom: \(phone.find("call mom", in: "Home").map(describe) ?? "none")")
            say("rent reminders: \(phone.reminders(for: "pay rent").map { "\($0.day) \($0.title)" })")
            say("union reminders: \(phone.reminders(for: "union").map { "\($0.day) \($0.title)" })")
            say("shift reminders: \(phone.reminders(for: "shift").map { "\($0.day) \($0.title)" })")
            #expect(phone.reminders(for: "pay rent").allSatisfy { $0.title.contains("is due") }, "rent's reminder says “is due”")
            #expect(phone.reminders(for: "union").allSatisfy { !$0.title.contains("due") }, "the union meeting's reminder says “is”")
            #expect(!phone.reminders(for: "union").isEmpty, "the union meeting has a reminder")
        }

        // Pay rent if it's dated in this week (Feb 1 is today).
        if let r = phone.find("pay rent", in: "Home"), let d = r.expiresOn, d <= phone.today.adding(days: 6) {
            phone.tick("pay rent", in: "Home")
        }
        step(10, "rent paid")
        workShiftsDueToday(phone)
        step(11, "today's shift worked")
        let firstShiftDate = phone.tasks("Work").filter { isShift($0) && !$0.isCompleted }.compactMap(\.expiresOn).filter { $0 > phone.today }.min()
        if check { say("first unworked shift: \(firstShiftDate?.description ?? "none")") }
        let sheets = live(phone, days: 13, missing: firstShiftDate.map { [$0] } ?? [], "Life typed", check: check)
        if check {
            dump(phone, "Feb 14")
            let missed = sheets.flatMap { r in r.leftBehind.filter { isShift($0.task) }.compactMap { r.missed[$0.id] } }.flatMap { $0 }
            say("Last Week's shift missed dates: \(missed)")
            if let d = firstShiftDate {
                #expect(missed.contains(d), "Last Week says the shift of \(d) was missed: \(missed)")
                let lateShifts = phone.tasks("Work").filter { isShift($0) && $0.expiresOn == d && !$0.isCompleted }
                #expect(lateShifts.isEmpty, "the missed shift of \(d) gave way: \(lateShifts.map(describe))")
            }
            phone.relaunch()
            phone.checkToday("Life typed, after relaunch")
            phone.checkTodaySurvivesRelaunch("Life typed, end")
        }
        return phone
    }

    @Test("Hana's life typed, Feb 1 → Feb 14: duplicates, Return's days a week, bills, reminders, a shift giving way")
    func scenario1() {
        _ = Self.scenario1(check: true)
    }

    @Test("Hana's typing lab: each line through ✨, Return and the model's shapes")
    func typingLab() {
        let lines: [(String, String, [(String, (String) -> ParsedTask)])] = [
            ("shift every 3 days", "Work", [("plain", Self.plain), ("list", Self.listShape("Shift", ["every 3 days"]))]),
            ("union meeting 1st and 3rd wednesday", "Work", [("plain", Self.plain), ("list", Self.listShape("Union meeting", ["1st", "3rd wednesday"]))]),
            ("pay rent on the 1st", "Home", []),
            ("car insurance every 6 months", "Home", []),
            ("gym 3 days a week", "Health", []),
            ("meds at 8am", "Health", [("plain", Self.plain), ("goal", Self.goalShape("Meds", 8))]),
            ("meds at 8pm", "Health", []),
            ("call mom every sunday", "Home", []),
            ("pay rent monthly", "Home", []),
            ("night shift every 4 days", "Work", []),
        ]
        for (typed, cardName, shapes) in lines {
            var ways: [(String, (LogicPhone) -> (id: UUID, weekStart: DayKey)?)] = [
                ("✨", { $0.smartAdd(typed, in: cardName) }),
                ("Return", { $0.pressReturn(typed, in: cardName) }),
            ]
            for (shapeName, shape) in shapes { ways.append(("✨ model \(shapeName)", { $0.smartAdd(typed, in: cardName, model: shape) })) }
            for (way, add) in ways {
                let phone = LogicPhone(clock: TestClock(2100, 2, 1, hour: 12, timeZone: Self.zone))
                Self.ensureCards(phone)
                let placed = add(phone)
                let t = placed.flatMap { p in (phone.store.weeks.first { $0.startDay == p.weekStart } ?? phone.week).categories.flatMap(\.tasks).first { $0.id == p.id } }
                Self.say("lab \(way) “\(typed)” → \(t.map(Self.describe) ?? "nothing") (week \(placed?.weekStart.description ?? "-"))")
                phone.checkKept(typed: typed, placed, "Lab \(way): \(typed)")
                phone.checkToday("Lab \(way): \(typed)")
            }
        }
        // Two identical Meds at 8am are Duplicate; 8am and 8pm aren't.
        let phone = LogicPhone(clock: TestClock(2100, 2, 1, hour: 12, timeZone: Self.zone))
        Self.ensureCards(phone)
        phone.pressReturn("meds at 8am", in: "Health")
        phone.pressReturn("meds at 8pm", in: "Health")
        #expect(phone.card("Health").duplicateTaskIDs.isEmpty, "Meds 8am and 8pm aren't Duplicate")
        phone.pressReturn("meds at 8am", in: "Health")
        let dups = phone.card("Health").duplicateTaskIDs
        let am = phone.tasks("Health").filter { $0.timeOfDay == 8 * 60 }
        #expect(am.count == 2 && am.allSatisfy { dups.contains($0.id) }, "two Meds at 8am are both Duplicate")
        #expect(phone.tasks("Health").filter { $0.timeOfDay == 20 * 60 }.allSatisfy { !dups.contains($0.id) }, "Meds at 8pm isn't Duplicate beside two at 8am")
        phone.checkToday("Lab duplicates")
        phone.addTyped("Meds", in: "Health")
        Self.dump(phone, "lab meds")
        phone.checkToday("Lab untimed Meds")
        phone.checkTodaySurvivesRelaunch("Lab end")
    }

    // MARK: Scenario 2: shifts traded, Feb 14 → Feb 28

    static func scenario2(check: Bool) -> LogicPhone {
        let phone = scenario1(check: false)
        func step(_ n: Int, _ what: String) { if check { phone.checkToday("Shifts traded, step \(n): \(what)") } }
        if check { dump(phone, "Feb 14 start") }
        // (S12) Skip the union meeting's sooner date (Feb 17, the 3rd Wed), then the later one.
        for n in 1...2 {
            let all = phone.store.weeks.filter { $0.startDay >= phone.week.startDay }.flatMap { w in w.categories.flatMap(\.tasks) }
            if let u = phone.tasks("Work").first(where: { $0.title.lowercased().hasPrefix("union") && !$0.isCompleted && ChecklistStore.canSkip($0) && !phone.store.isForeseen($0.id) }) {
                if check { say("S12 skip \(n): \(describe(u))") }
                skipBySwipe(phone, u, in: "Work")
            } else {
                if check { say("S12: no union meeting here to skip (\(n)); later weeks hold \(all.filter { $0.title.lowercased().hasPrefix("union") }.map(describe))") }
                // It moved to a later week: page there and skip it (its swipe).
                if let w = phone.store.weeks.first(where: { $0.startDay > phone.week.startDay && $0.categories.contains { $0.tasks.contains { $0.title.lowercased().hasPrefix("union") && !$0.isCompleted } } }) {
                    phone.view(w.startDay)
                    if let u = phone.tasks("Work").first(where: { $0.title.lowercased().hasPrefix("union") && !$0.isCompleted && ChecklistStore.canSkip($0) }) {
                        if check { say("S12 skip \(n) in week \(w.startDay): \(describe(u))") }
                        skipBySwipe(phone, u, in: "Work")
                    }
                    if check { dump(phone, "S12 week \(w.startDay)") }
                    phone.viewToday()
                }
            }
            if check {
                phone.checkToday("Shifts traded, S12 union skip \(n)")
                dump(phone, "after union skip \(n)")
                say("union reminders: \(phone.reminders(for: "union").map { "\($0.day) \($0.title)" })")
                for w in phone.store.weeks { for c in w.categories { for t in c.tasks where t.title.lowercased().hasPrefix("union") { say("   union in week \(w.startDay): \(describe(t))") } } }
                for w in phone.store.weeks { for sd in w.skippedDates ?? [] where sd.title.lowercased().hasPrefix("union") { say("   union skipped in week \(w.startDay): \(sd.date) next \(String(describing: sd.next)) movedFrom \(String(describing: sd.movedFrom))") } }
            }
        }
        // (a) Skip a shift's date with Confirm, after giving it a time and alert.
        let s0 = phone.tasks("Work").first { isShift($0) && !$0.isCompleted && $0.expiresOn != nil && ChecklistStore.canSkip($0) && !phone.store.isForeseen($0.id) }
        let d0 = s0?.expiresOn
        if check { say("skipping shift \(s0.map(describe) ?? "none")") }
        if let s0 {
            phone.store.setTaskTime(categoryID: phone.cardID("Work"), taskID: s0.id, time: 19 * 60, alertMinutesBefore: 60)
            if check { dumpAlerts(phone, "shift") }
            phone.store.beginSkip(categoryID: phone.cardID("Work"), taskID: s0.id)
            phone.store.beginSkipVanish(s0.id, lasting: 3600)
            phone.store.confirmSkip(s0.id)
        }
        step(1, "skipped a shift (Confirm)")
        if check, let d0 {
            dump(phone, "after skip 1")
            dumpAlerts(phone, "shift")
            #expect(!phone.store.timeAlerts.contains { isShiftTitle($0.title) && $0.day == d0 }, "no alert comes for the skipped shift of \(d0)")
            #expect(!phone.reminders(for: "shift").contains { $0.day == d0.adding(days: -1) }, "no reminder for the skipped shift of \(d0)")
            #expect(phone.skippedLines.contains { $0.date == d0 }, "Skipped lists the shift of \(d0)")
        }
        // (b) Skip the next one by its countdown running out.
        if let s1 = phone.tasks("Work").first(where: { isShift($0) && !$0.isCompleted && $0.expiresOn != nil && ChecklistStore.canSkip($0) && !phone.store.isForeseen($0.id) }) {
            if check { say("skipping (countdown) \(describe(s1))") }
            skipBySwipe(phone, s1, in: "Work")
        }
        step(2, "skipped a shift (countdown)")
        if check { dump(phone, "after skip 2"); dumpAlerts(phone, "shift") }
        // (c) Skip a shift shown ahead in next week.
        phone.view(weeksAhead: 1)
        if check { dump(phone, "next week") }
        if let ahead = phone.tasks("Work").first(where: { isShift($0) && phone.store.isForeseen($0.id) }) {
            if check { say("skip ahead \(describe(ahead))") }
            #expect(phone.store.skipForeseen(ahead.id), "Skip ahead works")
        } else if check { say("no shift shown ahead next week") }
        step(3, "skipped a shift ahead")
        if check { dump(phone, "next week after skip ahead") }
        phone.viewToday()
        step(4, "back to this week")
        // (d) Bring Back the first skip.
        if let d0, phone.skippedLines.contains(where: { $0.date == d0 && $0.canBringBack }) {
            phone.bringBack("shift", date: d0)
        } else if check { say("no Bring Back for \(d0?.description ?? "-") in \(phone.skippedLines.map { "\($0.title) \($0.date?.description ?? "")" })") }
        step(5, "brought one back")
        if check { dump(phone, "after Bring Back"); dumpAlerts(phone, "shift") }

        // (e) S3: leave a shift late, then Skip its next one while the late one stands.
        let upcoming = phone.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.filter { isShift($0) && !$0.isCompleted && $0.dateRepeat != nil }.compactMap(\.expiresOn).filter { $0 >= phone.today }.min()
        if let target = upcoming {
            let days = phone.clock.calendar.dateComponents([.day], from: phone.today.date(in: phone.clock.calendar), to: target.date(in: phone.clock.calendar)).day! + 1
            if check { say("S3: leaving the shift of \(target) unworked (\(days) days on)") }
            live(phone, days: days, missing: [target], "Shifts traded (late shift)", check: check)
            if check { dump(phone, "late shift standing") }
            if let late = phone.tasks("Work").first(where: { isShift($0) && $0.expiresOn == target && !$0.isCompleted }) {
                if check { say("late copy: \(describe(late)), canSkip \(ChecklistStore.canSkip(late))") }
                #expect(!check || !ChecklistStore.canSkip(late) || late.dateRepeat != nil, "a late copy with no repeat offers no Skip")
            }
            if let next = phone.tasks("Work").first(where: { isShift($0) && !$0.isCompleted && ($0.expiresOn ?? target) > target && ChecklistStore.canSkip($0) && !phone.store.isForeseen($0.id) }) {
                if check { say("S3: skipping next \(describe(next)) while the late one stands") }
                skipBySwipe(phone, next, in: "Work")
            } else if check { say("S3: no next shift in this week to skip") }
            step(6, "S3 skip next while late stands")
            if check { dump(phone, "after S3"); dumpAlerts(phone, "shift") }
        }
        let left = max(0, 28 - phone.today.day)
        live(phone, days: left, "Shifts traded", check: check)
        if check {
            dump(phone, "Feb 28")
            phone.relaunch()
            phone.checkToday("Shifts traded, after relaunch")
            phone.checkTodaySurvivesRelaunch("Shifts traded, end")
        }
        return phone
    }

    static func isShiftTitle(_ s: String) -> Bool { s.lowercased().hasPrefix("shift") }

    @Test("Hana's shifts traded, Feb 14 → Feb 28: Skip a date, Skip ahead, Bring Back, Skip beside a late one, two a month skipped")
    func scenario2() {
        _ = Self.scenario2(check: true)
    }

    // MARK: Scenario 3: away Mar 1 → Mar 19 over DST

    static func scenario3(check: Bool) -> (LogicPhone, WeekRollUp?) {
        let phone = scenario2(check: false)
        func step(_ n: Int, _ what: String) { if check { phone.checkToday("Away, step \(n): \(what)") } }
        // Feb 28 (Sunday): before leaving, Skip ahead a shift that falls while she's away.
        phone.view(weeksAhead: 1)
        if check { dump(phone, "week of Mar 1 (ahead)") }
        var skippedAhead: DayKey?
        if let ahead = phone.tasks("Work").first(where: { isShift($0) && phone.store.isForeseen($0.id) }) {
            skippedAhead = ahead.expiresOn
            phone.store.skipForeseen(ahead.id)
        }
        if check { say("S5: skipped ahead \(skippedAhead?.description ?? "none")"); dump(phone, "after skip ahead") }
        phone.viewToday()
        step(1, "skipped ahead a shift while away")
        // Rent for March unpaid. Away: Mon Mar 1 → Fri Mar 19.
        let sheet = phone.pass(days: 19)
        if check {
            dumpRollUp(sheet, "back Mar 19")
            dump(phone, "Mar 19")
            for w in phone.store.weeks { for m in w.missedDates ?? [] { say("   noted missed in week \(w.startDay): [\(m.categoryName)] \(m.task.title) \(m.dates)") } }
            step(2, "back from the wedding")
            let shiftRows = sheet?.leftBehind.filter { isShift($0.task) } ?? []
            let missedShifts = shiftRows.flatMap { sheet?.missed[$0.id] ?? [] }
            #expect(shiftRows.count <= 1, "the shifts are one row in Last Week: \(shiftRows.map { describe($0.task) })")
            if let skippedAhead { #expect(!missedShifts.contains(skippedAhead), "the shift skipped ahead (\(skippedAhead)) isn't “missed”") }
            #expect(!missedShifts.isEmpty, "Last Week lists the shifts missed while away")
            let unionRows = sheet?.leftBehind.filter { $0.task.title.lowercased().hasPrefix("union") } ?? []
            #expect(unionRows.count <= 1, "the union meeting is one row: \(unionRows.map { describe($0.task) })")
            let rentRows = phone.tasks("Home").filter { $0.title.lowercased().hasPrefix("pay rent") && !$0.isCompleted }
            #expect(rentRows.count == 1, "rent unpaid is one row (a bill): \(rentRows.map(describe))")
            #expect(rentRows.first?.expiresOn == phone.day(2100, 3, 1), "the unpaid row is March's rent, still late: \(rentRows.map(describe))")
        }
        // S8: Bring a missed shift; does it sit beside the next one marked Duplicate?
        let brought = phone.bringFromLastWeek("shift", sheet ?? phone.lastRollUp)
        step(3, "brought a missed shift")
        if check {
            dump(phone, "after Bring")
            if let brought {
                let b = phone.tasks("Work").first { $0.id == brought }
                say("S8 brought: \(b.map(describe) ?? "?") dup:\(phone.card("Work").duplicateTaskIDs.contains(brought))")
            }
        }
        // S9: Skip the unpaid rent's date.
        if let rentRow = phone.tasks("Home").first(where: { $0.title.lowercased().hasPrefix("pay rent") && !$0.isCompleted }) {
            if check { say("S9: rent \(describe(rentRow)) canSkip \(ChecklistStore.canSkip(rentRow))") }
            if ChecklistStore.canSkip(rentRow) { skipBySwipe(phone, rentRow, in: "Home") }
        }
        step(4, "skipped the unpaid rent")
        if check {
            dump(phone, "after S9")
            say("rent reminders: \(phone.reminders(for: "pay rent").map { "\($0.day) \($0.title)" })")
            for w in phone.store.weeks { for c in w.categories { for t in c.tasks where t.title.lowercased().hasPrefix("pay rent") { say("   rent in week \(w.startDay): \(describe(t))") } } }
            phone.relaunch()
            phone.checkToday("Away, after relaunch")
            phone.checkTodaySurvivesRelaunch("Away, end")
        }
        return (phone, sheet)
    }

    @Test("Hana away Mar 1 → Mar 19 over DST: dates noted missed, a skipped-ahead shift, Bring beside the next, an unpaid bill skipped")
    func scenario3() {
        _ = Self.scenario3(check: true)
    }

    // MARK: Scenario 4: back to routine, Mar 19 → late April

    @Test("Hana back to routine, Mar 19 → late April: evening Meds any day + a time, alerts, car insurance, day vs date vs time")
    func scenario4() {
        let phone = Self.scenario3(check: false).0
        func step(_ n: Int, _ what: String) { phone.checkToday("Routine, step \(n): \(what)") }
        Self.dump(phone, "Mar 19 routine start")
        Self.dumpAlerts(phone, "meds")
        // Evening Meds: a time and alert, no day (Any day + a time: every day until done).
        if let pm = phone.tasks("Health").first(where: { $0.timeOfDay == 20 * 60 }) {
            phone.store.setTaskTime(categoryID: phone.cardID("Health"), taskID: pm.id, time: 20 * 60, alertMinutesBefore: 0)
        }
        step(1, "evening meds any day 8pm")
        Self.dumpAlerts(phone, "meds")
        let medsAlerts = phone.store.timeAlerts.filter { $0.title.lowercased().hasPrefix("meds") }
        #expect(!medsAlerts.isEmpty, "Meds have alerts")
        for a in medsAlerts {
            let h = phone.clock.calendar.component(.hour, from: a.moment)
            #expect(h == 8 || h == 20, "Meds alert at local \(h):00 on \(a.day), not 8 or 20")
        }
        // Tick the evening meds today: no alert for today after it's done.
        if let pm = phone.tasks("Health").first(where: { $0.timeOfDay == 20 * 60 }) {
            phone.store.toggleTask(categoryID: phone.cardID("Health"), taskID: pm.id)
        }
        Self.dumpAlerts(phone, "meds")
        #expect(!phone.store.timeAlerts.contains { $0.title.lowercased().hasPrefix("meds") && $0.day == phone.today && phone.clock.calendar.component(.hour, from: $0.moment) == 20 }, "no 8pm Meds alert today once taken")
        step(2, "evening meds taken")
        Self.live(phone, days: 3, "Routine", check: true)
        Self.dumpAlerts(phone, "meds")
        Self.say("car insurance: \(phone.find("car insurance", in: "Home").map(Self.describe) ?? "not in this week") reminders \(phone.reminders(for: "car insurance").map { "\($0.day) \($0.title)" })")

        // Day vs date: two "Pack gym bag" on Wednesday; one given a date on a Friday.
        phone.addTyped("Pack gym bag", in: "Health", day: 4)
        phone.addTyped("Pack gym bag", in: "Health", day: 4)
        step(3, "two gym bags on Wednesday")
        let weekday = phone.clock.calendar.component(.weekday, from: phone.clock.now)
        let fri = phone.today.adding(days: (6 - weekday + 7) % 7 == 0 ? 7 : (6 - weekday + 7) % 7)
        phone.setDate("Pack gym bag", in: "Health", fri)
        step(4, "one gym bag dated a Friday")
        let bags = phone.tasks("Health").filter { $0.title == "Pack gym bag" }
        let dups = phone.card("Health").duplicateTaskIDs
        Self.say("bags: \(bags.map { Self.describe($0) + (dups.contains($0.id) ? " DUP" : "") })")

        // Remove Date on a task with a day and a time.
        phone.addTyped("Renew nursing license", in: "Work", date: fri, time: 23 * 60 + 30)
        step(5, "license with date, time")
        Self.say("license: \(phone.find("renew", in: "Work").map(Self.describe) ?? "?")")
        Self.dumpAlerts(phone, "renew")
        phone.setDate("Renew nursing license", in: "Work", nil)
        step(6, "license date removed")
        Self.say("license after Remove Date: \(phone.find("renew", in: "Work").map(Self.describe) ?? "gone")")
        Self.dumpAlerts(phone, "renew")

        // A cover shift dated Saturday 11:45pm, alert 30 min before.
        let sat = fri.adding(days: 1)
        phone.addTyped("Cover night shift", in: "Work", date: sat, time: 23 * 60 + 45, alert: 30)
        step(7, "Saturday 11:45pm cover shift")
        Self.dumpAlerts(phone, "cover")

        // A date set in a later week on a task whose day is this week.
        phone.addTyped("Order scrubs", in: "Work", day: 7)
        phone.setDate("Order scrubs", in: "Work", sat.adding(days: 10))
        step(8, "scrubs dated in a later week")
        Self.say("scrubs: \(phone.find("order scrubs", in: "Work").map(Self.describe) ?? "not in this week")")

        // Live to late April; a week of shifts not done.
        let notDone: Set<DayKey> = Set((0..<7).map { phone.today.adding(days: 14 + $0) })
        Self.live(phone, days: 35, missing: notDone, "Routine", check: true)
        Self.dump(phone, "late April")
        Self.dumpAlerts(phone, "meds")
        Self.say("car insurance: \(phone.find("car insurance", in: "Home").map(Self.describe) ?? "none") reminders \(phone.reminders(for: "car insurance").map { "\($0.day) \($0.title)" })")
        phone.relaunch()
        phone.checkToday("Routine, after relaunch")
        phone.checkTodaySurvivesRelaunch("Routine, end")
    }

    // MARK: Day/date/time focus: meds over the DST night

    @Test("Hana's Meds at 8am and 8pm across the DST night, Any day vs a day")
    func medsOverDST() {
        let phone = LogicPhone(clock: TestClock(2100, 3, 10, hour: 12, timeZone: Self.zone))
        Self.ensureCards(phone)
        phone.pressReturn("meds at 8am", in: "Health")
        phone.pressReturn("meds at 8pm", in: "Health")
        phone.pressReturn("meds at 9am sunday", in: "Health")
        // A cover shift late Saturday night, the DST night (Mar 13, 11:45pm, alert 30 min before).
        phone.addTyped("Cover shift", in: "Work", date: phone.day(2100, 3, 13), time: 23 * 60 + 45, alert: 30)
        phone.checkToday("Meds DST, step 1")
        Self.dump(phone, "meds DST")
        Self.dumpAlerts(phone, "cover")
        if let a = phone.store.timeAlerts.first(where: { $0.title == "Cover shift" }) {
            let c = phone.clock.calendar.dateComponents([.day, .hour, .minute], from: a.moment)
            #expect(c.day == 13 && c.hour == 23 && c.minute == 15, "the cover shift's alert is Sat 11:15pm: \(c)")
        } else { Issue.record("no alert for the Saturday cover shift") }
        for _ in 0..<6 {
            phone.passWhileOpen(hours: 24)
            phone.checkToday("Meds DST, \(phone.today)")
            Self.say("day \(phone.today)")
            Self.dumpAlerts(phone, "meds")
            for a in phone.store.timeAlerts where a.title.lowercased().hasPrefix("meds") {
                let comps = phone.clock.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: a.moment)
                #expect([8, 9, 20].contains(comps.hour ?? -1) && comps.minute == 0, "Meds alert on \(a.day) at local \(comps.hour ?? -1):\(comps.minute ?? -1)")
                #expect(DayKey(year: comps.year!, month: comps.month!, day: comps.day!) == a.day, "alert's moment falls on its day \(a.day)")
            }
        }
        phone.checkTodaySurvivesRelaunch("Meds DST, end")
    }

    // MARK: Minimal repros

    @Test("Check (no bug): March's unpaid rent in Hana's run is still there in April")
    func reproRentGoneInHanasRun() {
        let phone = Self.scenario3(check: false).0
        var last = ""
        for _ in 0..<22 {
            phone.pass(days: 1)
            Self.workShiftsDueToday(phone)
            let rows = phone.tasks("Home").filter { $0.title == "pay rent" }.map(Self.describe).joined(separator: " | ")
            if rows != last { Self.say("rent \(phone.today): \(rows)"); last = rows }
            if phone.today > phone.day(2100, 4, 1), !phone.tasks("Home").contains(where: { $0.title == "pay rent" && $0.expiresOn == phone.day(2100, 3, 1) && !$0.isCompleted }) {
                Issue.record("\(phone.today): March's unpaid rent is gone: \(rows)")
                for w in phone.store.weeks.sorted(by: { $0.startDay < $1.startDay }) { for c in w.categories { for t in c.tasks where t.title == "pay rent" { Self.say("   rent in week \(w.startDay): \(Self.describe(t)) id \(t.id.uuidString.prefix(4)) from \(t.carriedFrom?.uuidString.prefix(4) ?? "-")") } } }
                break
            }
        }
    }

    @Test("Check (no bug): an unpaid month's rent stays once the next month's rent also goes unpaid")
    func reproUnpaidRentVanishes() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 1, hour: 12, timeZone: Self.zone))
        Self.ensureCards(phone)
        phone.smartAdd("pay rent on the 1st", in: "Home")
        phone.answerHideUntil("pay rent", in: "Home", .weekBefore)
        phone.tick("pay rent", in: "Home")          // February paid
        for _ in 0..<68 {                            // to Sat Apr 10: March and April never paid
            phone.pass(days: 1)
            if phone.today > phone.day(2100, 3, 1) {
                let march = phone.tasks("Home").filter { $0.title == "pay rent" && $0.expiresOn == phone.day(2100, 3, 1) && !$0.isCompleted }
                if march.isEmpty {
                    Issue.record("\(phone.today): March's unpaid rent is gone; Home holds \(phone.tasks("Home").map(Self.describe))")
                    break
                }
            }
        }
    }

    @Test("Check (no bug): an unpaid month's rent stays after 19 days away and April unpaid too")
    func reproUnpaidRentVanishesAfterAway() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 1, hour: 12, timeZone: Self.zone))
        Self.ensureCards(phone)
        phone.smartAdd("pay rent on the 1st", in: "Home")
        phone.answerHideUntil("pay rent", in: "Home", .weekBefore)
        phone.tick("pay rent", in: "Home")
        phone.smartAdd("car insurance every 6 months", in: "Home")
        phone.answerHideUntil("car insurance", in: "Home", .monthBefore)
        for _ in 0..<27 { phone.pass(days: 1) }      // to Sun Feb 28
        phone.pass(days: 19)                         // away to Fri Mar 19
        for _ in 0..<22 {                            // to Sat Apr 10
            phone.pass(days: 1)
            let march = phone.tasks("Home").filter { $0.title == "pay rent" && $0.expiresOn == phone.day(2100, 3, 1) && !$0.isCompleted }
            if march.isEmpty {
                Issue.record("\(phone.today): March's unpaid rent is gone; Home holds \(phone.tasks("Home").map(Self.describe))")
                for w in phone.store.weeks { for c in w.categories { for t in c.tasks where t.title == "pay rent" { Self.say("   repro rent in week \(w.startDay): \(Self.describe(t))") } } }
                break
            }
        }
    }

    @Test("Repro: a shift dated in this week has no day when it came in a week early, so Duplicate depends on how it arrived")
    func reproNextOneWithoutItsDay() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 1, hour: 12, timeZone: Self.zone))
        Self.ensureCards(phone)
        phone.smartAdd("shift every 3 days", in: "Work")   // Feb 4, 7, 10, 13, 16, 19, 22 …
        Self.live(phone, days: 21, "repro", check: false)  // to Mon Feb 22, every shift worked
        let dated = phone.tasks("Work").filter { Self.isShift($0) && $0.expiresOn.map { $0 >= phone.week.startDay && $0 <= phone.week.startDay.adding(days: 6) } == true }
        for t in dated {
            let weekday = phone.clock.calendar.component(.weekday, from: t.expiresOn!.date(in: phone.clock.calendar))
            #expect(t.dayOfWeek == weekday, "“\(t.title)” dated \(t.expiresOn!) in its own week has day \(t.dayOfWeek.map(String.init) ?? "none"), not its date's weekday \(weekday)")
        }
        // A make-up shift with no day or date (as Last Week's Bring makes one): marked Duplicate
        // beside every dated shift of the week, or none, not by how each arrived.
        phone.addTyped("shift", in: "Work")
        let dups = phone.card("Work").duplicateTaskIDs
        let marks = dated.map { dups.contains($0.id) }
        Self.say("repro dated shifts: \(dated.map { Self.describe($0) + (dups.contains($0.id) ? " DUP" : "") })")
        #expect(Set(marks).count <= 1, "the any-day shift is Duplicate beside some dated shifts and not others: \(dated.map { "\($0.expiresOn!) day \($0.dayOfWeek.map(String.init) ?? "none") dup \(dups.contains($0.id))" })")
    }

    @Test("Repro: every 4 days, never done: its gone-by dates' rows pile up beside the next one in the same week (K1 beyond Every Week)")
    func reproEveryFourDaysPilesUp() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 1, hour: 12, timeZone: Self.zone))
        Self.ensureCards(phone)
        phone.smartAdd("night shift every 4 days", in: "Work")   // Feb 5, 9, 13, 17
        for _ in 0..<13 { phone.pass(days: 1) }                  // day by day to Sun Feb 14
        phone.checkToday("repro every 4 days")
        let open = phone.tasks("Work").filter { $0.title.lowercased().hasPrefix("night shift") && !$0.isCompleted }
        let goneBy = open.filter { ($0.expiresOn ?? phone.today) < phone.today }
        #expect(goneBy.count <= 1, "Sunday Feb 14: \(goneBy.count) gone-by night shifts beside the next one: \(open.map(Self.describe))")
    }

    @Test("Repro: Last Week lists one shift line's missed dates as separate rows, one per late copy")
    func reproLeftBehindRowsPerCopy() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 1, hour: 12, timeZone: Self.zone))
        Self.ensureCards(phone)
        phone.smartAdd("shift every 3 days", in: "Work")   // Feb 4, 7 in the first week
        phone.pass(days: 6)                                // Sun Feb 7
        let sheet = phone.pass(days: 4)                    // Thu Feb 11 (week of Feb 8): Feb 10's gone by too
        let rows = sheet?.leftBehind.filter { Self.isShift($0.task) } ?? []
        Self.dumpRollUp(sheet, "repro left behind")
        #expect(rows.count <= 1, "Last Week shows \(rows.count) rows for one shift line: \(rows.map { "\(Self.describe($0.task)) missed \(sheet?.missed[$0.id] ?? [])" })")
    }

    @Test("Repro: a missed shift brought from Last Week keeps its 7pm alert as every day until done")
    func reproBroughtShiftAlertsDaily() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 1, hour: 12, timeZone: Self.zone))
        Self.ensureCards(phone)
        phone.smartAdd("shift every 3 days", in: "Work")
        phone.setTime("shift", in: "Work", 19 * 60, alert: 60)
        let sheet = phone.pass(days: 19)                   // away to Sat Feb 20
        let brought = phone.bringFromLastWeek("shift", sheet)
        Self.dump(phone, "repro brought")
        Self.dumpAlerts(phone, "shift")
        phone.checkToday("repro brought shift")
        let shiftDates = Set(phone.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.filter { Self.isShift($0) && $0.dateRepeat != nil }.compactMap(\.expiresOn))
        let offDays = phone.alerts(for: "shift").filter { !shiftDates.contains($0.day) }.map(\.day)
        #expect(brought == nil || offDays.isEmpty, "the brought shift (no date) alerts on days with no shift: \(offDays)")
    }

    @Test("Repro (store clock vs real zone): an 8pm alert's words say another time when the phone's zone isn't the store's")
    func reproAlertBodyZone() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 1, hour: 12, timeZone: "Pacific/Honolulu"))
        Self.ensureCards(phone)
        phone.pressReturn("meds at 8pm", in: "Health")
        let a = phone.alerts(for: "meds").first
        // The system writes a narrow no-break space (U+202F) before PM.
        #expect(a?.body.replacingOccurrences(of: "\u{202F}", with: " ").contains("8:00 PM") == true, "the 8pm alert says “\(a?.body ?? "none")” (TaskTime.text reads the real zone, \(TimeZone.current.identifier))")
    }
}
