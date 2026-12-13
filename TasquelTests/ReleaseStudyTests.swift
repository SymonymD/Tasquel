//
//  ReleaseStudyTests.swift
//  TasquelTests
//
//  The switcher study of 2026-11-26 on the 1.2 release candidate
//  (`reviews/switcher-study-2026-11-26-release/`): the Nov 14 panel again, over four weeks.
//  The user chose to fix its bugs 1–6 before submitting. Each test is one of them, as the
//  tester met it. The days are in 2099, so nothing here is near a real today.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
private final class Day {
    let clock: TestClock
    let store: ChecklistStore

    init(_ year: Int, _ month: Int, _ day: Int) {
        clock = TestClock(year, month, day)
        let directory = FileManager.default.temporaryDirectory.appending(path: "ReleaseStudyTests-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let defaults = UserDefaults(suiteName: "ReleaseStudyTests-\(UUID().uuidString)")!
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
    }

    /// The app opened at noon that day: this week on screen.
    func open(_ year: Int, _ month: Int, _ day: Int) {
        clock.now = clock.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
        store.navigateToDate(clock.now)
    }

    /// Another week on screen, the clock where it is.
    func look(_ year: Int, _ month: Int, _ day: Int) {
        store.navigateToDate(clock.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!)
    }

    var firstCard: Tasquel.Category { store.selectedWeek!.categories[0] }

    /// The viewed week's tasks of that name, in any card.
    func here(_ title: String) -> [ChecklistTask] {
        store.selectedWeek!.categories.flatMap(\.tasks).filter { $0.title == title }
    }
}

private func day(_ year: Int, _ month: Int, _ day: Int) -> DayKey { DayKey(year: year, month: month, day: day) }

/// Smart Add's rules on the words, the model having given them back as a one-time checkbox.
private func rules(_ text: String) -> ParsedTask {
    TaskTextHints.refine(TaskTextHints.dropInvented(ParsedTask(title: text), from: text), from: text)
}

@MainActor
struct ReleaseStudyTests {

    // MARK: 1. Last Week after a break

    @Test("After a break, Last Week covers every week since the app was last opened, not only the latest saved one (Sam)")
    func rollUpAfterABreak() throws {
        let d = Day(2099, 3, 4)  // a Wednesday, weeks from Monday
        #expect(d.store.takeRollUpForNewWeek() == nil, "the first week: nothing before it")
        let card = d.firstCard.id
        _ = try #require(d.store.addTask(categoryID: card, title: "Dentist", mode: .oneTime))
        let slips = try #require(d.store.addTask(categoryID: card, title: "Permission slips", mode: .carryOver))
        d.store.setTaskDate(categoryID: card, taskID: slips, lastDay: day(2099, 3, 6))
        // Paged ahead to plan: the week of Mar 9 is saved with Report cards in it.
        d.look(2099, 3, 11)
        _ = try #require(d.store.addTask(categoryID: d.firstCard.id, title: "Report cards", mode: .oneTime))
        #expect(d.store.weeks.contains { $0.startDay == day(2099, 3, 9) })

        // Back after the break, two weeks on.
        d.open(2099, 3, 25)
        let rollUp = try #require(d.store.takeRollUpForNewWeek())
        #expect(rollUp.weekStart == day(2099, 3, 2), "from the week last opened")
        #expect(rollUp.throughWeek == day(2099, 3, 9), "through the latest saved week before this one")
        // (A Carry Over task's date is a deadline since 2026-12-08: Permission slips carried on, late.)
        #expect(rollUp.leftBehind.map(\.task.title).sorted() == ["Dentist", "Report cards"],
                "the week last used too (it said \"Nothing left behind\")")
        #expect(rollUp.carriedOver.map(\.task.title).contains("Permission slips"))
        #expect(rollUp.leftBehind.first { $0.task.title == "Report cards" }?.weekStart == day(2099, 3, 9), "each says its week")
        #expect(d.store.weekRollUp() == rollUp, "the same from the drop-down later that week")

        // Bring takes it from its own week.
        let dentist = try #require(rollUp.leftBehind.first { $0.task.title == "Dentist" })
        let dentistWeek = try #require(dentist.weekStart)
        _ = try #require(d.store.bringIntoCurrentWeek(categoryID: dentist.categoryID, taskID: dentist.id,
                                                     fromWeekStarting: dentistWeek, mode: .carryOver))
        #expect(d.here("Dentist").count == 1)
        #expect(d.store.weekRollUp()?.leftBehind.contains { $0.task.title == "Dentist" } == false)

        // The next week, only the week before.
        d.open(2099, 3, 30)
        let next = try #require(d.store.takeRollUpForNewWeek())
        #expect(next.weekStart == day(2099, 3, 23) && next.throughWeek == day(2099, 3, 23))
    }

    @Test("Without a record of the last week opened (from 1.1, or never opened by itself), it's the latest saved week, as before")
    func rollUpWithoutARecord() throws {
        let d = Day(2099, 3, 4)
        _ = try #require(d.store.addTask(categoryID: d.firstCard.id, title: "Call the plumber", mode: .oneTime))
        d.open(2099, 3, 11)
        let rollUp = try #require(d.store.weekRollUp())
        #expect(rollUp.weekStart == day(2099, 3, 2) && rollUp.throughWeek == day(2099, 3, 2))
        #expect(rollUp.leftBehind.map(\.task.title) == ["Call the plumber"])
    }

    // MARK: 2. A late bill's own screens

    @Test("A late bill's options, date and VoiceOver say it's late and carries over until done, not that it ends (Riley, Marcus, Sam)")
    func lateBillWords() throws {
        let d = Day(2099, 3, 4)
        let card = d.firstCard.id
        let bill = try #require(d.store.addTask(categoryID: card, title: "Water bill", mode: .oneTime))
        d.store.setTaskDate(categoryID: card, taskID: bill, lastDay: day(2099, 3, 6), repeats: .monthly)
        d.open(2099, 3, 10)
        let late = try #require(d.here("Water bill").first { $0.expiresOn == day(2099, 3, 6) })
        #expect(late.isOverdue(today: d.store.currentDay))
        #expect(late.dateRepeat == nil, "its repeat went to April's")

        let options = TaskOptionsPicker(type: late.taskType, mode: late.mode, theme: .system, rc: .green,
                                        onSelectType: { _ in }, onSelectMode: { _ in },
                                        date: late.expiresOn, dateRepeat: late.dateRepeat,
                                        lateSince: late.expiresOn, onSelectDate: { _, _, _, _ in })
        #expect(options.hint == "Late since Fri, Mar 6 · carries over until it's done", "was \"Carries over until Fri, Mar 6\"")
        let calendar = Calendar.weekDates()
        #expect(ExpiryPicker.summary(picked: late.expiresOn, wholeWeek: false, repeats: nil, lateSince: late.expiresOn, calendar: calendar)
                == "Late since Fri, Mar 6 · carries over until it's done", "was \"Until Fri, Mar 6, then it's left behind\"")
        #expect(ExpiryPicker.summary(picked: day(2099, 3, 20), wholeWeek: false, repeats: nil, lateSince: late.expiresOn, calendar: calendar)
                == "On Fri, Mar 20, then it's left behind", "another date picked is what it says (\"Until\" until A3, the switcher study of 2026-12-12)")
        #expect(TaskRowCard.lateDescription(due: day(2099, 3, 6)) == "late, due Friday, March 6", "was \"ran out on…\"")
    }

    // MARK: 3. A ran-out task from a past week

    @Test("A ran-out task in a past week comes into this week without its date, from its mode button as from Bring (Sam)")
    func ranOutFromAPastWeek() throws {
        let d = Day(2099, 3, 4)
        let card = d.firstCard.id
        // One-Time: a Carry Over task's date is a deadline, carried here late (2026-12-08).
        let slips = try #require(d.store.addTask(categoryID: card, title: "Permission slips", mode: .oneTime))
        d.store.setTaskDate(categoryID: card, taskID: slips, lastDay: day(2099, 3, 6))
        let plants = try #require(d.store.addTask(categoryID: card, title: "Water plants", mode: .oneTime))
        d.store.setTaskDate(categoryID: card, taskID: plants, lastDay: day(2099, 3, 5))
        d.open(2099, 3, 11)

        let copy = try #require(d.store.bringIntoCurrentWeek(categoryID: card, taskID: slips, fromWeekStarting: day(2099, 3, 2), mode: .carryOver),
                                "it said \"Its date has gone by… so it stays in that week\"")
        let brought = try #require(d.here("Permission slips").first { $0.id == copy })
        #expect(brought.expiresOn == nil && brought.dayOfWeek == nil && brought.dateRepeat == nil, "without the date that ran out")
        #expect(brought.mode == .carryOver)
        #expect(d.store.stayedNote == nil)

        let repeating = try #require(d.store.bringIntoCurrentWeek(categoryID: card, taskID: plants, fromWeekStarting: day(2099, 3, 2), mode: .repeating))
        let back = try #require(d.here("Water plants").first { $0.id == repeating })
        #expect(back.expiresOn == nil && back.mode == .repeating)
    }

    // MARK: 4. A time after a day

    @Test("A time after a day: the day leaves the name, the time stays (Marcus, Sam, Jordan)", arguments: [
        ("Prep sprint demo Monday 10am", "Prep sprint demo 10am", 2),
        ("Staff meeting Friday 3:30pm", "Staff meeting 3:30pm", 6),
        ("Dentist Thursday 3 PM", "Dentist 3 PM", 5),
        ("Call mom on Sunday at 4", "Call mom at 4", 1),
        ("Leaf cleanup sat 8am", "Leaf cleanup 8am", 7),
    ])
    func timeAfterADay(text: String, title: String, weekday: Int) {
        let parsed = rules(text)
        #expect(parsed.title == title)
        #expect(parsed.day == weekday)
        #expect(parsed.mode == .oneTime, "a day says One-Time, as \"Call mom Sunday\" does")
    }

    @Test("A day that starts the name still keeps it; a day with no time still goes")
    func dayNamesStay() {
        #expect(rules("Friday team lunch").title == "Friday team lunch")
        #expect(rules("Friday team lunch at 12pm").title == "Friday team lunch at 12pm")
        #expect(rules("Call mom Sunday").title == "Call mom")
        #expect(rules("Move the meeting to Friday 3pm").title == "Move the meeting to Friday 3pm", "not after \"to\"")
    }

    // MARK: 5. A time isn't an amount

    @Test("\"Every day at 7 AM\" is once a day, not 7 a week (Dev)")
    func timeIsNotACount() {
        let meditate = rules("Meditate every day at 7 AM")
        #expect(meditate.type == .goal)
        #expect(meditate.goalPeriod == .day && meditate.goalTarget == 1 && meditate.goalDays == 7, "was a Week goal of 7")
        #expect(meditate.title == "Meditate at 7 AM")
        let stretch = rules("Stretch daily at 6:30am")
        #expect(stretch.goalPeriod == .day && stretch.goalTarget == 1)
        #expect(stretch.title == "Stretch at 6:30am", "\"daily\" goes before a time, as it does at the end")
        let pushups = rules("20 pushups a day at 7am")
        #expect(pushups.goalPeriod == .day && pushups.goalTarget == 20)
        #expect(rules("Log protein 150g every day").goalTarget == 150, "a number that isn't a time still blocks a count of 1")
        #expect(rules("Gym at 24 Hour Fitness every day").goalTarget != 24)
    }

    // MARK: 7. A repeating list's checks

    @Test("A repeating list comes back with its checks, into a week saved ahead too; checks changed there stay (Riley)")
    func repeatingListKeepsChecks() throws {
        let d = Day(2099, 3, 4)
        let card = d.firstCard.id
        let groceries = try #require(d.store.addTask(categoryID: card, title: "Groceries", mode: .repeating, type: .list))
        for item in ["Milk", "Eggs", "Bread"] { #expect(d.store.addSubtask(categoryID: card, taskID: groceries, title: item)) }
        // A week three on saved ahead: the packing list went there.
        d.look(2099, 3, 25)
        _ = try #require(d.store.addTask(categoryID: d.firstCard.id, title: "Packing list", mode: .oneTime))
        #expect(d.store.weeks.contains { $0.startDay == day(2099, 3, 23) })
        d.look(2099, 3, 4)
        func items(_ title: String = "Groceries") -> [String: Bool] {
            Dictionary(uniqueKeysWithValues: (d.here(title).first?.subtasks ?? []).map { ($0.title, $0.isCompleted) })
        }
        func check(_ name: String) {
            let list = d.here("Groceries")[0]
            let cardID = d.store.selectedWeek!.categories.first { $0.tasks.contains { $0.id == list.id } }!.id
            d.store.toggleSubtask(categoryID: cardID, taskID: list.id, subtaskID: list.subtasks.first { $0.title == name }!.id)
        }
        // Riley's standing list: everything she has is checked, what she needs unchecked.
        check("Milk"); check("Eggs"); check("Bread")
        d.open(2099, 3, 11)
        #expect(items() == ["Milk": true, "Eggs": true, "Bread": true], "a new week: as it was")
        check("Eggs")
        d.open(2099, 3, 18)
        #expect(items() == ["Milk": true, "Eggs": false, "Bread": true])
        d.open(2099, 3, 25)
        #expect(items() == ["Milk": true, "Eggs": false, "Bread": true], "the week saved ahead too (it came back as it was saved, unticked)")

        // Checks changed in a week ahead are that week's own.
        d.look(2099, 4, 1)
        check("Milk")  // unchecked there: milk needed that week
        d.look(2099, 3, 25)
        check("Eggs")  // bought this week
        d.open(2099, 4, 1)
        #expect(items() == ["Milk": false, "Eggs": false, "Bread": true], "its own checks, not this week's Eggs")
    }

    // MARK: 6. Closed cards: over, and a day off the plan

    @Test("A Day limit gone over says by how much on a closed card, in orange; a day off the plan says so (Dev)")
    func closedCardStates() {
        let calendar = TestClock(2099, 3, 4).calendar
        let wednesday = day(2099, 3, 4), thursday = day(2099, 3, 5)
        var screen = ChecklistTask(title: "Screen time", mode: .repeating, taskType: .goal)
        screen.goalTarget = 120
        screen.goalUnitKind = .time
        screen.goalPeriod = .day
        screen.goalDays = 7
        screen.goalLimit = true
        screen.logGoal(90, onWeekday: 4)
        #expect(screen.goalShownFraction(today: wednesday, calendar: calendar) == "1h 30m / 2h max today")
        #expect(!screen.goalShownIsOver(today: wednesday, calendar: calendar))
        screen.logGoal(60, onWeekday: 4)
        #expect(screen.goalShownFraction(today: wednesday, calendar: calendar) == "30m over today", "was \"2h 30m / 2h max today\", in grey")
        #expect(screen.goalShownIsOver(today: wednesday, calendar: calendar))

        var gym = ChecklistTask(title: "Gym", mode: .repeating, taskType: .goal)
        gym.goalTarget = 1
        gym.goalPeriod = .day
        gym.goalWeekdays = [2, 4, 6]
        gym.goalDays = 3
        #expect(gym.goalShownFraction(today: wednesday, calendar: calendar) == "0/1 today")
        #expect(gym.goalShownFraction(today: thursday, calendar: calendar) == "off today", "was \"0/1 today\" on a rest day")
        gym.logGoal(1, onWeekday: 5)
        #expect(gym.goalShownFraction(today: thursday, calendar: calendar) == "1/1 today", "a day off the plan still counts")

        var weekLimit = ChecklistTask(title: "Admin", mode: .repeating, taskType: .goal)
        weekLimit.goalTarget = 240
        weekLimit.goalUnitKind = .time
        weekLimit.goalLimit = true
        weekLimit.goalProgress = 300
        #expect(weekLimit.goalShownIsOver(today: wednesday, calendar: calendar), "a Week limit over is orange too")
    }
}
