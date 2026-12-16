//
//  LogicTestHarness.swift
//  TasquelTests
//
//  The /logic-test harness of 2026-11-29 (on 1.2 at 8fd396f), kept for the fixes' tests:
//  a phone (the store on throwaway data with a fake clock, the app's own new-day and relaunch
//  steps), the add row's two ways of adding (Return and Smart Add, rules only), and the
//  invariants checked after every step (`check`). The add row's helpers copy UI code
//  (TaskRowCard's `submitTyped`, `addTask`, `finishSmartAdd`): keep them in step with it.
//

import Testing
import Foundation
@testable import Tasquel

/// The phone: one store on one folder and defaults suite, with the clock they live by.
@MainActor
final class LogicPhone {
    let directory: URL
    let defaults: UserDefaults
    let clock: TestClock
    private(set) var store: ChecklistStore
    /// The Last Week sheet that opened by itself on the latest new week (`takeRollUpForNewWeek`).
    private(set) var lastRollUp: WeekRollUp?
    /// The days the app asked for a rating as it opened (1.3 step 8, `askForRatingIfDue`), and
    /// the versions it asked in.
    private(set) var ratingAsks: [DayKey] = []
    private(set) var askedVersions: Set<String> = []

    /// Day one: noon on Wednesday 2099-03-04 in New York (its week starts Mon 2099-03-02),
    /// unless a scenario needs another (`TestClock(y, m, d, hour:, timeZone:)`).
    init(clock: TestClock = TestClock(2099, 3, 4)) {
        directory = FileManager.default.temporaryDirectory.appending(path: "LogicPhone-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defaults = UserDefaults(suiteName: "LogicPhone-\(UUID().uuidString)")!
        self.clock = clock
        store = Self.makeStore(directory: directory, defaults: defaults, clock: clock)
        // (A first launch shows the welcome, so Last Week doesn't open: `openRollUpIfNewWeek`.)
    }

    /// As the project's tests make one. `linkNamer` stays nil: a test store never goes online.
    static func makeStore(directory: URL, defaults: UserDefaults, clock: TestClock) -> ChecklistStore {
        let store = ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
        // Skip's countdown runs on real seconds (`beginSkip`'s timer): an hour here, so it never
        // ends by itself mid-test. Its end is a step (`countdownEnds`, the Dec 12 harness).
        store.skipCountdown = 3600
        return store
    }

    // MARK: Time, as the app lives it

    /// Days go by, and the person opens the app (away more than 15 minutes): it shows today's week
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
        // Leaving the app skipped what was counting down (ContentView's `scenePhase` → `.background`).
        store.confirmPendingSkips()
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
        // Closed by way of the background, which skips what was counting down.
        store.confirmPendingSkips()
        store = Self.makeStore(directory: directory, defaults: defaults, clock: clock)
        return opens()
    }

    private func opens() -> WeekRollUp? {
        guard store.persistenceError == nil, let week = store.selectedWeek, store.isCurrentWeek(week) else { return nil }
        guard let rollUp = store.takeRollUpForNewWeek() else {
            // 1.3: 2 s after opening, the rating ask, if the store says so and nothing is over the
            // cards (`askForRatingIfDue`; Last Week opening by itself is such a sheet).
            let version = AppInfo.version()
            if store.shouldAskForRating(version: version, isFirstLaunchOfVersion: store.isFirstLaunchOfVersion) {
                store.noteAskedForRating(version: version)
                ratingAsks.append(store.currentDay)
                askedVersions.insert(version)
            }
            return nil
        }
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
    func pressReturn(_ text: String, in name: String, dayFilter: Int? = nil,
                     pickedType: TaskType? = nil) -> (id: UUID, weekStart: DayKey)? {
        let line = text.trimmingCharacters(in: .whitespaces)
        // Anything the rules read (the new task field, 2026-12-14: `SmartAddReading`, as
        // `submitTyped`), unless Checkbox was picked: then as typed. Before, only a day, a date,
        // a time, days a week or a list's name (`TaskTextHints.readsOnReturn`).
        let reading = SmartAddReading.read(line, today: store.currentDay, firstWeekday: store.firstWeekday,
                                           calendar: store.calendar, defaultMode: defaultMode(name),
                                           inThisWeekOnlyCard: isThisWeekOnly(name))
        if !line.contains("\n"), pickedType == nil,
           SmartAddReading.returnRunsSmartAdd(reading, typed: line, pickedType: pickedType) {
            return smartAdd(line, in: name, dayFilter: dayFilter)
        }
        return addTyped(line, in: name, type: pickedType ?? .checkbox, dayFilter: dayFilter)
    }

    /// Added exactly as typed (`AddTaskRowCard.addTask`), with what was picked in the options
    /// popup for this task: a type, a mode, a day, a date (as a day or a whole week) and its
    /// repeat. Nil picks are the add row's defaults. `dayFilter` is the day strip's day.
    /// (The real add row also keeps a picked type and mode for the card's next tasks while the
    /// app is open; here, pass them each time you mean them.)
    @discardableResult
    func addTyped(_ text: String, in name: String, type: TaskType = .checkbox, mode picked: TaskMode? = nil,
                  day pickedDay: Int? = nil, date: DayKey? = nil, wholeWeek: Bool = false, repeats: DateRepeat? = nil,
                  repeatWeek: Int? = nil, time: Int? = nil, alert: Int = 0, alertAt: AlertMoment? = nil,
                  after anchor: UUID? = nil, dayFilter: Int? = nil,
                  hideUntil: RepeatShows? = nil) -> (id: UUID, weekStart: DayKey)? {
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
        // Every Month on its weekday's place, as the calendar's menu picked it (`pickDate`).
        task.dateRepeatWeek = task.dateRepeat?.hasNumber == true ? repeatWeek : nil
        // Hide Until picked in the add row's calendar, its menu or Set's question (2026-12-13,
        // `newDateRepeatShows` → `ParsedTask.dateRepeatShows`; the Dec 13 harness).
        task.dateRepeatShows = task.dateRepeat != nil ? hideUntil : nil
        // A time picked on the options' Time page, with its alert (minutes before; 0 at the
        // time, the add row's default, `newAlert`). 1.3 step 5.
        task.timeOfDay = time
        task.alertMinutesBefore = alert
        // Custom… on the Time page: a date and time of its own (`newAlertAt`, 1.3, 2026-12-08).
        task.alertAt = alertAt
        task.keepsMode = picked != nil
        // A date with no mode picked is "by then" (2026-12-09): it carries over here until its
        // date, whatever the date (it was One-Time into its date's week before).
        // `after`: pasted lines, each after the one before it (`lineAnchor`; new tasks go on top).
        return follow(store.placeParsedTask(task, categoryID: cardID(name), after: anchor))
    }

    /// The ✨ button (or Return on a line with a day or date), as `smartAdd` and
    /// `finishSmartAdd` do with nothing picked and the rules alone (no Apple Intelligence,
    /// as in the simulator): a date said from today, or written ("january 9"), is the task's
    /// at once (`ParsedTask.takeTypedDate`; offered on its line until 2026-12-10).
    @discardableResult
    ///
    /// `model`: Apple Intelligence's answer for the words (without the date), to replay the
    /// shapes it gives (`AppleIntelligenceTaskParser.parse(_:model:)`: the answer, then
    /// `dropInvented`, `refine` and `fixingTypos`). Nil: the rules alone, as in the simulator.
    func smartAdd(_ typed: String, in name: String, dayFilter: Int? = nil,
                  model: ((String) -> ParsedTask)? = nil) -> (id: UUID, weekStart: DayKey)? {
        let linked = TaskLink.split(typed)
        if let linked, linked.words.isEmpty || TaskLink.split(linked.words) != nil { return addTyped(typed, in: name, dayFilter: dayFilter) }
        let text = AppleIntelligenceTaskParser.correctingTypos(linked?.words ?? typed)
        let weekStart = store.selectedWeek?.startDay
        let relative = RelativeDate.find(in: text, today: store.currentDay, firstWeekday: store.firstWeekday, calendar: store.calendar)
            .flatMap { $0.day >= store.currentDay ? $0 : nil }
        let found = relative == nil
            ? TypedDate.withRepeat(TypedDate.find(in: text, earliest: store.currentDay, today: store.currentDay, calendar: store.calendar),
                                   in: text, earliest: store.currentDay, today: store.currentDay)
            : nil
        let words = relative?.titleWithoutDate ?? found?.titleWithoutDate ?? text
        // The rules-only parser (`RulesOnlyTaskParser`, `AppleIntelligenceTaskParser.parse`
        // with no model), without its pause: words with no real word are refined as typed.
        var parsed = AppleIntelligenceTaskParser.hasRealWords(words)
            ? AppleIntelligenceTaskParser.keepingTypedWords(AppleIntelligenceTaskParser.fixingTypos(
                TaskTextHints.refine(TaskTextHints.dropInvented(model?(words) ?? ParsedTask(title: words), from: words), from: words), typed: words), typed: words)
            : TaskTextHints.refine(ParsedTask(title: words), from: words)
        let thisWeekOnly = isThisWeekOnly(name)
        let defaultMode = defaultMode(name)
        parsed.link = linked?.link
        parsed.takeCancelPage(from: typed)
        if thisWeekOnly {
            parsed.mode = defaultMode
        } else if parsed.mode == .oneTime, !TaskTextHints.saysMode(text, dateRepeats: found?.repeats != nil) {
            parsed.mode = defaultMode
        }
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
            parsed.dateRepeatWeek = relative.repeatWeek
            parsed.dateRepeatDay = relative.repeatDay
            if parsed.mode == .oneTime, !TaskTextHints.saysMode(relative.titleWithoutDate) { parsed.mode = defaultMode }
        } else if let found {
            parsed.takeTypedDate(found, in: text, pickedMode: false)
        }
        if let date = parsed.lastDay, !parsed.lastDayIsWeek, parsed.dateRepeat == nil,
           TaskTextHints.datesByWeekday(text, weekday: store.calendar.component(.weekday, from: date.date(in: store.calendar))) {
            parsed.dateIsDay = true
        }
        if let date = relative?.day ?? found?.day, let weekStart, date < weekStart { parsed.dateWeek = store.weekOfDate(date) }
        // An amount's goal by when the words set it (`TaskTextHints.goalByWhen`).
        let setsWhen = relative != nil || found != nil
            || TaskTextHints.holdsDayOrDate(text, today: store.currentDay, earliest: store.currentDay,
                                            firstWeekday: store.firstWeekday, calendar: store.calendar)
            || TaskTextHints.holdsTimeOfDay(text)
        parsed = TaskTextHints.goalByWhen(parsed, text: text, words: words, setsWhen: setsWhen,
                                          datedApart: relative != nil || found != nil)
        // A month's weekday stays in the name (`RelativeDate.named`), as `finishSmartAdd` does.
        if let relative { parsed.title = relative.named(parsed.title) }
        // A time of day in the words is the task's, out of the name.
        if let time = TaskTextHints.timeOfDayFound(text) {
            parsed.timeOfDay = time.minutes
            let named = TaskTextHints.title(parsed.title, withoutTime: time.phrase)
            if !named.isEmpty { parsed.title = named }
        }
        if parsed.type == .list, parsed.mode == .oneTime, !thisWeekOnly { parsed.mode = .carryOver }
        parsed.carryLinksOver(inThisWeekOnlyCard: thisWeekOnly)
        if let found, found.isHoliday, parsed.title.range(of: found.phrase, options: .caseInsensitive) == nil {
            parsed.title = TaskTextHints.cleanTitle(text, fallback: text)
        }
        if parsed.title.isEmpty, let found { parsed.title = found.titleWithoutDate }
        guard let placed = store.placeParsedTask(parsed, categoryID: cardID(name), weekStart: weekStart) else { return nil }
        return follow(placed)
    }

    /// A task that went into another week: the screen stays (1.3, 2026-12-08: "Added to next
    /// week" pops up with Show and OK, and the row stays, faded, until it leaves). To follow
    /// it, `showAddedElsewhere()`, the pop-up's Show.
    private func follow(_ placed: (id: UUID, weekStart: DayKey)?) -> (id: UUID, weekStart: DayKey)? { placed }

    /// The "Added to next week" / "Moved to the week of …" pop-up's Show (`showTask`): the
    /// screen goes to the week the task went to. Nothing when no pop-up is up.
    func showAddedElsewhere() {
        guard let moved = store.addedElsewhere else { return }
        store.navigateToDate(moved.weekStart.adding(days: 3).date(in: store.calendar))
        store.addedElsewhere = nil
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
        //     A line with a copy deleted has no next one (`placeNextDates`, `nextDateHeads`:
        //     "none of the line deleted"), so it isn't one of them: a carried copy that Hide
        //     Until moved to a later week is the user's own there, and the week it left keeps
        //     its source, still repeating, as history.
        //     Only a past week's history of such a line is left out (the line's copy deleted in a
        //     later week than it): a deleted copy never excuses a second repeating line in this
        //     week or a later one (the monthly weekday plan's final re-review, 2026-12-10).
        var repeatingLines: [String: Set<UUID>] = [:]
        var toldOrKept = Set<String>()
        var repeatingTasks: [String: [ChecklistTask]] = [:]
        var lastDeletion: [UUID: DayKey] = [:]
        for week in s.weeks {
            for id in week.dismissedCarryOvers ?? [] {
                let line = lines.first(of: id)
                lastDeletion[line] = max(lastDeletion[line] ?? week.startDay, week.startDay)
            }
        }
        for week in s.weeks {
            for card in week.categories {
                for task in card.tasks where task.dateRepeat != nil {
                    if let date = task.expiresOn {
                        fail(date >= today, "“\(task.title)” in \(card.name) (week of \(week.startDay)) still repeats \(task.dateRepeat!) from \(date), gone by")
                    }
                    if s.isPastWeek(week), let deleted = lastDeletion[lines.first(of: task.id)], deleted > week.startDay { continue }
                    let key = "\(card.name.lowercased()) | \(DuplicateNames.key(task.title))"
                    // Two kept on purpose (Keep Both), or marked Duplicate for the user to decide,
                    // are the Duplicate mark's to settle (fix C, 2026-12-14).
                    if task.keepsDuplicate || card.duplicateTaskIDs.contains(task.id) { toldOrKept.insert(key) }
                    if repeatingTasks[key, default: []].contains(where: { lines.first(of: $0.id) != lines.first(of: task.id) && ($0.isDuplicate(of: task) || task.isDuplicate(of: $0)) }) {
                        toldOrKept.insert(key)
                    }
                    repeatingTasks[key, default: []].append(task)
                    repeatingLines[key, default: []].insert(lines.first(of: task.id))
                }
            }
        }
        // The week on screen, a preview too: what the user sees marked Duplicate there.
        for card in s.selectedWeek?.categories ?? [] {
            for task in card.tasks where card.duplicateTaskIDs.contains(task.id) || task.keepsDuplicate {
                toldOrKept.insert("\(card.name.lowercased()) | \(DuplicateNames.key(task.title))")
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
                // …or skipped this week (Skip This Week; Ruth's council, 2026-12-12).
                .union((current.skippedTasks ?? []).map { lines.first(of: $0.task.id) })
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
        let moment = { (r: ExpiryReminder) in
            s.calendar.date(bySettingHour: r.time / 60, minute: r.time % 60, second: 0, of: r.day.date(in: s.calendar))!
        }
        for reminder in reminders {
            fail(moment(reminder) > clock.now, "a reminder for \(reminder.day), already gone by: “\(reminder.title)”")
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
        // As a set: next dates' reminders come in a dictionary's order, which differs from one
        // store to the next (iOS schedules them by id, so the order means nothing).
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

// The goal row and the type/mode popup, as the UI calls them.
extension LogicPhone {
    func find(_ prefix: String, in name: String) -> ChecklistTask? {
        tasks(name).first { $0.title.lowercased().hasPrefix(prefix.lowercased()) }
    }
    /// The goal row's + tapped `times` times (the step).
    func tap(_ prefix: String, in name: String, times: Int = 1) {
        for _ in 0..<times {
            guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
            store.logGoal(categoryID: cardID(name), taskID: t.id, amount: t.goalStepOrAutomatic, onWeekday: nil)
        }
    }
    /// Type an amount, ✓.
    func typeAmount(_ amount: Double, _ prefix: String, in name: String) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        store.logGoal(categoryID: cardID(name), taskID: t.id, amount: amount, onWeekday: nil)
    }
    /// The type/mode popup's mode.
    func pickMode(_ mode: TaskMode, _ prefix: String, in name: String) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        store.updateTaskMode(categoryID: cardID(name), taskID: t.id, mode: mode)
    }
}
