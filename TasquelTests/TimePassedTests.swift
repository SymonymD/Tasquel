//
//  TimePassedTests.swift
//  TasquelTests
//
//  A task's time once it has passed (the user, 2026-12-08: "change the time and the bell to
//  orange"): unfinished, on the day its time is for, from that moment on. With a day or a
//  date, that day; with neither, every day until it's done, as its alert, so it's new again
//  the next morning. Never in a past or a later week. The days are in 2099.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct TimePassedTests {
    private let clock = TestClock(2099, 3, 4)  // Wednesday noon; the week is Mon Mar 2 – Sun Mar 8
    private let directory: URL
    private let store: ChecklistStore

    init() throws {
        directory = FileManager.default.temporaryDirectory.appending(path: "TimePassedTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        store = ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent)!,
                               now: { [clock] in clock.now }, calendar: { [clock] in clock.calendar })
    }

    private var week: Week { store.selectedWeek! }
    private var card: Tasquel.Category { week.categories[0] }
    private func at(_ d: Int, _ h: Int, _ m: Int = 0) -> Date {
        clock.calendar.date(from: DateComponents(year: 2099, month: 3, day: d, hour: h, minute: m))!
    }
    private func task(_ id: UUID) -> ChecklistTask { card.tasks.first { $0.id == id }! }
    private func passed(_ id: UUID) -> Bool { store.timeHasPassed(of: task(id), inWeekStarting: week.startDay) }

    private func timed(_ title: String, _ minutes: Int, mode: TaskMode = .carryOver) throws -> UUID {
        let id = try #require(store.addTask(categoryID: card.id, title: title, mode: mode))
        store.setTaskTime(categoryID: card.id, taskID: id, time: minutes, alertMinutesBefore: 0, alertAt: nil)
        return id
    }

    @Test("With no day, its time passes each day, and is new again the next")
    func noDayPassesEachDay() throws {
        let movie = try timed("Movie", 21 * 60, mode: .repeating)
        #expect(!passed(movie), "noon")
        clock.now = at(4, 21, 1)
        #expect(passed(movie), "a minute after 9 PM")
        clock.now = at(5, 9)
        #expect(!passed(movie), "the next morning")
    }

    @Test("Checked off, its time never shows as passed")
    func doneIsNotPassed() throws {
        let movie = try timed("Movie", 21 * 60)
        clock.now = at(4, 21, 1)
        store.toggleTask(categoryID: card.id, taskID: movie)
        #expect(!passed(movie))
    }

    @Test("With a day, its day's time: not before, passed from then, and on the days after")
    func dayTime() throws {
        let call = try timed("Call", 8 * 60 + 38)
        store.setTaskDay(categoryID: card.id, taskID: call, day: 5)  // Thursday
        #expect(!passed(call), "Wednesday")
        clock.now = at(5, 8, 37)
        #expect(!passed(call), "Thursday, a minute before")
        clock.now = at(5, 8, 39)
        #expect(passed(call), "Thursday, a minute after")
        clock.now = at(6, 9)
        #expect(passed(call), "Friday: its day has gone by")
    }

    @Test("A date in a later week hasn't passed")
    func laterDate() throws {
        let call = try timed("Call", 9 * 60)
        store.setTaskDate(categoryID: card.id, taskID: call, lastDay: DayKey(at(12, 12), in: clock.calendar))
        clock.now = at(8, 23)
        let here = store.weeks.flatMap(\.categories).flatMap(\.tasks).first { $0.title == "Call" }
        #expect(here.map { store.timeHasPassed(of: $0, inWeekStarting: week.startDay) } == false)
    }

    @Test("Never in a past week or a later one")
    func onlyThisWeek() throws {
        let movie = try timed("Movie", 21 * 60, mode: .repeating)
        let thisWeek = week.startDay
        clock.now = at(4, 22)
        let nextWeek = thisWeek.adding(days: 7)
        #expect(!store.timeHasPassed(of: task(movie), inWeekStarting: nextWeek), "next week's copy")
        clock.now = at(10, 22)  // next Tuesday night
        #expect(!store.timeHasPassed(of: task(movie), inWeekStarting: thisWeek), "last week's, view only")
    }
}
