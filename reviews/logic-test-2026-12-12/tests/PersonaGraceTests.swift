//
//  PersonaGraceTests.swift
//  TasquelTests
//
//  /logic-test, 2026-11-29, on Tasquel 1.2 (release-1.2 at 8fd396f, build 16).
//  Grace's phone: the store on throwaway data with a fake clock, the app's own new-day and
//  relaunch steps, the add row's two ways of adding (Return and Smart Add, rules only), and
//  the invariants checked after every step. The harness is shared by every tester: don't
//  change it. Add your scenarios in `PersonaGraceTests` at the bottom.
//

import Testing
import Foundation
@testable import Tasquel

/// Grace's phone: one store on one folder and defaults suite, with the clock they live by.
@MainActor
final class GracePhone {
    let directory: URL
    let defaults: UserDefaults
    let clock: TestClock
    private(set) var store: ChecklistStore
    /// The Last Week sheet that opened by itself on the latest new week (`takeRollUpForNewWeek`).
    private(set) var lastRollUp: WeekRollUp?

    /// Day one: noon on Wednesday 2099-03-04 in New York (its week starts Mon 2099-03-02),
    /// unless a scenario needs another (`TestClock(y, m, d, hour:, timeZone:)`).
    init(clock: TestClock = TestClock(2099, 3, 4)) {
        directory = FileManager.default.temporaryDirectory.appending(path: "Grace-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defaults = UserDefaults(suiteName: "Grace-\(UUID().uuidString)")!
        self.clock = clock
        store = Self.makeStore(directory: directory, defaults: defaults, clock: clock)
        // (A first launch shows the welcome, so Last Week doesn't open: `openRollUpIfNewWeek`.)
    }

    /// As the project's tests make one. `linkNamer` stays nil: a test store never goes online.
    static func makeStore(directory: URL, defaults: UserDefaults, clock: TestClock) -> ChecklistStore {
        ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
    }

    // MARK: Time, as the app lives it

    /// Days go by, and Grace opens the app (away more than 15 minutes): it shows today's week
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
        // As `finishSmartAdd` does since 1.3: a Just this week card takes the add row's mode.
        if thisWeekOnly {
            parsed.mode = defaultMode
        } else if parsed.mode == .oneTime, !TaskTextHints.saysMode(text, dateRepeats: found?.repeats != nil) { parsed.mode = defaultMode }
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
        var toldOrKept = Set<String>()
        for week in s.weeks {
            for card in week.categories {
                for task in card.tasks where task.dateRepeat != nil {
                    if let date = task.expiresOn {
                        fail(date >= today, "“\(task.title)” in \(card.name) (week of \(week.startDay)) still repeats \(task.dateRepeat!) from \(date), gone by")
                    }
                    // Marked Duplicate, or kept both (Keep Both): the mark's to settle (fix C, 2026-12-14).
                    if task.keepsDuplicate || card.duplicateTaskIDs.contains(task.id) { toldOrKept.insert("\(card.name.lowercased()) | \(DuplicateNames.key(task.title))") }
                    repeatingLines["\(card.name.lowercased()) | \(DuplicateNames.key(task.title))", default: []].insert(lines.first(of: task.id))
                }
            }
        }
        for (key, found) in repeatingLines where !toldOrKept.contains(key) {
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

        // 9. The week's drop-down (`weekOverview`, `skipped(in:)`): each group lists tasks of the
        //    week on screen, still to do, each once; Skipped lists the week's skips, each once,
        //    in cards of the week, Bring Back only in this week or later ones.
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
            let skips = s.skipped(in: viewed)
            let cardIDs = Set(viewed.categories.map(\.id))
            fail(Set(skips.map(\.id)).count == skips.count, "Skipped lists a skip twice")
            for line in skips {
                fail(cardIDs.contains(line.categoryID), "Skipped lists “\(line.title)” in a card not in the week")
                fail(!(line.canBringBack && s.isPastWeek(viewed)), "Skipped offers Bring Back for “\(line.title)” in a past week")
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
        // As sets: the same reminders can come in another order (nothing schedules by order).
        #expect(again.expiryReminders.sorted { $0.id < $1.id } == store.expiryReminders.sorted { $0.id < $1.id },
                "\(step): reminders differ after relaunch", sourceLocation: sourceLocation)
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


// MARK: - Grace's scenarios (the tester adds these below)

/// Grace's own moves, made as the controls make them.
@MainActor
extension GracePhone {
    /// A task in a card whose name starts with `prefix` (Smart Add picks the name).
    func find(_ prefix: String, in name: String) -> ChecklistTask? {
        tasks(name).first { $0.title.lowercased().hasPrefix(prefix.lowercased()) }
    }
    /// The goal row's + (or −) tapped `times` times (`addQuickProgress`: the step, `onWeekday` the picked dot).
    func tap(_ prefix: String, in name: String, times: Int = 1, minus: Bool = false, onWeekday day: Int? = nil) {
        for _ in 0..<times {
            guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
            store.logGoal(categoryID: cardID(name), taskID: t.id, amount: (minus ? -1 : 1) * t.goalStepOrAutomatic, onWeekday: day)
        }
    }
    /// Type an amount, ✓ (`addTypedAmount`).
    func typeAmount(_ amount: Double, _ prefix: String, in name: String, onWeekday day: Int? = nil) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        store.logGoal(categoryID: cardID(name), taskID: t.id, amount: amount, onWeekday: day)
    }
    /// The type/mode popup's mode (`onSelectMode`).
    func pickMode(_ mode: TaskMode, _ prefix: String, in name: String) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        store.updateTaskMode(categoryID: cardID(name), taskID: t.id, mode: mode)
    }
    func item(_ title: String, of prefix: String, in name: String) -> SubTask? {
        find(prefix, in: name)?.subtasks.first { $0.title == title }
    }
    func tick(_ title: String, of prefix: String, in name: String) {
        guard let t = find(prefix, in: name), let i = t.subtasks.first(where: { $0.title == title }) else {
            Issue.record("no item “\(title)” in \(prefix)"); return
        }
        store.toggleSubtask(categoryID: cardID(name), taskID: t.id, subtaskID: i.id)
    }
    func describe(_ name: String) -> String {
        "\(name) @ \(week.startDay): " + tasks(name).map { t in
            var s = "[\(t.title) | \(t.taskType) \(t.mode)\(t.isCompleted ? " ✓" : "")"
            if t.taskType == .goal {
                s += " \(t.goalProgress ?? 0)/\(t.goalTarget ?? 0)\(t.isDayGoal ? " day" : "")\(t.isLimitGoal ? " limit" : "") days=\(t.goalDayProgress ?? []) off=\(t.goalOffWeekProgress ?? [:]) open=\(t.goalOpenWeekdays ?? [])"
            }
            if let d = t.expiresOn { s += " date \(d)\(t.dateRepeat.map { " \($0)" } ?? "")" }
            if let d = t.dayOfWeek { s += " day \(d)" }
            if !t.subtasks.isEmpty { s += " items " + t.subtasks.map { "\($0.title)\($0.isCompleted ? "✓" : "")" }.joined(separator: ",") }
            return s + "]"
        }.joined(separator: " ")
    }
    func dump(_ label: String) {
        print("GRACE \(label) now=\(clock.now) today=\(today) viewing=\(week.startDay) sunday=\(store.weekStartsOnSunday)")
        for c in week.categories { print("GRACE   \(describe(c.name))\(c.isThisWeekOnly ? " (just this week)" : "")") }
    }
}

/// Steps after one another on one phone; a replay (`checks` off) brings a later scenario's
/// phone to where the last one left off without counting its checks twice.
@MainActor
final class GraceLife {
    let phone = GracePhone()
    var checks = true
    var weekOfMar9Roll: WeekRollUp?
    func check(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        if checks { phone.check(step, sourceLocation: sourceLocation) }
    }
    func expect(_ ok: Bool, _ message: @autoclosure () -> String, sourceLocation: SourceLocation = #_sourceLocation) {
        if checks { #expect(ok, "\(message())", sourceLocation: sourceLocation) }
    }

    // 1. Goals across the DST Sunday, logged at night.
    func scenario1() {
        let p = phone
        p.store.dismissWelcome()
        for (name, symbol) in [("Health", "heart"), ("Groceries", "cart"), ("Study", "book")] {
            p.store.addCategory(name: name, symbol: symbol)
        }
        check("DST goals, step 1 (cards)")
        p.smartAdd("Water 8 glasses a day", in: "Health")
        p.smartAdd("Screen time no more than 2 hours a day", in: "Health")
        p.smartAdd("Gym 3x per week", in: "Health")
        p.smartAdd("Takeout no more than 2 times this week", in: "Health")
        // Typed with picks: a Repeating goal, then its Target (`setGoal`).
        if let read = p.addTyped("Read", in: "Study", type: .goal, mode: .repeating) {
            p.store.setGoalTarget(categoryID: p.cardID("Study"), taskID: read.id, target: 100, kind: .custom, unit: "pages")
        }
        p.dump("after adds")
        check("DST goals, step 2 (goals added)")
        // Her goals are weekly routines: Repeating, from the type/mode popup, where Smart Add didn't say.
        for g in ["Water", "Screen", "Gym", "Takeout"] where p.find(g, in: "Health")?.mode != .repeating {
            p.pickMode(.repeating, g, in: "Health")
        }
        p.dump("after modes")
        check("DST goals, step 3 (made repeating)")
        expect(p.find("Water", in: "Health")?.isDayGoal == true, "Water is a Day goal")
        expect(p.find("Screen", in: "Health")?.isLimitGoal == true && p.find("Screen", in: "Health")?.isDayGoal == true, "Screen time is a Day limit")
        expect(p.find("Gym", in: "Health")?.isDayGoal == false, "Gym is a Week goal")

        p.pass(days: 1, hour: 21)  // Thu Mar 5
        p.tap("Water", in: "Health", times: 8)
        p.typeAmount(90, "Screen", in: "Health")
        p.tap("Gym", in: "Health")
        check("DST goals, step 4 (Thu)")
        p.pass(days: 1, hour: 22)  // Fri Mar 6
        p.tap("Water", in: "Health", times: 5)
        p.tap("Screen", in: "Health", times: 5)  // 5 × 30m = 2h 30m: over
        p.typeAmount(40, "Read", in: "Study")
        check("DST goals, step 5 (Fri)")
        p.pass(days: 1, hour: 23)  // Sat Mar 7, 23:00
        p.tap("Water", in: "Health", times: 8)
        p.typeAmount(60, "Screen", in: "Health")
        p.tap("Gym", in: "Health")
        p.tap("Takeout", in: "Health")
        check("DST goals, step 6 (Sat 23:00)")
        p.pass(days: 1, hour: 0)  // Sun Mar 8, 00:00, before the clocks go forward
        expect(p.today == p.day(2099, 3, 8), "Sunday at 00:00 is Sunday (\(p.today))")
        p.tap("Water", in: "Health", times: 2)
        p.typeAmount(30, "Screen", in: "Health")
        check("DST goals, step 7 (Sun 00:00)")
        p.pass(days: 0, hour: 2)  // 02:00 doesn't exist: 03:00 EDT
        p.tap("Water", in: "Health")
        p.tap("Gym", in: "Health")
        check("DST goals, step 8 (Sun 03:00 EDT)")
        let water = p.find("Water", in: "Health")
        expect(water?.goalProgress(onWeekday: 7) == 8, "Saturday's 8 glasses on Saturday: \(water?.goalDayProgress ?? [])")
        expect(water?.goalProgress(onWeekday: 1) == 3, "Sunday's 3 glasses on Sunday: \(water?.goalDayProgress ?? [])")
        let screen = p.find("Screen", in: "Health")
        expect(screen?.goalProgress(onWeekday: 7) == 60 && screen?.goalProgress(onWeekday: 1) == 30,
               "screen time by day: \(screen?.goalDayProgress ?? [])")
        p.pass(days: 0, hour: 23)  // Sun 23:00
        p.typeAmount(30, "Read", in: "Study")
        p.dump("Sunday night")
        check("DST goals, step 9 (Sun 23:00)")
        let roll = p.pass(days: 1, hour: 0)  // Mon Mar 9 00:00: a new week
        weekOfMar9Roll = roll
        p.dump("Mon Mar 9")
        check("DST goals, step 10 (new week)")
        expect(roll != nil, "Last Week opened on the new week")
        if let roll, checks {
            let names = { (items: [WeekOverview.Item]) in items.map(\.task.title) }
            print("GRACE rollup done=\(names(roll.done)) goals=\(names(roll.goals)) met=\(names(roll.goalsMet)) partway=\(names(roll.goalsPartway)) kept=\(names(roll.limitsKept)) over=\(names(roll.limitsOver)) limitsPartway=\(names(roll.limitsPartway))")
            #expect(names(roll.goalsMet).contains { $0.hasPrefix("Gym") }, "Gym 3/3: met")
            #expect(names(roll.goalsPartway).contains { $0.hasPrefix("Water") }, "Water 2 of its days: partway")
            #expect(names(roll.goalsPartway).contains { $0.hasPrefix("Read") }, "Read 70/100: partway")
            #expect(names(roll.limitsKept).contains { $0.hasPrefix("Takeout") }, "Takeout 1 of 2: kept under")
            #expect(names(roll.limitsOver).contains { $0.hasPrefix("Screen") }, "Screen time over on Friday: over")
        }
        // This week's copies start from zero.
        for g in ["Water", "Screen", "Gym", "Takeout"] {
            expect((p.find(g, in: "Health")?.goalProgress ?? 0) == 0, "\(g) starts the week at zero")
        }
    }

    // 2. The standing grocery list.
    func scenario2() {
        let p = phone
        p.pass(days: 0, hour: 8)  // Mon Mar 9, 08:00
        guard let list = p.addTyped("Standing list", in: "Groceries", type: .list, mode: .repeating) else {
            Issue.record("no list"); return
        }
        for item in ["Eggs", "Milk", "Rice", "Spinach", "Coffee"] {
            p.store.addSubtask(categoryID: p.cardID("Groceries"), taskID: list.id, title: item)
        }
        check("Grocery list, step 1 (list)")
        for item in ["Eggs", "Milk", "Rice"] { p.tick(item, of: "Standing", in: "Groceries") }
        check("Grocery list, step 2 (ticked three)")
        p.pass(days: 7, hour: 9)  // Mon Mar 16
        p.dump("Mon Mar 16")
        check("Grocery list, step 3 (next week)")
        let back = p.find("Standing", in: "Groceries")
        expect(back != nil, "the repeating list came back")
        expect(["Eggs", "Milk", "Rice"].allSatisfy { p.item($0, of: "Standing", in: "Groceries")?.isCompleted == true },
               "it came back with its checks (the user's rule, 2026-11-26): \(p.describe("Groceries"))")
        // She needs eggs and milk again: untick them one by one.
        p.tick("Eggs", of: "Standing", in: "Groceries")
        check("Grocery list, step 4 (unticked Eggs)")
        p.tick("Milk", of: "Standing", in: "Groceries")
        check("Grocery list, step 5 (unticked Milk)")
        // Pages ahead and puts something there: the week of Mar 23 is saved.
        p.view(weeksAhead: 1)
        p.addTyped("Pick up new badge", in: "Study")
        p.dump("Mar 23 saved")
        check("Grocery list, step 6 (later week saved)")
        expect(p.item("Rice", of: "Standing", in: "Groceries")?.isCompleted == true
               && p.item("Eggs", of: "Standing", in: "Groceries")?.isCompleted == false,
               "the later week's copy has this week's checks: \(p.describe("Groceries"))")
        // Back to this week: changes checks and items.
        p.viewToday()
        p.tick("Rice", of: "Standing", in: "Groceries")      // unticked
        p.tick("Spinach", of: "Standing", in: "Groceries")   // ticked
        if let l = p.find("Standing", in: "Groceries") {
            p.store.addSubtask(categoryID: p.cardID("Groceries"), taskID: l.id, title: "Oat milk")
            if let coffee = l.subtasks.first(where: { $0.title == "Coffee" }) {
                p.store.deleteSubtask(categoryID: p.cardID("Groceries"), taskID: l.id, subtaskID: coffee.id)
            }
        }
        check("Grocery list, step 7 (this week's checks and items changed)")
        p.view(weeksAhead: 1)
        p.dump("Mar 23 after this week's changes")
        check("Grocery list, step 8 (later week viewed)")
        let later = p.find("Standing", in: "Groceries")
        expect(later?.subtasks.contains { $0.title == "Oat milk" } == true, "the later week's untouched copy has Oat milk")
        expect(later?.subtasks.contains { $0.title == "Coffee" } == false, "the later week's untouched copy lost Coffee")
        expect(p.item("Spinach", of: "Standing", in: "Groceries")?.isCompleted == true
               && p.item("Rice", of: "Standing", in: "Groceries")?.isCompleted == false,
               "the later week's untouched copy follows this week's checks: \(p.describe("Groceries"))")
        // She ticks Coffee… no, Eggs, in the later week: its checks are its own from now on.
        p.tick("Eggs", of: "Standing", in: "Groceries")
        p.viewToday()
        p.tick("Milk", of: "Standing", in: "Groceries")
        p.view(weeksAhead: 1)
        p.dump("Mar 23 after its own tick")
        check("Grocery list, step 9 (later week's own check)")
        expect(p.item("Eggs", of: "Standing", in: "Groceries")?.isCompleted == true, "the later week keeps its own Eggs tick")
        p.viewToday()
        check("Grocery list, step 10 (back to this week)")
    }

    // 3. Sunday weeks mid-month.
    func scenario3() {
        let p = phone
        p.pass(days: 0, hour: 20)  // Mon Mar 16, evening
        p.tap("Water", in: "Health", times: 8)
        p.addTyped("Course module 3", in: "Study", day: 6)  // carry over, Friday
        check("Sunday weeks, step 1 (Mon)")
        p.pass(days: 1, hour: 21)  // Tue
        p.tap("Water", in: "Health", times: 6)
        p.tap("Gym", in: "Health")
        p.typeAmount(25, "Read", in: "Study")
        check("Sunday weeks, step 2 (Tue)")
        p.pass(days: 1, hour: 21)  // Wed
        p.tap("Water", in: "Health", times: 8)
        check("Sunday weeks, step 3 (Wed)")
        p.pass(days: 1, hour: 12)  // Thu Mar 19
        p.tap("Water", in: "Health", times: 3)
        p.dump("Thu before the switch")
        let before = p.find("Water", in: "Health")
        p.store.setWeekStartsOnSunday(true)
        p.dump("Thu after the switch")
        check("Sunday weeks, step 4 (switched to Sunday)")
        expect(p.week.startDay == p.day(2099, 3, 15), "the week is Sun Mar 15 (\(p.week.startDay))")
        let after = p.find("Water", in: "Health")
        for wd in 2...5 {
            expect(after?.goalProgress(onWeekday: wd) == before?.goalProgress(onWeekday: wd),
                   "Water's \(wd) amount kept on its day: \(before?.goalDayProgress ?? []) → \(after?.goalDayProgress ?? [])")
        }
        expect(after?.goalProgress == before?.goalProgress, "Water's total kept")
        expect(p.find("Course module 3", in: "Study")?.dayOfWeek == 6, "Course module 3 still on Friday")
        expect(p.find("Gym", in: "Health")?.goalProgress == 1, "Gym 1 so far")
        p.tap("Water", in: "Health", times: 5)  // Thu: 8
        check("Sunday weeks, step 5 (Thu more)")
        p.pass(days: 1, hour: 23)  // Fri Mar 20
        p.tap("Water", in: "Health", times: 8)
        check("Sunday weeks, step 6 (Fri)")
        p.pass(days: 1, hour: 22)  // Sat Mar 21
        p.tap("Water", in: "Health", times: 8)
        p.tap("Gym", in: "Health")
        p.typeAmount(30, "Read", in: "Study")
        check("Sunday weeks, step 7 (Sat)")
        let roll = p.pass(days: 1, hour: 10)  // Sun Mar 22: a new (Sunday) week
        p.dump("Sun Mar 22")
        check("Sunday weeks, step 8 (Sunday week)")
        if let roll, checks {
            let names = { (items: [WeekOverview.Item]) in items.map(\.task.title) }
            print("GRACE rollup Sun22 weekStart=\(roll.weekStart) through=\(roll.throughWeek) done=\(names(roll.done)) partway=\(names(roll.goalsPartway)) carried=\(names(roll.carriedOver)) left=\(names(roll.leftBehind))")
            #expect(roll.weekStart == p.day(2099, 3, 15), "Last Week is the Sunday week of Mar 15 (\(roll.weekStart))")
            #expect(names(roll.carriedOver).contains("Course module 3"), "Course module 3 carried over")
        } else { expect(false, "Last Week opened on Sun Mar 22") }
        expect(p.find("Course module 3", in: "Study") != nil, "Course module 3 is here")
        expect(p.item("Eggs", of: "Standing", in: "Groceries")?.isCompleted == true, "the saved week's own Eggs tick")
        p.tap("Water", in: "Health", times: 8)  // Sunday
        check("Sunday weeks, step 9 (Sun logged)")
        p.pass(days: 1, hour: 21)  // Mon Mar 23
        p.tap("Water", in: "Health", times: 4)
        check("Sunday weeks, step 10 (Mon)")
        p.pass(days: 1, hour: 9)  // Tue Mar 24
        let water22 = p.find("Water", in: "Health")
        p.store.setWeekStartsOnSunday(false)
        p.dump("Tue after switching back")
        check("Sunday weeks, step 11 (back to Monday)")
        expect(p.week.startDay == p.day(2099, 3, 23), "the week is Mon Mar 23 (\(p.week.startDay))")
        let water23 = p.find("Water", in: "Health")
        expect(water23?.goalProgress == water22?.goalProgress, "Water's total kept across the switch back")
        expect(water23?.goalProgress(onWeekday: 2) == 4, "Monday's 4 on Monday: \(water23?.goalDayProgress ?? [])")
        // JB's pick 4a (2026-12-14): late after its date's week, it has no day.
        expect(p.find("Course module 3", in: "Study")?.dayOfWeek == nil, "Course module 3, late since Fri Mar 20, still has a day")
        // Last week, as it was.
        p.view(weeksAhead: -1)
        p.dump("last week after switching back")
        let lastWater = p.find("Water", in: "Health")
        expect(lastWater?.goalDaysMet == 5, "last week's Water met on 5 days still: \(lastWater?.goalDayProgress ?? [])")
        p.viewToday()
        check("Sunday weeks, step 12 (back to this week)")
        p.store.toggleTask(categoryID: p.cardID("Study"), taskID: p.find("Course module 3", in: "Study")!.id)
        check("Sunday weeks, step 13 (module done)")
    }

    // 4. Three weeks' leave across a month end.
    func scenario4() {
        let p = phone
        p.pass(days: 1, hour: 19)  // Wed Mar 25
        p.smartAdd("CPR recertification April 14 every year", in: "Study")
        if let cpr = p.find("CPR", in: "Study"), cpr.offeredDate != nil {
            p.store.setOfferedDate(categoryID: p.cardID("Study"), taskID: cpr.id)
        }
        p.dump("after CPR")
        check("Leave, step 1 (CPR)")
        p.smartAdd("Practice CPR 4 hours by April 10", in: "Study")
        if let practice = p.find("Practice", in: "Study"), practice.offeredDate != nil {
            p.store.setOfferedDate(categoryID: p.cardID("Study"), taskID: practice.id)
        }
        // A monthly goal: Run 20 miles, Carry Over picked, dated Apr 30, Every Month.
        if let run = p.addTyped("Run", in: "Health", type: .goal, mode: .carryOver, date: p.day(2099, 4, 30), repeats: .monthly) {
            p.store.setGoalTarget(categoryID: p.cardID("Health"), taskID: run.id, target: 20, kind: .custom, unit: "miles")
        }
        p.dump("before leave")
        check("Leave, step 2 (goals with dates)")
        p.pass(days: 1, hour: 22)  // Thu Mar 26
        p.typeAmount(5, "Run", in: "Health")
        p.typeAmount(60, "Practice", in: "Study")
        p.tap("Water", in: "Health", times: 8)
        check("Leave, step 3 (Thu)")
        p.pass(days: 1, hour: 7)  // Fri Mar 27, after a night shift: last open
        p.typeAmount(4, "Run", in: "Health")
        p.tap("Gym", in: "Health")
        check("Leave, step 4 (last open)")
        let roll = p.pass(days: 24, hour: 15)  // Mon Apr 20
        p.dump("back Apr 20")
        print("GRACE saved weeks: \(p.store.weeks.map(\.startDay).sorted())")
        check("Leave, step 5 (back)")
        if let roll, checks {
            let names = { (items: [WeekOverview.Item]) in items.map { "\($0.task.title)@\($0.weekStart.map { "\($0)" } ?? "-")" } }
            print("GRACE rollup Apr20 weekStart=\(roll.weekStart) through=\(roll.throughWeek) done=\(names(roll.done)) goals=\(names(roll.goals)) partway=\(names(roll.goalsPartway)) carried=\(names(roll.carriedOver)) left=\(names(roll.leftBehind)) ranOut=\(roll.ranOut.count) backOn=\(roll.backOn.values.map { "\($0)" })")
            #expect(roll.weekStart == p.day(2099, 3, 23), "Last Week covers from the week of Mar 23 (\(roll.weekStart))")
            // A Carry Over date is a deadline (Missed dates, 2026-12-12): CPR, missed while she
            // was away, is here late, carried over, until it's done.
            #expect(roll.carriedOver.contains { $0.task.title.hasPrefix("CPR") }, "CPR recertification, missed while she was away, carried over late")
            #expect(roll.leftBehind.contains { $0.task.title.hasPrefix("Practice") } || roll.goals.contains { $0.task.title.hasPrefix("Practice") },
                    "Practice CPR (dated Apr 10) is said")
        } else { expect(false, "Last Week opened on Apr 20") }
        expect(p.find("Run", in: "Health")?.goalProgress == 9, "Run's 9 miles carried, until Apr 30: \(p.describe("Health"))")
        expect(p.find("Gym", in: "Health")?.goalProgress ?? 0 == 0, "Gym starts at zero")
        p.view(weeksAhead: 1)
        p.dump("Apr 27 preview")
        check("Leave, step 6 (next week paged)")
        p.viewToday()
        check("Leave, step 7")
    }

    // 5. A Just this week "Night shifts" card.
    func scenario5() {
        let p = phone
        p.pass(days: 0, hour: 18)  // Mon Apr 20, evening
        p.store.addCategory(name: "Night shifts", symbol: "moon.stars", thisWeekOnly: true)
        check("Night shifts, step 1 (card)")
        p.smartAdd("Caffeine no more than 3 cups a day", in: "Night shifts")
        p.smartAdd("Meditate 10 min daily", in: "Night shifts")
        if let bag = p.addTyped("Night bag", in: "Night shifts", type: .list) {
            for item in ["Snacks", "Compression socks", "Charger"] {
                p.store.addSubtask(categoryID: p.cardID("Night shifts"), taskID: bag.id, title: item)
            }
        }
        p.dump("night shifts")
        print("GRACE night shifts just this week: \(p.isThisWeekOnly("Night shifts"))")
        check("Night shifts, step 2 (tasks)")
        expect(p.isThisWeekOnly("Night shifts"), "Night shifts is still Just this week after its Smart Adds")
        if !p.isThisWeekOnly("Night shifts") {
            // She sees the chip unticked and ticks it again (the card's edit mode).
            p.store.setCategoryThisWeekOnly(p.cardID("Night shifts"), true)
            p.dump("night shifts on again")
            check("Night shifts, step 2b (Just this week on again)")
        }
        p.pass(days: 1, hour: 23)  // Tue
        p.tap("Caffeine", in: "Night shifts", times: 2)
        p.tap("Meditate", in: "Night shifts")
        p.tick("Charger", of: "Night bag", in: "Night shifts")
        check("Night shifts, step 3 (Tue night)")
        p.pass(days: 2, hour: 9)  // Thu Apr 23: her rota continues: not just this week
        let modesBefore = p.tasks("Night shifts").map { "\($0.title) \($0.mode)" }
        p.store.setCategoryThisWeekOnly(p.cardID("Night shifts"), false)
        p.dump("night shifts kept")
        print("GRACE modes before \(modesBefore)")
        check("Night shifts, step 4 (Just this week off)")
        expect(p.find("Meditate", in: "Night shifts")?.goalProgress(onWeekday: 3) == 10, "Tuesday's 10 minutes kept through the mode changes")
        // Smart Add in a Just this week card makes it One-Time, the add row's mode (1.3), with no
        // other to go back to.
        expect(p.find("Meditate", in: "Night shifts")?.mode == .oneTime, "Meditate stays One-Time, as it was added")
        p.view(weeksAhead: 1)
        p.dump("Apr 27 preview, night shifts")
        check("Night shifts, step 5 (next week previewed)")
        p.viewToday()
        let roll = p.pass(days: 4, hour: 19)  // Mon Apr 27
        p.dump("Apr 27")
        check("Night shifts, step 6 (next week)")
        expect(p.hasCard("Night shifts"), "the card came back next week")
        if let roll { print("GRACE rollup Apr27 left=\(roll.leftBehind.map(\.task.title)) carried=\(roll.carriedOver.map(\.task.title)) goals=\(roll.goals.map(\.task.title))") }
    }

    // 6. Undo.
    func scenario6() {
        let p = phone
        p.pass(days: 0, hour: 20)  // Mon Apr 27
        p.tap("Water", in: "Health", times: 6)
        check("Undo, step 1 (water logged)")
        let waterID = p.find("Water", in: "Health")?.id
        p.store.deleteTask(categoryID: p.cardID("Health"), taskID: waterID!)  // swipe, trash
        check("Undo, step 2 (water deleted)")
        p.tap("Gym", in: "Health")
        expect(p.store.lastDelete == nil, "a log ends the Undo (any other save)")
        p.store.undoLastDelete()
        check("Undo, step 3 (log, then Undo)")
        print("GRACE water after log+undo: \(String(describing: p.find("Water", in: "Health")))")
        // The grocery list deleted in a later week, then Undo.
        p.view(weeksAhead: 1)
        let list = p.find("Standing", in: "Groceries")
        expect(list != nil, "the grocery list is in next week")
        if let list { p.store.deleteTask(categoryID: p.cardID("Groceries"), taskID: list.id) }
        check("Undo, step 4 (list deleted next week)")
        p.store.undoLastDelete()
        p.dump("May 4 after undo")
        check("Undo, step 5 (Undo)")
        expect(p.find("Standing", in: "Groceries") != nil, "Undo brings the list back next week")
        p.viewToday()
        p.relaunch()
        check("Undo, step 6 (relaunch)")
        p.view(weeksAhead: 1)
        expect(p.find("Standing", in: "Groceries") != nil, "after a relaunch the list is still in next week")
        p.viewToday()
        check("Undo, step 7")
    }
}

@MainActor
@Suite(.serialized)
struct PersonaGraceTests {
    @Test("Grace's goals across the DST Sunday, logged at night: Day goal, Day limit, Week goal and limit, Last Week")
    func scenario1() {
        let life = GraceLife()
        life.scenario1()
        life.phone.checkSurvivesRelaunch("DST goals, end")
    }

    @Test("Grace's standing grocery list: repeating list's checks, a later saved week, Last Week")
    func scenario2() {
        let life = GraceLife()
        life.checks = false; life.scenario1(); life.checks = true
        life.scenario2()
        life.phone.checkSurvivesRelaunch("Grocery list, end")
    }

    @Test("Grace's Sunday weeks mid-month: week start × Day goal amounts × a carry-over with a day")
    func scenario3() {
        let life = GraceLife()
        life.checks = false; life.scenario1(); life.scenario2(); life.checks = true
        life.scenario3()
        life.phone.checkSurvivesRelaunch("Sunday weeks, end")
    }

    @Test("Grace's three weeks' leave across a month end: yearly date, dated goals, Last Week, Later")
    func scenario4() {
        let life = GraceLife()
        life.checks = false; life.scenario1(); life.scenario2(); life.scenario3(); life.checks = true
        life.scenario4()
        life.phone.checkSurvivesRelaunch("Leave, end")
    }

    @Test("Grace's Just this week Night shifts card: goals, a list, Smart Add daily, then kept")
    func scenario5() {
        let life = GraceLife()
        life.checks = false; life.scenario1(); life.scenario2(); life.scenario3(); life.scenario4(); life.checks = true
        life.scenario5()
        life.phone.checkSurvivesRelaunch("Night shifts, end")
    }

    @Test("Grace's Undo: a goal with amounts, a log in between, the grocery list in a later week, relaunch")
    func scenario6() {
        let life = GraceLife()
        life.checks = false; life.scenario1(); life.scenario2(); life.scenario3(); life.scenario4(); life.scenario5(); life.checks = true
        life.scenario6()
        life.phone.checkSurvivesRelaunch("Undo, end")
    }

    // MARK: Minimal repros

    @Test("Repro: Smart Add “Meditate 10 min daily” in a Just this week card quietly turns Just this week off")
    func reproSmartAddDailyGoalEndsJustThisWeek() {
        let p = GracePhone()
        p.store.dismissWelcome()
        p.store.addCategory(name: "Night shifts", symbol: "moon.stars", thisWeekOnly: true)
        p.smartAdd("Meditate 10 min daily", in: "Night shifts")
        print("GRACE repro1 \(p.describe("Night shifts")) justThisWeek=\(p.isThisWeekOnly("Night shifts"))")
        #expect(p.isThisWeekOnly("Night shifts"), "the card is still Just this week (Help: a task in a Just this week card is One-Time)")
        p.check("Repro just this week, step 1")
        p.pass(days: 7)
        #expect(!p.hasCard("Night shifts"), "a Just this week card doesn't come back next week")
    }

    @Test("Repro: back from three weeks' leave, Last Week counts a week she never opened: a limit kept and a carry-over goal partway twice")
    func reproLastWeekAfterLeaveCountsUnopenedWeek() {
        let p = GracePhone()  // Wed Mar 4, 2099
        p.store.dismissWelcome()
        p.store.addCategory(name: "Health", symbol: "heart")
        p.pass(days: 5)  // Mon Mar 9: a new week; Last Week has opened once (`lastRollUpWeek`)
        p.smartAdd("Takeout no more than 2 times this week", in: "Health")
        p.pickMode(.repeating, "Takeout", in: "Health")
        if let run = p.addTyped("Run", in: "Health", type: .goal) {  // Carry Over, the add row's default
            p.store.setGoalTarget(categoryID: p.cardID("Health"), taskID: run.id, target: 20, kind: .custom, unit: "miles")
        }
        p.typeAmount(5, "Run", in: "Health")
        p.tap("Takeout", in: "Health")
        // A date two weeks on saves that week early (One-Time, into its date's week).
        p.addTyped("Book CPR class", in: "Health", date: p.day(2099, 3, 25))
        p.viewToday()
        p.check("Repro leave, step 1")
        let roll = p.pass(days: 21)  // Mon Mar 30: away since Mar 9; the week of Mar 23 saved, never opened
        p.check("Repro leave, step 2")
        guard let roll else { Issue.record("Last Week didn't open"); return }
        let summary = LastWeekSheet.summary(roll)
        print("GRACE repro2 covers \(roll.weekStart)…\(roll.throughWeek): \(summary); kept=\(roll.limitsKept.map { "\($0.task.title)@\($0.weekStart.map { "\($0)" } ?? "-")" }) partway=\(roll.goalsPartway.map { "\($0.task.title)@\($0.weekStart.map { "\($0)" } ?? "-")" })")
        #expect(roll.limitsKept.count == 1, "one limit kept (the week she used), not also the week she never opened: \(summary)")
        #expect(roll.goalsPartway.filter { $0.task.title == "Run" }.count == 1, "Run, one goal counted until done, partway once: \(summary)")
    }

    @Test("Probe: with VoiceOver on, Undo stays: a carry-over task deleted Sunday night, Undo after midnight in the new week")
    func probeUndoAcrossNewWeek() {
        let p = GracePhone()
        p.store.dismissWelcome()
        p.store.addCategory(name: "Study", symbol: "book")
        p.addTyped("Course module 3", in: "Study")  // Carry Over
        p.pass(days: 4, hour: 23)  // Sun Mar 8, 23:00
        p.store.deleteTask(categoryID: p.cardID("Study"), taskID: p.find("Course", in: "Study")!.id)
        p.pass(days: 1, hour: 0)  // Mon Mar 9, 00:00, the app open (`handleDayChange`)
        p.check("Probe undo, step 1")
        let hadUndo = p.store.lastDelete != nil
        p.store.undoLastDelete()
        p.check("Probe undo, step 2 (Undo)")
        print("GRACE probe undo hadUndo=\(hadUndo) \(p.describe("Study"))")
        p.checkSurvivesRelaunch("Probe undo, end")
    }

    @Test("Probe: a repeating list with every item ticked comes back next week checked off, and Last Week counts it done")
    func probeFullyTickedRepeatingList() {
        let p = GracePhone()
        p.store.dismissWelcome()
        p.store.addCategory(name: "Groceries", symbol: "cart")
        guard let list = p.addTyped("Standing list", in: "Groceries", type: .list, mode: .repeating) else { return }
        for item in ["Eggs", "Milk"] { p.store.addSubtask(categoryID: p.cardID("Groceries"), taskID: list.id, title: item) }
        p.tick("Eggs", of: "Standing", in: "Groceries")
        p.tick("Milk", of: "Standing", in: "Groceries")
        p.check("Probe list, step 1")
        let first = p.pass(days: 5)  // Mon Mar 9
        p.check("Probe list, step 2")
        print("GRACE probe list Mar 9: \(p.describe("Groceries")) roll done=\(first?.done.map(\.task.title) ?? [])")
        let second = p.pass(days: 7)  // Mon Mar 16, nothing touched in the week of Mar 9
        p.check("Probe list, step 3")
        print("GRACE probe list Mar 16: \(p.describe("Groceries")) roll done=\(second?.done.map(\.task.title) ?? []) overview=\(p.store.weekOverview(for: p.week).items(.carryOver).map(\.task.title) + p.store.weekOverview(for: p.week).items(.oneTime).map(\.task.title))")
        p.checkSurvivesRelaunch("Probe list, end")
    }
}
