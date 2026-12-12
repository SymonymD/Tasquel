//
//  TaskLines.swift
//  Tasquel
//
//  One rule for whether a week already has a task (1.2, docs/plans/2026-11-17-step-1-copies.md).
//  Each week keeps its own copies of the cards and tasks, which is what keeps past weeks as
//  they were. Sync, bringing a task back from a past week, deletions and reminders all ask
//  the same question of those copies, and all answer it here.
//

import Foundation

extension ChecklistTask {
    /// The task this one was copied from: the one it carries over from (`carriedFrom`) or
    /// repeats (`repeatsFrom`). A copy has one or the other, never both. Nil for a task that
    /// isn't a copy.
    var copiedFrom: UUID? { carriedFrom ?? repeatsFrom }

    /// The second half of the rule (`Week.copy(of:comingAs:card:from:lines:)`): what the
    /// Duplicate mark counts as the same task (`Category.duplicateTaskIDs`: the name, capitals
    /// and extra spaces aside, the day and the link, or both none), and `mode` as the mode sync
    /// goes by (`syncMode`). (Without the link, two Google Docs pasted alone, both named
    /// "Google Docs", were one task, and a later week's took this week's place: the 1.2 logic
    /// test's 2.)
    func isNamesake(of task: ChecklistTask, as mode: TaskMode) -> Bool {
        let name = DuplicateNames.key(title)
        return syncMode == mode && dayOfWeek == task.dayOfWeek && link?.absoluteString == task.link?.absoluteString
            && !name.isEmpty && name == DuplicateNames.key(task.title)
    }
}

/// Which tasks are one task across weeks. A copy remembers the task it was copied from
/// (`copiedFrom`); a task, its source, that one's source and so on back to the first are one
/// line, and so is every copy of any of them. Built from the weeks it's given; a week built
/// but not saved (a preview, a week as it will be) is added with `note`, and so is a task
/// whose link sync changes.
///
/// Worked out only when first asked, oldest week first, so each copy takes one step from its
/// source: sync asks nothing of it while every copy is linked straight to its source (the
/// usual case, `WeekCopies`), so paging weeks doesn't go through all of them each time.
final class TaskLines {
    private enum Noted {
        case week(Week)
        case task(ChecklistTask)
    }

    private var unbuilt: [Week]?
    private var pending: [Noted] = []
    /// Each task's source; a task that isn't a copy is its own.
    private var source: [UUID: UUID] = [:]
    private var firstKnown: [UUID: UUID] = [:]

    init(_ weeks: some Sequence<Week>) {
        unbuilt = Array(weeks)
    }

    func note(_ week: Week) {
        guard unbuilt == nil else { return pending.append(.week(week)) }
        for category in week.categories {
            for task in category.tasks { record(task) }
        }
        // A task skipped for the week is still in its line (`Week.skippedTasks`).
        for skipped in week.skippedTasks ?? [] { record(skipped.task) }
    }

    func note(_ task: ChecklistTask) {
        guard unbuilt == nil else { return pending.append(.task(task)) }
        record(task)
    }

    private func build() {
        guard let weeks = unbuilt?.sorted(by: { $0.startDay < $1.startDay }) else { return }
        unbuilt = nil
        let count = weeks.reduce(0) { total, week in week.categories.reduce(total) { $0 + $1.tasks.count } }
        source.reserveCapacity(count)
        firstKnown.reserveCapacity(count)
        for week in weeks {
            for category in week.categories {
                for task in category.tasks {
                    let up = task.copiedFrom ?? task.id
                    source[task.id] = up
                    // Final once its source's is: a source in a later week, or none known, is
                    // worked out when asked.
                    if up == task.id { firstKnown[task.id] = up } else if let first = firstKnown[up] { firstKnown[task.id] = first }
                }
            }
            // A task skipped for the week is still in its line (`Week.skippedTasks`).
            for skipped in week.skippedTasks ?? [] {
                let task = skipped.task, up = task.copiedFrom ?? task.id
                source[task.id] = up
                if up == task.id { firstKnown[task.id] = up } else if let first = firstKnown[up] { firstKnown[task.id] = first }
            }
        }
        for noted in pending {
            switch noted {
            case .week(let week): note(week)
            case .task(let task): record(task)
            }
        }
        pending = []
    }

    private func record(_ task: ChecklistTask) {
        let up = task.copiedFrom ?? task.id
        let known = source[task.id] != nil || firstKnown[task.id] != nil
        guard !known || source[task.id] != up else { return }
        source[task.id] = up
        if known {
            // A changed link (sync adopting or letting go of a copy) changes the lines through it.
            firstKnown.removeAll()
        } else if up == task.id {
            firstKnown[task.id] = up
        } else if let first = firstKnown[up] {
            firstKnown[task.id] = first
        }
    }

    /// The first task of the line `id` is in: the task itself when it isn't a copy.
    func first(of id: UUID) -> UUID {
        build()
        if let known = firstKnown[id] { return known }
        var walked: [UUID] = []
        var seen: Set<UUID> = []
        var current = id
        while true {
            if let known = firstKnown[current] {
                current = known
                break
            }
            guard let up = source[current], up != current, seen.insert(current).inserted else { break }
            walked.append(current)
            current = up
        }
        for step in walked { firstKnown[step] = current }
        if firstKnown[current] == nil, source[current] ?? current == current { firstKnown[current] = current }
        if firstKnown[id] == nil { firstKnown[id] = current }
        return current
    }

    /// Whether `a` and `b` are in one line.
    func sameLine(_ a: UUID, _ b: UUID) -> Bool { first(of: a) == first(of: b) }

    /// Whether `id` was copied from `ancestor`, or from a copy of it, any number of weeks on.
    func isCopy(_ id: UUID, of ancestor: UUID) -> Bool { isCopy(id, ofAny: [ancestor]) }

    /// Whether `id` was copied from one of `ancestors`, or from a copy of one, and so on.
    func isCopy(_ id: UUID, ofAny ancestors: Set<UUID>) -> Bool {
        build()
        var current = id
        var seen: Set<UUID> = []
        while let up = source[current], up != current, seen.insert(current).inserted {
            if ancestors.contains(up) { return true }
            current = up
        }
        return false
    }
}

/// What a week's copies were copied from, counted, so sync sees at once that the week has a
/// task when it has a copy linked straight to it (the usual case), and asks the rule
/// (`Week.copy`, through `TaskLines`) only when it doesn't. Sync keeps it up to date as it
/// adds, removes and relinks the week's tasks, and tells `lines` of each change.
struct WeekCopies {
    let lines: TaskLines
    private var sources: [UUID: Int] = [:]

    init(_ week: Week, lines: TaskLines) {
        self.lines = lines
        for category in week.categories {
            for task in category.tasks {
                if let up = task.copiedFrom { sources[up, default: 0] += 1 }
            }
        }
    }

    /// Whether the week has a task copied straight from `id`.
    func hasCopy(of id: UUID) -> Bool { sources[id, default: 0] > 0 }

    /// The task, as it was, is gone from the week (or about to change its link: `added` follows).
    mutating func removed(_ task: ChecklistTask) {
        if let up = task.copiedFrom { sources[up, default: 0] -= 1 }
    }

    mutating func added(_ task: ChecklistTask) {
        lines.note(task)
        if let up = task.copiedFrom { sources[up, default: 0] += 1 }
    }
}

extension Week {
    /// Whether this week already has `task` coming in as `mode`, by the rule of
    /// `copy(of:comingAs:card:from:lines:)`, for sync, which asks it of every task of the week
    /// before: a copy linked straight to it (`copies`) is in its line, and only without one
    /// does it go through the rule.
    func has(_ task: ChecklistTask, comingAs mode: TaskMode, card: Int?, from source: Week, copies: WeekCopies) -> Bool {
        copies.hasCopy(of: task.id) || copy(of: task, comingAs: mode, card: card, from: source, lines: copies.lines) != nil
    }

    /// Where this week already has `task`, a task of another week coming in as `mode` (synced
    /// from the week before, or brought back from a past week). The one rule:
    /// 1. a task in its line, in any card: a copy of it some weeks on, the task it came from,
    ///    or another copy of that, renamed or changed or not;
    /// 2. otherwise, in this week's card for it (`card`), a task with its name, its day and
    ///    that mode (`isNamesake`) that isn't a copy of another task of `source`, the week
    ///    `task` is in: typed again by hand, or a copy from before copies were linked. The task
    ///    there then does what the copy would have done, so a One-Time task of that name never
    ///    stops one that carries over or repeats, "Gym" on Monday never stops "Gym" on
    ///    Wednesday, and a second "Gym" gets a copy of its own.
    func copy(of task: ChecklistTask, comingAs mode: TaskMode, card: Int?, from source: Week,
              lines: TaskLines) -> (category: Int, task: Int)? {
        let line = lines.first(of: task.id)
        for ci in categories.indices {
            if let ti = categories[ci].tasks.firstIndex(where: { lines.first(of: $0.id) == line }) { return (ci, ti) }
        }
        guard let card, categories.indices.contains(card) else { return nil }
        let ti = categories[card].tasks.firstIndex { here in
            guard here.isNamesake(of: task, as: mode) else { return false }
            guard here.copiedFrom != nil else { return true }
            return !source.categories.contains { $0.tasks.contains { $0.id != task.id && lines.sameLine($0.id, here.id) } }
        }
        return ti.map { (card, $0) }
    }

    /// This week's card for `card`, a card of the week `other`: the card of its name; else the
    /// card it was renamed to since (a card whose name `other` doesn't have, holding a task in
    /// the line of one of its tasks); nil when there's neither. Renames reach the current and
    /// later weeks, not past ones, so a past week's card can have another name here.
    func cardIndex(for card: Category, of other: Week, lines: TaskLines) -> Int? {
        if let ci = categories.firstIndex(where: { $0.name == card.name }) { return ci }
        // Usually there's no card here that `other` lacks by name, and lines aren't needed.
        let otherNames = Set(other.categories.map(\.name))
        let candidates = categories.indices.filter { !otherNames.contains(categories[$0].name) && !categories[$0].tasks.isEmpty }
        guard !candidates.isEmpty, !card.tasks.isEmpty else { return nil }
        let lineFirsts = Set(card.tasks.map { lines.first(of: $0.id) })
        return candidates.first { ci in categories[ci].tasks.contains { lineFirsts.contains(lines.first(of: $0.id)) } }
    }
}
