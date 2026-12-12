//
//  PersonaRosaTests.swift
//  TasquelTests
//
//  /logic-test, 2026-11-29, on Tasquel 1.2 (release-1.2 at 8fd396f, build 16).
//  Rosa's phone: the store on throwaway data with a fake clock, the app's own new-day and
//  relaunch steps, the add row's two ways of adding (Return and Smart Add, rules only), and
//  the invariants checked after every step. The harness is shared by every tester: don't
//  change it. Add your scenarios in `PersonaRosaTests` at the bottom.
//

import Testing
import Foundation
@testable import Tasquel

/// Rosa's phone: one store on one folder and defaults suite, with the clock they live by.
@MainActor
final class RosaPhone {
    let directory: URL
    let defaults: UserDefaults
    let clock: TestClock
    private(set) var store: ChecklistStore
    /// The Last Week sheet that opened by itself on the latest new week (`takeRollUpForNewWeek`).
    private(set) var lastRollUp: WeekRollUp?

    /// Day one: noon on Wednesday 2099-03-04 in New York (its week starts Mon 2099-03-02),
    /// unless a scenario needs another (`TestClock(y, m, d, hour:, timeZone:)`).
    init(clock: TestClock = TestClock(2099, 3, 4)) {
        directory = FileManager.default.temporaryDirectory.appending(path: "Rosa-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defaults = UserDefaults(suiteName: "Rosa-\(UUID().uuidString)")!
        self.clock = clock
        store = Self.makeStore(directory: directory, defaults: defaults, clock: clock)
        // (A first launch shows the welcome, so Last Week doesn't open: `openRollUpIfNewWeek`.)
    }

    /// As the project's tests make one. `linkNamer` stays nil: a test store never goes online.
    static func makeStore(directory: URL, defaults: UserDefaults, clock: TestClock) -> ChecklistStore {
        ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
    }

    // MARK: Time, as the app lives it

    /// Days go by, and Rosa opens the app (away more than 15 minutes): it shows today's week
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

// MARK: - Rosa's scenarios (the tester adds these below)

/// Rosa's life as one timeline: each scenario replays the ones before it (checks off, so a
/// failure is reported once, by the scenario it belongs to) and then lives its own steps with
/// checks on. S2 branches off after S3 (Dec 15, the electric bill unpaid); the main line pays it.
@MainActor
final class RosaLife {
    let phone = RosaPhone(clock: TestClock(2099, 11, 18))
    var live = false
    var s: ChecklistStore { phone.store }
    var ids: [String: UUID] = [:]

    func step(_ name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { phone.check(name, sourceLocation: sourceLocation) }
    }
    func expect(_ ok: Bool, _ message: @autoclosure () -> String, sourceLocation: SourceLocation = #_sourceLocation) {
        if live { #expect(ok, "\(message())", sourceLocation: sourceLocation) }
    }
    func log(_ text: String) { if live { print("ROSA \(phone.today): \(text)") } }

    /// The viewed week, card by card, for the log.
    func dump(_ label: String) {
        guard live else { return }
        var out = "ROSA \(phone.today) [\(label)] week of \(phone.week.startDay)\(s.isCurrentWeek(phone.week) ? " (this week)" : "")\n"
        for card in phone.week.categories where !card.tasks.isEmpty {
            out += "  \(card.name)\(card.isThisWeekOnly ? " (just this week)" : ""):\n"
            for t in card.tasks {
                var bits: [String] = [String(describing: t.mode), String(describing: t.taskType)]
                if let d = t.expiresOn { bits.append("date \(d)") }
                if let r = t.dateRepeat { bits.append("repeats \(r)") }
                if let d = t.dayOfWeek { bits.append("day \(d)") }
                if t.isPastDue == true { bits.append("PAST DUE") }
                if t.isCompleted { bits.append("DONE") }
                if let o = t.offeredDate { bits.append("offered \(o.day) \(o.repeats.map { "\($0)" } ?? "")") }
                if t.link != nil { bits.append("link") }
                if s.isForeseen(t.id) { bits.append("foreseen") }
                if t.carriedFrom != nil { bits.append("carried") }
                out += "    “\(t.title)” \(bits.joined(separator: ", "))\n"
            }
        }
        print(out)
    }
    func dumpReminders() {
        guard live else { return }
        print("ROSA \(phone.today) reminders: " + s.expiryReminders.map { "\($0.day) \($0.title)" }.joined(separator: "; "))
    }
    func dumpRollUp(_ r: WeekRollUp?) {
        guard live else { return }
        guard let r else { print("ROSA \(phone.today) Last Week: none"); return }
        func names(_ items: [WeekOverview.Item]) -> String { items.map { "\($0.task.title) (\($0.task.expiresOn.map { "\($0)" } ?? "-"))" }.joined(separator: ", ") }
        print("ROSA \(phone.today) Last Week \(r.weekStart)…\(r.throughWeek): done [\(names(r.done))] carried [\(names(r.carriedOver))] left [\(names(r.leftBehind))] ranOut \(r.ranOut.count) backOn \(r.backOn.values.map { "\($0)" })")
    }
    func dumpLater() {
        guard live else { return }
        print("ROSA \(phone.today) Later: " + s.comingUp(after: phone.week).map { "\($0.task.title) \($0.task.expiresOn.map { "\($0)" } ?? "-") in \($0.weekStart.map { "\($0)" } ?? "-")" }.joined(separator: "; "))
    }

    // Helpers that read the saved weeks.
    func saved(_ start: DayKey) -> Week? { s.weeks.first { $0.startDay == start } }
    func all(_ title: String, card: String) -> [(week: DayKey, task: ChecklistTask)] {
        s.weeks.sorted { $0.startDay < $1.startDay }.flatMap { w in
            w.categories.filter { $0.name == card }.flatMap { c in c.tasks.filter { $0.title == title }.map { (w.startDay, $0) } }
        }
    }
    func here(_ title: String, card: String) -> [ChecklistTask] { phone.tasks(card).filter { $0.title == title } }
    func toggle(_ title: String, card: String, dated: DayKey? = nil) {
        guard let t = here(title, card: card).first(where: { dated == nil || $0.expiresOn == dated }) else {
            expect(false, "no “\(title)” in \(card) to check off (week of \(phone.week.startDay))"); return
        }
        s.toggleTask(categoryID: phone.cardID(card), taskID: t.id)
    }
    func setOffered(_ id: UUID?, card: String) {
        guard let id else { expect(false, "nothing added"); return }
        s.setOfferedDate(categoryID: phone.cardID(card), taskID: id)
    }

    // MARK: S1. Setting up the bills, and a month of them (Nov 18 → Dec 14)

    func s1() {
        let p = phone
        let d = p.day
        expect(p.today == d(2099, 11, 18) && p.week.startDay == d(2099, 11, 16), "starts Wed Nov 18, week of Mon Nov 16")
        // Her cards (Edit ▸ + ▸ Create New).
        s.addCategory(name: "Bills", symbol: "dollarsign.circle")
        s.addCategory(name: "Home", symbol: "house")
        s.addCategory(name: "Family", symbol: "person.2")
        step("S1 bills, step 1 (cards)")

        // Rent: Return on a line with a day of the month goes to Smart Add; the date is offered.
        let rent = p.pressReturn("Rent due on the 1st every month", in: "Bills")
        let rentTask = p.tasks("Bills").first { $0.id == rent?.id }
        log("rent added: \(String(describing: rentTask?.title)) offered \(String(describing: rentTask?.offeredDate))")
        expect(rentTask?.offeredDate?.day == d(2099, 12, 1) && rentTask?.offeredDate?.repeats == .monthly, "rent offered Dec 1, every month")
        setOffered(rent?.id, card: "Bills")
        step("S1 bills, step 2 (rent, Set Date)")
        let rentSet = p.task("Rent", in: "Bills")
        expect(rentSet?.expiresOn == d(2099, 12, 1) && rentSet?.dateRepeat == .monthly && rentSet?.mode == .carryOver,
               "Rent: Dec 1, monthly, carrying over until then; got \(String(describing: rentSet?.expiresOn)) \(String(describing: rentSet?.dateRepeat)) \(String(describing: rentSet?.mode))")
        ids["rent"] = rentSet?.id

        // Electric: typed with its day of the month, Every Month picked in the calendar.
        // (The add row with a date picked: Return on words with a date goes to Smart Add, which
        // takes the picked date; the harness's Smart Add has no picks, so she types the name and
        // picks Dec 15, Every Month, as `addTyped` does. The words' own date is tried apart below.)
        let electric = p.addTyped("Electric bill", in: "Bills", date: d(2099, 12, 15), repeats: .monthly)
        step("S1 bills, step 3 (electric, Every Month picked)")
        let e = p.tasks("Bills").first { $0.id == electric?.id }
        log("electric: \(String(describing: e?.mode)) week \(String(describing: electric?.weekStart))")
        p.viewToday()
        ids["electric"] = electric?.id

        // Phone bill: dated the 30th, Every Month.
        let phoneBill = p.addTyped("Phone bill", in: "Bills", date: d(2099, 11, 30), repeats: .monthly)
        step("S1 bills, step 4 (phone bill, Nov 30 monthly)")
        p.viewToday()
        ids["phone"] = phoneBill?.id

        // Car registration: once a year, in January.
        let reg = p.addTyped("Car registration", in: "Bills", date: d(2100, 1, 15), repeats: .yearly)
        step("S1 bills, step 5 (car registration, Jan 15 yearly)")
        log("registration placed in week \(String(describing: reg?.weekStart)); viewing \(p.week.startDay)")
        p.viewToday()

        // A bill with its payment link, by Smart Add: "by the 5th" offered, a bill, a deadline.
        let water = p.pressReturn("Pay water bill by the 5th https://pay.cityutilities.example/account/7731", in: "Bills")
        let w = p.tasks("Bills").first { $0.id == water?.id }
        log("water: “\(String(describing: w?.title))” link \(String(describing: w?.link)) offered \(String(describing: w?.offeredDate))")
        expect(w?.link != nil, "the payment link is on the water bill")
        expect(w?.offeredDate?.day == d(2099, 12, 5) && w?.offeredDate?.repeats == .monthly, "water offered Dec 5 every month")
        setOffered(water?.id, card: "Bills")
        step("S1 bills, step 6 (water bill with link, Set Date)")
        ids["water"] = p.tasks("Bills").first { $0.link != nil }?.id

        // Mom's birthday, Dec 12 (yearly, from the word birthday).
        let mom = p.pressReturn("Mom's birthday Dec 12", in: "Family")
        let m = p.tasks("Family").first { $0.id == mom?.id }
        expect(m?.offeredDate?.day == d(2099, 12, 12) && m?.offeredDate?.repeats == .yearly, "Mom's birthday offered Dec 12, every year; got \(String(describing: m?.offeredDate))")
        setOffered(mom?.id, card: "Family")
        step("S1 bills, step 7 (Mom's birthday, Set Date)")
        p.viewToday()

        // Pay-day every other Friday.
        let pay = p.pressReturn("Payday every other Friday", in: "Bills")
        let pd = p.tasks("Bills").first { $0.id == pay?.id }
        log("payday: “\(String(describing: pd?.title))” \(String(describing: pd?.expiresOn)) \(String(describing: pd?.dateRepeat)) \(String(describing: pd?.mode)) day \(String(describing: pd?.dayOfWeek))")
        expect(pd?.expiresOn == d(2099, 11, 20) && pd?.dateRepeat == .everyTwoWeeks, "payday Fri Nov 20, every 2 weeks")
        step("S1 bills, step 8 (payday every other Friday)")

        // A carry-over chore at home (for S3), and a son's birthday in the new year.
        p.addTyped("Fix the leaky faucet", in: "Home")
        let leo = p.pressReturn("Leo's birthday Jan 9", in: "Family")
        setOffered(leo?.id, card: "Family")
        p.viewToday()
        step("S1 bills, step 9 (faucet, Leo's birthday)")
        dump("set up")
        dumpReminders()
        dumpLater()

        // Day by day.
        p.pass(days: 1)  // Thu Nov 19
        step("S1 bills, step 10 (Thu Nov 19)")
        dumpReminders()
        p.pass(days: 1)  // Fri Nov 20: payday
        toggle("Payday", card: "Bills")
        step("S1 bills, step 11 (payday checked)")
        p.pass(days: 1)  // Sat Nov 21
        step("S1 bills, step 12 (Sat Nov 21: next payday)")
        dump("after payday")
        let paydays = all("Payday", card: "Bills").map { "\($0.week):\($0.task.expiresOn.map { "\($0)" } ?? "-")" }
        log("paydays: \(paydays)")
        expect(all("Payday", card: "Bills").contains { $0.task.expiresOn == d(2099, 12, 4) }, "next payday Dec 4 placed")
        let r = p.pass(days: 2)  // Mon Nov 23
        dumpRollUp(r)
        step("S1 bills, step 13 (new week Nov 23)")
        dump("Nov 23")
        p.pass(days: 4)  // Fri Nov 27: phone bill paid early (it's in its date's week: Later, tap, its week)
        p.view(d(2099, 11, 30))
        toggle("Phone bill", card: "Bills")
        p.viewToday()
        step("S1 bills, step 14 (phone bill paid early, Nov 27, in next week's page)")
        dumpReminders()
        p.pass(days: 2)  // Sun Nov 29
        step("S1 bills, step 15 (Sun Nov 29)")
        dumpReminders()
        let r2 = p.pass(days: 1)  // Mon Nov 30
        dumpRollUp(r2)
        step("S1 bills, step 16 (Mon Nov 30, phone bill's date)")
        dump("Nov 30")
        p.pass(days: 1)  // Tue Dec 1: rent on time
        toggle("Rent", card: "Bills")
        step("S1 bills, step 17 (rent paid Dec 1)")
        p.pass(days: 1)  // Wed Dec 2
        step("S1 bills, step 18 (Dec 2: next rent and phone bill placed)")
        let rents = all("Rent", card: "Bills").map { "\($0.week):\($0.task.expiresOn.map { "\($0)" } ?? "-")\($0.task.isCompleted ? "✓" : "")" }
        let phones = all("Phone bill", card: "Bills").map { "\($0.week):\($0.task.expiresOn.map { "\($0)" } ?? "-")\($0.task.isCompleted ? "✓" : "")" }
        log("rents \(rents); phones \(phones)")
        expect(all("Phone bill", card: "Bills").contains { $0.task.expiresOn == d(2099, 12, 30) }, "December's phone bill placed, Dec 30")
        expect(all("Rent", card: "Bills").contains { $0.task.expiresOn == d(2100, 1, 1) }, "January's rent placed")
        p.pass(days: 2)  // Fri Dec 4: payday
        toggle("Payday", card: "Bills")
        step("S1 bills, step 19 (payday Dec 4)")
        p.pass(days: 1)  // Sat Dec 5: water due, not paid
        step("S1 bills, step 20 (Dec 5, water due)")
        p.pass(days: 1)  // Sun Dec 6: water late
        step("S1 bills, step 21 (Dec 6, water late)")
        dump("Dec 6")
        let r3 = p.pass(days: 1)  // Mon Dec 7
        dumpRollUp(r3)
        step("S1 bills, step 22 (new week Dec 7, water unpaid)")
        dump("Dec 7")
        let lateWater = p.tasks("Bills").first { $0.link != nil && $0.expiresOn == d(2099, 12, 5) }
        expect(lateWater?.isPastDue == true, "water bill late, carried")
        expect(r3?.carriedOver.contains { $0.task.expiresOn == d(2099, 12, 5) } == true, "Last Week: water carried over")
        p.pass(days: 2)  // Wed Dec 9: pays the water bill late
        if let lateWater = p.tasks("Bills").first(where: { $0.link != nil && $0.expiresOn == d(2099, 12, 5) }) {
            s.toggleTask(categoryID: p.cardID("Bills"), taskID: lateWater.id)
        }
        step("S1 bills, step 23 (water paid late, Dec 9)")
        let waters = all("Pay water bill", card: "Bills").map { "\($0.week):\($0.task.expiresOn.map { "\($0)" } ?? "-")\($0.task.isCompleted ? "✓" : "")\($0.task.link == nil ? " NO LINK" : "")" }
        log("waters \(waters)")
        expect(s.weeks.flatMap { $0.categories.flatMap(\.tasks) }.contains { $0.expiresOn == d(2100, 1, 5) && $0.link != nil },
               "January's water bill placed, with its link")

        // The phone bill is really due the 31st: in the week it's in (Dec 28, its date's week:
        // One-Time), she moves December's to Dec 31, Every Month (the date calendar, a later week).
        p.view(d(2099, 12, 30))
        if let dec = p.tasks("Bills").first(where: { $0.title == "Phone bill" && $0.expiresOn == d(2099, 12, 30) }) {
            s.setTaskDate(categoryID: p.cardID("Bills"), taskID: dec.id, lastDay: d(2099, 12, 31), repeats: .monthly)
        } else {
            expect(false, "December's phone bill isn't in the week of Dec 21")
        }
        dump("Dec 28 page, phone bill to the 31st")
        p.viewToday()
        step("S1 bills, step 24 (phone bill moved to the 31st)")
        p.pass(days: 3)  // Sat Dec 12: Mom's birthday
        toggle("Mom's birthday", card: "Family")
        step("S1 bills, step 25 (Mom's birthday checked)")
        p.pass(days: 1)  // Sun Dec 13
        step("S1 bills, step 26 (Dec 13)")
        let moms = all("Mom's birthday", card: "Family").map { "\($0.week):\($0.task.expiresOn.map { "\($0)" } ?? "-")" }
        log("moms \(moms)")
        let r4 = p.pass(days: 1)  // Mon Dec 14
        dumpRollUp(r4)
        step("S1 bills, step 27 (new week Dec 14)")
        dump("Dec 14")
        dumpReminders()
        dumpLater()
    }

    // MARK: S3. Planning ahead (Mon Dec 14)

    func s3() {
        let p = phone
        let d = p.day
        // A one-time errand she won't get to (S2 brings it back).
        p.addTyped("Return library books", in: "Home", mode: .oneTime)
        step("S3 planning, step 1 (one-time errand)")

        // Pages to January (the week of Jan 11) and adds there.
        p.view(d(2100, 1, 13))
        let tax = p.pressReturn("Property tax due Jan 31", in: "Bills")
        let t = p.tasks("Bills").first { $0.id == tax?.id }
        log("property tax on Jan page: “\(String(describing: t?.title))” offered \(String(describing: t?.offeredDate)) date \(String(describing: t?.expiresOn))")
        if t?.offeredDate != nil { setOffered(tax?.id, card: "Bills") }
        step("S3 planning, step 2 (property tax on January's page)")
        let gifts = p.pressReturn("Order gifts by Dec 15", in: "Family")
        let g = p.week.categories.flatMap(\.tasks).first { $0.id == gifts?.id }
        log("gifts typed on January's page: “\(String(describing: g?.title))” offered \(String(describing: g?.offeredDate)) date \(String(describing: g?.expiresOn)) mode \(String(describing: g?.mode)) in week \(String(describing: gifts?.weekStart))")
        dump("January page")
        step("S3 planning, step 3 (gifts by Dec 15, typed on January's page)")
        ids["giftsJan"] = gifts?.id

        // In this week, as she meant it.
        p.viewToday()
        let gifts2 = p.pressReturn("Order gifts by Dec 15", in: "Family")
        let g2 = p.tasks("Family").first { $0.id == gifts2?.id }
        log("gifts typed this week: offered \(String(describing: g2?.offeredDate))")
        if g2?.offeredDate != nil { setOffered(gifts2?.id, card: "Family") }
        step("S3 planning, step 4 (gifts by Dec 15, this week)")

        // Christmas week: a Just this week "Hosting" card, dated and carry-over tasks.
        p.view(d(2099, 12, 23))
        s.addCategory(name: "Hosting", symbol: "fork.knife", thisWeekOnly: true)
        let turkey = p.pressReturn("Pick up the turkey Dec 23", in: "Hosting")
        if let id = turkey?.id, p.tasks("Hosting").first(where: { $0.id == id })?.offeredDate != nil { setOffered(id, card: "Hosting") }
        let grandma = p.pressReturn("Grandma's flight lands Dec 26", in: "Hosting")
        if let id = grandma?.id, p.tasks("Hosting").first(where: { $0.id == id })?.offeredDate != nil { setOffered(id, card: "Hosting") }
        log("Hosting just this week after dated adds: \(p.hasCard("Hosting") ? "\(p.isThisWeekOnly("Hosting"))" : "no card")")
        step("S3 planning, step 5 (Hosting, dated tasks)")
        p.addTyped("Clean the guest room", in: "Hosting", mode: .carryOver)
        log("Hosting just this week after a carry-over add: \(p.isThisWeekOnly("Hosting"))")
        dump("Christmas week")
        step("S3 planning, step 6 (Hosting, a carry-over task)")

        // January's copy of a carried task renamed; then December's original changed.
        p.view(d(2100, 1, 13))
        let janFaucet = p.tasks("Home").first { $0.title == "Fix the leaky faucet" }
        log("January's faucet copy: \(janFaucet.map { "carried \($0.carriedFrom != nil)" } ?? "none")")
        if let janFaucet { s.renameTask(categoryID: p.cardID("Home"), taskID: janFaucet.id, newTitle: "Faucet: call the plumber") }
        step("S3 planning, step 7 (January's copy renamed)")
        p.viewToday()
        if let faucet = p.task("Fix the leaky faucet", in: "Home") {
            s.renameTask(categoryID: p.cardID("Home"), taskID: faucet.id, newTitle: "Fix the kitchen faucet")
        }
        p.view(d(2100, 1, 13))
        log("January after December's rename: \(p.tasks("Home").map(\.title))")
        expect(p.tasks("Home").contains { $0.title == "Faucet: call the plumber" }, "January's copy keeps its own name")
        p.viewToday()
        step("S3 planning, step 8 (December's original renamed)")
        toggle("Fix the kitchen faucet", card: "Home")
        p.view(d(2100, 1, 13))
        log("January after December's check: \(p.tasks("Home").map(\.title))")
        p.viewToday()
        step("S3 planning, step 9 (December's original checked off)")
        toggle("Fix the kitchen faucet", card: "Home")  // a mis-tap: unchecked again
        p.view(d(2100, 1, 13))
        log("January after December's uncheck: \(p.tasks("Home").map(\.title))")
        ids["janFaucetTitleAfterUncheck"] = nil
        expect(p.tasks("Home").contains { $0.title == "Faucet: call the plumber" },
               "unchecked again in December, January's copy is back with the name she gave it; January has \(p.tasks("Home").map(\.title))")
        p.viewToday()
        step("S3 planning, step 10 (December's original unchecked)")
        if let faucet = p.task("Fix the kitchen faucet", in: "Home") {
            s.setTaskDate(categoryID: p.cardID("Home"), taskID: faucet.id, lastDay: d(2099, 12, 22))
        }
        p.view(d(2100, 1, 13))
        log("January after December's date: \(p.tasks("Home").map { "\($0.title) \($0.expiresOn.map { "\($0)" } ?? "-")" })")
        p.viewToday()
        step("S3 planning, step 11 (December's original dated Dec 22)")
        dump("Dec 14 after planning")
        dumpLater()
    }

    // MARK: S2. A missed bill and Last Week (branch: Dec 15 → Dec 21, the electric bill unpaid)

    func s2() {
        let p = phone
        let d = p.day
        p.pass(days: 1)  // Tue Dec 15: the electric bill's date; not paid
        step("S2 missed bill, step 1 (Dec 15)")
        for _ in 0..<5 { p.pass(days: 1) }  // through Sun Dec 20
        step("S2 missed bill, step 2 (Sun Dec 20, still unpaid)")
        dump("Dec 20")
        let rollUp = p.pass(days: 1)  // Mon Dec 21
        dumpRollUp(rollUp)
        dump("Dec 21")
        step("S2 missed bill, step 3 (new week Dec 21)")
        let electric = here("Electric bill", card: "Bills").first { $0.expiresOn == d(2099, 12, 15) }
        expect(electric?.isPastDue == true, "the electric bill is here, late")
        expect(rollUp?.carriedOver.contains { $0.task.title == "Electric bill" } == true, "Last Week: the electric bill carried over")
        expect(rollUp?.leftBehind.contains { $0.task.title == "Return library books" } == true, "Last Week: the library books left behind")
        let januaries = all("Electric bill", card: "Bills").filter { $0.task.expiresOn == d(2100, 1, 15) }
        log("January's electric: \(januaries.map { "\($0.week)" })")
        expect(januaries.count == 1, "one January electric bill")
        // Drop (by mistake), Undo, then pays it.
        if let item = rollUp?.carriedOver.first(where: { $0.task.title == "Electric bill" }) {
            s.deleteTask(categoryID: item.categoryID, taskID: item.id)
            step("S2 missed bill, step 4 (Drop)")
            log("after Drop: electric here \(here("Electric bill", card: "Bills").count); Last Week carried \(s.weekRollUp()?.carriedOver.map(\.task.title) ?? [])")
            s.undoLastDelete()
            step("S2 missed bill, step 5 (Undo)")
            expect(here("Electric bill", card: "Bills").contains { $0.expiresOn == d(2099, 12, 15) && $0.isPastDue == true }, "Undo: the late electric bill is back, late")
        }
        toggle("Electric bill", card: "Bills", dated: d(2099, 12, 15))
        step("S2 missed bill, step 6 (paid)")
        // Brings the one-time errand back.
        if let item = s.weekRollUp()?.leftBehind.first(where: { $0.task.title == "Return library books" }) {
            _ = s.bringIntoCurrentWeek(categoryID: item.categoryID, taskID: item.id, fromWeekStarting: item.weekStart ?? s.weekRollUp()!.weekStart, mode: .carryOver)
            s.addedElsewhere = nil
        }
        expect(p.task("Return library books", in: "Home") != nil, "the library books are in this week")
        step("S2 missed bill, step 7 (Bring)")
        p.relaunch()
        step("S2 missed bill, step 8 (relaunch)")
        p.pass(days: 7)  // Dec 28
        step("S2 missed bill, step 9 (Dec 28)")
        dump("Dec 28 (S2)")
        p.view(d(2100, 1, 13))
        dump("January (S2)")
        expect(here("Electric bill", card: "Bills").filter { $0.expiresOn == d(2100, 1, 15) }.count == 1, "January's electric bill, once")
        expect(here("Electric bill", card: "Bills").allSatisfy { $0.expiresOn != d(2099, 12, 15) }, "December's paid one doesn't come along")
        p.viewToday()
        step("S2 missed bill, step 10 (January's page)")
    }

    // MARK: S4. Two weeks away across the year end (main line: Dec 15 → Jan 4)

    func s4() {
        let p = phone
        let d = p.day
        p.pass(days: 1)  // Tue Dec 15: pays the electric bill on time
        toggle("Electric bill", card: "Bills", dated: d(2099, 12, 15))
        step("S4 away, step 1 (electric paid on time)")
        p.pass(days: 3)  // Fri Dec 18: payday; last open
        toggle("Payday", card: "Bills")
        step("S4 away, step 2 (Fri Dec 18, payday, last open)")
        dumpReminders()
        dumpLater()
        let remindersAway = s.expiryReminders
        log("reminders while away: \(remindersAway.map { "\($0.day) \($0.title)" })")
        let rollUp = p.pass(days: 17)  // Mon Jan 4, 2100
        expect(p.today == d(2100, 1, 4), "back Monday Jan 4")
        dumpRollUp(rollUp)
        dump("Jan 4")
        dumpReminders()
        dumpLater()
        step("S4 away, step 3 (back Mon Jan 4)")
        expect(rollUp?.weekStart == d(2099, 12, 14), "Last Week covers from the week she last opened it (Dec 14); got \(String(describing: rollUp?.weekStart))…\(String(describing: rollUp?.throughWeek))")
        let late = phone.week.categories.flatMap(\.tasks).filter { $0.isPastDue == true }
        log("late: \(late.map { "\($0.title) \($0.expiresOn.map { "\($0)" } ?? "-")" })")
        expect(late.contains { $0.title == "Rent" && $0.expiresOn == d(2100, 1, 1) }, "rent Jan 1, late")
        expect(late.contains { $0.title == "Phone bill" && $0.expiresOn == d(2099, 12, 31) }, "phone bill Dec 31, late")
        expect(all("Payday", card: "Bills").contains { $0.task.expiresOn == d(2100, 1, 15) && $0.task.dateRepeat != nil }, "next payday Jan 15")
        expect(!p.hasCard("Hosting") || !s.weeks.first(where: { $0.startDay == d(2099, 12, 21) })!.categories.contains { $0.name == "Hosting" && $0.isThisWeekOnly },
               "Hosting stayed in Christmas week")
        p.relaunch()
        step("S4 away, step 4 (relaunch)")
    }

    // MARK: S5. Sunday weeks in January with a past-due bill, and back (Jan 4 → Jan 11)

    func s5() {
        let p = phone
        let d = p.day
        s.setWeekStartsOnSunday(true)
        p.viewToday()
        dump("Jan 4, Sunday weeks")
        step("S5 week start, step 1 (Sunday weeks)")
        expect(p.week.startDay == d(2100, 1, 3), "week of Sun Jan 3")
        expect(here("Rent", card: "Bills").contains { $0.expiresOn == d(2100, 1, 1) && $0.isPastDue == true }, "late rent still here")
        expect(here("Phone bill", card: "Bills").contains { $0.expiresOn == d(2099, 12, 31) && $0.isPastDue == true }, "late phone bill still here")
        let phones = all("Phone bill", card: "Bills").map { "\($0.week):\($0.task.expiresOn.map { "\($0)" } ?? "-")\($0.task.isPastDue == true ? " late" : "")" }
        log("phone bills after the switch \(phones)")
        p.pass(days: 2)  // Wed Jan 6: pays the rent
        toggle("Rent", card: "Bills", dated: d(2100, 1, 1))
        step("S5 week start, step 2 (rent paid Jan 6)")
        p.pass(days: 5)  // Mon Jan 11 (week of Sun Jan 10)
        step("S5 week start, step 3 (Jan 11, Sunday weeks)")
        dump("Jan 11, Sunday weeks")
        s.setWeekStartsOnSunday(false)
        p.viewToday()
        dump("Jan 11, Monday weeks again")
        step("S5 week start, step 4 (back to Monday weeks)")
        expect(here("Phone bill", card: "Bills").contains { $0.expiresOn == d(2099, 12, 31) && $0.isPastDue == true }, "the unpaid phone bill is still here, late")
        let phones2 = all("Phone bill", card: "Bills").map { "\($0.week):\($0.task.expiresOn.map { "\($0)" } ?? "-")\($0.task.isPastDue == true ? " late" : "")" }
        let rents = all("Rent", card: "Bills").map { "\($0.week):\($0.task.expiresOn.map { "\($0)" } ?? "-")\($0.task.isCompleted ? "✓" : "")" }
        log("phone bills after switching back \(phones2); rents \(rents)")
        expect(all("Phone bill", card: "Bills").filter { $0.task.expiresOn == d(2100, 1, 31) }.count >= 1, "January's phone bill, Jan 31")
        p.relaunch()
        step("S5 week start, step 5 (relaunch)")
    }

    // MARK: S6. The same bill twice (Jan 11 → Feb)

    func s6() {
        let p = phone
        let d = p.day
        // Types "Rent" again, Every Month picked, Feb 1 (by mistake: it's already there).
        let again = p.addTyped("Rent", in: "Bills", date: d(2100, 2, 1), repeats: .monthly)
        log("second rent went to week \(String(describing: again?.weekStart)); viewing \(p.week.startDay)")
        dump("after the second Rent")
        let card = p.card("Bills")
        log("duplicates marked in Bills: \(card.duplicateTaskIDs.count)")
        step("S6 same bill twice, step 1 (Rent typed again)")
        let rents = all("Rent", card: "Bills").map { "\($0.week):\($0.task.expiresOn.map { "\($0)" } ?? "-") \($0.task.mode) day \($0.task.dayOfWeek.map(String.init) ?? "-")" }
        log("rents \(rents)")
        // Keep Both (the Duplicate mark's dialog), where both are.
        if let mine = again, let other = p.tasks("Bills").first(where: { $0.title == "Rent" && $0.id != mine.id }) {
            s.keepDuplicates(categoryID: p.cardID("Bills"), taskID: other.id)
            step("S6 same bill twice, step 2 (Keep Both)")
            // Then deletes the one she typed.
            s.deleteTask(categoryID: p.cardID("Bills"), taskID: mine.id)
            step("S6 same bill twice, step 3 (deletes the one she typed)")
        } else {
            expect(false, "both rents aren't in the week of \(p.week.startDay): \(p.tasks("Bills").map(\.title))")
        }
        // Next month's rent, in its later week: deleted there.
        p.view(d(2100, 1, 27))
        let feb = here("Rent", card: "Bills").first { $0.expiresOn == d(2100, 2, 1) }
        log("Feb rent in the week of Jan 25: \(feb.map { "carried \($0.carriedFrom != nil), foreseen \(s.isForeseen($0.id))" } ?? "none")")
        if let feb {
            s.deleteTask(categoryID: p.cardID("Bills"), taskID: feb.id)
            step("S6 same bill twice, step 4 (February's rent deleted in its week)")
            p.view(d(2100, 2, 24))
            log("March's rent shown in Feb 22 week after the delete: \(here("Rent", card: "Bills").map { "\($0.expiresOn.map { "\($0)" } ?? "-")" })")
            p.view(d(2100, 1, 27))
            s.undoLastDelete()
            step("S6 same bill twice, step 5 (Undo)")
            log("after Undo, Jan 25 week rents: \(here("Rent", card: "Bills").map { "\($0.expiresOn.map { "\($0)" } ?? "-")" })")
            p.view(d(2100, 2, 24))
            log("March's rent shown in Feb 22 week after Undo: \(here("Rent", card: "Bills").map { "\($0.expiresOn.map { "\($0)" } ?? "-")" })")
        }
        p.viewToday()
        // On through February: the 31st, rent, payday.
        for _ in 0..<5 { p.pass(days: 7); step("S6 same bill twice, February, \(p.today)") }
        let phones = all("Phone bill", card: "Bills").map { "\($0.week):\($0.task.expiresOn.map { "\($0)" } ?? "-")" }
        let rents2 = all("Rent", card: "Bills").map { "\($0.week):\($0.task.expiresOn.map { "\($0)" } ?? "-")\($0.task.isPastDue == true ? " late" : "")" }
        log("phone bills by Feb 15: \(phones); rents \(rents2)")
        dump("Feb 15")
        dumpLater()
        expect(s.weeks.flatMap { $0.categories.flatMap(\.tasks) }.contains { $0.title == "Phone bill" && $0.expiresOn == d(2100, 2, 28) },
               "February's phone bill on Feb 28 (the 31st, clamped)")
    }
}

@MainActor
struct PersonaRosaTests {
    @Test("Rosa's bills: Smart Add dates, Every Month, a link, reminders and a month of paying them (Nov 18 → Dec 14)")
    func scenario1() throws {
        let life = RosaLife()
        life.live = true
        life.s1()
        life.phone.checkSurvivesRelaunch("S1, end")
    }

    @Test("Rosa's missed electric bill: unpaid through its week, Last Week, Drop by mistake, Undo, pay; a one-time errand brought back")
    func scenario2() throws {
        let life = RosaLife()
        life.s1(); life.s3()
        life.live = true
        life.s2()
        life.phone.checkSurvivesRelaunch("S2, end")
    }

    @Test("Rosa plans ahead: January's page, a deadline typed there, a Just this week Hosting card, January's copy renamed then December's changed")
    func scenario3() throws {
        let life = RosaLife()
        life.s1()
        life.live = true
        life.s3()
        life.phone.checkSurvivesRelaunch("S3, end")
    }

    @Test("Rosa away Dec 18 → Jan 4: bills due Dec 31 and Jan 1, the registration, Last Week, Later and reminders")
    func scenario4() throws {
        let life = RosaLife()
        life.s1(); life.s3()
        life.live = true
        life.s4()
        life.phone.checkSurvivesRelaunch("S4, end")
    }

    @Test("Rosa switches to Sunday weeks with late bills, and back a week later")
    func scenario5() throws {
        let life = RosaLife()
        life.s1(); life.s3(); life.s4()
        life.live = true
        life.s5()
        life.phone.checkSurvivesRelaunch("S5, end")
    }

    @Test("Rosa's rent twice: typed again with Every Month, Keep Both, delete one, next month's deleted in its week, Undo; on to February")
    func scenario6() throws {
        let life = RosaLife()
        life.s1(); life.s3(); life.s4(); life.s5()
        life.live = true
        life.s6()
        life.phone.checkSurvivesRelaunch("S6, end")
    }

    // MARK: Minimal repros

    @Test("Repro: a monthly bill paid on its day, then three weeks away: next month's bill never comes, so it's never late")
    func reproSkippedBillAfterAGap() throws {
        let p = RosaPhone(clock: TestClock(2099, 12, 16))  // Wed; the week of Mon Dec 14
        p.store.addCategory(name: "Bills", symbol: "dollarsign.circle")
        // Due Fri Dec 18, Every Month (picked in the add row's calendar).
        let bill = try #require(p.addTyped("Car payment", in: "Bills", date: p.day(2099, 12, 18), repeats: .monthly))
        p.check("repro gap, step 1")
        p.pass(days: 2)  // Fri Dec 18: paid on its day, the last time she opens the app before leaving
        p.store.toggleTask(categoryID: p.cardID("Bills"), taskID: bill.id)
        p.check("repro gap, step 2")
        p.pass(days: 33)  // Wed Jan 20: January's (Jan 18) has gone by unpaid while she was away
        p.check("repro gap, step 3")
        let dates = p.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.filter { $0.title == "Car payment" }.compactMap(\.expiresOn)
        #expect(dates.contains(p.day(2100, 1, 18)), "January's car payment is here, late; the bill's dates are \(dates)")
    }

    @Test("Repro: a date that repeats gets no reminder for its next one until the app is opened after the date")
    func reproNoReminderForNextOneWhileAway() throws {
        let p = RosaPhone(clock: TestClock(2099, 12, 16))
        p.store.addCategory(name: "Bills", symbol: "dollarsign.circle")
        let bill = try #require(p.addTyped("Car payment", in: "Bills", date: p.day(2099, 12, 18), repeats: .monthly))
        p.pass(days: 2)  // Fri Dec 18: paid, then away
        p.store.toggleTask(categoryID: p.cardID("Bills"), taskID: bill.id)
        p.check("repro reminder, step 1")
        #expect(p.store.expiryReminders.contains { $0.day == p.day(2100, 1, 17) },
                "a reminder the day before January's car payment; reminders: \(p.store.expiryReminders.map { "\($0.day) \($0.title)" })")
    }

    @Test("Repro: January's renamed copy of a carry-over task loses its name when December's is checked off by mistake, January looked at, and unchecked")
    func reproRenamedCopyLostOnUncheck() throws {
        let p = RosaPhone(clock: TestClock(2099, 12, 14))
        p.store.addCategory(name: "Home", symbol: "house")
        p.addTyped("Fix the leaky faucet", in: "Home")  // Carry Over, the add row's default
        p.view(weeksAhead: 4)  // January's page: renaming its copy saves that week
        let copy = try #require(p.task("Fix the leaky faucet", in: "Home"))
        p.store.renameTask(categoryID: p.cardID("Home"), taskID: copy.id, newTitle: "Faucet: call the plumber")
        p.viewToday()
        let original = try #require(p.task("Fix the leaky faucet", in: "Home"))
        p.store.toggleTask(categoryID: p.cardID("Home"), taskID: original.id)  // a mis-tap
        p.view(weeksAhead: 4)  // she looks at January: the copy has gone with it
        p.check("repro rename, step 0")
        p.viewToday()
        p.store.toggleTask(categoryID: p.cardID("Home"), taskID: original.id)  // and unchecks it
        p.check("repro rename, step 1")
        p.view(weeksAhead: 4)
        #expect(p.tasks("Home").map(\.title) == ["Faucet: call the plumber"], "January's copy, as she named it; January has \(p.tasks("Home").map(\.title))")
    }

    @Test("Repro: a deadline typed on a later week's page that falls before that week gets no date (Order gifts by Dec 15, typed on January's page)")
    func reproDeadlineBeforeViewedWeekLost() throws {
        let p = RosaPhone(clock: TestClock(2099, 12, 14))
        p.store.addCategory(name: "Family", symbol: "person.2")
        p.view(weeksAhead: 4)  // January's page
        let placed = try #require(p.pressReturn("Order gifts by Dec 15", in: "Family"))
        let task = p.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.id == placed.id }
        p.check("repro deadline, step 1")
        #expect(task?.offeredDate?.day == p.day(2099, 12, 15) || task?.expiresOn == p.day(2099, 12, 15),
                "Dec 15 offered or set (tomorrow); got “\(task?.title ?? "-")”, offered \(String(describing: task?.offeredDate?.day)), in the week of \(placed.weekStart)")
    }

    @Test("Repro: two Rents due the same day in one card aren't marked Duplicate (one carried in with no day, one typed with its date's day)")
    func reproSameDayRentsNotMarked() throws {
        let p = RosaPhone(clock: TestClock(2100, 1, 13))  // Wed; the week of Jan 11
        p.store.addCategory(name: "Bills", symbol: "dollarsign.circle")
        let rent = try #require(p.pressReturn("Rent due on the 1st every month", in: "Bills"))
        p.store.setOfferedDate(categoryID: p.cardID("Bills"), taskID: rent.id)  // Feb 1, carrying over until then
        // Typed again, Feb 1 and Every Month picked: One-Time, into the week of Feb 1.
        let again = try #require(p.addTyped("Rent", in: "Bills", date: p.day(2100, 2, 1), repeats: .monthly))
        p.check("repro duplicate, step 1")
        #expect(p.week.startDay == p.day(2100, 2, 1))
        let rents = p.tasks("Bills").filter { $0.title == "Rent" }
        #expect(rents.count == 2 && rents.allSatisfy { $0.expiresOn == p.day(2100, 2, 1) }, "both Rents, Feb 1, in its week")
        #expect(p.card("Bills").duplicateTaskIDs.contains(again.id),
                "the typed Rent is marked Duplicate (days: \(rents.map { $0.dayOfWeek.map(String.init) ?? "none" }))")
    }
}
