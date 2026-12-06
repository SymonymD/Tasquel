//
//  UncheckAllTests.swift
//  TasquelTests
//
//  1.3 step 4, Uncheck All for a list (the user's "Button to clear lists", Riley's
//  dealbreaker): every item and the list itself unchecked at once, with Undo; a repeating
//  list's untouched copies in saved later weeks follow. The days are in 2099.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct UncheckAllTests {
    private let clock = TestClock(2099, 3, 4)  // a Wednesday
    private let store: ChecklistStore

    init() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "UncheckAllTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent)!,
                               now: { clock.now }, calendar: { clock.calendar })
    }

    private var cardID: UUID { store.selectedWeek!.categories[0].id }
    private func look(_ day: Int) {
        store.navigateToDate(clock.calendar.date(from: DateComponents(year: 2099, month: 3, day: day, hour: 12))!)
    }

    /// A list of Eggs, Milk and Bread with every item checked.
    private func checkedList(mode: TaskMode = .carryOver) throws -> UUID {
        let id = try #require(store.addTask(categoryID: cardID, title: "Groceries", mode: mode, type: .list))
        for item in ["Eggs", "Milk", "Bread"] { _ = store.addSubtask(categoryID: cardID, taskID: id, title: item) }
        for item in store.viewedTask(cardID, id)!.subtasks { store.toggleSubtask(categoryID: cardID, taskID: id, subtaskID: item.id) }
        #expect(store.viewedTask(cardID, id)?.isCompleted == true)
        return id
    }

    @Test("Every item and the list unchecked; Undo puts the checks back")
    func unchecksEverything() throws {
        let id = try checkedList()
        #expect(store.viewedTask(cardID, id)?.hasCheckedItems == true)
        store.uncheckAll(categoryID: cardID, taskID: id)
        let list = try #require(store.viewedTask(cardID, id))
        #expect(!list.isCompleted && list.subtasks.allSatisfy { !$0.isCompleted })
        #expect(!list.hasCheckedItems)
        #expect(store.lastDelete?.verb == "Unchecked")
        store.undoLastDelete()
        #expect(store.viewedTask(cardID, id)?.subtasks.allSatisfy(\.isCompleted) == true)
        #expect(store.viewedTask(cardID, id)?.isCompleted == true)
    }

    @Test("Some checked: just those; nothing checked, nothing happens")
    func someChecked() throws {
        let id = try #require(store.addTask(categoryID: cardID, title: "Packing", mode: .carryOver, type: .list))
        for item in ["Socks", "Charger"] { _ = store.addSubtask(categoryID: cardID, taskID: id, title: item) }
        #expect(store.viewedTask(cardID, id)?.hasCheckedItems == false)
        store.uncheckAll(categoryID: cardID, taskID: id)
        #expect(store.lastDelete == nil, "nothing to undo")
        let socks = try #require(store.viewedTask(cardID, id)?.subtasks.first)
        store.toggleSubtask(categoryID: cardID, taskID: id, subtaskID: socks.id)
        store.uncheckAll(categoryID: cardID, taskID: id)
        #expect(store.viewedTask(cardID, id)?.subtasks.allSatisfy { !$0.isCompleted } == true)
    }

    @Test("A repeating list unchecked this week: next week's saved, untouched copy follows")
    func repeatingCopiesFollow() throws {
        let id = try checkedList(mode: .repeating)
        look(11)  // next week, saved by an edit
        _ = store.addTask(categoryID: cardID, title: "Saves next week", mode: .oneTime)
        #expect(store.selectedWeek!.categories[0].tasks.first { $0.title == "Groceries" }?.subtasks.allSatisfy(\.isCompleted) == true,
                "it came with its checks")
        look(4)
        store.uncheckAll(categoryID: cardID, taskID: id)
        look(11)
        #expect(store.selectedWeek!.categories[0].tasks.first { $0.title == "Groceries" }?.subtasks.allSatisfy { !$0.isCompleted } == true)
    }

    @Test("Not in a past week")
    func notInThePast() throws {
        let id = try checkedList()
        clock.now = clock.calendar.date(from: DateComponents(year: 2099, month: 3, day: 11, hour: 12))!
        look(4)
        store.uncheckAll(categoryID: cardID, taskID: id)
        #expect(store.viewedTask(cardID, id)?.subtasks.allSatisfy(\.isCompleted) == true)
    }
}
