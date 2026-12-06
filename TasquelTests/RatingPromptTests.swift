//
//  RatingPromptTests.swift
//  TasquelTests
//
//  1.3 step 8, asking for ratings (the user, 2026-12-01): only Apple's prompt, at one moment,
//  the week after a week with 8+ tasks at least 75% done, from that week's second day ("don't
//  want to catch anyone with a case of the Mondays"), with the proposal's limits: 7+ days
//  something changed, 2+ past weeks with something done, once a version, not within 60 s of
//  an Undo, not on a version's first launch. The days are in 2099: Mon Mar 2 starts a week.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct RatingPromptTests {
    private let clock = TestClock(2099, 3, 2)  // Monday
    private let store: ChecklistStore

    init() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "RatingPromptTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent)!,
                               now: { clock.now }, calendar: { clock.calendar })
    }

    private var cardID: UUID { store.selectedWeek!.categories[0].id }
    private func go(_ day: Int, hour: Int = 12) {
        clock.now = clock.calendar.date(from: DateComponents(year: 2099, month: 3, day: day, hour: hour))!
        store.navigateToDate(clock.now)
    }
    private func asks(version: String = "1.3", firstLaunch: Bool = false) -> Bool {
        store.shouldAskForRating(version: version, isFirstLaunchOfVersion: firstLaunch)
    }

    /// A first week with one task done (days Mar 2–4), then a week of `tasks` One-Time tasks
    /// with `done` checked (days Mar 9–12): 7 days with changes, 2 past weeks with something
    /// done once Mar 16 comes.
    private func twoWeeks(tasks: Int = 8, done: Int = 6) throws {
        for day in 2...4 {
            go(day)
            let id = try #require(store.addTask(categoryID: cardID, title: "First week \(day)", mode: .oneTime))
            store.toggleTask(categoryID: cardID, taskID: id)
        }
        go(9)
        var ids: [UUID] = []
        for n in 0..<tasks { ids.append(try #require(store.addTask(categoryID: cardID, title: "Task \(n)", mode: .oneTime))) }
        for (n, id) in ids.prefix(done).enumerated() {
            go(9 + min(n, 3))
            store.toggleTask(categoryID: cardID, taskID: id)
        }
        #expect(store.ratingActiveDays == 7)
    }

    @Test("A strong week: not on the next week's Monday; from its Tuesday, yes")
    func secondDay() throws {
        try twoWeeks()
        go(16)
        #expect(!asks(), "Monday")
        go(17)
        #expect(asks(), "Tuesday")
        go(19)
        #expect(asks(), "a later day that week, if Tuesday had no open")
        go(24)
        #expect(!asks(), "the Tuesday after: last week wasn't a strong one")
    }

    @Test("With weeks from Sunday, the second day is Monday")
    func sundayWeeks() throws {
        store.setWeekStartsOnSunday(true)
        try twoWeeks()
        go(15)  // Sunday, the first day
        #expect(!asks())
        go(16)
        #expect(asks())
    }

    @Test("Seven tasks all done isn't enough; eight with six done is", arguments: [(7, 7, false), (8, 6, true), (8, 5, false)])
    func strongWeek(tasks: Int, done: Int, expected: Bool) throws {
        try twoWeeks(tasks: tasks, done: done)
        go(17)
        #expect(asks() == expected)
    }

    @Test("Once a version; not on a version's first launch")
    func oncePerVersion() throws {
        try twoWeeks()
        go(17)
        #expect(!asks(firstLaunch: true))
        #expect(asks())
        store.noteAskedForRating(version: "1.3")
        #expect(!asks())
        #expect(asks(version: "1.4"))
    }

    @Test("Not within 60 seconds of an Undo")
    func notRightAfterUndo() throws {
        try twoWeeks()
        go(17)
        let id = try #require(store.addTask(categoryID: cardID, title: "Oops", mode: .oneTime))
        store.deleteTask(categoryID: cardID, taskID: id)
        store.undoLastDelete()
        #expect(!asks())
        clock.now = clock.now.addingTimeInterval(61)
        #expect(asks())
    }

    @Test("Too few days with changes, or past weeks with something done: no")
    func tooEarly() throws {
        go(9)
        var ids: [UUID] = []
        for n in 0..<8 { ids.append(try #require(store.addTask(categoryID: cardID, title: "Task \(n)", mode: .oneTime))) }
        for id in ids { store.toggleTask(categoryID: cardID, taskID: id) }
        go(17)
        #expect(!asks(), "one day with changes, one past week")
    }
}
