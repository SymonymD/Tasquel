//
//  CheckedOrderTests.swift
//  TasquelTests
//
//  The user, 2026-12-06, grocery shopping: a checked item took about a second to move down,
//  and went among the checked ones by the list's order. It moves at once now, and the latest
//  check is first among the checked (`SubTask.checkNumber`). The days are in 2099.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct CheckedOrderTests {
    private let clock = TestClock(2099, 3, 4)  // a Wednesday
    private let directory: URL
    private var store: ChecklistStore

    init() throws {
        directory = FileManager.default.temporaryDirectory.appending(path: "CheckedOrderTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent)!,
                               now: { clock.now }, calendar: { clock.calendar })
    }

    private var cardID: UUID { store.selectedWeek!.categories[0].id }
    private func look(_ day: Int) {
        store.navigateToDate(clock.calendar.date(from: DateComponents(year: 2099, month: 3, day: day, hour: 12))!)
    }

    /// A list of Eggs, Milk, Bread and Butter, none checked.
    private func groceries(mode: TaskMode = .carryOver) throws -> UUID {
        let id = try #require(store.addTask(categoryID: cardID, title: "Groceries", mode: mode, type: .list))
        for item in ["Eggs", "Milk", "Bread", "Butter"] { _ = store.addSubtask(categoryID: cardID, taskID: id, title: item) }
        return id
    }

    private func check(_ name: String, in id: UUID) throws {
        let item = try #require(store.viewedTask(cardID, id)?.subtasks.first { $0.title == name })
        store.toggleSubtask(categoryID: cardID, taskID: id, subtaskID: item.id)
    }

    /// The items as shown with Sort Checked Items on.
    private func shown(_ id: UUID) -> [String] {
        SubTask.shown(store.viewedTask(cardID, id)?.subtasks ?? [], checkedLast: true).map(\.title)
    }

    @Test("A checked item goes first among the checked; unchecked, back to its place among the unchecked")
    func latestCheckFirst() throws {
        let id = try groceries()
        try check("Eggs", in: id)
        try check("Bread", in: id)
        #expect(shown(id) == ["Milk", "Butter", "Bread", "Eggs"], "Bread, checked last, is first of the checked")
        try check("Milk", in: id)
        #expect(shown(id) == ["Butter", "Milk", "Bread", "Eggs"])
        try check("Bread", in: id)  // unchecked
        #expect(shown(id) == ["Bread", "Butter", "Milk", "Eggs"], "back to its place, the rest as they were")
        #expect(store.viewedTask(cardID, id)?.subtasks.first { $0.title == "Bread" }?.checkNumber == nil)
    }

    @Test("Quick checks keep the order they came in: no clock involved (the clock never moves here)")
    func quickChecksKeepOrder() throws {
        let id = try groceries()
        for name in ["Butter", "Eggs", "Bread"] { try check(name, in: id) }
        #expect(shown(id) == ["Milk", "Bread", "Eggs", "Butter"])
    }

    @Test("The order is saved: it's the same after a relaunch")
    func savedOrder() throws {
        let id = try groceries()
        try check("Eggs", in: id)
        try check("Bread", in: id)
        let clock = clock
        let reopened = ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent)!,
                                      now: { clock.now }, calendar: { clock.calendar })
        let items = reopened.viewedTask(cardID, id)?.subtasks ?? []
        #expect(SubTask.shown(items, checkedLast: true).map(\.title) == ["Milk", "Butter", "Bread", "Eggs"])
    }

    @Test("Checking the list checks the rest together, ahead of the earlier checks; unchecking it straight after puts back the checks as they were")
    func checkingTheList() throws {
        let id = try groceries()
        try check("Eggs", in: id)
        try check("Bread", in: id)
        store.toggleTask(categoryID: cardID, taskID: id)
        #expect(shown(id) == ["Milk", "Butter", "Bread", "Eggs"], "the newly checked first, in the list's order")
        store.toggleTask(categoryID: cardID, taskID: id)
        #expect(shown(id) == ["Milk", "Butter", "Bread", "Eggs"])
        let items = store.viewedTask(cardID, id)?.subtasks ?? []
        #expect(items.filter(\.isCompleted).map(\.title) == ["Eggs", "Bread"], "the checks from before, nothing more")
        #expect(items.filter { !$0.isCompleted }.allSatisfy { $0.checkNumber == nil })
    }

    @Test("Uncheck All clears every check's number")
    func uncheckAllClears() throws {
        let id = try groceries()
        try check("Eggs", in: id)
        try check("Bread", in: id)
        store.uncheckAll(categoryID: cardID, taskID: id)
        #expect(store.viewedTask(cardID, id)?.subtasks.allSatisfy { !$0.isCompleted && $0.checkNumber == nil } == true)
    }

    @Test("A repeating list comes back next week with its checks in the same order, saved ahead or not")
    func repeatingKeepsOrder() throws {
        let id = try groceries(mode: .repeating)
        try check("Eggs", in: id)
        try check("Bread", in: id)
        look(11)
        let preview = try #require(store.selectedWeek?.categories[0].tasks.first { $0.title == "Groceries" })
        #expect(SubTask.shown(preview.subtasks, checkedLast: true).map(\.title) == ["Milk", "Butter", "Bread", "Eggs"], "next week's preview")
        _ = store.addTask(categoryID: cardID, title: "Saves next week", mode: .oneTime)
        look(4)
        try check("Milk", in: id)  // the saved copy follows a check made here
        look(11)
        let saved = try #require(store.selectedWeek?.categories[0].tasks.first { $0.title == "Groceries" })
        #expect(SubTask.shown(saved.subtasks, checkedLast: true).map(\.title) == ["Butter", "Milk", "Bread", "Eggs"], "the saved copy follows")
    }
}
