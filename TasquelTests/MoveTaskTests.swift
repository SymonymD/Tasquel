//
//  MoveTaskTests.swift
//  TasquelTests
//
//  1.3 step 3, Move to…: a task into another card of its week, with what it has, its copies in
//  saved later weeks following, past weeks kept, and Undo. The days are in 2099.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct MoveTaskTests {
    private let clock = TestClock(2099, 3, 4)  // a Wednesday
    private let store: ChecklistStore

    init() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "MoveTaskTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent)!,
                               now: { clock.now }, calendar: { clock.calendar })
    }

    private func card(_ index: Int) -> Tasquel.Category { store.selectedWeek!.categories[index] }
    private func look(_ year: Int, _ month: Int, _ day: Int) {
        store.navigateToDate(clock.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!)
    }

    @Test("A task moves with what it has, and Undo puts it back")
    func moveKeepsTheTask() throws {
        let from = card(0).id, to = card(1).id
        let id = try #require(store.addTask(categoryID: from, title: "Buy dog food", mode: .carryOver))
        store.setTaskDay(categoryID: from, taskID: id, day: 6)
        store.setTaskTime(categoryID: from, taskID: id, time: 9 * 60, alertMinutesBefore: 0)
        store.moveTask(categoryID: from, taskID: id, toCategoryID: to)
        #expect(!card(0).tasks.contains { $0.id == id })
        let moved = try #require(card(1).tasks.first { $0.id == id })
        #expect(moved.title == "Buy dog food" && moved.mode == .carryOver && moved.dayOfWeek == 6 && moved.timeOfDay == 540)
        #expect(store.lastDelete?.verb == "Moved")
        store.undoLastDelete()
        #expect(card(0).tasks.contains { $0.id == id })
        #expect(!card(1).tasks.contains { $0.id == id })
    }

    @Test("Into a Just this week card it's One-Time; a pin needs room")
    func moveIntoThisWeekOnlyAndPins() throws {
        let from = card(0).id
        store.addCategory(name: "This week", symbol: "star", thisWeekOnly: true)
        let to = try #require(store.selectedWeek?.categories.first { $0.name == "This week" }?.id)
        let id = try #require(store.addTask(categoryID: from, title: "Repeat me", mode: .repeating))
        store.moveTask(categoryID: from, taskID: id, toCategoryID: to)
        #expect(store.viewedTask(to, id)?.mode == .oneTime)

        let pinTo = card(1).id
        for title in ["A", "B"] {
            let pinned = try #require(store.addTask(categoryID: pinTo, title: title, mode: .carryOver))
            store.setTaskPinned(categoryID: pinTo, taskID: pinned, pinned: true)
        }
        let pinnedHere = try #require(store.addTask(categoryID: from, title: "Pinned here", mode: .carryOver))
        store.setTaskPinned(categoryID: from, taskID: pinnedHere, pinned: true)
        store.moveTask(categoryID: from, taskID: pinnedHere, toCategoryID: pinTo)
        #expect(store.viewedTask(pinTo, pinnedHere)?.isPinned == false, "the card had its two pins")
    }

    @Test("Its copy in a saved later week moves too; last week keeps its own")
    func copiesFollowPastStays() throws {
        let fromName = card(0).name, toName = card(1).name
        let id = try #require(store.addTask(categoryID: card(0).id, title: "Call the vet", mode: .carryOver))
        // Next week saved, with the task carried into it.
        look(2099, 3, 11)
        _ = try #require(store.addTask(categoryID: card(0).id, title: "Saves next week", mode: .oneTime))
        #expect(store.selectedWeek!.categories.first { $0.name == fromName }!.tasks.contains { $0.title == "Call the vet" })
        // On to next week (it's this week now), and move it there.
        clock.now = clock.calendar.date(from: DateComponents(year: 2099, month: 3, day: 11, hour: 12))!
        look(2099, 3, 11)
        look(2099, 3, 18)
        _ = try #require(store.addTask(categoryID: card(0).id, title: "Saves the week after", mode: .oneTime))
        look(2099, 3, 11)
        let here = try #require(store.selectedWeek!.categories.first { $0.name == fromName }!.tasks.first { $0.title == "Call the vet" })
        store.moveTask(categoryID: card(0).id, taskID: here.id, toCategoryID: card(1).id)
        look(2099, 3, 18)
        let later = store.selectedWeek!.categories
        #expect(later.first { $0.name == toName }!.tasks.contains { $0.title == "Call the vet" }, "its copy moved")
        #expect(!later.first { $0.name == fromName }!.tasks.contains { $0.title == "Call the vet" })
        look(2099, 3, 4)
        #expect(store.selectedWeek!.categories.first { $0.name == fromName }!.tasks.contains { $0.id == id }, "last week keeps its own")
    }
}
