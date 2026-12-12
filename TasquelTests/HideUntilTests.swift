//
//  HideUntilTests.swift
//  TasquelTests
//
//  Hide Until: when the next one of a date that repeats shows in its cards
//  (`ChecklistTask.dateRepeatShows`, `RepeatShows`). Thursday, Dec 10, 2026, weeks from Monday.
//  `docs/plans/2026-12-09-monthly-weekday-design.md`.
//

import Testing
import Foundation
@testable import Tasquel

private func dk(_ year: Int, _ month: Int, _ day: Int) -> DayKey { DayKey(year: year, month: month, day: day) }

@MainActor
private final class HideScenario {
    let clock = TestClock(2026, 12, 10)
    let store: ChecklistStore
    let cardName: String

    init() {
        let directory = FileManager.default.temporaryDirectory.appending(path: "HideUntilTests-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let defaults = UserDefaults(suiteName: "HideUntilTests-\(UUID().uuidString)")!
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
        cardName = store.selectedWeek!.categories[0].name
    }

    var cardID: UUID { store.selectedWeek!.categories.first { $0.name == cardName }!.id }

    /// A task dated `date` repeating `repeats`, with Hide Until `shows`.
    func add(_ title: String, _ mode: TaskMode, on date: DayKey, repeats: DateRepeat, shows: RepeatShows?) throws {
        let id = try #require(store.addTask(categoryID: cardID, title: title, mode: mode))
        store.setTaskDate(categoryID: cardID, taskID: id, lastDay: date, repeats: repeats)
        for wi in store.weeks.indices {
            for ci in store.weeks[wi].categories.indices {
                for ti in store.weeks[wi].categories[ci].tasks.indices where store.weeks[wi].categories[ci].tasks[ti].id == id {
                    store.weeks[wi].categories[ci].tasks[ti].dateRepeatShows = shows
                }
            }
        }
    }

    func open(_ year: Int, _ month: Int, _ day: Int) {
        clock.now = clock.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
        store.navigateToDate(clock.now)
    }

    /// The saved week and task of that name dated `date`.
    func saved(_ title: String, on date: DayKey) -> (week: DayKey, task: ChecklistTask)? {
        for week in store.weeks.sorted(by: { $0.startDay < $1.startDay }) {
            for task in week.categories.flatMap(\.tasks) where task.title == title && task.expiresOn == date {
                return (week.startDay, task)
            }
        }
        return nil
    }
}

@MainActor
struct HideUntilTests {

    @Test("No choice saved: a week before an Every Month date, as before")
    func noneSavedIsTodaysRule() throws {
        let s = try HideScenario()
        try s.add("Rent", .carryOver, on: dk(2026, 12, 15), repeats: .monthly, shows: nil)
        s.open(2026, 12, 16)
        let next = try #require(s.saved("Rent", on: dk(2027, 1, 15)))
        #expect(next.week == dk(2027, 1, 4))
    }

    @Test("Show Always: the next one is in this week at once, carrying over until its date")
    func showAlwaysComesAtOnce() throws {
        let s = try HideScenario()
        try s.add("Rent", .carryOver, on: dk(2026, 12, 15), repeats: .monthly, shows: .always)
        s.open(2026, 12, 16)
        let next = try #require(s.saved("Rent", on: dk(2027, 1, 15)))
        #expect(next.week == dk(2026, 12, 14))
        #expect(next.task.mode == .carryOver)
        #expect(next.task.dateRepeatShows == .always, "the next one keeps the choice")
    }

    @Test("1 Week Before on an Every Year date")
    func weekBeforeOnAYearly() throws {
        let s = try HideScenario()
        try s.add("Mom's birthday", .carryOver, on: dk(2026, 12, 15), repeats: .yearly, shows: .weekBefore)
        s.open(2026, 12, 16)
        let next = try #require(s.saved("Mom's birthday", on: dk(2027, 12, 15)))
        #expect(next.week == dk(2027, 12, 6), "the week holding Dec 8")
    }

    @Test("1 Month Before is what an Every Year date does with no choice")
    func monthBeforeOnAYearlyIsTheDefault() throws {
        for shows in [RepeatShows.monthBefore, nil] {
            let s = try HideScenario()
            try s.add("Mom's birthday", .carryOver, on: dk(2026, 12, 15), repeats: .yearly, shows: shows)
            s.open(2026, 12, 16)
            let next = try #require(s.saved("Mom's birthday", on: dk(2027, 12, 15)))
            #expect(next.week == dk(2027, 11, 15), "the week holding Nov 15")
        }
    }

    @Test("Every 2 Weeks has no choice")
    func everyTwoWeeksIgnoresIt() throws {
        let s = try HideScenario()
        try s.add("Check-in", .carryOver, on: dk(2026, 12, 15), repeats: .everyTwoWeeks, shows: .always)
        s.open(2026, 12, 16)
        let next = try #require(s.saved("Check-in", on: dk(2026, 12, 29)))
        #expect(next.week == dk(2026, 12, 21), "a week before (in its own week until 2026-12-11)")
        #expect(DateRepeat.everyTwoWeeks.comesBack(before: dk(2026, 12, 29), shows: .always) == dk(2026, 12, 22))
    }

    @Test("The carried copy and the next one keep the choice")
    func copiesKeepTheChoice() throws {
        let s = try HideScenario()
        try s.add("Rent", .carryOver, on: dk(2026, 12, 15), repeats: .monthly, shows: .always)
        s.open(2026, 12, 21)
        let all = s.store.weeks.flatMap(\.categories).flatMap(\.tasks).filter { $0.title == "Rent" }
        #expect(all.count >= 2)
        // The one gone by stops repeating and takes its choice with it; the rest keep it.
        let repeating = all.filter { $0.dateRepeat != nil }
        #expect(!repeating.isEmpty)
        #expect(repeating.allSatisfy { $0.dateRepeatShows == .always })
        #expect(all.filter { $0.dateRepeat == nil }.allSatisfy { $0.dateRepeatShows == nil })
        var copy = ChecklistTask(title: "Rent")
        var source = ChecklistTask(title: "Rent")
        source.dateRepeatShows = .weekBefore
        copy.takeExpiry(from: source)
        #expect(copy.dateRepeatShows == .weekBefore)
    }

    @Test("A later week and the drop-down's Later follow it")
    func previewsFollowIt() throws {
        let s = try HideScenario()
        try s.add("Rent", .carryOver, on: dk(2026, 12, 15), repeats: .monthly, shows: nil)
        s.store.navigateToDate(s.clock.calendar.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 12))!)
        #expect(!s.store.selectedWeek!.categories.flatMap(\.tasks).contains { $0.expiresOn == dk(2027, 1, 15) }, "not yet by the default")

        let t = try HideScenario()
        try t.add("Rent", .carryOver, on: dk(2026, 12, 15), repeats: .monthly, shows: .always)
        t.store.navigateToDate(t.clock.calendar.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 12))!)
        let ahead = try #require(t.store.selectedWeek!.categories.flatMap(\.tasks).first { $0.expiresOn == dk(2027, 1, 15) })
        #expect(t.store.isForeseen(ahead.id))

        let later = t.store.comingUp(after: t.store.selectedWeek!)
        let item = try #require(later.first { $0.task.title == "Rent" && $0.task.expiresOn == dk(2027, 1, 15) })
        #expect(item.weekStart == dk(2026, 12, 21), "from the next week on, not Jan 4")
    }

    @Test func choicesByKind() {
        #expect(RepeatShows.choices(for: .monthly) == [.weekBefore, .always])
        #expect(RepeatShows.choices(for: .monthlyWeekday) == [.weekBefore, .always])
        #expect(RepeatShows.choices(for: .yearly) == [.weekBefore, .monthBefore, .always])
        #expect(RepeatShows.choices(for: .everyTwoWeeks).isEmpty)
        #expect(RepeatShows.allCases.map(\.label) == ["1 Week Before", "1 Month Before", "Don't Hide"])
    }

    @Test("Saved, lenient, and cleared with the repeat")
    func savedAndCleared() throws {
        var task = ChecklistTask(title: "Rent")
        task.expiresOn = dk(2026, 12, 15)
        task.dateRepeat = .monthly
        task.dateRepeatShows = .always
        let data = try JSONEncoder().encode(task)
        #expect(try JSONDecoder().decode(ChecklistTask.self, from: data).dateRepeatShows == .always)
        var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        json["dateRepeatShows"] = "someday"
        let bad = try JSONDecoder().decode(ChecklistTask.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(bad.dateRepeatShows == nil)

        let s = try HideScenario()
        try s.add("Rent", .carryOver, on: dk(2026, 12, 15), repeats: .monthly, shows: .always)
        let id = try #require(s.store.selectedWeek!.categories.flatMap(\.tasks).first { $0.title == "Rent" }?.id)
        s.store.setTaskDate(categoryID: s.cardID, taskID: id, lastDay: dk(2026, 12, 15), repeats: nil)
        #expect(s.store.selectedWeek!.categories.flatMap(\.tasks).first { $0.id == id }?.dateRepeatShows == nil)
    }
}

// MARK: - The question on the line, and the move

/// Today Thursday, Dec 10, 2026, weeks from Monday: "first saturday of every month" is Jan 2,
/// whose week starts Dec 28; a week before it is Dec 26, in the week of Dec 21.
private let jan2 = dk(2027, 1, 2)
private let cutHair = "cut hair first saturday of every month"

/// The task anywhere in the saved weeks, with its week and card.
@MainActor
private func located(_ id: UUID, in store: ChecklistStore) -> (week: DayKey, card: String, task: ChecklistTask)? {
    for week in store.weeks {
        for card in week.categories {
            if let task = card.tasks.first(where: { $0.id == id }) { return (week.startDay, card.name, task) }
        }
    }
    return nil
}

/// The saved week starting `start`'s tasks named like `title`.
@MainActor
private func named(_ title: String, inWeek start: DayKey, of store: ChecklistStore) -> [ChecklistTask] {
    store.weeks.first { $0.startDay == start }?.categories.flatMap(\.tasks)
        .filter { DuplicateNames.key($0.title) == DuplicateNames.key(title) } ?? []
}

/// Edits the week `offset` weeks ahead, so it's saved with what it carries (a later week saved
/// ahead), then comes back to this week.
@MainActor
private func saveAhead(_ p: LogicPhone, weeks offset: Int) {
    p.view(weeksAhead: offset)
    p.store.addTask(categoryID: p.cardID("Errands"), title: "Other \(offset)")
    p.viewToday()
}

/// The question on the task's line (`asksHideUntil`), and the move its answer makes
/// (`ChecklistStore.setHideUntil`).
extension HideUntilTests {

    @Test("Smart Add: added where it was typed, carrying over, and its line asks")
    func smartAddAsks() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.smartAdd(cutHair, in: "Errands"))
        #expect(placed.weekStart == dk(2026, 12, 7))
        let task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(task.mode == .carryOver)
        #expect(task.expiresOn == jan2)
        #expect(task.dateRepeat == .monthlyWeekday)
        #expect(task.asksHideUntil == true)
    }

    @Test("One-Time picked: into its date's week, and no question")
    func oneTimeDoesntAsk() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.addTyped("cut hair", in: "Errands", mode: .oneTime, date: jan2, repeats: .monthlyWeekday))
        #expect(placed.weekStart == dk(2026, 12, 28))
        let task = try #require(located(placed.id, in: p.store)?.task)
        #expect(task.mode == .oneTime)
        #expect(task.dateRepeat == .monthlyWeekday)
        #expect(task.asksHideUntil == nil)

        // Nor from the task's own calendar.
        p.viewToday()
        let id = try #require(p.store.addTask(categoryID: p.cardID("Errands"), title: "Book club", mode: .oneTime))
        p.store.setTaskDate(categoryID: p.cardID("Errands"), taskID: id, lastDay: dk(2026, 12, 12), repeats: .monthly)
        #expect(p.task("Book club", in: "Errands")?.dateRepeat == .monthly)
        #expect(p.task("Book club", in: "Errands")?.asksHideUntil == nil)
    }

    @Test("Every 2 Weeks has no choice, so no question")
    func everyTwoWeeksDoesntAsk() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.smartAdd("pay crew every other friday", in: "Errands"))
        let task = try #require(located(placed.id, in: p.store)?.task)
        #expect(task.dateRepeat == .everyTwoWeeks)
        #expect(task.asksHideUntil == nil)

        let id = try #require(p.store.addTask(categoryID: p.cardID("Errands"), title: "Check-in", mode: .carryOver))
        p.store.setTaskDate(categoryID: p.cardID("Errands"), taskID: id, lastDay: dk(2026, 12, 18), repeats: .everyTwoWeeks)
        #expect(p.task("Check-in", in: "Errands")?.asksHideUntil == nil)
    }

    @Test("Return reading the words asks as Smart Add does")
    func returnAsks() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.pressReturn(cutHair, in: "Errands"))
        #expect(placed.weekStart == dk(2026, 12, 7))
        let task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(task.dateRepeat == .monthlyWeekday)
        #expect(task.asksHideUntil == true)
    }

    @Test("The add row's calendar: a date picked with Every Month asks")
    func addRowCalendarAsks() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        // No mode picked is Carry Over in the add row (`AddTaskRowCard.addTask`); picked here,
        // since the harness's `addTyped` still makes an unpicked later date One-Time.
        let placed = try #require(p.addTyped("cut hair", in: "Errands", mode: .carryOver, date: jan2, repeats: .monthlyWeekday))
        #expect(placed.weekStart == dk(2026, 12, 7))
        let task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(task.dateRepeatWeek == 1)
        #expect(task.asksHideUntil == true)
    }

    @Test("The task's calendar asks once: Every Month to Every Year doesn't ask again")
    func calendarAsksOnce() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let card = p.cardID("Errands")
        let id = try #require(p.store.addTask(categoryID: card, title: "Haircut", mode: .carryOver))
        p.store.setTaskDate(categoryID: card, taskID: id, lastDay: dk(2027, 1, 9))
        #expect(p.task("Haircut", in: "Errands")?.asksHideUntil == nil, "a date alone doesn't ask")
        p.store.setTaskDate(categoryID: card, taskID: id, lastDay: dk(2027, 1, 9), repeats: .monthly)
        #expect(p.task("Haircut", in: "Errands")?.asksHideUntil == true)

        #expect(!p.store.setHideUntil(categoryID: card, taskID: id, .always))
        #expect(p.task("Haircut", in: "Errands")?.asksHideUntil == nil)
        #expect(p.task("Haircut", in: "Errands")?.dateRepeatShows == .always)

        p.store.setTaskDate(categoryID: card, taskID: id, lastDay: dk(2027, 1, 9), repeats: .yearly)
        let task = try #require(p.task("Haircut", in: "Errands"))
        #expect(task.dateRepeat == .yearly)
        #expect(task.asksHideUntil == nil, "it was already Every Month: answered, not asked again")
        #expect(task.dateRepeatShows == .always, "Show Always is an Every Year choice too")

        // The repeat ending takes an unanswered question with it.
        let other = try #require(p.store.addTask(categoryID: card, title: "Rent", mode: .carryOver))
        p.store.setTaskDate(categoryID: card, taskID: other, lastDay: dk(2027, 1, 1), repeats: .monthly)
        #expect(p.task("Rent", in: "Errands")?.asksHideUntil == true)
        p.store.setTaskDate(categoryID: card, taskID: other, lastDay: dk(2027, 1, 1), repeats: nil)
        #expect(p.task("Rent", in: "Errands")?.asksHideUntil == nil)
    }

    // Set Date went on 2026-12-10 (the user: "just.. set the date"): the date is set, and asks, at once.
    @Test("A typed date with Every Year is set at once and asks Hide Until at once")
    func typedRepeatAsksAtOnce() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.smartAdd("Mom's birthday May 14", in: "Errands"))
        let after = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(after.expiresOn == dk(2027, 5, 14))
        #expect(after.dateRepeat == .yearly)
        #expect(after.asksHideUntil == true)
    }

    @Test("1 Week Before: the task moves to the week holding a week before its date")
    func weekBeforeMovesIt() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.smartAdd(cutHair, in: "Errands"))
        #expect(p.store.setHideUntil(categoryID: p.cardID("Errands"), taskID: placed.id, .weekBefore))

        #expect(!p.tasks("Errands").contains { $0.id == placed.id }, "gone from this week")
        let there = try #require(located(placed.id, in: p.store))
        #expect(there.week == dk(2026, 12, 21))
        #expect(there.card == "Errands")
        #expect(there.task.dateRepeatShows == .weekBefore)
        #expect(there.task.asksHideUntil == nil)
        #expect(there.task.carriedFrom == nil && there.task.repeatsFrom == nil, "not a copy")
        #expect(there.task.isUserEdited, "the user's own there")
        #expect(there.task.mode == .carryOver)
        #expect(there.task.expiresOn == jan2)
        #expect(there.task.dateRepeat == .monthlyWeekday)
        #expect(p.store.addedElsewhere == nil, "no pop-up: the user chose it")
        // No countdown: "Moved to …" in its place for 3 seconds (the user, 2026-12-11).
        #expect(p.store.leaving.allSatisfy { $0.isMovedNote && $0.countsDown && !$0.canUndo }, "no countdown")
        // Once: the week of Dec 21 was built with the task still here, carrying one in.
        #expect(named("cut hair saturday", inWeek: dk(2026, 12, 21), of: p.store).count == 1)
        p.check("moved")

        // Hidden next week; there the week after; carried on from there.
        p.view(weeksAhead: 1)
        #expect(!p.week.categories.flatMap(\.tasks).contains { DuplicateNames.key($0.title) == "cut hair saturday" })
        p.view(weeksAhead: 2)
        #expect(p.week.categories.flatMap(\.tasks).filter { DuplicateNames.key($0.title) == "cut hair saturday" }.count == 1)
        p.view(weeksAhead: 3)
        #expect(p.week.categories.flatMap(\.tasks).contains { $0.expiresOn == jan2 && DuplicateNames.key($0.title) == "cut hair saturday" })
        p.viewToday()
    }

    @Test("Moving takes its untouched copies in the weeks saved ahead before it")
    func movesPastCopiesSavedAhead() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.smartAdd(cutHair, in: "Errands"))
        saveAhead(p, weeks: 1)
        saveAhead(p, weeks: 2)
        #expect(named("cut hair saturday", inWeek: dk(2026, 12, 14), of: p.store).count == 1, "carried into the week saved ahead")

        #expect(p.store.setHideUntil(categoryID: p.cardID("Errands"), taskID: placed.id, .weekBefore))
        #expect(named("cut hair saturday", inWeek: dk(2026, 12, 14), of: p.store).isEmpty)
        let there = named("cut hair saturday", inWeek: dk(2026, 12, 21), of: p.store)
        #expect(there.map(\.id) == [placed.id], "only the task itself, not a copy beside it")
        p.check("moved past weeks saved ahead")
    }

    @Test("Show Always: the line goes and the task stays")
    func showAlwaysKeepsIt() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.smartAdd(cutHair, in: "Errands"))
        saveAhead(p, weeks: 1)
        #expect(!p.store.setHideUntil(categoryID: p.cardID("Errands"), taskID: placed.id, .always))
        let task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(task.asksHideUntil == nil)
        #expect(task.dateRepeatShows == .always)
        #expect(task.isUserEdited)
        #expect(located(placed.id, in: p.store)?.week == dk(2026, 12, 7), "still here")
        // Its later copies take the choice, as they take the repeat.
        let copy = try #require(named("cut hair saturday", inWeek: dk(2026, 12, 14), of: p.store).first)
        #expect(copy.dateRepeatShows == .always)
        #expect(copy.asksHideUntil == nil)

        // The choice it has, picked again on the copy: nothing changes, so it still follows.
        p.view(weeksAhead: 1)
        #expect(!p.store.setHideUntil(categoryID: p.cardID("Errands"), taskID: copy.id, .always))
        #expect(p.tasks("Errands").first { $0.id == copy.id }?.isUserEdited == false)
    }

    @Test("Already in the week it would come back in: it stays, and the line goes")
    func alreadyInItsWeekStays() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 28))
        let placed = try #require(p.smartAdd(cutHair, in: "Errands"))
        #expect(placed.weekStart == dk(2026, 12, 28))
        #expect(p.tasks("Errands").first { $0.id == placed.id }?.expiresOn == jan2)
        #expect(!p.store.setHideUntil(categoryID: p.cardID("Errands"), taskID: placed.id, .weekBefore))
        let task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(task.asksHideUntil == nil)
        #expect(task.dateRepeatShows == .weekBefore)
        #expect(located(placed.id, in: p.store)?.week == dk(2026, 12, 28), "still here")
    }

    /// The card deleted from next week on. (Just this week can't be turned on while a task is
    /// dated after the week: the user's pick 10a, the 1.3 logic test of 2026-12-10.)
    @Test("No card of its name later, so it stays")
    func noCardLaterKeepsIt() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.smartAdd(cutHair, in: "Errands"))
        #expect(p.tasks("Errands").first { $0.id == placed.id }?.asksHideUntil == true)
        p.store.setCategoryThisWeekOnly(p.cardID("Errands"), true)
        #expect(p.isThisWeekOnly("Errands") == false, "a task dated after the week keeps the card")
        p.view(weeksAhead: 1)
        p.store.deleteCategory(p.cardID("Errands"))
        p.viewToday()
        #expect(!p.store.setHideUntil(categoryID: p.cardID("Errands"), taskID: placed.id, .weekBefore))
        let task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(task.asksHideUntil == nil)
        #expect(located(placed.id, in: p.store)?.week == dk(2026, 12, 7), "still here")
    }

    @Test("The question and the answer are saved")
    func answerSurvivesRelaunch() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let asked = try #require(p.smartAdd(cutHair, in: "Errands"))
        let answered = try #require(p.smartAdd("book club 2nd thursday of the month", in: "Errands"))
        #expect(!p.store.setHideUntil(categoryID: p.cardID("Errands"), taskID: answered.id, .always))
        p.relaunch()
        let a = try #require(p.tasks("Errands").first { $0.id == asked.id })
        #expect(a.asksHideUntil == true)
        #expect(a.dateRepeatShows == nil)
        let b = try #require(p.tasks("Errands").first { $0.id == answered.id })
        #expect(b.asksHideUntil == nil)
        #expect(b.dateRepeatShows == .always)

        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(a)) as? [String: Any])
        json["asksHideUntil"] = "yes"
        let bad = try JSONDecoder().decode(ChecklistTask.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(bad.asksHideUntil == nil, "lenient")
    }

    @Test("Copies don't ask, nor does its next one")
    func copiesDontAsk() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.smartAdd(cutHair, in: "Errands"))
        p.view(weeksAhead: 1)
        let preview = try #require(p.week.categories.flatMap(\.tasks).first { $0.carriedFrom == placed.id })
        #expect(preview.asksHideUntil == nil)

        p.pass(days: 7)
        let copy = try #require(p.tasks("Errands").first { $0.carriedFrom == placed.id })
        #expect(copy.asksHideUntil == nil)
        #expect(copy.dateRepeat == .monthlyWeekday)
        #expect(located(placed.id, in: p.store)?.task.asksHideUntil == true, "still asked on the task itself")

        // Past Jan 2: the one gone by stops repeating, and the next one (Feb 6) doesn't ask.
        p.pass(days: 18)
        let all = p.store.weeks.flatMap(\.categories).flatMap(\.tasks).filter { DuplicateNames.key($0.title) == "cut hair saturday" }
        #expect(all.contains { $0.expiresOn == dk(2027, 2, 6) })
        #expect(all.allSatisfy { $0.asksHideUntil == nil })
    }

    @Test("A kind that doesn't offer the choice saved clears it, and doesn't ask again")
    func kindChangeClearsAChoiceItDoesntOffer() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let card = p.cardID("Errands")
        let id = try #require(p.store.addTask(categoryID: card, title: "Anniversary", mode: .carryOver))
        p.store.setTaskDate(categoryID: card, taskID: id, lastDay: dk(2026, 12, 20), repeats: .yearly)
        #expect(p.task("Anniversary", in: "Errands")?.asksHideUntil == true)
        // Nov 20 has gone by: it stays.
        #expect(!p.store.setHideUntil(categoryID: card, taskID: id, .monthBefore))
        #expect(p.task("Anniversary", in: "Errands")?.dateRepeatShows == .monthBefore)
        saveAhead(p, weeks: 1)
        #expect(named("Anniversary", inWeek: dk(2026, 12, 14), of: p.store).first?.dateRepeatShows == .monthBefore)

        p.store.setTaskDate(categoryID: card, taskID: id, lastDay: dk(2026, 12, 20), repeats: .monthly)
        let task = try #require(p.task("Anniversary", in: "Errands"))
        #expect(task.dateRepeat == .monthly)
        #expect(task.dateRepeatShows == nil, "1 Month Before isn't an Every Month choice")
        #expect(task.asksHideUntil == nil, "it was already Every Year")
        let copy = try #require(named("Anniversary", inWeek: dk(2026, 12, 14), of: p.store).first)
        #expect(copy.dateRepeat == .monthly)
        #expect(copy.dateRepeatShows == nil)
    }

    // MARK: The move, over time (the final review, 2026-12-10)

    /// Added on Thursday, Dec 3 (the week of Nov 30), dated Sat, Jan 2 (January's first
    /// Saturday: Jan 1, 2027 is a Friday), Every Month on its 1st Saturday, carrying over: by
    /// Dec 10 its copy is in the week of Dec 7 (`carriedFrom` the task). Answered there, 1 Week
    /// Before: Sat, Dec 26, in the week of Dec 21. The next one is February's first Saturday,
    /// Feb 6 (Feb 1, 2027 is a Monday), back a week before it, Sat, Jan 30, in the week of Jan 25.
    @Test("A carried copy answered: gone from the weeks between, kept by its week's final sync, one next date")
    func carriedCopyAnsweredThenTimePasses() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 3))
        let card = p.cardID("Errands")
        let id = try #require(p.store.addTask(categoryID: card, title: "cut hair", mode: .carryOver))
        p.store.setTaskDate(categoryID: card, taskID: id, lastDay: jan2, repeats: .monthlyWeekday, repeatWeek: 1)
        #expect(p.task("cut hair", in: "Errands")?.asksHideUntil == true)

        p.pass(days: 7)
        #expect(p.week.startDay == dk(2026, 12, 7))
        let copy = try #require(p.tasks("Errands").first { $0.carriedFrom == id })
        #expect(copy.dateRepeat == .monthlyWeekday && copy.dateRepeatWeek == 1)
        #expect(copy.asksHideUntil == nil, "a copy doesn't ask")

        #expect(p.store.setHideUntil(categoryID: p.cardID("Errands"), taskID: copy.id, .weekBefore))
        #expect(!p.tasks("Errands").contains { DuplicateNames.key($0.title) == "cut hair" }, "gone from this week")
        let there = try #require(located(copy.id, in: p.store))
        #expect(there.week == dk(2026, 12, 21))
        #expect(there.task.carriedFrom == nil && there.task.isUserEdited, "the user's own there")
        #expect(named("cut hair", inWeek: dk(2026, 11, 30), of: p.store).map(\.id) == [id], "the week it came from keeps it")
        // `move` deletes it here with `deleteTask`, which dismisses what it was carried from.
        #expect(p.week.dismissedCarryOvers?.contains(id) == true)
        p.check("a carried copy moved")

        // The old line doesn't come back, here or after a relaunch.
        p.relaunch()
        #expect(!p.tasks("Errands").contains { DuplicateNames.key($0.title) == "cut hair" }, "not carried in again")

        // Monday, Dec 14: the week between is without it.
        p.pass(days: 4)
        #expect(p.week.startDay == dk(2026, 12, 14))
        #expect(!p.tasks("Errands").contains { DuplicateNames.key($0.title) == "cut hair" })
        p.check("the week between")

        // Monday, Dec 21: its week's final sync keeps it, once.
        p.pass(days: 7)
        #expect(p.week.startDay == dk(2026, 12, 21))
        #expect(p.tasks("Errands").filter { DuplicateNames.key($0.title) == "cut hair" }.map(\.id) == [copy.id])
        p.check("its week")

        // Monday, Jan 4: Jan 2 has gone by. Exactly one next date, Feb 6, from the week of Jan 25;
        // the old line (deleted from the week of Dec 7) has none of its own.
        p.pass(days: 14)
        let feb6 = p.store.weeks.flatMap { week in
            week.categories.flatMap(\.tasks).filter { $0.expiresOn == dk(2027, 2, 6) && DuplicateNames.key($0.title) == "cut hair" }
                .map { (week.startDay, $0) }
        }
        #expect(feb6.count == 1)
        #expect(feb6.first?.0 == dk(2027, 1, 25), "a week before Feb 6")
        #expect(feb6.first?.1.dateRepeatShows == .weekBefore, "the next one keeps the answer")
        p.check("after Jan 2")

        // Monday, Jan 25: there, once.
        p.pass(days: 21)
        #expect(p.tasks("Errands").filter { $0.expiresOn == dk(2027, 2, 6) }.count == 1)
        p.check("the week of Jan 25")
    }

    @Test("A goal moved by its answer keeps its total, its amounts by their dates, off the week it goes to")
    func movedGoalKeepsItsAmountsByDate() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 8))
        let card = p.cardID("Errands")
        // A Day goal, 30 a day on 3 days, set up on Tuesday: 5 then, 10 on Thursday (a day before
        // set-up takes nothing, the logic test of 2026-12-12).
        let walk = try #require(p.store.addTask(categoryID: card, title: "Walk", mode: .carryOver))
        p.store.updateTaskType(categoryID: card, taskID: walk, type: .goal)
        p.store.setGoalTarget(categoryID: card, taskID: walk, target: 30)
        p.store.setGoalStep(categoryID: card, taskID: walk, step: nil, days: 3, period: .day)
        #expect(p.task("Walk", in: "Errands")?.goalOpenWeekdays != nil, "set up on a Tuesday: Tuesday on")
        p.store.logGoal(categoryID: card, taskID: walk, amount: 5)
        p.clock.now = p.clock.calendar.date(byAdding: .day, value: 2, to: p.clock.now)!  // Thursday
        p.store.logGoal(categoryID: card, taskID: walk, amount: 10)
        // A Week goal, 100 pages: 20 today.
        let read = try #require(p.store.addTask(categoryID: card, title: "Read", mode: .carryOver))
        p.store.updateTaskType(categoryID: card, taskID: read, type: .goal)
        p.store.setGoalTarget(categoryID: card, taskID: read, target: 100, kind: .custom, unit: "pages")
        p.store.logGoal(categoryID: card, taskID: read, amount: 20)
        for id in [walk, read] {
            p.store.setTaskDate(categoryID: card, taskID: id, lastDay: jan2, repeats: .monthlyWeekday, repeatWeek: 1)
        }
        let before = try #require(p.task("Walk", in: "Errands"))
        #expect(before.goalProgress == 15)
        #expect(before.goalDayProgress?[4] == 10 && before.goalDayProgress?[2] == 5, "Thursday's and Tuesday's")
        #expect(!before.isCompleted)

        #expect(p.store.setHideUntil(categoryID: card, taskID: walk, .weekBefore))
        #expect(p.store.setHideUntil(categoryID: p.cardID("Errands"), taskID: read, .weekBefore))
        let movedWalk = try #require(located(walk, in: p.store))
        #expect(movedWalk.week == dk(2026, 12, 21))
        #expect(movedWalk.task.goalProgress == 15, "its total")
        #expect(movedWalk.task.goalDayProgress == nil, "Thursday's 10 isn't Thursday Dec 24's")
        #expect(movedWalk.task.goalOffWeekProgress == ["2026-12-10": 10, "2026-12-08": 5], "kept by date, off the week")
        #expect(movedWalk.task.goalOpenWeekdays == nil, "every day of the week of Dec 21 is open")
        let movedRead = try #require(located(read, in: p.store))
        #expect(movedRead.week == dk(2026, 12, 21))
        #expect(movedRead.task.goalProgress == 20)
        #expect(movedRead.task.goalDayProgress == nil)
        #expect(movedRead.task.goalOffWeekProgress == ["2026-12-10": 20])
        p.check("moved goals")
        // Saved: the amounts off the week come back with it.
        p.relaunch()
        #expect(located(walk, in: p.store)?.task.goalOffWeekProgress == ["2026-12-10": 10, "2026-12-08": 5])
        #expect(located(walk, in: p.store)?.task.goalProgress == 15)
        #expect(located(read, in: p.store)?.task.goalOffWeekProgress == ["2026-12-10": 20])
    }

    /// The calendar's Set saves the date and its repeat first, then the Hide Until picked
    /// (`TaskRowCard.pickHideUntil`). Every Year answered 1 Month Before, then Every Month with 1
    /// Week Before picked in one Set: the month before doesn't carry over to Every Month, so the
    /// pick is the new kind's default, and was taken for no change (the final review,
    /// 2026-12-10): nothing saved, the task left where it was.
    @Test("A pick in the calendar with the repeat changed in the same Set is an answer, the new kind's default too")
    func calendarPickWithANewKindAnswers() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let card = p.cardID("Errands")
        let id = try #require(p.store.addTask(categoryID: card, title: "Book club", mode: .carryOver))
        p.store.setTaskDate(categoryID: card, taskID: id, lastDay: dk(2026, 12, 31), repeats: .yearly)
        #expect(!p.store.setHideUntil(categoryID: card, taskID: id, .monthBefore), "Dec 1 has gone by: it stays")

        p.store.setTaskDate(categoryID: card, taskID: id, lastDay: dk(2026, 12, 31), repeats: .monthly)
        let now = try #require(p.task("Book club", in: "Errands"))
        #expect(now.dateRepeatShows == nil && now.asksHideUntil == nil, "a choice Every Month doesn't offer goes; not asked again")
        #expect(!now.calendarPickAnswers(.weekBefore, repeatChanged: false), "the choice in effect, nothing else changed: no edit")
        #expect(now.calendarPickAnswers(.always, repeatChanged: false))
        #expect(now.calendarPickAnswers(.weekBefore, repeatChanged: true), "picked with the new repeat: an answer")
        #expect(!now.calendarPickAnswers(.monthBefore, repeatChanged: true), "not an Every Month choice")

        #expect(p.store.setHideUntil(categoryID: card, taskID: id, .weekBefore))
        let there = try #require(located(id, in: p.store))
        #expect(there.week == dk(2026, 12, 21), "Dec 24's week")
        #expect(there.task.dateRepeatShows == .weekBefore)
    }

    /// A bill paid early, then answered (the final review): it stays in this week's Done, and
    /// the choice is kept for its next one.
    @Test("A task already checked off: the choice is saved, and it stays where it is")
    func checkedTaskStays() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.smartAdd(cutHair, in: "Errands"))
        p.store.toggleTask(categoryID: p.cardID("Errands"), taskID: placed.id)
        #expect(p.tasks("Errands").first { $0.id == placed.id }?.isCompleted == true)

        #expect(!p.store.setHideUntil(categoryID: p.cardID("Errands"), taskID: placed.id, .weekBefore), "not moved")
        let task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(task.isCompleted)
        #expect(task.dateRepeatShows == .weekBefore)
        #expect(task.asksHideUntil == nil, "answered")
        #expect(located(placed.id, in: p.store)?.week == dk(2026, 12, 7))
        #expect(named("cut hair saturday", inWeek: dk(2026, 12, 21), of: p.store).isEmpty)
        p.check("checked, answered")

        // Monday, Jan 4: its next one, Feb 6, comes back a week before, as answered.
        p.pass(days: 25)
        let next = p.store.weeks.flatMap { week in
            week.categories.flatMap(\.tasks).filter { $0.expiresOn == dk(2027, 2, 6) && DuplicateNames.key($0.title) == "cut hair saturday" }
                .map { (week.startDay, $0) }
        }
        #expect(next.count == 1)
        #expect(next.first?.0 == dk(2027, 1, 25))
        p.check("its next one")
    }
}
