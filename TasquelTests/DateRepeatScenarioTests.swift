//
//  DateRepeatScenarioTests.swift
//  TasquelTests
//
//  Every Month and Every Year as someone lives them: the store's clock walks through the
//  weeks, months and years, opening the app on the days a person would, and each test says
//  what they'd see. The user, 2026-11-22: a Christmas list set to repeat every year "should be
//  persistent through the expiration date, then disappear", and asked when it shows up next
//  year. The rule (`ChecklistStore.placeNextDates`): the repeat changes nothing about the date's
//  rules; once the date has gone by, the next one comes, carrying over from a month ahead of
//  its date (a week ahead, Every Month), or, one-time, in its date's week.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
private final class Scenario {
    let clock: TestClock
    private(set) var store: ChecklistStore
    let cardName: String
    private let directory: URL
    private let defaults: UserDefaults

    init(_ year: Int, _ month: Int, _ day: Int, sundayStart: Bool = false) {
        clock = TestClock(year, month, day)
        directory = FileManager.default.temporaryDirectory.appending(path: "DateRepeatScenarioTests-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defaults = UserDefaults(suiteName: "DateRepeatScenarioTests-\(UUID().uuidString)")!
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
        if sundayStart { store.setWeekStartsOnSunday(true) }
        cardName = store.selectedWeek!.categories[0].name
    }

    /// What 1.2 added to the saved files (1.1.1, 62bd333, had none of them): a task's or item's
    /// link and Keep Both, a date's repeat; the roll-up's week and Sort Checked Items in settings.
    static let newIn12: Set<String> = ["keepsDuplicate", "link", "dateRepeat", "dateRepeatDay", "checksChangedHere"]
    static let settingsNewIn12: Set<String> = ["lastRollUpWeek", "rollUpSince", "sortsCheckedItems"]

    /// Updated from 1.1.1: the files as that version wrote them (1.2's fields taken out), and
    /// the app launched again on them.
    func relaunchAsUpdatedFrom111() throws {
        func strip(_ value: Any, _ keys: Set<String>) -> Any {
            if let object = value as? [String: Any] {
                return object.filter { !keys.contains($0.key) }.mapValues { strip($0, keys) }
            }
            if let array = value as? [Any] { return array.map { strip($0, keys) } }
            return value
        }
        for (name, keys) in [("checklist.json", Self.newIn12), ("settings.json", Self.settingsNewIn12)] {
            let file = directory.appending(path: name)
            guard let data = try? Data(contentsOf: file) else { continue }
            let old = strip(try JSONSerialization.jsonObject(with: data), keys)
            try JSONSerialization.data(withJSONObject: old, options: [.prettyPrinted]).write(to: file)
        }
        let saved = try String(contentsOf: directory.appending(path: "checklist.json"), encoding: .utf8)
        #expect(!saved.contains("dateRepeat") && !saved.contains("keepsDuplicate"), "a 1.1.1 file")
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
        #expect(store.persistenceError == nil, "1.2 reads it")
    }

    /// Another week on the screen, the clock where it is (Go to Week).
    func look(_ year: Int, _ month: Int, _ day: Int) {
        store.navigateToDate(clock.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!)
    }

    var cardID: UUID { store.selectedWeek!.categories.first { $0.name == cardName }!.id }

    /// The app opened at noon that day (a new day, as at launch): this week on screen.
    func open(_ year: Int, _ month: Int, _ day: Int) {
        clock.now = clock.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
        store.navigateToDate(clock.now)
    }

    /// Opened every day from the day after today through that day.
    func openEveryDay(through year: Int, _ month: Int, _ day: Int, check: (DayKey) -> Void = { _ in }) {
        let last = DayKey(year: year, month: month, day: day)
        var today = store.currentDay
        while today < last {
            today = today.adding(days: 1)
            open(today.year, today.month, today.day)
            check(today)
        }
    }

    /// This week's tasks of that name in the card.
    func here(_ title: String) -> [ChecklistTask] {
        store.selectedWeek!.categories.first { $0.name == cardName }?.tasks.filter { $0.title == title } ?? []
    }

    /// Every saved week's tasks of that name, oldest week first.
    func everywhere(_ title: String) -> [(week: DayKey, task: ChecklistTask)] {
        store.weeks.sorted { $0.startDay < $1.startDay }.flatMap { week in
            week.categories.flatMap(\.tasks).filter { $0.title == title }.map { (week.startDay, $0) }
        }
    }

    /// The ones still to come: dated today or later.
    func upcoming(_ title: String) -> [(week: DayKey, task: ChecklistTask)] {
        everywhere(title).filter { ($0.task.expiresOn ?? .init(year: 1, month: 1, day: 1)) >= store.currentDay }
            .reduce(into: []) { found, item in
                // A task and its carried copies are one: by date.
                if !found.contains(where: { $0.task.expiresOn == item.task.expiresOn }) { found.append(item) }
            }
    }

    func week(of year: Int, _ month: Int, _ day: Int) -> DayKey { store.weekOfDate(DayKey(year: year, month: month, day: day)) }
}

private func day(_ year: Int, _ month: Int, _ day: Int) -> DayKey { DayKey(year: year, month: month, day: day) }

@MainActor
struct DateRepeatScenarioTests {

    // MARK: Every Year

    @Test("The Christmas list: there every week until Dec 25, then late until it's checked off, back a month before next Christmas with every item, unchecked")
    func christmasList() throws {
        let s = Scenario(2099, 11, 20)
        let list = try #require(s.store.addTask(categoryID: s.cardID, title: "Xmas Shopping", mode: .carryOver, type: .list))
        for item in ["Gift for Sam", "Wrapping paper", "Cards"] {
            _ = s.store.addSubtask(categoryID: s.cardID, taskID: list, title: item)
        }
        s.store.setTaskDate(categoryID: s.cardID, taskID: list, lastDay: day(2099, 12, 25), repeats: .yearly)
        #expect(s.here("Xmas Shopping").count == 1, "it stays where it was set (the user's bug: it went to Dec 25's week)")
        #expect(s.here("Xmas Shopping").first?.mode == .carryOver)

        // One item bought in the first week: it's left behind, the rest carries on.
        let wrapping = try #require(s.store.viewedTask(s.cardID, list)?.subtasks.first { $0.title == "Wrapping paper" })
        s.store.toggleSubtask(categoryID: s.cardID, taskID: list, subtaskID: wrapping.id)

        s.openEveryDay(through: 2099, 12, 25) { today in
            #expect(s.here("Xmas Shopping").count == 1, "there on \(today)")
            #expect(s.here("Xmas Shopping").first?.expiresOn == day(2099, 12, 25))
        }
        #expect(s.store.weekOverview(for: s.store.selectedWeek!).dates.contains { $0.task.title == "Xmas Shopping" },
                "in the drop-down's Dates in Christmas week")

        s.open(2099, 12, 26)
        #expect(s.here("Xmas Shopping").map(\.expiresOn) == [day(2099, 12, 25)], "here, late")
        #expect(s.here("Xmas Shopping").first?.dateRepeat == nil, "no longer repeating: the next one does")
        // A Carry Over task's date is a deadline (2026-12-08; the user took this case on: "a
        // Christmas gift list would also stay late after Christmas until you check it off").
        #expect(s.here("Xmas Shopping").first?.isOverdue(today: s.store.currentDay) == true)
        s.open(2099, 12, 28)
        let late = try #require(s.here("Xmas Shopping").first, "still here the week after, late, until it's checked off")
        #expect(late.expiresOn == day(2099, 12, 25))
        s.store.toggleTask(categoryID: s.cardID, taskID: late.id)
        let next = s.upcoming("Xmas Shopping")
        #expect(next.count == 1, "one next one for the list and all its weekly copies")
        let coming = try #require(next.first)
        #expect(coming.task.expiresOn == day(2100, 12, 25))
        #expect(coming.week == s.week(of: 2100, 11, 25), "a month before its date")
        #expect(coming.task.mode == .carryOver)
        #expect(coming.task.dateRepeat == .yearly)
        #expect(coming.task.isCompleted == false)
        #expect(coming.task.subtasks.map(\.title) == ["Gift for Sam", "Wrapping paper", "Cards"], "the whole list again")
        #expect(coming.task.subtasks.allSatisfy { !$0.isCompleted })

        // Through the year it isn't there, until the week a month before.
        for (m, d) in [(1, 4), (3, 15), (6, 30), (9, 1), (11, 14)] {
            s.open(2100, m, d)
            #expect(s.here("Xmas Shopping").isEmpty, "not on 2100-\(m)-\(d)")
        }
        s.open(2100, 11, 25)
        #expect(s.here("Xmas Shopping").count == 1, "back a month before")
        s.openEveryDay(through: 2100, 12, 25) { today in
            #expect(s.here("Xmas Shopping").count == 1, "there on \(today)")
        }
        s.open(2100, 12, 26)
        #expect(s.here("Xmas Shopping").map(\.expiresOn) == [day(2100, 12, 25)], "late, until it's checked off")
        #expect(s.upcoming("Xmas Shopping").map(\.week) == [s.week(of: 2101, 11, 25)], "and the year after")
    }

    @Test("Checked off early, it doesn't carry on, and still comes back next year")
    func checkedOffEarly() throws {
        let s = Scenario(2099, 3, 4)
        let renew = try #require(s.store.addTask(categoryID: s.cardID, title: "Renew registration", mode: .carryOver))
        s.store.setTaskDate(categoryID: s.cardID, taskID: renew, lastDay: day(2099, 3, 25), repeats: .yearly)
        s.store.toggleTask(categoryID: s.cardID, taskID: renew)
        s.open(2099, 3, 11)
        #expect(s.here("Renew registration").isEmpty, "done: it doesn't carry over")
        s.open(2099, 3, 26)
        let next = try #require(s.upcoming("Renew registration").first)
        #expect(next.task.expiresOn == day(2100, 3, 25))
        #expect(next.week == s.week(of: 2100, 2, 25))
        #expect(next.task.isCompleted == false)
    }

    @Test("Deleted along the way, or its repeat turned off on the latest copy, it doesn't come back")
    func deletedOrTurnedOff() throws {
        let s = Scenario(2099, 3, 4)
        let gone = try #require(s.store.addTask(categoryID: s.cardID, title: "Book the cabin", mode: .carryOver))
        s.store.setTaskDate(categoryID: s.cardID, taskID: gone, lastDay: day(2099, 4, 2), repeats: .yearly)
        let stop = try #require(s.store.addTask(categoryID: s.cardID, title: "Tax return", mode: .carryOver))
        s.store.setTaskDate(categoryID: s.cardID, taskID: stop, lastDay: day(2099, 4, 2), repeats: .yearly)
        s.open(2099, 3, 18)  // carried over twice
        let copy = try #require(s.here("Book the cabin").first)
        s.store.deleteTask(categoryID: s.cardID, taskID: copy.id)
        let taxes = try #require(s.here("Tax return").first)
        s.store.setTaskDate(categoryID: s.cardID, taskID: taxes.id, lastDay: day(2099, 4, 2), repeats: nil)
        s.open(2099, 4, 3)
        #expect(s.upcoming("Book the cabin").isEmpty, "deleted: the repeat ends")
        #expect(s.upcoming("Tax return").isEmpty, "turned off: no next one")
        #expect(!s.everywhere("Tax return").contains { $0.task.dateRepeat != nil }, "and no old copy repeats")
    }

    @Test("A one-time birthday is in its date's week each year")
    func oneTimeBirthday() throws {
        let s = Scenario(2099, 3, 4)
        var parsed = ParsedTask(title: "Mom's birthday", mode: .oneTime)
        parsed.lastDay = day(2099, 5, 14)
        parsed.dateRepeat = .yearly
        _ = s.store.placeParsedTask(parsed, categoryID: s.cardID)
        #expect(s.here("Mom's birthday").isEmpty, "in May's week, not this one")
        s.open(2099, 5, 14)
        #expect(s.here("Mom's birthday").count == 1)
        s.open(2099, 5, 15)
        let next = try #require(s.upcoming("Mom's birthday").first)
        #expect(next.week == s.week(of: 2100, 5, 14), "the week of its date")
        #expect(next.task.mode == .oneTime)
        s.open(2100, 5, 7)
        #expect(s.here("Mom's birthday").isEmpty, "not the week before")
    }

    @Test("Feb 29 is Feb 28 in other years, and Feb 29 again in a leap year")
    func leapDay() throws {
        let s = Scenario(2096, 2, 20)  // 2096 is a leap year
        let id = try #require(s.store.addTask(categoryID: s.cardID, title: "Leap day call", mode: .oneTime))
        s.store.setTaskDate(categoryID: s.cardID, taskID: id, lastDay: day(2096, 2, 29), repeats: .yearly)
        var dates: [DayKey] = []
        for year in 2096...2099 {
            s.open(year, 3, 1)  // the day after each one
            dates += s.upcoming("Leap day call").compactMap(\.task.expiresOn)
        }
        #expect(dates == [day(2097, 2, 28), day(2098, 2, 28), day(2099, 2, 28), day(2100, 2, 28)])
        s.open(2103, 3, 1)
        #expect(s.upcoming("Leap day call").map(\.task.expiresOn) == [day(2104, 2, 29)], "2104 is a leap year (2100 isn't)")
    }

    // MARK: Back to an earlier week

    @Test("A one-time goal dated Dec 18 goes to that week; there, its calendar goes back to today, and a date this week brings it back")
    func oneTimeDatedBackToThisWeek() throws {
        let s = Scenario(2026, 11, 23)   // a Monday
        let id = try #require(s.store.addTask(categoryID: s.cardID, title: "Jog", mode: .oneTime))
        s.store.setTaskDate(categoryID: s.cardID, taskID: id, lastDay: day(2026, 12, 18))
        #expect(s.here("Jog").isEmpty, "gone to the week of its date")
        s.look(2026, 12, 18)
        let there = try #require(s.here("Jog").first)
        #expect(s.store.earliestDate(for: there) == day(2026, 11, 23), "its calendar starts today, not at Dec 14")
        s.store.setTaskDate(categoryID: s.cardID, taskID: there.id, lastDay: day(2026, 11, 27))
        #expect(s.here("Jog").isEmpty, "gone from Dec 14's week")
        #expect(s.store.addedElsewhere?.weekStart == s.week(of: 2026, 11, 23), "the screen follows it back")
        s.look(2026, 11, 23)
        let back = try #require(s.here("Jog").first)
        #expect(back.expiresOn == day(2026, 11, 27))
        #expect(back.mode == .oneTime)
        #expect(s.everywhere("Jog").count == 1, "one of it")
    }

    @Test("A one-time goal dated Dec 18, made Repeat Every Week Until then: it stays this week and comes back each week, from zero, through Dec 18's week")
    func oneTimeGoalRepeatsUntilItsDate() throws {
        let s = Scenario(2026, 11, 23)
        let id = try #require(s.store.addTask(categoryID: s.cardID, title: "Jog", mode: .oneTime, type: .goal))
        s.store.setGoalTarget(categoryID: s.cardID, taskID: id, target: 180, kind: .time, unit: "")
        // What the calendar's Repeat Every Week Until does (`TaskRowCard.repeatWeeklyUntil`).
        s.store.updateTaskMode(categoryID: s.cardID, taskID: id, mode: .repeating)
        s.store.setTaskDate(categoryID: s.cardID, taskID: id, lastDay: day(2026, 12, 18))
        let here = try #require(s.here("Jog").first)
        #expect(here.mode == .repeating && here.expiresOn == day(2026, 12, 18), "still in this week, until then")
        s.store.updateGoalProgress(categoryID: s.cardID, taskID: id, progress: 60)
        var seen: [DayKey: (count: Int, progress: Double?)] = [:]
        s.openEveryDay(through: 2026, 12, 27) { _ in
            seen[s.store.selectedWeek!.startDay] = (s.here("Jog").count, s.here("Jog").first?.goalProgress)
        }
        #expect(seen[day(2026, 11, 30)]?.count == 1)
        #expect((seen[day(2026, 11, 30)]?.progress ?? 0) == 0, "from zero each week")
        #expect(seen[day(2026, 12, 14)]?.count == 1, "Dec 18's week")
        #expect(seen[day(2026, 12, 21)]?.count == 0, "not after it")
    }

    @Test("A carry-over task's calendar in a later week starts at that week: its date is how long it keeps coming")
    func carryOverCalendarStartsAtItsWeek() throws {
        let s = Scenario(2026, 11, 23)
        s.look(2026, 12, 18)
        let id = try #require(s.store.addTask(categoryID: s.cardID, title: "Paint the fence", mode: .carryOver))
        let task = try #require(s.here("Paint the fence").first { $0.id == id })
        #expect(s.store.earliestDate(for: task) == day(2026, 12, 14))
    }

    // MARK: Every 2 Weeks

    @Test("Bridge club every other Thursday, one-time: in its date's week every second week, not the weeks between")
    func everyOtherThursday() throws {
        let s = Scenario(2026, 12, 2)   // a Wednesday
        let id = try #require(s.store.addTask(categoryID: s.cardID, title: "Bridge club", mode: .oneTime))
        s.store.setTaskDate(categoryID: s.cardID, taskID: id, lastDay: day(2026, 12, 3), repeats: .everyTwoWeeks)
        var seen: [DayKey: Int] = [:]   // each week's count, as last seen in it
        s.openEveryDay(through: 2027, 1, 10) { _ in seen[s.store.selectedWeek!.startDay] = s.here("Bridge club").count }
        #expect(seen[day(2026, 12, 7)] == 0, "not the week between")
        #expect(seen[day(2026, 12, 14)] == 1, "Dec 17's week")
        #expect(seen[day(2026, 12, 21)] == 0)
        #expect(seen[day(2026, 12, 28)] == 1, "Dec 31's week")
        #expect(seen[day(2027, 1, 4)] == 0)
        #expect(s.upcoming("Bridge club").map(\.task.expiresOn) == [day(2027, 1, 14)])
    }

    @Test("Budget review every other Tuesday, carrying over, done on its day: until its date, then back a week before the next")
    func everyOtherTuesdayCarriesOver() throws {
        let s = Scenario(2026, 12, 2)
        let id = try #require(s.store.addTask(categoryID: s.cardID, title: "Budget review", mode: .carryOver))
        s.store.setTaskDate(categoryID: s.cardID, taskID: id, lastDay: day(2026, 12, 8), repeats: .everyTwoWeeks)
        #expect(s.here("Budget review").count == 1, "this week, until next Tuesday")
        var seen: [DayKey: Int] = [:]
        // Done on its day each time (left undone, it stays late beside the next one, as a bill
        // does: `DeadlinesStayTests.repeatingDateStaysLate`).
        s.openEveryDay(through: 2027, 1, 3) { today in
            for task in s.here("Budget review") where task.expiresOn == today && !task.isCompleted {
                s.store.toggleTask(categoryID: s.cardID, taskID: task.id)
            }
            seen[s.store.selectedWeek!.startDay] = s.here("Budget review").count
        }
        // Every week: the week between has the next one, "Next Tue" (the user, 2026-12-11; it was
        // without it until then).
        #expect(seen[day(2026, 12, 7)] == 1, "its date's week")
        #expect(seen[day(2026, 12, 14)] == 1, "the week between: Dec 22's, back a week before")
        #expect(seen[day(2026, 12, 21)] == 1, "Dec 22's week")
        #expect(seen[day(2026, 12, 28)] == 1, "Jan 5's, a week before")
    }

    @Test("Every 2 weeks is 14 days on, back a week before")
    func everyTwoWeeksSteps() {
        #expect(DateRepeat.everyTwoWeeks.next(after: day(2026, 12, 3), day: 3) == day(2026, 12, 17))
        #expect(DateRepeat.everyTwoWeeks.next(after: day(2026, 12, 3), day: 3, onOrAfter: day(2027, 1, 1)) == day(2027, 1, 14))
        #expect(DateRepeat.everyTwoWeeks.comesBack(before: day(2026, 12, 17)) == day(2026, 12, 10))
    }

    // MARK: Every Month

    @Test("Rent on the 1st: a week before each 1st until it, over the year's end")
    func monthlyRent() throws {
        let s = Scenario(2099, 3, 4)
        let rent = try #require(s.store.addTask(categoryID: s.cardID, title: "Rent", mode: .carryOver))
        s.store.setTaskDate(categoryID: s.cardID, taskID: rent, lastDay: day(2099, 4, 1), repeats: .monthly)
        s.openEveryDay(through: 2099, 4, 1) { today in
            #expect(s.here("Rent").count == 1, "there on \(today) until its first 1st")
        }
        // Paid on its day each month (unpaid, it would carry over: `unpaidRentCarries`).
        func pay() {
            if let due = s.here("Rent").first(where: { !$0.isCompleted }) { s.store.toggleTask(categoryID: s.cardID, taskID: due.id) }
        }
        pay()
        // Every month after: the week holding the 24th (a week before) until the 1st.
        var month = 4, year = 2099
        for _ in 0..<11 {
            let dueMonth = month == 12 ? 1 : month + 1
            let dueYear = month == 12 ? year + 1 : year
            s.open(year, month, 2)
            #expect(s.here("Rent").allSatisfy { $0.expiresOn! < s.store.currentDay },
                    "only the 1st's, ran out until its week ends (\(year)-\(month)-2)")
            let next = try #require(s.upcoming("Rent").first, "a next one after \(year)-\(month)-1")
            #expect(next.task.expiresOn == day(dueYear, dueMonth, 1))
            #expect(next.week == s.store.weekOfDate(day(dueYear, dueMonth, 1).adding(days: -7)), "a week ahead")
            s.open(year, month, 15)
            #expect(s.here("Rent").isEmpty, "not mid-month (\(year)-\(month)-15)")
            let lead = day(dueYear, dueMonth, 1).adding(days: -7)
            s.open(lead.year, lead.month, lead.day)
            #expect(s.here("Rent").count == 1, "back a week before \(dueYear)-\(dueMonth)-1")
            s.open(dueYear, dueMonth, 1)
            #expect(s.here("Rent").count == 1, "there on its day")
            pay()
            month = dueMonth; year = dueYear
        }
    }

    @Test("Rent not paid carries over, late, beside next month's (the conflicts study, 2026-11-25)")
    func unpaidRentCarries() throws {
        let s = Scenario(2099, 3, 4)
        let rent = try #require(s.store.addTask(categoryID: s.cardID, title: "Rent", mode: .carryOver))
        s.store.setTaskDate(categoryID: s.cardID, taskID: rent, lastDay: day(2099, 4, 1), repeats: .monthly)
        s.openEveryDay(through: 2099, 4, 19)  // (May's comes back the week of Apr 20)
        #expect(s.here("Rent").map(\.expiresOn) == [day(2099, 4, 1)], "April's, late, for weeks")
        #expect(s.here("Rent").first?.isOverdue(today: s.store.currentDay) == true)
        s.open(2099, 5, 1)
        #expect(Set(s.here("Rent").compactMap(\.expiresOn)) == [day(2099, 4, 1), day(2099, 5, 1)], "and May's")
    }

    @Test("The 31st: Apr 30, Feb 28, then the 31st again")
    func thirtyFirst() throws {
        let s = Scenario(2099, 1, 5)
        let id = try #require(s.store.addTask(categoryID: s.cardID, title: "Car payment", mode: .oneTime))
        s.store.setTaskDate(categoryID: s.cardID, taskID: id, lastDay: day(2099, 1, 31), repeats: .monthly)
        var dates: [DayKey] = []
        for (m, d) in [(2, 1), (3, 1), (4, 1), (5, 1), (6, 1)] {
            s.open(2099, m, d)
            dates += s.upcoming("Car payment").compactMap(\.task.expiresOn).filter { !dates.contains($0) }
        }
        #expect(dates == [day(2099, 2, 28), day(2099, 3, 31), day(2099, 4, 30), day(2099, 5, 31), day(2099, 6, 30)])
    }

    @Test("Away for months: the next one is the first date not gone by, here at once if its week ahead has come")
    func awayForMonths() throws {
        let s = Scenario(2099, 3, 4)
        let bill = try #require(s.store.addTask(categoryID: s.cardID, title: "Water bill", mode: .carryOver))
        s.store.setTaskDate(categoryID: s.cardID, taskID: bill, lastDay: day(2099, 3, 15), repeats: .monthly)
        s.open(2099, 6, 12)  // March, April, May and early June's dates gone by unseen
        #expect(s.upcoming("Water bill").map(\.task.expiresOn) == [day(2099, 6, 15)])
        // March's, unpaid, carried straight here, late (the conflicts study, 2026-11-25); the
        // months between skipped.
        #expect(Set(s.here("Water bill").compactMap(\.expiresOn)) == [day(2099, 3, 15), day(2099, 6, 15)],
                "its week ahead has come: it's here now")
        s.open(2099, 6, 16)
        #expect(Set(s.here("Water bill").compactMap(\.expiresOn)) == [day(2099, 3, 15), day(2099, 6, 15)], "both unpaid, late")
        #expect(s.here("Water bill").allSatisfy { $0.isPastDue == true })
        #expect(s.upcoming("Water bill").map(\.week) == [s.store.weekOfDate(day(2099, 7, 8))])
    }

    @Test("A Sunday week start: the week ahead is the Sunday-to-Saturday week holding the day")
    func sundayWeeks() throws {
        let s = Scenario(2099, 3, 4, sundayStart: true)
        let rent = try #require(s.store.addTask(categoryID: s.cardID, title: "Rent", mode: .carryOver))
        s.store.setTaskDate(categoryID: s.cardID, taskID: rent, lastDay: day(2099, 3, 10), repeats: .monthly)
        s.open(2099, 3, 11)
        let next = try #require(s.upcoming("Rent").first)
        #expect(s.store.calendar.component(.weekday, from: next.week.date(in: s.store.calendar)) == 1, "a Sunday")
        #expect(next.week == s.store.weekOfDate(day(2099, 4, 3)))
    }

    // MARK: Updating from 1.1.1

    @Test("A 1.1.1 Christmas list with a date, given Every Year after updating: there until Dec 25, then back a month before next Christmas with every item")
    func christmasListFrom111() throws {
        let title = "Xmas Shopping 🎄"
        let s = Scenario(2099, 11, 2)
        // In 1.1.1: a carry-over list dated Dec 25, so it carries over until then.
        let list = try #require(s.store.addTask(categoryID: s.cardID, title: title, mode: .carryOver, type: .list))
        for item in ["Gift for Sam", "Gift for Alex", "Wrapping paper", "Cards", "Tape"] {
            _ = s.store.addSubtask(categoryID: s.cardID, taskID: list, title: item)
        }
        s.store.setTaskDate(categoryID: s.cardID, taskID: list, lastDay: day(2099, 12, 25))
        s.open(2099, 11, 9)
        let week2 = try #require(s.here(title).first)
        let tape = try #require(week2.subtasks.first { $0.title == "Tape" })
        s.store.toggleSubtask(categoryID: s.cardID, taskID: week2.id, subtaskID: tape.id)
        s.open(2099, 11, 16)
        // Looking ahead: something added to Dec 7's week saves it, with the list's copy; in Dec
        // 14's week an item added to the list's copy there (that week's own copy now).
        s.look(2099, 12, 8)
        _ = s.store.addTask(categoryID: s.cardID, title: "Office party", mode: .oneTime)
        s.look(2099, 12, 15)
        let later = try #require(s.here(title).first)
        _ = s.store.addSubtask(categoryID: s.cardID, taskID: later.id, title: "Stocking stuffers")
        s.open(2099, 11, 20)

        try s.relaunchAsUpdatedFrom111()
        let current = try #require(s.here(title).first, "still here after the update")
        #expect(current.dateRepeat == nil)
        // The date calendar: Every Year, the date as it was.
        s.store.setTaskDate(categoryID: s.cardID, taskID: current.id, lastDay: day(2099, 12, 25), repeats: .yearly)
        #expect(s.here(title).first?.dateRepeat == .yearly, "it stays here, repeating")
        #expect(s.here(title).first?.mode == .carryOver)
        let ahead = s.everywhere(title).filter { $0.week > s.store.selectedWeek!.startDay }
        #expect(ahead.count == 2, "Dec 7's and Dec 14's copies")
        #expect(ahead.allSatisfy { $0.task.dateRepeat == .yearly }, "they repeat too, the one changed there as well")

        s.openEveryDay(through: 2099, 12, 25) { today in
            #expect(s.here(title).count == 1, "there on \(today)")
        }
        #expect(s.here(title).first?.subtasks.contains { $0.title == "Stocking stuffers" } == true)
        s.open(2099, 12, 26)
        let late = try #require(s.here(title).first)
        #expect(late.expiresOn == day(2099, 12, 25), "late, here until it's checked off (2026-12-08)")
        s.store.toggleTask(categoryID: s.cardID, taskID: late.id)
        s.open(2099, 12, 28)
        #expect(s.here(title).isEmpty, "checked off: not in the week after Christmas")
        let next = s.upcoming(title)
        #expect(next.count == 1, "one next one")
        let coming = try #require(next.first)
        #expect(coming.week == s.week(of: 2100, 11, 25), "a month before next Christmas")
        #expect(coming.task.expiresOn == day(2100, 12, 25))
        #expect(coming.task.mode == .carryOver)
        #expect(coming.task.subtasks.map(\.title) == ["Gift for Sam", "Gift for Alex", "Wrapping paper", "Cards", "Tape", "Stocking stuffers"],
                "every item it had this year, Tape bought in week two too")
        #expect(coming.task.subtasks.allSatisfy { !$0.isCompleted })
        #expect(!s.everywhere(title).contains { $0.task.expiresOn == day(2099, 12, 25) && $0.task.dateRepeat != nil },
                "this year's copies stay as history, not repeating")
        s.open(2100, 11, 25)
        #expect(s.here(title).count == 1, "back next November")
    }

    @Test("A 1.1.1 one-time task already in its date's week, given Every Year there: in its date's week next year")
    func oneTimeFrom111() throws {
        let s = Scenario(2099, 11, 2)
        let dinner = try #require(s.store.addTask(categoryID: s.cardID, title: "Anniversary dinner", mode: .oneTime))
        // 1.1.1 put a one-time task dated later into its date's week.
        s.store.setTaskDate(categoryID: s.cardID, taskID: dinner, lastDay: day(2099, 12, 12))
        #expect(s.here("Anniversary dinner").isEmpty)
        s.open(2099, 11, 20)
        try s.relaunchAsUpdatedFrom111()
        s.look(2099, 12, 12)
        let task = try #require(s.here("Anniversary dinner").first)
        s.store.setTaskDate(categoryID: s.cardID, taskID: task.id, lastDay: day(2099, 12, 12), repeats: .yearly)
        #expect(s.here("Anniversary dinner").first?.dateRepeat == .yearly, "it stays in its week")
        s.open(2099, 12, 13)
        let next = try #require(s.upcoming("Anniversary dinner").first)
        #expect(next.week == s.week(of: 2100, 12, 12))
        #expect(next.task.mode == .oneTime)
    }

    @Test("A 1.1.1 dated task given Every Month after updating, then turned off again: nothing comes back")
    func monthlyFrom111ThenOff() throws {
        let s = Scenario(2099, 11, 2)
        let card = try #require(s.store.addTask(categoryID: s.cardID, title: "Pay the card", mode: .carryOver))
        s.store.setTaskDate(categoryID: s.cardID, taskID: card, lastDay: day(2099, 11, 28))
        s.open(2099, 11, 10)
        try s.relaunchAsUpdatedFrom111()
        let current = try #require(s.here("Pay the card").first)
        s.store.setTaskDate(categoryID: s.cardID, taskID: current.id, lastDay: day(2099, 11, 28), repeats: .monthly)
        s.open(2099, 11, 17)
        let copy = try #require(s.here("Pay the card").first)
        #expect(copy.dateRepeat == .monthly, "its copy next week repeats too")
        s.store.setTaskDate(categoryID: s.cardID, taskID: copy.id, lastDay: day(2099, 11, 28), repeats: nil)
        s.open(2099, 11, 29)
        #expect(s.upcoming("Pay the card").isEmpty)
    }

    // MARK: Weeks saved far ahead

    @Test("A far-off saved week's copy of a task goes when the task is deleted this week")
    func staleCopyInAFarWeek() throws {
        let s = Scenario(2099, 3, 4)
        let list = try #require(s.store.addTask(categoryID: s.cardID, title: "Garden plan", mode: .carryOver, type: .list))
        _ = s.store.addSubtask(categoryID: s.cardID, taskID: list, title: "Seeds")
        // Weeks months ahead saved (something added there), each with the plan carried in.
        let far = s.clock.calendar.date(from: DateComponents(year: 2099, month: 9, day: 9, hour: 12))!
        s.store.navigateToDate(far)
        _ = s.store.addTask(categoryID: s.store.selectedWeek!.categories.first { $0.name == s.cardName }!.id, title: "Fall cleanup", mode: .oneTime)
        #expect(s.store.selectedWeek!.categories.flatMap(\.tasks).contains { $0.title == "Garden plan" }, "carried in when saved")
        s.open(2099, 3, 4)
        s.store.deleteTask(categoryID: s.cardID, taskID: list)
        s.store.navigateToDate(far)
        #expect(!s.store.selectedWeek!.categories.flatMap(\.tasks).contains { $0.title == "Garden plan" }, "it went with its source")
    }
}
