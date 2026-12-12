//
//  MonthlyWeekdayPhraseTests.swift
//  TasquelTests
//
//  Every Month on its weekday, typed: Smart Add reads "first saturday of every month", "every
//  last friday" and "first week of the month" (`RelativeDate`), and the task gets the next such
//  date with its repeat. `docs/plans/2026-12-09-monthly-weekday-design.md`, Smart Add. Today is
//  Thursday Dec 10, 2026, weeks from Monday: Dec 10 is the 2nd Thursday, Dec 25 the last Friday,
//  and December's first Saturday (the 5th) has gone by.
//

import Testing
import Foundation
@testable import Tasquel

private let today = DayKey(year: 2026, month: 12, day: 10)
private func dec(_ day: Int) -> DayKey { DayKey(year: 2026, month: 12, day: day) }
private func jan(_ day: Int) -> DayKey { DayKey(year: 2027, month: 1, day: day) }

/// What Smart Add works out from the words with the rules alone, as `SmartAddDatePhraseTests`'
/// `smartAdd` (and the add row's `smartAdd`) does: typos first, then a date said from today,
/// else a written date, then the rules on the rest.
@MainActor
private func smartAdd(_ typed: String, today: DayKey = today, calendar: Calendar)
    async -> (parsed: ParsedTask, relative: RelativeDate?, typed: TypedDate?) {
    let text = AppleIntelligenceTaskParser.correctingTypos(typed)
    let relative = RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)
    let typedDate = relative == nil
        ? TypedDate.withRepeat(TypedDate.find(in: text, earliest: today, today: today, calendar: calendar), in: text, earliest: today, today: today)
        : nil
    let words = relative?.titleWithoutDate ?? typedDate?.titleWithoutDate ?? text
    let parsed = (try? await AppleIntelligenceTaskParser.parse(words) { ParsedTask(title: $0) })
        ?? TaskTextHints.refine(ParsedTask(title: words), from: words)
    return (parsed, relative, typedDate)
}

/// The task the whole add makes (`LogicPhone.smartAdd`, the add row's `smartAdd` and
/// `finishSmartAdd` with nothing picked, then `placeParsedTask`), and whether it stayed in this week.
@MainActor
private func added(_ typed: String, today: DayKey = today) throws -> (task: ChecklistTask, inThisWeek: Bool) {
    let phone = LogicPhone(clock: TestClock(today.year, today.month, today.day))
    phone.store.addCategory(name: "Inbox", symbol: "tray")
    let thisWeek = phone.week.startDay
    let placed = try #require(phone.smartAdd(typed, in: "Inbox"), "\(typed)")
    let task = try #require(phone.store.weeks.first { $0.startDay == placed.weekStart }?
        .categories.flatMap(\.tasks).first { $0.id == placed.id }, "\(typed)")
    return (task, placed.weekStart == thisWeek)
}

@MainActor
struct MonthlyWeekdayPhraseTests {
    let calendar = TestClock(2026, 12, 10).calendar

    // MARK: A weekday of the month

    @Test func firstSaturdayOfEveryMonth() async throws {
        let read = await smartAdd("cut hair first saturday of every month", calendar: calendar)
        let relative = try #require(read.relative)
        #expect(relative.day == jan(2), "December's first Saturday has gone by")
        #expect(relative.repeats == .monthlyWeekday)
        #expect(relative.repeatWeek == 1)
        #expect(relative.titleWithoutDate == "cut hair")
        let (task, inThisWeek) = try added("cut hair first saturday of every month")
        #expect(task.title == "cut hair Saturday", "its weekday stays in the name (2026-12-11)")
        #expect(task.taskType == .checkbox)
        #expect(task.mode == .carryOver, "a date said in the words: Carry Over unless a mode is picked or said")
        #expect(inThisWeek, "added where it was typed, carrying over until its date")
        #expect(task.expiresOn == jan(2))
        #expect(task.dateRepeat == .monthlyWeekday)
        #expect(task.dateRepeatWeek == 1)
        #expect(task.nextRepeatDate(after: jan(2)) == DayKey(year: 2027, month: 2, day: 6))
    }

    @Test func secondThursdayIsToday() async throws {
        let read = await smartAdd("book club 2nd thursday of the month", calendar: calendar)
        let relative = try #require(read.relative)
        #expect(relative.day == dec(10), "today is one: today's own")
        #expect(relative.repeats == .monthlyWeekday)
        #expect(relative.repeatWeek == 2)
        #expect(relative.titleWithoutDate == "book club")
        let (task, _) = try added("book club 2nd thursday of the month")
        #expect(task.title == "book club Thursday")
        #expect(task.expiresOn == dec(10))
        #expect(task.dateRepeat == .monthlyWeekday)
        #expect(task.dateRepeatWeek == 2)
        #expect(task.nextRepeatDate(after: dec(10)) == jan(14))
    }

    @Test func lastFridayOfEachMonth() async throws {
        let read = await smartAdd("team drinks last friday of each month", calendar: calendar)
        let relative = try #require(read.relative)
        #expect(relative.day == dec(25))
        #expect(relative.repeats == .monthlyWeekday)
        #expect(relative.repeatWeek == -1)
        #expect(relative.titleWithoutDate == "team drinks")
        let (task, _) = try added("team drinks last friday of each month")
        #expect(task.dateRepeat == .monthlyWeekday)
        #expect(task.dateRepeatWeek == -1)
        #expect(task.nextRepeatDate(after: dec(25)) == jan(29))
    }

    @Test func everyFirstSaturday() async throws {
        let read = await smartAdd("cut hair every first saturday", calendar: calendar)
        let relative = try #require(read.relative)
        #expect(relative.day == jan(2))
        #expect(relative.repeats == .monthlyWeekday, "only a month has a first Saturday")
        #expect(relative.repeatWeek == 1)
        #expect(relative.titleWithoutDate == "cut hair")
        let (task, _) = try added("cut hair every first saturday")
        #expect(task.dateRepeat == .monthlyWeekday)
        #expect(task.dateRepeatWeek == 1)
        #expect(task.expiresOn == jan(2))
    }

    @Test func everyLastFriday() async throws {
        let read = await smartAdd("pay crew every last friday", calendar: calendar)
        let relative = try #require(read.relative)
        #expect(relative.day == dec(25))
        #expect(relative.repeats == .monthlyWeekday)
        #expect(relative.repeatWeek == -1)
        #expect(relative.titleWithoutDate == "pay crew")
        let (task, _) = try added("pay crew every last friday")
        #expect(task.dateRepeat == .monthlyWeekday)
        #expect(task.dateRepeatWeek == -1)
    }

    @Test("Other ways of saying it: monthly, every month, monthly on the …, every … of the month, short names", arguments: [
        ("book club 2nd thursday monthly", dec(10), 2, "book club"),
        ("book club 2nd thursday every month", dec(10), 2, "book club"),
        ("book club monthly on the 2nd thursday", dec(10), 2, "book club"),
        ("book club every 2nd thursday of the month", dec(10), 2, "book club"),
        ("Book club on the second Thursday of each month", dec(10), 2, "Book club"),
        ("cut hair every 1st sat", jan(2), 1, "cut hair"),
        ("Farmers market 3rd saturday of every month", dec(19), 3, "Farmers market"),
        ("Rotate the tires every fourth sunday", dec(27), 4, "Rotate the tires"),
        ("Pay the sitter the last Saturday of the month", dec(26), -1, "Pay the sitter"),
        // An ordinal in the name isn't a second one a month.
        ("first aid class 2nd tuesday of the month", jan(12), 2, "first aid class"),
    ])
    func otherWays(text: String, date: DayKey, week: Int, title: String) {
        let found = RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)
        #expect(found?.day == date, "\(text)")
        #expect(found?.repeats == .monthlyWeekday, "\(text)")
        #expect(found?.repeatWeek == week, "\(text)")
        #expect(found?.titleWithoutDate == title, "\(text)")
    }

    // MARK: Every 2nd Friday, no month words: every two weeks, as before

    @Test(arguments: ["payroll every 2nd friday", "Payroll every second Friday"])
    func everySecondFridayStaysBiweekly(text: String) throws {
        let found = try #require(RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar), "\(text)")
        #expect(found.repeats == .everyTwoWeeks)
        #expect(found.repeatWeek == nil)
        #expect(found.day == dec(11))
        #expect(found.titleWithoutDate.lowercased() == "payroll")
    }

    @Test func billEverySecondFridayStaysBiweekly() throws {
        let found = try #require(RelativeDate.find(in: "pay rent every 2nd friday", today: today, firstWeekday: 2, calendar: calendar))
        #expect(found.repeats == .everyTwoWeeks)
        #expect(found.day == dec(11))
        let (task, _) = try added("pay rent every 2nd friday")
        #expect(task.dateRepeat == .everyTwoWeeks)
        #expect(task.dateRepeatWeek == nil)
    }

    // MARK: A week of the month: Every Month by date

    @Test func rentFirstWeek() async throws {
        let read = await smartAdd("pay rent first week of the month", calendar: calendar)
        let relative = try #require(read.relative)
        #expect(relative.day == jan(1), "a bill's first week is the 1st")
        #expect(relative.repeats == .monthly)
        #expect(relative.repeatWeek == nil)
        #expect(relative.titleWithoutDate == "pay rent")
        let (task, _) = try added("pay rent first week of the month")
        #expect(task.title.lowercased() == "pay rent")
        #expect(task.expiresOn == jan(1))
        #expect(task.dateRepeat == .monthly)
        #expect(task.dateRepeatDay == 1)
    }

    @Test func haircutFirstWeek() async throws {
        let read = await smartAdd("cut hair first week of the month", calendar: calendar)
        let relative = try #require(read.relative)
        #expect(relative.day == jan(7), "the end of the first week; December's has gone by")
        #expect(relative.repeats == .monthly)
        #expect(relative.titleWithoutDate == "cut hair")
        let (task, _) = try added("cut hair first week of the month")
        #expect(task.expiresOn == jan(7))
        #expect(task.dateRepeat == .monthly)
        #expect(task.dateRepeatDay == 7)
    }

    @Test func lastWeekIsTheMonthsEnd() async throws {
        let read = await smartAdd("review budget last week of the month", calendar: calendar)
        let relative = try #require(read.relative)
        #expect(relative.day == dec(31))
        #expect(relative.repeats == .monthly)
        #expect(relative.repeatDay == 31)
        #expect(relative.titleWithoutDate == "review budget")
        let (task, _) = try added("review budget last week of the month")
        #expect(task.dateRepeatDay == 31)

        // In November: the 30th, then Dec 31, not Dec 30.
        let november = DayKey(year: 2026, month: 11, day: 10)
        let inNovember = try #require(RelativeDate.find(in: "review budget last week of the month", today: november,
                                                        firstWeekday: 2, calendar: calendar))
        #expect(inNovember.day == DayKey(year: 2026, month: 11, day: 30))
        #expect(inNovember.repeatDay == 31)
        let (novemberTask, _) = try added("review budget last week of the month", today: november)
        #expect(novemberTask.expiresOn == DayKey(year: 2026, month: 11, day: 30))
        #expect(novemberTask.dateRepeatDay == 31)
        #expect(novemberTask.nextRepeatDate(after: DayKey(year: 2026, month: 11, day: 30)) == dec(31))
    }

    @Test func dayNamedWins() async throws {
        let read = await smartAdd("pay rent on the 5th first week of the month", calendar: calendar)
        let relative = try #require(read.relative)
        #expect(relative.day == jan(5))
        #expect(relative.repeats == .monthly)
        #expect(relative.titleWithoutDate == "pay rent")
        let (task, _) = try added("pay rent on the 5th first week of the month")
        #expect(task.title.lowercased() == "pay rent")
        #expect(task.expiresOn == jan(5))
        #expect(task.dateRepeat == .monthly)
        #expect(task.dateRepeatDay == 5)
    }

    @Test("Other weeks: the end of the week named, a bill's too; \"the first week monthly\"; \"in the\"", arguments: [
        ("water the plants second week of the month", dec(14), "water the plants"),
        ("deep clean third week of every month", dec(21), "deep clean"),
        ("call the bank fourth week of each month", dec(28), "call the bank"),
        ("pay rent second week of the month", dec(14), "pay rent"),
        ("pay rent the first week monthly", jan(1), "pay rent"),
        ("cut hair in the first week of the month", jan(7), "cut hair"),
    ])
    func otherWeeks(text: String, date: DayKey, title: String) {
        let found = RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)
        #expect(found?.day == date, "\(text)")
        #expect(found?.repeats == .monthly, "\(text)")
        #expect(found?.repeatWeek == nil, "\(text)")
        #expect(found?.titleWithoutDate == title, "\(text)")
    }

    // MARK: Not read

    // (Two a month with a name, "Recycling every first and third monday", are one repeat on both
    // places since 2026-12-11: `PhoneFeedbackTwoAMonthTests`. Words that are only a date have
    // none, as always.)
    @Test(arguments: [
        "Fruit of the Month box", "on the first thursday", "every first and third monday", "fifth friday of the month",
        "Call mom on the first thursday", "Game night fifth friday of the month",
        "every first friday and third friday of the month", "1st thursday and 3rd thursday monthly",
    ])
    func notRead(text: String) async throws {
        let read = await smartAdd(text, calendar: calendar)
        #expect(read.relative?.repeats != .monthlyWeekday, "\(text)")
        #expect(read.typed?.repeats != .monthlyWeekday, "\(text)")
        let (task, _) = try added(text)
        #expect(task.dateRepeat != .monthlyWeekday, "\(text)")
    }

    // MARK: Return, and amounts

    @Test(arguments: [
        "cut hair first saturday of every month", "pay rent first week of the month", "cut hair first week of the month",
        "pay crew every last friday", "book club 2nd thursday monthly",
    ])
    func returnReadsIt(text: String) {
        #expect(TaskTextHints.holdsDayOrDate(text, today: today, earliest: today, firstWeekday: 2, calendar: calendar), "\(text)")
    }

    @Test(arguments: ["book club 2nd thursday of the month", "team lunch 4th friday of the month", "pay crew every 4th friday"])
    func ordinalNeverAnAmount(text: String) async throws {
        let read = await smartAdd(text, calendar: calendar)
        #expect(read.relative?.repeats == .monthlyWeekday, "\(text)")
        #expect(read.parsed.type != .goal && read.parsed.goalTarget == nil, "\(text)")
        let whole = TaskTextHints.refine(ParsedTask(title: text), from: text)
        #expect(whole.type != .goal && whole.goalTarget == nil, "the rules on all the words: \(text)")
        let (task, _) = try added(text)
        #expect(task.taskType == .checkbox, "\(text)")
        #expect(task.goalTarget == nil, "\(text)")
    }
}
