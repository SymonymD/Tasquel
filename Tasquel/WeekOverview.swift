import Foundation

// MARK: - Week Overview

/// The five groups the week's drop-down (`WeekPanel`, from the day strip) shows one at a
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
    /// Tasks skipped in the week, with Bring Back (`ChecklistStore.skipped(in:)`; the user,
    /// 2026-12-13: "replace 'Later' in the week sheet dropdown with 'Skipped' and store skipped
    /// tasks there"). Later, dated after the week, was here from the conflicts study of
    /// 2026-11-25 until then.
    case skipped

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dates: "Dates"
        case .goals: "Goals"
        case .oneTime: "One-Time"
        case .carryOver: "Carry Over"
        case .skipped: "Skipped"
        }
    }

    /// Where the titles don't all fit side by side (`GroupSlicer`).
    var shortTitle: String {
        switch self {
        case .oneTime: "Once"
        case .carryOver: "Carry"
        // ("Skipped" was cut to "Skipp…" on an SE, 2026-12-13.)
        case .skipped: "Skips"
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
        case .skipped: "SKIPS"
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
        /// The week it's in, for one in another week than the page's (Search).
        var weekStart: DayKey? = nil
        var id: UUID { task.id }
    }

    var dates: [Item] = []
    var goals: [Item] = []
    var oneTime: [Item] = []
    var carryOver: [Item] = []

    func items(_ group: WeekGroup) -> [Item] {
        switch group {
        case .dates: dates
        case .goals: goals
        case .oneTime: oneTime
        case .carryOver: carryOver
        // (Skips aren't tasks in the week: `ChecklistStore.skipped(in:)`.)
        case .skipped: []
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
    /// Dates of a repeat missed: a late one that gave way to its next (`givesWayIn`), and
    /// dates gone by while the app wasn't opened (`Week.missedDates`): "missed Dec 23, 26".
    var missed: [UUID: [DayKey]] = [:]
    /// Those of `missed` noted while the app wasn't opened: no task in any week, so Bring
    /// makes one (`ChecklistStore.bringMissed`).
    var notedMissed: Set<UUID> = []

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
                    // A date gone by sorts by that date, ahead of the rest: by the weekday it
                    // kept, a late copy sat under this Thursday, below today (bug 11, Theo,
                    // the switcher study of 2026-12-12).
                    dated.append((task.expiresOn.map { $0 < first ? $0 : day } ?? day, item))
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
        return overview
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
        // Not a repeat's next one, or its late one placed here after a break (`placeNextDates`):
        // the app's, not typed again, they hid the date missed last week (the switcher study of
        // 2026-12-12).
        let namesHere = Set(current.categories.flatMap { card in
            card.tasks.filter { $0.carriedFrom == nil && $0.repeatsFrom == nil && $0.dateRepeat == nil && $0.givesWayIn == nil }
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
                              !(ranOut && task.mode == .repeating && comesEveryWeek(task, inCardNamed: card.name)),
                              !sources.contains(task.id),
                              !namesHere.contains("\(card.name.lowercased())|\(task.title.lowercased())") {
                        if ranOut, let date = task.expiresOn {
                            let next = nextDate(of: task, after: date, inCardNamed: card.name)
                            // A repeat's date: missed, and its next one comes. One row a repeat,
                            // every date on it, as the spec says: Hana's shift was two rows,
                            // "missed Feb 4" and "missed Feb 7" (the logic test of 2026-12-13).
                            if task.givesWayIn != nil || next != nil {
                                if let same = rollUp.leftBehind.first(where: { $0.categoryName.caseInsensitiveCompare(card.name) == .orderedSame
                                    && DuplicateNames.key($0.task.title) == DuplicateNames.key(task.title) && rollUp.missed[$0.id] != nil }) {
                                    rollUp.missed[same.id] = Array(Set((rollUp.missed[same.id] ?? []) + [date])).sorted()
                                    if let next, (rollUp.backOn[same.id] ?? next) <= next { rollUp.backOn[same.id] = next }
                                    continue
                                }
                                rollUp.missed[task.id] = [date]
                            }
                            rollUp.ranOut.insert(task.id)
                            rollUp.backOn[task.id] = next
                        }
                        rollUp.leftBehind.append(item)
                    }
                }
            }
        }
        // Dates gone by while the app wasn't opened: noted in the week they were noticed in
        // (`placeNextDates`), so those before it in its own Last Week, and those in it in the
        // next one's.
        for week in covered + [current] {
            for noted in week.missedDates ?? [] {
                let dates = noted.dates.filter { week.startDay == currentStart ? $0 < currentStart : $0 >= week.startDay }
                guard let last = dates.last else { continue }
                // The same task left behind already (its late one gave way): one row, every date.
                if let same = rollUp.leftBehind.first(where: { $0.categoryName.caseInsensitiveCompare(noted.categoryName) == .orderedSame
                    && DuplicateNames.key($0.task.title) == DuplicateNames.key(noted.task.title) && rollUp.missed[$0.id] != nil }) {
                    rollUp.missed[same.id] = Array(Set((rollUp.missed[same.id] ?? []) + dates)).sorted()
                    rollUp.backOn[same.id] = nextDate(of: same.task, after: last, inCardNamed: noted.categoryName)
                    continue
                }
                let card = current.categories.first { $0.name.caseInsensitiveCompare(noted.categoryName) == .orderedSame }
                var task = noted.task
                task.expiresOn = dates.first
                rollUp.leftBehind.append(WeekOverview.Item(categoryID: card?.id ?? UUID(), categoryName: card?.name ?? noted.categoryName,
                                                           symbol: card?.symbol ?? "calendar", task: task))
                rollUp.ranOut.insert(task.id)
                rollUp.notedMissed.insert(task.id)
                rollUp.missed[task.id] = dates
                rollUp.backOn[task.id] = nextDate(of: task, after: last, inCardNamed: noted.categoryName)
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
    /// Whether a Repeating task is on Every Week, or was (a gone-by copy stops repeating; its
    /// next one, of its name in a card of `cardName`, repeats every week): in every week on
    /// its day, its gone-by date isn't left behind (pick 13a, the logic test of 2026-12-13).
    func comesEveryWeek(_ task: ChecklistTask, inCardNamed cardName: String) -> Bool {
        if task.isEveryWeekRepeating { return true }
        guard task.dateRepeat == nil, let date = task.expiresOn else { return false }
        return weeks.contains { week in
            week.categories.contains { card in
                card.name.caseInsensitiveCompare(cardName) == .orderedSame && card.tasks.contains {
                    $0.isEveryWeekRepeating && $0.title.caseInsensitiveCompare(task.title) == .orderedSame && ($0.expiresOn ?? date) > date
                }
            }
        }
    }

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
