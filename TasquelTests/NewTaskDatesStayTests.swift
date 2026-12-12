//
//  NewTaskDatesStayTests.swift
//  TasquelTests
//
//  The user's pick (a), 2026-12-09, after "Chocolate lolipops for Gus on Christmas from
//  Santa" went to Christmas week and was gone from this one: a new task's date is "by then".
//  "I want to do a thing by this time, and I want to set a reminder … in case I forget about
//  it, but I want it to stay on the list because it's something I may want to get done prior
//  to when the reminder … reminds me." It stays, carrying over until its date, unless the
//  task is One-Time by choice.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct NewTaskDatesStayTests {
    // A date found is set at once since 2026-12-10 (Set Date went).
    @Test("“on Christmas”, weeks off: the task stays here, carrying over until then")
    func offeredDateStays() throws {
        let p = LogicPhone(clock: TestClock(2099, 12, 2))
        let placed = p.smartAdd("Chocolate lolipops for Gus on Christmas from Santa", in: "Errands", model: { _ in
            ParsedTask(title: "Chocolate lollipops for Gus from Santa", mode: .oneTime)
        })
        let id = try #require(placed?.id)
        let task = try #require(p.tasks("Errands").first { $0.id == id }, "still in this week")
        #expect(task.mode == .carryOver)
        #expect(task.expiresOn == DayKey(year: 2099, month: 12, day: 25))
        #expect(p.store.addedElsewhere == nil, "nothing says it moved")
        p.checkAll("lollipops")
    }

    @Test("A written date weeks off: it stays too (“Exam 12/23”)")
    func writtenDateStays() throws {
        let p = LogicPhone(clock: TestClock(2099, 12, 2))
        let placed = p.smartAdd("Exam 12/23", in: "Study", model: { ParsedTask(title: $0, mode: .oneTime) })
        let id = try #require(placed?.id)
        let task = try #require(p.tasks("Study").first { $0.id == id }, "still in this week")
        #expect(task.mode == .carryOver)
        #expect(task.title == "Exam")
        #expect(task.expiresOn == DayKey(year: 2099, month: 12, day: 23))
    }

    @Test("A task that's One-Time by choice still goes to its date's week")
    func oneTimeStillMoves() throws {
        let p = LogicPhone(clock: TestClock(2099, 12, 2))
        let card = p.card("Errands").id
        let id = try #require(p.store.addTask(categoryID: card, title: "Party Dec 23", mode: .oneTime))
        p.store.offerDate(OfferedDate(day: DayKey(year: 2099, month: 12, day: 23), repeats: nil, title: "Party",
                                      typedTitle: "Party Dec 23", isDeadline: false, wordsSayMode: true), taskID: id)
        p.store.setOfferedDate(categoryID: card, taskID: id)
        #expect(p.tasks("Errands").first { $0.id == id } == nil, "gone to its date's week")
        let later = p.store.weeks.first { $0.startDay == p.store.weekOfDate(DayKey(year: 2099, month: 12, day: 23)) }
        #expect(later?.categories.first { $0.name == "Errands" }?.tasks.contains { $0.title == "Party" } == true)
    }
}
