import Foundation
import Testing
@testable import Tasquel

// The user's notes from the phone, 2026-12-10 evening (after the late 1.3 logic test's fixes):
// "every 40 days" made a goal of 40, "cut hair monthly" stayed in view after 1 Week Before, and
// the answers to three questions (every N days repeats, Just this week goes, a days task ticks).

@MainActor
struct PhoneFeedbackEveryNTests {
    private let today = DayKey(year: 2026, month: 12, day: 10)  // a Thursday
    private var calendar: Calendar { TestClock(2026, 12, 10).calendar }

    // MARK: - Every N days, weeks, months

    @Test("Every N days, weeks, months and years: a date one period on, repeating by that period", arguments: [
        ("cut hair every 40 days", "cut hair", DateRepeat.everyDays, 40, DayKey(year: 2027, month: 1, day: 19)),
        ("Water the plants every 3 days", "Water the plants", .everyDays, 3, DayKey(year: 2026, month: 12, day: 13)),
        ("Vacuum every 10 days", "Vacuum", .everyDays, 10, DayKey(year: 2026, month: 12, day: 20)),
        ("Wash the car every 6 weeks", "Wash the car", .everyDays, 42, DayKey(year: 2027, month: 1, day: 21)),
        ("Change the HVAC filter every 3 months", "Change the HVAC filter", .everyMonths, 3, DayKey(year: 2027, month: 3, day: 10)),
        ("Dentist every six months", "Dentist", .everyMonths, 6, DayKey(year: 2027, month: 6, day: 10)),
        ("Pay estimated taxes quarterly", "Pay estimated taxes", .everyMonths, 3, DayKey(year: 2027, month: 3, day: 10)),
        ("Renew passport photos every 2 years", "Renew passport photos", .everyMonths, 24, DayKey(year: 2028, month: 12, day: 10)),
    ])
    func everyN(text: String, title: String, repeats: DateRepeat, every: Int, day: DayKey) {
        let found = RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)
        #expect(found?.day == day, "\(text): \(String(describing: found?.day))")
        #expect(found?.titleWithoutDate == title, "\(text): \(found?.titleWithoutDate ?? "-")")
        #expect(found?.repeats == repeats, "\(text)")
        #expect(found?.repeatWeek == every, "\(text): \(String(describing: found?.repeatWeek))")
    }

    @Test("The rules that were there keep their counts: 14 days, 2 weeks, 28–31 days and 4 weeks", arguments: [
        ("Mow every 14 days", DateRepeat.everyTwoWeeks), ("cut hair every 30 days", .monthly), ("Piano every 4 weeks", .monthly),
    ])
    func oldCountsStay(text: String, repeats: DateRepeat) {
        #expect(RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)?.repeats == repeats, "\(text)")
    }

    @Test("Counts that aren't a schedule are left alone", arguments: [
        "Read 30 days in a row", "30 day challenge", "Run every day", "Plank 3 days a week",
    ])
    func notASchedule(text: String) {
        let found = RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)
        #expect(found?.repeats != .everyDays && found?.repeats != .everyMonths, "\(text)")
    }

    @Test("The next date is one period on: days by days, months by the day of the month (31st stays the 31st)")
    func nextDates() {
        #expect(DateRepeat.everyDays.next(after: DayKey(year: 2027, month: 1, day: 19), day: 19, week: 40)
                == DayKey(year: 2027, month: 2, day: 28))
        let jan31 = DayKey(year: 2027, month: 1, day: 31)
        let apr = DateRepeat.everyMonths.next(after: jan31, day: 31, week: 3)
        #expect(apr == DayKey(year: 2027, month: 4, day: 30))
        #expect(DateRepeat.everyMonths.next(after: apr, day: 31, week: 3) == DayKey(year: 2027, month: 7, day: 31))
    }

    @Test("Words: “Every 40 Days”, “Every 6 Weeks”, “Every 3 Months”, “Every 2 Years”")
    func words() {
        let date = DayKey(year: 2027, month: 1, day: 19)
        #expect(DateRepeat.everyDays.menuLabel(on: date, week: 40) == "Every 40 Days")
        #expect(DateRepeat.everyDays.closedLabel(on: date, week: 42) == "Every 6 Weeks")
        #expect(DateRepeat.everyMonths.menuLabel(on: date, week: 3) == "Every 3 Months")
        #expect(DateRepeat.everyMonths.menuLabel(on: date, week: 24) == "Every 2 Years")
        #expect(DateRepeat.everyDays.summaryWords(on: date, week: 40) == "every 40 days")
        #expect(DateRepeat.everyMonths.summaryWords(on: date, week: 3) == "every 3 months")
    }

    @Test("Hide Until: none under 4 weeks, a week from 28 days, a month too from 60 days and every few months")
    func hideUntilChoices() {
        #expect(RepeatShows.choices(for: .everyDays, week: 3).isEmpty)
        #expect(RepeatShows.choices(for: .everyDays, week: 21).isEmpty)
        #expect(RepeatShows.choices(for: .everyDays, week: 40) == [.weekBefore, .always])
        #expect(RepeatShows.choices(for: .everyDays, week: 90) == [.weekBefore, .monthBefore, .always])
        #expect(RepeatShows.choices(for: .everyMonths, week: 3) == [.weekBefore, .monthBefore, .always])
        #expect(RepeatShows.defaultChoice(for: .everyMonths, week: 3) == .weekBefore)
    }

    @Test("Saved and read back: the number stays; a kind with no number reads as no repeat")
    func decoding() throws {
        var task = ChecklistTask(title: "Cut hair", mode: .carryOver)
        task.expiresOn = DayKey(year: 2027, month: 1, day: 19)
        task.dateRepeat = .everyDays
        task.dateRepeatWeek = 40
        let again = try JSONDecoder().decode(ChecklistTask.self, from: JSONEncoder().encode(task))
        #expect(again.dateRepeat == .everyDays && again.dateRepeatWeek == 40)
        task.dateRepeatWeek = nil
        let broken = try JSONDecoder().decode(ChecklistTask.self, from: JSONEncoder().encode(task))
        #expect(broken.dateRepeat == nil)
    }

    @Test("“cut hair every 40 days” by ✨, the whole way: Carry Over, dated 40 days on, every 40 days, never a goal of 40", arguments: [true, false])
    func cutHairEvery40(byModelGoal: Bool) throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = p.smartAdd("cut hair every 40 days", in: "Errands", model: { words in
            byModelGoal ? ParsedTask(title: "cut hair", type: .goal, goalTarget: 40) : ParsedTask(title: words)
        })
        let task = try #require(p.tasks("Errands").first { $0.id == placed?.id })
        #expect(task.title.lowercased() == "cut hair")
        #expect(task.taskType == .checkbox, "\(task.taskType)")
        #expect(task.mode == .carryOver)
        #expect(task.expiresOn == DayKey(year: 2027, month: 1, day: 19))
        #expect(task.dateRepeat == .everyDays && task.dateRepeatWeek == 40)
        #expect(task.asksHideUntil == true, "40 days offers 1 Week Before")
        p.check("every 40 days")
    }

    @Test("Every 40 days, its date gone by: the next one 40 days on")
    func nextOnePlaced() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = p.smartAdd("cut hair every 40 days", in: "Errands", model: { ParsedTask(title: $0) })
        let card = p.cardID("Errands")
        _ = p.store.setHideUntil(categoryID: card, taskID: try #require(placed?.id), .always)
        _ = p.pass(days: 41)  // Jan 20: Jan 19's has gone by
        let haircuts = p.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.filter { $0.title.lowercased() == "cut hair" }
        #expect(haircuts.contains { $0.expiresOn == DayKey(year: 2027, month: 2, day: 28) && $0.dateRepeat == .everyDays && $0.dateRepeatWeek == 40 },
                "\(haircuts.map { "\(String(describing: $0.expiresOn)) \(String(describing: $0.dateRepeat))" })")
        p.check("every 40 days, next one")
    }

    // MARK: - Monthly, no day said: a month on

    @Test("“cut hair monthly”, no day said: a month on, so a week before it is a later week", arguments: [
        ("cut hair monthly", "cut hair"), ("Water the plants every month", "Water the plants"),
        ("Call grandma once a month", "Call grandma"),
    ])
    func monthlyAMonthOn(text: String, title: String) {
        let found = RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)
        #expect(found?.day == DayKey(year: 2027, month: 1, day: 10), "\(text): \(String(describing: found?.day))")
        #expect(found?.titleWithoutDate == title)
        #expect(found?.repeats == .monthly)
    }

    @Test("“cut hair monthly” on Jan 31: Feb 28, repeating on the 31st")
    func monthlyFromTheEndOfAMonth() {
        let found = RelativeDate.find(in: "cut hair monthly", today: DayKey(year: 2027, month: 1, day: 31), firstWeekday: 2,
                                      calendar: TestClock(2027, 1, 31).calendar)
        #expect(found?.day == DayKey(year: 2027, month: 2, day: 28))
        #expect(found?.repeatDay == 31)
    }

    @Test("“cut hair monthly”, then 1 Week Before: it leaves this week (the user, on the phone)")
    func monthlyHides() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.smartAdd("cut hair monthly", in: "Errands", model: { ParsedTask(title: $0) }))
        #expect(p.store.setHideUntil(categoryID: p.cardID("Errands"), taskID: placed.id, .weekBefore))
        #expect(!p.tasks("Errands").contains { $0.title.lowercased() == "cut hair" })
        p.check("monthly hidden")
    }
}

// MARK: - No Set Date: a date found in the words is set at once

@MainActor
struct PhoneFeedbackDatesTests {
    @Test("“test 2 january 9”: dated Jan 9 at once, carrying over until then, the date out of the name, nothing offered")
    func dateSetAtOnce() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.smartAdd("test 2 january 9", in: "Errands"))
        let task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(task.title == "test 2", "\(task.title)")
        #expect(task.expiresOn == DayKey(year: 2027, month: 1, day: 9))
        #expect(task.mode == .carryOver)
        #expect(task.offeredDate == nil)
        p.check("dated at once")
    }

    @Test("“mom's birthday march 3”: dated Mar 3, every year, and Hide Until asks at once")
    func birthdayAsksAtOnce() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.smartAdd("mom's birthday march 3", in: "Errands"))
        let task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(task.expiresOn == DayKey(year: 2027, month: 3, day: 3))
        #expect(task.dateRepeat == .yearly)
        #expect(task.asksHideUntil == true)
        #expect(task.offeredDate == nil)
        #expect(task.title.lowercased().contains("birthday"))
    }

    @Test("A deadline (“by”) keeps a One-Time task here, carrying over until then, as Set Date did")
    func deadlineCarriesOver() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.smartAdd("Return library books by 12/22", in: "Errands"))
        let task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(task.expiresOn == DayKey(year: 2026, month: 12, day: 22))
        #expect(task.mode == .carryOver)
        #expect(task.title.lowercased() == "return library books", "\(task.title)")
    }

    @Test("A holiday keeps its name: “thanksgiving groceries” is dated and still says Thanksgiving")
    func holidayKeepsName() throws {
        let p = LogicPhone(clock: TestClock(2027, 11, 10))
        let placed = try #require(p.smartAdd("thanksgiving groceries", in: "Errands"))
        let task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(task.expiresOn == DayKey(year: 2027, month: 11, day: 25))
        #expect(task.title.lowercased().contains("thanksgiving"))
    }

    @Test("Saved offers from before: set at the next launch where the date hasn't gone by, else dropped")
    func savedOffersSetAtLaunch() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let card = p.cardID("Errands")
        let soon = try #require(p.store.addTask(categoryID: card, title: "test 2 january 9", mode: .carryOver))
        p.store.offerDate(OfferedDate(day: DayKey(year: 2027, month: 1, day: 9), repeats: nil, title: "test 2",
                                      typedTitle: "test 2 january 9", isDeadline: false, wordsSayMode: false), taskID: soon)
        let gone = try #require(p.store.addTask(categoryID: card, title: "pay it dec 8", mode: .carryOver))
        p.store.offerDate(OfferedDate(day: DayKey(year: 2026, month: 12, day: 8), repeats: nil, title: "pay it",
                                      typedTitle: "pay it dec 8", isDeadline: false, wordsSayMode: false), taskID: gone)
        _ = p.relaunch()
        let tasks = p.tasks("Errands")
        let set = try #require(tasks.first { $0.id == soon })
        #expect(set.title == "test 2" && set.expiresOn == DayKey(year: 2027, month: 1, day: 9) && set.offeredDate == nil)
        let dropped = try #require(tasks.first { $0.id == gone })
        #expect(dropped.expiresOn == nil && dropped.offeredDate == nil && dropped.title == "pay it dec 8")
        #expect(p.store.weeks.allSatisfy { $0.categories.allSatisfy { $0.tasks.allSatisfy { $0.offeredDate == nil } } })
        #expect(p.store.addedElsewhere == nil)
        p.check("offers set at launch")
    }
}

// MARK: - Hide Until asks in a pop-up that can't be skipped (the user, 2026-12-10)

@MainActor
struct PhoneFeedbackHideUntilAskTests {
    @Test("A task newly Every Month asks in the week on screen; the question names it, its date and its choices")
    func asks() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.smartAdd("cut hair monthly", in: "Errands"))
        let question = try #require(p.store.hideUntilQuestion)
        #expect(question.taskID == placed.id)
        #expect(question.categoryID == p.cardID("Errands"))
        #expect(question.title == "cut hair")
        #expect(question.choices == [.weekBefore, .always])
        #expect(question.when == "Sun, Jan 10, then every month", "\(question.when)")
        p.store.setHideUntil(categoryID: question.categoryID, taskID: question.taskID, .always)
        #expect(p.store.hideUntilQuestion == nil, "answered")
    }

    @Test("Every Year offers 1 Month Before too; One-Time and past weeks don't ask")
    func choicesAndQuiet() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        _ = try #require(p.smartAdd("mom's birthday march 3", in: "Errands"))
        #expect(p.store.hideUntilQuestion?.choices == [.weekBefore, .monthBefore, .always])
        let id = try #require(p.store.hideUntilQuestion?.taskID)
        p.store.updateTaskMode(categoryID: p.cardID("Errands"), taskID: id, mode: .oneTime)
        #expect(p.store.hideUntilQuestion == nil, "One-Time: each date goes into its own week, nothing to ask")
        _ = try #require(p.smartAdd("cut hair monthly", in: "Errands"))
        #expect(p.store.hideUntilQuestion != nil)
        p.store.navigateToDate(p.store.currentDay.adding(days: -7).date(in: p.store.calendar))
        #expect(p.store.hideUntilQuestion == nil, "a past week asks nothing")
    }

    @Test("“Don't Hide” is Show Always's new name")
    func dontHide() {
        #expect(RepeatShows.always.label == "Don't Hide")
    }
}

// MARK: - A days task: dots to tick, no goal editor (the user, 2026-12-10, "soccer practice tues
// thurs 4:30pm": "the user just wants to look at it and say 'oh right, soccer practice is at 4:30
// on tuesday and thursday'")

@MainActor
struct PhoneFeedbackDaysTaskTests {
    @Test("“soccer practice tues thurs 4:30pm” is a days task: Tue and Thu, 4:30 PM, and the goal editor stays shut")
    func soccer() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 10))
        let placed = try #require(p.smartAdd("soccer practice tues thurs 4:30pm", in: "Errands"))
        let task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(task.title.lowercased() == "soccer practice", "\(task.title)")
        #expect(task.isDaysTask)
        #expect(task.goalWeekdays == [3, 5])
        #expect(task.timeOfDay == 16 * 60 + 30)
        #expect(ParsedTask(title: "x", type: .goal, goalTarget: 1, goalPeriod: .day, goalWeekdays: [3, 5]).isDaysTask)
        #expect(!ParsedTask(title: "x", type: .goal, goalTarget: 8, goalUnit: "glasses", goalPeriod: .day).isDaysTask, "an amount a day")
        #expect(!ParsedTask(title: "x", type: .goal, goalTarget: 1, goalUnit: "hour", goalPeriod: .day).isDaysTask, "a unit")
        #expect(!ParsedTask(title: "x", type: .goal, goalTarget: 3).isDaysTask, "a week's count")
    }

    @Test("A tap on a day fills it, another empties it; only today and days gone by in this week")
    func tapToggles() throws {
        // Added on Monday (a Day goal set up partway through a week counts from then on), ticked on Thursday.
        let p = LogicPhone(clock: TestClock(2026, 12, 7))
        let placed = try #require(p.smartAdd("soccer practice tues thurs 4:30pm", in: "Errands"))
        _ = p.pass(days: 3)
        let card = p.cardID("Errands")
        p.store.toggleGoalDay(categoryID: card, taskID: placed.id, weekday: 3)
        var task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(task.goalIsMet(onWeekday: 3))
        p.store.toggleGoalDay(categoryID: card, taskID: placed.id, weekday: 5)
        task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(task.goalIsComplete, "both days: done")
        p.store.toggleGoalDay(categoryID: card, taskID: placed.id, weekday: 3)
        task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(!task.goalIsMet(onWeekday: 3) && !task.goalIsComplete, "tapped again: empty")
        p.store.toggleGoalDay(categoryID: card, taskID: placed.id, weekday: 6)
        task = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(!task.goalIsMet(onWeekday: 6), "Friday hasn't come yet")
        p.check("days task")
    }

    @Test("Its days in words, in the week's order: “Tue, Thu”, “Mon–Fri”, “Every day”")
    func daysWords() {
        var task = ChecklistTask(title: "soccer practice")
        task.taskType = .goal
        task.goalTarget = 1
        task.goalPeriod = .day
        task.goalWeekdays = [5, 3]
        #expect(task.daysTaskWords(firstWeekday: 2) == "Tue, Thu")
        task.goalWeekdays = [2, 3, 4, 5, 6]
        #expect(task.daysTaskWords(firstWeekday: 2) == "Mon–Fri")
        task.goalWeekdays = nil
        #expect(task.daysTaskWords(firstWeekday: 2) == "Every day")
        task.goalDays = 3
        #expect(task.daysTaskWords(firstWeekday: 2) == "3 days a week")
    }

    @Test("For VoiceOver, its days in full: “Tuesday, Thursday”, “Monday to Friday”")
    func daysSaid() {
        var task = ChecklistTask(title: "soccer practice")
        task.taskType = .goal
        task.goalTarget = 1
        task.goalPeriod = .day
        task.goalWeekdays = [5, 3]
        #expect(task.daysTaskWords(firstWeekday: 2, short: false) == "Tuesday, Thursday")
        task.goalWeekdays = [2, 3, 4, 5, 6]
        #expect(task.daysTaskWords(firstWeekday: 2, short: false) == "Monday to Friday")
    }
}

@MainActor
struct PhoneFeedbackDateWordsTests {
    private func found(_ text: String) -> TypedDate? {
        let today = DayKey(year: 2026, month: 12, day: 6)
        return TypedDate.find(in: text, earliest: today, today: today, calendar: Calendar.weekDates(), region: "US")
    }

    @Test("A number after a month is its day, the one before it the name's", arguments: [
        ("room 12 dec 20", "room 12", DayKey(year: 2026, month: 12, day: 20)),
        ("test 2 january 9", "test 2", DayKey(year: 2027, month: 1, day: 9)),
    ])
    func numberAfterMonth(_ text: String, _ title: String, _ day: DayKey) throws {
        let date = try #require(found(text))
        #expect(date.titleWithoutDate == title)
        #expect(date.day == day)
    }

    @Test("“b4” and “around” go with the date; empty brackets go", arguments: [
        ("reverify spotify student b4 jan 9 or it goes full price", "reverify spotify student or it goes full price"),
        ("Should recieve mail order prescriptions around the 14th", "Should recieve mail order prescriptions"),
        ("get disney+ back for winter break (dec 19)", "get disney+ back for winter break"),
    ])
    func tidyName(_ text: String, _ title: String) throws {
        #expect(try #require(found(text)).titleWithoutDate == title)
    }
}
