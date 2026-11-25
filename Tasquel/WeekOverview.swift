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

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dates: "Dates"
        case .goals: "Goals"
        case .oneTime: "One-Time"
        case .carryOver: "Carry Over"
        }
    }

    var retroTitle: String {
        switch self {
        case .dates: "DATES"
        case .goals: "GOALS"
        case .oneTime: "ONE-TIME"
        case .carryOver: "CARRY"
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
        }
    }
}

// MARK: - Roll-up

/// Last week at a glance, for the first open in a new week (1.2 step 5, the user's idea,
/// 2026-11-14): what got done (and which goals were met), what carried over into this week
/// (each can be dropped), and what was left behind (each can be brought to this week). Last
/// week is the latest saved week before this one, so a week the app wasn't opened in doesn't
/// skip it (no sheet on Dec 21 after a skipped Dec 14; the days study, 2026-11-22).
struct WeekRollUp: Equatable {
    /// Last week's first day.
    let weekStart: DayKey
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

    /// The goals among `done`.
    var goalsMet: [WeekOverview.Item] { done.filter { $0.task.taskType == .goal } }
    /// Goals not met that got somewhere.
    var goalsPartway: [WeekOverview.Item] {
        goals.filter { !$0.task.goalWasMet && ($0.task.goalProgress ?? 0) > 0 }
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

    /// Last week as it ended, beside this week (see `WeekRollUp`): the latest saved week before
    /// the current one. Nil without one, or with nothing in it to say.
    func weekRollUp() -> WeekRollUp? {
        let currentStart = weekStartDay(containing: currentDate)
        guard let last = weeks.filter({ $0.startDay < currentStart }).max(by: { $0.startDay < $1.startDay }),
              let current = weeks.first(where: { $0.startDay == currentStart }) else { return nil }
        var rollUp = WeekRollUp(weekStart: last.startDay)
        let lastIDs = Set(last.categories.flatMap { $0.tasks.map(\.id) })
        // This week's tasks by their source, and by card and name, to tell what came along.
        let sources = Set(current.categories.flatMap { $0.tasks.compactMap { $0.carriedFrom ?? $0.repeatsFrom } })
        let namesHere = Set(current.categories.flatMap { card in
            card.tasks.map { "\(card.name.lowercased())|\($0.title.lowercased())" }
        })
        for card in sortedCategories(last.categories) {
            for task in card.orderedTasks(firstWeekday: firstWeekday) {
                let item = WeekOverview.Item(categoryID: card.id, categoryName: card.name, symbol: card.symbol, task: task)
                let ranOut = task.expiresOn.map { $0 < currentStart } == true
                if task.taskType == .goal, (task.goalTarget ?? 0) > 0 { rollUp.goals.append(item) }
                if task.isCompleted || (task.taskType == .goal && task.goalWasMet) {
                    rollUp.done.append(item)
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
        for card in sortedCategories(current.categories) {
            for task in card.orderedTasks(firstWeekday: firstWeekday)
            where !task.isCompleted && task.mode == .carryOver && task.carriedFrom.map(lastIDs.contains) == true {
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
    /// week (`lastRollUpWeek`, settings), with something to say. Marks it as shown.
    func takeRollUpForNewWeek() -> WeekRollUp? {
        let currentStart = weekStartDay(containing: currentDate)
        guard lastRollUpWeek != currentStart else { return nil }
        lastRollUpWeek = currentStart
        saveSettings()
        return weekRollUp()
    }
}
