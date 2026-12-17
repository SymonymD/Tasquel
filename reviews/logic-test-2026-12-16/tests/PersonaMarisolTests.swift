import Testing
import Foundation
@testable import Tasquel

/// Marisol's scenarios for the logic test of 2026-12-16, on the shared harness
/// (`LogicTestDec14Harness.swift` and the five before it).
///
/// Marisol Reyes, 38, chemistry teacher in Chicago, CFP student and half-marathon runner; day
/// one Wed Mar 3, 2100, 7 PM (DST Sun Mar 14). Her life is one timeline, each event tagged with
/// its scenario: a test plays every event up to its own, with the checks on only for its own
/// (`MarisolLife.part`, as `PriyaDec14Life`).
@MainActor
final class MarisolLife {
    let phone = LogicPhone(clock: TestClock(2100, 3, 3, hour: 19, timeZone: "America/Chicago"))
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
    func kept(_ typed: String, _ placed: (id: UUID, weekStart: DayKey)?, _ name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkKept(typed: typed, placed, name, sourceLocation: sourceLocation) }
    }
    func log(_ text: String) { if live { print("MARISOL \(phone.today): \(text)") } }
    func part(_ n: Int, _ body: () -> Void) {
        guard n <= through else { return }
        let was = live
        live = n == through
        body()
        live = was
    }
    func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }

    @discardableResult
    func go(_ y: Int, _ m: Int, _ d: Int, hour: Int = 20) -> WeekRollUp? {
        let days = phone.today.days(to: day(y, m, d))
        precondition(days >= 0)
        return phone.pass(days: days, hour: hour)
    }

    func describe(_ t: ChecklistTask) -> String {
        "“\(t.title)” \(t.taskType)/\(t.mode) day:\(t.dayOfWeek.map(String.init) ?? "-") date:\(t.expiresOn.map(\.description) ?? "-")\(t.expiresWithWeek ? "(wk)" : "") isDay:\(t.dateIsDay == true) rep:\(t.dateRepeat.map { "\($0)" } ?? "-")/\(t.dateRepeatWeek.map(String.init) ?? "-") time:\(t.timeOfDay.map(String.init) ?? "-") used:\(t.usedTime.map(String.init) ?? "-") alert:\(t.alertMinutesBefore.map(String.init) ?? "-") custom:\(t.alertAt.map { "\($0.day)@\($0.minute)" } ?? "-") remOff:\(t.remindersOff == true) goal:\(t.goalTarget.map { "\($0)" } ?? "-")\(t.goalUnit ?? "") kind:\(t.goalKind) period:\(t.goalPeriod.map { "\($0)" } ?? "-") days:\(t.goalDays.map(String.init) ?? "-") wd:\(t.goalWeekdays ?? []) open:\(t.goalOpenWeekdays ?? []) need:\(t.isDayGoal ? t.goalDaysNeeded : -1) met:\(t.isDayGoal ? t.goalDaysMet : -1) prog:\(t.goalProgress.map { "\($0)" } ?? "-") daysTask:\(t.isDaysTask) done:\(t.isCompleted)"
    }
    func dump(_ card: String) {
        log("  wk \(phone.week.startDay) \(card): " + phone.tasks(card).map(describe).joined(separator: " | "))
    }
    func dumpAlerts() {
        let f = DateFormatter(); f.timeZone = s.calendar.timeZone; f.dateFormat = "EEE MMM d HH:mm zzz"
        log("  alerts: " + s.timeAlerts.map { "\($0.title) @\(f.string(from: $0.moment)) [\($0.id.prefix(8))]" }.joined(separator: "; "))
        log("  reminders: " + s.expiryReminders.map { "\($0.title) @\($0.day)" }.joined(separator: "; "))
    }
    func dumpRollUp(_ r: WeekRollUp?) {
        guard let r else { log("  Last Week: none"); return }
        func names(_ items: [WeekOverview.Item]) -> String { items.map { "\($0.task.title)[\($0.task.expiresOn.map(\.description) ?? "-")]" }.joined(separator: ", ") }
        log("  Last Week \(r.weekStart)…\(r.throughWeek): done [\(names(r.done))] carried [\(names(r.carriedOver))] left [\(names(r.leftBehind))] goals [\(r.goals.map { "\($0.task.title) \($0.task.goalFraction)" }.joined(separator: ", "))]")
    }

    // MARK: Helpers for controls the harness has no step for

    /// The options panel's Add Task (`addFromOptions` → `smartAdd(rulesOnly: true)` →
    /// `finishSmartAdd`), nothing picked but the Day row's plan days (`didPickPlanDays`), or
    /// as typed (`addTask`) when the rules read nothing. Returns what the panel showed in the
    /// Day row before the pick (`panelPlanDays`) too.
    @discardableResult
    func panelAdd(_ typed: String, in name: String, planDays picked: [Int]?? = .none) -> (placed: (id: UUID, weekStart: DayKey)?, shown: [Int]?) {
        let line = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        let reading = SmartAddReading.read(line, today: s.currentDay, firstWeekday: s.firstWeekday, calendar: s.calendar,
                                           defaultMode: phone.defaultMode(name), inThisWeekOnlyCard: phone.isThisWeekOnly(name))
        let shown = AddTaskRowCard.panelPlanDays(reading: reading, type: reading.task.type, pickedType: false, pickedDays: .none)
        guard SmartAddReading.returnRunsSmartAdd(reading, typed: line, pickedType: nil) else {
            return (phone.addTyped(line, in: name), shown)
        }
        let text = AppleIntelligenceTaskParser.correctingTypos(line)
        let weekStart = s.selectedWeek?.startDay
        let relative = RelativeDate.find(in: text, today: s.currentDay, firstWeekday: s.firstWeekday, calendar: s.calendar)
            .flatMap { $0.day >= s.currentDay ? $0 : nil }
        let found = relative == nil
            ? TypedDate.withRepeat(TypedDate.find(in: text, earliest: s.currentDay, today: s.currentDay, calendar: s.calendar),
                                   in: text, earliest: s.currentDay, today: s.currentDay) : nil
        let words = relative?.titleWithoutDate ?? found?.titleWithoutDate ?? text
        var parsed = SmartAddReading.rulesTask(words)
        let defaultMode = phone.defaultMode(name)
        if parsed.mode == .oneTime, !TaskTextHints.saysMode(text, dateRepeats: found?.repeats != nil) { parsed.mode = defaultMode }
        if parsed.day == nil, parsed.mode != .repeating, let date = TaskTextHints.relativeDate(text, today: s.currentDay, calendar: s.calendar) {
            parsed.day = s.calendar.component(.weekday, from: date.date(in: s.calendar))
            parsed.dayWeek = s.weekOfDate(date)
        }
        if let relative {
            parsed.lastDay = relative.day; parsed.lastDayIsWeek = relative.isWholeWeek; parsed.dateRepeat = relative.repeats
            parsed.dateRepeatWeek = relative.repeatWeek; parsed.dateRepeatDay = relative.repeatDay
            if parsed.mode == .oneTime, !TaskTextHints.saysMode(relative.titleWithoutDate) { parsed.mode = defaultMode }
        } else if let found {
            parsed.takeTypedDate(found, in: text, pickedMode: false)
        }
        if let date = parsed.lastDay, !parsed.lastDayIsWeek, parsed.dateRepeat == nil,
           TaskTextHints.datesByWeekday(text, weekday: s.calendar.component(.weekday, from: date.date(in: s.calendar))) {
            parsed.dateIsDay = true
        }
        let setsWhen = relative != nil || found != nil
            || TaskTextHints.holdsDayOrDate(text, today: s.currentDay, earliest: s.currentDay, firstWeekday: s.firstWeekday, calendar: s.calendar)
            || TaskTextHints.holdsTimeOfDay(text)
        parsed = TaskTextHints.goalByWhen(parsed, text: text, words: words, setsWhen: setsWhen, datedApart: relative != nil || found != nil)
        if let picked, parsed.type == .goal, parsed.goalPeriod == .day {
            parsed.goalWeekdays = picked
            if let days = picked { parsed.goalDays = days.count }
        }
        if let relative { parsed.title = relative.named(parsed.title) }
        if let t = TaskTextHints.timeOfDayFound(text) {
            parsed.timeOfDay = t.minutes
            let named = TaskTextHints.title(parsed.title, withoutTime: t.phrase)
            if !named.isEmpty { parsed.title = named }
        }
        if parsed.type == .list, parsed.mode == .oneTime { parsed.mode = .carryOver }
        parsed.carryLinksOver(inThisWeekOnlyCard: phone.isThisWeekOnly(name))
        if parsed.title.isEmpty, let found { parsed.title = found.titleWithoutDate }
        return (s.placeParsedTask(parsed, categoryID: phone.cardID(name), weekStart: weekStart), shown)
    }

    /// The options' type picker (`selectType` → `onSelectType` → `updateTaskType`); leaving a
    /// goal asks first (`confirmsLeavingGoal`), and its confirm makes the same call.
    func changeType(_ prefix: String, in name: String, to type: TaskType) {
        guard let t = phone.find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        s.updateTaskType(categoryID: phone.cardID(name), taskID: t.id, type: type)
    }

    /// The goal settings' Save (`startEditingGoal` then `saveEditedGoal`): a new target and
    /// kind/unit, the rest as the editor opened with it (step, Day period, days, plan), the
    /// time and alert untouched (the editor shows no Time row for a goal; for a days task,
    /// unchanged), so no `setTime`.
    func editGoal(_ prefix: String, in name: String, target: Double, kind: GoalUnitKind, unit: String = "") {
        guard let task = phone.find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        let id = phone.cardID(name)
        let oldKind = task.goalKind
        let wasMet = task.goalIsComplete
        let countsUntilDone = task.syncMode == .carryOver
        let period: GoalPeriod = task.isDayGoal && !countsUntilDone ? .day : .week
        let days = task.isDayGoal ? (task.goalWeekdays?.count ?? task.goalDays ?? 7) : 7
        let weekdays = task.isDayGoal ? task.goalWeekdays : nil
        s.setGoalTarget(categoryID: id, taskID: task.id, target: target, kind: kind, unit: unit)
        if let progress = task.goalProgress, (oldKind == .time) != (kind == .time) {
            var carried = GoalUnitKind.converted(progress, from: oldKind, to: kind)
            if wasMet, !task.isDayGoal, let oldTarget = task.goalTarget, progress >= oldTarget - 1e-9 { carried = max(carried, target) }
            let dayAmounts = task.goalDayProgress?.map { GoalUnitKind.converted($0, from: oldKind, to: kind) }
            let offWeek = task.goalOffWeekProgress?.mapValues { GoalUnitKind.converted($0, from: oldKind, to: kind) }
            s.updateGoalProgress(categoryID: id, taskID: task.id, progress: carried, days: dayAmounts, offWeek: offWeek)
        }
        s.setGoalStep(categoryID: id, taskID: task.id, step: task.goalStep,
                      days: period == .day && !countsUntilDone ? days : nil,
                      period: countsUntilDone ? .week : period,
                      weekdays: period == .day && !countsUntilDone ? weekdays : nil,
                      limit: task.isLimitGoal)
    }

    func cards() {
        for (name, symbol) in [("Study", "book"), ("Running", "figure.run"), ("School", "graduationcap"), ("Home", "house")] where !phone.hasCard(name) {
            s.addCategory(name: name, symbol: symbol)
        }
    }

    func alertHours(_ title: String) -> [String] {
        phone.alerts(for: title).map {
            let c = s.calendar.dateComponents([.month, .day, .hour, .minute], from: $0.moment)
            return "\(c.month!)/\(c.day!) \(c.hour!):\(String(format: "%02d", c.minute!))"
        }
    }

    // MARK: The timeline

    func live(_ upTo: Int) {
        // ---------------- Scenario 1: weeknights set up midweek, Mar 3 → Mar 14 ----------------
        part(1) {
            cards()
            let lines: [(String, String)] = [
                ("study for cfp every week night at 9pm", "Study"),
                ("Practice exam weekends at 8am", "Study"),
                ("Weeknight dinner ideas", "Home"),
                ("run 3 miles every weeknight", "Running"),
                ("Read 30 pages a day", "Study"),
                ("Long run 10 miles a week at 7am", "Running"),
            ]
            var n = 0
            for (line, card) in lines {
                n += 1
                let placed = phone.pressReturn(line, in: card)
                kept(line, placed, "S1 Return “\(line)”")
                step("S1 Return “\(line)”, step \(n)")
                log("Return “\(line)” → week \(placed?.weekStart.description ?? "-") pop-up \(s.addedElsewhere != nil)")
                s.addedElsewhere = nil
            }
            // The panel: Smart Add's days for a weeknight line, changed to Mon, Wed, Fri.
            let gym = panelAdd("gym weeknights at 6am", in: "Running", planDays: .some([2, 4, 6]))
            kept("gym weeknights at 6am", gym.placed, "S1 panel gym")
            log("panel showed days \(gym.shown ?? [])")
            expect(gym.shown == [2, 3, 4, 5, 6], "S1: the panel should open with Smart Add's weeknight days, Mon–Fri; it showed \(gym.shown ?? [])")
            step("S1 panel gym, step 7")
            dump("Study"); dump("Running"); dump("Home")

            let study = phone.find("study for cfp", in: "Study")
            expect(study?.isDaysTask == true, "S1: “study for cfp every week night at 9pm” should be a days task")
            expect(study?.goalWeekdays == [2, 3, 4, 5, 6], "S1: weeknights are Mon–Fri, got \(study?.goalWeekdays ?? [])")
            expect(study?.timeOfDay == 21 * 60 && study?.usedTime == 21 * 60, "S1: the days task keeps its 9 PM")
            expect(study?.goalDaysNeeded == 3, "S1: set up Wednesday it needs only Wed–Fri, needs \(study?.goalDaysNeeded ?? -1)")
            let exam = phone.find("Practice exam", in: "Study")
            expect(exam?.goalWeekdays == [1, 7] && exam?.usedTime == 8 * 60, "S1: weekends at 8am is Sat+Sun at 8:00")
            expect(phone.find("Weeknight dinner", in: "Home")?.taskType == .checkbox && phone.find("Weeknight dinner", in: "Home")?.title == "Weeknight dinner ideas",
                   "S1: “Weeknight dinner ideas” stays a name")
            let run = phone.tasks("Running").first { $0.title == "Run" }
            expect(run?.taskType == .goal && run?.usedTime == nil, "S1: the run goal takes no time")
            let long = phone.find("Long run", in: "Running")
            expect(long?.taskType == .goal && long?.timeOfDay == nil, "S1: “Long run 10 miles a week at 7am” is the goal alone, no time saved")
            let gymTask = phone.find("gym", in: "Running")
            expect(gymTask?.goalWeekdays == [2, 4, 6] && gymTask?.usedTime == 6 * 60, "S1: the panel's Mon/Wed/Fri kept, at 6 AM")
            expect(gymTask?.goalDaysNeeded == 2, "S1: gym M/W/F set up Wednesday needs Wed, Fri: \(gymTask?.goalDaysNeeded ?? -1)")
            dumpAlerts()
            expect(alertHours("Study for cfp").first == "3/3 21:00", "S1: tonight's 9 PM study alert, got \(alertHours("Study for cfp"))")

            // Wed: she studies, ticks tonight. Thu: missed. Fri: ticked.
            phone.passWhileOpen(hours: 3) // 10 PM
            phone.tick("study for cfp", in: "Study", weekday: 4)
            step("S1 ticked Wednesday, step 8")
            go(2100, 3, 4, hour: 22)
            step("S1 Thursday missed, step 9")
            go(2100, 3, 5, hour: 22)
            phone.tick("study for cfp", in: "Study", weekday: 6)
            phone.store.logGoal(categoryID: phone.cardID("Running"), taskID: phone.tasks("Running").first { $0.title == "Run" }!.id, amount: 3)
            step("S1 Friday ticked, step 10")
            dump("Study")

            let r = go(2100, 3, 8, hour: 7)
            dumpRollUp(r)
            let row = r?.goals.first { $0.task.title.lowercased().hasPrefix("study for cfp") }
            log("Last Week study row: \(row.map { "\($0.task.goalDaysMet) of \($0.task.goalDaysNeeded) · \($0.task.goalFraction)" } ?? "none")")
            expect(row != nil && row!.task.goalDaysMet == 2 && row!.task.goalDaysNeeded == 3, "S1: Last Week should say 2 of 3 days for study")
            let now = phone.find("study for cfp", in: "Study")
            expect(now?.goalDaysNeeded == 5 && now?.goalOpenWeekdays == nil, "S1: the new week needs all of Mon–Fri: \(now.map(describe) ?? "gone")")
            step("S1 Mon Mar 8, step 11")
            dump("Study"); dumpAlerts()

            // Fri Mar 12: the 9 PM alert, Remind Me Tomorrow.
            go(2100, 3, 12, hour: 20)
            guard let fri = phone.alerts(for: phone.find("study for cfp", in: "Study")?.title ?? "").first else {
                expect(false, "S1: no Friday study alert"); return
            }
            phone.waitFor(fri)
            phone.snooze(fri, hour: false)
            step("S1 snoozed Friday's alert to tomorrow, step 12")
            dumpAlerts()
            let hours = alertHours(phone.find("study for cfp", in: "Study")!.title)
            log("study alerts after snooze: \(hours)")
            expect(hours.contains("3/13 21:00"), "S1: Remind Me Tomorrow should come Sat 9 PM")
            expect(hours.contains("3/15 21:00"), "S1: Monday's 9 PM alert, after DST, at 21:00 local")
            // Cross DST with the alert pending.
            go(2100, 3, 14, hour: 9)
            step("S1 Sun Mar 14 (DST), step 13")
            dumpAlerts()
            let after = alertHours(phone.find("study for cfp", in: "Study")!.title)
            expect(after.first == "3/15 21:00", "S1: after DST the next study alert is Mon 9 PM CDT, got \(after)")
            expect(alertHours(phone.find("Practice exam", in: "Study")!.title).isEmpty
                   || alertHours(phone.find("Practice exam", in: "Study")!.title).allSatisfy { $0.hasSuffix(" 8:00") },
                   "S1: weekend practice exam alerts stay at 8:00 across DST: \(alertHours(phone.find("Practice exam", in: "Study")!.title))")
            phone.checkTodaySurvivesRelaunch("S1 end")
        }

        // ---------------- Scenario 2: a days task made a goal and back, Mar 15 → Mar 27 ----------------
        part(2) {
            go(2100, 3, 15, hour: 20)
            let title = phone.find("study for cfp", in: "Study")!.title
            guard let mon = phone.alerts(for: title).first else { expect(false, "S2: no Monday alert"); return }
            phone.waitFor(mon)
            phone.snooze(mon, hour: true) // Remind Me in 1 Hour: 10 PM
            // Thursday 6 PM, a Custom… alert: practice exam booking.
            phone.setCustomAlert("study for cfp", in: "Study", time: 21 * 60, on: day(2100, 3, 18), at: 18 * 60)
            step("S2 snooze + Custom…, step 1")
            dumpAlerts()
            let before = alertHours(title)
            log("before: \(before)")
            expect(before.contains("3/15 22:00") && before.contains("3/18 18:00"), "S2: snooze at 10 PM and the Custom… on Thu 6 PM pending, got \(before)")

            phone.tick("study for cfp", in: "Study", weekday: 2) // studied Monday
            phone.switchReminders("study for cfp", in: "Study", on: false)
            step("S2 reminders off, step 2")
            expect(phone.alerts(for: title).isEmpty, "S2: reminders off: no alerts, got \(alertHours(title))")

            editGoal("study for cfp", in: "Study", target: 120, kind: .time)
            let goal = phone.find("study for cfp", in: "Study")!
            log("as a 2-hour goal: \(describe(goal))")
            expect(!goal.isDaysTask && goal.usedTime == nil, "S2: as 2 hours a day it's no days task: no time shown")
            expect(goal.timeOfDay == 21 * 60 && goal.alertAt != nil && goal.remindersOff == true, "S2: the time, Custom… and the switch kept underneath")
            step("S2 made 2 hours a day, step 3")
            log("switch shown on the goal? hasOwnAlert \(goal.hasOwnAlert) remindsBeforeExpiry&&date \(s.remindsBeforeExpiry && goal.expiresOn != nil)")

            editGoal("study for cfp", in: "Study", target: 1, kind: .quantity)
            let back = phone.find("study for cfp", in: "Study")!
            log("back to once a day: \(describe(back))")
            log("Monday's amount: as hours \(goal.goalProgress(onWeekday: 2)) min, back \(back.goalProgress(onWeekday: 2))")
            expect(back.isDaysTask && back.usedTime == 21 * 60, "S2: once a day with no unit is a days task again, its 9 PM back")
            step("S2 back to a days task, step 4")
            phone.switchReminders("study for cfp", in: "Study", on: true)
            step("S2 reminders on, step 5")
            dumpAlerts()
            let again = alertHours(title)
            log("after: \(again)")
            expect(again.contains("3/15 22:00"), "S2: the 10 PM snooze back")
            expect(again.contains("3/18 18:00"), "S2: the Custom… Thu 6 PM back")

            // The run goal made a checkbox: does a time she never saw come back?
            changeType("Run", in: "Running", to: .checkbox)
            let runBox = phone.tasks("Running").first { $0.title == "Run" }
            log("run as checkbox: \(runBox.map(describe) ?? "-")")
            expect(runBox?.timeOfDay == nil, "S2: no time on the run checkbox, none was typed")
            changeType("Long run", in: "Running", to: .checkbox)
            let longBox = phone.find("Long run", in: "Running")
            log("long run as checkbox: \(longBox.map(describe) ?? "-")")
            expect(longBox?.timeOfDay == nil, "S2: “at 7am” typed on the goal shouldn't come back unseen")
            step("S2 run goals made checkboxes, step 6")
            phone.moveTo("Run", from: "Running", to: "Study")
            step("S2 moved to Study, step 7")
            phone.moveTo("Run", from: "Study", to: "Running")
            let moved = phone.tasks("Running").first { $0.title == "Run" }
            log("run after Move to… and back: \(moved.map(describe) ?? "-")")
            expect(moved != nil, "S2: run back in Running")
            step("S2 moved back, step 8")
            dumpAlerts()

            go(2100, 3, 22, hour: 7)
            step("S2 Mon Mar 22, step 9")
            dump("Study"); dump("Running"); dumpAlerts()
            phone.checkTodaySurvivesRelaunch("S2 end")
        }

        // ---------------- Scenario 3: days on dated tasks, Sunday weeks, Mar 26 → Apr 2 ----------------
        part(3) {
            go(2100, 3, 26, hour: 16)
            // Typed with a weekday alone: the words say a mode (`saysMode`: a weekday is One-Time),
            // so One-Time into its date's week. Then "by thursday" (a deadline) and the Day row
            // on a Carry Over task, the two ways N3's "stays here" can be reached.
            let lab = phone.pressReturn("submit lab grades thursday", in: "School")
            kept("submit lab grades thursday", lab, "S3 lab grades")
            s.addedElsewhere = nil
            phone.view(weeksAhead: 1)
            let labNext = phone.find("submit lab grades", in: "School")
            phone.viewToday()
            log("lab grades: week \(lab?.weekStart.description ?? "-") here \(phone.find("submit lab grades", in: "School").map(describe) ?? "-") next \(labNext.map(describe) ?? "-")")
            // Pick 4a (2026-12-16): a typed day gone by stays here, Carry Over, dated Apr 1.
            expect(lab?.weekStart == day(2100, 3, 22) && phone.find("submit lab grades", in: "School")?.expiresOn == day(2100, 4, 1), "S3: it stays here, dated Apr 1")
            step("S3 lab grades, step 1")
            let quiz = phone.pressReturn("grade quizzes by thursday", in: "School")
            kept("grade quizzes by thursday", quiz, "S3 quizzes")
            s.addedElsewhere = nil
            log("quizzes: week \(quiz?.weekStart.description ?? "-") here \(phone.find("grade quizzes", in: "School").map(describe) ?? "-")")
            let report = phone.addTyped("Write lab report rubric", in: "School")
            kept("Write lab report rubric", report, "S3 rubric")
            phone.pickDay("Write lab report", in: "School", 5)
            let rub = phone.find("Write lab report", in: "School")
            log("rubric → Thu (gone by): \(rub.map(describe) ?? "gone")")
            expect(rub?.expiresOn == day(2100, 4, 1) && rub?.mode == .carryOver, "S3: Thursday gone by on a Carry Over task: Apr 1, stays here")
            step("S3 rubric Thursday, step 2")
            phone.pickDay("Write lab report", in: "School", 4)
            let rubW = phone.find("Write lab report", in: "School")
            log("rubric → Wed: \(rubW.map(describe) ?? "gone")")
            expect(rubW?.expiresOn == day(2100, 3, 31), "S3: Wednesday on the dated task gives Mar 31 (no day: a later week's date)")
            step("S3 rubric Wednesday, step 3")
            phone.view(weeksAhead: 1)
            phone.pickDay("submit lab grades", in: "School", 4)
            log("lab grades (next week) → Wed: \(phone.find("submit lab grades", in: "School").map(describe) ?? "gone")")
            phone.viewToday()
            step("S3 lab grades Wednesday, step 4")

            let safety = phone.pressReturn("lab safety check every monday", in: "School")
            kept("lab safety check every monday", safety, "S3 safety")
            let safetyPop = s.addedElsewhere != nil
            s.addedElsewhere = nil
            log("safety placed week \(safety?.weekStart.description ?? "-") pop \(safetyPop) here: \(phone.find("lab safety", in: "School").map(describe) ?? "-")")
            let safetyHere = phone.find("lab safety", in: "School") != nil
            if !safetyHere { phone.view(weeksAhead: 1) }
            log("editing in week \(phone.week.startDay)")
            phone.setEveryWeek("lab safety", in: "School", day(2100, 3, 29))
            log("safety Every Week: \(phone.find("lab safety", in: "School").map(describe) ?? "-")")
            step("S3 Every Week, step 5")
            phone.pickDay("lab safety", in: "School", 4)
            let sw = phone.find("lab safety", in: "School")
            log("safety → Wed: \(sw.map(describe) ?? "gone")")
            expect(sw?.dayOfWeek == 4 && sw?.expiresOn.map { s.calendar.component(.weekday, from: $0.date(in: s.calendar)) } == 4, "S3: Every Week moved to Wednesday keeps a Wednesday date")
            phone.viewToday()
            log("this week after: \(phone.tasks("School").filter { $0.title.hasPrefix("Lab safety") }.map(describe))")
            dumpAlerts()
            step("S3 Every Week to Wednesday, step 6")

            let water = phone.pressReturn("water plants every friday", in: "Home")
            kept("water plants every friday", water, "S3 water")
            s.addedElsewhere = nil
            if phone.find("water plants", in: "Home") != nil {
                phone.pickDay("water plants", in: "Home", 4)
                log("water → Wed: \(phone.find("water plants", in: "Home").map(describe) ?? "gone")")
            } else { log("water plants went to next week") }
            step("S3 Repeating to Wednesday, step 4")

            phone.pickDay("Long run", in: "Running", 7)
            log("long run (checkbox now) → Sat: \(phone.find("Long run", in: "Running").map(describe) ?? "gone")")
            step("S3 goal day, step 5")
            dump("School"); dump("Study"); dump("Home"); dumpAlerts()

            // Sat Mar 27: Sunday weeks.
            go(2100, 3, 27, hour: 10)
            phone.setSundayWeeks(true)
            phone.comeBack()
            log("Sunday weeks: week \(phone.week.startDay)")
            dump("School"); dump("Study"); dump("Home"); dumpAlerts()
            expect(phone.find("Write lab report", in: "School")?.expiresOn == day(2100, 3, 31), "S3: the rubric keeps Mar 31 after the switch")
            let st = phone.find("study for cfp", in: "Study")
            expect(st?.goalWeekdays == [2, 3, 4, 5, 6] && st?.usedTime == 21 * 60, "S3: weeknights still Mon–Fri at 9 PM")
            step("S3 Sunday weeks, step 6")
            let r = go(2100, 3, 28, hour: 9)
            dumpRollUp(r)
            dump("School"); dump("Study")
            let st2 = phone.find("study for cfp", in: "Study")
            expect(st2?.goalDaysNeeded == 5, "S3: first Sunday week needs 5 weeknights: \(st2.map(describe) ?? "-")")
            step("S3 first Sunday week, step 7")
            phone.tick("study for cfp", in: "Study", weekday: 1)
            log("Sunday tick: \(phone.find("study for cfp", in: "Study").map(describe) ?? "-")")
            go(2100, 3, 30, hour: 22)
            phone.tick("study for cfp", in: "Study", weekday: 3)
            step("S3 Tue study, step 8")
            go(2100, 4, 2, hour: 8)
            dump("School"); dumpAlerts()
            step("S3 Fri Apr 2, step 9")
            phone.checkTodaySurvivesRelaunch("S3 end")
        }

        // ---------------- Scenario 4: spring break, Apr 2 → Apr 18 ----------------
        part(4) {
            let r = phone.pass(days: 7, hour: 18) // Fri Apr 9, the app not opened since
            dumpRollUp(r)
            log("covers \(r?.weekStart.description ?? "-")…\(r?.throughWeek.description ?? "-") sinceBreak \(r?.isSinceBreak ?? false)")
            dump("School"); dump("Study"); dump("Running"); dumpAlerts()
            step("S4 back Apr 9, step 1")
            if let r {
                for t in ["study for cfp", "run", "submit lab grades", "Write lab report", "grade quizzes", "Lab safety", "gym", "Read"] {
                    let g = r.goals.first { $0.task.title.lowercased().hasPrefix(t.lowercased()) }
                    let left = r.leftBehind.first { $0.task.title.lowercased().hasPrefix(t.lowercased()) }
                    let carried = r.carriedOver.first { $0.task.title.lowercased().hasPrefix(t.lowercased()) }
                    log("  \(t): goal \(g.map { "\($0.task.goalFraction) wk \($0.weekStart?.description ?? "-")" } ?? "-") left \(left.map { describe($0.task) } ?? "-") ranOut \(left.map { r.ranOut.contains($0.id) } ?? false) carried \(carried.map { describe($0.task) } ?? "-")")
                }
            }
            if r?.leftBehind.isEmpty == false {
                let first = r!.leftBehind[0].task.title
                let id = phone.bringFromLastWeek(String(first.prefix(10)), r)
                log("brought \(first): \(phone.week.categories.flatMap(\.tasks).first { $0.id == id }.map(describe) ?? "-")")
                step("S4 brought one back, step 2")
            }
            go(2100, 4, 12, hour: 21)
            step("S4 Mon Apr 12, step 3")
            go(2100, 4, 18, hour: 20)
            step("S4 Sun Apr 18, step 4")
            phone.relaunch()
            step("S4 relaunched, step 5")
            dump("School"); dump("Study"); dump("Running"); dumpAlerts()
            phone.checkTodaySurvivesRelaunch("S4 end")
        }
    }
}

@MainActor @Suite(.serialized)
struct PersonaMarisolTests {
    @Test("S1 Marisol's weeknights set up midweek, Mar 3 → Mar 14")
    func weeknights() { MarisolLife(through: 1).live(1) }

    @Test("S2 Marisol's days task made a goal and back, Mar 15 → Mar 27")
    func goalAndBack() { MarisolLife(through: 2).live(2) }

    @Test("S3 Marisol's days on dated tasks and Sunday weeks, Mar 26 → Apr 2")
    func daysAndSundayWeeks() { MarisolLife(through: 3).live(3) }

    @Test("S4 Marisol away for spring break, Apr 2 → Apr 18")
    func springBreak() { MarisolLife(through: 4).live(4) }

    // MARK: Repros

    @Test("Repro: an Every Week task edited in next week (where a day gone by sent it) keeps a stale copy this week, and its Date Reminder for the old day")
    func reproEveryWeekStaleCopy() {
        let phone = LogicPhone(clock: TestClock(2100, 3, 26, hour: 16, timeZone: "America/Chicago")) // Friday
        let s = phone.store
        s.addCategory(name: "School", symbol: "graduationcap")
        let placed = phone.pressReturn("lab safety check every monday", in: "School")
        let thisWeek = phone.week.startDay
        #expect(placed?.weekStart == DayKey(year: 2100, month: 3, day: 29), "Monday gone by: Repeating goes to next week")
        #expect(phone.find("lab safety", in: "School") == nil, "not in this week yet")
        phone.view(weeksAhead: 1) // the pop-up's Show
        phone.setEveryWeek("lab safety", in: "School", DayKey(year: 2100, month: 3, day: 29)) // Don't Hide, the default
        phone.viewToday()
        let copyHere = phone.find("lab safety", in: "School")
        print("MARISOL repro: after Every Week, this week (\(thisWeek)) has \(copyHere.map { "day \($0.dayOfWeek ?? 0) date \($0.expiresOn?.description ?? "-")" } ?? "none")")
        phone.view(weeksAhead: 1)
        phone.pickDay("lab safety", in: "School", 4) // Wednesday
        let there = phone.find("lab safety", in: "School")
        phone.viewToday()
        let here = phone.find("lab safety", in: "School")
        print("MARISOL repro: next week \(there.map { "day \($0.dayOfWeek ?? 0) date \($0.expiresOn?.description ?? "-")" } ?? "-"), this week \(here.map { "day \($0.dayOfWeek ?? 0) date \($0.expiresOn?.description ?? "-")" } ?? "-")")
        let days = phone.reminders(for: "Lab safety").map(\.day)
        print("MARISOL repro: Date Reminders \(days)")
        #expect(!days.contains(DayKey(year: 2100, month: 3, day: 28)),
                "a Date Reminder on Sun Mar 28 for Mon Mar 29, though the task is now every Wednesday (Mar 31)")
        #expect(here == nil || here?.dayOfWeek == there?.dayOfWeek,
                "this week's copy still says \(here?.dayOfWeek ?? 0) / \(here?.expiresOn?.description ?? "-"), next week's \(there?.dayOfWeek ?? 0) / \(there?.expiresOn?.description ?? "-")")
        phone.pass(days: 2, hour: 8) // Sunday 8 AM, the reminder an hour away
        print("MARISOL repro: Sunday reminders \(phone.reminders(for: "Lab safety").map { "\($0.title) @\($0.day)" })")
        phone.checkToday("Repro every week stale copy")
    }

    @Test("Repro: a Custom… alert on a weeknight days task, once spent, leaves it never alerting again (its 9 PM and bell still shown)")
    func reproCustomSilencesDaysTask() {
        let phone = LogicPhone(clock: TestClock(2100, 3, 15, hour: 20, timeZone: "America/Chicago")) // Monday
        phone.store.addCategory(name: "Study", symbol: "book")
        phone.pressReturn("study for cfp every week night at 9pm", in: "Study")
        #expect(phone.find("study for cfp", in: "Study")?.isDaysTask == true)
        phone.setCustomAlert("study for cfp", in: "Study", time: 21 * 60, on: DayKey(year: 2100, month: 3, day: 18), at: 18 * 60)
        let title = phone.find("study for cfp", in: "Study")!.title
        print("MARISOL repro custom: \(phone.alerts(for: title).map { "\($0.day) \($0.id.prefix(7))" })")
        phone.pass(days: 7, hour: 12) // the next Monday, noon
        let t = phone.find("study for cfp", in: "Study")
        print("MARISOL repro custom later: hasOwnAlert \(t?.hasOwnAlert ?? false) usedTime \(t?.usedTime ?? -1) alerts \(phone.alerts(for: title).map(\.day))")
        #expect(!phone.alerts(for: title).isEmpty, "no 9 PM weeknight alert any more: the Custom… (Thu Mar 18) replaced them and is spent, while the row keeps its 9:00 PM and bell")
        phone.checkToday("Repro custom on a days task")
    }
}
