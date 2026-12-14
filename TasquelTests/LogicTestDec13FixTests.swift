//
//  LogicTestDec13FixTests.swift
//  TasquelTests
//
//  The /logic-test of 2026-12-13 (`reviews/logic-test-2026-12-13/`): its repros, one per cause,
//  as the user picked them (2026-12-13): fix bugs 1–10, and (a) for decisions 11–16. On the
//  shared harness (`LogicTestHarness.swift` and the Dec 13 one before it).
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct LogicTestDec13FixTests {

    // MARK: Phones

    static func felix(_ m: Int = 10, _ d: Int = 1) -> LogicPhone {
        LogicPhone(clock: TestClock(2099, m, d, timeZone: "America/Denver"))
    }
    static func d(_ m: Int, _ day: Int, _ y: Int = 2099) -> DayKey { DayKey(year: y, month: m, day: day) }

    /// Hana's phone: Mon Feb 1, 2100, noon, Chicago, with Work, Home and Health.
    static func hana(zone: String = "America/Chicago") -> LogicPhone {
        let p = LogicPhone(clock: TestClock(2100, 2, 1, hour: 12, timeZone: zone))
        for (name, symbol) in [("Work", "briefcase"), ("Home", "house"), ("Health", "heart")] where !p.hasCard(name) {
            p.store.addCategory(name: name, symbol: symbol)
        }
        return p
    }
    static func isShift(_ t: ChecklistTask) -> Bool { t.title.lowercased().hasPrefix("shift") }

    /// Days pass one at a time, each day's shifts worked.
    static func workShifts(_ p: LogicPhone, days: Int) {
        for _ in 0..<days {
            p.pass(days: 1)
            for t in p.tasks("Work") where isShift(t) && !t.isCompleted && t.expiresOn == p.today {
                p.store.toggleTask(categoryID: p.cardID("Work"), taskID: t.id)
            }
        }
    }

    /// Amara's phone: Mon Jan 11, 2100 by default, New York, with Clients and Admin.
    static func amara(_ y: Int = 2100, _ m: Int = 1, _ d: Int = 11, zone: String = "America/New_York") -> LogicPhone {
        let p = LogicPhone(clock: TestClock(y, m, d, timeZone: zone))
        p.store.addCategory(name: "Clients", symbol: "person.2")
        p.store.addCategory(name: "Admin", symbol: "tray")
        return p
    }

    // MARK: 1. Bring Back after Sunday weeks

    @Test("1: Bring Back of a date skipped in a saved later week, after Sunday weeks, brings it back in the one week")
    func bringBackAfterSundayWeeks() {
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
        #expect(p.skippedLines.contains { $0.title == "Ski lessons" && $0.date == Self.d(12, 5) },
                "the week of Nov 29's Skipped: \(p.skippedLines.map { "\($0.title) \($0.date?.description ?? "-")" })")
        p.bringBack("Ski", date: Self.d(12, 5))
        p.checkToday("Dec 5 brought back")
        let starts = p.store.weeks.map(\.startDay)
        #expect(Set(starts).count == starts.count, "two saved weeks start on the same day: \(starts.map(\.description).sorted())")
        #expect(p.tasks("Errands").contains { $0.title == "Ski lessons" && $0.expiresOn == Self.d(12, 5) },
                "the week of Nov 29 shows \(p.tasks("Errands").map { "\($0.title) \($0.expiresOn?.description ?? "-")" }) after Bring Back")
    }

    @Test("1: a skip's week moves with Sunday weeks and back")
    func skippedDateWeekFollowsTheWeekStart() {
        let p = LogicPhone(clock: TestClock(2099, 10, 21, timeZone: "America/Denver"))
        p.addTyped("Ski lessons", in: "Errands", mode: .repeating, day: 7)
        p.setEveryWeek("Ski lessons", in: "Errands", Self.d(12, 5), hide: .weekOf)
        p.view(Self.d(12, 2))
        p.startSkip("Ski", in: "Errands"); p.confirmSkip("Ski", in: "Errands")
        p.viewToday()
        p.setSundayWeeks(true)
        p.setSundayWeeks(false)
        p.checkToday("Sunday weeks and back")
        p.view(Self.d(12, 2))   // Mon Nov 30 again
        p.bringBack("Ski", date: Self.d(12, 5))
        p.checkToday("Dec 5 brought back, Monday weeks")
        let starts = p.store.weeks.map(\.startDay)
        #expect(Set(starts).count == starts.count, "two saved weeks start on the same day: \(starts.map(\.description).sorted())")
        #expect(p.tasks("Errands").contains { $0.title == "Ski lessons" && $0.expiresOn == Self.d(12, 5) })
    }

    // MARK: 2. A skipped Every Week date still alerts

    @Test("2: a Repeating task's skipped Every Week date doesn't alert that day")
    func skippedDateDoesntAlert() {
        let p = Self.felix()   // Thu Oct 1
        p.addTyped("Piano", in: "Errands", mode: .repeating, day: 6, time: 16 * 60)
        p.setEveryWeek("Piano", in: "Errands", Self.d(10, 2))
        #expect(p.alerts(for: "Piano").contains { $0.day == Self.d(10, 2) })
        p.startSkip("Piano", in: "Errands")   // "Skipping Fri, Oct 2"
        p.countdownEnds()
        p.checkToday("piano's Oct 2 skipped")
        #expect(p.find("Piano", in: "Errands")?.expiresOn == Self.d(10, 9))
        #expect(!p.alerts(for: "Piano").contains { $0.day == Self.d(10, 2) },
                "Oct 2 was skipped, but its 4 PM alert still comes: \(p.alerts(for: "Piano").map(\.day))")
    }

    // MARK: 3. Bring Back of a date skipped ahead, once its week came

    @Test("3: Bring Back of a date skipped ahead, once its week has come, gives the date back")
    func bringBackSkippedAheadAfterItsWeekCame() {
        let p = Self.felix()   // Thu Oct 1
        p.addTyped("Soccer", in: "Errands", mode: .repeating, day: 7)
        p.setEveryWeek("Soccer", in: "Errands", Self.d(10, 3))
        p.view(weeksAhead: 1)
        p.skipAhead("Soccer", in: "Errands")   // "Skip Oct 10"
        p.viewToday()
        p.tick("Soccer", in: "Errands")
        p.pass(days: 4)   // Mon Oct 5
        p.checkToday("Oct 5")
        #expect(p.skippedLines.contains { $0.title == "Soccer" && $0.date == Self.d(10, 10) && $0.canBringBack })
        p.bringBack("Soccer", date: Self.d(10, 10))
        p.checkToday("Oct 10 brought back")
        let here = p.tasks("Errands").filter { $0.title == "Soccer" }
        #expect(here.contains { $0.expiresOn == Self.d(10, 10) },
                "Bring Back of Oct 10 left Soccer at \(here.map { $0.expiresOn?.description ?? "-" })")
        #expect(!p.skippedLines.contains { $0.title == "Soccer" && $0.date == Self.d(10, 10) })
        p.pass(days: 6)   // Sun Oct 11: the next after Oct 10 is Oct 17
        p.checkToday("Oct 11")
    }

    // MARK: 4. Set from a later week; a copy keeps its N

    @Test("4: Set on a later week's copy (Every Week, Don't Hide) shows the date picked there")
    func setInLaterWeekShowsTheDatePicked() {
        let p = Self.felix()   // Thu Oct 1
        p.view(Self.d(10, 6))
        p.addTyped("Piano", in: "Errands", mode: .repeating, day: 3)
        p.setEveryWeek("Piano", in: "Errands", Self.d(10, 7), hide: .always)
        p.checkToday("Piano Wed Oct 7 set from the week of Oct 5")
        let shown = p.find("Piano", in: "Errands")
        #expect(shown?.expiresOn == Self.d(10, 7),
                "the week of Oct 5 shows Piano dated \(shown?.expiresOn?.description ?? "-") right after Set, not Oct 7")
    }

    @Test("4: an Every Week date changed again from this week leaves later copies every 7 days")
    func everyWeekCopyKeepsItsNumber() {
        let p = Self.felix()   // Thu Oct 1
        p.view(Self.d(10, 6))
        p.addTyped("Piano", in: "Errands", mode: .repeating, day: 3)
        p.setEveryWeek("Piano", in: "Errands", Self.d(10, 6), hide: .always)   // to this week
        p.viewToday()
        p.setEveryWeek("Piano", in: "Errands", Self.d(10, 7), hide: .always)
        p.checkToday("Piano Wed Oct 7, from this week")
        for week in p.store.weeks {
            for t in week.categories.flatMap(\.tasks) where t.title == "Piano" && t.dateRepeat == .everyDays {
                #expect(t.dateRepeatWeek == 7, "the week of \(week.startDay)'s Piano repeats every N days with N \(t.dateRepeatWeek.map(String.init) ?? "none")")
            }
        }
    }

    // MARK: 5. A carried-in dated copy has its date's day

    @Test("5: a shift dated in this week has its date's weekday, however it came in")
    func datedCopyHasItsDay() {
        let p = Self.hana()
        p.smartAdd("shift every 3 days", in: "Work")
        Self.workShifts(p, days: 21)   // Mon Feb 22
        let start = p.week.startDay, end = start.adding(days: 6)
        let dated = p.tasks("Work").filter { Self.isShift($0) && $0.expiresOn.map { $0 >= start && $0 <= end } == true }
        #expect(!dated.isEmpty)
        for t in dated {
            let weekday = p.clock.calendar.component(.weekday, from: t.expiresOn!.date(in: p.clock.calendar))
            #expect(t.dayOfWeek == weekday, "“\(t.title)” dated \(t.expiresOn!) has day \(t.dayOfWeek.map(String.init) ?? "none"), not \(weekday)")
        }
        p.addTyped("shift", in: "Work")
        let dups = p.card("Work").duplicateTaskIDs
        #expect(Set(dated.map { dups.contains($0.id) }).count <= 1)
    }

    // MARK: 6. Order week to week

    @Test("6: Hana's shifts and union meeting, day by day for three weeks, keep their order")
    func orderKeptDayByDay() {
        let p = Self.hana()
        p.smartAdd("shift every 3 days", in: "Work")
        p.smartAdd("union meeting 1st and 3rd wednesday", in: "Work")
        p.smartAdd("night shift every 4 days", in: "Work")
        for _ in 0..<20 {
            p.pass(days: 1)
            for t in p.tasks("Work") where Self.isShift(t) && !t.isCompleted && t.expiresOn == p.today {
                p.store.toggleTask(categoryID: p.cardID("Work"), taskID: t.id)
            }
            p.checkEvery("order \(p.today)")
        }
    }

    // MARK: 7. Last Week: one row per repeat

    @Test("7: Last Week lists a shift line's missed dates on one row")
    func leftBehindOneRowPerLine() {
        let p = Self.hana()
        p.smartAdd("shift every 3 days", in: "Work")
        p.pass(days: 6)
        let sheet = p.pass(days: 4)   // Thu Feb 11
        let rows = sheet?.leftBehind.filter { Self.isShift($0.task) } ?? []
        #expect(rows.count == 1, "Last Week shows \(rows.count) rows for one shift line")
        if let row = rows.first {
            let missed = sheet?.missed[row.id] ?? []
            #expect(missed.count >= 2, "the row lists \(missed)")
        }
    }

    // MARK: 8. "N weeks from friday"

    @Test("8: “invoice acme 2 weeks from friday” is Invoice acme on the Friday two weeks on")
    func weeksFromAWeekday() {
        let p = Self.amara(2099, 11, 30)
        let placed = p.smartAdd("invoice acme 2 weeks from friday", in: "Clients")
        let t = placed.flatMap { pl in (p.store.weeks + [p.week]).flatMap(\.categories).flatMap(\.tasks).first { $0.id == pl.id } }
        #expect(t?.title.lowercased() == "invoice acme" && t?.expiresOn == Self.d(12, 18),
                "became “\(t?.title ?? "-")” dated \(t?.expiresOn?.description ?? "-")")
        let r = LogicPhone(clock: TestClock(2099, 11, 30, timeZone: "America/New_York"))
        let byReturn = r.pressReturn("invoice acme 2 weeks from friday", in: "Errands")
        let u = byReturn.flatMap { pl in (r.store.weeks + [r.week]).flatMap(\.categories).flatMap(\.tasks).first { $0.id == pl.id } }
        #expect(u?.expiresOn == Self.d(12, 18), "by Return: “\(u?.title ?? "-")” dated \(u?.expiresOn?.description ?? "-")")
    }

    // MARK: 9. An empty model list

    @Test("9: the model's list whose items are all dropped is a checkbox")
    func emptyListIsACheckbox() {
        let p = Self.amara(2099, 11, 30)
        let placed = p.smartAdd("client invoices 1st and 3rd monday", in: "Clients", model: { _ in
            var m = ParsedTask(title: "Client invoices", type: .list, mode: .carryOver); m.items = ["1st", "3rd monday"]; return m })
        let t = placed.flatMap { pl in (p.store.weeks + [p.week]).flatMap(\.categories).flatMap(\.tasks).first { $0.id == pl.id } }
        #expect(t != nil)
        #expect(!(t?.taskType == .list && t?.subtasks.isEmpty == true), "a list with no items")
    }

    // MARK: 10. Words in the store's time zone

    @Test("10: an 8pm alert says 8:00 PM in the store's zone, whatever the phone's")
    func alertWordsInTheStoresZone() {
        let p = Self.hana(zone: "Pacific/Honolulu")
        p.pressReturn("meds at 8pm", in: "Health")
        let a = p.alerts(for: "meds").first
        // The time's space is a narrow no-break one (U+202F), as the system writes times.
        let body = a?.body.replacingOccurrences(of: "\u{202F}", with: " ")
        #expect(body?.contains("8:00 PM") == true, "the 8pm alert says “\(a?.body ?? "none")”")
    }

    @Test("10: a reminder names its date's weekday in the store's zone")
    func reminderWordsInTheStoresZone() {
        let p = Self.amara(2100, 2, 15, zone: "Asia/Tokyo")
        p.addTyped("bank rec", in: "Admin", date: DayKey(year: 2100, month: 2, day: 19))   // a Friday
        let r = p.reminders(for: "bank rec")
        #expect(!r.isEmpty)
        #expect(r.allSatisfy { $0.body.contains("Friday") || $0.body.contains("tomorrow") || $0.body.contains("today") },
                "\(r.map(\.body))")
    }

    // MARK: 11a. The Day row on Every Week moves the date

    @Test("11a: the Day row on an Every Week task moves its date to that weekday")
    func dayRowMovesTheEveryWeekDate() {
        let p = Self.amara()
        p.addTyped("team sync", in: "Clients", mode: .repeating)
        p.setEveryWeek("team sync", in: "Clients", DayKey(year: 2100, month: 1, day: 14))
        let t = p.find("team sync", in: "Clients")!
        #expect(t.dayOfWeek == 5)
        p.store.setTaskDay(categoryID: p.cardID("Clients"), taskID: t.id, day: 3)
        let after = p.find("team sync", in: "Clients")!
        let cal = p.clock.calendar
        #expect(after.dayOfWeek == 3)
        #expect(after.expiresOn.map { cal.component(.weekday, from: $0.date(in: cal)) } == 3,
                "Tuesday on an Every Week Thursday: date \(after.expiresOn?.description ?? "-")")
        #expect(after.expiresOn.map { $0 >= p.today } == true, "dated \(after.expiresOn?.description ?? "-"), before today \(p.today)")
        #expect(after.dateRepeat == .everyDays && after.dateRepeatWeek == 7)
        p.checkToday("Day row on Every Week")
    }

    // MARK: 12a. Bring on a given-way date

    @Test("12a: Last Week's Bring on a date that gave way makes a dateless late copy here")
    func bringGivenWayMakesALateCopy() {
        let p = Self.amara(2099, 12, 14)
        #expect(p.smartAdd("client invoices 1st and 3rd monday", in: "Clients") != nil)
        p.pass(days: 7)                                                           // Dec 21
        if let t = p.find("client invoices", in: "Clients") { p.store.toggleTask(categoryID: p.cardID("Clients"), taskID: t.id) }
        p.pass(days: 1)
        let r = p.pass(days: 20)                                                  // Jan 11
        guard let r, let item = r.leftBehind.first(where: { $0.task.title.lowercased().hasPrefix("client invoices") }) else {
            Issue.record("no Left Behind row for the invoices"); return
        }
        let id = p.store.bringIntoCurrentWeek(categoryID: item.categoryID, taskID: item.id,
                                              fromWeekStarting: item.weekStart ?? r.weekStart, mode: .carryOver)
        #expect(id != nil, "Bring brought nothing (“\(p.store.addedElsewhere?.message ?? "-")”)")
        p.store.addedElsewhere = nil
        let invoices = p.tasks("Clients").filter { $0.title.lowercased().hasPrefix("client invoices") }
        let brought = invoices.first { $0.id == id }
        #expect(brought?.expiresOn == nil && brought?.dateRepeat == nil && brought?.mode == .carryOver,
                "brought: \(brought.map { "\($0.expiresOn?.description ?? "-") \(String(describing: $0.dateRepeat)) \($0.mode)" } ?? "none")")
        #expect(invoices.contains { $0.id != id && $0.dateRepeat != nil }, "the repeat's own next one is gone: \(invoices.count)")
        p.checkToday("given-way invoices brought")
    }

    // MARK: 13a. Every Week Repeating isn't noted missed

    @Test("13a: a Repeating task on Every Week has no dates noted missed while away")
    func everyWeekRepeatingNotNotedMissed() {
        let p = Self.amara()
        p.addTyped("team sync", in: "Clients", mode: .repeating)
        p.setEveryWeek("team sync", in: "Clients", DayKey(year: 2100, month: 1, day: 14))
        let r = p.pass(days: 21)   // Feb 1, not opened since Jan 11
        let noted = (p.week.missedDates ?? []).filter { $0.task.title.lowercased().hasPrefix("team sync") }
        #expect(noted.isEmpty, "noted missed: \(noted.map(\.dates))")
        #expect(!(r?.leftBehind.contains { $0.task.title.lowercased().hasPrefix("team sync") } ?? false))
        p.checkToday("Every Week Repeating after 3 weeks")
    }

    // MARK: 14a. A brought missed date drops its time

    @Test("14a: a missed shift brought from Last Week comes with no time")
    func broughtMissedDateDropsItsTime() {
        let p = Self.hana()
        p.smartAdd("shift every 3 days", in: "Work")
        p.setTime("shift", in: "Work", 19 * 60, alert: 60)
        let sheet = p.pass(days: 19)   // away to Sat Feb 20
        let brought = p.bringFromLastWeek("shift", sheet)
        #expect(brought != nil)
        p.checkToday("brought shift")
        let task = p.tasks("Work").first { $0.id == brought }
        #expect(task?.timeOfDay == nil && task?.expiresOn == nil, "brought: \(String(describing: task?.timeOfDay)) \(task?.expiresOn?.description ?? "-")")
        let shiftDates = Set(p.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.filter { Self.isShift($0) && $0.dateRepeat != nil }.compactMap(\.expiresOn))
        let offDays = p.alerts(for: "shift").filter { !shiftDates.contains($0.day) }.map(\.day)
        #expect(offDays.isEmpty, "alerts on days with no shift: \(offDays)")
    }

    // MARK: 15a. Remove Date brings the day back

    @Test("15a: a Friday 6 PM task given a later date, then Remove Date, is Friday again",
          .disabled("A day is a date off Repeating since 2026-12-13 (JB's try-out): Clear Date leaves no day; pick 15a no longer applies"))
    func removeDateBringsTheDayBack() {
        let p = Self.felix()   // Thu Oct 1
        p.addTyped("Call grandma", in: "Errands", day: 6, time: 18 * 60)
        p.setDate("Call grandma", in: "Errands", Self.d(10, 30))
        p.setDate("Call grandma", in: "Errands", nil)
        p.checkToday("grandma Remove Date")
        #expect(p.find("Call grandma", in: "Errands")?.dayOfWeek == 6)
        #expect(p.alerts(for: "Call grandma").map(\.day) == [Self.d(10, 2)], "\(p.alerts(for: "Call grandma").map(\.day))")
    }

    @Test("15a: Remove Date on a task with no day before its date leaves it any day")
    func removeDateWithNoDayBefore() {
        let p = Self.felix()
        p.addTyped("Renew passport", in: "Errands")
        p.setDate("Renew passport", in: "Errands", Self.d(10, 30))
        p.setDate("Renew passport", in: "Errands", nil)
        #expect(p.find("Renew passport", in: "Errands")?.dayOfWeek == nil)
    }

    // MARK: 16a. One gone-by row per repeat

    @Test("16a: every 4 days, never done: one gone-by row beside the next one at most")
    func goneByRowsDontPileUp() {
        let p = Self.hana()
        p.smartAdd("night shift every 4 days", in: "Work")   // Feb 5, 9, 13, 17
        for _ in 0..<13 { p.pass(days: 1); p.checkToday("every 4 days \(p.today)") }   // to Sun Feb 14
        let open = p.tasks("Work").filter { $0.title.lowercased().hasPrefix("night shift") && !$0.isCompleted }
        let goneBy = open.filter { ($0.expiresOn ?? p.today) < p.today }
        #expect(goneBy.count <= 1, "Sunday Feb 14: \(goneBy.count) gone-by night shifts: \(open.map { $0.expiresOn?.description ?? "-" })")
    }

    @Test("16a: an Every Week task on Don't Hide shows once the day after its date")
    func everyWeekShowsOnceAfterItsDate() {
        let p = Self.felix()   // Thu Oct 1
        p.addTyped("Piano", in: "Errands", mode: .repeating)
        p.setEveryWeek("Piano", in: "Errands", Self.d(10, 2))
        p.view(Self.d(10, 6)); p.viewToday()
        p.view(weeksAhead: 1); p.viewToday()
        p.pass(days: 1)   // Fri Oct 2
        p.pass(days: 1)   // Sat Oct 3
        p.checkToday("Oct 3")
        let pianos = p.tasks("Errands").filter { $0.title == "Piano" && !$0.isCompleted }
        #expect(pianos.count == 1, "Sat Oct 3: \(pianos.map { $0.expiresOn?.description ?? "-" })")
    }
}

/// Smart Add keeps only typed words in a name (the user, 2026-12-13: "Dinner on Friday" came
/// back "Dinner with Sam", the model's own example).
@Test func smartAddNameKeepsOnlyTypedWords() {
    #expect(TaskTextHints.onlyTypedWords("Dinner with Sam", from: "Dinner on Friday") == "Dinner")
    #expect(TaskTextHints.onlyTypedWords("Go to zoo", from: "Go to the zoo and harass penguins") == "Go to zoo")
    #expect(TaskTextHints.onlyTypedWords("Call Mom", from: "call mom tomorrow") == "Call Mom")
    #expect(TaskTextHints.onlyTypedWords("Café run", from: "cafe run friday") == "Café run")
    let parsed = TaskTextHints.dropInvented(ParsedTask(title: "Dinner with Sam", type: .checkbox), from: "Dinner on Friday")
    #expect(parsed.title == "Dinner")
}

/// Remind Me Tomorrow on a one-time task for the week's last day comes the next day, in the
/// next week (JB, 2026-12-13).
@MainActor @Test func snoozeTomorrowFromTheWeeksLastDay() throws {
    let p = LogicPhone(clock: TestClock(2099, 11, 21, hour: 9))  // Saturday, weeks from Sunday
    p.addTyped("Pharmacy", in: "Errands", mode: .oneTime, date: DayKey(year: 2099, month: 11, day: 21),
               time: 10 * 60, alert: 0)
    let alert = try #require(p.alerts(for: "Pharmacy").first)
    p.waitFor(alert)
    p.snooze(alert, hour: false)
    #expect(p.alerts(for: "Pharmacy").map(\.day) == [DayKey(year: 2099, month: 11, day: 22)])
}

/// The switch beside Reminder: off, neither the task's alert nor its date reminder comes; back
/// on, both do (JB, 2026-12-13).
@MainActor @Test func remindersSwitchOffAndOn() throws {
    let p = LogicPhone(clock: TestClock(2099, 11, 17, hour: 9))  // Tuesday
    p.addTyped("Dentist", in: "Errands", mode: .oneTime, date: DayKey(year: 2099, month: 11, day: 20),
               time: 15 * 60, alert: 0)
    p.addTyped("Return books", in: "Errands", mode: .carryOver, date: DayKey(year: 2099, month: 11, day: 20))
    let card = try #require(p.store.selectedWeek?.categories.first { $0.name == "Errands" })
    let dentist = try #require(card.tasks.first { $0.title == "Dentist" })
    let books = try #require(card.tasks.first { $0.title == "Return books" })
    #expect(!p.alerts(for: "Dentist").isEmpty)
    #expect(p.store.expiryReminders.contains { $0.title.hasPrefix("Return books") })
    p.store.setRemindersOff(categoryID: card.id, taskID: dentist.id, off: true)
    p.store.setRemindersOff(categoryID: card.id, taskID: books.id, off: true)
    #expect(p.alerts(for: "Dentist").isEmpty)
    #expect(!p.store.expiryReminders.contains { $0.title.hasPrefix("Return books") })
    p.relaunch()
    #expect(p.alerts(for: "Dentist").isEmpty, "kept across a relaunch")
    let again = try #require(p.store.selectedWeek?.categories.first { $0.name == "Errands" })
    p.store.setRemindersOff(categoryID: again.id, taskID: dentist.id, off: false)
    p.store.setRemindersOff(categoryID: again.id, taskID: books.id, off: false)
    #expect(!p.alerts(for: "Dentist").isEmpty)
    #expect(p.store.expiryReminders.contains { $0.title.hasPrefix("Return books") })
}
