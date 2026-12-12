//
//  PersonaPriyaTests.swift
//  TasquelTests
//
//  /logic-test, 2026-12-12, on Tasquel 1.3 (release-1.3 at 9b886ae). Priya's weeks through the
//  store. The harness is shared and not to be changed: LogicTestHarness.swift,
//  LogicTest13Harness.swift, LogicTest13LateHarness.swift and LogicTestDec12Harness.swift.
//  Your own helpers go in this file, inside your own types (`PriyaLife`, or a
//  `private extension LogicPhone` whose names start with `priya`), so another
//  tester's file can run beside it.
//

import Testing
import Foundation
@testable import Tasquel

/// Priya's life as one timeline: each scenario replays the ones before it (checks off, so a
/// failure is reported once, by the scenario it belongs to) and then lives its own steps with
/// checks on. Day one: noon, Mon Jan 11, 2100, Boston (America/New_York).
@MainActor
final class PriyaLife {
    let phone = LogicPhone(clock: TestClock(2100, 1, 11, timeZone: "America/New_York"))
    var live = false
    var s: ChecklistStore { phone.store }

    // Weekdays as the calendar numbers them.
    static let sun = 1, mon = 2, tue = 3, wed = 4, thu = 5, fri = 6, sat = 7

    /// After every step: every invariant (only while this scenario is the live one).
    var checks = 0
    func step(_ name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        guard live else { return }
        checks += 1
        phone.checkEvery(name, sourceLocation: sourceLocation)
        priyaCheckAlerts(name, sourceLocation: sourceLocation)
    }
    func end(_ name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkEverySurvivesRelaunch(name, sourceLocation: sourceLocation); print("PRIYA CHECKS \(name): \(checks) checkEvery + 1 relaunch") }
    }
    func expect(_ ok: Bool, _ message: @autoclosure () -> String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { #expect(ok, "\(message())", sourceLocation: sourceLocation) }
    }
    func log(_ text: String) { if live { print("PRIYA \(phone.today): \(text)") } }
    func kept(_ typed: String, _ placed: (id: UUID, weekStart: DayKey)?, _ name: String,
              sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkKept(typed: typed, placed, name, sourceLocation: sourceLocation) }
    }

    // MARK: Priya's own helpers

    static func describe(_ t: ChecklistTask) -> String {
        var parts = ["“\(t.title)”", "\(t.taskType)", "\(t.mode)"]
        if t.isCompleted { parts.append("DONE") }
        if let d = t.dayOfWeek { parts.append("day \(d)") }
        if let e = t.expiresOn { parts.append("date \(e)\(t.expiresWithWeek ? "(wk)" : "")") }
        if let r = t.dateRepeat { parts.append("rep \(r)\(t.dateRepeatWeek.map { "#\($0)" } ?? "")\(t.dateRepeatDay.map { " d\($0)" } ?? "")") }
        if let h = t.dateRepeatShows { parts.append("hide \(h)") }
        if t.asksHideUntil == true { parts.append("ASKS") }
        if let tm = t.timeOfDay { parts.append("time \(tm / 60):\(String(format: "%02d", tm % 60))\(t.alertMinutesBefore.map { " -\($0)m" } ?? " noalert")") }
        if let g = t.goalTarget {
            parts.append("goal \(g) \(t.goalUnit ?? "") \(t.goalPeriod.map { "\($0)" } ?? "week") days \(t.goalDays.map(String.init) ?? "-") wd \(t.goalWeekdays ?? []) open \(t.goalOpenWeekdays ?? []) prog \(t.goalProgress ?? 0) byday \(t.goalDayProgress ?? []) off \(t.goalOffWeekProgress ?? [:])\(t.isDaysTask ? " DAYSTASK" : "")")
        }
        if t.isPastDue == true { parts.append("PASTDUE") }
        if t.carriedFrom != nil { parts.append("carried") }
        if t.repeatsFrom != nil { parts.append("repeatCopy") }
        return parts.joined(separator: " · ")
    }

    func dump(_ title: String, from: Int = -7, through: Int = 70) {
        guard live else { return }
        var out = "PRIYA DUMP \(title) — today \(phone.today) \(s.calendar.timeZone.identifier), viewing \(s.selectedWeek?.startDay.description ?? "?"), Sunday weeks \(s.weekStartsOnSunday)\n"
        var weeks = s.weeks.sorted { $0.startDay < $1.startDay }
        if let v = s.selectedWeek, !weeks.contains(where: { $0.id == v.id }) { weeks.append(v) }
        for w in weeks where w.startDay >= phone.today.adding(days: from) && w.startDay <= phone.today.adding(days: through) {
            out += "  week \(w.startDay)\(s.weeks.contains { $0.id == w.id } ? "" : " (page)")\((w.skippedTasks ?? []).isEmpty ? "" : " skipped \((w.skippedTasks ?? []).map(\.task.title))")\(w.userOrderedCategories.map { " dragged \($0)" } ?? "")\n"
            for c in w.categories where !c.tasks.isEmpty {
                out += "    [\(c.name)]\n"
                for t in c.tasks { out += "      \(Self.describe(t))\n" }
            }
        }
        print(out)
    }

    func alertLines(_ prefix: String) -> [String] {
        let f = DateFormatter()
        f.calendar = s.calendar; f.timeZone = s.calendar.timeZone; f.dateFormat = "EEE MMM d HH:mm zzz"
        return s.timeAlerts.filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }.map { "\($0.day) \(f.string(from: $0.moment))" }
    }
    func logAlerts(_ prefixes: [String]) {
        guard live else { return }
        for p in prefixes { log("alerts \(p): \(alertLines(p))") }
    }
    func alertDays(_ prefix: String) -> [DayKey] {
        s.timeAlerts.filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }.map(\.day)
    }

    func calendarLine(_ day: DayKey) -> String {
        let w = phone.calendarWeek(of: day)
        return "week of \(s.weekStartDay(containing: day.date(in: s.calendar))): rings \(w.days.sorted().map(\.description)) chips \(w.cards.map { "\($0.name)(\($0.dates.count))" })"
    }

    func order(_ card: String) -> [String] { phone.tasks(card).map(\.title) }

    /// The goal's settings (the sliders) with only Time and Alert changed, then Save Goal, as
    /// `saveEditedGoal` calls the store: its target and steps saved as they were, then
    /// `setTaskTime` (the row's `setTime`).
    func saveGoalTime(_ prefix: String, in card: String, _ time: Int?, alert: Int?) {
        guard let t = phone.find(prefix, in: card) else { Issue.record("no “\(prefix)” in \(card)"); return }
        let id = phone.cardID(card)
        s.setGoalTarget(categoryID: id, taskID: t.id, target: t.goalTarget ?? 1, kind: t.goalKind, unit: t.goalUnit ?? "")
        let period = t.goalPeriod ?? .week
        s.setGoalStep(categoryID: id, taskID: t.id, step: t.goalStep, days: period == .day ? t.goalDays : nil,
                      period: period, weekdays: period == .day ? t.goalWeekdays : nil, limit: t.goalLimit == true)
        if time != t.timeOfDay || alert != t.alertMinutesBefore {
            s.setTaskTime(categoryID: id, taskID: t.id, time: time, alertMinutesBefore: alert, alertAt: nil)
        }
    }

    /// My own check, after every step: each pending time alert of a Day goal comes on one of
    /// its planned days (any when none), not on a day already met, and at its time less its
    /// minutes before, in the phone's own time zone (Help: "a goal by the day on its planned
    /// days until that day's amount is in").
    func priyaCheckAlerts(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        let lines = TaskLines(s.weeks)
        for alert in s.timeAlerts where !alert.id.hasPrefix("snooze|") && !alert.id.hasPrefix("custom|") {
            let start = s.weekStartDay(containing: alert.day.date(in: s.calendar))
            guard let week = s.weeks.first(where: { $0.startDay == start }) else { continue }
            guard let task = week.categories.flatMap(\.tasks).first(where: { lines.first(of: $0.id) == alert.line }) else { continue }
            let comps = s.calendar.dateComponents([.hour, .minute], from: alert.moment)
            if let time = task.timeOfDay, let before = task.alertMinutesBefore, before < 24 * 60 {
                let want = time - before
                #expect(comps.hour! * 60 + comps.minute! == want,
                        "\(step): “\(task.title)”'s alert on \(alert.day) comes at \(comps.hour!):\(comps.minute!) in \(s.calendar.timeZone.identifier), not \(want / 60):\(want % 60)",
                        sourceLocation: sourceLocation)
            }
            guard task.isDayGoal else { continue }
            let weekday = s.calendar.component(.weekday, from: alert.day.date(in: s.calendar))
            #expect(task.goalPlans(weekday: weekday), "\(step): “\(task.title)” alerts on \(alert.day), not one of its days \(task.goalWeekdays ?? [])", sourceLocation: sourceLocation)
            #expect(!task.goalIsMet(onWeekday: weekday), "\(step): “\(task.title)” alerts on \(alert.day), a day already ticked", sourceLocation: sourceLocation)
        }
    }

    // MARK: Scenario 1 — her training typed, Jan 11 → Jan 25

    func scenario1() {
        let p = phone
        let n = "Training typed"
        for (name, symbol) in [("Training", "figure.run"), ("School", "book"), ("Errands", "cart"), ("Home", "house")] where !p.hasCard(name) {
            s.addCategory(name: name, symbol: symbol)
        }
        step("\(n), step 1 (four cards)")
        log("cards: \(p.week.categories.map(\.name)); alerts on: \(s.alertsAtTaskTimes)")

        let training = ["long run sat", "intervals tue thu 6am", "stretch everyday at 9pm", "strength mon wed fri",
                        "foam roll every day", "run 20 miles this week", "physio every 3 weeks on thursday"]
        for (i, line) in training.enumerated() {
            let placed = p.smartAdd(line, in: "Training")
            kept(line, placed, "\(n), step 2.\(i) ✨ “\(line)”")
            step("\(n), step 2.\(i) ✨ “\(line)”")
        }
        let essentials = p.smartAdd("buy everyday essentials", in: "Errands")
        kept("buy everyday essentials", essentials, "\(n), step 3")
        step("\(n), step 3 ✨ “buy everyday essentials”")
        dump("after typing")

        // What each became.
        if let t = p.find("stretch", in: "Training") {
            expect(t.isDayGoal && t.goalTarget == 1, "“stretch everyday at 9pm” is a day-dot goal: \(Self.describe(t))")
            expect(t.timeOfDay == 21 * 60 && t.alertMinutesBefore != nil, "“stretch everyday at 9pm” alerts at 9pm: \(Self.describe(t))")
        } else { expect(false, "no Stretch task") }
        if let t = p.find("intervals", in: "Training") {
            expect(t.isDaysTask && Set(t.goalWeekdays ?? []) == [Self.tue, Self.thu], "intervals: dots on Tue, Thu: \(Self.describe(t))")
            expect(t.timeOfDay == 6 * 60, "intervals at 6am: \(Self.describe(t))")
        } else { expect(false, "no Intervals task") }
        if let t = p.find("strength", in: "Training") {
            expect(t.isDaysTask && Set(t.goalWeekdays ?? []) == [Self.mon, Self.wed, Self.fri], "strength: Mon, Wed, Fri dots: \(Self.describe(t))")
        } else { expect(false, "no Strength task") }
        if let t = p.find("foam", in: "Training") {
            expect(t.isDaysTask, "foam roll every day: dots: \(Self.describe(t))")
        } else { expect(false, "no Foam roll task") }
        if let t = p.find("buy", in: "Errands") {
            expect(t.taskType == .checkbox && t.title.lowercased().contains("everyday"), "“buy everyday essentials” stays a checkbox keeping “everyday”: \(Self.describe(t))")
        }
        // She wants the long run every Saturday: the mode button ▸ Repeating.
        if let t = p.find("long run", in: "Training"), t.mode != .repeating {
            p.pickMode(.repeating, "long run", in: "Training")
            step("\(n), step 4 (long run Repeating)")
        }
        // 20 miles is every week's: the mode button ▸ Repeating.
        if let t = p.find("run", in: "Training"), t.mode != .repeating {
            p.pickMode(.repeating, "run", in: "Training")
            step("\(n), step 4b (20 miles Repeating)")
        }
        // Monday: strength done.
        p.tick("strength", in: "Training", weekday: Self.mon)
        p.tick("foam", in: "Training", weekday: Self.mon)
        step("\(n), step 5 (Mon ticks)")
        logAlerts(["stretch", "intervals", "strength", "foam"])

        // Tue 7am: intervals done (after the 6am alert).
        p.pass(days: 1, hour: 7)
        p.tick("intervals", in: "Training", weekday: Self.tue)
        step("\(n), step 6 (Tue intervals)")
        // Wed 7am: stretched in the morning; strength set to 6:30 PM, alert 15 minutes before.
        p.pass(days: 1, hour: 7)
        p.tick("stretch", in: "Training", weekday: Self.wed)
        step("\(n), step 7 (Wed morning stretch)")
        expect(!alertDays("stretch").contains(p.today), "stretch ticked on Wed morning still alerts Wed at 9pm: \(alertLines("stretch"))")
        saveGoalTime("strength", in: "Training", 18 * 60 + 30, alert: 15)
        step("\(n), step 8 (strength 6:30 PM, alert 15 min before)")
        logAlerts(["stretch", "intervals", "strength"])
        let strengthDays = Set(alertDays("strength").map { s.calendar.component(.weekday, from: $0.date(in: s.calendar)) })
        expect(strengthDays.isSubset(of: [Self.mon, Self.wed, Self.fri]) && !strengthDays.isEmpty,
               "strength alerts only on Mon, Wed, Fri: \(alertLines("strength"))")
        // Thu: a strength session on a day off its plan (it still counts), intervals.
        p.pass(days: 1, hour: 19)
        p.tick("strength", in: "Training", weekday: Self.thu)
        p.tick("intervals", in: "Training", weekday: Self.thu)
        step("\(n), step 9 (Thu: strength off plan, intervals)")
        logAlerts(["strength"])
        // Fri morning: strength done before its 6:15 alert.
        p.pass(days: 1, hour: 8)
        p.tick("strength", in: "Training", weekday: Self.fri)
        step("\(n), step 10 (Fri strength)")
        expect(!alertDays("strength").contains(p.today), "strength done Friday morning still alerts at 6:15 PM: \(alertLines("strength"))")
        logAlerts(["strength", "stretch"])
        // Run 20 miles: logged through the week.
        p.typeAmount(6, "run", in: "Training")
        step("\(n), step 11 (6 miles)")
        p.pass(days: 1, hour: 9)
        p.typeAmount(10, "run", in: "Training")
        step("\(n), step 12 (long run Saturday, 10 miles)")
        if p.find("long run", in: "Training")?.isCompleted == false { p.tick("long run", in: "Training") }
        step("\(n), step 13 (long run ticked)")
        dump("end of week 1")

        // Week 2: Jan 18.
        let rollUp = p.pass(days: 2, hour: 8)
        log("Last Week (Jan 18): goals \(rollUp?.goals.map { "\($0.task.title) \($0.task.goalDaysMet)/\($0.task.goalDaysNeeded)" } ?? []) done \(rollUp?.done.map(\.task.title) ?? []) left \(rollUp?.leftBehind.map(\.task.title) ?? [])")
        step("\(n), step 14 (week of Jan 18)")
        dump("start of week 2")
        logAlerts(["stretch", "intervals", "strength"])
        p.tick("strength", in: "Training", weekday: Self.mon)
        p.tick("foam", in: "Training", weekday: Self.mon)
        step("\(n), step 15")
        p.pass(days: 2, hour: 21)
        p.tick("stretch", in: "Training", weekday: Self.wed)
        p.tick("strength", in: "Training", weekday: Self.wed)
        p.typeAmount(8, "run", in: "Training")
        step("\(n), step 16")
        p.pass(days: 2, hour: 7)
        p.tick("intervals", in: "Training", weekday: Self.fri)  // moved to Friday this week
        step("\(n), step 17 (intervals on Fri, off plan)")
        p.pass(days: 3, hour: 8)  // Mon Jan 25
        step("\(n), step 18 (Mon Jan 25)")
        end("\(n), end")
    }

    // MARK: Scenario 2 — days tasks across weeks, Jan 25 → Feb 22

    func scenario2() {
        let p = phone
        let n = "Days tasks across weeks"
        log("Last Week (Jan 25): goals \(p.lastRollUp?.goals.map { "\($0.task.title) \($0.task.goalDaysMet)/\($0.task.goalDaysNeeded)" } ?? [])")
        // One Carry Over, one Repeating.
        if p.find("foam", in: "Training")?.mode != .carryOver { p.pickMode(.carryOver, "foam", in: "Training") }
        if p.find("strength", in: "Training")?.mode != .repeating { p.pickMode(.repeating, "strength", in: "Training") }
        step("\(n), step 1 (foam Carry Over, strength Repeating)")
        p.tick("strength", in: "Training", weekday: Self.mon)
        step("\(n), step 2")
        dump("Jan 25")

        // Wed Jan 27: a days task set up midweek; Monday's ice bath ticked after the fact.
        p.pass(days: 2, hour: 8)
        let ice = p.smartAdd("ice bath mon thu 7pm", in: "Training")
        kept("ice bath mon thu 7pm", ice, "\(n), step 3")
        step("\(n), step 3 (ice bath set up Wed)")
        logAlerts(["ice"])
        let thuAlertBefore = alertDays("ice").contains(p.day(2100, 1, 28))
        p.tick("ice", in: "Training", weekday: Self.mon)
        step("\(n), step 4 (Monday's ice bath ticked: a day before set-up)")
        if let t = p.find("ice", in: "Training") {
            log("ice bath after Monday's tick: \(Self.describe(t)) complete \(t.goalIsComplete) needed \(t.goalDaysNeeded) met \(t.goalDaysMet)")
            expect(!t.goalIsComplete, "a tick on Monday, before “ice bath” was set up on Wednesday, finished its week (only its days from then on count): \(Self.describe(t))")
            expect(!thuAlertBefore || alertDays("ice").contains(p.day(2100, 1, 28)),
                   "Thursday's 7 PM ice bath alert went with Monday's tick: \(alertLines("ice"))")
        }
        // Thu Jan 28: intervals.
        p.pass(days: 1, hour: 7)
        p.tick("intervals", in: "Training", weekday: Self.thu)
        step("\(n), step 5")
        // Sun Jan 31, 10am: foam roll and stretch today, then Settings ▸ Week ▸ Sunday.
        p.pass(days: 3, hour: 10)
        p.tick("foam", in: "Training", weekday: Self.sun)
        p.tick("stretch", in: "Training", weekday: Self.sun)
        step("\(n), step 6 (Sun ticks)")
        dump("before Sunday weeks", from: -7, through: 7)
        p.setSundayWeeks(true)
        step("\(n), step 7 (Sunday weeks with ticks)")
        dump("after Sunday weeks", from: -14, through: 7)
        if let t = p.find("stretch", in: "Training") {
            expect(t.goalIsMet(onWeekday: Self.sun), "stretch ticked today (Sunday) is no longer ticked today after Sunday weeks: \(Self.describe(t))")
        } else { expect(false, "no Stretch in the week on screen after Sunday weeks") }
        if let t = p.find("foam", in: "Training") {
            expect(t.goalIsMet(onWeekday: Self.sun), "foam roll ticked today (Sunday) is no longer ticked after Sunday weeks: \(Self.describe(t))")
        }
        logAlerts(["stretch", "intervals", "strength", "ice"])

        // Mon Feb 1 and Tue Feb 2: a Repeating days task skipped by the countdown, one undone.
        p.pass(days: 1, hour: 8)
        p.tick("strength", in: "Training", weekday: Self.mon)
        step("\(n), step 8")
        p.pass(days: 1, hour: 7)
        if p.find("intervals", in: "Training")?.mode != .repeating { p.pickMode(.repeating, "intervals", in: "Training") }
        p.startSkip("intervals", in: "Training")
        step("\(n), step 9 (intervals counting down)")
        p.countdownEnds()
        step("\(n), step 10 (intervals skipped by the countdown)")
        expect(p.find("intervals", in: "Training") == nil, "intervals still in this week after its Skip ran out")
        expect(alertDays("intervals").allSatisfy { $0 >= p.week.startDay.adding(days: 7) }, "skipped intervals still alerts this week: \(alertLines("intervals"))")
        p.startSkip("strength", in: "Training")
        p.undoSkip("strength", in: "Training")
        step("\(n), step 11 (strength Skip undone)")
        expect(p.find("strength", in: "Training")?.goalIsMet(onWeekday: Self.mon) == true, "strength's Monday tick lost after an undone Skip")
        logAlerts(["intervals", "strength"])

        // Move to… a days task to Home and back.
        let before = order("Training")
        p.moveTo("foam", from: "Training", to: "Home")
        step("\(n), step 12 (foam roll moved to Home)")
        expect(p.find("foam", in: "Home")?.goalIsMet(onWeekday: Self.sun) == true, "foam roll lost Sunday's tick moving to Home")
        p.moveTo("foam", from: "Home", to: "Training")
        step("\(n), step 13 (foam roll moved back)")
        log("Training order before \(before) after \(order("Training"))")
        // She puts it back where it was, by its handle (edit mode's drag).
        if let from = order("Training").firstIndex(of: "Foam roll"), let to = before.firstIndex(of: "Foam roll"), to > from {
            for _ in from..<to { p.drag("foam", in: "Training", by: 1) }
            step("\(n), step 13b (foam roll dragged back to its place)")
            log("Training order after the drag \(order("Training"))")
        }
        dump("after the move back", from: -7, through: 7)

        // Sat Feb 13, 11 PM, app open: a Skip on the long run counts down (real seconds)
        // while midnight comes (the store's clock).
        p.pass(days: 11, hour: 23)
        p.startSkip("long run", in: "Training")
        step("\(n), step 14 (long run counting down at 11 PM Saturday)")
        p.passWhileOpen(hours: 1)
        step("\(n), step 15 (midnight with the app open)")
        let lastWeek = s.weeks.first { $0.startDay == p.week.startDay.adding(days: -7) }
        log("after midnight: pending \(s.pendingSkips.count), viewing \(p.week.startDay); last week skipped \((lastWeek?.skippedTasks ?? []).map(\.task.title)), long run there: \(lastWeek?.categories.flatMap(\.tasks).filter { $0.title == "Long run" }.map(Self.describe) ?? [])")

        // Denver, Thu Feb 18 → Sun Feb 21.
        p.pass(days: 4, hour: 7)  // Thu 7am in Boston
        p.fly(to: "America/Denver")  // 5am in Denver
        step("\(n), step 16 (landed in Denver)")
        logAlerts(["intervals", "stretch", "strength"])
        let thu = p.day(2100, 2, 18)
        expect(alertLines("intervals").contains { $0.hasPrefix("\(thu)") && $0.contains("06:00") },
               "no 6:00 AM intervals alert in Denver on Thursday: \(alertLines("intervals"))")
        p.passWhileOpen(hours: 18)  // 11 PM Thursday in Denver, 1 AM Friday in Boston
        p.tick("intervals", in: "Training", weekday: Self.thu)
        step("\(n), step 17 (intervals ticked 11 PM Thursday in Denver)")
        if let t = p.find("intervals", in: "Training") {
            expect(t.goalIsMet(onWeekday: Self.thu), "intervals ticked late Thursday in Denver isn't Thursday's: \(Self.describe(t))")
        }
        p.pass(days: 3, hour: 9)
        p.fly(to: "America/New_York")
        step("\(n), step 18 (home, Sun Feb 21)")
        p.pass(days: 1, hour: 8)
        step("\(n), step 19 (Mon Feb 22)")
        dump("Feb 22", from: -7, through: 7)
        end("\(n), end")
    }

    // MARK: Scenario 3 — her semester's dates, Feb 22 → Mar 5

    func answerIfAsked(_ prefix: String, _ choice: RepeatShows? = nil) {
        guard let t = phone.find(prefix, in: "School"), t.asksHideUntil == true, t.mode != .oneTime, let kind = t.dateRepeat else { return }
        let offered = RepeatShows.choices(for: kind, week: t.dateRepeatWeek)
        let pick = choice.flatMap { offered.contains($0) ? $0 : nil } ?? RepeatShows.defaultChoice(for: kind, week: t.dateRepeatWeek) ?? offered.first
        guard let pick else { return }
        log("“\(t.title)” asks Hide Until \(offered): \(pick)")
        if RepeatShows.choices(for: kind).contains(pick) {
            phone.answerHideUntil(prefix, in: "School", pick)
        } else {
            // The harness's `answerHideUntil` checks `choices(for:)` without the count, so it
            // refuses 1 Month Before for every 4 months; the pop-up offers
            // `choices(for:week:)` and calls the store (ContentView `answerHideUntil`).
            s.setHideUntil(categoryID: phone.cardID("School"), taskID: t.id, pick)
        }
    }

    func scenario3() {
        let p = phone
        let n = "Semester dates"
        let school = ["lab meeting 2nd and 4th friday", "advisor check-in every 2 weeks", "submit timesheet every 14 days",
                      "renew library books every 21 days", "pay tuition every 4 months"]
        for (i, line) in school.enumerated() {
            let placed = p.smartAdd(line, in: "School")
            kept(line, placed, "\(n), step 1.\(i) ✨ “\(line)”")
            step("\(n), step 1.\(i) ✨ “\(line)”")
            let prefix = String(line.split(separator: " ").first!)
            answerIfAsked(prefix, prefix == "pay" ? .monthBefore : nil)
            step("\(n), step 1.\(i) Hide Until")
        }
        dump("School typed", from: -7, through: 140)
        log("School order: \(order("School"))")
        if let lab = p.find("lab", in: "School") {
            expect(lab.dateRepeat == .monthlyWeekday && lab.dateRepeatWeek == 24 && lab.expiresOn == p.day(2100, 2, 26),
                   "lab meeting: two a month, 2nd & 4th Friday, dated Feb 26: \(Self.describe(lab))")
        }
        for d in stride(from: 0, through: 70, by: 7) { log(calendarLine(p.today.adding(days: d))) }

        // Fri Feb 26: lab meeting done; the calendar keeps its ring.
        p.pass(days: 4, hour: 17)
        if let lab = p.find("lab", in: "School"), !lab.isCompleted { p.tick("lab", in: "School") }
        step("\(n), step 2 (lab meeting done)")
        log(calendarLine(p.today))
        // The advisor moved their check-in to Thursday Mar 4: the date's calendar.
        if let adv = p.find("advisor", in: "School") {
            let beforeMove = order("School")
            p.setDate("advisor", in: "School", p.day(2100, 3, 4), repeats: adv.dateRepeat)
            step("\(n), step 3 (advisor check-in moved to Mar 4)")
            log("School order before move \(beforeMove), after \(order("School"))")
            p.view(weeksAhead: 1)
            log("School order next week: \(order("School"))")
            step("\(n), step 3b (next week on screen)")
            p.viewToday()
        }
        // Sun Feb 28 (Sunday weeks): new week; next lab meeting Mar 12.
        p.pass(days: 2, hour: 9)
        step("\(n), step 4 (week of Feb 28)")
        dump("week of Feb 28", from: -7, through: 21)
        log("School order: \(order("School"))")
        for d in stride(from: 0, through: 35, by: 7) { log(calendarLine(p.today.adding(days: d))) }
        let mar12 = p.calendarWeek(of: p.day(2100, 3, 12))
        expect(mar12.days.contains(p.day(2100, 3, 12)), "the Weeks calendar has no ring on Fri Mar 12 for the lab meeting's next one: \(calendarLine(p.day(2100, 3, 12)))")
        p.pass(days: 5, hour: 12)  // Fri Mar 5
        step("\(n), step 5 (Fri Mar 5)")
        log("School order: \(order("School"))")
        end("\(n), end")
    }

    // MARK: Scenario 4 — spring break, Mar 6 → Mar 21, then to mid-April

    func scenario4() {
        let p = phone
        let n = "Spring break"
        p.pass(days: 1, hour: 8)  // Sat Mar 6, leaving
        step("\(n), step 1 (Sat Mar 6)")
        dump("leaving", from: -7, through: 42)
        let rollUp = p.pass(days: 15, hour: 20)  // Sun Mar 21, 8 PM, DST since Mar 14
        step("\(n), step 2 (back Sun Mar 21, 8 PM EDT)")
        log("Last Week: from \(rollUp?.weekStart.description ?? "-") through \(rollUp?.throughWeek.description ?? "-") covers \(rollUp?.coversWeeks ?? false) left \(rollUp?.leftBehind.map { "\($0.task.title)@\($0.weekStart?.description ?? "")" } ?? []) goals \(rollUp?.goals.count ?? 0)")
        expect(rollUp?.coversWeeks == true, "Last Week after two weeks away doesn't cover both weeks: \(String(describing: rollUp?.weekStart)) … \(String(describing: rollUp?.throughWeek))")
        dump("back", from: -21, through: 42)
        logAlerts(["stretch", "intervals", "strength", "ice"])
        expect(alertLines("stretch").contains { $0.hasPrefix("\(p.today)") && $0.contains("21:00") },
               "no 9 PM stretch alert tonight after 15 days away: \(alertLines("stretch"))")
        let lateLabs = p.tasks("School").filter { $0.title.lowercased().hasPrefix("lab meeting") && ($0.expiresOn ?? p.today) < p.today }
        expect(lateLabs.isEmpty, "two-a-month lab meetings still in the week after their day (a meeting runs out on its day): \(lateLabs.map(Self.describe))")
        for line in ["timesheet", "physio", "lab", "renew", "advisor", "submit", "pay"] {
            for c in ["School", "Training"] { if let t = p.find(line, in: c) { log("next: \(Self.describe(t))") } }
        }
        for d in stride(from: 0, through: 42, by: 7) { log(calendarLine(p.today.adding(days: d))) }
        // Mid-April, a week at a time.
        for i in 0..<4 {
            p.pass(days: 7, hour: 9)
            step("\(n), step \(3 + i) (\(p.today))")
        }
        dump("mid-April", from: -7, through: 42)
        p.relaunch()
        step("\(n), step 7 (relaunch)")
        end("\(n), end")
    }
}

@MainActor
struct PersonaPriyaTests {
    @Test("Priya's training typed: days tasks, a daily alarm, a goal's Time and Alert, ticks and alerts (F5×F6)")
    func scenario1() {
        let life = PriyaLife()
        life.live = true
        life.scenario1()
    }

    @Test("Priya's days tasks across weeks: Carry Over and Repeating, set up midweek, Sunday weeks, Skip, Move to…, Denver (F5×O1×F4×O7)")
    func scenario2() {
        let life = PriyaLife()
        life.scenario1()
        life.live = true
        life.scenario2()
    }

    @Test("Priya's semester dates: two a month, every N days and months, Hide Until, School's order, the Weeks calendar (F1×F2×F3×F7)")
    func scenario3() {
        let life = PriyaLife()
        life.scenario1()
        life.scenario2()
        life.live = true
        life.scenario3()
    }

    @Test("Priya's spring break: 15 days away over DST, next dates after the gap, daily alarms, Last Week, relaunch (F2×gap, F6×O7)")
    func scenario4() {
        let life = PriyaLife()
        life.scenario1()
        life.scenario2()
        life.scenario3()
        life.live = true
        life.scenario4()
    }

    /// Each line typed each way on a fresh phone on day one: ✨, Return, and the model's shapes.
    @Test("Priya's lines typed every way: ✨, Return and two model answers (Diaz)")
    func typingMatrix() {
        let lines: [(String, String)] = [
            ("long run sat", "Training"), ("intervals tue thu 6am", "Training"), ("stretch everyday at 9pm", "Training"),
            ("strength mon wed fri", "Training"), ("foam roll every day", "Training"), ("buy everyday essentials", "Errands"),
            ("run 20 miles this week", "Training"), ("physio every 3 weeks on thursday", "Training"),
            ("lab meeting 2nd and 4th friday", "School"), ("advisor check-in every 2 weeks", "School"),
            ("submit timesheet every 14 days", "School"), ("renew library books every 21 days", "School"),
            ("pay tuition every 4 months", "School"),
        ]
        func freshPhone() -> LogicPhone {
            let p = LogicPhone(clock: TestClock(2100, 1, 11, timeZone: "America/New_York"))
            for name in ["Training", "School", "Errands", "Home"] { p.store.addCategory(name: name, symbol: "star") }
            return p
        }
        for (line, card) in lines {
            for way in ["✨", "Return"] {
                let p = freshPhone()
                let placed = way == "✨" ? p.smartAdd(line, in: card) : p.pressReturn(line, in: card)
                p.checkKept(typed: line, placed, "typed \(way) “\(line)”")
                p.checkEvery("typed \(way) “\(line)”")
                let t = p.store.weeks.flatMap(\.categories).flatMap(\.tasks).first { $0.id == placed?.id }
                print("PRIYA TYPED \(way) “\(line)” → \(t.map(PriyaLife.describe) ?? "nothing") in week \(placed?.weekStart.description ?? "-")")
            }
        }
        // The model's shapes for three lines: the words back as a plain checkbox, and its guess.
        func plain(_ words: String) -> ParsedTask { ParsedTask(title: words) }
        let guesses: [(String, String, (String) -> ParsedTask)] = [
            ("stretch everyday at 9pm", "Training", { _ in
                var g = ParsedTask(title: "Stretch everyday", type: .goal, mode: .repeating); g.goalTarget = 9; return g }),
            ("intervals tue thu 6am", "Training", { _ in
                var g = ParsedTask(title: "Intervals", type: .list, mode: .carryOver); g.items = ["tue", "thu 6am"]; return g }),
            ("lab meeting 2nd and 4th friday", "School", { _ in
                var g = ParsedTask(title: "Lab meeting", type: .list, mode: .carryOver); g.items = ["2nd", "4th friday"]; return g }),
        ]
        for (line, card, guess) in guesses {
            for (shape, model) in [("plain", plain as (String) -> ParsedTask), ("guess", guess)] {
                let p = freshPhone()
                let placed = p.smartAdd(line, in: card, model: model)
                p.checkKept(typed: line, placed, "model \(shape) “\(line)”")
                p.checkEvery("model \(shape) “\(line)”")
                let t = p.store.weeks.flatMap(\.categories).flatMap(\.tasks).first { $0.id == placed?.id }
                print("PRIYA MODEL \(shape) “\(line)” → \(t.map(PriyaLife.describe) ?? "nothing") items \(t?.subtasks.map(\.title) ?? [])")
            }
        }
    }

    // MARK: Minimal repros

    static func taskPlaced(_ p: LogicPhone, _ placed: (id: UUID, weekStart: DayKey)?) -> ChecklistTask? {
        p.store.weeks.flatMap(\.categories).flatMap(\.tasks).first { $0.id == placed?.id }
    }

    @Test("Repro: a days task's dot ticked on a day before it was set up finishes its week and drops its next alert")
    func reproTickBeforeSetUp() {
        let p = LogicPhone(clock: TestClock(2100, 1, 13, hour: 8, timeZone: "America/New_York"))  // Wed
        p.store.addCategory(name: "Training", symbol: "figure.run")
        p.smartAdd("ice bath mon thu 7pm", in: "Training")  // Mon, Thu dots; set up Wednesday
        #expect(p.alerts(for: "Ice bath").contains { $0.day == p.day(2100, 1, 14) })
        p.tick("ice", in: "Training", weekday: 2)  // Monday's dot, faint: before it was set up
        let t = p.find("ice", in: "Training")
        #expect(t?.goalIsComplete == false, "only its days from Wednesday on count, but Monday's tick finished the week: \(t.map(PriyaLife.describe) ?? "-")")
        #expect(p.alerts(for: "Ice bath").contains { $0.day == p.day(2100, 1, 14) }, "Thursday's 7 PM alert went: \(p.alerts(for: "Ice bath").map(\.day))")
        p.checkEvery("repro: tick before set-up")
    }

    @Test("Repro: a two-a-month meeting typed with ✨ stays, late, after its day, beside its next one")
    func reproTwoAMonthStaysLate() {
        let p = LogicPhone(clock: TestClock(2100, 1, 11, timeZone: "America/New_York"))
        p.store.addCategory(name: "School", symbol: "book")
        p.smartAdd("lab meeting 2nd and 4th friday", in: "School")  // Fri Jan 22, Carry Over
        p.pass(days: 21)  // Mon Feb 1: the next one, Fri Feb 12, is here (a week before)
        let labs = p.tasks("School").filter { $0.title.lowercased().hasPrefix("lab meeting") }
        #expect(!labs.contains { $0.expiresOn == p.day(2100, 1, 22) },
                "two a month “runs out on its day” (not a bill), but Jan 22's is still here, late: \(labs.map(PriyaLife.describe))")
        p.checkEvery("repro: two a month stays late")
    }

    @Test("Repro: “every 14 days” with no day is due the day it's typed, not 14 days on, so a late one sits beside each next one")
    func reproEvery14DaysStartsToday() {
        let p = LogicPhone(clock: TestClock(2100, 1, 11, timeZone: "America/New_York"))
        p.store.addCategory(name: "School", symbol: "book")
        let t = Self.taskPlaced(p, p.smartAdd("submit timesheet every 14 days", in: "School"))
        #expect(t?.expiresOn == p.day(2100, 1, 25), "every N days starts one period on (every 21 days does: Feb 1): \(t.map(PriyaLife.describe) ?? "-")")
        p.pass(days: 15)  // Tue Jan 26
        let rows = p.tasks("School").filter { $0.title == "submit timesheet" }
        #expect(rows.count == 1, "\(rows.count) timesheets in one week: \(rows.map(PriyaLife.describe))")
        p.checkEvery("repro: every 14 days")
    }

    @Test("Repro: the model's list of “tue” and “thu 6am” for “intervals tue thu 6am” stays a list, not a days task")
    func reproModelDaysListWithTime() {
        let p = LogicPhone(clock: TestClock(2100, 1, 11, timeZone: "America/New_York"))
        p.store.addCategory(name: "Training", symbol: "figure.run")
        let placed = p.smartAdd("intervals tue thu 6am", in: "Training", model: { _ in
            var g = ParsedTask(title: "Intervals", type: .list, mode: .carryOver); g.items = ["tue", "thu 6am"]; return g })
        let t = Self.taskPlaced(p, placed)
        #expect(t?.isDaysTask == true && Set(t?.goalWeekdays ?? []) == [3, 5],
                "a model's list of days and a time is days (`dropInvented`): got \(t.map(PriyaLife.describe) ?? "-") items \(t?.subtasks.map(\.title) ?? [])")
    }

    @Test("Repro: Move to… another card and back puts a task first, above a task it was under the week before")
    func reproMoveAndBackOrder() {
        let p = LogicPhone(clock: TestClock(2100, 1, 11, timeZone: "America/New_York"))
        p.store.addCategory(name: "Training", symbol: "figure.run")
        p.store.addCategory(name: "Home", symbol: "house")
        p.addTyped("foam roll", in: "Training", mode: .repeating)
        p.addTyped("strength", in: "Training", mode: .repeating)  // new tasks go first: strength, foam roll
        p.pass(days: 7)
        p.moveTo("foam", from: "Training", to: "Home")
        p.moveTo("foam", from: "Home", to: "Training")
        #expect(p.tasks("Training").map(\.title) == ["strength", "foam roll"], "order after Move to… and back: \(p.tasks("Training").map(\.title))")
        p.checkEvery("repro: Move to… and back")
    }
}
