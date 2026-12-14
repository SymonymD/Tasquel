//
//  Review12LeftoverTests.swift
//  TasquelTests
//
//  What the 1.2 review (`reviews/applereview-2026-11-26/`) left for 1.3, fixed: F3, the
//  regression reviewer's carry-over day across a week-start change with next week saved.
//

import Foundation
import Testing
@testable import Tasquel

@MainActor
struct Review12LeftoverTests {
    private func makeStore(_ clock: TestClock) -> ChecklistStore {
        let directory = FileManager.default.temporaryDirectory.appending(path: "Review12Leftover-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let defaults = UserDefaults(suiteName: "Review12Leftover-\(UUID().uuidString)")!
        return ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar }, appVersion: "1.3")
    }

    private func tasks(_ store: ChecklistStore, _ title: String, inWeek start: DayKey) -> [ChecklistTask] {
        store.weeks.first { $0.startDay == start }?.categories.flatMap(\.tasks).filter { $0.title == title } ?? []
    }

    @Test("F3: a carry-over task for Sunday, next week saved, keeps its Sunday across Monday → Sunday → Monday weeks",
          .disabled("A day is a date off Repeating since 2026-12-13 (JB's try-out): a carry-over Sunday is a deadline that stays in front of you"))
    func carryOverDayWithNextWeekSaved() throws {
        let clock = TestClock(2099, 11, 26)  // Thursday; weeks start Monday (Nov 23 – 29)
        let store = makeStore(clock)
        let card = store.selectedWeek!.categories[0].id
        let mom = try #require(store.addTask(categoryID: card, title: "Call mom", mode: .carryOver))
        store.setTaskDay(categoryID: card, taskID: mom, day: 1)  // Sunday, Nov 29
        // Wednesday has gone by: "Gym class" goes into next week, which saves it, with Call
        // mom's untouched carried copy.
        var gym = ParsedTask(title: "Gym class", mode: .carryOver)
        gym.day = 4
        _ = try #require(store.addParsedTask(gym, categoryID: card))
        #expect(tasks(store, "Call mom", inWeek: DayKey(year: 2099, month: 11, day: 30)).count == 1, "its copy next week")

        store.setWeekStartsOnSunday(true)  // Sun Nov 22 – Sat 28; Sunday Nov 29 is next week now
        #expect(tasks(store, "Call mom", inWeek: DayKey(year: 2099, month: 11, day: 22)).isEmpty, "not left on Sunday Nov 22, gone by")
        let there = tasks(store, "Call mom", inWeek: DayKey(year: 2099, month: 11, day: 29))
        #expect(there.map(\.id) == [mom], "the task itself, in its copy's place: \(there.map(\.id))")
        #expect(tasks(store, "Gym class", inWeek: DayKey(year: 2099, month: 11, day: 29)).count == 1)

        store.setWeekStartsOnSunday(false)  // Mon Nov 23 – Sun 29 again
        #expect(tasks(store, "Call mom", inWeek: DayKey(year: 2099, month: 11, day: 23)).map(\.id) == [mom], "back on Sunday Nov 29, this week")
        // Next week syncs with this one when it's looked at (or becomes this week).
        store.navigateToDate(clock.weeks(1, from: clock.now))
        #expect(tasks(store, "Call mom", inWeek: DayKey(year: 2099, month: 11, day: 30)).map(\.carriedFrom) == [mom], "next week: a carried copy")
        #expect(tasks(store, "Gym class", inWeek: DayKey(year: 2099, month: 11, day: 30)).count == 1)
    }

    @Test("F3: a copy changed in next week isn't replaced: the task stays, not late",
          .disabled("A day is a date off Repeating since 2026-12-13 (JB's try-out): a carry-over Sunday is a deadline that stays in front of you"))
    func editedCopyBlocksTheMove() throws {
        let clock = TestClock(2099, 11, 26)
        let store = makeStore(clock)
        let card = store.selectedWeek!.categories[0].id
        let mom = try #require(store.addTask(categoryID: card, title: "Call mom", mode: .carryOver))
        store.setTaskDay(categoryID: card, taskID: mom, day: 1)
        var gym = ParsedTask(title: "Gym class", mode: .carryOver)
        gym.day = 4
        _ = try #require(store.addParsedTask(gym, categoryID: card))
        // Next week's copy, given a sub-task there: the user's own now.
        store.navigateToDate(clock.weeks(1, from: clock.now))
        let nextCard = store.selectedWeek!.categories[0].id
        let copy = try #require(store.selectedWeek!.categories[0].tasks.first { $0.title == "Call mom" })
        _ = store.addSubtask(categoryID: nextCard, taskID: copy.id, title: "Ask about Christmas")
        store.navigateToDate(clock.now)

        store.setWeekStartsOnSunday(true)
        let stayed = try #require(tasks(store, "Call mom", inWeek: DayKey(year: 2099, month: 11, day: 22)).first)
        #expect(stayed.id == mom)
        #expect(!stayed.isLate(inWeekStarting: DayKey(year: 2099, month: 11, day: 22), firstWeekday: store.firstWeekday,
                               today: DayKey(year: 2099, month: 11, day: 26)))
        #expect(tasks(store, "Call mom", inWeek: DayKey(year: 2099, month: 11, day: 29)).map(\.subtasks.count) == [1], "the copy as changed")
    }
}
