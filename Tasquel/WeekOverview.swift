import Foundation

// MARK: - Week Overview

/// The four groups the week's drop-down (`WeekPanel`, from the day strip) shows one at a
/// time (the user, 2026-11-22: the This Week sheet listed every task by day, "way too much";
/// "limit the information provided to" these, "with tasks with date expirations current week
/// as default").
enum WeekGroup: String, CaseIterable, Identifiable {
    /// Tasks (and goals) with a day or a date in the week, still to do, soonest first (late
    /// ones ahead).
    case dates
    /// Goals not met yet.
    case goals
    /// One-Time tasks still to do (not goals: they're under Goals).
    case oneTime
    /// Carry-over tasks still to do (not goals).
    case carryOver
    /// Dated after the week, still to do, soonest first, with the next ones of dates that
    /// repeat: a future log (Dana and Nadia, the conflicts study, 2026-11-25: Todoist's Upcoming
    /// and the bullet journal's future log; it was in the 1.2 plan's step 4).
    case comingUp

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dates: "Dates"
        case .goals: "Goals"
        case .oneTime: "One-Time"
        case .carryOver: "Carry Over"
        // (Short: "Coming Up" and "Carry Over" were cut to "Coming…" and "Carry O…" side by side.)
        case .comingUp: "Later"
        }
    }

    /// Where the titles don't all fit side by side (`GroupSlicer`).
    var shortTitle: String {
        switch self {
        case .oneTime: "Once"
        case .carryOver: "Carry"
        default: title
        }
    }

    var retroTitle: String {
        switch self {
        case .dates: "DATES"
        case .goals: "GOALS"
        // (ONE-TIME shrank smaller than its neighbors to fit: the regression review.)
        case .oneTime: "ONCE"
        case .carryOver: "CARRY"
        case .comingUp: "LATER"
        }
    }
}

/// What the week's drop-down lists for a week (`WeekPanel`): its groups, each in the cards'
/// order on the screen. Plain Swift, no UI: the store works it out
/// (`ChecklistStore.weekOverview(for:keeping:)`).
struct WeekOverview: Equatable {
    /// A task and the card it's in.
    struct Item: Identifiable, Equatable {
        let categoryID: UUID
        let categoryName: String
        let symbol: String
        let task: ChecklistTask
        /// The week it's in, for one in another week than the page's (Coming Up).
        var weekStart: DayKey? = nil
        var id: UUID { task.id }
    }

    var dates: [Item] = []
    var goals: [Item] = []
    var oneTime: [Item] = []
    var carryOver: [Item] = []
    var comingUp: [Item] = []

    func items(_ group: WeekGroup) -> [Item] {
        switch group {
        case .dates: dates
        case .goals: goals
        case .oneTime: oneTime
        case .carryOver: carryOver
        case .comingUp: comingUp
        }
    }
}

// MARK: - Search

/// A task Search found (1.3 step 7, `ChecklistStore.search`): the task in its week and card,
/// and the list item that matched when its name didn't.
struct SearchResult: Identifiable, Equatable {
    let item: WeekOverview.Item
    let matchedItem: String?
    var id: UUID { item.id }
}

// MARK: - Roll-up

/// Last week at a glance, for the first open in a new week (1.2 step 5, the user's idea,
/// 2026-11-14): what got done (and which goals were met), what carried over into this week
/// (each can be dropped), and what was left behind (each can be brought to this week). Last
/// week is the latest saved week before this one, so a week the app wasn't opened in doesn't
/// skip it (no sheet on Dec 21 after a skipped Dec 14; the days study, 2026-11-22).
struct WeekRollUp: Equatable {
    /// The first day of the first week it covers: the week the app was last opened in before
    /// this one (`ChecklistStore.rollUpWeeks`). After a break it covers every saved week from
    /// there: Sam paged ahead to the week of Dec 21 to add Report cards, and back on Jan 4,
    /// Last Week was that week alone, the week he'd used (Dec 14) and its loose ends never
    /// listed (the release study, 2026-11-26).
    let weekStart: DayKey
    /// The first day of the last week it covers, the latest saved week before this one:
    /// `weekStart` when it covers one week. Each item says its own week (`Item.weekStart`).
    var throughWeek: DayKey
    /// More than one week: "Since the week of Dec 14", each row saying its week.
    var coversWeeks: Bool { throughWeek != weekStart }
    /// It starts before the week before this one, the app not opened for a week or more:
    /// "Since the Week of Jan 18", also when only that week was saved. It said "Last Week ·
    /// Week of Jan 18" on Feb 1 (Jordan, the 2026-12-01 study).
    var isSinceBreak = false
    /// Checked off (or met, for a goal) last week.
    var done: [WeekOverview.Item] = []
    /// This week's copies of last week's unfinished carry-over tasks: Drop deletes them here.
    var carriedOver: [WeekOverview.Item] = []
    /// Last week's unfinished tasks that didn't come along to this week: One-Time ones, and
    /// ones whose date ran out (a dated task that ran out unfinished went without a word, "by
    /// Dec 11", an unpaid bill; the days study, 2026-11-22). Bring to This Week.
    var leftBehind: [WeekOverview.Item] = []
    /// Those in `leftBehind` whose date ran out: they come without it.
    var ranOut: Set<UUID> = []
    /// For one that ran out and repeats by its date, the next one's date (`placeNextDates`
    /// put it in its week): "back Jan 15".
    var backOn: [UUID: DayKey] = [:]

    /// Every goal last week, met or not, with how far it got: a week of effort on goals not
    /// met said "0 done · Nothing checked off" or nothing at all (Walt and Dev, the goals
    /// study, 2026-11-23: "felt like a slap").
    var goals: [WeekOverview.Item] = []

    /// The goals to reach among `done` (limits kept are `limitsKept`).
    var goalsMet: [WeekOverview.Item] { done.filter { $0.task.taskType == .goal && !$0.task.isLimitGoal } }
    /// Goals to reach not met that got somewhere. Not limits: one gone over isn't on its way
    /// to anything (the 2026-11-26 review: "1 goal partway" for screen time over its 2 hours).
    var goalsPartway: [WeekOverview.Item] {
        goals.filter { !$0.task.isLimitGoal && !$0.task.goalWasMet && ($0.task.goalProgress ?? 0) > 0 }
    }
    /// Limits kept under.
    var limitsKept: [WeekOverview.Item] { done.filter(\.task.isLimitGoal) }
    /// Limits gone over (a day, or the week).
    var limitsOver: [WeekOverview.Item] { goals.filter { $0.task.isLimitGoal && !$0.task.goalWasMet && $0.task.goalWentOver } }
    /// Day limits kept on some of their days, never over: "kept under on 1 of 7 days" (a limit
    /// like that was in none of the summary's counts, which said "0 done": the regression review).
    var limitsPartway: [WeekOverview.Item] {
        goals.filter { $0.task.isLimitGoal && $0.task.isDayGoal && !$0.task.goalWasMet && !$0.task.goalWentOver && $0.task.goalDaysMet > 0 }
    }
    var isEmpty: Bool { done.isEmpty && carriedOver.isEmpty && leftBehind.isEmpty && goals.isEmpty }
}

extension ChecklistStore {
    /// The drop-down's groups for `week` (see `WeekGroup`). Still to do means unchecked, or a
    /// goal not met; `kept` are tasks checked off in the drop-down while it's open, listed
    /// still (checked), so a task doesn't vanish from under the finger. Dates: the tasks whose
    /// day is in the week (`ChecklistTask.dueDay`: a day of the week, or a date in it), soonest
    /// first; in the current week, from today on, with the late ones (a day gone by, not done)
    /// ahead of them. Cards in the screen's order (`sortedCategories`), each card's tasks as it
    /// shows them.
    func weekOverview(for week: Week, keeping kept: Set<UUID> = []) -> WeekOverview {
        var overview = WeekOverview()
        let first = isCurrentWeek(week) ? max(week.startDay, currentDay) : week.startDay
        let last = week.startDay.adding(days: 6)
        var dated: [(date: DayKey, item: WeekOverview.Item)] = []
        for card in sortedCategories(week.categories) {
            for task in card.orderedTasks(firstWeekday: firstWeekday) {
                let isGoal = task.taskType == .goal
                // A limit kept so far isn't one to do (`goalWasMet`).
                let toDo = isGoal ? !task.goalWasMet : !task.isCompleted
                guard toDo || kept.contains(task.id) else { continue }
                let item = WeekOverview.Item(categoryID: card.id, categoryName: card.name, symbol: card.symbol, task: task)
                if let day = task.dueDay(inWeekStarting: week.startDay, firstWeekday: firstWeekday), day <= last,
                   day >= first || task.isLate(inWeekStarting: week.startDay, firstWeekday: firstWeekday, today: currentDay) {
                    dated.append((day, item))
                } else if task.isOverdue(today: currentDay), isCurrentWeek(week), let date = task.expiresOn {
                    // An unpaid bill carried from an earlier week: late, ahead of the rest.
                    dated.append((date, item))
                } else if task.expiresWithWeek, let date = task.expiresOn, date >= week.startDay, date <= last {
                    // A whole week's date ("next week"): this week's, after its days (a tester's
                    // "Order lab mice by end of next week" was missing from that week's Dates,
                    // 2026-11-23).
                    dated.append((last, item))
                }
                if isGoal {
                    overview.goals.append(item)
                } else if task.mode == .oneTime {
                    overview.oneTime.append(item)
                } else if task.mode == .carryOver {
                    overview.carryOver.append(item)
                }
            }
        }
        // Soonest first; on one day, in the cards' order (a stable sort).
        overview.dates = dated.enumerated()
            .sorted { ($0.element.date, $0.offset) < ($1.element.date, $1.offset) }
            .map(\.element.item)
        // (Coming Up is worked out only when it's shown: `comingUp(after:)`.)
        return overview
    }

    /// Tasks dated after `week` (or after this week, for a past one), still to do, soonest
    /// first, each with the week it's in: a task and its carried copies once, in the first of
    /// those weeks from `week` on, and a date that repeats once, its soonest (the next one
    /// shown where it'll come, `withNextDates`, when that's the soonest): a year of a monthly
    /// bill was twelve rows. At most 60.
    func comingUp(after week: Week) -> [WeekOverview.Item] {
        let thisWeek = weekStartDay(containing: currentDate)
        let from = max(week.startDay, thisWeek)
        let after = from.adding(days: 6)
        let horizon = currentDay.adding(days: 400)
        let lines = TaskLines(weeks)
        // Later weeks as they will be once caught up (`weekAsItWillBe`), not as saved: a task
        // deleted this week stayed in Later, from next week's saved copy, until that week came
        // (Zoe, the 2026-12-01 study).
        var memo: [DayKey: Week] = [:]
        var found: [(date: DayKey, item: WeekOverview.Item)] = []
        var seen: Set<String> = []
        // Lines that repeat by date already listed (by their card and name).
        var repeating: Set<String> = []
        let repeatKey = { (card: String, title: String) in "\(card.lowercased())|\(DuplicateNames.key(title))" }
        for saved in weeks.sorted(by: { $0.startDay < $1.startDay }) where saved.startDay >= from {
            let shown = saved.startDay > thisWeek ? withNextDates(weekAsItWillBe(startingOn: saved.startDay, &memo, lines: lines)) : saved
            for card in sortedCategories(shown.categories) {
                for task in card.orderedTasks(firstWeekday: firstWeekday) {
                    guard let date = task.expiresOn, date > after, date <= horizon,
                          !(task.taskType == .goal ? task.goalWasMet : task.isCompleted) else { continue }
                    let key = "\(lines.first(of: task.id))|\(date)"
                    guard seen.insert(key).inserted else { continue }
                    if task.dateRepeat != nil {
                        guard repeating.insert(repeatKey(card.name, task.title)).inserted else { continue }
                    }
                    found.append((date, WeekOverview.Item(categoryID: card.id, categoryName: card.name, symbol: card.symbol,
                                                          task: task, weekStart: saved.startDay)))
                }
            }
        }
        // The next ones of dates that repeat, beyond the saved weeks: from the week each comes in.
        for head in nextDateHeads() where !repeating.contains(repeatKey(head.category, head.task.title)) {
            guard let repeats = head.task.dateRepeat, var date = head.task.expiresOn else { continue }
            let day = head.task.dateRepeatDay ?? date.day
            for _ in 0..<60 {
                let next = repeats.next(after: date, day: day)
                guard next <= horizon else { break }
                defer { date = next }
                guard next > after else { continue }
                let placed = max(weekOfDate(date.adding(days: 1)), thisWeek)
                let comes = head.task.syncMode == .oneTime ? weekOfDate(next) : max(weekOfDate(repeats.comesBack(before: next)), placed)
                let shown = previewWeek(for: midweek(max(comes, from)))
                guard let card = shown.categories.first(where: { $0.name.caseInsensitiveCompare(head.category) == .orderedSame }),
                      let task = card.tasks.first(where: { $0.expiresOn == next && DuplicateNames.key($0.title) == DuplicateNames.key(head.task.title) })
                else { continue }
                let key = "\(lines.first(of: task.id))|\(next)"
                guard !found.contains(where: { $0.date == next && DuplicateNames.key($0.item.task.title) == DuplicateNames.key(task.title)
                                                && $0.item.categoryName.caseInsensitiveCompare(card.name) == .orderedSame }),
                      seen.insert(key).inserted else { continue }
                found.append((next, WeekOverview.Item(categoryID: card.id, categoryName: card.name, symbol: card.symbol,
                                                      task: task, weekStart: shown.startDay)))
                break
            }
        }
        return found.enumerated()
            .sorted { ($0.element.date, $0.offset) < ($1.element.date, $1.offset) }
            .prefix(60)
            .map(\.element.item)
    }

    /// The saved weeks Last Week covers, oldest first: every one from the week the app was last
    /// opened in before this one (`lastRollUpWeek`, or once this week's roll-up is taken,
    /// `rollUpSince`) to the latest before this one; without that record (from 1.1, or never
    /// taken), or with no saved week there, the latest saved week before this one alone.
    func rollUpWeeks() -> [Week] {
        let currentStart = weekStartDay(containing: currentDate)
        let before = weeks.filter { $0.startDay < currentStart }.sorted { $0.startDay < $1.startDay }
        guard let latest = before.last else { return [] }
        let since = lastRollUpWeek == currentStart ? rollUpSince : lastRollUpWeek
        let covered = since.map { from in before.filter { $0.startDay >= from } } ?? []
        return covered.isEmpty ? [latest] : covered
    }

    /// Last week as it ended, beside this week (see `WeekRollUp`): the weeks since the app was
    /// last opened (`rollUpWeeks`), usually the week before. Nil without one, or with nothing
    /// in it to say.
    func weekRollUp() -> WeekRollUp? {
        let currentStart = weekStartDay(containing: currentDate)
        let covered = rollUpWeeks()
        guard let first = covered.first, let last = covered.last,
              let current = weeks.first(where: { $0.startDay == currentStart }) else { return nil }
        var rollUp = WeekRollUp(weekStart: first.startDay, throughWeek: last.startDay)
        rollUp.isSinceBreak = first.startDay < currentStart.adding(days: -7)
        let coveredIDs = Set(covered.flatMap { $0.categories.flatMap { $0.tasks.map(\.id) } })
        // This week's tasks (and the later covered weeks') by their source, to tell what came
        // along, and the ones added here by hand by card and name (typed again this week). Only
        // those: a carried "Budget review" hid last week's unfinished One-Time "Budget review ·
        // Thu" (Dana, the conflicts study, 2026-11-25).
        let sources = Set(([current] + covered).flatMap { $0.categories.flatMap { $0.tasks.compactMap { $0.carriedFrom ?? $0.repeatsFrom } } })
        let namesHere = Set(current.categories.flatMap { card in
            card.tasks.filter { $0.carriedFrom == nil && $0.repeatsFrom == nil }
                .map { "\(card.name.lowercased())|\($0.title.lowercased())" }
        })
        // After a break, goals are counted as they were used (the 1.2 logic test's 6: "2 goals
        // partway · 2 limits kept" for one of each). A carry-over goal is one total across
        // weeks: counted once, at its latest copy. And the weeks after the first weren't opened
        // (`rollUpWeeks` starts at the week the app was last opened in; later ones were saved
        // ahead): a goal with nothing logged there isn't counted, nor a limit "kept".
        let lines = TaskLines(weeks)
        var latestCarriedGoal: [UUID: UUID] = [:]
        for week in covered {
            for card in week.categories {
                for task in card.tasks where task.taskType == .goal && task.syncMode == .carryOver {
                    latestCarriedGoal[lines.first(of: task.id)] = task.id
                }
            }
        }
        for week in covered {
            for card in sortedCategories(week.categories) {
                for task in card.orderedTasks(firstWeekday: firstWeekday) {
                    let item = WeekOverview.Item(categoryID: card.id, categoryName: card.name, symbol: card.symbol, task: task,
                                                 weekStart: week.startDay)
                    // (An unpaid bill doesn't run out: it carried over, `isPastDue`.)
                    let ranOut = task.isPastDue != true && task.expiresOn.map { $0 < currentStart } == true
                    let isGoal = task.taskType == .goal
                    let counts = !isGoal
                        || (latestCarriedGoal[lines.first(of: task.id)].map { $0 == task.id } ?? true)
                        && (week.startDay == first.startDay || (task.goalProgress ?? 0) > 0)
                    if isGoal, counts, (task.goalTarget ?? 0) > 0 { rollUp.goals.append(item) }
                    if task.isCompleted || (isGoal && task.goalWasMet) {
                        if counts { rollUp.done.append(item) }
                    } else if task.syncMode == .oneTime || ranOut,
                              !sources.contains(task.id),
                              !namesHere.contains("\(card.name.lowercased())|\(task.title.lowercased())") {
                        rollUp.leftBehind.append(item)
                        if ranOut, let date = task.expiresOn {
                            rollUp.ranOut.insert(task.id)
                            rollUp.backOn[task.id] = nextDate(of: task, after: date, inCardNamed: card.name)
                        }
                    }
                }
            }
        }
        for card in sortedCategories(current.categories) {
            for task in card.orderedTasks(firstWeekday: firstWeekday)
            where !task.isCompleted && task.mode == .carryOver && task.carriedFrom.map(coveredIDs.contains) == true {
                rollUp.carriedOver.append(WeekOverview.Item(categoryID: card.id, categoryName: card.name, symbol: card.symbol, task: task))
            }
        }
        return rollUp.isEmpty ? nil : rollUp
    }

    /// When a task that repeats by its date comes back after `date`: the soonest one of its
    /// name, in a card of `cardName`, dated later and repeating (`placeNextDates` makes it,
    /// and stops the old ones repeating). Nil for one that doesn't come back.
    private func nextDate(of task: ChecklistTask, after date: DayKey, inCardNamed cardName: String) -> DayKey? {
        var soonest: DayKey?
        for week in weeks {
            for card in week.categories where card.name.caseInsensitiveCompare(cardName) == .orderedSame {
                for other in card.tasks where other.dateRepeat != nil && other.title.caseInsensitiveCompare(task.title) == .orderedSame {
                    guard let next = other.expiresOn, next > date else { continue }
                    soonest = min(soonest ?? next, next)
                }
            }
        }
        return soonest
    }

    /// Whether the roll-up should open by itself: the first time the app is opened in this
    /// week (`lastRollUpWeek`, settings), with something to say. Marks it as shown, and keeps
    /// the week it was last shown in (`rollUpSince`), where this week's starts. Only for a
    /// later week than that one: flown west across Monday midnight, it's the week before
    /// there, already looked back on (the 2026-11-26 review: it opened again, and again back
    /// east). A week further back than that was a clock set ahead and back: it opens then
    /// (kept for the later week, it didn't open for weeks: the code review).
    func takeRollUpForNewWeek() -> WeekRollUp? {
        let currentStart = weekStartDay(containing: currentDate)
        guard lastRollUpWeek.map({ currentStart > $0 || currentStart < $0.adding(days: -7) }) ?? true else { return nil }
        rollUpSince = lastRollUpWeek.flatMap { $0 < currentStart ? $0 : nil }
        lastRollUpWeek = currentStart
        saveSettings()
        return weekRollUp()
    }
}
