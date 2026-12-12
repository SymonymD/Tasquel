//
//  PersonaTheoTests.swift
//  TasquelTests
//
//  /logic-test, 2026-11-29, on Tasquel 1.2 (release-1.2 at 8fd396f, build 16).
//  Theo's phone: the store on throwaway data with a fake clock, the app's own new-day and
//  relaunch steps, the add row's two ways of adding (Return and Smart Add, rules only), and
//  the invariants checked after every step. The harness is shared by every tester: don't
//  change it. Add your scenarios in `PersonaTheoTests` at the bottom.
//

import Testing
import Foundation
@testable import Tasquel

/// Theo's phone: one store on one folder and defaults suite, with the clock they live by.
@MainActor
final class TheoPhone {
    let directory: URL
    let defaults: UserDefaults
    let clock: TestClock
    private(set) var store: ChecklistStore
    /// The Last Week sheet that opened by itself on the latest new week (`takeRollUpForNewWeek`).
    private(set) var lastRollUp: WeekRollUp?

    /// Day one: noon on Wednesday 2099-03-04 in New York (its week starts Mon 2099-03-02),
    /// unless a scenario needs another (`TestClock(y, m, d, hour:, timeZone:)`).
    init(clock: TestClock = TestClock(2099, 3, 4)) {
        directory = FileManager.default.temporaryDirectory.appending(path: "Theo-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defaults = UserDefaults(suiteName: "Theo-\(UUID().uuidString)")!
        self.clock = clock
        store = Self.makeStore(directory: directory, defaults: defaults, clock: clock)
        // (A first launch shows the welcome, so Last Week doesn't open: `openRollUpIfNewWeek`.)
    }

    /// As the project's tests make one. `linkNamer` stays nil: a test store never goes online.
    static func makeStore(directory: URL, defaults: UserDefaults, clock: TestClock) -> ChecklistStore {
        ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
    }

    // MARK: Time, as the app lives it

    /// Days go by, and Theo opens the app (away more than 15 minutes): it shows today's week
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
                    fail(!task.isExpired(before: week.startDay, today: today),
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
                    && !task.isExpired(before: currentStart, today: today) {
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
        let nine = { (day: DayKey) in s.calendar.date(bySettingHour: ExpiryReminder.defaultTime / 60, minute: 0, second: 0, of: day.date(in: s.calendar))! }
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


// MARK: - Theo's scenarios (the tester adds these below)

/// Theo's life on one phone across the scenarios: each scenario's test replays the ones
/// before it without checking (`verify` off), then plays its own with every check on.
@MainActor
final class TheoLife {
    let p: TheoPhone
    var verify = true
    /// The weeks Last Week opened by itself in, in order.
    var rollUpOpens: [DayKey] = []
    static var checksRun = 0

    init() { p = TheoPhone(clock: TestClock(2099, 6, 10)) }

    var s: ChecklistStore { p.store }

    func check(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        guard verify else { return }
        Self.checksRun += 1
        p.check(step, sourceLocation: sourceLocation)
    }

    func checkSurvivesRelaunch(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        guard verify else { return }
        Self.checksRun += 1
        p.checkSurvivesRelaunch(step, sourceLocation: sourceLocation)
    }

    /// One of my own checks (reported as mine, not the harness's invariants).
    func expect(_ ok: Bool, _ message: @autoclosure () -> String, sourceLocation: SourceLocation = #_sourceLocation) {
        guard verify else { return }
        Self.checksRun += 1
        #expect(ok, Comment(rawValue: "Theo's own check: " + message()), sourceLocation: sourceLocation)
    }

    func note(_ text: @autoclosure () -> String) { if verify { print("THEO: \(text())") } }

    @discardableResult
    func pass(days: Int, hour: Int? = nil) -> WeekRollUp? { opened(p.pass(days: days, hour: hour)) }
    @discardableResult
    func fly(to zone: String) -> WeekRollUp? { opened(p.fly(to: zone)) }
    @discardableResult
    func relaunch() -> WeekRollUp? { opened(p.relaunch()) }
    private func opened(_ rollUp: WeekRollUp?) -> WeekRollUp? {
        if rollUp != nil { rollUpOpens.append(s.weekStartDay(containing: p.clock.now)) }
        return rollUp
    }

    /// The first task in the viewed week's card whose name starts with `prefix`.
    func named(_ prefix: String, in card: String) throws -> ChecklistTask {
        try #require(p.tasks(card).first { $0.title.lowercased().hasPrefix(prefix.lowercased()) },
                     "no “\(prefix)…” in \(card), week of \(p.week.startDay): \(p.tasks(card).map(\.title))")
    }
    func linked(_ link: String, in card: String) -> ChecklistTask? { p.tasks(card).first { $0.link?.absoluteString == link } }
    func titles(_ card: String) -> [String] { p.tasks(card).map(\.title) }
    func links(_ task: ChecklistTask) -> [String] { task.subtasks.map { $0.link?.absoluteString ?? "-" } }

    func dump(_ label: String) {
        guard verify else { return }
        print("THEO: --- \(label): viewing \(p.week.startDay), today \(p.today), tz \(s.calendar.timeZone.identifier)")
        for c in p.week.categories where ["Clients", "Admin", "Reading", "Launch"].contains(c.name) {
            for t in c.tasks {
                let from = t.carriedFrom != nil ? "carried" : t.repeatsFrom != nil ? "repeats" : "own"
                print("THEO:   [\(c.name)\(c.isThisWeekOnly ? " JTW" : "")] “\(t.title)” \(t.mode) done=\(t.isCompleted) day=\(t.dayOfWeek.map(String.init) ?? "-") date=\(t.expiresOn?.description ?? "-") link=\(t.link?.absoluteString ?? "-") pin=\(t.isPinned) items=\(t.subtasks.map { "\($0.title)=\($0.link?.absoluteString ?? "-")" }) offered=\(t.offeredDate?.day.description ?? "-") \(from) edited=\(t.isUserEdited) own=\(t.hasOwnTitle)")
            }
        }
    }

    static let figma = "https://www.figma.com/file/AbC123/acme-rebrand"
    static let acmeBrief = "https://docs.google.com/document/d/1AcmeBrief/edit"
    static let acmeBrief2 = "https://docs.google.com/document/d/1AcmeBriefV2/edit"
    static let novaBrief = "https://docs.google.com/document/d/1NovaBrief/edit"
    static let novaBrief2 = "https://docs.google.com/document/d/1NovaBriefFinal/edit"
    static let zetaBrief = "https://docs.google.com/document/d/1ZetaBrief/edit"
    static let moodA = "https://www.instagram.com/p/C1moodA/"
    static let moodB = "https://www.instagram.com/p/C2moodB/"
    static let orionSOW = "https://docs.google.com/document/d/1OrionSOW/edit"
    static let lyraSOW = "https://docs.google.com/document/d/1LyraSOW/edit"
    static let lyraDeck = "https://docs.google.com/presentation/d/1LyraDeck/edit"
    func d(_ m: Int, _ day: Int) -> DayKey { DayKey(year: 2099, month: m, day: day) }

    // MARK: Scenario 1, Wed Jun 10 to Mon Jun 22

    func linksEverywhere() throws {
        let sc = "Links"
        expect(s.calendar.component(.weekday, from: p.clock.now) == 4, "Jun 10, 2099 is a Wednesday")
        s.addCategory(name: "Clients", symbol: "briefcase")
        s.addCategory(name: "Admin", symbol: "tray")
        s.addCategory(name: "Reading", symbol: "book")
        check("\(sc), step 1: three cards")

        p.pressReturn(Self.figma, in: "Clients")
        p.pressReturn("Acme brief \(Self.acmeBrief)", in: "Clients")
        p.pressReturn("Moodboard \(Self.moodA) \(Self.moodB)", in: "Reading")
        check("\(sc), step 2: a link alone, a link with words, a list of links")
        let figmaTask = try #require(linked(Self.figma, in: "Clients"))
        note("a Figma link alone is named “\(figmaTask.title)”, \(figmaTask.mode)")
        expect(figmaTask.mode == .carryOver, "a link alone carries over")
        let mood = try named("Moodboard", in: "Reading")
        expect(mood.taskType == .list && links(mood) == [Self.moodA, Self.moodB], "the list's items are its two links: \(links(mood))")
        note("list items named \(mood.subtasks.map(\.title)), \(mood.mode)")

        p.pressReturn(Self.figma, in: "Clients")
        p.pressReturn("Brief \(Self.novaBrief)", in: "Clients")
        p.pressReturn("Brief \(Self.zetaBrief)", in: "Clients")
        check("\(sc), step 3: the same link twice, two Briefs with different links")
        let dupes = p.card("Clients").duplicateTaskIDs
        let figmas = p.tasks("Clients").filter { $0.link?.absoluteString == Self.figma }
        expect(figmas.count == 2 && figmas.allSatisfy { dupes.contains($0.id) }, "the same link twice is marked Duplicate")
        let briefs = p.tasks("Clients").filter { $0.title == "Brief" }
        expect(briefs.count == 2 && briefs.allSatisfy { !dupes.contains($0.id) }, "two Briefs with different links aren't Duplicates")

        let clients = p.cardID("Clients")
        s.setTaskPinned(categoryID: clients, taskID: try named("Acme brief", in: "Clients").id, pinned: true)
        s.setTaskPinned(categoryID: clients, taskID: try #require(linked(Self.novaBrief, in: "Clients")).id, pinned: true)
        s.setTaskPinned(categoryID: clients, taskID: try #require(linked(Self.zetaBrief, in: "Clients")).id, pinned: true)
        check("\(sc), step 4: two pins, a third refused")
        expect(p.card("Clients").pinnedTaskCount == 2, "two pinned in Clients")
        dump("Jun 10")

        let rollUp = pass(days: 5)
        check("\(sc), step 5: Mon Jun 15, the new week")
        expect(rollUp != nil, "Last Week opens on the new week")
        dump("Jun 15")
        for link in [Self.figma, Self.acmeBrief, Self.novaBrief, Self.zetaBrief] {
            expect(linked(link, in: "Clients") != nil, "a carried copy keeps its link \(link)")
        }
        expect(p.tasks("Clients").filter { $0.link?.absoluteString == Self.figma }.count == 2, "both Figma tasks came along")
        expect(linked(Self.acmeBrief, in: "Clients")?.isPinned == true && linked(Self.novaBrief, in: "Clients")?.isPinned == true,
               "the pins came along")
        let moodCopy = try named("Moodboard", in: "Reading")
        expect(links(moodCopy) == [Self.moodA, Self.moodB], "the list's copy keeps each item's own link: \(links(moodCopy))")

        // Planning: next week's copy of the Nova brief renamed there, in its own week, and a new
        // client's statement of work pasted alone into next week.
        p.view(weeksAhead: 1)
        let novaNext = try #require(linked(Self.novaBrief, in: "Clients"))
        s.renameTask(categoryID: p.cardID("Clients"), taskID: novaNext.id, newTitle: "Nova brief")
        check("\(sc), step 6: next week's copy renamed there")
        p.pressReturn(Self.lyraSOW, in: "Clients")
        check("\(sc), step 7: a doc pasted alone into next week")
        note("a Docs link alone is named “\(linked(Self.lyraSOW, in: "Clients")?.title ?? "?")”")
        dump("Jun 22 planned")

        // Back to this week: the original's name changed after (with a new link, as the
        // rename's link line saves it, `commitTitle`), Acme's link changed, and this week's own
        // statement of work pasted alone.
        p.viewToday()
        let here = p.cardID("Clients")
        let novaHere = try #require(linked(Self.novaBrief, in: "Clients"))
        s.renameTask(categoryID: here, taskID: novaHere.id, newTitle: "Brief (Nova, final)")
        s.setTaskLink(categoryID: here, taskID: novaHere.id, link: URL(string: Self.novaBrief2)!)
        s.setTaskLink(categoryID: here, taskID: try named("Acme brief", in: "Clients").id, link: URL(string: Self.acmeBrief2)!)
        check("\(sc), step 8: the original renamed and relinked after")
        p.pressReturn(Self.orionSOW, in: "Clients")
        check("\(sc), step 9: this week's own doc pasted alone")
        dump("Jun 15 edited")

        p.view(weeksAhead: 1)
        check("\(sc), step 10: next week again")
        dump("Jun 22 after the edits")
        let novaCopy = try #require(p.tasks("Clients").first { $0.id == novaNext.id })
        expect(novaCopy.title == "Nova brief", "the copy renamed in its own week keeps its name: “\(novaCopy.title)”")
        expect(novaCopy.link?.absoluteString == Self.novaBrief2,
               "the renamed copy follows its original's new link: \(novaCopy.link?.absoluteString ?? "-")")
        expect(linked(Self.acmeBrief2, in: "Clients") != nil, "next week's Acme brief follows the new link")
        let moodNext = try named("Moodboard", in: "Reading")
        expect(links(moodNext) == [Self.moodA, Self.moodB], "next week's saved copy of the Moodboard keeps each item's own link: \(links(moodNext))")
        expect(linked(Self.orionSOW, in: "Clients") != nil,
               "this week's doc pasted alone comes into next week beside next week's own: \(p.tasks("Clients").map { "\($0.title) \($0.link?.absoluteString ?? "")" })")
        p.viewToday()

        pass(days: 7)
        check("\(sc), step 11: Mon Jun 22")
        dump("Jun 22 current")
        expect(linked(Self.orionSOW, in: "Clients") != nil,
               "last week's unfinished Orion doc came along: \(p.tasks("Clients").map { "\($0.title) \($0.link?.absoluteString ?? "")" })")
        let moodNow = try named("Moodboard", in: "Reading")
        expect(links(moodNow) == [Self.moodA, Self.moodB], "this week's Moodboard keeps each item's own link: \(links(moodNow))")
        checkSurvivesRelaunch("\(sc), end")
    }

    // MARK: Scenario 2, Mon Jun 22 to Mon Jun 29

    func typedDeadlines() throws {
        let sc = "Deadlines"
        p.smartAdd("Send invoice by Friday", in: "Admin")
        check("\(sc), step 1: Smart Add “Send invoice by Friday”")
        let invoice = try named("Send invoice", in: "Admin")
        note("invoice: “\(invoice.title)” \(invoice.mode) \(invoice.expiresOn?.description ?? "-") day \(invoice.dayOfWeek ?? 0)")
        expect(invoice.expiresOn == d(6, 26) && invoice.mode == .carryOver, "by Friday: carrying over until Fri Jun 26")
        p.pressReturn("Proposal next Thursday", in: "Clients")
        check("\(sc), step 2: Return on “Proposal next Thursday”")
        let proposal = try named("Proposal", in: "Clients")
        expect(proposal.expiresOn == d(7, 2) && proposal.mode == .carryOver && p.week.startDay == d(6, 22),
               "next Thursday: Jul 2, carrying over, in this week: \(proposal.mode) \(proposal.expiresOn?.description ?? "-")")
        p.pressReturn("Portfolio review in two weeks", in: "Admin")
        check("\(sc), step 3: Return on “Portfolio review in two weeks”")
        let review = try named("Portfolio review", in: "Admin")
        expect(review.expiresOn == d(7, 6), "in two weeks: Jul 6: \(review.expiresOn?.description ?? "-") \(review.mode)")

        p.smartAdd("Tax docs due 6/30", in: "Admin")
        check("\(sc), step 4: “Tax docs due 6/30” offered")
        let tax = try named("Tax docs", in: "Admin")
        expect(tax.offeredDate?.day == d(6, 30), "6/30 offered: \(tax.offeredDate?.day.description ?? "none"), title “\(tax.title)”")
        s.setOfferedDate(categoryID: p.cardID("Admin"), taskID: tax.id)
        check("\(sc), step 5: Set Date")
        let taxSet = try named("Tax docs", in: "Admin")
        expect(taxSet.title == "Tax docs" && taxSet.expiresOn == d(6, 30) && taxSet.mode == .carryOver && taxSet.offeredDate == nil,
               "Set Date: “\(taxSet.title)” \(taxSet.mode) until \(taxSet.expiresOn?.description ?? "-")")
        p.smartAdd("Renew domain 7/15", in: "Admin")
        let domain = try named("Renew domain", in: "Admin")
        expect(domain.offeredDate?.day == d(7, 15), "7/15 offered")
        s.dismissOfferedDate(categoryID: p.cardID("Admin"), taskID: domain.id)
        check("\(sc), step 6: ✕ on 7/15")
        let domainAfter = try named("Renew domain", in: "Admin")
        expect(domainAfter.offeredDate == nil && domainAfter.expiresOn == nil, "✕: no date")
        note("after ✕ the name is “\(domainAfter.title)”, \(domainAfter.mode)")
        let overview = s.weekOverview(for: p.week)
        let later = s.comingUp(after: p.week)
        note("Jun 22 Dates: \(overview.dates.map(\.task.title)); Later: \(later.map { "\($0.task.title) \($0.task.expiresOn!)" })")
        expect(overview.dates.contains { $0.task.id == invoice.id }, "Send invoice is in Dates")
        expect(later.contains { $0.task.id == proposal.id } && later.contains { $0.task.id == review.id } && later.contains { $0.task.id == taxSet.id },
               "Later has Proposal, Portfolio review and Tax docs")

        // A date offered on a quote, a delete, the ✕, then Undo (the wrong one deleted).
        p.smartAdd("Quote for Nova 7/10", in: "Clients")
        let quote = try named("Quote for Nova", in: "Clients")
        expect(quote.offeredDate?.day == d(7, 10), "7/10 offered on the quote")
        let figmaTwo = p.tasks("Clients").filter { $0.link?.absoluteString == Self.figma }
        let swiped = try #require(figmaTwo.last)
        s.deleteTask(categoryID: p.cardID("Clients"), taskID: swiped.id)
        s.dismissOfferedDate(categoryID: p.cardID("Clients"), taskID: quote.id)
        check("\(sc), step 7: a swipe-delete, then ✕ on another task's offered date")
        s.undoLastDelete()
        check("\(sc), step 8: Undo")
        expect(p.tasks("Clients").filter { $0.link?.absoluteString == Self.figma }.count == 2, "Undo put back the Figma task")
        let quoteAfter = try named("Quote for Nova", in: "Clients")
        expect(quoteAfter.offeredDate == nil, "the ✕ made after the delete holds after its Undo: still offered \(quoteAfter.offeredDate?.day.description ?? "-")")
        if quoteAfter.offeredDate != nil { s.dismissOfferedDate(categoryID: p.cardID("Clients"), taskID: quoteAfter.id) }

        // Tue Jun 23: "Dentist on Monday", a day gone by: next week, and the screen follows.
        pass(days: 1)
        check("\(sc), step 9: Tue Jun 23")
        let dentist = p.pressReturn("Dentist on Monday", in: "Admin")
        check("\(sc), step 10: “Dentist on Monday” on a Tuesday")
        expect(dentist?.weekStart == d(6, 29) && p.week.startDay == d(6, 29), "into next week, the screen following")
        let dentistTask = try named("Dentist", in: "Admin")
        expect(dentistTask.dayOfWeek == 2, "on Monday")
        note("Dentist: “\(dentistTask.title)” \(dentistTask.mode)")
        p.viewToday()

        // Sat Jun 27: Friday's invoice ran out unfinished.
        pass(days: 4)
        check("\(sc), step 11: Sat Jun 27")
        let ranOut = try named("Send invoice", in: "Admin")
        expect(ranOut.hasRunOut(inWeekStarting: p.week.startDay, today: p.today), "the invoice ran out Friday, still shown")
        note("Sat Dates: \(s.weekOverview(for: p.week).dates.map(\.task.title))")

        // Sun Jun 28: "Call the printer tomorrow".
        pass(days: 1)
        let printer = p.pressReturn("Call the printer tomorrow", in: "Admin")
        check("\(sc), step 12: “Call the printer tomorrow” on a Sunday")
        expect(printer?.weekStart == d(6, 29) && p.week.startDay == d(6, 29), "tomorrow is next week's Monday, the screen following")
        note("Sunday, next week's Dates: \(s.weekOverview(for: p.week).dates.map(\.task.title)); Later: \(s.comingUp(after: p.week).map(\.task.title))")
        p.viewToday()

        // Mon Jun 29: Last Week.
        let opened = pass(days: 1)
        check("\(sc), step 13: Mon Jun 29")
        dump("Jun 29")
        expect(opened != nil, "Last Week opens")
        let rollUp = try #require(opened ?? s.weekRollUp())
        note("Last Week: done \(rollUp.done.map(\.task.title)); carried \(rollUp.carriedOver.map(\.task.title)); left \(rollUp.leftBehind.map(\.task.title))")
        expect(rollUp.carriedOver.contains { $0.task.title.hasPrefix("Proposal") }, "Proposal carried over")
        expect(rollUp.carriedOver.contains { $0.task.title.hasPrefix("Tax docs") }, "Tax docs carried over")
        let left = try #require(rollUp.leftBehind.first { $0.task.title.hasPrefix("Send invoice") }, "the invoice that ran out is left behind")
        _ = s.bringIntoCurrentWeek(categoryID: left.categoryID, taskID: left.id, fromWeekStarting: left.weekStart ?? d(6, 22), mode: .carryOver)
        s.addedElsewhere = nil
        check("\(sc), step 14: Bring the invoice")
        let brought = try named("Send invoice", in: "Admin")
        expect(brought.expiresOn == nil && brought.mode == .carryOver, "brought without its date, carrying over")
        let now = s.weekOverview(for: p.week)
        note("Jun 29 Dates: \(now.dates.map(\.task.title)); Later: \(s.comingUp(after: p.week).map(\.task.title))")
        expect(now.dates.contains { $0.task.title.hasPrefix("Dentist") } && now.dates.contains { $0.task.title.hasPrefix("Call the printer") },
               "Dates has the dentist and the printer today")
        checkSurvivesRelaunch("\(sc), end")
    }

    // MARK: Scenario 3, Mon Jun 29 to Mon Jul 6

    func launchWeek() throws {
        let sc = "Launch"
        s.addCategory(name: "Launch", symbol: "paperplane", thisWeekOnly: true)
        check("\(sc), step 1: a Just this week Launch card")
        p.smartAdd("Ship landing page by Friday", in: "Launch")
        check("\(sc), step 2: “Ship landing page by Friday”")
        let ship = try named("Ship landing page", in: "Launch")
        note("ship: \(ship.mode) \(ship.expiresOn?.description ?? "-") day \(ship.dayOfWeek ?? 0)")
        expect(p.isThisWeekOnly("Launch"), "still Just this week after a by-Friday task")
        expect(ship.expiresOn == d(7, 3) || ship.dayOfWeek == 6, "by Friday: Jul 3")
        p.pressReturn("Press kit https://www.dropbox.com/s/pk123/nova-press-kit.zip", in: "Launch")
        check("\(sc), step 3: a link")
        let press = try named("Press kit", in: "Launch")
        expect(p.isThisWeekOnly("Launch") && press.mode == .oneTime && press.link != nil, "a link in a Just this week card: one-time, the card stays")
        p.smartAdd("QA pass tomorrow", in: "Launch")
        check("\(sc), step 4: “QA pass tomorrow”")
        expect(try named("QA pass", in: "Launch").dayOfWeek == 3 && p.isThisWeekOnly("Launch"), "Tuesday, the card stays Just this week")
        p.smartAdd("Launch thread https://x.com/theopark/status/1234567 by Friday", in: "Launch")
        check("\(sc), step 5: Smart Add with a link and a deadline")
        let thread = try named("Launch thread", in: "Launch")
        note("thread: \(thread.mode) \(thread.expiresOn?.description ?? "-") link \(thread.link?.absoluteString ?? "-")")
        expect(p.isThisWeekOnly("Launch") && thread.link != nil, "the card stays Just this week, the link kept")
        dump("Launch Jun 29")

        // Wed Jul 1: no longer just this week.
        pass(days: 2)
        s.setCategoryThisWeekOnly(p.cardID("Launch"), false)
        check("\(sc), step 6: Just this week off, Wednesday")
        dump("Launch off")
        p.pressReturn("Post-launch fixes", in: "Launch")
        check("\(sc), step 7: a new task")
        expect(try named("Post-launch fixes", in: "Launch").mode == .carryOver, "a new task there now carries over")
        pass(days: 1)
        s.toggleTask(categoryID: p.cardID("Launch"), taskID: try named("Ship landing page", in: "Launch").id)
        check("\(sc), step 8: Thursday, the page shipped")

        let opened = pass(days: 4)
        check("\(sc), step 9: Mon Jul 6")
        dump("Jul 6")
        expect(p.hasCard("Launch"), "Launch, no longer Just this week, comes back")
        expect(p.task("Post-launch fixes", in: "Launch") != nil, "Post-launch fixes carried over")
        if let rollUp = opened ?? s.weekRollUp() {
            note("Last Week: done \(rollUp.done.map(\.task.title)); carried \(rollUp.carriedOver.map(\.task.title)); left \(rollUp.leftBehind.map { "\($0.task.title) (\($0.categoryName))" })")
        }
        checkSurvivesRelaunch("\(sc), end")
    }

    // MARK: Scenario 4, Sun Jul 12 (week of Jul 6)

    func planningAhead() throws {
        let sc = "Planning"
        pass(days: 6)
        check("\(sc), step 1: Sunday night, Jul 12")
        expect(s.calendar.component(.weekday, from: p.clock.now) == 1, "a Sunday")
        p.view(weeksAhead: 1)
        p.pressReturn("Kickoff call with Lyra", in: "Clients")
        check("\(sc), step 2: next week, a task")
        let cards = p.smartAdd("Order business cards tomorrow", in: "Admin")
        check("\(sc), step 3: Smart Add “tomorrow” while next week shows")
        expect(cards?.weekStart == d(7, 13) && p.week.startDay == d(7, 13), "Sunday's tomorrow is next week's Monday, shown")
        expect(try named("Order business cards", in: "Admin").dayOfWeek == 2, "on Monday")
        p.view(weeksAhead: 2)
        p.pressReturn("Portfolio site refresh", in: "Reading")
        check("\(sc), step 4: the week after, a task")

        p.viewToday()
        let clients = p.cardID("Clients")
        let acme = try #require(linked(Self.acmeBrief2, in: "Clients"))
        s.renameTask(categoryID: clients, taskID: acme.id, newTitle: "Acme brief v3")
        let figmaOne = try #require(linked(Self.figma, in: "Clients"))
        s.toggleTask(categoryID: clients, taskID: figmaOne.id)
        let nova = try #require(linked(Self.novaBrief2, in: "Clients"))
        s.setTaskDate(categoryID: clients, taskID: nova.id, lastDay: d(7, 22))
        check("\(sc), step 5: this week's carried tasks renamed, checked off, dated")
        dump("Jul 6 edited")
        for ahead in [1, 2] {
            p.view(weeksAhead: ahead)
            check("\(sc), step \(5 + ahead): \(ahead) week(s) ahead")
            dump("ahead \(ahead)")
            expect(p.task("Acme brief v3", in: "Clients") != nil, "\(ahead) ahead: the copy follows the rename: \(titles("Clients"))")
            expect(p.tasks("Clients").filter { $0.link?.absoluteString == Self.figma }.count == 1, "\(ahead) ahead: the checked-off Figma task's copy left")
            expect(linked(Self.novaBrief2, in: "Clients")?.expiresOn == d(7, 22), "\(ahead) ahead: the new date reached the copy")
        }

        p.view(weeksAhead: 1)
        let acmeNext = try named("Acme brief v3", in: "Clients")
        s.deleteTask(categoryID: p.cardID("Clients"), taskID: acmeNext.id)
        check("\(sc), step 8: swipe-delete next week's copy")
        let kickoff = try named("Kickoff call with Lyra", in: "Clients")
        s.renameTask(categoryID: p.cardID("Clients"), taskID: kickoff.id, newTitle: "Kickoff call with Lyra (Zoom)")
        check("\(sc), step 9: another change, a rename")
        expect(s.lastDelete != nil, "a rename keeps the delete's Undo")
        p.view(weeksAhead: 2)
        check("\(sc), step 10: a look at the week after")
        note("week after next, after the delete: \(titles("Clients"))")
        s.undoLastDelete()
        check("\(sc), step 11: Undo")
        p.view(weeksAhead: 1)
        dump("next week after Undo")
        expect(p.task("Acme brief v3", in: "Clients") != nil, "Undo put the copy back next week")
        expect(p.task("Kickoff call with Lyra (Zoom)", in: "Clients") != nil, "the rename after the delete stays")
        p.view(weeksAhead: 2)
        check("\(sc), step 12: the week after, after Undo")
        expect(p.task("Acme brief v3", in: "Clients") != nil, "and the week after has it")
        p.viewToday()
        check("\(sc), step 13: back to this week")
        checkSurvivesRelaunch("\(sc), end")
    }

    // MARK: Scenario 5, Mon Jul 13 to Mon Jul 27

    func london() throws {
        let sc = "London"
        let first = pass(days: 1)
        check("\(sc), step 1: Mon Jul 13")
        expect(first != nil, "Last Week opens Monday")
        let placedWorkshop = p.smartAdd("Client workshop July 21", in: "Clients")
        note("workshop placed: \(placedWorkshop.map { "\($0.weekStart)" } ?? "nil"), viewing \(p.week.startDay)")
        dump("after the workshop")
        let workshop = try named("Client workshop", in: "Clients")
        expect(workshop.offeredDate?.day == d(7, 21), "July 21 offered: \(workshop.offeredDate?.day.description ?? "none")")
        s.setOfferedDate(categoryID: p.cardID("Clients"), taskID: workshop.id)
        // A date alone, weeks off: One-Time, into its date's week, the screen following
        // (ContentView's `addedElsewhereFollower`).
        if let moved = s.addedElsewhere, moved.weekStart != p.week.startDay {
            note("Set Date says: \(moved.message)")
            p.view(moved.weekStart)
            s.addedElsewhere = nil
        }
        check("\(sc), step 2: the workshop dated Jul 21")
        let set = try named("Client workshop", in: "Clients")
        note("workshop: \(set.mode) \(set.expiresOn?.description ?? "-"), viewing \(p.week.startDay); reminders \(s.expiryReminders.map { "\($0.title) \($0.day)" })")
        p.viewToday()

        pass(days: 6, hour: 20)
        check("\(sc), step 3: Sun Jul 19, 8 PM in New York")
        let landed = fly(to: "Europe/London")
        check("\(sc), step 4: London, 1 AM Monday")
        expect(p.today == d(7, 20) && p.week.startDay == d(7, 20), "it's Monday Jul 20 there")
        expect(landed != nil, "Last Week opens on the first open in London's new week")
        dump("London Jul 20")
        p.smartAdd("Call Lyra tomorrow", in: "Clients")
        check("\(sc), step 5: “Call Lyra tomorrow” in London")
        expect(try named("Call Lyra", in: "Clients").dayOfWeek == 3 && p.week.startDay == d(7, 20), "Tuesday this week")
        p.smartAdd("Studio visit on Monday", in: "Admin")
        check("\(sc), step 6: “Studio visit on Monday” on a Monday")
        let visit = try named("Studio visit", in: "Admin")
        expect(visit.dayOfWeek == 2 && p.week.startDay == d(7, 20), "today, this week: day \(visit.dayOfWeek ?? 0), week \(p.week.startDay)")
        p.smartAdd("Gallery opening July 24", in: "Reading")
        let gallery = try named("Gallery opening", in: "Reading")
        note("in London “July 24” offered \(gallery.offeredDate?.day.description ?? "none") (the simulator's zone \(TimeZone.current.identifier))")
        expect(gallery.offeredDate?.day == d(7, 24), "July 24 read in London is Jul 24")
        p.viewToday()
        note("London reminders: \(s.expiryReminders.map { "\($0.title) \($0.day)" })")

        pass(days: 3, hour: 10)
        p.addTyped(Self.lyraDeck, in: "Clients", mode: .oneTime)
        check("\(sc), step 7: Thursday in London, Lyra's deck to review, One-Time picked")
        note("the deck is “\(linked(Self.lyraDeck, in: "Clients")?.title ?? "?")” \(linked(Self.lyraDeck, in: "Clients")?.mode.rawValue ?? "")")

        let monday = pass(days: 4, hour: 1)
        check("\(sc), step 8: Mon Jul 27, 1 AM in London")
        expect(p.week.startDay == d(7, 27), "London's new week")
        expect(monday != nil, "Last Week opens in London's new week")
        let home = fly(to: "America/New_York")
        check("\(sc), step 9: flown home: Sunday evening Jul 26 in New York")
        expect(p.week.startDay == d(7, 20) && p.today == d(7, 26), "the week of Jul 20 again")
        expect(home == nil, "Last Week doesn't open again flown west")
        dump("home, Sunday")
        let nyMonday = pass(days: 1, hour: 9)
        check("\(sc), step 10: Monday in New York")
        expect(nyMonday == nil, "Last Week opened for this week in London: not again")
        let perWeek = Dictionary(grouping: rollUpOpens, by: { $0 }).mapValues(\.count)
        expect(perWeek.values.allSatisfy { $0 == 1 }, "Last Week opened once a week: \(rollUpOpens)")
        dump("Jul 27, New York")
        checkSurvivesRelaunch("\(sc), end")
    }

    // MARK: Scenario 6, Mon Jul 27 to Fri Jul 31

    func dropAndBring() throws {
        let sc = "Drop and Bring"
        let rollUp = try #require(s.weekRollUp(), "Last Week from the drop-down")
        note("Last Week: done \(rollUp.done.map(\.task.title)); carried \(rollUp.carriedOver.map { "\($0.task.title) (\($0.categoryName))" }); left \(rollUp.leftBehind.map { "\($0.task.title) (\($0.categoryName)) \($0.task.link?.absoluteString ?? "")" })")
        check("\(sc), step 1: Last Week from the drop-down")
        let dropA = try #require(rollUp.carriedOver.first { $0.task.title == "Moodboard" })
        let dropB = try #require(rollUp.carriedOver.first { $0.task.title.hasPrefix("Renew domain") })
        let bringX = try #require(rollUp.leftBehind.first { $0.task.title.hasPrefix("Call Lyra") })
        let bringY = rollUp.leftBehind.first { $0.task.link?.absoluteString == Self.lyraDeck }
        expect(bringY != nil, "Lyra's deck, one-time and unfinished, is left behind")

        s.deleteTask(categoryID: dropA.categoryID, taskID: dropA.id)
        check("\(sc), step 2: Drop the Moodboard")
        _ = s.bringIntoCurrentWeek(categoryID: bringX.categoryID, taskID: bringX.id, fromWeekStarting: bringX.weekStart ?? d(7, 20), mode: .carryOver)
        s.addedElsewhere = nil
        check("\(sc), step 3: Bring “Call Lyra”")
        if let bringY {
            _ = s.bringIntoCurrentWeek(categoryID: bringY.categoryID, taskID: bringY.id, fromWeekStarting: bringY.weekStart ?? d(7, 20), mode: .carryOver)
            note("Bring the deck says: \(s.addedElsewhere?.title ?? "-") · \(s.addedElsewhere?.message ?? "-") · \(s.addedElsewhere?.detail ?? "-")")
            s.addedElsewhere = nil
            check("\(sc), step 4: Bring Lyra's deck")
            expect(linked(Self.lyraDeck, in: "Clients") != nil, "Lyra's deck, brought, is in this week with its link: \(p.tasks("Clients").map { "\($0.title) \($0.link?.absoluteString ?? "")" })")
        }
        s.deleteTask(categoryID: dropB.categoryID, taskID: dropB.id)
        check("\(sc), step 5: Drop “Renew domain”")
        s.undoLastDelete()
        check("\(sc), step 6: Undo the second Drop")
        expect(p.tasks("Reading").first { $0.title == "Moodboard" } == nil, "the Moodboard stays dropped")
        expect((try? named("Renew domain", in: "Admin")) != nil, "Renew domain is back")
        expect((try? named("Call Lyra", in: "Clients")) != nil, "Call Lyra is here")

        let again = relaunch()
        check("\(sc), step 7: relaunch")
        expect(again == nil, "Last Week doesn't open again on a relaunch")
        let wed = pass(days: 2)
        check("\(sc), step 8: Wednesday")
        expect(wed == nil, "nor on Wednesday")
        expect(p.tasks("Reading").first { $0.title == "Moodboard" } == nil, "the Moodboard stays dropped on Wednesday")
        expect((try? named("Renew domain", in: "Admin")) != nil && (try? named("Call Lyra", in: "Clients")) != nil, "Renew domain and Call Lyra still here")
        if let r = s.weekRollUp() {
            note("Wednesday's Last Week: carried \(r.carriedOver.map(\.task.title)); left \(r.leftBehind.map(\.task.title))")
        }
        pass(days: 2)
        check("\(sc), step 9: Fri Jul 31")
        dump("Jul 31")
        checkSurvivesRelaunch("\(sc), end")
    }

    func report() { print("THEO: checks run in this test: \(Self.checksRun)") }
}

@MainActor
struct PersonaTheoTests {
    @Test("Theo's links everywhere: a link alone, with words, a list of links, the same link twice, two Briefs, two pins, renamed copies")
    func scenario1() throws {
        let life = TheoLife()
        try life.linksEverywhere()
        life.report()
    }

    @Test("Theo's typed deadlines that run out: Smart Add and Return dates, Set Date and ✕, Last Week's left behind and Bring")
    func scenario2() throws {
        let life = TheoLife()
        life.verify = false
        try life.linksEverywhere()
        life.verify = true
        try life.typedDeadlines()
        life.report()
    }

    @Test("Theo's launch week: a Just this week card with Smart Add, a link and a deadline, turned off midweek")
    func scenario3() throws {
        let life = TheoLife()
        life.verify = false
        try life.linksEverywhere(); try life.typedDeadlines()
        life.verify = true
        try life.launchWeek()
        life.report()
    }

    @Test("Theo plans ahead on Sunday: later weeks, edits that follow, a swipe-delete, a rename and Undo")
    func scenario4() throws {
        let life = TheoLife()
        life.verify = false
        try life.linksEverywhere(); try life.typedDeadlines(); try life.launchWeek()
        life.verify = true
        try life.planningAhead()
        life.report()
    }

    @Test("Theo in London and back: east across Monday midnight, tomorrow and on Monday there, west a week later")
    func scenario5() throws {
        let life = TheoLife()
        life.verify = false
        try life.linksEverywhere(); try life.typedDeadlines(); try life.launchWeek(); try life.planningAhead()
        life.verify = true
        try life.london()
        life.report()
    }

    @Test("Theo's Drop and Bring after a busy week: two Drops, two Brings, Undo, relaunch, the same week again")
    func scenario6() throws {
        let life = TheoLife()
        life.verify = false
        try life.linksEverywhere(); try life.typedDeadlines(); try life.launchWeek(); try life.planningAhead(); try life.london()
        life.verify = true
        try life.dropAndBring()
        life.report()
    }

    @Test("Theo's real clock: written dates read by the store's 2099 clock while the phone's is 2026, in New York and London")
    func realClockDates() throws {
        let phone = TheoPhone(clock: TestClock(2099, 6, 22))
        phone.store.addCategory(name: "Admin", symbol: "tray")
        phone.check("Real clock, step 1")
        var read: [String: String] = [:]
        for (typed, want) in [("Tax docs until June 30", DayKey(year: 2099, month: 6, day: 30)),
                              ("Tax docs by June 30", DayKey(year: 2099, month: 6, day: 30)),
                              ("Studio rent July 1", DayKey(year: 2099, month: 7, day: 1)),
                              ("Client dinner Friday, July 3", DayKey(year: 2099, month: 7, day: 3))] {
            let found = TypedDate.find(in: typed, earliest: phone.store.earliestExpiry, today: phone.store.currentDay,
                                       calendar: phone.store.calendar)
            read[typed] = found?.day.description ?? "none"
            #expect(found?.day == want, "“\(typed)” read as \(found?.day.description ?? "no date") by the 2099 clock")
        }
        phone.fly(to: "Europe/London")
        let london = TypedDate.find(in: "Gallery opening July 24", earliest: phone.store.earliestExpiry, today: phone.store.currentDay,
                                    calendar: phone.store.calendar)
        #expect(london?.day == DayKey(year: 2099, month: 7, day: 24), "in London: \(london?.day.description ?? "none")")
        phone.fly(to: "Pacific/Honolulu")
        let honolulu = TypedDate.find(in: "Gallery opening July 24", earliest: phone.store.earliestExpiry, today: phone.store.currentDay,
                                      calendar: phone.store.calendar)
        #expect(honolulu?.day == DayKey(year: 2099, month: 7, day: 24), "in Honolulu: \(honolulu?.day.description ?? "none")")
        // The header's words read the phone's clock (`Week.displayTitle(now: Date())`): words only.
        print("THEO: real clock: \(read); header for the week of Jun 22, 2099: “\(phone.week.displayTitle)”, simulator zone \(TimeZone.current.identifier), region \(Locale.current.region?.identifier ?? "-")")
        phone.checkSurvivesRelaunch("Real clock, end")
    }

    // MARK: Minimal repros

    @Test("Repro: a Google Doc pasted alone this week never reaches next week, where another Doc pasted alone is also named “Google Docs”")
    func reproNamesakeIgnoresLink() throws {
        let phone = TheoPhone(clock: TestClock(2099, 6, 14))  // Sunday
        phone.store.addCategory(name: "Clients", symbol: "briefcase")
        phone.view(weeksAhead: 1)
        phone.pressReturn(TheoLife.lyraSOW, in: "Clients")  // next week's own SOW, "Google Docs"
        phone.viewToday()
        phone.pressReturn(TheoLife.orionSOW, in: "Clients")  // this week's SOW, also "Google Docs"
        phone.check("Namesake repro, step 1")
        phone.view(weeksAhead: 1)
        let docs = phone.tasks("Clients").map { "\($0.title) \($0.link?.absoluteString ?? "-")" }
        #expect(phone.tasks("Clients").contains { $0.link?.absoluteString == TheoLife.orionSOW },
                "this week's unfinished carry-over doc should be in next week too: \(docs)")
        phone.pass(days: 1)  // Monday: the saved week is this week now
        #expect(phone.tasks("Clients").contains { $0.link?.absoluteString == TheoLife.orionSOW },
                "Monday: last week's unfinished doc should have carried over: \(phone.tasks("Clients").map { "\($0.title) \($0.link?.absoluteString ?? "-")" })")
        phone.check("Namesake repro, step 2")
    }

    @Test("Repro: a list of two Instagram links (both items named “Instagram”): next week's saved copy has the first link twice")
    func reproItemLinksFollowedByName() throws {
        let phone = TheoPhone(clock: TestClock(2099, 6, 14))  // Sunday
        phone.store.addCategory(name: "Reading", symbol: "book")
        phone.pressReturn("Moodboard \(TheoLife.moodA) \(TheoLife.moodB)", in: "Reading")
        phone.view(weeksAhead: 1)
        phone.pressReturn("Read later", in: "Reading")  // next week saved
        phone.viewToday()
        phone.view(weeksAhead: 1)  // next week syncs with this one
        let copy = try #require(phone.task("Moodboard", in: "Reading"))
        #expect(copy.subtasks.map { $0.link?.absoluteString } == [TheoLife.moodA, TheoLife.moodB],
                "next week's copy keeps each item's link: \(copy.subtasks.map { $0.link?.absoluteString ?? "-" })")
        phone.check("Item links repro, step 1")
    }

    @Test("Repro: ✕ on an offered date, made after a delete, is taken back by that delete's Undo")
    func reproDismissOfferUndone() throws {
        let phone = TheoPhone(clock: TestClock(2099, 6, 22))
        phone.store.addCategory(name: "Admin", symbol: "tray")
        phone.pressReturn("Old receipt scan", in: "Admin")
        phone.smartAdd("Renew domain 7/15", in: "Admin")
        let admin = phone.cardID("Admin")
        let old = try #require(phone.task("Old receipt scan", in: "Admin"))
        let renew = try #require(phone.tasks("Admin").first { $0.offeredDate != nil })
        phone.store.deleteTask(categoryID: admin, taskID: old.id)
        phone.store.dismissOfferedDate(categoryID: admin, taskID: renew.id)
        phone.store.undoLastDelete()
        #expect(phone.tasks("Admin").first { $0.id == renew.id }?.offeredDate == nil,
                "the ✕ should hold: the date is offered again after Undo")
        phone.check("Offer repro, step 1")
    }
}
