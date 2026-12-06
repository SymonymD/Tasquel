//
//  PersonaProofTests.swift
//  TasquelTests
//
//  /logic-test, 2026-11-29, on Tasquel 1.2 (release-1.2 at 8fd396f, build 16).
//  Proof's phone: the store on throwaway data with a fake clock, the app's own new-day and
//  relaunch steps, the add row's two ways of adding (Return and Smart Add, rules only), and
//  the invariants checked after every step. The harness is shared by every tester: don't
//  change it. Add your scenarios in `PersonaProofTests` at the bottom.
//

import Testing
import Foundation
@testable import Tasquel

/// Proof's phone: one store on one folder and defaults suite, with the clock they live by.
@MainActor
final class ProofPhone {
    let directory: URL
    let defaults: UserDefaults
    let clock: TestClock
    private(set) var store: ChecklistStore
    /// The Last Week sheet that opened by itself on the latest new week (`takeRollUpForNewWeek`).
    private(set) var lastRollUp: WeekRollUp?

    /// Day one: noon on Wednesday 2099-03-04 in New York (its week starts Mon 2099-03-02),
    /// unless a scenario needs another (`TestClock(y, m, d, hour:, timeZone:)`).
    init(clock: TestClock = TestClock(2099, 3, 4)) {
        directory = FileManager.default.temporaryDirectory.appending(path: "Proof-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defaults = UserDefaults(suiteName: "Proof-\(UUID().uuidString)")!
        self.clock = clock
        store = Self.makeStore(directory: directory, defaults: defaults, clock: clock)
        // (A first launch shows the welcome, so Last Week doesn't open: `openRollUpIfNewWeek`.)
    }

    /// As the project's tests make one. `linkNamer` stays nil: a test store never goes online.
    static func makeStore(directory: URL, defaults: UserDefaults, clock: TestClock) -> ChecklistStore {
        ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
    }

    // MARK: Time, as the app lives it

    /// Days go by, and Proof opens the app (away more than 15 minutes): it shows today's week
    /// (`returnToCurrentWeekIfAway`: `navigateToDate`, which creates a new week, catches saved
    /// ones up, places dates that repeat and takes out what ran out), and on a new week's first
    /// open, Last Week opens by itself (`openRollUpIfNewWeek`). Returns that sheet, if it opened.
    /// Forward only: a phone can't go back.
    @discardableResult
    func pass(days: Int, hour: Int? = nil) -> WeekRollUp? {
        precondition(days >= 0, "time only goes forward")
        clock.now = clock.calendar.date(byAdding: .day, value: days, to: clock.now)!
        if let hour { clock.now = clock.calendar.date(bySettingHour: hour, minute: 0, second: 0, of: clock.now)! }
        return comeBack()
    }

    /// Back in the app after a while away, the same day.
    @discardableResult
    func comeBack() -> WeekRollUp? {
        store.navigateToDate(clock.now)
        return opens()
    }

    /// Flies to another time zone (the phone's clock follows), then opens the app.
    @discardableResult
    func fly(to timeZone: String) -> WeekRollUp? {
        clock.calendar.timeZone = TimeZone(identifier: timeZone)!
        return comeBack()
    }

    /// The app is closed and opened again on the same data, the same moment.
    @discardableResult
    func relaunch() -> WeekRollUp? {
        store = Self.makeStore(directory: directory, defaults: defaults, clock: clock)
        return opens()
    }

    private func opens() -> WeekRollUp? {
        guard store.persistenceError == nil, let week = store.selectedWeek, store.isCurrentWeek(week),
              let rollUp = store.takeRollUpForNewWeek() else { return nil }
        lastRollUp = rollUp
        return rollUp
    }

    // MARK: Looking around

    var week: Week { store.selectedWeek! }
    var today: DayKey { store.currentDay }
    func card(_ name: String) -> Tasquel.Category { week.categories.first { $0.name == name }! }
    func hasCard(_ name: String) -> Bool { week.categories.contains { $0.name == name } }
    func cardID(_ name: String) -> UUID { card(name).id }
    func tasks(_ name: String) -> [ChecklistTask] { week.categories.first { $0.name == name }?.tasks ?? [] }
    func task(_ title: String, in name: String) -> ChecklistTask? { tasks(name).first { $0.title == title } }
    /// Pages to the week `offset` weeks from today's (the day strip's swipe or the drop-down).
    func view(weeksAhead offset: Int) { store.navigateToDate(clock.weeks(offset, from: clock.now)) }
    func viewToday() { store.navigateToDate(clock.now) }
    /// The week the date is in.
    func view(_ day: DayKey) { store.navigateToDate(day.date(in: store.calendar)) }
    func day(_ year: Int, _ month: Int, _ day: Int) -> DayKey { DayKey(year: year, month: month, day: day) }
    func isThisWeekOnly(_ name: String) -> Bool { card(name).isThisWeekOnly }
    /// The add row's mode when none is picked (`AddTaskRowCard.defaultMode`).
    func defaultMode(_ name: String) -> TaskMode { isThisWeekOnly(name) ? .oneTime : .carryOver }

    // MARK: Adding, as the add row does

    /// Typed and Return, as `submitTyped` does: one line with a day or a date goes to Smart
    /// Add; anything else is added as typed (`addTask`).
    @discardableResult
    func pressReturn(_ text: String, in name: String, dayFilter: Int? = nil) -> (id: UUID, weekStart: DayKey)? {
        let line = text.trimmingCharacters(in: .whitespaces)
        if !line.contains("\n"),
           TaskTextHints.holdsDayOrDate(AppleIntelligenceTaskParser.correctingTypos(line), today: store.currentDay,
                                        earliest: store.earliestExpiry, firstWeekday: store.firstWeekday, calendar: store.calendar) {
            return smartAdd(line, in: name, dayFilter: dayFilter)
        }
        return addTyped(line, in: name, dayFilter: dayFilter)
    }

    /// Added exactly as typed (`AddTaskRowCard.addTask`), with what was picked in the options
    /// popup for this task: a type, a mode, a day, a date (as a day or a whole week) and its
    /// repeat. Nil picks are the add row's defaults. `dayFilter` is the day strip's day.
    /// (The real add row also keeps a picked type and mode for the card's next tasks while the
    /// app is open; here, pass them each time you mean them.)
    @discardableResult
    func addTyped(_ text: String, in name: String, type: TaskType = .checkbox, mode picked: TaskMode? = nil,
                  day pickedDay: Int? = nil, date: DayKey? = nil, wholeWeek: Bool = false, repeats: DateRepeat? = nil,
                  dayFilter: Int? = nil) -> (id: UUID, weekStart: DayKey)? {
        let words = text.trimmingCharacters(in: .whitespaces)
        guard !words.isEmpty else { return nil }
        let mode = picked ?? defaultMode(name)
        let all = TaskLink.splitAll(words)
        var task: ParsedTask
        if all.links.count >= 2 {
            task = ParsedTask(title: all.words.isEmpty ? TaskLink.listName(all.links) : all.words, type: .list, mode: mode)
            task.items = all.links.map(TaskLink.name(for:))
            task.itemLinks = all.links
        } else {
            let link = all.links.first
            task = ParsedTask(title: link.map { all.words.isEmpty ? TaskLink.name(for: $0) : all.words } ?? words, type: type, mode: mode)
            task.link = link
        }
        // The day: one picked, else what picking the date did (`pickDate`), else the strip's.
        var addDay = pickedDay ?? dayFilter
        if pickedDay == nil, let date {
            if let weekday = ChecklistTask.dateWeekday(date, wholeWeek: wholeWeek, weekStart: week.startDay, calendar: store.calendar) {
                addDay = weekday
            } else if mode != .repeating {
                addDay = dayFilter
            }
        }
        task.day = addDay
        task.lastDay = date
        task.lastDayIsWeek = date != nil && wholeWeek
        task.dateRepeat = date != nil && !wholeWeek ? repeats : nil
        task.keepsMode = picked != nil
        if picked == nil, let date, date > week.startDay.adding(days: 6), task.mode == .carryOver { task.mode = .oneTime }
        return follow(store.placeParsedTask(task, categoryID: cardID(name)))
    }

    /// The ✨ button (or Return on a line with a day or date), as `smartAdd` and
    /// `finishSmartAdd` do with nothing picked and the rules alone (no Apple Intelligence,
    /// as in the simulator): a date said from today is the task's at once; a written date is
    /// offered on the task's line (`offeredDate`) until Set Date (`store.setOfferedDate`) or ✕.
    @discardableResult
    func smartAdd(_ typed: String, in name: String, dayFilter: Int? = nil) -> (id: UUID, weekStart: DayKey)? {
        let linked = TaskLink.split(typed)
        if let linked, linked.words.isEmpty || TaskLink.split(linked.words) != nil { return addTyped(typed, in: name, dayFilter: dayFilter) }
        let text = AppleIntelligenceTaskParser.correctingTypos(linked?.words ?? typed)
        let weekStart = store.selectedWeek?.startDay
        let relative = RelativeDate.find(in: text, today: store.currentDay, firstWeekday: store.firstWeekday, calendar: store.calendar)
            .flatMap { $0.day >= store.earliestExpiry ? $0 : nil }
        let found = relative == nil
            ? TypedDate.withRepeat(TypedDate.find(in: text, earliest: store.earliestExpiry, today: store.currentDay, calendar: store.calendar),
                                   in: text, earliest: store.earliestExpiry, today: store.currentDay)
            : nil
        let words = relative?.titleWithoutDate ?? found?.titleWithoutDate ?? text
        var parsed = TaskTextHints.refine(ParsedTask(title: words), from: words)
        let thisWeekOnly = isThisWeekOnly(name)
        let defaultMode = defaultMode(name)
        parsed.link = linked?.link
        if parsed.mode == .oneTime, !TaskTextHints.saysMode(text, dateRepeats: found?.repeats != nil) { parsed.mode = defaultMode }
        if parsed.day == nil, parsed.mode != .repeating,
           let date = TaskTextHints.relativeDate(text, today: store.currentDay, calendar: store.calendar) {
            parsed.day = store.calendar.component(.weekday, from: date.date(in: store.calendar))
            parsed.dayWeek = store.weekOfDate(date)
        }
        if parsed.day == nil { parsed.day = dayFilter }
        if let relative {
            parsed.lastDay = relative.day
            parsed.lastDayIsWeek = relative.isWholeWeek
            parsed.dateRepeat = relative.repeats
            if parsed.mode == .oneTime, !TaskTextHints.saysMode(relative.titleWithoutDate) { parsed.mode = defaultMode }
        }
        if parsed.type == .list, parsed.mode == .oneTime, !thisWeekOnly { parsed.mode = .carryOver }
        parsed.carryLinksOver(inThisWeekOnlyCard: thisWeekOnly)
        if let found, found.isHoliday, parsed.title.range(of: found.phrase, options: .caseInsensitive) == nil {
            parsed.title = TaskTextHints.cleanTitle(text, fallback: text)
        }
        let offered = found.map {
            TypedDate(day: $0.day, phrase: $0.phrase, titleWithoutDate: parsed.title.isEmpty ? $0.titleWithoutDate : parsed.title,
                      isHoliday: $0.isHoliday, repeats: $0.repeats)
        }
        if let found, !found.isHoliday {
            parsed.title = parsed.title == found.titleWithoutDate ? text : "\(parsed.title) \(found.phrase)"
        }
        guard let placed = store.placeParsedTask(parsed, categoryID: cardID(name), weekStart: weekStart) else { return nil }
        if let offered {
            store.offerDate(OfferedDate(day: offered.day, repeats: offered.repeats, title: offered.titleWithoutDate,
                                        typedTitle: parsed.title, isDeadline: offered.isDeadline(in: text),
                                        wordsSayMode: TaskTextHints.saysMode(text, dateRepeats: offered.repeats != nil)),
                            taskID: placed.id)
        }
        return follow(placed)
    }

    /// A task that went into another week takes the screen there (`handOver`, `changeWeek`).
    private func follow(_ placed: (id: UUID, weekStart: DayKey)?) -> (id: UUID, weekStart: DayKey)? {
        if let placed, placed.weekStart != store.selectedWeek?.startDay {
            store.navigateToDate(placed.weekStart.adding(days: 3).date(in: store.calendar))
        }
        return placed
    }

    // MARK: Invariants

    /// What must hold after every step, in every saved week, the viewed one and the page
    /// beside it (`previewWeek`). Name the step so a failure reads as a story: "Rent, step 4".
    func check(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        let s = store
        let today = s.currentDay
        let currentStart = s.weekStartDay(containing: clock.now)
        var shown = s.weeks
        if let viewed = s.selectedWeek, !shown.contains(where: { $0.id == viewed.id }) { shown.append(viewed) }
        let preview = s.previewWeek(for: clock.weeks(1, from: s.selectedDate))
        if !shown.contains(where: { $0.id == preview.id }) { shown.append(preview) }
        let savedStart = Dictionary(s.weeks.map { ($0.id, $0.startDay) }, uniquingKeysWith: { a, _ in a })
        let lines = TaskLines(s.weeks)
        for week in shown where savedStart[week.id] == nil { lines.note(week) }
        func fail(_ ok: Bool, _ message: @autoclosure () -> String) {
            #expect(ok, "\(step): \(message())", sourceLocation: sourceLocation)
        }

        for week in shown {
            let at = "week of \(week.startDay)"
            // 1. Identity (Week, Category, ChecklistTask: `id`): no two tasks or cards share an ID
            //    in a week, and a page built for a week never takes a saved week's ID.
            if let day = savedStart[week.id] { fail(day == week.startDay, "a page for \(week.startDay) took the ID of the saved \(day)") }
            let taskIDs = week.categories.flatMap { $0.tasks.map(\.id) }
            fail(Set(taskIDs).count == taskIDs.count, "two tasks share an ID, \(at)")
            let cardIDs = week.categories.map(\.id)
            fail(Set(cardIDs).count == cardIDs.count, "two cards share an ID, \(at)")
            // 2. One task, one copy a week (TaskLines.swift: "one rule for whether a week already
            //    has a task"; a task and its copies are one line): never two of one line in a week.
            var seen: [UUID: String] = [:]
            for card in week.categories {
                for task in card.tasks {
                    let line = lines.first(of: task.id)
                    if let other = seen[line] {
                        fail(false, "“\(task.title)” in \(card.name) and \(other) are copies of one task, both in the \(at)")
                    } else {
                        seen[line] = "“\(task.title)” in \(card.name)"
                    }
                }
            }
            guard !s.isPastWeek(week) else { continue }  // past weeks are history, as they were
            for card in week.categories {
                // 3. Caps (`Category.maxPinnedTasks`): at most two pinned tasks a card.
                fail(card.pinnedTaskCount <= Tasquel.Category.maxPinnedTasks,
                     "\(card.pinnedTaskCount) pinned tasks in \(card.name), \(at)")
                for task in card.tasks {
                    // 4. Nothing past its last day (`expiryCutoff`, 1.2: a task whose date is before
                    //    its week isn't in it; ran out this week it stays until the week ends; an
                    //    unpaid bill, `isPastDue`, stays until paid).
                    fail(!task.isExpired(before: week.startDay),
                         "“\(task.title)” in \(card.name), last day \(task.expiresOn!), is still in the \(at)")
                    // 5a. A date that repeats is a date, not a whole week (`dateRepeat`: "only with a date").
                    if task.dateRepeat != nil {
                        fail(task.expiresOn != nil && !task.expiresWithWeek,
                             "“\(task.title)” in \(card.name) repeats \(task.dateRepeat!) without a single date, \(at)")
                    }
                    // 11. Goals: no amount below zero.
                    fail((task.goalProgress ?? 0) >= 0 && (task.goalDayProgress ?? []).allSatisfy { $0 >= 0 },
                         "goal “\(task.title)” in \(card.name) has an amount below zero, \(at)")
                }
            }
        }

        // 5b. A date that repeats, once gone by, has its next one placed and stops repeating
        //     (`dateRepeat`, `placeNextDates`): no task still repeats from a date before today.
        // 6.  One next one: for a card's name and a task's name, the tasks still repeating by
        //     date are all one task (its copies), never two lines ("a year of a monthly bill").
        var repeatingLines: [String: Set<UUID>] = [:]
        for week in s.weeks {
            for card in week.categories {
                for task in card.tasks where task.dateRepeat != nil {
                    if let date = task.expiresOn {
                        fail(date >= today, "“\(task.title)” in \(card.name) (week of \(week.startDay)) still repeats \(task.dateRepeat!) from \(date), gone by")
                    }
                    repeatingLines["\(card.name.lowercased()) | \(DuplicateNames.key(task.title))", default: []].insert(lines.first(of: task.id))
                }
            }
        }
        for (key, found) in repeatingLines {
            fail(found.count <= 1, "\(found.count) separate tasks repeat by date as “\(key)”, where one comes back")
        }

        // 7. Carry over (Carry Over mode; an unpaid bill, `isPastDue`, carries over until paid):
        //    each unfinished carry-over task (not a goal) in the latest saved week before this
        //    one, in a card that comes along, is in this week (or moved to a later week by its
        //    date), unless it was dropped or deleted here, a task of its name took its place, or
        //    its card isn't here.
        if let current = s.weeks.first(where: { $0.startDay == currentStart }),
           let last = s.weeks.filter({ $0.startDay < currentStart }).max(by: { $0.startDay < $1.startDay }) {
            let laterLines = Set(s.weeks.filter { $0.startDay >= currentStart }.flatMap { $0.categories.flatMap { $0.tasks.map { lines.first(of: $0.id) } } })
            let dismissed = Set((current.dismissedCarryOvers ?? []).map { lines.first(of: $0) })
            for card in last.categories where !card.isThisWeekOnly {
                for task in card.tasks where task.mode == .carryOver && task.taskType != .goal && !task.isCompleted
                    && !task.isExpired(before: currentStart) {
                    let line = lines.first(of: task.id)
                    let here = current.categories.first { $0.name.caseInsensitiveCompare(card.name) == .orderedSame }
                    let ok = laterLines.contains(line) || dismissed.contains(line) || here == nil
                        || here!.tasks.contains { $0.isNamesake(of: task, as: .carryOver) }
                    fail(ok, "“\(task.title)” (carry over, not done) in \(card.name), week of \(last.startDay), didn't come along to this week")
                }
            }
        }

        // 8. Last Week (`WeekRollUp`): what it says carried over is here, not done; what it says
        //    was left behind isn't here (Bring to This Week brings it); what it says is done, is.
        if let current = s.weeks.first(where: { $0.startDay == currentStart }), let rollUp = s.weekRollUp() {
            let here = current.categories.flatMap(\.tasks)
            let hereIDs = Set(here.map(\.id))
            let hereLines = Set(here.map { lines.first(of: $0.id) })
            for item in rollUp.carriedOver {
                fail(hereIDs.contains(item.task.id) && !item.task.isCompleted,
                     "Last Week lists “\(item.task.title)” as carried over, but it isn't here still to do")
            }
            for item in rollUp.leftBehind {
                fail(!hereLines.contains(lines.first(of: item.task.id)),
                     "Last Week lists “\(item.task.title)” (\(item.categoryName)) as left behind, but it's in this week")
                fail(!item.task.isCompleted, "Last Week lists “\(item.task.title)” as left behind, but it was checked off")
            }
            for item in rollUp.done {
                fail(item.task.isCompleted || (item.task.taskType == .goal && item.task.goalWasMet),
                     "Last Week lists “\(item.task.title)” as done, but it isn't")
            }
            let doneIDs = Set(rollUp.done.map(\.task.id))
            fail(doneIDs.isDisjoint(with: rollUp.leftBehind.map(\.task.id)), "Last Week lists a task as both done and left behind")
        }

        // 9. The week's drop-down (`weekOverview`, `comingUp`): each group lists tasks of the week
        //    on screen, still to do, each once; Later lists tasks still to do dated after that
        //    week, each task (with its copies) and date once, a date that repeats once.
        if let viewed = s.selectedWeek {
            let overview = s.weekOverview(for: viewed)
            let ids = Set(viewed.categories.flatMap { $0.tasks.map(\.id) })
            for group in [WeekGroup.dates, .goals, .oneTime, .carryOver] {
                let items = overview.items(group)
                fail(Set(items.map(\.id)).count == items.count, "the drop-down's \(group.title) lists a task twice")
                for item in items {
                    fail(ids.contains(item.task.id), "the drop-down's \(group.title) lists “\(item.task.title)”, not in the week on screen")
                    let toDo = item.task.taskType == .goal ? !item.task.goalWasMet : !item.task.isCompleted
                    fail(toDo, "the drop-down's \(group.title) lists “\(item.task.title)”, already done")
                }
            }
            let later = s.comingUp(after: viewed)
            let after = max(viewed.startDay, currentStart).adding(days: 6)
            var dated: Set<String> = []
            var repeats: Set<String> = []
            for item in later {
                let toDo = item.task.taskType == .goal ? !item.task.goalWasMet : !item.task.isCompleted
                fail(toDo, "Later lists “\(item.task.title)”, already done")
                fail((item.task.expiresOn ?? after) > after, "Later lists “\(item.task.title)”, not dated after the week")
                fail(dated.insert("\(lines.first(of: item.task.id))|\(item.task.expiresOn.map(\.description) ?? "")").inserted,
                     "Later lists “\(item.task.title)” on \(item.task.expiresOn.map(\.description) ?? "") twice")
                if item.task.dateRepeat != nil {
                    fail(repeats.insert("\(item.categoryName.lowercased())|\(DuplicateNames.key(item.task.title))").inserted,
                         "Later lists “\(item.task.title)”, which repeats by date, more than once")
                }
            }
        }

        // 10. Reminders (`ExpiryReminder`: the day before a task's last day, at 9): each once,
        //     none in the past, and none for a task checked off in the week its reminder comes.
        let reminders = s.expiryReminders
        fail(Set(reminders.map(\.id)).count == reminders.count, "a reminder listed twice")
        let nine = { (day: DayKey) in s.calendar.date(bySettingHour: ExpiryReminder.hour, minute: 0, second: 0, of: day.date(in: s.calendar))! }
        for reminder in reminders {
            fail(nine(reminder.day) > clock.now, "a reminder for \(reminder.day), already gone by: “\(reminder.title)”")
            let parts = reminder.id.split(separator: "|")
            guard parts.count == 2, let line = UUID(uuidString: String(parts[0])) else { continue }
            let week = s.weeks.first { $0.startDay == s.weekStartDay(containing: reminder.day.date(in: s.calendar)) }
            let checked = week?.categories.flatMap(\.tasks).contains {
                lines.first(of: $0.id) == line && $0.expiresOn?.description == String(parts[1]) && $0.isCompleted
            } ?? false
            fail(!checked, "“\(reminder.title)”, though that task is checked off in the week it comes")
        }
    }

    /// The app opened again on the same data: the same weeks, settings, reminders, Last Week
    /// and drop-down. (A later week only paged to, never saved, isn't kept: that's as built.)
    func checkSurvivesRelaunch(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        let again = Self.makeStore(directory: directory, defaults: defaults, clock: clock)
        #expect(again.persistenceError == nil, "\(step): data didn't load after a relaunch", sourceLocation: sourceLocation)
        #expect(again.weekStartsOnSunday == store.weekStartsOnSunday, "\(step): week start after relaunch", sourceLocation: sourceLocation)
        let before = Dictionary(store.weeks.map { ($0.startDay, $0) }, uniquingKeysWith: { a, _ in a })
        let after = Dictionary(again.weeks.map { ($0.startDay, $0) }, uniquingKeysWith: { a, _ in a })
        for (start, week) in after {
            #expect(before[start] == week, "\(step): the week of \(start) differs after relaunch", sourceLocation: sourceLocation)
        }
        for (start, week) in before where !store.isFutureWeek(week) {
            #expect(after[start] != nil, "\(step): the week of \(start) is gone after relaunch", sourceLocation: sourceLocation)
        }
        #expect(again.expiryReminders == store.expiryReminders, "\(step): reminders differ after relaunch", sourceLocation: sourceLocation)
        #expect(again.rollUpWeeks().map(\.startDay) == store.rollUpWeeks().map(\.startDay),
                "\(step): Last Week covers other weeks after relaunch", sourceLocation: sourceLocation)
        #expect(again.weekRollUp() == store.weekRollUp(), "\(step): Last Week differs after relaunch", sourceLocation: sourceLocation)
        let start = store.weekStartDay(containing: clock.now)
        if let mine = store.weeks.first(where: { $0.startDay == start }), let theirs = again.weeks.first(where: { $0.startDay == start }) {
            #expect(again.weekOverview(for: theirs) == store.weekOverview(for: mine),
                    "\(step): this week's drop-down differs after relaunch", sourceLocation: sourceLocation)
        }
    }
}

// MARK: - Proof's scenarios (the tester adds these below)

@MainActor
struct PersonaProofTests {
    // @Test("Proof's <scenario>: <the features it crosses>")
    // func scenario1() throws {
    //     let phone = ProofPhone()
    //     // a step, made the way the UI makes it
    //     phone.check("<scenario>, step 1")
    //     phone.pass(days: 7)
    //     phone.check("<scenario>, step 2")
    //     phone.checkSurvivesRelaunch("<scenario>, end")
    // }

    // MARK: Minimal repros

    // @Test("Repro: <one failure, in a user's words>")
    // func reproSomething() throws { … }
}

// MARK: - Proving the harness (scratch: deleted before testers use it)

@MainActor
struct HarnessProofPasses {
    @Test("Proof: fresh data passes every check")
    func fresh() {
        let p = ProofPhone()
        p.check("fresh")
        p.checkSurvivesRelaunch("fresh")
        p.pass(days: 1)
        p.check("fresh, next day")
    }

    @Test("Proof: demo data passes, and weeks later")
    func demo() {
        let p = ProofPhone(clock: TestClock(2026, 11, 25))
        p.store.fillWithDemoData()
        p.comeBack()
        p.check("demo")
        p.checkSurvivesRelaunch("demo")
        p.view(weeksAhead: 1)
        p.check("demo, next week viewed")
        p.viewToday()
        p.pass(days: 7)
        p.check("demo +7")
        p.pass(days: 30)
        p.check("demo +37")
        p.checkSurvivesRelaunch("demo +37")
    }

    @Test("Proof: ordinary weeks pass")
    func ordinary() throws {
        let p = ProofPhone()
        p.store.addCategory(name: "Home", symbol: "house")
        p.check("1, a card")
        p.pressReturn("Laundry", in: "Home")
        p.pressReturn("Call mom on Friday", in: "Home")
        p.smartAdd("Rent due 3/20 every month", in: "Home")
        p.check("2, typed")
        let rent = try #require(p.tasks("Home").first { $0.title.lowercased().contains("rent") })
        #expect(rent.offeredDate != nil)
        p.store.setOfferedDate(categoryID: p.cardID("Home"), taskID: rent.id)
        p.addTyped("Phone bill", in: "Home", mode: .oneTime, date: p.day(2099, 3, 6), repeats: .monthly)
        p.addTyped("Groceries https://example.com/list", in: "Home")
        p.addTyped("Dentist", in: "Home", date: p.day(2099, 3, 24))
        let laundry = try #require(p.task("Laundry", in: "Home"))
        p.store.setTaskPinned(categoryID: p.cardID("Home"), taskID: laundry.id, pinned: true)
        p.check("3, dated, pinned")
        p.checkSurvivesRelaunch("3")
        let rollUp = p.pass(days: 7)
        #expect(rollUp != nil, "Last Week opens on the new week")
        p.check("4, next week")
        p.checkSurvivesRelaunch("4")
        p.view(weeksAhead: 2)
        p.check("5, two weeks ahead viewed")
        p.viewToday()
        p.pass(days: 30)
        p.check("6, a month on")
        p.checkSurvivesRelaunch("6")
        p.relaunch()
        p.check("7, relaunched")
        p.pass(days: 300)
        p.check("8, most of a year on")
        p.checkSurvivesRelaunch("8")
    }
}

/// Each breaks the state once; each must FAIL with its own message (read the log).
@MainActor
struct HarnessProofBreaks {
    private func homeWith(_ titles: [String]) -> ProofPhone {
        let p = ProofPhone()
        p.store.addCategory(name: "Home", symbol: "house")
        for title in titles { p.addTyped(title, in: "Home") }
        return p
    }
    private func edit(_ p: ProofPhone, _ change: (inout Tasquel.Category) -> Void) {
        let wi = p.store.weeks.firstIndex { $0.id == p.week.id }!
        let ci = p.store.weeks[wi].categories.firstIndex { $0.name == "Home" }!
        change(&p.store.weeks[wi].categories[ci])
    }

    @Test("Break 1: two tasks share an ID") func b1() {
        let p = homeWith(["A", "B"]); edit(p) { $0.tasks[1].id = $0.tasks[0].id }; p.check("BREAK-1")
    }
    @Test("Break 2: two copies of one task in a week") func b2() {
        let p = homeWith(["A", "B"]); edit(p) { $0.tasks[1].carriedFrom = $0.tasks[0].id }; p.check("BREAK-2")
    }
    @Test("Break 3: three pinned tasks") func b3() {
        let p = homeWith(["A", "B", "C"]); edit(p) { for i in 0..<3 { $0.tasks[i].isPinned = true } }; p.check("BREAK-3")
    }
    @Test("Break 4: a task past its last day") func b4() {
        let p = homeWith(["A"]); edit(p) { $0.tasks[0].expiresOn = p.day(2099, 2, 20) }; p.check("BREAK-4")
    }
    @Test("Break 5a: a whole week that repeats") func b5a() {
        let p = homeWith(["A"]); edit(p) { $0.tasks[0].expiresOn = p.day(2099, 3, 8); $0.tasks[0].expiresWithWeek = true; $0.tasks[0].dateRepeat = .monthly }
        p.check("BREAK-5a")
    }
    @Test("Break 5b: still repeating from a date gone by") func b5b() {
        let p = homeWith(["A"]); edit(p) { $0.tasks[0].expiresOn = p.day(2099, 3, 3); $0.tasks[0].dateRepeat = .monthly; $0.tasks[0].mode = .oneTime }
        p.check("BREAK-5b")
    }
    @Test("Break 6: two separate tasks repeat by date with one name") func b6() {
        let p = homeWith(["Rent", "rent"])
        edit(p) { for i in 0..<2 { $0.tasks[i].expiresOn = p.day(2099, 3, 6); $0.tasks[i].dateRepeat = .monthly } }
        p.check("BREAK-6")
    }
    @Test("Break 7: a carry-over task didn't come along") func b7() {
        let p = homeWith(["Carry me"]); p.pass(days: 7)
        edit(p) { $0.tasks.removeAll { $0.title == "Carry me" } }
        p.check("BREAK-7")
    }
    @Test("Break 11: a goal below zero") func b11() {
        let p = homeWith(["Read"]); edit(p) { $0.tasks[0].taskType = .goal; $0.tasks[0].goalTarget = 10; $0.tasks[0].goalProgress = -1 }
        p.check("BREAK-11")
    }
    @Test("Break R: a change not saved is lost on relaunch") func bR() {
        let p = homeWith(["A"]); edit(p) { $0.tasks[0].title = "Changed, not saved" }; p.checkSurvivesRelaunch("BREAK-R")
    }
}
