//
//  SearchTests.swift
//  TasquelTests
//
//  1.3 step 7, search across weeks (5 of 6 testers in the 2026-12-01 study): each task once,
//  at its copy in this week if it has one, else the nearest week that has it; names and list
//  items, ignoring capitals and accents. The days are in 2099.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct SearchTests {
    private let clock = TestClock(2099, 3, 4)  // Wednesday; the week is Mon Mar 2
    private let store: ChecklistStore

    init() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "SearchTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent)!,
                               now: { clock.now }, calendar: { clock.calendar })
    }

    private var cardID: UUID { store.selectedWeek!.categories[0].id }
    private func day(_ d: Int) -> DayKey { DayKey(year: 2099, month: 3, day: d) }
    private func look(_ d: Int) {
        store.navigateToDate(clock.calendar.date(from: DateComponents(year: 2099, month: 3, day: d, hour: 12))!)
    }

    @Test("Once per task, at this week's copy, whatever the capitals; accents too")
    func oncePerTask() throws {
        _ = try #require(store.addTask(categoryID: cardID, title: "Call the café", mode: .carryOver))
        look(11)
        _ = store.addTask(categoryID: cardID, title: "Saves next week", mode: .oneTime)  // the copy is saved there too
        look(4)
        let results = store.search("CAFE")
        #expect(results.count == 1)
        #expect(results.first?.item.task.title == "Call the café")
        #expect(results.first?.item.weekStart == day(2))
        #expect(results.first?.matchedItem == nil)
    }

    @Test("A list's item finds the list, saying which")
    func listItems() throws {
        let id = try #require(store.addTask(categoryID: cardID, title: "Groceries", mode: .carryOver, type: .list))
        _ = store.addSubtask(categoryID: cardID, taskID: id, title: "Oat milk")
        let result = try #require(store.search("milk").first)
        #expect(result.item.task.title == "Groceries" && result.matchedItem == "Oat milk")
    }

    @Test("Only in a past week, or only in a later one: found there")
    func otherWeeks() throws {
        let old = try #require(store.addTask(categoryID: cardID, title: "Renew passport", mode: .oneTime))
        store.toggleTask(categoryID: cardID, taskID: old)
        look(11)
        _ = store.addTask(categoryID: cardID, title: "Book flights", mode: .oneTime)
        clock.now = clock.calendar.date(from: DateComponents(year: 2099, month: 3, day: 5, hour: 12))!
        look(5)
        #expect(store.search("passport").first?.item.weekStart == day(2))
        #expect(store.search("flights").first?.item.weekStart == day(9))
        clock.now = clock.calendar.date(from: DateComponents(year: 2099, month: 3, day: 16, hour: 12))!
        look(16)
        #expect(store.search("passport").first?.item.weekStart == day(2), "a past week's, as it was")
        #expect(store.search("flights").first?.item.weekStart == day(9))
    }

    @Test("This week's unfinished first, then later weeks, then earlier ones; nothing for blank words")
    func order() throws {
        let done = try #require(store.addTask(categoryID: cardID, title: "Plan A", mode: .oneTime))
        store.toggleTask(categoryID: cardID, taskID: done)
        _ = store.addTask(categoryID: cardID, title: "Plan B", mode: .oneTime)
        look(11)
        _ = store.addTask(categoryID: cardID, title: "Plan C", mode: .oneTime)
        look(4)
        #expect(store.search("plan").map(\.item.task.title) == ["Plan B", "Plan A", "Plan C"])
        #expect(store.search("  ").isEmpty)
    }
}
