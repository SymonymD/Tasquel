import Foundation
import Testing
@testable import Tasquel

/// Smart Add's rules on what the testers of the switcher study of 2026-12-12 typed
/// (`reviews/switcher-study-2026-12-12/`, bugs 2, 3 and 8), on their today, Wednesday Dec 16,
/// 2026. Each line goes the whole ✨ way with the rules alone (`LogicPhone.smartAdd`, the
/// simulator's stand-in), on the store's clock. A second run in 2100 shows the year comes from
/// that clock, not from Apple's date detector, which reads from the real now.
@MainActor
struct SwitcherStudyDec12ParserTests {
    nonisolated private static func d(_ y: Int, _ m: Int, _ day: Int) -> DayKey { DayKey(year: y, month: m, day: day) }

    /// The line added by ✨ on Dec 16 of `year`, with the model's answer if given.
    private func add(_ typed: String, year: Int = 2026, model: ((String) -> ParsedTask)? = nil) throws
        -> (phone: LogicPhone, task: ChecklistTask, placed: (id: UUID, weekStart: DayKey)?) {
        let phone = LogicPhone(clock: TestClock(year, 12, 16))
        let placed = phone.smartAdd(typed, in: "Errands", model: model)
        let task = try #require((phone.store.weeks.flatMap(\.categories) + phone.week.categories).flatMap(\.tasks).first { $0.id == placed?.id },
                                "“\(typed)” added nothing")
        return (phone, task, placed)
    }

    private func describe(_ t: ChecklistTask) -> String {
        "“\(t.title)” \(t.expiresOn?.description ?? "no date") \(t.dateRepeat.map { "\($0)" } ?? "no repeat") \(t.dateRepeatWeek.map(String.init) ?? "-") \(t.mode)"
    }

    // MARK: - Bug 3: a written date beside a repeat

    @Test("Bug 3: after “last …” the date is when it was last done: the repeat's first date from today on, at least one on; the words leave the name", arguments: [
        ("Refill prescription every 30 days, last refill December 4", "Refill prescription", d(2027, 1, 4), DateRepeat.monthly, Int?.none),
        ("Change furnace filter every 90 days last done Nov 1", "Change furnace filter", d(2027, 1, 30), .everyDays, 90),
        ("Change furnace filter every 90 days, last changed Nov 1", "Change furnace filter", d(2027, 1, 30), .everyDays, 90),
        ("Refill every 30 days, last refill was Dec 4", "Refill", d(2027, 1, 4), .monthly, nil),
        ("Refill prescription every 30 days last refilled Dec 4", "Refill prescription", d(2027, 1, 4), .monthly, nil),
        ("Haircut every 6 weeks, last cut Nov 20", "Haircut", d(2027, 1, 1), .everyDays, 42),
        ("Water softener salt every 6 weeks, last one Nov 20", "Water softener salt", d(2027, 1, 1), .everyDays, 42),
        ("Dentist every 6 months last visit July 1", "Dentist", d(2027, 1, 1), .everyMonths, 6),
        ("Change filter every 3 months last done 11/1/2026", "Change filter", d(2027, 2, 1), .everyMonths, 3),
        // Every Month and Every Year by their own words (`TypedDate.withRepeat`), "last" on today.
        ("Netflix every month, last paid Dec 1", "Netflix", d(2027, 1, 1), .monthly, nil),
        ("Smoke alarm batteries every year, last changed Dec 16", "Smoke alarm batteries", d(2027, 12, 16), .yearly, nil),
    ])
    func lastDone(typed: String, title: String, date: DayKey, repeats: DateRepeat, number: Int?) throws {
        let (phone, task, _) = try add(typed)
        #expect(task.title == title, "\(typed): \(describe(task))")
        #expect(task.expiresOn == date, "\(typed): \(describe(task))")
        #expect(task.dateRepeat == repeats && task.dateRepeatWeek == number, "\(typed): \(describe(task))")
        #expect(task.mode == .carryOver, "\(typed): \(describe(task))")
        phone.check(typed)
    }

    @Test("Bug 3: a date gone by, with no “last”, steps on by the repeat to its first date from today on", arguments: [
        // Tuesday Dec 1, then every 2 weeks: Dec 15, Dec 29 (not the next Tuesday, Dec 22: the other week).
        ("Recycling every other Tuesday from Dec 1", "Recycling", d(2026, 12, 29), DateRepeat.everyTwoWeeks, Int?.none),
        ("Water plants every 3 days starting Dec 1", "Water plants", d(2026, 12, 16), .everyDays, 3),
        ("Phone bill every 30 days, Dec 4", "Phone bill", d(2027, 1, 4), .monthly, nil),
    ])
    func goneBy(typed: String, title: String, date: DayKey, repeats: DateRepeat, number: Int?) throws {
        let (phone, task, _) = try add(typed)
        #expect(task.title == title && task.expiresOn == date && task.dateRepeat == repeats && task.dateRepeatWeek == number,
                "\(typed): \(describe(task))")
        // ("from" and "starting" leave the name, so not `checkKept`.)
        phone.check(typed)
    }

    @Test("Bug 3: a date to come, after “next”, “next one”, “starting” or none, is the first; the words leave the name", arguments: [
        ("Quarterly estimated taxes every 3 months, next January 15", "Quarterly estimated taxes", d(2027, 1, 15), DateRepeat.everyMonths, Optional(3)),
        ("Car insurance every 6 months, next February 10", "Car insurance", d(2027, 2, 10), .everyMonths, 6),
        ("Phone bill every 30 days, next December 27", "Phone bill", d(2026, 12, 27), .monthly, nil),
        ("Pay estimated taxes every 3 months, next one due Jan 15", "Pay estimated taxes", d(2027, 1, 15), .everyMonths, 3),
        ("Review OKRs every 3 months starting Jan 5", "Review OKRs", d(2027, 1, 5), .everyMonths, 3),
        ("Change furnace filter every 90 days starting Jan 30", "Change furnace filter", d(2027, 1, 30), .everyDays, 90),
        ("Shift every 3 days starting Thu Dec 17 7am", "Shift", d(2026, 12, 17), .everyDays, 3),
        ("Pack gear bag every 3 days from Dec 16 at 8pm", "Pack gear bag", d(2026, 12, 16), .everyDays, 3),
        // Nearer ahead than behind: the Jan 20 to come, not Jan 20 this year stepped on.
        ("clean the filter jan 20 every 40 days", "clean the filter", d(2027, 1, 20), .everyDays, 40),
        ("Mom's birthday, next March 14", "Mom's birthday", d(2027, 3, 14), .yearly, nil),
    ])
    func dateToCome(typed: String, title: String, date: DayKey, repeats: DateRepeat, number: Int?) throws {
        let (phone, task, _) = try add(typed)
        #expect(task.title == title, "\(typed): \(describe(task))")
        #expect(task.expiresOn == date && task.dateRepeat == repeats && task.dateRepeatWeek == number, "\(typed): \(describe(task))")
        phone.check(typed)
    }

    @Test("Bug 3: Rosa's orthodontist: “next one Tuesday January 5 at 3:30 PM” is Jan 5 at 3:30 PM, named “Mateo orthodontist”")
    func orthodontist() throws {
        var modelRead: [String] = []
        let (_, task, _) = try add("Mateo orthodontist every 6 weeks, next one Tuesday January 5 at 3:30 PM", model: { words in
            modelRead.append(words)
            return ParsedTask(title: words)
        })
        #expect(task.title == "Mateo orthodontist", "\(describe(task))")
        #expect(task.expiresOn == Self.d(2027, 1, 5) && task.dateRepeat == .everyDays && task.dateRepeatWeek == 42)
        #expect(task.timeOfDay == 15 * 60 + 30)
        #expect(modelRead.allSatisfy { !$0.contains("next") && !$0.contains(",") }, "the model reads only the name: \(modelRead)")
    }

    @Test("Bug 3 (JO12): “starting” beside a weekday's repeat is its first such day from that date on, out of the name", arguments: [
        ("Recycling every other Tuesday starting December 22", "Recycling", d(2026, 12, 22)),
        ("Kids allowance every 2 weeks on Friday starting December 18", "Kids allowance", d(2026, 12, 18)),
        // Dec 23 is a Wednesday: the first Tuesday from then on.
        ("Recycling every other Tuesday starting December 23", "Recycling", d(2026, 12, 29)),
    ])
    func startingBesideAWeekday(typed: String, title: String, date: DayKey) throws {
        let (phone, task, _) = try add(typed)
        #expect(task.title == title && task.expiresOn == date && task.dateRepeat == .everyTwoWeeks, "\(typed): \(describe(task))")
        phone.check(typed)
    }

    @Test("Bug 3: “starting Jan 7” beside two a month is its first place from then on, the weekday staying in the name (`named`)")
    func startingBesideTwoAMonth() throws {
        let (_, task, _) = try add("Team retro every 2nd and 4th Thursday starting Jan 7")
        #expect(task.title == "Team retro Thursday", "\(describe(task))")
        // Jan 7, 2027 is a Thursday, but the 1st: the 2nd Thursday is Jan 14.
        #expect(task.expiresOn == Self.d(2027, 1, 14) && task.dateRepeat == .monthlyWeekday && task.dateRepeatWeek == 24, "\(describe(task))")
    }

    @Test("Bug 3: on the store's clock, not the real now: the same lines in 2100", arguments: [
        ("Refill prescription every 30 days, last refill December 4", DayKey(year: 2101, month: 1, day: 4)),
        ("Change furnace filter every 90 days last done Nov 1", DayKey(year: 2101, month: 1, day: 30)),
        ("Quarterly estimated taxes every 3 months, next January 15", DayKey(year: 2101, month: 1, day: 15)),
    ])
    func storeClock(typed: String, date: DayKey) throws {
        let (_, task, _) = try add(typed, year: 2100)
        #expect(task.expiresOn == date, "\(typed): \(describe(task))")
    }

    @Test("Bug 3: “last” as part of the name stays: after “the”, “my”…, or “last week”")
    func lastInTheName() throws {
        let (_, bill, _) = try add("Pay the last bill Dec 4 every 30 days")
        #expect(bill.title == "Pay the last bill" && bill.expiresOn == Self.d(2027, 1, 4), "\(describe(bill))")
        let found = RelativeDate.find(in: "Read my last chapter Dec 4 every 2 weeks", today: Self.d(2026, 12, 16), firstWeekday: 2,
                                      calendar: TestClock(2026, 12, 16).calendar)
        #expect(found?.titleWithoutDate == "Read my last chapter", "\(String(describing: found?.titleWithoutDate))")
    }

    @Test("Bug 3: a comma after the repeat goes with the word before it")
    func commaAfterTheRepeat() throws {
        let (_, task, _) = try add("Refill prescription every 30 days, take with food")
        #expect(task.title == "Refill prescription, take with food", "\(describe(task))")
    }

    // MARK: - Bug 8: every 2 weeks and a weekday without "on"

    @Test("Bug 8: “every 2 weeks Friday” and its kin are the next Friday, Dec 18, Every 2 Weeks, Friday out of the name, in the mode “every other Friday” gets", arguments: [
        ("Expense report every 2 weeks Friday", "Expense report"),
        ("Expense report every 2 weeks on Fridays", "Expense report"),
        ("Expense report every 2 weeks, Friday", "Expense report"),
        ("Expense report biweekly Friday", "Expense report"),
        ("Expense report every other Friday", "Expense report"),
        ("Payroll every 2 weeks fri", "Payroll"),
    ])
    func everyTwoWeeksFriday(typed: String, title: String) throws {
        let (phone, task, placed) = try add(typed)
        let (_, other, _) = try add("Expense report every other Friday")
        #expect(task.title == title, "\(typed): \(describe(task))")
        #expect(task.expiresOn == Self.d(2026, 12, 18) && task.dateRepeat == .everyTwoWeeks, "\(typed): \(describe(task))")
        #expect(task.mode == other.mode && task.mode == .carryOver, "\(typed): \(task.mode), not One-Time")
        #expect(placed?.weekStart == phone.week.startDay, "in this week")
        phone.checkKept(typed: typed, placed, typed)
    }

    @Test("Bug 8: a weekday without “on” after every 3 weeks too; “sun” and “sat” need “on”")
    func weekdayWithoutOn() {
        let today = Self.d(2026, 12, 16)
        let calendar = TestClock(2026, 12, 16).calendar
        let mow = RelativeDate.find(in: "Mow every 3 weeks Mondays", today: today, firstWeekday: 2, calendar: calendar)
        #expect(mow?.day == Self.d(2026, 12, 21) && mow?.titleWithoutDate == "Mow" && mow?.repeatWeek == 21, "\(String(describing: mow))")
        let sat = RelativeDate.find(in: "Study every 2 weeks SAT prep", today: today, firstWeekday: 2, calendar: calendar)
        #expect(sat?.day == today.adding(days: 14) && sat?.titleWithoutDate == "Study SAT prep", "\(String(describing: sat))")
        let onSat = RelativeDate.find(in: "Mow every 2 weeks on sat", today: today, firstWeekday: 2, calendar: calendar)
        #expect(onSat?.day == Self.d(2026, 12, 19) && onSat?.titleWithoutDate == "Mow", "\(String(describing: onSat))")
        // Months have no weekday: "on Monday" goes as before; a bare one stays in the words.
        let okrs = RelativeDate.find(in: "Review OKRs every 3 months on Monday", today: today, firstWeekday: 2, calendar: calendar)
        #expect(okrs?.titleWithoutDate == "Review OKRs" && okrs?.repeats == .everyMonths, "\(String(describing: okrs))")
    }

    // MARK: - Bug 2: words left in names

    /// The weekday of a month's place is the user's rule, 2026-12-11 (`RelativeDate.named`,
    /// `PhoneFeedbackWeekdayNameTests`): it's added once after the name is read, and the model
    /// never sees it. The study's testers read it as a leftover; the rule stands until the user
    /// says otherwise.
    @Test("Bug 2: a month's weekday is in the name once, by the user's rule, and the model reads the name without it", arguments: [
        ("Team retro every 2nd and 4th Thursday", "Team retro Thursday", "Team retro"),
        ("Kids go to Dad's 2nd and 4th Friday of every month at 6 PM", "Kids go to Dad's Friday", "Kids go to Dad's at 6 PM"),
        ("Send invoices on the 2nd and 4th Monday of every month", "Send invoices Monday", "Send invoices"),
        ("Union meeting first Tuesday of every month 7pm", "Union meeting Tuesday", "Union meeting 7pm"),
    ])
    func monthWeekdayName(typed: String, title: String, modelReads: String) throws {
        var read: [String] = []
        let (_, task, _) = try add(typed, model: { words in read.append(words); return ParsedTask(title: words) })
        #expect(task.title == title, "\(typed): \(describe(task))")
        #expect(read == [modelReads], "\(typed): \(read)")
    }

    @Test("Bug 2 (LI1): two times of day are no time; the name keeps them as typed, and “every day” is still a days task")
    func twoTimes() throws {
        let (phone, pills, placed) = try add("Pills 8 AM and 8 PM every day")
        #expect(pills.title == "Pills 8 AM and 8 PM", "\(describe(pills))")
        #expect(pills.timeOfDay == nil)
        #expect(pills.taskType == .goal && pills.goalTarget == 1 && pills.goalPeriod == .day && pills.goalDays == 7 && pills.mode == .repeating,
                "\(pills.taskType) \(String(describing: pills.goalTarget)) \(String(describing: pills.goalDays)) \(pills.mode)")
        phone.checkKept(typed: "Pills 8 AM and 8 PM every day", placed, "pills")
        let (_, plain, _) = try add("Pills 8 AM and 8 PM")
        #expect(plain.title == "Pills 8 AM and 8 PM" && plain.timeOfDay == nil && plain.taskType == .checkbox, "\(describe(plain))")
        // One time is still the task's.
        let (_, one, _) = try add("Pills 8 AM every day")
        #expect(one.title == "Pills" && one.timeOfDay == 8 * 60, "\(describe(one))")
        #expect(TaskTextHints.timeOfDayFound("Shift Wed 7p-7a")?.minutes == 19 * 60, "a range is one time")
        #expect(TaskTextHints.timeOfDayFound("Pills at 8 and at 8 PM") == nil)
    }

    @Test("Bug 2 (LI1): the model's list of the times, or a name without them, is the words as typed", arguments: [true, false])
    func twoTimesByTheModel(asList: Bool) throws {
        let (phone, task, placed) = try add("Pills 8 AM and 8 PM every day", model: { _ in
            var p = ParsedTask(title: asList ? "Pills" : "Take pills", type: asList ? .list : .checkbox, mode: .repeating)
            if asList { p.items = ["8 AM", "8 PM"] }
            return p
        })
        #expect(task.title == "Pills 8 AM and 8 PM", "\(describe(task))")
        #expect(task.subtasks.isEmpty && task.timeOfDay == nil)
        phone.checkKept(typed: "Pills 8 AM and 8 PM every day", placed, "pills by the model")
    }

    @Test("Bug 2 (DA2): two days of the month: the first is the date, the name keeps both as typed", arguments: [
        ("Pay my contractor on the 1st and 15th", "Pay my contractor on the 1st and 15th", d(2027, 1, 1), DateRepeat?.none),
        ("Pay my contractor on the 1st & the 15th", "Pay my contractor on the 1st & the 15th", d(2027, 1, 1), nil),
        ("Pay my contractor on the 15th and 30th", "Pay my contractor on the 15th and 30th", d(2027, 1, 15), nil),
        ("Pay rent on the 1st and 15th of every month", "Pay rent on the 1st and 15th", d(2027, 1, 1), .monthly),
        ("Pay rent the 1st and 15th of every month", "Pay rent the 1st and 15th", d(2027, 1, 1), .monthly),
    ])
    func twoDaysOfTheMonth(typed: String, title: String, date: DayKey, repeats: DateRepeat?) throws {
        let (phone, task, placed) = try add(typed)
        #expect(task.title == title, "\(typed): \(describe(task))")
        #expect(task.expiresOn == date && task.dateRepeat == repeats, "\(typed): \(describe(task))")
        phone.checkKept(typed: typed, placed, typed)
    }

    /// TH11: Theo pressed Return (his test's `addTask` types "\n"). Return reads days as it reads
    /// a date or a time (`readsOnReturn`, `holdsDaysAWeek`; the user, 2026-12-13: "yes"; it added
    /// the line as typed, a checkbox done after one tick), so it's a days task either way.
    @Test("TH11: “Gym 3 days a week” is a days task, a Day goal of 1 on 3 days, by ✨ and by Return")
    func gymThreeDaysAWeek() throws {
        let (_, gym, _) = try add("Gym 3 days a week")
        #expect(gym.title == "Gym" && gym.taskType == .goal && gym.goalTarget == 1 && gym.goalPeriod == .day && gym.goalDays == 3
                && gym.mode == .repeating, "\(describe(gym))")
        let phone = LogicPhone(clock: TestClock(2026, 12, 16))
        let placed = phone.pressReturn("Gym 3 days a week", in: "Errands")
        let typed = phone.tasks("Errands").first { $0.id == placed?.id }
        #expect(typed?.title == "Gym" && typed?.isDaysTask == true && typed?.goalDays == 3, "\(typed.map(describe) ?? "none")")
    }

    @Test("Return reads how many days a week: N days a week, daily, every day, weekdays, weekends; not daily before a thing")
    func returnReadsDaysAWeek() {
        let today = DayKey(year: 2026, month: 12, day: 16)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        for typed in ["Gym 3 days a week", "Walk the dog daily", "Stretch every day", "Floss each night", "Run 2 days per week",
                      "Meditate 10 min daily", "Daily: water plants", "Practice piano weekdays", "Long run on weekends",
                      "Take vitamins daily, with breakfast", "Journal nightly"] {
            #expect(TaskTextHints.readsOnReturn(typed, today: today, firstWeekday: 2, calendar: calendar), "\(typed)")
        }
        for typed in ["Buy daily planner", "Daily standup notes", "Read the daily news", "Gym bag", "Renew weekend pass"] {
            #expect(!TaskTextHints.readsOnReturn(typed, today: today, firstWeekday: 2, calendar: calendar), "\(typed)")
        }
    }
}
