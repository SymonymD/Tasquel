//
//  LessClutterTests.swift
//  TasquelTests
//
//  1.3, less clutter in a card (docs/plans/2026-12-04-less-clutter.md; the user, 2026-12-04):
//  Add Task at the top, so a task added or brought to a card goes first among its unpinned
//  tasks (pasted lines keep their own order), while the copies a week makes itself keep
//  their place; and closing a card folds its lists. The days are in 2099.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct LessClutterTests {
    private let clock = TestClock(2099, 3, 4)  // a Wednesday
    private let store: ChecklistStore

    init() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "LessClutterTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent)!,
                               now: { clock.now }, calendar: { clock.calendar })
    }

    private var cardID: UUID { store.selectedWeek!.categories[0].id }
    private var otherCardID: UUID { store.selectedWeek!.categories[1].id }

    private func titles(_ id: UUID? = nil) -> [String] {
        store.selectedWeek!.categories.first { $0.id == (id ?? cardID) }!
            .orderedTasks(firstWeekday: store.firstWeekday).map(\.title)
    }

    private func titles(inWeek start: DayKey, card name: String) -> [String] {
        store.weeks.first { $0.startDay == start }?.categories.first { $0.name == name }?
            .orderedTasks(firstWeekday: store.firstWeekday).map(\.title) ?? []
    }

    /// Adds a task the way the add row does (`placeParsedTask`).
    @discardableResult
    private func add(_ title: String, to card: UUID? = nil, mode: TaskMode = .carryOver, after: UUID? = nil) -> UUID? {
        store.placeParsedTask(ParsedTask(title: title, mode: mode), categoryID: card ?? cardID, after: after)?.id
    }

    /// The card shows a pinned P, then A, then B (`addTask(categoryID:title:)` puts them
    /// last, in order: how tests build a card).
    private func pinnedThenAB() throws -> (a: UUID, b: UUID) {
        let p = try #require(store.addTask(categoryID: cardID, title: "P"))
        let a = try #require(store.addTask(categoryID: cardID, title: "A"))
        let b = try #require(store.addTask(categoryID: cardID, title: "B"))
        store.setTaskPinned(categoryID: cardID, taskID: p, pinned: true)
        #expect(titles() == ["P", "A", "B"])
        return (a, b)
    }

    @Test("A new task goes first among the unpinned ones, under the pinned")
    func newTaskGoesFirstAmongUnpinned() throws {
        _ = try pinnedThenAB()
        add("C")
        #expect(titles() == ["P", "C", "A", "B"])
    }

    @Test("Pasted lines keep their own order, as a block on top")
    func pastedLinesKeepTheirOrder() throws {
        _ = try pinnedThenAB()
        let x = try #require(add("X"))
        add("Y", after: x)
        #expect(titles() == ["P", "X", "Y", "A", "B"])
    }

    @Test("A task moved to another card lands on top there")
    func movedTaskLandsOnTop() throws {
        let (_, b) = try pinnedThenAB()
        _ = store.addTask(categoryID: otherCardID, title: "Q")
        store.moveTask(categoryID: cardID, taskID: b, toCategoryID: otherCardID)
        #expect(titles(otherCardID) == ["B", "Q"])
    }

    @Test("A task brought back from last week lands on top")
    func broughtTaskLandsOnTop() throws {
        let past = cardID
        let books = try #require(store.addTask(categoryID: past, title: "Return books", mode: .oneTime))
        let lastWeek = store.selectedWeek!.startDay
        clock.now = clock.weeks(1, from: clock.now)
        store.navigateToDate(clock.now)
        _ = store.addTask(categoryID: cardID, title: "Gym")
        _ = try #require(store.bringIntoCurrentWeek(categoryID: past, taskID: books, fromWeekStarting: lastWeek, mode: .carryOver))
        #expect(titles() == ["Return books", "Gym"])
    }

    @Test("A task for a day gone by lands on top of next week's card")
    func passedDayTaskLandsOnTopOfNextWeek() throws {
        let name = store.selectedWeek!.categories[0].name
        let nextWeek = store.selectedWeek!.startDay.adding(days: 7)
        _ = store.addTask(categoryID: cardID, title: "Gym", mode: .repeating)  // so next week's card holds one
        var call = ParsedTask(title: "Call dentist", mode: .oneTime)
        call.keepsMode = true  // One-Time picked: a day gone by sends it to next week (typed, it stays here: pick 4a, 2026-12-16).
        call.day = 2  // Monday: gone by on a Wednesday
        let placed = try #require(store.placeParsedTask(call, categoryID: cardID))
        #expect(placed.weekStart == nextWeek)
        #expect(titles(inWeek: nextWeek, card: name).first == "Call dentist")
    }

    @Test("A date's next one, placed by the app, takes its line's place (the user, 2026-12-11: no order change week to week)")
    func nextDateKeepsItsPlace() throws {
        let name = store.selectedWeek!.categories[0].name
        _ = store.addTask(categoryID: cardID, title: "Gym", mode: .repeating)
        var haircut = ParsedTask(title: "Haircut", mode: .oneTime)
        haircut.lastDay = DayKey(year: 2099, month: 3, day: 6)
        haircut.dateRepeat = .monthly
        _ = try #require(store.placeParsedTask(haircut, categoryID: cardID))
        // A month on: the next one is placed in the week of Apr 6.
        clock.now = clock.calendar.date(from: DateComponents(year: 2099, month: 4, day: 6, hour: 12))!
        store.navigateToDate(clock.now)
        let week = store.selectedWeek!.startDay
        // Every Month: the one gone by unchecked comes in late, beside the next one (unpaid
        // bills, `markUnpaidBills`). Both placed by the app where Haircut was, above Gym (at the
        // end until 2026-12-11).
        #expect(titles(inWeek: week, card: name) == ["Haircut", "Haircut", "Gym"])
    }

    @Test("A saved later week's untouched copies follow the new order")
    func laterWeekFollowsTheNewOrder() throws {
        let name = store.selectedWeek!.categories[0].name
        _ = store.addTask(categoryID: cardID, title: "A")
        let thisWeek = clock.now
        // Next week saved by an edit there.
        store.navigateToDate(clock.weeks(1, from: thisWeek))
        let nextWeek = store.selectedWeek!.startDay
        _ = store.addTask(categoryID: store.selectedWeek!.categories[1].id, title: "Saves the week")
        store.navigateToDate(thisWeek)
        add("New")
        store.navigateToDate(clock.weeks(1, from: thisWeek))
        #expect(titles(inWeek: nextWeek, card: name) == ["New", "A"])
    }

    // MARK: Closing a card folds its lists

    private func task(_ id: UUID, inWeek start: DayKey? = nil) -> ChecklistTask? {
        let week = start.flatMap { s in store.weeks.first { $0.startDay == s } } ?? store.selectedWeek
        return week?.categories.flatMap(\.tasks).first { $0.id == id || $0.carriedFrom == id }
    }

    @Test("Folding a card's lists folds every list in it, and later weeks' copies, not its other tasks")
    func foldListsFoldsEveryList() throws {
        let groceries = try #require(store.addTask(categoryID: cardID, title: "Groceries", mode: .carryOver, type: .list))
        let hardware = try #require(store.addTask(categoryID: cardID, title: "Hardware", mode: .carryOver, type: .list))
        let call = try #require(store.addTask(categoryID: cardID, title: "Call Mom"))
        let thisWeek = clock.now
        store.navigateToDate(clock.weeks(1, from: thisWeek))
        let nextWeek = store.selectedWeek!.startDay
        _ = store.addTask(categoryID: store.selectedWeek!.categories[1].id, title: "Saves the week")
        store.navigateToDate(thisWeek)
        store.foldLists(categoryID: cardID)
        #expect(task(groceries)?.isListFolded == true)
        #expect(task(hardware)?.isListFolded == true)
        #expect(task(call)?.isListFolded == false, "a checkbox isn't a list")
        #expect(task(groceries, inWeek: nextWeek)?.isListFolded == true, "next week's untouched copy follows")
    }

    @Test("Folding in next week's unsaved preview doesn't save the week")
    func foldListsLeavesAPreviewUnsaved() throws {
        _ = try #require(store.addTask(categoryID: cardID, title: "Groceries", mode: .carryOver, type: .list))
        let saved = store.weeks.count
        store.navigateToDate(clock.weeks(1, from: clock.now))
        store.foldLists(categoryID: cardID)
        #expect(store.weeks.count == saved, "still a preview")
    }

    @Test("A delete's Undo stays across a fold, and the fold stays after it")
    func foldListsKeepsUndo() throws {
        let groceries = try #require(store.addTask(categoryID: cardID, title: "Groceries", mode: .carryOver, type: .list))
        let gone = try #require(store.addTask(categoryID: cardID, title: "Gone"))
        store.deleteTask(categoryID: cardID, taskID: gone)
        #expect(store.lastDelete != nil)
        store.foldLists(categoryID: cardID)
        #expect(store.lastDelete != nil, "the Undo stays")
        store.undoLastDelete()
        #expect(task(gone) != nil, "the delete is undone")
        #expect(task(groceries)?.isListFolded == true, "the fold stays")
    }
}
