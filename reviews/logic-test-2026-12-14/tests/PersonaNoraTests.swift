import Testing
import Foundation
@testable import Tasquel

/// Nora's scenarios for the logic test of 2026-12-14 (run the night of Dec 13), on the shared
/// harness (`LogicTestDec14Harness.swift` and the ones before it).
///
/// Nora Lindqvist, small bakery, Portland (America/Los_Angeles). Day one: Jan 3, 2100, 8 AM, as
/// the brief's clock says (a Sunday: the brief calls it Monday; in Monday weeks it's the last day
/// of the week of Dec 28). Her life is one timeline; a test plays every event up to its own
/// scenario, with the checks on only for its own scenario's events (`NoraLife.part`).
@MainActor
final class NoraLife {
    let phone = LogicPhone(clock: TestClock(2100, 1, 3, hour: 8, timeZone: "America/Los_Angeles"))
    var live = false
    let through: Int
    var s: ChecklistStore { phone.store }
    /// IDs of Nora's tasks by her own name for them (several share a name).
    var ids: [String: UUID] = [:]
    init(through: Int) { self.through = through }

    func step(_ name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkToday(name, sourceLocation: sourceLocation) }
    }
    func expect(_ ok: Bool, _ message: @autoclosure () -> String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { #expect(ok, "\(message())", sourceLocation: sourceLocation) }
    }
    func log(_ text: String) { if live { print("NORA \(phone.today): \(text)") } }
    func part(_ n: Int, _ body: () -> Void) {
        guard n <= through else { return }
        let was = live
        live = n == through
        body()
        live = was
    }
    func day(_ m: Int, _ d: Int) -> DayKey { DayKey(year: 2100, month: m, day: d) }

    @discardableResult
    func go(_ m: Int, _ d: Int, hour: Int = 8) -> WeekRollUp? {
        let days = phone.today.days(to: day(m, d))
        precondition(days >= 0)
        return phone.pass(days: days, hour: hour)
    }

    // MARK: Looking

    func desc(_ t: ChecklistTask) -> String {
        "“\(t.title)” \(t.mode) day:\(t.dayOfWeek.map(String.init) ?? "-") date:\(t.expiresOn.map(\.description) ?? "-")\(t.expiresWithWeek ? "(wk)" : "") isDay:\(t.dateIsDay == true) rep:\(t.dateRepeat.map { "\($0)" } ?? "-") daySetOn:\(t.daySetOn.map(\.description) ?? "-") off:\(t.remindersOff == true) done:\(t.isCompleted) type:\(t.taskType)"
    }
    /// The task of that ID in the week on screen, and its card.
    func shown(_ id: UUID?) -> (card: Tasquel.Category, task: ChecklistTask)? {
        guard let id else { return nil }
        for c in phone.week.categories { if let t = c.tasks.first(where: { $0.id == id }) { return (c, t) } }
        return nil
    }
    /// The copy of the line of `id` in the week on screen (the task, or a copy of it).
    func copy(_ id: UUID?) -> (card: Tasquel.Category, task: ChecklistTask)? {
        guard let id else { return nil }
        let lines = TaskLines(s.weeks + [phone.week])
        let line = lines.first(of: id)
        for c in phone.week.categories { if let t = c.tasks.first(where: { lines.first(of: $0.id) == line }) { return (c, t) } }
        return nil
    }
    func weekday(_ d: DayKey) -> Int { Calendar.weekDates(in: s.calendar.timeZone).component(.weekday, from: d.date(in: Calendar.weekDates(in: s.calendar.timeZone))) }
    func isLate(_ t: ChecklistTask) -> Bool { t.isLate(inWeekStarting: phone.week.startDay, firstWeekday: s.firstWeekday, today: phone.today) }
    func dups(_ card: String) -> [String] {
        let c = phone.card(card)
        return c.tasks.filter { c.duplicateTaskIDs.contains($0.id) }.map(\.title)
    }
    func dumpWeek(_ label: String, ahead: Int = 1) {
        guard live else { return }
        for w in 0...ahead {
            phone.view(weeksAhead: w)
            log("[\(label)] week \(phone.week.startDay)\(s.weeks.contains { $0.startDay == phone.week.startDay } ? " (saved)" : ""):")
            for c in phone.week.categories where ["Bakery", "Money", "Home"].contains(c.name) {
                for t in c.orderedTasks(firstWeekday: s.firstWeekday) {
                    log("   \(c.name): \(desc(t))\(isLate(t) ? " LATE" : "")\(c.duplicateTaskIDs.contains(t.id) ? " DUP" : "")")
                }
            }
        }
        phone.viewToday()
    }
    func logReminders() {
        for r in s.expiryReminders { log("   reminder \(r.day) “\(r.title)”") }
    }

    // MARK: Store calls by ID, as the controls make them

    func pickDay(_ key: String, _ day: Int?) {
        guard let (c, t) = copy(ids[key]) else { Issue.record("no \(key) on screen"); return }
        s.setTaskDay(categoryID: c.id, taskID: t.id, day: day)
    }
    func pickMode(_ key: String, _ mode: TaskMode) {
        guard let (c, t) = copy(ids[key]) else { Issue.record("no \(key) on screen"); return }
        s.updateTaskMode(categoryID: c.id, taskID: t.id, mode: mode)
    }
    func clearDate(_ key: String) {
        guard let (c, t) = copy(ids[key]) else { Issue.record("no \(key) on screen"); return }
        s.setTaskDate(categoryID: c.id, taskID: t.id, lastDay: nil)
    }
    func delete(_ key: String) {
        guard let (c, t) = copy(ids[key]) else { Issue.record("no \(key) on screen"); return }
        s.deleteTask(categoryID: c.id, taskID: t.id)
    }
    func tick(_ key: String) {
        guard let (c, t) = copy(ids[key]) else { Issue.record("no \(key) on screen"); return }
        s.toggleTask(categoryID: c.id, taskID: t.id)
    }

    // MARK: Typing

    /// ✨ on the main phone, then `checkKept`.
    @discardableResult
    func type(_ key: String, _ line: String, in card: String, model: ((String) -> ParsedTask)? = nil, stepName: String) -> (id: UUID, weekStart: DayKey)? {
        let placed = phone.smartAdd(line, in: card, model: model)
        if live { phone.checkKept(typed: line, placed, "\(stepName) “\(line)”") }
        if let placed { ids[key] = placed.id }
        step(stepName)
        return placed
    }

    /// The same line on a fresh phone at this moment with these cards: by Return, and by ✨ with
    /// a model's answer; what each placed.
    func sidePlace(_ line: String, in card: String, how: String, model: ((String) -> ParsedTask)? = nil) -> (ChecklistTask, DayKey)? {
        let side = LogicPhone(clock: TestClock(2100, 1, 3, hour: 8, timeZone: "America/Los_Angeles"))
        side.clock.now = phone.clock.now
        side.comeBack()
        for name in ["Bakery", "Money", "Home"] where !side.hasCard(name) { side.store.addCategory(name: name, symbol: "star") }
        let placed: (id: UUID, weekStart: DayKey)?
        switch how {
        case "return": placed = side.pressReturn(line, in: card)
        default: placed = side.smartAdd(line, in: card, model: model)
        }
        if live { side.checkKept(typed: line, placed, "side \(how) “\(line)”") }
        side.checkToday("side \(how) “\(line)”")
        guard let placed, let w = side.store.weeks.first(where: { $0.startDay == placed.weekStart }),
              let t = w.categories.flatMap(\.tasks).first(where: { $0.id == placed.id }) else { return nil }
        return (t, placed.weekStart)
    }

    // MARK: The timeline

    func live(_ upTo: Int) {
        // ---------------- Scenario 1: her week typed, Jan 3 → Jan 9 ----------------
        part(1) {
            for (name, symbol) in [("Bakery", "birthday.cake"), ("Money", "dollarsign.circle"), ("Home", "house")] where !phone.hasCard(name) {
                s.addCategory(name: name, symbol: symbol)
            }
            step("S1 cards, step 1")
            let lines: [(String, String, String)] = [
                ("invoice", "invoice acme friday", "Money"),
                ("flour", "order flour tuesday", "Bakery"),
                ("ovens", "deep clean ovens saturday", "Bakery"),
                ("supplier", "call supplier tomorrow", "Bakery"),
                ("rent", "pay rent on the 1st", "Money"),
                ("market", "farmers market every saturday", "Bakery"),
            ]
            for (i, (key, line, card)) in lines.enumerated() {
                let placed = type(key, line, in: card, stepName: "S1 ✨ typed, step \(2 + i)")
                // Return on the same line (a fresh phone, the same moment): the same task?
                if live, let placed, let main = s.weeks.first(where: { $0.startDay == placed.weekStart })?.categories.flatMap(\.tasks).first(where: { $0.id == placed.id }) {
                    log("✨ “\(line)” → week \(placed.weekStart): \(desc(main))")
                    if let (r, rw) = sidePlace(line, in: card, how: "return") {
                        log("⏎ “\(line)” → week \(rw): \(desc(r))")
                        expect(r.title == main.title && r.mode == main.mode && r.dayOfWeek == main.dayOfWeek && r.expiresOn == main.expiresOn
                               && r.dateIsDay == main.dateIsDay && rw == placed.weekStart,
                               "S1 “\(line)”: Return gave \(desc(r)) in week \(rw), ✨ gave \(desc(main)) in week \(placed.weekStart)")
                    }
                    // A day typed is a date (H1): this week's day, or next week's once gone by.
                    if key == "invoice" { expect(main.expiresOn == day(1, 8) && main.dateIsDay == true, "S1 invoice acme friday: \(desc(main)), expected Fri Jan 8 (Jan 1 had gone by), dated by its day") }
                    if key == "flour" { expect(main.expiresOn == day(1, 5), "S1 order flour tuesday: \(desc(main)), expected Tue Jan 5") }
                    if key == "ovens" { expect(main.expiresOn == day(1, 9), "S1 deep clean ovens saturday: \(desc(main)), expected Sat Jan 9") }
                    if key == "supplier" { expect(main.expiresOn == day(1, 4), "S1 call supplier tomorrow: \(desc(main)), expected Mon Jan 4") }
                    if key == "rent" { expect(main.expiresOn == day(2, 1), "S1 pay rent on the 1st: \(desc(main)), expected Feb 1") }
                    if key == "market" { expect(main.mode == .repeating && main.dayOfWeek == 7 && main.expiresOn == nil, "S1 farmers market every saturday: \(desc(main)), expected Repeating, Saturday, no date") }
                }
            }
            // Two model shapes (side phones): the words back as a plain checkbox; a model that
            // renames the task with words not typed (H4).
            if live {
                let shapes: [(String, String, (String) -> ParsedTask, (String) -> ParsedTask)] = [
                    ("invoice acme friday", "Money",
                     { w in ParsedTask(title: w) },
                     { _ in var p = ParsedTask(title: "Invoice for Acme Corp"); p.day = 6; return p }),
                    ("farmers market every saturday", "Bakery",
                     { w in ParsedTask(title: w) },
                     { _ in var p = ParsedTask(title: "Saturday market visit", mode: .repeating); p.day = 7; return p }),
                    ("order flour tuesday", "Bakery",
                     { w in ParsedTask(title: w) },
                     { _ in var p = ParsedTask(title: "Order flour from Bob's Mill"); p.day = 3; return p }),
                ]
                for (line, card, plain, renaming) in shapes {
                    let a = sidePlace(line, in: card, how: "model", model: plain)
                    let b = sidePlace(line, in: card, how: "model", model: renaming)
                    log("model plain “\(line)” → \(a.map { desc($0.0) + " wk \($0.1)" } ?? "nothing")")
                    log("model renaming “\(line)” → \(b.map { desc($0.0) + " wk \($0.1)" } ?? "nothing")")
                    let typed = Set(line.lowercased().split(separator: " ").map(String.init))
                    if let b {
                        let invented = b.0.title.lowercased().split(separator: " ").map(String.init).filter { !typed.contains($0) }
                        expect(invented.isEmpty, "S1 H4 “\(line)”: a renaming model's name “\(b.0.title)” kept words not typed: \(invented)")
                    }
                    if let a, let b {
                        expect(a.0.expiresOn == b.0.expiresOn && a.0.dayOfWeek == b.0.dayOfWeek && a.0.mode == b.0.mode,
                               "S1 “\(line)”: the two model shapes placed differently: \(desc(a.0)) vs \(desc(b.0))")
                    }
                }
            }
            // "Invoice Acme Fri" again in the same card, then "invoice acme jan 14".
            type("invoice2", "Invoice Acme Fri", in: "Money", stepName: "S1 ✨ typed again, step 8")
            type("invoice14", "invoice acme jan 14", in: "Money", stepName: "S1 ✨ typed a date a week on, step 9")
            if live {
                // The day tasks stay here, dated next week (their days had gone by on Sunday; pick
                // 4a, 2026-12-16: until then they went into next week).
                let money = phone.card("Money")
                let inv = shown(ids["invoice"])?.task, inv2 = shown(ids["invoice2"])?.task, inv14 = copy(ids["invoice14"])?.task
                log("invoice: \(inv.map(desc) ?? "-") / again: \(inv2.map(desc) ?? "-") / jan 14: \(inv14.map(desc) ?? "-")")
                log("Money duplicates: \(dups("Money"))")
                expect(inv2.map { money.duplicateTaskIDs.contains($0.id) } == true && inv.map { money.duplicateTaskIDs.contains($0.id) } == true,
                       "S1 T3: “Invoice Acme Fri” typed twice (both Jan 8) isn't marked Duplicate: \(dups("Money"))")
                expect(inv14.map { !money.duplicateTaskIDs.contains($0.id) } == true,
                       "S1 T3: “invoice acme jan 14” (a week on) marked Duplicate")
                expect(inv14?.expiresOn == day(1, 14), "S1 invoice acme jan 14: \(inv14.map(desc) ?? "-")")
                // The Weeks calendar's rings: next week holds Jan 4, 5, 8 (x2), 9, 14 is the week after.
                let next = phone.calendarWeek(of: day(1, 5))
                log("calendar week of Jan 4: days \(next.days.sorted().map(\.description)) cards \(next.cards.map { "\($0.name): \($0.dates.map(\.description))" })")
                for d in [day(1, 4), day(1, 5), day(1, 8), day(1, 9)] {
                    expect(next.days.contains(d), "S1 Weeks calendar: no ring on \(d) for a day typed")
                }
                logReminders()
                // Date Reminders: Smart Add made the day tasks One-Time (a day said is One-Time):
                // "is tomorrow".
                for (key, dateDay) in [("invoice", day(1, 7)), ("flour", day(1, 4)), ("ovens", day(1, 8)), ("supplier", day(1, 3))] {
                    let title = shown(ids[key])?.task.title ?? s.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.id == ids[key] }?.title ?? key  // "tomorrow" is in next week
                    let r = s.expiryReminders.filter { $0.title.hasPrefix(title) && $0.day == dateDay }
                    expect(!r.isEmpty, "S1 no Date Reminder on \(dateDay) for “\(title)”")
                }
                phone.viewToday()
            }
            dumpWeek("S1 end")
            step("S1 end, step 10")
            // A few days on, to Saturday Jan 9.
            let roll = go(1, 4)
            log("Last Week Jan 4: carried \(roll?.carriedOver.map(\.task.title) ?? []) left \(roll?.leftBehind.map(\.task.title) ?? [])")
            step("S1 Mon Jan 4, step 11")
            dumpWeek("S1 Jan 4", ahead: 1)
            if live {
                // On its day: Call supplier is today; reminders for Tuesday's flour come today at 9.
                expect(!phone.reminders(for: "Order flour").isEmpty, "S1 Jan 4: no reminder for Order flour (Tue Jan 5)")
            }
            phone.checkTodaySurvivesRelaunch("S1 relaunch")
        }

        // ---------------- Scenario 2: she changes her mind, Jan 5 → Jan 16 ----------------
        // (Day one is a Sunday, so her week began Jan 4; she starts changing it on Sat Jan 9.)
        part(2) {
            go(1, 5)
            step("S2 Tue Jan 5, step 0")
            // She sees ⧉ Duplicate and deletes the second Invoice Acme.
            delete("invoice2")
            step("S2 delete the duplicate, step 1")
            // "order flour" (One-Time from Smart Add), given a day gone by (Monday, on Tuesday): next week.
            pickMode("flour", .oneTime)
            step("S2 flour One-Time, step 2")
            // "deep clean ovens saturday" made Carry Over (a deadline by day).
            pickMode("ovens", .carryOver)
            if let o = copy(ids["ovens"])?.task { log("ovens Carry Over: \(desc(o))"); expect(o.expiresOn == day(1, 9) && o.dayOfWeek == 7, "S2 ovens Carry Over: \(desc(o))") }
            logReminders()
            expect(phone.reminders(for: "Deep clean").contains { $0.title.contains("is due") }, "S2 T2 Carry Over ovens (a deadline by day): reminder \(phone.reminders(for: "Deep clean").map(\.title)), expected “is due”")
            step("S2 ovens Carry Over, step 2b")
            if let f = copy(ids["flour"])?.task { ids["flour"] = f.id; log("flour One-Time: \(desc(f))") }
            pickDay("flour", 2)
            let flourWent = s.weeks.first { $0.startDay == day(1, 11) }?.categories.flatMap(\.tasks).first { $0.id == ids["flour"] }
            log("flour given Monday: here \(shown(ids["flour"]).map { desc($0.task) } ?? "gone"), next week \(flourWent.map(desc) ?? "-")")
            expect(flourWent?.expiresOn == day(1, 11), "S2 One-Time flour given Monday (gone by): expected Mon Jan 11 in next week, got \(flourWent.map(desc) ?? "nothing")")
            s.addedElsewhere = nil
            step("S2 flour Monday, step 3")
            // In next week, Any: the date goes.
            phone.view(weeksAhead: 1)
            pickDay("flour", nil)
            if let f = copy(ids["flour"])?.task {
                log("flour Any (next week): \(desc(f))")
                expect(f.expiresOn == nil && f.dayOfWeek == nil && f.dateIsDay == nil, "S2 flour Any: \(desc(f))")
            }
            phone.viewToday()
            step("S2 flour Any, step 4")
            // Mode toggles on a day task: invoice acme (One-Time, Fri Jan 8), first Carry Over.
            pickMode("invoice", .carryOver)
            if let inv = copy(ids["invoice"])?.task { log("invoice → Carry Over: \(desc(inv))") }
            step("S2 invoice Carry Over, step 4b")
            if let inv = copy(ids["invoice"])?.task { ids["invoice"] = inv.id; log("invoice before toggles: \(desc(inv))") }
            pickMode("invoice", .repeating)
            if let inv = copy(ids["invoice"])?.task {
                log("invoice → Repeating: \(desc(inv))")
                expect(inv.expiresOn == nil && inv.dayOfWeek == 6, "S2 T4 Carry Over → Repeating: date its day made not cleared or day lost: \(desc(inv))")
            }
            step("S2 invoice Repeating, step 5")
            pickMode("invoice", .oneTime)
            if let inv = copy(ids["invoice"])?.task {
                log("invoice → One-Time: \(desc(inv))")
                expect(inv.expiresOn == day(1, 8) && inv.dateIsDay == true, "S2 T4 Repeating → One-Time: expected this week's Friday, Jan 8: \(desc(inv))")
            }
            step("S2 invoice One-Time, step 6")
            pickMode("invoice", .repeating)
            if let inv = copy(ids["invoice"])?.task {
                log("invoice → Repeating again: \(desc(inv))")
                expect(inv.expiresOn == nil && inv.dayOfWeek == 6, "S2 T4 One-Time → Repeating: \(desc(inv))")
            }
            step("S2 invoice Repeating again, step 7")
            // A typed date (not a day's): invoice acme jan 14 made Repeating keeps its date?
            pickMode("invoice14", .repeating)
            if let inv = copy(ids["invoice14"])?.task {
                log("invoice jan 14 → Repeating: \(desc(inv))")
                expect(inv.expiresOn == day(1, 14), "S2 T4 a typed date made Repeating lost it: \(desc(inv))")
            }
            step("S2 invoice jan 14 Repeating, step 8")
            pickMode("invoice14", .carryOver)
            if let inv = copy(ids["invoice14"])?.task { log("invoice jan 14 → Carry Over: \(desc(inv))") }
            step("S2 invoice jan 14 back to Carry Over, step 9")
            // Farmers market (Repeating, Saturday): Every Week from Sat Jan 16, then the Day row's Sunday.
            phone.setEveryWeek("Farmers", in: "Bakery", day(1, 16))
            if let m = phone.find("Farmers", in: "Bakery") { log("market Every Week: \(desc(m))") }
            step("S2 market Every Week, step 10")
            phone.pickDay("Farmers", in: "Bakery", 1)
            if let m = phone.find("Farmers", in: "Bakery") {
                log("market given Sunday: \(desc(m))")
                expect(m.dayOfWeek == 1 && m.expiresOn.map(weekday) == 1, "S2 Every Week market given Sunday: \(desc(m))")
            }
            step("S2 market Sunday, step 11")
            // Clear Date on a day task: "bake test batch monday" typed on Saturday → Mon Jan 11.
            type("batch", "bake test batch monday", in: "Bakery", stepName: "S2 ✨ typed, step 12")
            phone.view(weeksAhead: 1)
            if let b = copy(ids["batch"])?.task { log("batch: \(desc(b))") }
            clearDate("batch")
            if let b = copy(ids["batch"])?.task {
                log("batch Clear Date: \(desc(b))")
                expect(b.expiresOn == nil && b.dayOfWeek == nil && b.dateIsDay == nil, "S2 Clear Date on a day task left: \(desc(b))")
            }
            phone.viewToday()
            step("S2 batch Clear Date, step 13")
            // The Reminder switch on the rent (a date: Date Reminders on).
            if let (c, r) = copy(ids["rent"]) {
                s.setRemindersOff(categoryID: c.id, taskID: r.id, off: true)
                log("rent reminders off: \(desc(shown(r.id)?.task ?? r)); reminders \(phone.reminders(for: "Pay rent").map { "\($0.day) \($0.title)" })")
                expect(phone.reminders(for: "Pay rent").isEmpty, "S2 rent's reminders off but a Date Reminder is scheduled")
            }
            step("S2 rent reminders off, step 14")
            // Saturday: deep clean ovens is today; not done.
            go(1, 9)
            dumpWeek("S2 Jan 9")
            // Sunday Jan 10, Monday Jan 11 (Last Week).
            go(1, 10)
            if let o = copy(ids["ovens"])?.task {
                log("ovens Sun Jan 10: \(desc(o)) late:\(isLate(o))")
                expect(isLate(o), "S2 T2 deep clean ovens (Carry Over, Sat Jan 9) unfinished on Sunday isn't late: \(desc(o))")
            }
            step("S2 Jan 10, step 15")
            let roll = go(1, 11)
            log("Last Week Jan 11: carried \(roll?.carriedOver.map(\.task.title) ?? []) left \(roll?.leftBehind.map(\.task.title) ?? []) done \(roll?.done.map(\.task.title) ?? [])")
            dumpWeek("S2 Jan 11")
            if let o = copy(ids["ovens"])?.task {
                expect(isLate(o) && o.expiresOn == day(1, 9), "S2 T2 deep clean ovens carried to Jan 11's week: \(desc(o)) late:\(isLate(o))")
            } else {
                expect(false, "S2 T2 deep clean ovens (unfinished Carry Over day task, a deadline) didn't carry into Jan 11's week")
            }
            expect(roll?.carriedOver.contains { $0.task.title.hasPrefix("Deep clean") } == true, "S2 Last Week Jan 11 doesn't list Deep clean ovens as carried over")
            if let rent = copy(ids["rent"])?.task { expect(rent.remindersOff == true, "S2 T9 rent's copy in Jan 11's week has its reminders back on: \(desc(rent))") }
            expect(phone.reminders(for: "Pay rent").isEmpty, "S2 rent's reminders off, but scheduled after a week change")
            step("S2 Jan 11 Last Week, step 16")
            // Mid-week: she checks the ovens off on Wednesday; flour Tuesday.
            go(1, 13)
            tick("ovens")
            step("S2 ovens done, step 17")
            go(1, 16)
            dumpWeek("S2 Jan 16")
            step("S2 Jan 16, step 18")
            phone.checkTodaySurvivesRelaunch("S2 relaunch")
        }

        // ---------------- Scenario 3: Sunday weeks midway, Jan 17 → Feb 6 ----------------
        part(3) {
            go(1, 17)
            let roll = go(1, 18)
            log("Last Week Jan 18: carried \(roll?.carriedOver.map(\.task.title) ?? []) left \(roll?.leftBehind.map(\.task.title) ?? [])")
            step("S3 Jan 18, step 1")
            // This week: a carry-over task with no day, and two day tasks.
            type("register", "count register drawer", in: "Bakery", stepName: "S3 typed, step 2")
            type("restock", "restock sugar sunday", in: "Bakery", stepName: "S3 typed, step 3")
            type("mop", "mop floors tuesday", in: "Home", stepName: "S3 typed, step 4")
            // Next week edited (saved), and a task there given a day.
            phone.view(weeksAhead: 1)
            if let p = phone.addTyped("staff schedule draft", in: "Bakery") { ids["staff"] = p.id }
            step("S3 next week task, step 5")
            pickDay("staff", 5)
            if let t = copy(ids["staff"])?.task { log("staff (next week) given Thursday: \(desc(t))"); expect(t.expiresOn == day(1, 28), "S3 staff Thursday next week: \(desc(t))") }
            phone.viewToday()
            step("S3 staff Thursday, step 6")
            // This week's count register given Friday, its copy in next week's saved week.
            pickDay("register", 6)
            if let t = copy(ids["register"])?.task { log("register Friday: \(desc(t))") }
            phone.view(weeksAhead: 1)
            log("register's copy next week: \(copy(ids["register"]).map { desc($0.task) } ?? "none")")
            phone.viewToday()
            step("S3 register Friday, step 7")
            // …and the Repeating invoice acme given Thursday, its copy next week.
            pickDay("invoice", 5)
            phone.view(weeksAhead: 1)
            if let c = copy(ids["invoice"])?.task { log("invoice copy next week: \(desc(c))"); expect(c.dayOfWeek == 5, "S3 T6 Repeating invoice given Thursday: next week's saved copy \(desc(c))") }
            phone.viewToday()
            step("S3 invoice Thursday, step 8")
            dumpWeek("S3 before switch")
            // Wednesday Jan 20: Sunday weeks.
            go(1, 20)
            step("S3 Jan 20, step 9")
            let orderBefore = phone.week.categories.map { ($0.name, $0.orderedTasks(firstWeekday: s.firstWeekday).map(\.title)) }
            phone.setSundayWeeks(true)
            step("S3 Sunday weeks, step 10")
            log("week now \(phone.week.startDay); stayedNote \(s.stayedNote.map { "\($0.title)" } ?? "-")")
            dumpWeek("S3 after switch")
            if live {
                for (key, label) in [("restock", "restock sugar"), ("mop", "mop floors"), ("register", "count register")] {
                    guard let t = copy(ids[key])?.task else { log("\(label): not in this week"); continue }
                    if let d = t.expiresOn, t.dayOfWeek != nil {
                        let inWeek = d >= phone.week.startDay && d <= phone.week.startDay.adding(days: 6)
                        expect(inWeek, "S3 T1 \(label) has day \(t.dayOfWeek!) and date \(d), outside its week \(phone.week.startDay) after Sunday weeks: \(desc(t))")
                    }
                    expect(!isLate(t) || (t.expiresOn.map { $0 < phone.today } ?? false),
                           "S3 T1 \(label) reads late on \(phone.today), its date \(t.expiresOn.map(\.description) ?? "-") not gone by: \(desc(t))")
                }
                let orderAfter = phone.week.categories.map { ($0.name, $0.orderedTasks(firstWeekday: s.firstWeekday).map(\.title)) }
                for (name, titles) in orderBefore {
                    if let after = orderAfter.first(where: { $0.0 == name })?.1 {
                        let common = titles.filter { after.contains($0) }
                        expect(common == after.filter { titles.contains($0) }, "S3 card order of \(name) changed by Sunday weeks: \(titles) → \(after)")
                    }
                }
            }
            phone.relaunch()
            step("S3 relaunch, step 11")
            go(1, 24)
            step("S3 Sun Jan 24, step 12")
            dumpWeek("S3 Jan 24")
            go(1, 28)
            tick("staff")
            step("S3 staff done, step 13")
            go(1, 31)
            step("S3 Jan 31, step 14")
            go(2, 6)
            dumpWeek("S3 Feb 6")
            step("S3 Feb 6, step 15")
            phone.checkTodaySurvivesRelaunch("S3 relaunch")
        }

        // ---------------- Scenario 4: old data and the long run, Feb 7 → Feb 27 ----------------
        part(4) {
            go(2, 7)
            step("S4 Sun Feb 7, step 1")
            // A goal and a days task, as typed.
            type("loaves", "sell 300 loaves this week", in: "Bakery", stepName: "S4 typed goal, step 2")
            type("walk", "walk 3 days a week", in: "Home", stepName: "S4 typed days task, step 3")
            // Next week saved (a task added there).
            phone.view(weeksAhead: 1)
            phone.addTyped("plan valentines boxes", in: "Bakery")
            phone.viewToday()
            step("S4 next week saved, step 4")
            // Old data: what a 1.3 build before Dec 13 saved: days with no dates. A path no control
            // takes today, written straight into the store.
            let thisStart = phone.week.startDay
            let nextStart = thisStart.adding(days: 7)
            var oldOneTime = ChecklistTask(title: "Wipe display case", mode: .oneTime)
            oldOneTime.dayOfWeek = 3  // Tuesday Feb 9
            oldOneTime.daySetOn = day(2, 7)
            var oldCarry = ChecklistTask(title: "Order cake boxes", mode: .carryOver)
            oldCarry.dayOfWeek = 2  // Monday Feb 8
            oldCarry.daySetOn = day(2, 2)  // set in a week now past
            var oldLater = ChecklistTask(title: "Sharpen bread knives", mode: .carryOver)
            oldLater.dayOfWeek = 5  // Thursday of next week, Feb 18
            oldLater.daySetOn = day(2, 7)
            var oldGoalDay = phone.find("Sell", in: "Bakery")
            oldGoalDay?.dayOfWeek = 6
            if let wi = s.weeks.firstIndex(where: { $0.startDay == thisStart }), let ci = s.weeks[wi].categories.firstIndex(where: { $0.name == "Bakery" }) {
                s.weeks[wi].categories[ci].tasks.append(oldOneTime)
                s.weeks[wi].categories[ci].tasks.append(oldCarry)
                if let g = oldGoalDay, let gi = s.weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == g.id }) { s.weeks[wi].categories[ci].tasks[gi] = g }
            } else { Issue.record("S4 no saved week \(thisStart)") }
            if let wi = s.weeks.firstIndex(where: { $0.startDay == nextStart }), let ci = s.weeks[wi].categories.firstIndex(where: { $0.name == "Bakery" }) {
                s.weeks[wi].categories[ci].tasks.append(oldLater)
            } else { Issue.record("S4 no saved week \(nextStart)") }
            s.save()
            ids["wipe"] = oldOneTime.id; ids["boxes"] = oldCarry.id; ids["knives"] = oldLater.id
            phone.relaunch()
            dumpWeek("S4 old data relaunched")
            if live {
                for (key, want) in [("wipe", day(2, 9)), ("boxes", day(2, 8))] {
                    let t = copy(ids[key])?.task
                    expect(t?.expiresOn == want && t?.dateIsDay == true, "S4 T5 old \(key) after load: \(t.map(desc) ?? "gone"), expected \(want)")
                }
                phone.view(weeksAhead: 1)
                let k = copy(ids["knives"])?.task
                expect(k?.expiresOn == day(2, 18), "S4 T5 old later-week knives after load: \(k.map(desc) ?? "gone"), expected Thu Feb 18")
                // This week's copies there: boxes's copy (a deadline) keeps this week's date.
                log("next week after load: " + phone.week.categories.flatMap(\.tasks).map(desc).joined(separator: " | "))
                phone.viewToday()
                if let g = phone.find("Sell", in: "Bakery") { expect(g.expiresOn == nil, "S4 T5 a goal with a day was given a date: \(desc(g))") }
                if let w = phone.find("Walk", in: "Home") { expect(w.expiresOn == nil, "S4 T5 a days task was given a date: \(desc(w))") }
            }
            step("S4 old data loaded, step 5")
            go(2, 8)
            step("S4 Feb 8, step 6")
            dumpWeek("S4 Feb 8")
            // Three weeks of ordinary use.
            go(2, 10)
            if live, let b = copy(ids["boxes"])?.task { expect(isLate(b), "S4 Order cake boxes (old Monday, Carry Over) not late on Wednesday: \(desc(b))") }
            tick("wipe")
            phone.tap("Sell", in: "Bakery", times: 3)
            type("valentine", "valentines cookies order friday", in: "Bakery", stepName: "S4 typed, step 7")
            step("S4 Feb 10, step 8")
            let r1 = go(2, 14)
            log("Last Week Feb 14: carried \(r1?.carriedOver.map(\.task.title) ?? []) left \(r1?.leftBehind.map(\.task.title) ?? [])")
            step("S4 Feb 14, step 9")
            dumpWeek("S4 Feb 14")
            tick("boxes")
            tick("knives")
            step("S4 boxes knives done, step 10")
            let r2 = go(2, 21)
            log("Last Week Feb 21: carried \(r2?.carriedOver.map(\.task.title) ?? []) left \(r2?.leftBehind.map(\.task.title) ?? [])")
            step("S4 Feb 21, step 11")
            type("taxes", "quarterly taxes friday", in: "Money", stepName: "S4 typed, step 12")
            go(2, 27)
            dumpWeek("S4 Feb 27")
            step("S4 Feb 27, step 13")
            phone.relaunch()
            step("S4 relaunch, step 14")
            phone.checkTodaySurvivesRelaunch("S4 relaunch")
        }
    }
}

@MainActor @Suite(.serialized)
struct PersonaNoraTests {
    @Test("Nora 1: her week typed, Jan 3 → Jan 9")
    func herWeekTyped() { NoraLife(through: 1).live(1) }

    @Test("Nora 2: she changes her mind, Jan 5 → Jan 16")
    func changesHerMind() { NoraLife(through: 2).live(2) }

    @Test("Nora 3: Sunday weeks midway, Jan 17 → Feb 6")
    func sundayWeeks() { NoraLife(through: 3).live(3) }

    @Test("Nora 4: old data (days with no dates, written straight into the store) and the long run, Feb 7 → Feb 27")
    func oldDataLongRun() { NoraLife(through: 4).live(4) }
    // MARK: Repros

    /// A Repeating task on Every Week whose weekday is the week's first day: once that day has
    /// gone by, the week's copy holds next week's date, reads "late" all week, and next week's
    /// Last Week lists it as Left Behind (pick 13a: an Every Week Repeating task's dates aren't
    /// left behind). Monday weeks, no week-start switch.
    @Test("Repro: Every Week on the week's first day reads late and is left behind")
    func everyWeekFirstDayLate() {
        let phone = LogicPhone(clock: TestClock(2100, 1, 4, hour: 8, timeZone: "America/Los_Angeles"))  // Mon Jan 4
        phone.store.addCategory(name: "Bakery", symbol: "star")
        phone.smartAdd("staff meeting every monday", in: "Bakery")
        phone.setEveryWeek("Staff meeting", in: "Bakery", DayKey(year: 2100, month: 1, day: 4))
        phone.checkToday("R1 Every Week Monday")
        phone.pass(days: 1)  // Tue Jan 5
        phone.checkToday("R1 Tuesday")
        let t = phone.find("Staff meeting", in: "Bakery")!
        let late = t.isLate(inWeekStarting: phone.week.startDay, firstWeekday: phone.store.firstWeekday, today: phone.today)
        print("R1 Tue: \(t.mode) day \(t.dayOfWeek.map(String.init) ?? "-") date \(t.expiresOn.map(\.description) ?? "-") late \(late) rows \(phone.tasks("Bakery").filter { $0.title.hasPrefix("Staff") }.count)")
        #expect(t.expiresOn == DayKey(year: 2100, month: 1, day: 4) || !late,
                "Tue Jan 5: this week's Every Week Monday copy is dated \(t.expiresOn.map(\.description) ?? "-") (next week's) and reads “Mon · late”")
        let roll = phone.pass(days: 6)  // Mon Jan 11
        phone.checkToday("R1 next Monday")
        print("R1 Last Week: left \(roll?.leftBehind.map { "\($0.task.title) \($0.task.expiresOn.map(\.description) ?? "-") rep:\($0.task.dateRepeat.map { "\($0)" } ?? "-") noted:\(roll?.notedMissed.contains($0.id) == true) missed:\(roll?.missed[$0.id]?.map(\.description) ?? [])" } ?? [])")
        #expect(!(roll?.leftBehind.contains { $0.task.title.hasPrefix("Staff") } ?? false),
                "Last Week lists the Every Week Repeating “Staff meeting” as Left Behind")
    }

    /// The same in Sunday weeks, for a task made Every Week on Sunday (Nora's farmers market).
    @Test("Repro: Every Week on Sunday in Sunday weeks reads late from Monday")
    func everyWeekSundayLate() {
        let phone = LogicPhone(clock: TestClock(2100, 1, 3, hour: 8, timeZone: "America/Los_Angeles"))  // Sun Jan 3
        phone.setSundayWeeks(true)
        phone.store.addCategory(name: "Bakery", symbol: "star")
        phone.smartAdd("farmers market every sunday", in: "Bakery")
        phone.setEveryWeek("Farmers", in: "Bakery", DayKey(year: 2100, month: 1, day: 3))
        phone.pass(days: 1)  // Mon Jan 4
        phone.checkToday("R1b Monday")
        let t = phone.find("Farmers", in: "Bakery")!
        let late = t.isLate(inWeekStarting: phone.week.startDay, firstWeekday: phone.store.firstWeekday, today: phone.today)
        print("R1b Mon: date \(t.expiresOn.map(\.description) ?? "-") late \(late)")
        // Bug 2's fix: the week's row is its own date's copy (Jan 3), late only for that Sunday.
        #expect(t.expiresOn == DayKey(year: 2100, month: 1, day: 3) || !late, "Mon Jan 4, Sunday weeks: the Every Week Sunday market is dated \(t.expiresOn.map(\.description) ?? "-") and reads “Sun · late”")
    }

    /// H4: a model that renames "farmers market every saturday" to "Saturday market visit": the
    /// invented "visit" goes, but the typed "farmers" stays lost and the day word stays in the name.
    @Test("Repro: a renaming model's name keeps a day word and loses a typed word")
    func renamedNameLosesTypedWord() {
        let phone = LogicPhone(clock: TestClock(2100, 1, 4, hour: 8, timeZone: "America/Los_Angeles"))
        phone.store.addCategory(name: "Bakery", symbol: "star")
        let line = "farmers market every saturday"
        let placed = phone.smartAdd(line, in: "Bakery", model: { _ in var p = ParsedTask(title: "Saturday market visit", mode: .repeating); p.day = 7; return p })
        phone.checkKept(typed: line, placed, "R2")
        let t = phone.tasks("Bakery").first { $0.id == placed?.id }
        #expect(t?.title == "Farmers market", "a renaming model gave “\(t?.title ?? "-")” for “\(line)” (the plain shape gives “Farmers market”)")
    }

    /// Two dates in one line: "valentines cookies order friday" typed Wed Feb 10 takes Valentine's
    /// Day (Sun Feb 14), Carry Over, and the typed Friday goes without a word.
    @Test("Repro: a holiday in the words wins over a typed day")
    func holidayBeatsTypedDay() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 10, hour: 8, timeZone: "America/Los_Angeles"))  // Wed Feb 10
        phone.store.addCategory(name: "Bakery", symbol: "star")
        let line = "valentines cookies order friday"
        let placed = phone.smartAdd(line, in: "Bakery")
        phone.checkKept(typed: line, placed, "R3")
        let t = phone.store.weeks.flatMap(\.categories).flatMap(\.tasks).first { $0.id == placed?.id }
        print("R3: \(t.map { "\($0.title) \($0.mode) day \($0.dayOfWeek.map(String.init) ?? "-") date \($0.expiresOn.map(\.description) ?? "-")" } ?? "-")")
        #expect(t?.expiresOn == DayKey(year: 2100, month: 2, day: 12), "“\(line)” on Wed Feb 10 is dated \(t?.expiresOn.map(\.description) ?? "-"), not Friday Feb 12")
    }
    /// A Carry Over day task (a deadline by day) carried into the next week keeps its day with
    /// last week's date: in the week of Jan 11, "Deep clean ovens" is Sat (Jan 16) and dated
    /// Sat Jan 9. `giveDaysTheirDates` drops a day whose date is outside the week, and a day and
    /// a date are one choice; rollover and sync keep it (`carriedCopy`, `withItsDatesDay` only
    /// adds a day). On Jan 16 the row's day is "Today" for a task due a week before.
    @Test("Repro: a carried day deadline keeps its day with last week's date")
    func carriedDeadlineKeepsDay() {
        let phone = LogicPhone(clock: TestClock(2100, 1, 4, hour: 8, timeZone: "America/Los_Angeles"))  // Mon Jan 4
        phone.store.addCategory(name: "Bakery", symbol: "star")
        phone.smartAdd("deep clean ovens saturday", in: "Bakery")
        phone.pickMode(.carryOver, "Deep clean", in: "Bakery")
        phone.checkToday("R4 Carry Over")
        phone.pass(days: 12)  // Sat Jan 16
        phone.checkToday("R4 Jan 16")
        let t = phone.find("Deep clean", in: "Bakery")!
        let due = t.dueDay(inWeekStarting: phone.week.startDay, firstWeekday: phone.store.firstWeekday)
        print("R4: day \(t.dayOfWeek.map(String.init) ?? "-") date \(t.expiresOn.map(\.description) ?? "-") dueDay \(due.map(\.description) ?? "-") week \(phone.week.startDay)")
        #expect(t.dayOfWeek == nil || (t.expiresOn.map { $0 >= phone.week.startDay } ?? true),
                "week of \(phone.week.startDay): the carried deadline has day \(t.dayOfWeek!) (\(due!), “Today”) and its date \(t.expiresOn!) a week before")
    }
}

