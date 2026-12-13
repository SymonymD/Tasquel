import Foundation
import Testing
@testable import Tasquel

/// The third 1.3 logic test's fixes (`reviews/logic-test-2026-12-12/`; the user chose 1–13, (b)
/// for decision 14 and (a) for 15–18, 2026-12-12). Each starts from a tester's repro, on the
/// harness (`LogicTestHarness.swift`, `LogicTest13Harness.swift`, `LogicTest13LateHarness.swift`,
/// `LogicTestDec12Harness.swift`), which calls the store as the screens and the notifications do.
@MainActor
struct LogicTestDec12FixTests {
    private static func d(_ m: Int, _ day: Int) -> DayKey { DayKey(year: 2100, month: m, day: day) }

    private func everywhere(_ phone: LogicPhone, _ prefix: String) -> [(week: DayKey, task: ChecklistTask)] {
        phone.store.weeks.flatMap { w in w.categories.flatMap(\.tasks).filter { $0.title.lowercased().hasPrefix(prefix) }.map { (w.startDay, $0) } }
    }

    private func placed(_ phone: LogicPhone, _ placed: (id: UUID, weekStart: DayKey)?) -> ChecklistTask? {
        phone.store.weeks.flatMap(\.categories).flatMap(\.tasks).first { $0.id == placed?.id }
    }

    // MARK: - 1: a task in a later week given an earlier date

    @Test("1: a bill Hide Until moved ahead, re-dated there to a day before that week, comes back to an earlier week")
    func redatedAfterHideUntilComesBack() {
        let phone = LogicPhone(clock: TestClock(2100, 1, 7, timeZone: "America/New_York"))   // Thu
        let rent = phone.smartAdd("pay rent first of every month", in: "Errands")             // Feb 1, Every Month
        #expect(phone.store.setHideUntil(categoryID: phone.cardID("Errands"), taskID: rent!.id, .weekBefore))  // → week of Jan 25
        phone.view(Self.d(1, 28))
        phone.setDate("pay rent", in: "Errands", Self.d(1, 15), repeats: .monthly)
        phone.viewToday()
        let found = everywhere(phone, "pay rent")
        // Jan 15 comes back a week before, the week of Jan 4: this week.
        #expect(found.count == 1 && found.first?.week == Self.d(1, 4) && found.first?.task.expiresOn == Self.d(1, 15),
                "rent re-dated to Jan 15: \(found.map { "\($0.week) \($0.task.expiresOn?.description ?? "-")" })")
        phone.checkEvery("1, rent re-dated")
    }

    @Test("1: a carry-over task on a later week's page, dated before that week, comes to this week")
    func carryOverDatedBeforeItsWeek() {
        let phone = LogicPhone(clock: TestClock(2100, 1, 7, timeZone: "America/New_York"))
        phone.view(weeksAhead: 3)
        _ = phone.addTyped("renew passport", in: "Errands")
        phone.setDate("renew passport", in: "Errands", Self.d(1, 13))
        phone.viewToday()
        let found = everywhere(phone, "renew passport")
        #expect(found.count == 1 && found.first?.week == Self.d(1, 4), "\(found.map { "\($0.week) \($0.task.mode)" })")
        #expect(phone.find("renew passport", in: "Errands")?.mode == .carryOver)
        phone.checkEvery("1, passport")
    }

    // MARK: - 2: skipped tasks back in order

    @Test("2: two tasks skipped in one card come back next week in their order")
    func twoSkipsComeBackInOrder() {
        let phone = LogicPhone(clock: TestClock(2099, 11, 17, hour: 12, timeZone: "America/Chicago"))
        phone.store.addCategory(name: "Prep", symbol: "folder")
        for name in ["Sauces", "Bread dough", "Mise en place", "Stocks"] { phone.addTyped(name, in: "Prep", mode: .repeating) }
        phone.skip("Mise en place", in: "Prep")
        phone.skip("Stocks", in: "Prep")
        phone.view(weeksAhead: 1)
        #expect(phone.tasks("Prep").map(\.title) == ["Stocks", "Mise en place", "Bread dough", "Sauces"], "\(phone.tasks("Prep").map(\.title))")
        phone.checkEvery("2, two skips")
    }

    @Test("2: a task skipped, then one added on top: the skipped one comes back under the task it was under")
    func skipThenNewTaskOnTop() {
        let phone = LogicPhone(clock: TestClock(2099, 11, 17, hour: 12, timeZone: "America/Chicago"))
        phone.store.addCategory(name: "Prep", symbol: "folder")
        for name in ["Bread dough", "Mise en place", "Stocks"] { phone.addTyped(name, in: "Prep", mode: .repeating) }
        phone.skip("Mise en place", in: "Prep")
        phone.addTyped("Pickle onions", in: "Prep")
        phone.view(weeksAhead: 1)
        #expect(phone.tasks("Prep").map(\.title) == ["Pickle onions", "Stocks", "Mise en place", "Bread dough"], "\(phone.tasks("Prep").map(\.title))")
    }

    @Test("2: a skip saved before the card's order was kept (no order) still goes back at its place")
    func oldSkipGoesBackAtItsPlace() throws {
        let tasks = ["A", "B", "C"].map { ChecklistTask(title: $0, mode: .repeating) }
        let card = Category(name: "Prep", symbol: "folder", tasks: [tasks[0], tasks[2]])
        var week = Week(startDay: DayKey(year: 2099, month: 11, day: 16), categories: [card])
        week.skippedTasks = [Week.SkippedTask(categoryID: card.id, index: 1, task: tasks[1])]
        let decoded = try JSONDecoder().decode(Week.self, from: JSONEncoder().encode(week))
        #expect(decoded.skippedTasks?.first?.order == nil)
        #expect(decoded.withSkippedTasks.categories[0].tasks.map(\.title) == ["A", "B", "C"])
    }

    // MARK: - 3: a skipped carried copy stays out

    @Test("3: a carried task made Repeating and skipped isn't carried back into its week")
    func skippedCopyStaysOut() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 4, timeZone: "America/New_York"))   // Thu
        _ = phone.addTyped("Clean gutters", in: "Errands")
        phone.pass(days: 4)                                            // Mon Feb 8: carried
        phone.pickMode(.repeating, "Clean gutters", in: "Errands")
        phone.skip("Clean gutters", in: "Errands")
        phone.view(weeksAhead: 1)
        #expect(phone.find("Clean gutters", in: "Errands") != nil, "not back the week after")
        phone.viewToday()
        #expect(phone.find("Clean gutters", in: "Errands") == nil, "back in the week it was skipped")
        phone.checkEvery("3, gutters")
    }

    // MARK: - 4–6: a waiting Skip

    @Test("4: Sunday weeks while a Skip waits makes the skip first")
    func skipBeforeWeekStartSwitch() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 4, timeZone: "America/New_York"))   // Thu
        _ = phone.addTyped("Call grandson", in: "Errands", mode: .repeating)
        phone.startSkip("Call grandson", in: "Errands", voiceOver: true)
        phone.setSundayWeeks(true)
        #expect(phone.store.pendingSkips.isEmpty)
        #expect(phone.find("Call grandson", in: "Errands") == nil, "not skipped")
        phone.view(weeksAhead: 1)
        #expect(phone.find("Call grandson", in: "Errands") != nil, "not back the week after")
        phone.checkEvery("4, Sunday weeks")
    }

    @Test("5: a Skip waiting (VoiceOver) at midnight, the app open into a new week, is made in its week")
    func skipAcrossMidnight() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 14, hour: 20, timeZone: "America/New_York"))   // Sun 8 PM
        _ = phone.addTyped("Call grandson", in: "Errands", mode: .repeating)
        phone.startSkip("Call grandson", in: "Errands", voiceOver: true)
        phone.passWhileOpen(hours: 5)                                  // Mon 1 AM
        let last = phone.store.weeks.first { $0.startDay == Self.d(2, 8) }
        #expect(last?.skippedTasks?.contains { $0.task.title == "Call grandson" } == true,
                "last week still has \(last?.categories.first { $0.name == "Errands" }?.tasks.map(\.title) ?? [])")
        #expect(phone.find("Call grandson", in: "Errands") != nil, "not back this week")
        #expect(phone.store.pendingSkips.isEmpty)
        phone.checkEvery("5, midnight")
    }

    @Test("5: a Skip counting down as midnight comes, its time up after it, is made in its week")
    func countdownAcrossMidnight() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 14, hour: 23, timeZone: "America/New_York"))   // Sun 11 PM
        _ = phone.addTyped("Call grandson", in: "Errands", mode: .repeating)
        phone.startSkip("Call grandson", in: "Errands")
        phone.clock.now = phone.clock.calendar.date(byAdding: .hour, value: 2, to: phone.clock.now)!   // the day turned, not yet seen
        phone.countdownEnds()
        #expect(phone.store.weeks.first { $0.startDay == Self.d(2, 8) }?.skippedTasks?.contains { $0.task.title == "Call grandson" } == true)
    }

    @Test("6: deleting a card makes the Skip waiting in it; Undo brings the card back with it skipped")
    func skipBeforeCardDelete() {
        let phone = LogicPhone(clock: TestClock(2100, 2, 4, timeZone: "America/New_York"))
        _ = phone.addTyped("Chair yoga", in: "Fitness", mode: .repeating)
        phone.startSkip("Chair yoga", in: "Fitness", voiceOver: true)
        phone.store.deleteCategory(phone.cardID("Fitness"))
        #expect(phone.store.pendingSkips.isEmpty)
        phone.undo()
        #expect(phone.find("Chair yoga", in: "Fitness") == nil, "the card came back with Chair yoga not skipped")
        let next = phone.store.previewWeek(for: phone.clock.weeks(1, from: phone.clock.now))
        #expect(next.categories.first { $0.name == "Fitness" }?.tasks.contains { $0.title == "Chair yoga" } == true)
        phone.checkEvery("6, card delete")
    }

    // MARK: - 7, 8: every 2 weeks and every N

    @Test("7: every 14 days, every 2 weeks and biweekly with no day start 14 days on")
    func everyTwoWeeksStartsAPeriodOn() {
        for typed in ["submit timesheet every 14 days", "submit timesheet every 2 weeks", "submit timesheet biweekly"] {
            for byReturn in [false, true] {
                let p = LogicPhone(clock: TestClock(2100, 1, 11, timeZone: "America/New_York"))   // Mon
                p.store.addCategory(name: "School", symbol: "book")
                let t = placed(p, byReturn ? p.pressReturn(typed, in: "School") : p.smartAdd(typed, in: "School"))
                #expect(t?.expiresOn == Self.d(1, 25) && t?.dateRepeat == .everyTwoWeeks,
                        "“\(typed)”\(byReturn ? " by Return" : ""): \(t.map { "\($0.title) \($0.expiresOn?.description ?? "-")" } ?? "nothing")")
                p.pass(days: 15)
                #expect(p.tasks("School").filter { $0.title == "submit timesheet" }.count == 1)
                p.checkEvery("7, \(typed)")
            }
        }
        // A day named is still its next one.
        let p = LogicPhone(clock: TestClock(2100, 1, 11, timeZone: "America/New_York"))
        let t = placed(p, p.smartAdd("trash every other thursday", in: "Errands"))
        #expect(t?.expiresOn == Self.d(1, 14))
    }

    @Test("8: a date written beside every N, or every 2 weeks, is the first date and leaves the name")
    func writtenDateBesideEveryN() {
        for (typed, repeats, number) in [("pay water bill jan 20 every 3 months", DateRepeat.everyMonths, Optional(3)),
                                         ("clean the filter jan 20 every 40 days", .everyDays, 40),
                                         ("clean the filter jan 20 every 2 weeks", .everyTwoWeeks, nil)] {
            for byReturn in [false, true] {
                let p = LogicPhone(clock: TestClock(2100, 1, 7, timeZone: "America/New_York"))
                let placedAt = byReturn ? p.pressReturn(typed, in: "Errands") : p.smartAdd(typed, in: "Errands")
                let t = placed(p, placedAt)
                #expect(t?.expiresOn == Self.d(1, 20) && t?.dateRepeat == repeats && (number == nil || t?.dateRepeatWeek == number)
                        && t?.title.lowercased().contains("jan") == false,
                        "“\(typed)”\(byReturn ? " by Return" : ""): \(t.map { "“\($0.title)” \($0.expiresOn?.description ?? "-") \($0.dateRepeat.map { "\($0)" } ?? "-")" } ?? "nothing")")
                p.checkKept(typed: typed, placedAt, "8, \(typed)")
            }
        }
    }

    // MARK: - 9: a week-start change and a saved week's copy

    @Test("9: Sunday weeks on a Sunday leave no copy in a saved week after its date")
    func sundaySwitchLeavesNoCopyPastItsDate() {
        let phone = LogicPhone(clock: TestClock(2099, 10, 1, timeZone: "America/Chicago"))
        phone.store.addCategory(name: "Kids", symbol: "star")
        for typed in ["pay piano teacher nov 23 every month", "scouts 2nd and 4th monday"] { _ = phone.smartAdd(typed, in: "Kids") }
        for _ in 0..<44 { _ = phone.pass(days: 1) }   // Sat Nov 14
        for ahead in [1, 2] {
            phone.view(weeksAhead: ahead)
            _ = phone.addTyped("plan \(ahead)", in: "Kids")
        }
        phone.viewToday()
        _ = phone.pass(days: 1)                        // Sun Nov 15
        phone.setSundayWeeks(true)
        func late() -> [ChecklistTask] {
            phone.store.weeks.filter { $0.startDay == phone.day(2099, 11, 29) }.flatMap(\.categories).flatMap(\.tasks)
                .filter { $0.expiresOn.map { $0 < phone.day(2099, 11, 29) && $0 >= phone.today } ?? false }
        }
        #expect(late().isEmpty, "the week of Nov 29 holds \(late().map { "\($0.title)@\($0.expiresOn!)" })")
        phone.checkEvery("9, Sunday weeks")
        for ahead in [1, 2, 0] { phone.view(weeksAhead: ahead) }
        #expect(late().isEmpty, "back after a look ahead: \(late().map { "\($0.title)@\($0.expiresOn!)" })")
        phone.checkEvery("9, after looking ahead")
    }

    // MARK: - 10–12: typed words

    @Test("10: the model's list “tue”, “thu 6am” for “intervals tue thu 6am” is a days task")
    func modelDaysListWithTime() {
        let p = LogicPhone(clock: TestClock(2100, 1, 11, timeZone: "America/New_York"))
        p.store.addCategory(name: "Training", symbol: "figure.run")
        let typed = "intervals tue thu 6am"
        let at = p.smartAdd(typed, in: "Training", model: { _ in
            var g = ParsedTask(title: "Intervals", type: .list, mode: .carryOver); g.items = ["tue", "thu 6am"]; return g })
        let t = placed(p, at)
        #expect(t?.isDaysTask == true && Set(t?.goalWeekdays ?? []) == [3, 5] && t?.timeOfDay == 6 * 60,
                "\(t.map { "\($0.title) \($0.taskType) \($0.goalWeekdays ?? []) \($0.subtasks.map(\.title))" } ?? "-")")
        p.checkKept(typed: typed, at, "10")
    }

    @Test("11: Return reads “pay rent first of every month” as ✨ does: Every Month from the 1st")
    func returnReadsFirstOfEveryMonth() {
        let phone = LogicPhone(clock: TestClock(2100, 1, 7, timeZone: "America/New_York"))
        let t = placed(phone, phone.pressReturn("pay rent first of every month", in: "Errands"))
        #expect(t?.dateRepeat == .monthly && t?.expiresOn == Self.d(2, 1) && t?.title == "pay rent",
                "\(t.map { "“\($0.title)” \($0.expiresOn?.description ?? "-")" } ?? "-")")
    }

    @Test("12: the model's list “Payroll” of “1st” and “15th” keeps its name and both items")
    func payrollListKeepsItsWords() {
        let phone = LogicPhone(clock: TestClock(2099, 9, 15, hour: 12, timeZone: "America/Chicago"))
        phone.store.addCategory(name: "Admin", symbol: "folder")
        let typed = "payroll 1st and 15th"
        let at = phone.smartAdd(typed, in: "Admin", model: { _ in
            var p = ParsedTask(title: "Payroll", type: .list, mode: .carryOver); p.items = ["1st", "15th"]; return p })
        phone.checkKept(typed: typed, at, "12")
        let t = phone.tasks("Admin").first
        #expect(t?.title == "Payroll" && t?.subtasks.map(\.title) == ["1st", "15th"], "\(t.map { "\($0.title) \($0.subtasks.map(\.title))" } ?? "-")")
    }

    // MARK: - 13: "due" and a date gone by in real time

    @Test("13: “due <date>” is read when that date has gone by in the real calendar, and “due” leaves the name")
    func dueDateGoneByInRealTime() {
        let gone = Calendar(identifier: .gregorian).date(byAdding: .day, value: -2, to: Date())!
        let words = gone.formatted(.dateTime.month(.abbreviated).day().locale(Locale(identifier: "en_US"))).lowercased()
        for lead in ["due", "until", "before", "till"] {
            let phone = LogicPhone(clock: TestClock(2099, 1, 2))
            phone.store.addCategory(name: "Bills", symbol: "dollarsign.circle")
            let typed = "property tax \(lead) \(words)"
            let at = phone.pressReturn(typed, in: "Bills")
            let t = placed(phone, at)
            #expect(t?.expiresOn != nil && t?.title == "property tax", "“\(typed)”: “\(t?.title ?? "-")”, \(t?.expiresOn?.description ?? "no date")")
            phone.checkKept(typed: typed, at, "13, \(typed)")
        }
        // A range keeps its end.
        let found = TypedDate.find(in: "trip from dec 1 until dec 15", earliest: DayKey(year: 2099, month: 1, day: 2),
                                   today: DayKey(year: 2099, month: 1, day: 2), calendar: Calendar.weekDates(in: .current))
        #expect(found?.day == DayKey(year: 2099, month: 12, day: 15), "\(String(describing: found))")
    }

    // MARK: - Decisions

    @Test("14 (b): a Skip's countdown ending ends a delete's Undo, as any other change does")
    func skipEndEndsDeleteUndo() {
        let phone = LogicPhone(clock: TestClock(2099, 11, 17, hour: 11, timeZone: "America/Chicago"))
        phone.store.addCategory(name: "Prep", symbol: "folder")
        phone.addTyped("Stocks", in: "Prep", mode: .repeating)
        phone.addTyped("Pickle onions", in: "Prep")
        phone.startSkip("Stocks", in: "Prep")
        phone.delete("Pickle onions", in: "Prep")
        #expect(phone.store.lastDelete != nil)
        phone.countdownEnds()
        #expect(phone.store.lastDelete == nil)
        #expect(phone.find("Stocks", in: "Prep") == nil)
    }

    @Test("15 (a): a faint day, before a days task was set up, takes no tick; a day off its plan does")
    func faintDaysTakeNoTick() {
        let p = LogicPhone(clock: TestClock(2100, 1, 13, hour: 8, timeZone: "America/New_York"))  // Wed
        p.store.addCategory(name: "Training", symbol: "figure.run")
        p.smartAdd("ice bath mon thu 7pm", in: "Training")
        p.tick("ice", in: "Training", weekday: 2)          // Monday, before set-up
        var t = p.find("ice", in: "Training")
        #expect(t?.goalProgress(onWeekday: 2) == 0 && t?.goalIsComplete == false)
        #expect(p.alerts(for: "Ice bath").contains { $0.day == p.day(2100, 1, 14) }, "Thursday's alert went")
        p.store.logGoal(categoryID: p.cardID("Training"), taskID: t!.id, amount: 1, onWeekday: 2)
        #expect(p.find("ice", in: "Training")?.goalProgress(onWeekday: 2) == 0)
        p.tick("ice", in: "Training", weekday: 4)          // Wednesday, today, off its plan
        t = p.find("ice", in: "Training")
        #expect(t?.goalIsMet(onWeekday: 4) == true)
        p.checkEvery("15, faint days")
        // Ruth's walk: set up Thursday, every day.
        let phone = LogicPhone(clock: TestClock(2100, 2, 25, timeZone: "America/New_York"))   // Thu
        _ = phone.smartAdd("walk every day at 9am", in: "Fitness")
        for weekday in [2, 3, 4, 5] { phone.tick("Walk", in: "Fitness", weekday: weekday) }
        let walk = phone.find("Walk", in: "Fitness")
        #expect(walk?.goalDaysMet == 1 && walk?.goalIsComplete == false)
        #expect(phone.alerts.contains { $0.title == "Walk" && $0.day == Self.d(2, 26) }, "no 9 AM walk alarm on Friday")
    }

    /// Pick 16a (it ran out on its day) was replaced by the switcher study's (b), 2026-12-12: a
    /// date gone by is late until its next one comes, then gives way, missed in Last Week.
    @Test("16, now (b): a two-a-month meeting typed by Smart Add is late until its next one comes, then gives way")
    func twoAMonthRunsOut() {
        let phone = LogicPhone(clock: TestClock(2100, 1, 7, timeZone: "America/New_York"))   // Thu
        _ = phone.smartAdd("church council 2nd and 4th tuesday", in: "Appointments")   // Tue Jan 12
        #expect(phone.find("church council", in: "Appointments")?.mode == .carryOver)
        phone.pass(days: 6)                                            // Wed Jan 13
        let jan12 = phone.tasks("Appointments").filter { $0.expiresOn == Self.d(1, 12) }
        #expect(!jan12.isEmpty && jan12.allSatisfy { $0.isOverdue(today: phone.today) }, "Jan 12's council is late")
        phone.pass(days: 12)                                           // Mon Jan 25, the next one's week
        #expect(!phone.tasks("Appointments").contains { $0.expiresOn == Self.d(1, 12) }, "Jan 12's council gave way")
        #expect(phone.tasks("Appointments").contains { $0.expiresOn == Self.d(1, 26) }, "the next one is here")
        phone.checkEvery("16, two a month")
    }

    @Test("17 (a): Move to… another card and back puts a task where it was, this week and in a week saved ahead")
    func moveAndBackKeepsItsPlace() {
        let p = LogicPhone(clock: TestClock(2100, 1, 11, timeZone: "America/New_York"))
        p.store.addCategory(name: "Training", symbol: "figure.run")
        p.store.addCategory(name: "Home", symbol: "house")
        p.addTyped("foam roll", in: "Training", mode: .repeating)
        p.addTyped("strength", in: "Training", mode: .repeating)
        p.addTyped("mobility", in: "Training", mode: .repeating)        // mobility, strength, foam roll
        p.pass(days: 7)
        p.view(weeksAhead: 1)
        _ = p.addTyped("plan", in: "Home")                              // next week saved
        p.viewToday()
        p.moveTo("strength", from: "Training", to: "Home")
        #expect(p.tasks("Home").first?.title == "strength", "a move puts it on top: \(p.tasks("Home").map(\.title))")
        p.moveTo("strength", from: "Home", to: "Training")
        #expect(p.tasks("Training").map(\.title) == ["mobility", "strength", "foam roll"], "\(p.tasks("Training").map(\.title))")
        p.view(weeksAhead: 1)
        #expect(p.tasks("Training").map(\.title) == ["mobility", "strength", "foam roll"], "next week: \(p.tasks("Training").map(\.title))")
        p.checkEvery("17, move and back")
    }

    @Test("18 (a): a quarterly bill set One-Time stays late unpaid, as a monthly one does")
    func quarterlyBillStaysLate() {
        let phone = LogicPhone(clock: TestClock(2099, 9, 15, hour: 12, timeZone: "America/Chicago"))
        phone.store.addCategory(name: "Vendors", symbol: "folder")
        let hood = phone.smartAdd("hood cleaning quarterly", in: "Vendors")
        #expect(placed(phone, hood)?.dateRepeat == .everyMonths && placed(phone, hood)?.expiresOn == DayKey(year: 2099, month: 12, day: 15))
        phone.pickMode(.oneTime, "hood", in: "Vendors")
        phone.pass(days: 98)
        let late = phone.tasks("Vendors").filter { $0.title.hasPrefix("hood") && $0.expiresOn == DayKey(year: 2099, month: 12, day: 15) }
        #expect(late.count == 1 && late.first?.isPastDue == true, "\(phone.tasks("Vendors").map { "\($0.title) \($0.expiresOn?.description ?? "-")" })")
        #expect(phone.tasks("Vendors").contains { $0.title.hasPrefix("hood") && $0.expiresOn == DayKey(year: 2100, month: 3, day: 15) } == false,
                "the next one is a week before its date, not yet")
        phone.checkEvery("18, quarterly")
    }
}
