//
//  ReviewUpdateDataTests.swift
//  TasquelTests
//
//  The update review (2026-11-26): files exactly as 1.1.1 (62bd333) wrote them, made by
//  1.1.1's own store code (shots/datalevel/old/OldMain.swift), loaded by 1.2.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct ReviewUpdateDataTests {
    /// Tasks as 1.1.1 saved them (copied from its checklist.json: "Read" was set up in its goal
    /// editor with Days 5 and Step on Auto, which it showed as "Target ÷ 5 days = 60 a step").
    static let read111 = #"{"taskType": "goal", "goalDays": 5, "id": "750FE6DC-D1CD-41B3-87AE-2673975EE99B", "isUserEdited": false, "expiresWithWeek": false, "goalProgress": 180, "goalUnitKind": "custom", "goalUnit": "pages", "isCompleted": false, "title": "Read", "goalTarget": 300, "isListFolded": false, "hasOwnTitle": false, "mode": "carryOver", "subtasks": [], "isPinned": false}"#
    static let piano111 = #"{"taskType": "goal", "goalDays": 5, "id": "90EC4408-6438-477F-8DBA-0DCBA41BD0DC", "isUserEdited": false, "expiresWithWeek": false, "goalProgress": 0, "goalUnitKind": "time", "isCompleted": false, "title": "Practice piano", "goalTarget": 300, "isListFolded": false, "hasOwnTitle": false, "mode": "repeating", "subtasks": [], "isPinned": false}"#

    private func decode(_ json: String) throws -> ChecklistTask {
        try JSONDecoder().decode(ChecklistTask.self, from: Data(json.utf8))
    }

    @Test("A 1.1.1 goal with Days 5 and Step on Auto keeps the step 1.1.1 gave it (300 pages: 60, 5h: 1h)")
    func oldDaysFiveGoalKeepsItsAutoStep() throws {
        let read = try decode(Self.read111)
        #expect(read.goalPeriod == nil, "a Week goal")
        #expect(read.goalTarget == 300 && read.goalProgress == 180, "target and progress kept")
        #expect(read.goalStepOrAutomatic == 60, "+ adds 60 as in 1.1.1, not \(read.goalStepOrAutomatic)")
        let piano = try decode(Self.piano111)
        #expect(piano.goalStepOrAutomatic == 60, "+ adds 1h as in 1.1.1, not \(piano.goalStepOrAutomatic)m")
    }

    @Test("1.1.1's goals decode with nothing 1.2 added: no Day period, limit, link, repeat or late")
    func oldGoalsGainNothing() throws {
        for json in [Self.read111, Self.piano111] {
            let t = try decode(json)
            #expect(t.goalPeriod == nil && t.goalLimit == nil && t.goalWeekdays == nil && t.goalDayProgress == nil)
            #expect(t.link == nil && t.dateRepeat == nil && t.isPastDue == nil && t.offeredDate == nil && !t.keepsDuplicate)
        }
    }

    /// 1.1.1 showed a card's tasks with a day first, in the week's order of days (its
    /// `Category.orderedTasks`); 1.2 shows them in their saved order. An updated card shouldn't
    /// reshuffle: Home's "Trash out" (Thu) and "Water plants" (Sat) were at its top in 1.1.1.
    @Test("An updated card shows its tasks in the order 1.1.1 showed them")
    func oldCardKeepsItsShownOrder() throws {
        let clock = TestClock(2026, 11, 26)
        let dir = FileManager.default.temporaryDirectory.appending(path: "ReviewUpdateDataTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let defaults = UserDefaults(suiteName: "ReviewUpdateDataTests-\(UUID().uuidString)")!
        var store = ChecklistStore(directory: dir, defaults: defaults, now: { clock.now }, calendar: { clock.calendar }, appVersion: "1.1.1")
        let card = store.selectedWeek!.categories[0].id
        for title in ["Fix faucet", "Packing list", "Water plants", "Trash out"] {
            _ = store.addTask(categoryID: card, title: title, mode: .carryOver)
        }
        let tasks = store.selectedWeek!.categories[0].tasks
        store.setTaskDay(categoryID: card, taskID: tasks[2].id, day: 7)
        store.setTaskDay(categoryID: card, taskID: tasks[3].id, day: 5)
        // As 1.1.1 showed it: days first (Thu, Sat), then the rest.
        let shownIn111 = ["Trash out", "Water plants", "Fix faucet", "Packing list"]
        store = ChecklistStore(directory: dir, defaults: defaults, now: { clock.now }, calendar: { clock.calendar }, appVersion: "1.2")
        let shown = store.selectedWeek!.categories[0].orderedTasks(firstWeekday: store.firstWeekday).map(\.title)
        #expect(shown == shownIn111, "1.2 shows \(shown)")
    }
}
