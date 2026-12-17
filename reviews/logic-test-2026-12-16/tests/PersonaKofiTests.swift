import Testing
import Foundation
@testable import Tasquel

/// Kofi's scenarios for the logic test of 2026-12-16 (the new task field), on the shared
/// harness (`LogicTestDec14Harness.swift` and the five before it).
///
/// Kofi Mensah, 29, freelance brand designer, New York; day one Fri Oct 29, 2100, 10 AM; to
/// Sun Dec 5. His life is one timeline, each event tagged with its scenario: a test plays every
/// event up to its own scenario, the checks on only for its own (as `PriyaDec14Life`).
@MainActor
final class KofiLife {
    let phone = LogicPhone(clock: TestClock(2100, 10, 29, hour: 10, timeZone: "America/New_York"))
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
    func kept(_ typed: String, _ placed: (id: UUID, weekStart: DayKey)?, _ name: String,
              sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.checkKept(typed: typed, placed, name, sourceLocation: sourceLocation) }
    }
    func log(_ text: String) { if live { print("KOFI \(phone.today): \(text)") } }
    func part(_ n: Int, _ body: () -> Void) {
        guard n <= through else { return }
        let was = live
        live = n == through
        body()
        live = was
    }
    func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }

    @discardableResult
    func go(_ y: Int, _ m: Int, _ d: Int, hour: Int = 9) -> WeekRollUp? {
        let days = phone.today.days(to: day(y, m, d))
        precondition(days >= 0)
        return phone.pass(days: days, hour: hour)
    }

    /// The task a placement made, in whatever week it went to.
    func placedTask(_ placed: (id: UUID, weekStart: DayKey)?) -> ChecklistTask? {
        guard let placed else { return nil }
        let week = s.weeks.first { $0.startDay == placed.weekStart } ?? (s.selectedWeek?.startDay == placed.weekStart ? s.selectedWeek : nil)
        return week?.categories.flatMap(\.tasks).first { $0.id == placed.id }
    }

    /// What the three ways are compared on.
    func shape(_ t: ChecklistTask?) -> String {
        guard let t else { return "nothing" }
        let goal = t.taskType == .goal
            ? " goal \(t.goalTarget.map { String($0) } ?? "-") \(t.goalKind) “\(t.goalUnit ?? "")” days:\(t.goalDays.map(String.init) ?? "-") wd:\(t.goalWeekdays.map { "\($0)" } ?? "-")"
            : ""
        let items = t.taskType == .list ? " items:\(t.subtasks.map(\.title))" : ""
        return "“\(t.title)” \(t.taskType) \(t.mode)\(goal)\(items) day:\(t.dayOfWeek.map(String.init) ?? "-") date:\(t.expiresOn.map(\.description) ?? "-") rep:\(t.dateRepeat.map { "\($0)" } ?? "-") time:\(t.timeOfDay.map(String.init) ?? "-")"
    }

    func describe(_ t: ChecklistTask) -> String {
        "\(shape(t)) id:\(t.id.uuidString.prefix(4)) isDay:\(t.dateIsDay == true) used:\(t.usedTime.map(String.init) ?? "-") remOff:\(t.remindersOff == true) carried:\(t.carriedFrom.map { String($0.uuidString.prefix(4)) } ?? "-") due:\(t.isPastDue == true) done:\(t.isCompleted) asksHide:\(t.asksHideUntil == true)"
    }
    func dumpSaved(_ card: String) {
        for w in s.weeks.sorted(by: { $0.startDay < $1.startDay }) {
            let tasks = w.categories.first { $0.name == card }?.tasks ?? []
            log("  saved wk \(w.startDay) \(card)\(w.categories.first { $0.name == card }?.isThisWeekOnly == true ? " (this week only)" : ""): " + (tasks.isEmpty ? "none" : tasks.map(describe).joined(separator: " | ")))
        }
    }
    func dumpRollUp(_ r: WeekRollUp?) {
        guard let r else { log("  Last Week: none"); return }
        func names(_ items: [WeekOverview.Item]) -> String { items.map { "\($0.task.title)[\($0.task.expiresOn.map(\.description) ?? "-")]" }.joined(separator: ", ") }
        log("  Last Week \(r.weekStart)…\(r.throughWeek): done [\(names(r.done))] carried [\(names(r.carriedOver))] left [\(names(r.leftBehind))]")
    }
    func dumpAlerts() {
        log("  reminders: " + s.expiryReminders.map { "\($0.title) @\($0.day)" }.joined(separator: "; "))
        log("  alerts: " + s.timeAlerts.map { "\($0.title) @\($0.day) \($0.moment)" }.joined(separator: "; "))
    }
}

// MARK: - The options panel's Add Task and a type change, as the UI calls them

extension LogicPhone {
    /// The options panel's Add Task (`AddTaskRowCard.addFromOptions`): when the rules read
    /// anything (or List is picked with words in parts), unless Checkbox was picked, the rules'
    /// reading at once (`smartAdd(rulesOnly: true)`: `SmartAddReading.rulesTask` into
    /// `finishSmartAdd`), with the picks; else the words as typed with the picks (`addTask`).
    /// `day`: `.some(n)` a day picked in the Day row. `planDays`: days picked for a days task.
    @discardableResult
    func panelAdd(_ typed: String, in name: String, type pickedType: TaskType? = nil, mode pickedMode: TaskMode? = nil,
                  day pickedDay: Int?? = nil, planDays: [Int]?? = nil) -> (id: UUID, weekStart: DayKey)? {
        let line = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !line.isEmpty else { return nil }
        let reading = SmartAddReading.read(line, today: store.currentDay, firstWeekday: store.firstWeekday,
                                           calendar: store.calendar, defaultMode: defaultMode(name),
                                           inThisWeekOnlyCard: isThisWeekOnly(name))
        guard !line.contains("\n"), SmartAddReading.returnRunsSmartAdd(reading, typed: line, pickedType: pickedType) else {
            return addTyped(line, in: name, type: pickedType ?? .checkbox, mode: pickedMode,
                            day: pickedDay.flatMap { $0 })
        }
        // smartAdd(rulesOnly: true)
        let linked = TaskLink.split(line)
        if let linked, linked.words.isEmpty || TaskLink.split(linked.words) != nil {
            return addTyped(line, in: name, type: pickedType ?? .checkbox, mode: pickedMode)
        }
        let text = AppleIntelligenceTaskParser.correctingTypos(linked?.words ?? line)
        let weekStart = store.selectedWeek?.startDay
        let relativeDate = RelativeDate.find(in: text, today: store.currentDay, firstWeekday: store.firstWeekday, calendar: store.calendar)
            .flatMap { $0.day >= store.currentDay ? $0 : nil }
        let typedDate = relativeDate == nil
            ? TypedDate.withRepeat(TypedDate.find(in: text, earliest: store.currentDay, today: store.currentDay, calendar: store.calendar),
                                   in: text, earliest: store.currentDay, today: store.currentDay)
            : nil
        let words = relativeDate?.titleWithoutDate ?? typedDate?.titleWithoutDate ?? text
        // finishSmartAdd
        var parsed = SmartAddReading.rulesTask(words)
        parsed.link = linked?.link
        parsed.takeCancelPage(from: line)
        let thisWeekOnly = isThisWeekOnly(name)
        let newMode = pickedMode ?? defaultMode(name)
        if let pickedMode {
            parsed.mode = pickedMode
            parsed.keepsMode = true
        } else if thisWeekOnly {
            parsed.mode = newMode
        } else if parsed.mode == .oneTime, !TaskTextHints.saysMode(text, dateRepeats: typedDate?.repeats != nil) {
            parsed.mode = defaultMode(name)
        }
        if parsed.day == nil, parsed.mode != .repeating,
           let date = TaskTextHints.relativeDate(text, today: store.currentDay, calendar: store.calendar) {
            parsed.day = store.calendar.component(.weekday, from: date.date(in: store.calendar))
            parsed.dayWeek = store.weekOfDate(date)
        }
        if let pickedDay {
            parsed.day = pickedDay
            parsed.dayWeek = nil
        }
        if let relative = relativeDate {
            parsed.lastDay = relative.day
            parsed.lastDayIsWeek = relative.isWholeWeek
            parsed.dateRepeat = relative.repeats
            parsed.dateRepeatWeek = relative.repeatWeek
            parsed.dateRepeatDay = relative.repeatDay
            if pickedMode == nil, parsed.mode == .oneTime, !TaskTextHints.saysMode(relative.titleWithoutDate) { parsed.mode = newMode }
        } else if let found = typedDate {
            parsed.takeTypedDate(found, in: text, pickedMode: pickedMode != nil)
        }
        if let date = parsed.lastDay, !parsed.lastDayIsWeek, parsed.dateRepeat == nil,
           TaskTextHints.datesByWeekday(text, weekday: store.calendar.component(.weekday, from: date.date(in: store.calendar))) {
            parsed.dateIsDay = true
        }
        if let date = relativeDate?.day ?? typedDate?.day, let start = weekStart, date < start {
            parsed.dateWeek = store.weekOfDate(date)
        }
        if pickedType == nil {
            let setsWhen = relativeDate != nil || typedDate != nil
                || TaskTextHints.holdsDayOrDate(text, today: store.currentDay, earliest: store.currentDay,
                                                firstWeekday: store.firstWeekday, calendar: store.calendar)
                || TaskTextHints.holdsTimeOfDay(text)
            parsed = TaskTextHints.goalByWhen(parsed, text: text, words: words, setsWhen: setsWhen,
                                              datedApart: relativeDate != nil || typedDate != nil)
            if let pickedMode { parsed.mode = pickedMode }
        }
        if let planDays, pickedType == nil, parsed.type == .goal, parsed.goalPeriod == .day {
            parsed.goalWeekdays = planDays
            if let days = planDays { parsed.goalDays = days.count }
        }
        if let pickedType, parsed.type != pickedType {
            parsed.type = pickedType
            parsed.items = []
            parsed.goalTarget = nil
            parsed.goalStep = nil
            parsed.goalDays = nil
            let words = typedDate?.titleWithoutDate ?? text
            parsed.title = TaskTextHints.cleanTitle(words, fallback: words)
        }
        if pickedType == .list {
            let words = typedDate?.titleWithoutDate ?? text
            let parts = TaskTextHints.clauses(words)
            if parts.count >= 2, !words.contains(":") {
                parsed.type = .list
                parsed.title = parts[0].prefix(1).uppercased() + parts[0].dropFirst()
                parsed.items = Array(parts.dropFirst())
            }
        }
        if let relative = relativeDate { parsed.title = relative.named(parsed.title) }
        if let found = TaskTextHints.timeOfDayFound(text) {
            parsed.timeOfDay = found.minutes
            let named = TaskTextHints.title(parsed.title, withoutTime: found.phrase)
            if !named.isEmpty { parsed.title = named }
        }
        if parsed.type == .list, parsed.mode == .oneTime, pickedMode == nil, !thisWeekOnly { parsed.mode = .carryOver }
        parsed.carryLinksOver(inThisWeekOnlyCard: thisWeekOnly)
        if let found = typedDate, found.isHoliday, parsed.title.range(of: found.phrase, options: .caseInsensitive) == nil {
            parsed.title = TaskTextHints.cleanTitle(text, fallback: text)
        }
        if parsed.title.isEmpty, let found = typedDate { parsed.title = found.titleWithoutDate }
        return store.placeParsedTask(parsed, categoryID: cardID(name), weekStart: weekStart)
    }

    /// Pasted lines (`submitTyped` with more than one line: `TypedLines`, each `addTask`, each
    /// after the one before).
    @discardableResult
    func paste(_ text: String, in name: String) -> [(id: UUID, weekStart: DayKey)] {
        var placed: [(id: UUID, weekStart: DayKey)] = []
        var anchor: UUID?
        for line in text.components(separatedBy: "\n") where !line.trimmingCharacters(in: .whitespaces).isEmpty {
            if let p = addTyped(line, in: name, after: anchor) {
                placed.append(p)
                if p.weekStart == week.startDay { anchor = p.id }
            }
        }
        return placed
    }

    /// The task's options ▸ Type (`TaskOptionsPicker` `onSelectType` → `updateTaskType`).
    func pickType(_ type: TaskType, _ prefix: String, in name: String, exact: Bool = false) {
        guard let t = exact ? tasks(name).first(where: { $0.title == prefix }) : find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        store.updateTaskType(categoryID: cardID(name), taskID: t.id, type: type)
    }

    /// The goal editor's Save Goal with a target (`setGoalTarget`).
    func setTarget(_ target: Double, kind: GoalUnitKind? = nil, unit: String = "", _ prefix: String, in name: String, exact: Bool = false) {
        guard let t = exact ? tasks(name).first(where: { $0.title == prefix }) : find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        store.setGoalTarget(categoryID: cardID(name), taskID: t.id, target: target, kind: kind, unit: unit)
    }

    /// A task by id in the card of that name, in the week given (to delete one put in another week).
    func deleteTask(_ placed: (id: UUID, weekStart: DayKey)?, card name: String) {
        guard let placed else { return }
        let back = week.startDay
        if placed.weekStart != back { store.navigateToDate(placed.weekStart.adding(days: 3).date(in: store.calendar)) }
        if let c = week.categories.first(where: { $0.name == name }) {
            store.deleteTask(categoryID: c.id, taskID: placed.id)
        }
        if placed.weekStart != back { viewToday() }
    }
}

// MARK: - Kofi's timeline

extension KofiLife {
    static let lines = [
        "Read 90 pages", "Buy 3 lemons", "Design 3 logos",
        "Save $500 for taxes", "Save $500 by dec 15", "Pay $120 phone bill on the 3rd",
        "Sketch 2 hours tomorrow", "Run 5 miles at 7am",
        "Packing list for Maine", "Make a list of gifts", "Client list: Acme, Birch, Coda",
    ]

    func play() {
        // 1. One line, three ways (Fri Oct 29 → Mon Nov 1).
        part(1) {
            s.addCategory(name: "Clients", symbol: "person.2")
            s.addCategory(name: "Money", symbol: "dollarsign.circle")
            s.addCategory(name: "Home", symbol: "house")
            s.addCategory(name: "Via Return", symbol: "return")
            s.addCategory(name: "Via Smart", symbol: "sparkles")
            s.addCategory(name: "Via Panel", symbol: "list.bullet")
            step("Kofi, step 1.0 cards")
            for (i, line) in Self.lines.enumerated() {
                let r = phone.pressReturn(line, in: "Via Return")
                step("Kofi 1, line \(i) “\(line)” Return")
                kept(line, r, "Kofi 1, line \(i) Return")
                let m = phone.smartAdd(line, in: "Via Smart")
                step("Kofi 1, line \(i) “\(line)” ✨")
                kept(line, m, "Kofi 1, line \(i) ✨")
                let p = phone.panelAdd(line, in: "Via Panel")
                step("Kofi 1, line \(i) “\(line)” panel")
                kept(line, p, "Kofi 1, line \(i) panel")
                let shapes = [shape(placedTask(r)), shape(placedTask(m)), shape(placedTask(p))]
                log("line “\(line)”: Return \(shapes[0]) wk \(r?.weekStart.description ?? "-") | ✨ \(shapes[1]) | panel \(shapes[2])")
                expect(shapes[0] == shapes[1] && shapes[1] == shapes[2] && r?.weekStart == m?.weekStart && m?.weekStart == p?.weekStart,
                       "Kofi 1, “\(line)”: the three ways differ: Return \(shapes[0]) / ✨ \(shapes[1]) / panel \(shapes[2])")
                // The goal rule's examples (N2, simulator path: no word model, the effort unit alone).
                let t = placedTask(r)
                switch line {
                case "Read 90 pages":
                    expect(t?.taskType == .goal && t?.goalTarget == 90, "“Read 90 pages” is a goal of 90 pages (N2): \(shape(t))")
                case "Buy 3 lemons":
                    expect(t?.taskType == .checkbox && t?.title == "Buy 3 lemons", "“Buy 3 lemons” is plain, as typed (N2): \(shape(t))")
                case "Design 3 logos":
                    expect(t?.taskType == .checkbox && t?.title == "Design 3 logos", "“Design 3 logos” isn't effort (logos are things done once): \(shape(t))")
                case "Save $500 for taxes":
                    expect(t?.taskType == .goal && t?.goalTarget == 500, "“Save $500 for taxes” is a goal of $500 (spec: “Save $150 for the trip”): \(shape(t))")
                case "Packing list for Maine":
                    expect(t?.taskType == .list, "“Packing list for Maine” is a List (N4): \(shape(t))")
                case "Make a list of gifts":
                    expect(t?.taskType != .list, "“Make a list of gifts” isn't a List (N4): \(shape(t))")
                case "Client list: Acme, Birch, Coda":
                    expect(t?.taskType == .list && t?.subtasks.count == 3, "“Client list: …” is a list of 3: \(shape(t))")
                case "Run 5 miles at 7am":
                    expect(t?.taskType != .goal, "“Run 5 miles at 7am”: a time says it's done in one go, not a goal (N1): \(shape(t))")
                    expect(t?.usedTime == 7 * 60, "“Run 5 miles at 7am” keeps its 7 AM: \(shape(t))")
                default: break
                }
                for (placed, card) in [(r, "Via Return"), (m, "Via Smart"), (p, "Via Panel")] {
                    phone.deleteTask(placed, card: card)
                }
                step("Kofi 1, line \(i) deleted")
            }

            // ✨ with a model's answer: a goal with the wrong unit, a renamed name.
            let readModel: (String) -> ParsedTask = { words in
                var t = ParsedTask(title: "Read", type: .goal, mode: .oneTime)
                t.goalTarget = 90
                t.goalKind = .time
                _ = words
                return t
            }
            let rm = phone.smartAdd("Read 90 pages", in: "Via Smart", model: readModel)
            step("Kofi 1, model “Read” 90 minutes")
            kept("Read 90 pages", rm, "Kofi 1, model “Read” 90 minutes")
            let rmT = placedTask(rm)
            log("model wrong unit: \(shape(rmT))")
            expect(rmT?.taskType == .goal && rmT?.goalKind == .custom && rmT?.goalUnit == "pages",
                   "Kofi 1: ✨ with the model's 90 minutes for “Read 90 pages”: the typed unit wins (spec: an amount in its unit wins over the model's): \(shape(rmT))")
            phone.deleteTask(rm, card: "Via Smart")
            let logoModel: (String) -> ParsedTask = { _ in
                var t = ParsedTask(title: "Logo design", type: .goal, mode: .carryOver)
                t.goalTarget = 3
                t.goalKind = .custom
                t.goalUnit = "logos"
                return t
            }
            let lm = phone.smartAdd("Design 3 logos", in: "Via Smart", model: logoModel)
            step("Kofi 1, model “Logo design” goal of 3 logos")
            kept("Design 3 logos", lm, "Kofi 1, model “Logo design”")
            let lmT = placedTask(lm)
            log("model renamed goal: \(shape(lmT))")
            expect(lmT?.taskType != .goal, "Kofi 1: ✨ with the model's goal of 3 logos: the rules' answer is plain (not effort), as the preview and Return say; got \(shape(lmT))")
            phone.deleteTask(lm, card: "Via Smart")
            step("Kofi 1, model tries deleted")

            // Return with Checkbox picked: exactly as typed.
            for line in ["Read 90 pages", "Save $500 by dec 15", "Sketch 2 hours tomorrow", "Packing list for Maine"] {
                let c = phone.pressReturn(line, in: "Via Return", pickedType: .checkbox)
                step("Kofi 1, Checkbox picked “\(line)”")
                let t = placedTask(c)
                expect(t?.title == line && t?.taskType == .checkbox && t?.expiresOn == nil && t?.dayOfWeek == nil,
                       "Kofi 1: “\(line)” with Checkbox picked is added exactly as typed: \(shape(t))")
                phone.deleteTask(c, card: "Via Return")
            }
            // Pasted lines: as typed, each a task.
            let pasted = phone.paste("Read 90 pages\nSend Acme invoice friday", in: "Via Return")
            step("Kofi 1, two lines pasted")
            let pt = pasted.map { placedTask($0) }
            log("pasted: \(pt.map { shape($0) })")
            expect(pt.count == 2 && pt[0]?.title == "Read 90 pages" && pt[0]?.taskType == .checkbox
                   && pt[1]?.title == "Send Acme invoice friday" && pt[1]?.dayOfWeek == nil,
                   "Kofi 1: pasted lines go in as typed: \(pt.map { shape($0) })")
            for p in pasted { phone.deleteTask(p, card: "Via Return") }
            step("Kofi 1, pasted deleted")

            // His own tasks.
            for (line, card) in [("Client list: Acme, Birch, Coda", "Clients"), ("Design 3 logos", "Clients"),
                                 ("Pay $120 phone bill on the 3rd", "Money"), ("Save $500 for taxes", "Money"),
                                 ("Read 90 pages", "Home")] {
                let r = phone.pressReturn(line, in: card)
                step("Kofi 1, his “\(line)”")
                kept(line, r, "Kofi 1, his “\(line)”")
            }
            phone.typeAmount(100, "Save for taxes", in: "Money")
            step("Kofi 1, $100 saved")
            dumpSaved("Money")
            let r1 = go(2100, 11, 1, hour: 8)
            dumpRollUp(r1)
            dumpSaved("Money")
            step("Kofi 1, Mon Nov 1")
            expect(phone.find("Save for taxes", in: "Money")?.goalIsComplete == false,
                   "Kofi 1: the taxes goal carries over unmet")
        }

        // 2. A day gone by on new tasks (Wed Nov 3 → Sun Nov 14).
        part(2) {
            go(2100, 11, 3, hour: 10)
            step("Kofi 2, step 0 Wed Nov 3")
            let nextMon = day(2100, 11, 8)
            // a. Return "send acme invoice monday": next Monday's date, stays here, carries, no pop-up.
            let a = phone.pressReturn("send acme invoice monday", in: "Clients")
            step("Kofi 2, step a invoice monday")
            kept("send acme invoice monday", a, "Kofi 2, step a")
            let at = placedTask(a)
            log("a: \(shape(at)) wk \(a?.weekStart.description ?? "-")")
            expect(a?.weekStart == phone.week.startDay, "Kofi 2a: a day gone by stays in this week (no pop-up): went to \(a?.weekStart.description ?? "-")")
            expect(at?.expiresOn == nextMon && at?.mode == .carryOver, "Kofi 2a: dated next Monday, carrying over: \(shape(at))")
            // b. The same with One-Time picked (panel): into its date's week.
            let b = phone.panelAdd("send birch invoice monday", in: "Clients", mode: .oneTime)
            step("Kofi 2, step b One-Time invoice monday")
            let bt = placedTask(b)
            log("b: \(shape(bt)) wk \(b?.weekStart.description ?? "-")")
            expect(b?.weekStart == nextMon && bt?.expiresOn == nextMon && bt?.mode == .oneTime,
                   "Kofi 2b: One-Time goes to its date's week: \(shape(bt)) wk \(b?.weekStart.description ?? "-")")
            // b2. One-Time by Return with the words ("just once"? no: pick through addTyped is plain) — the
            //     panel with One-Time and Checkbox picked: words as typed with the picks and the day picked.
            let b2 = phone.panelAdd("Coda kickoff call", in: "Clients", type: .checkbox, mode: .oneTime, day: .some(2))
            step("Kofi 2, step b2 Coda kickoff, Checkbox One-Time Monday picked")
            let b2t = placedTask(b2)
            log("b2: \(shape(b2t)) wk \(b2?.weekStart.description ?? "-")")
            expect(b2?.weekStart == nextMon && b2t?.expiresOn == nextMon, "Kofi 2b2: Monday picked on a Wednesday, One-Time: next Monday's week: \(shape(b2t)) wk \(b2?.weekStart.description ?? "-")")
            // c. "Repeating: team standup monday": next week, with the pop-up.
            let c = phone.pressReturn("Repeating: team standup monday", in: "Clients")
            step("Kofi 2, step c repeating standup")
            kept("Repeating: team standup monday", c, "Kofi 2, step c")
            let ct = placedTask(c)
            log("c: \(shape(ct)) wk \(c?.weekStart.description ?? "-")")
            let c2 = phone.panelAdd("team standup monday", in: "Home", mode: .repeating)
            step("Kofi 2, step c2 standup, Repeating picked")
            let c2t = placedTask(c2)
            log("c2: \(shape(c2t)) wk \(c2?.weekStart.description ?? "-")")
            expect(c2?.weekStart == nextMon && c2t?.mode == .repeating && c2t?.dayOfWeek == 2,
                   "Kofi 2c2: a Repeating task on a day gone by goes to next week (pop-up): \(shape(c2t)) wk \(c2?.weekStart.description ?? "-")")
            // d. A goal with a day gone by.
            let d = phone.pressReturn("Read 50 pages monday", in: "Home")
            step("Kofi 2, step d goal monday")
            kept("Read 50 pages monday", d, "Kofi 2, step d")
            let dt = placedTask(d)
            log("d: \(shape(dt)) wk \(d?.weekStart.description ?? "-")")
            let d2 = phone.panelAdd("Read 50 pages monday", in: "Home", type: .goal)
            step("Kofi 2, step d2 goal picked, monday")
            let d2t = placedTask(d2)
            log("d2: \(shape(d2t)) wk \(d2?.weekStart.description ?? "-")")
            // e. With a time: its alert next Monday.
            let e = phone.pressReturn("call birch monday 3pm", in: "Clients")
            step("Kofi 2, step e call birch monday 3pm")
            kept("call birch monday 3pm", e, "Kofi 2, step e")
            let et = placedTask(e)
            log("e: \(shape(et)) wk \(e?.weekStart.description ?? "-")")
            let birch = phone.alerts(for: et?.title ?? "call birch")
            log("e alerts: \(birch.map { "\($0.day) \($0.moment)" })")
            expect(et?.expiresOn == nextMon && et?.usedTime == 15 * 60, "Kofi 2e: dated next Monday at 3 PM: \(shape(et))")
            expect(birch.contains { $0.day == nextMon }, "Kofi 2e: its alert comes next Monday: \(birch.map { "\($0.day)" })")
            expect(!birch.contains { $0.day < nextMon }, "Kofi 2e: no alert before its date (it stays in this week): \(birch.map { "\($0.day)" })")
            // f. Date Reminders on.
            s.setRemindsBeforeExpiry(true)
            step("Kofi 2, step f Date Reminders on")
            dumpAlerts()
            // Thu, Fri; Sat; Sun Nov 7 (DST ends at 2 AM).
            go(2100, 11, 4, hour: 9)
            step("Kofi 2, step g Thu Nov 4")
            go(2100, 11, 7, hour: 9)
            step("Kofi 2, step h Sun Nov 7 (DST)")
            dumpAlerts()
            let nov7 = phone.alerts(for: et?.title ?? "call birch").map(\.moment)
            log("birch alert moments after DST: \(nov7)")
            for alert in phone.alerts(for: et?.title ?? "call birch") where alert.day == nextMon {
                let h = s.calendar.component(.hour, from: alert.moment)
                expect(h == 15, "Kofi 2h: Birch's alert is at 3 PM after DST: \(h)")
            }
            // Rollover: Mon Nov 8.
            let r = go(2100, 11, 8, hour: 8)
            dumpRollUp(r)
            step("Kofi 2, step i Mon Nov 8")
            dumpSaved("Clients")
            dumpSaved("Home")
            for title in ["send acme invoice", "call birch", "team standup", "Coda kickoff"] {
                let n = phone.tasks("Clients").filter { $0.title.lowercased().hasPrefix(title.lowercased()) }.count
                log("Clients “\(title)”: \(n)")
            }
            let acme = phone.tasks("Clients").filter { $0.title.lowercased().hasPrefix("send acme invoice") }
            expect(acme.count == 1 && acme.first?.expiresOn == nextMon, "Kofi 2i: one Acme invoice, on today's date: \(acme.map(describe))")
            let birchHere = phone.tasks("Clients").filter { $0.title.lowercased().hasPrefix("call birch") }
            expect(birchHere.count == 1, "Kofi 2i: one Birch call: \(birchHere.map(describe))")
            let birchB = phone.tasks("Clients").filter { $0.title.lowercased().hasPrefix("send birch invoice") }
            expect(birchB.count == 1, "Kofi 2i: one One-Time Birch invoice in its week: \(birchB.map(describe))")
            let standups = phone.tasks("Home").filter { $0.title.lowercased().hasPrefix("team standup") }
            expect(standups.count == 1, "Kofi 2i: one standup in Home: \(standups.map(describe))")
            expect(r.map { !$0.leftBehind.contains { $0.task.title.lowercased().hasPrefix("send acme") } } ?? true,
                   "Kofi 2i: Last Week doesn't list the Acme invoice as left behind (it carried)")
            phone.tick("send acme invoice", in: "Clients")
            step("Kofi 2, step j invoice sent")
            go(2100, 11, 10, hour: 9)
            step("Kofi 2, step k Wed Nov 10")
            go(2100, 11, 14, hour: 9)
            step("Kofi 2, step l Sun Nov 14")
        }

        // 3. Goals and times from typed words (Sun Nov 14 → Thu Nov 25).
        part(3) {
            go(2100, 11, 14, hour: 10)
            let a = phone.smartAdd("run 15 miles a week at 9am", in: "Home")
            step("Kofi 3, step a ✨ run 15 miles a week at 9am")
            kept("run 15 miles a week at 9am", a, "Kofi 3, step a")
            let at = placedTask(a)
            log("a: \(describe(at!))")
            expect(at?.taskType == .goal && at?.timeOfDay == nil, "Kofi 3a: the goal saves no time (N1): \(at.map(describe) ?? "-")")
            let b = phone.smartAdd("Run 15 miles at 9am", in: "Home")
            step("Kofi 3, step b ✨ Run 15 miles at 9am")
            kept("Run 15 miles at 9am", b, "Kofi 3, step b")
            let bt = placedTask(b)
            log("b: \(describe(bt!))")
            expect(bt?.taskType != .goal && bt?.usedTime == 9 * 60, "Kofi 3b: not a goal, at 9 AM: \(bt.map(describe) ?? "-")")
            // The same lines through the panel and Return.
            let a2 = phone.panelAdd("bike 40 miles a week at 7am", in: "Home")
            step("Kofi 3, step a2 panel bike 40 miles a week at 7am")
            log("a2: \(placedTask(a2).map(describe) ?? "-")")
            expect(placedTask(a2)?.timeOfDay == nil, "Kofi 3a2: the panel's goal saves no time")
            // Type changes: goal → checkbox → list → goal; checkbox → goal → checkbox.
            let alertsBefore = s.timeAlerts.count
            phone.pickType(.checkbox, "Run", in: "Home", exact: true)
            step("Kofi 3, step c run goal → checkbox")
            let c = phone.tasks("Home").first { $0.title == "Run" }
            log("c: \(c.map(describe) ?? "-")")
            expect(c?.usedTime == nil, "Kofi 3c: the goal made a checkbox shows no time he never saw (T1): \(c.map(describe) ?? "-")")
            phone.pickType(.list, "Run", in: "Home", exact: true)
            step("Kofi 3, step d run → list")
            phone.pickType(.goal, "Run", in: "Home", exact: true)
            phone.setTarget(15, kind: .custom, unit: "miles", "Run", in: "Home", exact: true)
            step("Kofi 3, step e run → goal again, 15 miles")
            log("e: \(phone.tasks("Home").first { $0.title == "Run" }.map(describe) ?? "-")")
            phone.pickType(.goal, "Run 15 miles", in: "Home")
            step("Kofi 3, step f Run 15 miles at 9am → goal")
            let f = phone.find("Run 15 miles", in: "Home")
            log("f: \(f.map(describe) ?? "-") alerts: \(phone.alerts(for: f?.title ?? "").map(\.day))")
            expect(f?.usedTime == nil && phone.alerts(for: f?.title ?? "").isEmpty, "Kofi 3f: as a goal, no time or alert")
            phone.pickType(.checkbox, "Run 15 miles", in: "Home")
            step("Kofi 3, step g → checkbox again")
            let g = phone.find("Run 15 miles", in: "Home")
            log("g: \(g.map(describe) ?? "-") alerts: \(phone.alerts(for: g?.title ?? "").map(\.day)) (before \(alertsBefore))")
            expect(g?.usedTime == 9 * 60, "Kofi 3g: a checkbox again, its 9 AM is back (spec): \(g.map(describe) ?? "-")")
            // A days task keeps its time.
            let h = phone.pressReturn("portfolio review weeknights at 9pm", in: "Clients")
            step("Kofi 3, step h weeknights at 9pm")
            kept("portfolio review weeknights at 9pm", h, "Kofi 3, step h")
            log("h: \(placedTask(h).map(describe) ?? "-") open \(placedTask(h)?.goalOpenWeekdays.map { "\($0)" } ?? "-")")

            // Thanksgiving card, just this week (Mon Nov 22).
            go(2100, 11, 22, hour: 19)
            step("Kofi 3, step i Mon Nov 22")
            s.addCategory(name: "Thanksgiving", symbol: "leaf")
            s.setCategoryThisWeekOnly(phone.cardID("Thanksgiving"), true)
            step("Kofi 3, step j Thanksgiving card, just this week")
            expect(phone.isThisWeekOnly("Thanksgiving"), "Kofi 3j: the card is Just this week")
            for line in ["Bake 40 cupcakes", "Prep 3 hours wednesday", "Brine turkey 24 hours", "Grocery list: turkey, cranberries, stuffing",
                         "Read 20 pages of the menu book"] {
                let p = phone.pressReturn(line, in: "Thanksgiving")
                step("Kofi 3, Thanksgiving “\(line)”")
                kept(line, p, "Kofi 3, Thanksgiving “\(line)”")
                let t = placedTask(p)
                log("TG “\(line)”: \(t.map(describe) ?? "-") wk \(p?.weekStart.description ?? "-")")
                expect(t?.mode == .oneTime, "Kofi 3: “\(line)” in the Just this week card stays One-Time: \(t.map(describe) ?? "-")")
                expect(phone.isThisWeekOnly("Thanksgiving"), "Kofi 3: after “\(line)” the Thanksgiving card is still Just this week")
            }
            let pg = phone.panelAdd("Prep 3 hours tuesday", in: "Thanksgiving")
            step("Kofi 3, Thanksgiving panel Prep 3 hours tuesday")
            log("TG panel: \(placedTask(pg).map(describe) ?? "-")")
            let bt2 = phone.smartAdd("Brine turkey 24 hours", in: "Thanksgiving")
            step("Kofi 3, Thanksgiving ✨ Brine turkey 24 hours")
            log("TG ✨ brine: \(placedTask(bt2).map(describe) ?? "-")")
            expect(phone.isThisWeekOnly("Thanksgiving"), "Kofi 3: the card is still Just this week after the panel and ✨")
            dumpSaved("Thanksgiving")
            go(2100, 11, 24, hour: 18)
            step("Kofi 3, step k Wed Nov 24")
        }

        // 4. Bills and deadlines (Thu Nov 25 → Sun Dec 5).
        part(4) {
            go(2100, 11, 25, hour: 8)
            step("Kofi 4, step 0 Thanksgiving morning")
            let rent = phone.pressReturn("Pay rent 1st of every month", in: "Money")
            step("Kofi 4, step a rent")
            kept("Pay rent 1st of every month", rent, "Kofi 4, step a")
            log("rent: \(placedTask(rent).map(describe) ?? "-") wk \(rent?.weekStart.description ?? "-")")
            expect(placedTask(rent)?.taskType != .goal, "Kofi 4a: rent is not a goal (the ordinal is a day): \(placedTask(rent).map(describe) ?? "-")")
            let save = phone.pressReturn("Save $1,200 for rent by dec 1", in: "Money")
            step("Kofi 4, step b save by dec 1")
            kept("Save $1,200 for rent by dec 1", save, "Kofi 4, step b")
            log("save: \(placedTask(save).map(describe) ?? "-") wk \(save?.weekStart.description ?? "-")")
            let save2 = phone.panelAdd("Save $1,200 for rent by dec 1", in: "Home")
            step("Kofi 4, step b2 panel save")
            log("save panel: \(placedTask(save2).map(describe) ?? "-")")
            expect(shape(placedTask(save)).replacingOccurrences(of: "Money", with: "") == shape(placedTask(save2)),
                   "Kofi 4b: Return and the panel agree: \(shape(placedTask(save))) / \(shape(placedTask(save2)))")
            phone.deleteTask(save2, card: "Home")
            // Holiday words against a weekday.
            let p1 = phone.pressReturn("pies thursday", in: "Home")
            step("Kofi 4, step c pies thursday")
            kept("pies thursday", p1, "Kofi 4, step c")
            log("pies thursday: \(placedTask(p1).map(describe) ?? "-") wk \(p1?.weekStart.description ?? "-")")
            expect(placedTask(p1)?.expiresOn == day(2100, 11, 25), "Kofi 4c: “pies thursday” on Thanksgiving is today: \(placedTask(p1).map(describe) ?? "-")")
            let p2 = phone.pressReturn("pies thanksgiving", in: "Home")
            step("Kofi 4, step d pies thanksgiving")
            kept("pies thanksgiving", p2, "Kofi 4, step d")
            log("pies thanksgiving: \(placedTask(p2).map(describe) ?? "-") wk \(p2?.weekStart.description ?? "-")")
            let p3 = phone.pressReturn("Chen 2 pies thursday", in: "Home")
            step("Kofi 4, step e Chen 2 pies thursday")
            kept("Chen 2 pies thursday", p3, "Kofi 4, step e")
            log("Chen pies: \(placedTask(p3).map(describe) ?? "-")")
            // Save toward rent (only if it's a goal).
            if phone.find("Save for rent", in: "Money")?.taskType == .goal {
                phone.typeAmount(600, "Save for rent", in: "Money")
            }
            step("Kofi 4, step f $600 saved")
            go(2100, 11, 29, hour: 9)
            step("Kofi 4, step g Mon Nov 29")
            dumpSaved("Money")
            go(2100, 12, 1, hour: 9)
            step("Kofi 4, step h Wed Dec 1 rent due")
            dumpAlerts()
            // Pays late: Fri Dec 3.
            let r = go(2100, 12, 3, hour: 20)
            _ = r
            step("Kofi 4, step i Fri Dec 3")
            dumpSaved("Money")
            phone.tick("Pay rent", in: "Money")
            step("Kofi 4, step j rent paid late")
            if let sv = phone.find("Save for rent", in: "Money"), sv.taskType == .goal { phone.typeAmount(600, "Save for rent", in: "Money") }
            else { phone.tick("Save for rent", in: "Money") }
            step("Kofi 4, step k savings met late")
            dumpSaved("Money")
            let phoneBills = phone.tasks("Money").filter { $0.title.lowercased().contains("phone bill") }
            log("phone bills shown Dec 3: \(phoneBills.map(describe))")
            go(2100, 12, 5, hour: 21)
            step("Kofi 4, step l Sun Dec 5")
            dumpSaved("Money")
            phone.relaunch()
            step("Kofi 4, step m relaunch")
            let rents = phone.tasks("Money").filter { $0.title.lowercased().hasPrefix("pay rent") }
            log("rents after relaunch: \(rents.map(describe))")
        }
    }
}

@MainActor @Suite(.serialized)
struct PersonaKofiTests {
    func run(_ n: Int, sourceLocation: SourceLocation = #_sourceLocation) {
        let life = KofiLife(through: n)
        life.play()
        life.live = true
        life.phone.checkTodaySurvivesRelaunch("Kofi \(n), end", sourceLocation: sourceLocation)
    }

    @Test("Kofi 1: one line, three ways") func oneLineThreeWays() { run(1) }
    @Test("Kofi 2: a day gone by on new tasks") func dayGoneBy() { run(2) }
    @Test("Kofi 3: goals and times from typed words") func goalsAndTimes() { run(3) }
    @Test("Kofi 4: bills and deadlines") func billsAndDeadlines() { run(4) }

    // MARK: Probes (logged, the facts for the report)

    @Test("Kofi probe: day gone by, typed vs picked; prices and measures")
    func probes() {
        let p = LogicPhone(clock: TestClock(2100, 11, 3, hour: 10, timeZone: "America/New_York"))
        p.store.addCategory(name: "Clients", symbol: "person.2")
        p.store.addCategory(name: "Home", symbol: "house")
        func show(_ label: String, _ placed: (id: UUID, weekStart: DayKey)?) {
            let w = p.store.weeks.first { $0.startDay == placed?.weekStart }
            let t = w?.categories.flatMap(\.tasks).first { $0.id == placed?.id }
            print("KOFIPROBE \(label): wk \(placed?.weekStart.description ?? "-") “\(t?.title ?? "-")” \(t.map { "\($0.taskType) \($0.mode) day:\($0.dayOfWeek.map(String.init) ?? "-") date:\($0.expiresOn?.description ?? "-") goal:\($0.goalTarget.map { String($0) } ?? "-") \($0.goalKind) \($0.goalUnit ?? "") rep:\($0.dateRepeat.map { "\($0)" } ?? "-")" } ?? "")")
            p.checkToday("probe \(label)")
        }
        show("Return send acme invoice monday", p.pressReturn("send acme invoice monday", in: "Clients"))
        show("Return send acme invoice on monday", p.pressReturn("send acme invoice on monday", in: "Clients"))
        show("Return send acme invoice by monday", p.pressReturn("send acme invoice by monday", in: "Clients"))
        show("Return send acme invoice due monday", p.pressReturn("send acme invoice due monday", in: "Clients"))
        show("panel send acme invoice monday", p.panelAdd("send acme invoice monday 2", in: "Clients"))
        show("panel Coda kickoff, Monday picked", p.panelAdd("Coda kickoff call", in: "Clients", day: .some(2)))
        show("panel Coda review, Monday picked, Carry Over picked", p.panelAdd("Coda review", in: "Clients", mode: .carryOver, day: .some(2)))
        show("panel invoice monday, Carry Over picked", p.panelAdd("send birch invoice monday", in: "Clients", mode: .carryOver))
        for line in ["Buy 2 lbs coffee", "Order 5 kg rice", "Pay $40 to the cleaner", "Send $200 to mom", "Drink 3 cups of coffee",
                     "Pay $120 phone bill", "Save $1,200 for rent", "Save $1,200 for rent by dec 1", "Save $500 by dec 15",
                     "Brine turkey 24 hours", "Bake 40 cupcakes", "Invoice Acme $2,400", "Earn $3,000 this month", "Charge Birch $800",
                     "Repeating: team standup monday", "team standup every monday", "Dog list", "Weeknight dinner ideas"] {
            show("Return \(line)", p.pressReturn(line, in: "Home"))
        }
        print("KOFIPROBE wordModel \(ActionWords.hasWordModel)")
    }

    // MARK: Repros

    @Test("Repro: a deadline goal typed for a later week leaves this week (“Save $500 by dec 15”)")
    func reproDeadlineGoalLeaves() {
        let p = LogicPhone(clock: TestClock(2100, 10, 29, hour: 10, timeZone: "America/New_York"))
        p.store.addCategory(name: "Money", symbol: "dollarsign.circle")
        let placed = p.pressReturn("Save $500 by dec 15", in: "Money")
        // CLAUDE.md, goalByWhen: "a deadline: a one-time goal until then; a date in a later week
        // carries it over until then (`dateMode`), so it doesn't wait in that week"; and a new
        // task's date is "by then" (NewTaskDatesStayTests).
        #expect(placed?.weekStart == p.week.startDay, "went to the week of \(placed?.weekStart.description ?? "-")")
        #expect(p.tasks("Money").contains { $0.id == placed?.id }, "not in this week's Money card")
    }

    @Test("Repro: a typed weekday gone by goes to next week with the pop-up (“send acme invoice monday” on a Wednesday)")
    func reproTypedDayGoneBy() {
        let p = LogicPhone(clock: TestClock(2100, 11, 3, hour: 10, timeZone: "America/New_York"))
        p.store.addCategory(name: "Clients", symbol: "person.2")
        let typed = p.pressReturn("send acme invoice monday", in: "Clients")
        // N3: a task that isn't Repeating, given a weekday that's gone by, gets next week's date
        // and stays in this week, carrying over, with no pop-up. The Day picked in the options does.
        let picked = p.panelAdd("Coda kickoff call", in: "Clients", day: .some(2))
        #expect(picked?.weekStart == p.week.startDay, "the picked Monday stays (the UI test's path)")
        #expect(typed?.weekStart == p.week.startDay, "the typed Monday went to the week of \(typed?.weekStart.description ?? "-")")
    }

    @Test("Repro: “Save $1,200 for rent by dec 1” is a monthly bill, not a savings goal")
    func reproSaveForRent() {
        let p = LogicPhone(clock: TestClock(2100, 11, 25, hour: 8, timeZone: "America/New_York"))
        p.store.addCategory(name: "Money", symbol: "dollarsign.circle")
        let placed = p.pressReturn("Save $1,200 for rent by dec 1", in: "Money")
        let t = placed.flatMap { pl in p.store.weeks.first { $0.startDay == pl.weekStart }?.categories.flatMap(\.tasks).first { $0.id == pl.id } }
        // N2: a verb first and $ is a goal ("Save $150 for the trip"); with a deadline, a one-time goal.
        #expect(t?.taskType == .goal && t?.goalTarget == 1200, "became \(t.map { "\($0.taskType) “\($0.title)”" } ?? "-")")
        #expect(t?.dateRepeat == nil, "a monthly repeat he never typed: \(t?.dateRepeat.map { "\($0)" } ?? "-")")
    }

    @Test("Repro: a payment or a purchase by measure is a goal, its amount gone from the name (“Pay $40 to the cleaner”, “Buy 2 lbs coffee”)")
    func reproPaymentIsAGoal() {
        let p = LogicPhone(clock: TestClock(2100, 11, 3, hour: 10, timeZone: "America/New_York"))
        p.store.addCategory(name: "Home", symbol: "house")
        for line in ["Pay $40 to the cleaner", "Send $200 to mom", "Buy 2 lbs coffee"] {
            for model in [true, false] {
                print("KOFIPROBE isAmountToDo(wordModel: \(model)) “\(line)”: \(ActionWords.isAmountToDo(line, kind: .custom, unit: line.contains("$") ? "dollars" : "lbs", wordModel: model))")
            }
            let placed = p.pressReturn(line, in: "Home")
            let t = p.tasks("Home").first { $0.id == placed?.id }
            // N2's line: "Buy 3 lemons" is plain, bought in one go; a payment is done in one go
            // too, and a price isn't a goal (`isPriceOrTimeSpan`). The words stay in the name.
            #expect(t?.taskType == .checkbox && t?.title == line, "“\(line)” became a \(t.map { "\($0.taskType) “\($0.title)” of \($0.goalTarget ?? 0)" } ?? "-")")
            p.checkToday("payment \(line)")
        }
    }
}
