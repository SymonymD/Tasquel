//
//  Fixes1209Tests.swift
//  TasquelTests
//
//  The user's notes from the phone, 2026-12-09.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct Fixes1209Tests {
    @Test("A monthly date's next one is circled in the Weeks calendar (the user: the haircut a month away wasn't)")
    func nextMonthlyDateIsMarked() throws {
        let p = LogicPhone(clock: TestClock(2099, 3, 4))  // a Wednesday
        let card = p.card("Errands").id
        let haircut = try #require(p.store.addTask(categoryID: card, title: "Haircut", mode: .carryOver))
        let saturday = DayKey(year: 2099, month: 3, day: 7)
        p.store.setTaskDate(categoryID: card, taskID: haircut, lastDay: saturday, repeats: .monthly)
        #expect(p.store.calendarDates(weekStartingOn: p.store.weekOfDate(saturday)).days.contains(saturday), "this one")
        let next = DayKey(year: 2099, month: 4, day: 7)
        #expect(p.store.calendarDates(weekStartingOn: p.store.weekOfDate(next)).days.contains(next), "next month's")
        let after = DayKey(year: 2099, month: 5, day: 7)
        #expect(p.store.calendarDates(weekStartingOn: p.store.weekOfDate(after)).days.contains(after), "and the one after")
    }
}
