//
//  WeeksCalendarTests.swift
//  TasquelTests
//
//  The Weeks calendar (1.3, the user's design, 2026-12-10;
//  docs/plans/2026-12-10-weeks-calendar-chips-design.md): only a task's date is circled
//  (purple), and a picked week lists the cards with tasks dated in it, one chip each.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct WeeksCalendarTests {
    private func dk(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }

    @Test("Only a task's date is marked: a task with a day of the week and no date isn't")
    func dayTasksAreLeftOut() throws {
        let p = LogicPhone()  // Wed 2099-03-04; the week runs Mon Mar 2 to Sun Mar 8
        let errands = p.cardID("Errands")
        let gym = try #require(p.store.addTask(categoryID: errands, title: "Gym", mode: .repeating))
        p.store.setTaskDay(categoryID: errands, taskID: gym, day: 6)  // Fridays
        let dates = p.store.calendarDates(weekStartingOn: dk(2099, 3, 2))
        #expect(dates.days.isEmpty, "Friday's gym has no circle")
        #expect(dates.cards.isEmpty, "and no chip")
    }

    @Test("A picked week's cards with dated tasks: one each, by soonest date then name, counting their tasks")
    func cardsInAWeek() throws {
        let p = LogicPhone()
        let errands = p.cardID("Errands"), work = p.cardID("Work"), study = p.cardID("Study")
        let fri = dk(2099, 3, 6), thu = dk(2099, 3, 5), sat = dk(2099, 3, 7)
        let a = try #require(p.store.addTask(categoryID: errands, title: "Pick up suit", mode: .oneTime))
        p.store.setTaskDate(categoryID: errands, taskID: a, lastDay: fri)
        let b = try #require(p.store.addTask(categoryID: errands, title: "Return books", mode: .oneTime))
        p.store.setTaskDate(categoryID: errands, taskID: b, lastDay: sat)
        let c = try #require(p.store.addTask(categoryID: work, title: "Review", mode: .oneTime))
        p.store.setTaskDate(categoryID: work, taskID: c, lastDay: thu)
        let d = try #require(p.store.addTask(categoryID: study, title: "Quiz", mode: .oneTime))
        p.store.setTaskDate(categoryID: study, taskID: d, lastDay: fri)

        let dates = p.store.calendarDates(weekStartingOn: dk(2099, 3, 2))
        #expect(dates.days == [thu, fri, sat])
        let chips = dates.cards(on: { _ in true })
        #expect(chips.map(\.name) == ["Work", "Errands", "Study"], "Thu, then Fri's two by name")
        #expect(chips.map(\.dates.count) == [1, 2, 1])
        #expect(chips.first(where: { $0.name == "Errands" })?.dates == [fri, sat])
    }

    @Test("A week across two months: each month's row has the cards dated on its own days")
    func splitWeek() throws {
        let p = LogicPhone()
        let errands = p.cardID("Errands"), work = p.cardID("Work")
        // Mon Mar 30 to Sun Apr 5, 2099.
        let tue = dk(2099, 3, 31), thu = dk(2099, 4, 2)
        let a = try #require(p.store.addTask(categoryID: errands, title: "Rent", mode: .oneTime))
        p.store.setTaskDate(categoryID: errands, taskID: a, lastDay: tue)
        let b = try #require(p.store.addTask(categoryID: work, title: "Report", mode: .oneTime))
        p.store.setTaskDate(categoryID: work, taskID: b, lastDay: thu)
        let c = try #require(p.store.addTask(categoryID: errands, title: "Bank", mode: .oneTime))
        p.store.setTaskDate(categoryID: errands, taskID: c, lastDay: thu)

        let dates = p.store.calendarDates(weekStartingOn: dk(2099, 3, 30))
        let march = dates.cards(on: { $0.month == 3 }), april = dates.cards(on: { $0.month == 4 })
        #expect(march.map(\.name) == ["Errands"])
        #expect(march.first?.dates == [tue], "only March's date")
        #expect(april.map(\.name) == ["Errands", "Work"], "both on Thursday: by name")
        #expect(april.first?.dates == [thu])
    }

    @Test("A date that repeats has chips ahead, for its next ones")
    func nextDatesAhead() throws {
        let p = LogicPhone()
        let errands = p.cardID("Errands")
        let haircut = try #require(p.store.addTask(categoryID: errands, title: "Haircut", mode: .carryOver))
        p.store.setTaskDate(categoryID: errands, taskID: haircut, lastDay: dk(2099, 3, 7), repeats: .monthly)
        let april = dk(2099, 4, 7)
        let dates = p.store.calendarDates(weekStartingOn: p.store.weekOfDate(april))
        #expect(dates.days == [april])
        #expect(dates.cards(on: { _ in true }).map(\.name) == ["Errands"])
    }

    @Test("A past week never saved has nothing")
    func pastWeekNeverSaved() {
        let p = LogicPhone()
        #expect(p.store.calendarDates(weekStartingOn: dk(2099, 2, 23)).days.isEmpty)
    }
}
