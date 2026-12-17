import Testing
import Foundation
@testable import Tasquel

/// Priya's scenarios for the logic test of 2026-12-14, on the shared harness
/// (`LogicTestDec14Harness.swift` and the five before it).
///
/// Priya Raman, 27, grad student with a part-time library job, Boston; day one Mon Nov 22,
/// 2100, 9 PM. Her life is one timeline, each event tagged with its scenario: a test plays every
/// event up to its own scenario, with the checks on only for its own scenario's events
/// (`PriyaDec14Life.part`, as `FelixLife` on Dec 13).
@MainActor
final class PriyaDec14Life {
    let phone = LogicPhone(clock: TestClock(2100, 11, 22, hour: 21, timeZone: "America/New_York"))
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
    func log(_ text: String) { if live { print("PRIYA \(phone.today): \(text)") } }
    func part(_ n: Int, _ body: () -> Void) {
        guard n <= through else { return }
        let was = live
        live = n == through
        body()
        live = was
    }
    func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }

    /// Forward to that day and hour; Priya opens the app then.
    @discardableResult
    func go(_ y: Int, _ m: Int, _ d: Int, hour: Int = 20) -> WeekRollUp? {
        let days = phone.today.days(to: day(y, m, d))
        precondition(days >= 0)
        return phone.pass(days: days, hour: hour)
    }

    func describe(_ t: ChecklistTask) -> String {
        "“\(t.title)” \(t.mode) id:\(t.id.uuidString.prefix(4)) day:\(t.dayOfWeek.map(String.init) ?? "-") date:\(t.expiresOn.map(\.description) ?? "-")\(t.expiresWithWeek ? "(wk)" : "") isDay:\(t.dateIsDay == true) setOn:\(t.expirySetOn.map(\.description) ?? "-") daySetOn:\(t.daySetOn.map(\.description) ?? "-") rep:\(t.dateRepeat.map { "\($0)" } ?? "-")/\(t.dateRepeatWeek.map(String.init) ?? "-") time:\(t.timeOfDay.map(String.init) ?? "-") remOff:\(t.remindersOff == true) carried:\(t.carriedFrom.map { String($0.uuidString.prefix(4)) } ?? "-") repeatsFrom:\(t.repeatsFrom.map { String($0.uuidString.prefix(4)) } ?? "-") due:\(t.isPastDue == true) done:\(t.isCompleted) type:\(t.taskType)"
    }
    /// Every week's tasks of a card, saved weeks only (no paging).
    func dumpSaved(_ card: String) {
        for w in s.weeks.sorted(by: { $0.startDay < $1.startDay }) {
            let tasks = w.categories.first { $0.name == card }?.tasks ?? []
            log("  saved wk \(w.startDay) \(card): " + (tasks.isEmpty ? "none" : tasks.map(describe).joined(separator: " | ")))
        }
    }
    func dumpShown(_ card: String) {
        let w = phone.week
        let tasks = phone.tasks(card)
        let late = tasks.filter { $0.isLate(inWeekStarting: w.startDay, firstWeekday: s.firstWeekday, today: phone.today) }.map(\.title)
        log("  shown wk \(w.startDay) \(card): " + tasks.map(describe).joined(separator: " | ") + "  late:\(late)")
    }
    func dumpRollUp(_ r: WeekRollUp?) {
        guard let r else { log("  Last Week: none"); return }
        func names(_ items: [WeekOverview.Item]) -> String { items.map { "\($0.task.title)[\($0.task.expiresOn.map(\.description) ?? "-")]" }.joined(separator: ", ") }
        log("  Last Week \(r.weekStart)…\(r.throughWeek): done [\(names(r.done))] carried [\(names(r.carriedOver))] left [\(names(r.leftBehind))] ranOut \(r.leftBehind.filter { r.ranOut.contains($0.id) }.map(\.task.title)) missed \(r.missed.map { id, d in "\(r.leftBehind.first { $0.id == id }?.task.title ?? id.uuidString.prefix(4).description):\(d)" }) noted \(r.notedMissed.count)")
    }
    func dumpReminders() {
        log("  reminders: " + s.expiryReminders.map { "\($0.title) @\($0.day)" }.joined(separator: "; "))
        log("  alerts: " + s.timeAlerts.map { "\($0.title) @\($0.day)" }.joined(separator: "; "))
    }

    // MARK: Old data (a path no control takes: the file a build before tonight saved)

    /// Writes into the saved weeks what the 1.2/early-1.3 build saved: days with no dates.
    func writeOldData() {
        // Last week (Nov 15): TA office hours, One-Time, Thursday, no date.
        var past = Week(startDay: day(2100, 11, 15))
        past.didFinalSync = true
        var lib = Tasquel.Category(name: "Library", symbol: "books.vertical")
        var ta = ChecklistTask(title: "TA office hours")
        ta.mode = .oneTime
        ta.dayOfWeek = 5
        ta.daySetOn = day(2100, 11, 15)
        lib.tasks = [ta]
        past.categories = [lib]
        var weeks = s.weeks
        guard let wi = weeks.firstIndex(where: { $0.startDay == day(2100, 11, 22) }),
              let ni = weeks.firstIndex(where: { $0.startDay == day(2100, 11, 29) }) else {
            Issue.record("old data: this week or next week isn't saved"); return
        }
        for ci in weeks[wi].categories.indices {
            for ti in weeks[wi].categories[ci].tasks.indices {
                let title = weeks[wi].categories[ci].tasks[ti].title
                if title == "Read ch. 4" { weeks[wi].categories[ci].tasks[ti].dayOfWeek = 4; weeks[wi].categories[ci].tasks[ti].daySetOn = day(2100, 11, 20) }
                if title == "Lab report" { weeks[wi].categories[ci].tasks[ti].dayOfWeek = 6; weeks[wi].categories[ci].tasks[ti].daySetOn = day(2100, 11, 22) }
            }
        }
        for ci in weeks[ni].categories.indices {
            for ti in weeks[ni].categories[ci].tasks.indices {
                let title = weeks[ni].categories[ci].tasks[ti].title
                if title == "Read ch. 4" { weeks[ni].categories[ci].tasks[ti].dayOfWeek = 4; weeks[ni].categories[ci].tasks[ti].daySetOn = day(2100, 11, 20) }
                if title == "Draft lit review" { weeks[ni].categories[ci].tasks[ti].dayOfWeek = 2; weeks[ni].categories[ci].tasks[ti].daySetOn = day(2100, 11, 22) }
            }
        }
        weeks.append(past)
        s.weeks = weeks.sorted { $0.startDay < $1.startDay }
        s.save()
    }

    func snapshotIDs() -> [DayKey: [String]] {
        Dictionary(s.weeks.map { w in (w.startDay, w.categories.flatMap { c in c.tasks.map { "\(c.name)/\($0.title)/\($0.id.uuidString.prefix(6))" } }) },
                   uniquingKeysWith: { a, _ in a })
    }

    // MARK: The timeline

    func live(_ upTo: Int) {
        // ---------------- Scenario 1: her old data, Nov 22 → Nov 28 ----------------
        part(1) {
            for (name, symbol) in [("School", "graduationcap"), ("Library", "books.vertical"), ("Home", "house"), ("Health", "figure.run")] where !phone.hasCard(name) {
                s.addCategory(name: name, symbol: symbol)
            }
            // Goals, as she typed them in 1.2 (no days that are dates: goals are left alone).
            let run = phone.smartAdd("run 15 km", in: "Health")
            let gym = phone.smartAdd("gym tue thu", in: "Health")
            log("goals: run \(run != nil) gym \(gym != nil)")
            dumpShown("Health")
            // Tasks with no day yet (the add row), then next week's saved week (an edit there).
            phone.addTyped("Lab report", in: "School", mode: .oneTime)
            phone.addTyped("Read ch. 4", in: "School", mode: .carryOver)
            phone.view(weeksAhead: 1)
            phone.addTyped("Draft lit review", in: "School", mode: .carryOver)
            phone.viewToday()
            // The old build's file: days with no dates (a path no control takes today).
            writeOldData()
            dumpSaved("School"); dumpSaved("Library"); dumpSaved("Health")
            let before = snapshotIDs()
            let rollUp = phone.relaunch()
            log("after relaunch:")
            dumpSaved("School"); dumpSaved("Library"); dumpSaved("Health")
            step("S1 old data relaunched, step 1")
            let after = snapshotIDs()
            // JB's pick 6b (2026-12-14): next week's copy of Read ch. 4 leaves with its date ahead
            // (a deadline), its own name kept for when it comes back; other weeks are unchanged.
            for (start, ids) in before where start != day(2100, 11, 29) {
                expect(after[start] == ids, "S1: week of \(start)'s tasks (IDs, order) changed on load: \(ids) → \(after[start] ?? [])")
            }
            _ = rollUp
            // By hand: which date, which day.
            let this = phone.find("Read ch", in: "School")
            expect(this?.expiresOn == day(2100, 11, 24) && this?.dayOfWeek == 4 && this?.dateIsDay == true,
                   "S1: Read ch. 4 should be Wed Nov 24 with its day: \(this.map(describe) ?? "gone")")
            let lab = phone.find("Lab", in: "School")
            expect(lab?.expiresOn == day(2100, 11, 26) && lab?.dayOfWeek == 6, "S1: Lab report should be Fri Nov 26: \(lab.map(describe) ?? "gone")")
            for t in phone.tasks("Health") {
                expect(t.expiresOn == nil, "S1: goal “\(t.title)” got a date: \(describe(t))")
            }
            if let past = s.weeks.first(where: { $0.startDay == day(2100, 11, 15) }), let ta = past.categories.flatMap(\.tasks).first {
                expect(ta.expiresOn == nil && ta.dayOfWeek == 5, "S1: last week's TA office hours changed: \(describe(ta))")
            } else { expect(false, "S1: last week's TA office hours is gone") }
            if let next = s.weeks.first(where: { $0.startDay == day(2100, 11, 29) }) {
                let school = next.categories.first { $0.name == "School" }?.tasks ?? []
                let copy = school.first { $0.title == "Read ch. 4" }
                // Pick 6b: a deadline isn't in weeks after it until its date has gone by.
                expect(copy == nil, "S1: next week has Read ch. 4 before its date Nov 24 has gone by: \(school.map(describe))")
                let draft = school.first { $0.title == "Draft lit review" }
                expect(draft?.expiresOn == day(2100, 11, 29) && draft?.dayOfWeek == 2, "S1: Draft lit review should be Mon Nov 29: \(draft.map(describe) ?? "gone")")
            }
            phone.pass(days: 1)
            log("Nov 23:"); dumpSaved("School")
            step("S1 a day on, step 2")
            phone.checkTodaySurvivesRelaunch("S1 end")
        }

        // ---------------- Scenario 2: deadlines and seminars, Nov 28 → Dec 17 ----------------
        part(2) {
            go(2100, 11, 28, hour: 20) // Sunday night
            let p1 = phone.smartAdd("paper 1 due friday", in: "School")
            phone.checkKept(typed: "paper 1 due friday", p1, "S2 paper ✨")
            log("paper ✨ placed in week \(p1?.weekStart.description ?? "-"), addedElsewhere \(s.addedElsewhere != nil)")
            step("S2 paper 1 ✨, step 1")
            let p2 = phone.pressReturn("paper 1 due friday", in: "School")
            phone.checkKept(typed: "paper 1 due friday", p2, "S2 paper Return")
            step("S2 paper 1 Return, step 2")
            phone.view(weeksAhead: 1)
            dumpShown("School")
            let dups = phone.card("School").duplicateTaskIDs
            log("School duplicates next week: \(phone.tasks("School").filter { dups.contains($0.id) }.map(\.title))")
            expect(dups.count == 2 || dups.isEmpty, "S2: two “paper 1” typed for the same Friday should be marked Duplicate: \(dups.count)")
            phone.viewToday()
            // She deletes the second one (it's in this week: a deadline stays here until Friday).
            if let p2 { s.deleteTask(categoryID: phone.cardID("School"), taskID: p2.id) }
            step("S2 one paper deleted, step 3")

            let r = go(2100, 11, 29, hour: 8) // Monday
            dumpRollUp(r)
            dumpShown("School")
            step("S2 new week, step 4")
            let rr = phone.smartAdd("seminar every tuesday 2pm", in: "School")
            phone.checkKept(typed: "seminar every tuesday 2pm", rr, "S2 seminar")
            dumpShown("School")
            if phone.find("seminar", in: "School")?.mode == .repeating {
                phone.setEveryWeek("seminar", in: "School", day(2100, 11, 30))
            } else { expect(false, "S2: seminar every tuesday isn't Repeating") }
            dumpShown("School")
            step("S2 seminar Every Week, step 5")
            let g = phone.smartAdd("submit grades by dec 15", in: "Library")
            phone.checkKept(typed: "submit grades by dec 15", g, "S2 grades")
            let rent = phone.smartAdd("pay rent on the 1st", in: "Home")
            phone.checkKept(typed: "pay rent on the 1st", rent, "S2 rent")
            let books = phone.pressReturn("return books wednesday", in: "Library")
            phone.checkKept(typed: "return books wednesday", books, "S2 books")
            log("books as typed: \(phone.find("Return books", in: "Library").map(describe) ?? "-")")
            if phone.find("Return books", in: "Library")?.mode != .carryOver { phone.pickMode(.carryOver, "Return books", in: "Library") }
            dumpShown("Library"); dumpShown("Home")
            step("S2 grades, rent, books, step 6")
            // A One-Time day task, toggled through the modes (T4).
            phone.addTyped("Email advisor", in: "School", mode: .oneTime)
            phone.pickDay("Email advisor", in: "School", 5)
            log("advisor Thu: \(phone.find("Email advisor", in: "School").map(describe) ?? "-")")
            step("S2 advisor Thursday, step 7")
            phone.pickMode(.repeating, "Email advisor", in: "School")
            let asRep = phone.find("Email advisor", in: "School")
            log("advisor → Repeating: \(asRep.map(describe) ?? "-")")
            expect(asRep?.dayOfWeek == 5 && asRep?.expiresOn == nil && asRep?.dateIsDay != true, "S2: to Repeating, the day's date should go, the day stay: \(asRep.map(describe) ?? "-")")
            step("S2 advisor Repeating, step 8")
            phone.pickMode(.carryOver, "Email advisor", in: "School")
            let asCO = phone.find("Email advisor", in: "School")
            log("advisor → Carry Over: \(asCO.map(describe) ?? "-")")
            expect(asCO?.expiresOn == day(2100, 12, 2) && asCO?.dayOfWeek == 5, "S2: from Repeating, the day should get this week's date: \(asCO.map(describe) ?? "-")")
            step("S2 advisor Carry Over, step 9")
            phone.pickMode(.oneTime, "Email advisor", in: "School")
            step("S2 advisor One-Time, step 10")

            // Wednesday night: books not returned (a Carry Over day task past its day).
            go(2100, 12, 2, hour: 9)
            dumpShown("Library")
            let bk = phone.find("Return books", in: "Library")
            expect(bk?.isOverdue(today: phone.today) == true, "S2: Return books (Carry Over, Wed) past its day should be late (a deadline): \(bk.map(describe) ?? "-")")
            dumpReminders()
            log("books reminders: \(phone.reminders(for: "Return books").map(\.title))")
            step("S2 books late, step 11")
            // Skip on a day task: not repeating, so no Skip.
            if let bk { expect(!ChecklistStore.canSkip(bk), "S2: a day task (not repeating) shouldn't offer Skip") ; log("books canSkip: \(ChecklistStore.canSkip(bk)) skipsByDate \(bk.skipsByDate)") }

            let r2 = go(2100, 12, 6, hour: 8) // Monday
            dumpRollUp(r2)
            dumpShown("Library"); dumpShown("School")
            step("S2 week of Dec 6, step 12")
            // Skip the seminar on its date (Dec 7), then bring it back.
            phone.startSkip("seminar", in: "School")
            phone.confirmSkip("seminar", in: "School")
            log("Skipped: \(phone.skippedLines.map { "\($0.title) \($0.date?.description ?? "wk") back:\($0.canBringBack)" })")
            dumpShown("School")
            step("S2 seminar skipped, step 13")
            phone.bringBack("seminar")
            dumpShown("School")
            step("S2 seminar back, step 14")
            // The seminar moves to Thursdays.
            phone.pickDay("seminar", in: "School", 5)
            let sem = phone.find("seminar", in: "School")
            log("seminar → Thu: \(sem.map(describe) ?? "-")")
            expect(sem?.expiresOn == day(2100, 12, 9), "S2: seminar on Every Week given Thursday should date Thu Dec 9: \(sem.map(describe) ?? "-")")
            log("seminar alerts: \(phone.alerts(for: sem?.title ?? "").map { "\($0.day)" })")
            step("S2 seminar Thursday, step 15")
            // Search and the Weeks calendar's rings.
            let found = phone.search("books")
            log("search books: \(found.map { "\($0.item.task.title) wk \($0.item.weekStart?.description ?? "-")" })")
            expect(!found.isEmpty, "S2: search finds Return books")
            let cal = phone.calendarWeek(of: day(2100, 12, 6))
            log("Weeks calendar Dec 6: days \(cal.days.sorted()) cards \(cal.cards.map { "\($0.name):\($0.dates)" })")
            let calPrev = phone.calendarWeek(of: day(2100, 11, 29))
            log("Weeks calendar Nov 29: days \(calPrev.days.sorted()) cards \(calPrev.cards.map { "\($0.name):\($0.dates)" })")
            expect(calPrev.days.contains(day(2100, 12, 3)), "S2: the Weeks calendar should ring Fri Dec 3 (paper 1, a day task)")

            go(2100, 12, 13, hour: 8)
            dumpShown("Library"); dumpShown("School"); dumpShown("Home")
            step("S2 week of Dec 13, step 16")
            go(2100, 12, 17, hour: 20)
            step("S2 Dec 17, step 17")
            phone.checkTodaySurvivesRelaunch("S2 end")
        }

        // ---------------- Scenario 3: home for the holidays, Dec 18 → Jan 4 ----------------
        part(3) {
            go(2100, 12, 18, hour: 9) // Saturday morning, packing
            // Next week's day tasks, from next week's page (the Day row).
            phone.view(weeksAhead: 1)
            phone.addTyped("Wrap presents", in: "Home", mode: .oneTime)
            phone.pickDay("Wrap presents", in: "Home", 5) // Thu Dec 23
            phone.addTyped("Grade finals", in: "Library", mode: .carryOver)
            phone.pickDay("Grade finals", in: "Library", 4) // Wed Dec 22
            dumpShown("Home"); dumpShown("Library")
            step("S3 next week's day tasks, step 1")
            phone.viewToday()
            let call = phone.pressReturn("call grandma monday", in: "Home")
            phone.checkKept(typed: "call grandma monday", call, "S3 grandma")
            let gifts = phone.smartAdd("buy gifts friday", in: "Home")
            phone.checkKept(typed: "buy gifts friday", gifts, "S3 gifts")
            dumpSaved("Home"); dumpSaved("Library")
            dumpReminders()
            step("S3 packed, step 2")

            let r = go(2101, 1, 4, hour: 9) // back Tuesday
            dumpRollUp(r)
            dumpShown("Home"); dumpShown("Library"); dumpShown("School")
            dumpReminders()
            step("S3 back, step 3")
            if let r {
                for title in ["Wrap", "Call grandma", "Buy gifts", "Grade finals", "Submit grades", "Pay rent", "Seminar"] {
                    let left = r.leftBehind.first { $0.task.title.lowercased().hasPrefix(title.lowercased()) }
                    let carried = r.carriedOver.first { $0.task.title.lowercased().hasPrefix(title.lowercased()) }
                    log("  row \(title): left \(left.map { describe($0.task) + (r.ranOut.contains($0.id) ? " RAN OUT" : "") } ?? "-") carried \(carried.map { describe($0.task) } ?? "-")")
                }
            }
            if r?.leftBehind.contains(where: { $0.task.title.hasPrefix("Wrap") }) == true {
                let id = phone.bringFromLastWeek("Wrap", r)
                let brought = phone.tasks("Home").first { $0.id == id }
                log("brought Wrap: \(brought.map(describe) ?? "-")")
                step("S3 brought Wrap presents, step 4")
            } else { log("Wrap presents not in Left Behind") }
            dumpReminders()
            phone.checkTodaySurvivesRelaunch("S3 end")
        }

        // ---------------- Scenario 4: January, Jan 4 → Jan 25 ----------------
        part(4) {
            go(2101, 1, 9, hour: 21) // Sunday night
            let m = phone.pressReturn("meet advisor monday", in: "School")
            phone.checkKept(typed: "meet advisor monday", m, "S4 advisor")
            log("meet advisor: week \(m?.weekStart.description ?? "-") shown \(phone.week.startDay) addedElsewhere \(s.addedElsewhere != nil)")
            // Pick 4a (2026-12-16): a typed day gone by stays here, carrying over until next week's date.
            expect(m?.weekStart == day(2101, 1, 3), "S4: “monday” typed on Sunday should stay here, dated Jan 10")
            expect(phone.week.startDay == day(2101, 1, 3), "S4: the week shown should stay")
            step("S4 meet advisor, step 1")
            phone.view(weeksAhead: 1)
            dumpShown("School")
            phone.pickDay("meet advisor", in: "School", nil) // Any, in a later week
            let any = phone.find("meet advisor", in: "School")
            log("meet advisor → Any: \(any.map(describe) ?? "gone from this week")")
            expect(any != nil && any?.expiresOn == nil && any?.dayOfWeek == nil, "S4: Any should take the day's date away and keep the task here")
            step("S4 Any in a later week, step 2")
            phone.viewToday()
            go(2101, 1, 17, hour: 8)
            dumpShown("School")
            step("S4 Jan 17, step 3")
            go(2101, 1, 25, hour: 20)
            step("S4 Jan 25, step 4")
            phone.relaunch()
            step("S4 relaunched, step 5")
            phone.checkTodaySurvivesRelaunch("S4 end")
        }
    }
}

@MainActor @Suite(.serialized)
struct PersonaPriyaDec14Tests {
    @Test("S1 Priya's old data (written as a pre-tonight build saved it, a path no control takes), Nov 22 → 23")
    func oldData() { PriyaDec14Life(through: 1).live(1) }

    @Test("S2 Priya's deadlines and seminars, Nov 28 → Dec 17")
    func deadlinesAndSeminars() { PriyaDec14Life(through: 2).live(2) }

    @Test("S3 Priya home for the holidays, Dec 18 → Jan 4")
    func holidays() { PriyaDec14Life(through: 3).live(3) }

    @Test("S4 Priya's January, Jan 4 → Jan 25")
    func january() { PriyaDec14Life(through: 4).live(4) }

    // MARK: Repros

    @Test("Repro: Last Week's Bring on a ran-out day task keeps dateIsDay with no date (inv 36)")
    func reproBringKeepsDateIsDay() {
        let phone = LogicPhone(clock: TestClock(2100, 12, 20, hour: 9, timeZone: "America/New_York"))
        phone.store.addCategory(name: "Home", symbol: "house")
        phone.addTyped("Wrap presents", in: "Home", mode: .oneTime)
        phone.pickDay("Wrap presents", in: "Home", 5) // Thu Dec 23
        let rollUp = phone.pass(days: 7)
        let id = phone.bringFromLastWeek("Wrap", rollUp)
        let brought = phone.tasks("Home").first { $0.id == id }
        #expect(brought?.expiresOn == nil)
        #expect(brought?.dateIsDay != true, "brought without a date, still marked dated by its day")
        phone.checkDec14("Repro bring")
    }

    @Test("Repro: an Every Week seminar's gone-by date is in Last Week's Left Behind (pick 13a says not)")
    func reproEveryWeekLeftBehind() {
        let phone = LogicPhone(clock: TestClock(2100, 11, 29, hour: 8, timeZone: "America/New_York"))
        phone.store.addCategory(name: "School", symbol: "graduationcap")
        phone.smartAdd("seminar every tuesday 2pm", in: "School")
        phone.setEveryWeek("seminar", in: "School", DayKey(year: 2100, month: 11, day: 30))
        phone.pass(days: 3) // Thursday: opened after the seminar's Tuesday
        let rollUp = phone.pass(days: 4) // Monday
        let left = rollUp?.leftBehind.filter { $0.task.title.lowercased().hasPrefix("seminar") } ?? []
        print("PRIYA repro13a left: \(left.map { "\($0.task.title) \($0.task.expiresOn?.description ?? "-") noted:\(rollUp?.notedMissed.contains($0.id) == true) missed:\(rollUp?.missed[$0.id] ?? [])" })")
        #expect(left.isEmpty, "Every Week Repeating: its date isn't left behind (pick 13a)")
    }

    @Test("Repro: the same, never opened between (Monday to Monday)")
    func reproEveryWeekLeftBehindAway() {
        let phone = LogicPhone(clock: TestClock(2100, 11, 29, hour: 8, timeZone: "America/New_York"))
        phone.store.addCategory(name: "School", symbol: "graduationcap")
        phone.smartAdd("seminar every tuesday 2pm", in: "School")
        phone.setEveryWeek("seminar", in: "School", DayKey(year: 2100, month: 11, day: 30))
        let rollUp = phone.pass(days: 7)
        let left = rollUp?.leftBehind.filter { $0.task.title.lowercased().hasPrefix("seminar") } ?? []
        print("PRIYA repro13a-away left: \(left.map { "\($0.task.title) \($0.task.expiresOn?.description ?? "-") noted:\(rollUp?.notedMissed.contains($0.id) == true)" })")
        #expect(left.isEmpty, "Every Week Repeating: its date isn't left behind (pick 13a)")
    }

    @Test("Repro: old data (written as a pre-tonight build saved it): next week's saved copy of a Carry Over day task, renamed there, is deleted on load")
    func reproOldCopyDeleted() {
        let phone = LogicPhone(clock: TestClock(2100, 11, 22, hour: 21, timeZone: "America/New_York"))
        let s = phone.store
        s.addCategory(name: "School", symbol: "graduationcap")
        phone.addTyped("Read ch. 4", in: "School", mode: .carryOver)
        phone.view(weeksAhead: 1)
        guard let copy = phone.find("Read ch. 4", in: "School") else { Issue.record("no copy next week"); return }
        s.renameTask(categoryID: phone.cardID("School"), taskID: copy.id, newTitle: "Read ch. 4 + notes p. 30")
        phone.viewToday()
        // The old build's file: Wednesday on both, no dates (a path no control takes).
        var weeks = s.weeks
        for wi in weeks.indices { for ci in weeks[wi].categories.indices { for ti in weeks[wi].categories[ci].tasks.indices
            where weeks[wi].categories[ci].tasks[ti].title.hasPrefix("Read ch. 4") {
            weeks[wi].categories[ci].tasks[ti].dayOfWeek = 4
            weeks[wi].categories[ci].tasks[ti].daySetOn = DayKey(year: 2100, month: 11, day: 20)
        } } }
        s.weeks = weeks; s.save()
        phone.relaunch()
        let next = phone.store.weeks.first { $0.startDay == DayKey(year: 2100, month: 11, day: 29) }
        let after = next?.categories.flatMap(\.tasks).filter { $0.title.hasPrefix("Read ch. 4") } ?? []
        print("PRIYA reproOld next week after load: \(after.map { "\($0.title) id:\($0.id.uuidString.prefix(4)) day:\($0.dayOfWeek ?? -1) date:\($0.expiresOn?.description ?? "-") isDay:\($0.dateIsDay as Any) carried:\($0.carriedFrom?.uuidString.prefix(4) ?? "-") edited:\($0.isUserEdited)" }) copy was \(copy.id.uuidString.prefix(4))")
        phone.checkToday("Repro old copy, loaded")
        // Pick 6b: the copy leaves with its date ahead; its name comes back with it (below).
        phone.pass(days: 7)
        let shown = phone.tasks("School").filter { $0.title.hasPrefix("Read ch. 4") }
        print("PRIYA reproOld Nov 29: \(shown.map { "\($0.title) id:\($0.id.uuidString.prefix(4)) \($0.expiresOn?.description ?? "-")" })")
        #expect(shown.contains { $0.title == "Read ch. 4 + notes p. 30" }, "the copy's own name, given in next week, is lost")
    }

    @Test("Repro: a carried deadline from a day keeps its weekday as a day in weeks after its date (a loaded copy loses it)")
    func reproCarriedKeepsDay() {
        let phone = LogicPhone(clock: TestClock(2100, 11, 29, hour: 8, timeZone: "America/New_York"))
        phone.store.addCategory(name: "Library", symbol: "books.vertical")
        phone.addTyped("Return books", in: "Library", mode: .carryOver)
        phone.pickDay("Return books", in: "Library", 4) // Wed Dec 1
        phone.pass(days: 7) // Monday Dec 6
        let t = phone.find("Return books", in: "Library")
        let due = t?.dueDay(inWeekStarting: phone.week.startDay, firstWeekday: phone.store.firstWeekday)
        let overview = phone.store.weekOverview(for: phone.week)
        print("PRIYA reproCarried: day \(t?.dayOfWeek ?? -1) date \(t?.expiresOn?.description ?? "-") dueDay \(due?.description ?? "-") overview dates \(overview.dates.map { "\($0.task.title)" })")
        #expect(t?.dayOfWeek == nil, "carried past its date's week, it still has Wednesday as a day: due \(due?.description ?? "-") this week")
    }

    @Test("Repro: “paper due friday” isn't a day's date (dateIsDay) but “paper friday” is: Repeating keeps one date, clears the other")
    func reproDueFridayNotDay() {
        let phone = LogicPhone(clock: TestClock(2100, 11, 29, hour: 8, timeZone: "America/New_York"))
        phone.store.addCategory(name: "School", symbol: "graduationcap")
        phone.smartAdd("paper 1 due friday", in: "School")
        phone.smartAdd("paper 2 friday", in: "School")
        let p1 = phone.find("paper 1", in: "School"), p2 = phone.find("paper 2", in: "School")
        print("PRIYA reproDue: p1 \(p1?.mode as Any) \(p1?.expiresOn?.description ?? "-") isDay \(p1?.dateIsDay as Any); p2 \(p2?.mode as Any) \(p2?.expiresOn?.description ?? "-") isDay \(p2?.dateIsDay as Any)")
        phone.pickMode(.repeating, "paper 1", in: "School")
        phone.pickMode(.repeating, "paper 2", in: "School")
        let r1 = phone.find("paper 1", in: "School"), r2 = phone.find("paper 2", in: "School")
        print("PRIYA reproDue → Repeating: p1 \(r1?.expiresOn?.description ?? "-") day \(r1?.dayOfWeek ?? -1); p2 \(r2?.expiresOn?.description ?? "-") day \(r2?.dayOfWeek ?? -1)")
        #expect(r1?.expiresOn == r2?.expiresOn, "two Friday tasks typed with a weekday treated differently on Repeating")
    }

    /// The control path of the same (T6): Wednesday picked this week on a Carry Over task whose
    /// copy in next week's saved week has a name of its own; `viaDate` picks the date instead.
    func renamedCopyAfter(viaDate: Bool) -> [String] {
        let phone = LogicPhone(clock: TestClock(2100, 11, 22, hour: 21, timeZone: "America/New_York"))
        phone.store.addCategory(name: "School", symbol: "graduationcap")
        phone.addTyped("Read ch. 4", in: "School", mode: .carryOver)
        phone.view(weeksAhead: 1)
        guard let copy = phone.find("Read ch. 4", in: "School") else { Issue.record("no copy next week"); return [] }
        phone.store.renameTask(categoryID: phone.cardID("School"), taskID: copy.id, newTitle: "Read ch. 4 + notes p. 30")
        phone.viewToday()
        if viaDate { phone.setDate("Read ch. 4", in: "School", DayKey(year: 2100, month: 11, day: 24)) }
        else { phone.pickDay("Read ch. 4", in: "School", 4) }
        phone.checkToday("Repro renamed copy, picked")
        phone.view(weeksAhead: 1)
        let next = phone.tasks("School").map { "\($0.title) \($0.expiresOn?.description ?? "-")" }
        phone.viewToday()
        phone.pass(days: 7)
        let then = phone.tasks("School").map { "\($0.title) \($0.expiresOn?.description ?? "-")" }
        print("PRIYA renamed copy viaDate:\(viaDate) next week after pick: \(next); on Nov 29: \(then)")
        return then
    }

    @Test("Repro: Wednesday picked this week (a day is a date) on a Carry Over task loses next week's copy's own name")
    func reproPickDayLosesCopyName() {
        #expect(renamedCopyAfter(viaDate: false).contains { $0.hasPrefix("Read ch. 4 + notes") })
    }

    @Test("Reference (pre-tonight path, also fails): the same with Wed Nov 24 picked as a date")
    func referenceDateLosesCopyName() {
        #expect(renamedCopyAfter(viaDate: true).contains { $0.hasPrefix("Read ch. 4 + notes") })
    }
}
