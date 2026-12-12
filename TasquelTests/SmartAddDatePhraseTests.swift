//
//  SmartAddDatePhraseTests.swift
//  TasquelTests
//
//  The dates study (reviews/switcher-study-2026-11-23-dates/): what four testers typed to put
//  tasks on days and dates, and what Smart Add's rules make of it. Today is the study's,
//  Wednesday Dec 2, 2026, weeks from Monday.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
private func makeIsolatedStore(clock: TestClock) -> ChecklistStore {
    let directory = FileManager.default.temporaryDirectory.appending(path: "SmartAddDatePhraseTests-\(UUID().uuidString)")
    try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let defaults = UserDefaults(suiteName: "SmartAddDatePhraseTests-\(UUID().uuidString)")!
    return ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
}

private let today = DayKey(year: 2026, month: 12, day: 2)
private func dec(_ day: Int) -> DayKey { DayKey(year: 2026, month: 12, day: day) }

/// What Smart Add works out from the words, as `AddTaskRowCard.smartAdd` and `finishSmartAdd`
/// do with the rules alone (the simulator's stand-in): typos first, then a date said from
/// today, else a written date (offered), then the rules on the rest, and a day said from today.
@MainActor
private func smartAdd(_ typed: String, today: DayKey = today, calendar: Calendar)
    async -> (parsed: ParsedTask, relative: RelativeDate?, typed: TypedDate?, nearDay: DayKey?) {
    let text = AppleIntelligenceTaskParser.correctingTypos(typed)
    let relative = RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)
    let typedDate = relative == nil
        ? TypedDate.withRepeat(TypedDate.find(in: text, earliest: today, today: today, calendar: calendar), in: text, earliest: today, today: today)
        : nil
    let words = relative?.titleWithoutDate ?? typedDate?.titleWithoutDate ?? text
    let parsed = (try? await AppleIntelligenceTaskParser.parse(words) { ParsedTask(title: $0) })
        ?? TaskTextHints.refine(ParsedTask(title: words), from: words)
    let near = parsed.mode == .repeating ? nil : TaskTextHints.relativeDate(text, today: today, calendar: calendar)
    return (parsed, relative, typedDate, near)
}

@MainActor
struct SmartAddDatePhraseTests {
    let calendar = TestClock(2026, 12, 2).calendar

    // MARK: Short day names (Luis, Dana, Ruth)

    @Test("A short day's name ending the words, or after by, due, until or for, is the task's day", arguments: [
        ("pay crew fri", 6), ("Call board chair Thu", 5), ("mow smith yd thurs", 5), ("order 40 bags mulch wed", 4),
        ("est 22 oak st fri", 6), ("Pick up dry cleaning sat", 7), ("leaf cleanup sat 8am", 7), ("call supplier mon am", 2),
        ("Prep agenda for mon mtg", 2), ("Hair cut appointment Friday at 2", 6),
    ])
    func shortDays(text: String, weekday: Int) {
        #expect(TaskTextHints.weekdayNamed(text.lowercased()) == weekday, "\(text)")
    }

    @Test("Not a day: other words, several days, every other week", arguments: [
        "Study for SAT", "Sit in the sun", "Office hours every Tue and Thu", "Gym Mon Wed Fri",
        "check irrigation every other mon", "Watch Pokemon",
    ])
    func notADay(text: String) {
        #expect(TaskTextHints.weekdayNamed(text.lowercased()) == nil, "\(text)")
    }

    @Test("The day's words leave the name, a part of the day with them; a time after them stays (the release study, 2026-11-26)", arguments: [
        ("Pick up dry cleaning sat", "Pick up dry cleaning"),
        ("pay crew fri", "Pay crew"),
        ("Take out the recycling every Monday night", "Take out the recycling"),
        ("Pick up reagents tomorrow morning", "Pick up reagents"),
        ("fix trailer light this wknd", "Fix trailer light"),
        ("Call Mom this weekend", "Call Mom"),
        ("Call my sister the day after tomorrow", "Call my sister"),
        ("Hair cut appointment Friday at 2", "Hair cut appointment at 2"),
        ("Payroll every 2nd Friday", "Payroll every 2nd Friday"),
    ])
    func names(text: String, title: String) {
        #expect(TaskTextHints.refine(ParsedTask(title: text), from: text).title == title, "\(text)")
    }

    @Test("Every Tue and Thu is a Day goal on 2 days, with no one day (it was Tuesday's, sent to next week)")
    func twoShortDays() {
        let parsed = TaskTextHints.refine(ParsedTask(title: "Office hours every Tue and Thu"), from: "Office hours every Tue and Thu")
        #expect(parsed.type == .goal && parsed.goalTarget == 1 && parsed.mode == .repeating)
        #expect(parsed.goalPeriod == .day && parsed.goalDays == 2, "once a day on 2 days (2026-11-23)")
        #expect(parsed.day == nil)
    }

    @Test("A day's name is never what's counted: \"lot 7 tues\" isn't a goal of 7 tues")
    func dayIsNotAUnit() {
        let parsed = TaskTextHints.refine(ParsedTask(title: "seed 5000 sqft lot 7 tues"), from: "seed 5000 sqft lot 7 tues")
        #expect(parsed.type == .checkbox)
        #expect(parsed.day == 3)
    }

    // MARK: Days from today

    @Test("Tomorrow, tmrw, the day after tomorrow, tonight, this weekend", arguments: [
        ("Buy stamps tomorrow", dec(3)), ("Call donor tmrw 3pm", dec(3)), ("Call my sister the day after tomorrow", dec(4)),
        ("Laundry tonight", dec(2)), ("Call Mom this weekend", dec(5)), ("fix trailer light this wknd", dec(5)),
    ])
    func nearDays(text: String, date: DayKey) {
        #expect(TaskTextHints.relativeDate(text, today: today, calendar: calendar) == date, "\(text)")
    }

    @Test("This weekend on a Sunday is today")
    func weekendOnSunday() {
        #expect(TaskTextHints.relativeDate("Call Mom this weekend", today: dec(6), calendar: calendar) == dec(6))
    }

    @Test("Tomorrow, typed while next week shows, goes into this week on tomorrow's day")
    func tomorrowFromNextWeek() throws {
        let clock = TestClock(2026, 12, 2)
        let store = makeIsolatedStore(clock: clock)
        let thisWeek = store.selectedWeek!.startDay
        let name = store.selectedWeek!.categories[0].name
        store.navigateToDate(clock.weeks(1, from: clock.now))
        let card = try #require(store.selectedWeek!.categories.first { $0.name == name })
        var parsed = ParsedTask(title: "Buy stamps")
        parsed.day = 5
        parsed.dayWeek = store.weekOfDate(dec(3))
        let placed = try #require(store.placeParsedTask(parsed, categoryID: card.id))
        #expect(placed.weekStart == thisWeek, "this week's Thursday, not next week's")
        let task = try #require(store.weeks.first { $0.startDay == thisWeek }?.categories.flatMap(\.tasks).first { $0.id == placed.id })
        #expect(task.dayOfWeek == 5)
    }

    // MARK: Deadlines

    @Test("Due, by or before a weekday is a deadline, the next such day from today, carrying over until then", arguments: [
        ("Grant report due Friday", dec(4), "Grant report"),
        ("Lab meeting slides due Thursday", dec(3), "Lab meeting slides"),
        ("Grade quizzes by Sunday night", dec(6), "Grade quizzes"),
        ("Call board chair by Thu", dec(3), "Call board chair"),
        ("Send the report due Wednesday", dec(2), "Send the report"),
        ("Renew passport by Monday", dec(7), "Renew passport"),
    ])
    func deadlineDays(text: String, date: DayKey, title: String) {
        let found = RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)
        #expect(found?.day == date, "\(text)")
        #expect(found?.titleWithoutDate == title)
        #expect(found?.isWholeWeek == false)
    }

    @Test("By end of next week: the date and every word of it out of the name")
    func endOfNextWeek() {
        let found = RelativeDate.find(in: "Order lab mice by end of next week", today: today, firstWeekday: 2, calendar: calendar)
        #expect(found?.titleWithoutDate == "Order lab mice")
        #expect(found?.day == dec(13) && found?.isWholeWeek == true)
        #expect(RelativeDate.find(in: "Order lab mice by the end of next week", today: today, firstWeekday: 2, calendar: calendar)?
            .titleWithoutDate == "Order lab mice")
    }

    @Test("\"Deadline\" makes a written date a deadline")
    func deadlineWord() throws {
        let found = try #require(TypedDate.find(in: "Conference deadline Jan 8", earliest: today, today: today, calendar: calendar))
        #expect(found.isDeadline(in: "Conference deadline Jan 8"))
        let plain = try #require(TypedDate.find(in: "Conference Jan 8", earliest: today, today: today, calendar: calendar))
        #expect(!plain.isDeadline(in: "Conference Jan 8"))
    }

    // MARK: A day of the month alone (all four testers)

    @Test("The 20th: its next date, offered", arguments: [
        ("Pay the electric bill by the 20th", dec(20), "Pay the electric bill", true),
        ("Doctor appointment on the 14th at 10:30", dec(14), "Doctor appointment at 10:30", false),
        ("Pay Amex on the 20th", dec(20), "Pay Amex", false),
        ("bid on park contract by the 15th", dec(15), "bid on park contract", true),
        ("Renew library books before the 10th", dec(10), "Renew library books", true),
        // A bill is due by its date (the conflicts study, 2026-11-25).
        ("Pay rent the 1st", DayKey(year: 2027, month: 1, day: 1), "Pay rent", true),
    ])
    func dayOfMonth(text: String, date: DayKey, title: String, isDeadline: Bool) throws {
        let found = try #require(TypedDate.find(in: text, earliest: today, today: today, calendar: calendar), "\(text)")
        #expect(found.day == date)
        #expect(found.titleWithoutDate == title)
        #expect(found.isDeadline(in: text) == isDeadline)
    }

    @Test("Not a day of the month: a numbered thing, or the 1st of every month (that's the monthly rule's)")
    func notDayOfMonth() throws {
        #expect(TypedDate.find(in: "Read the 3rd chapter", earliest: today, today: today, calendar: calendar) == nil)
        #expect(TypedDate.find(in: "Book the 5th grade field trip", earliest: today, today: today, calendar: calendar) == nil)
        let rent = try #require(TypedDate.withRepeat(nil, in: "Pay rent on the 1st of every month", earliest: today, today: today))
        #expect(rent.day == DayKey(year: 2027, month: 1, day: 1) && rent.repeats == .monthly)
    }

    /// The user, on the phone, 2026-11-28: a carry-over goal of 310.
    @Test("An address's number isn't an amount: \"Pay rent 310 copeland first of every month\" is a monthly bill")
    func addressNumberInABill() async throws {
        let rent = await smartAdd("Pay rent 310 copeland first of every month", calendar: calendar)
        #expect(rent.parsed.type == .checkbox)
        #expect(rent.parsed.goalTarget == nil)
        let date = try #require(rent.typed, "its date is read")
        #expect(date.day == DayKey(year: 2027, month: 1, day: 1) && date.repeats == .monthly)
        #expect(date.titleWithoutDate.lowercased() == "pay rent 310 copeland")
    }

    @Test("The 31st in a month without one is the next month that has it")
    func thirtyFirst() throws {
        let november = DayKey(year: 2026, month: 11, day: 5)
        let found = try #require(TypedDate.find(in: "Pay by the 31st", earliest: november, today: november, calendar: calendar))
        #expect(found.day == dec(31))
    }

    // MARK: Typos and shorthand

    @Test("A misspelled day is corrected first, and so read")
    func typoDays() async {
        // The corrections are UITextChecker's guesses, which come only once the spell checker
        // has loaded: on a simulator freshly cloned for parallel testing that can be after the
        // test starts, and it failed now and then (2026-11-25). It waits a little; with no
        // guesses still, the misses are a known issue, not a failure.
        var ready = AppleIntelligenceTaskParser.correctingTypos("wensday") != "wensday"
        for _ in 0..<30 where !ready {
            try? await Task.sleep(for: .milliseconds(100))
            ready = AppleIntelligenceTaskParser.correctingTypos("wensday") != "wensday"
        }
        await withKnownIssue("The simulator's spell checker hadn't loaded", isIntermittent: true) {
            let wednesday = await smartAdd("Call the plumber on wensday", calendar: calendar)
            #expect(wednesday.parsed.day == 4)
            #expect(wednesday.parsed.title.lowercased() == "call the plumber")
            let stamps = await smartAdd("Buy stamps tomorow", calendar: calendar)
            #expect(stamps.nearDay == dec(3))
            #expect(stamps.parsed.title == "Buy stamps")
        } when: {
            !ready
        }
    }

    @Test("Shorthand isn't \"corrected\"", arguments: ["seed 5000 sqft lot 7 tues", "call donor tmrw", "fix it this wknd", "mow smith yd thurs"])
    func shorthandKept(text: String) {
        #expect(AppleIntelligenceTaskParser.correctingTypos(text) == text)
    }

    // MARK: Every 2 weeks (all four testers)

    @Test("Every other Tuesday, every 2nd Friday, biweekly: the next one's date, repeating every 2 weeks", arguments: [
        ("Budget review every other Tuesday", dec(8), "Budget review"),
        ("Payroll every 2nd Friday", dec(4), "Payroll"),
        ("check irrigation every other mon", dec(7), "check irrigation"),
        ("Reading group every other Wednesday", dec(2), "Reading group"),
        ("Bridge club every second Thursday", dec(3), "Bridge club"),
        ("Yoga Tuesdays every other week", dec(8), "Yoga"),
        ("Mow the lawn every two weeks on Saturday", dec(5), "Mow the lawn"),
        // With no day named, 14 days on (the logic test of 2026-12-12).
        ("Team sync biweekly", dec(16), "Team sync"),
        ("Water the ferns fortnightly", dec(16), "Water the ferns"),
    ])
    func everyOther(text: String, date: DayKey, title: String) {
        let found = RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)
        #expect(found?.day == date, "\(text)")
        #expect(found?.titleWithoutDate == title)
        #expect(found?.repeats == .everyTwoWeeks)
    }

    // MARK: Every 30 days (the user, 2026-12-09: "cut hair every 30 days" was a plain Carry Over)

    /// Every 30 days and every 4 weeks start one period on, so the first isn't due the day it's
    /// typed and late the next (the user's pick 9a, the 1.3 logic test of 2026-12-10: Lena had
    /// three piano lessons by Dec 7); every 14 days every 2 weeks, 14 days on (the logic test of
    /// 2026-12-12: from today, Priya had two or three timesheets at once).
    @Test("Every 30 days, every 4 weeks: one period on, repeating every month; every 14 days every 2 weeks, 14 days on", arguments: [
        ("cut hair every 30 days", "cut hair", DateRepeat.monthly, 30),
        ("Change the furnace filter every 4 weeks", "Change the furnace filter", .monthly, 28),
        ("Flea meds every four weeks", "Flea meds", .monthly, 28),
        ("Water the orchid every 28 days", "Water the orchid", .monthly, 28),
        ("Check the smoke alarms every 31 days", "Check the smoke alarms", .monthly, 31),
        ("Haircut every thirty days", "Haircut", .monthly, 30),
        ("Clean the fish tank every 14 days", "Clean the fish tank", .everyTwoWeeks, 14),
    ])
    func everyFewDays(text: String, title: String, repeats: DateRepeat, days: Int) {
        let found = RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)
        #expect(found?.day == today.adding(days: days), "\(text)")
        #expect(found?.titleWithoutDate == title)
        #expect(found?.repeats == repeats)
    }

    // "Water the plants every 3 days" and "Vacuum every 10 days" repeat since 2026-12-10
    // (`.everyDays`, PhoneFeedbackEveryNTests).
    @Test("A count of days that isn't a schedule is left alone", arguments: [
        "Read 30 days in a row", "30 day challenge",
    ])
    func otherDaysLeftAlone(text: String) {
        #expect(RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)?.repeats == nil, "\(text)")
    }

    @Test("Monthly, every month, once a month, with no day: a month on, repeating every month (the user, 2026-12-09; a month on since 2026-12-10)", arguments: [
        ("cut hair monthly", "cut hair"),
        ("Water the plants every month", "Water the plants"),
        ("Call grandma once a month", "Call grandma"),
        ("Each month back up the laptop", "back up the laptop"),
    ])
    func monthlyFromToday(text: String, title: String) {
        let found = RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)
        #expect(found?.day == DateRepeat.monthly.next(after: today, day: today.day), "\(text)")
        #expect(found?.titleWithoutDate == title)
        #expect(found?.repeats == .monthly)
    }

    @Test("Monthly words left to the other rules: a day of the month, an amount, a name, a plan ended", arguments: [
        "Pay rent on the 1st of every month", "Water the ferns the fifteenth of each month", "Run 100 km every month",
        "Write the monthly report", "Cancel my monthly subscription", "Pick up the Fruit of the Month box",
    ])
    func monthlyLeftAlone(text: String) {
        #expect(RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)?.repeats != .monthly, "\(text)")
    }

    @Test("“cut hair every 30 days”, the whole way: Carry Over, dated 30 days on, every month, no goal of 30")
    func cutHairEndToEnd() throws {
        let p = LogicPhone(clock: TestClock(2099, 3, 4))
        let placed = p.smartAdd("cut hair every 30 days", in: "Errands", model: { _ in ParsedTask(title: "Cut hair", mode: .carryOver) })
        let task = try #require(p.tasks("Errands").first { $0.id == placed?.id })
        #expect(task.title.lowercased() == "cut hair")
        #expect(task.taskType == .checkbox)
        #expect(task.mode == .carryOver)
        #expect(task.expiresOn == p.store.currentDay.adding(days: 30))
        #expect(task.dateRepeat == .monthly)
        p.checkAll("cut hair")
        p.pass(days: 1)
        #expect(p.tasks("Errands").filter { $0.title.lowercased() == "cut hair" }.allSatisfy { $0.isPastDue != true && !$0.isLate(inWeekStarting: p.week.startDay, firstWeekday: p.store.firstWeekday, today: p.today) },
                "not late the day after")
        p.checkAll("cut hair, the day after")
    }

    // MARK: Return

    @Test("Return reads words with a day or a date in them", arguments: [
        ("pay crew fri", true), ("Dentist 12/9 at 2", true), ("Call donor tmrw", true), ("Board deck due next Fri", true),
        ("Pay Amex on the 20th", true), ("Renew insurance in 3 weeks", true), ("Christmas cards", true),
        ("Buy milk", false), ("Read chapter 3", false), ("Exam 3", false), ("Run 3x per week", false),
    ])
    func returnReads(text: String, holds: Bool) {
        #expect(TaskTextHints.holdsDayOrDate(text, today: today, earliest: today, firstWeekday: 2, calendar: calendar) == holds, "\(text)")
    }

    // MARK: The study's rows, end to end

    @Test("Ruth's, Dana's, Luis's and Mei's misses, now read")
    func studyRows() async {
        let quizzes = await smartAdd("Grade quizzes by Sunday night", calendar: calendar)
        #expect(quizzes.relative?.day == dec(6) && quizzes.parsed.title == "Grade quizzes")
        let chair = await smartAdd("Call board chair Thu", calendar: calendar)
        #expect(chair.parsed.day == 5 && chair.parsed.title == "Call board chair" && chair.parsed.mode == .oneTime)
        let bill = await smartAdd("Pay the electric bill by the 20th", calendar: calendar)
        #expect(bill.typed?.day == dec(20))
        let mom = await smartAdd("Call Mom this weekend", calendar: calendar)
        #expect(mom.nearDay == dec(5) && mom.parsed.title == "Call Mom")
        let sister = await smartAdd("Call my sister the day after tomorrow", calendar: calendar)
        #expect(sister.nearDay == dec(4) && sister.parsed.title == "Call my sister")
        let seed = await smartAdd("seed 5000 sqft lot 7 tues", calendar: calendar)
        #expect(seed.parsed.type == .checkbox && seed.parsed.title.contains("sqft"))
    }
}
