//
//  SwitcherStudy1201Tests.swift
//  TasquelTests
//
//  The switcher study of 2026-12-01 on 1.3 so far (`reviews/switcher-study-2026-12-01/`):
//  six testers over their first weeks. The user chose to fix its confirmed bugs. Each test
//  here is one of them, as the tester met it (bug 1's add row: also
//  `SmartAddUITests.testReturnKeepsAmountsInTheName`). The days are in 2099, so nothing
//  here is near a real today, except where a tester's own words name a weekday.
//

import Testing
import Foundation
import SwiftUI
@testable import Tasquel

@MainActor
private final class Phone {
    let clock: TestClock
    let store: ChecklistStore

    init(_ year: Int, _ month: Int, _ day: Int) {
        clock = TestClock(year, month, day)
        let directory = FileManager.default.temporaryDirectory.appending(path: "SwitcherStudy1201Tests-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let defaults = UserDefaults(suiteName: "SwitcherStudy1201Tests-\(UUID().uuidString)")!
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

/// Smart Add's rules as the add row runs them (`AddTaskRowCard.smartAdd`): a date read apart from
/// the words first, then the words, then an amount by when (`goalByWhen`). On Wed, Mar 4, 2099.
private func smartAdd(_ text: String) -> ParsedTask {
    smartAdd(text) { rules($0) }
}

/// The same, with the model's answer checked by the rules (`AppleIntelligenceTaskParser.parse`).
@MainActor
private func smartAdd(_ text: String, model: ParsedTask) async throws -> ParsedTask {
    let today = day(2099, 3, 4)
    let calendar = TestClock(2099, 3, 4).calendar
    let relative = RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)
    let typed = relative == nil ? TypedDate.find(in: text, earliest: today, today: today, calendar: calendar) : nil
    let words = relative?.titleWithoutDate ?? typed?.titleWithoutDate ?? text
    let parsed = try await AppleIntelligenceTaskParser.parse(words) { _ in model }
    return smartAdd(text) { _ in parsed }
}

private func smartAdd(_ text: String, parse: (String) -> ParsedTask) -> ParsedTask {
    let today = day(2099, 3, 4)
    let calendar = TestClock(2099, 3, 4).calendar
    let relative = RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)
    let typed = relative == nil ? TypedDate.find(in: text, earliest: today, today: today, calendar: calendar) : nil
    let words = relative?.titleWithoutDate ?? typed?.titleWithoutDate ?? text
    let setsWhen = relative != nil || typed != nil
        || TaskTextHints.holdsDayOrDate(text, today: today, earliest: today, firstWeekday: 2, calendar: calendar)
        || TaskTextHints.holdsTimeOfDay(text)
    return TaskTextHints.goalByWhen(parse(words), text: text, words: words, setsWhen: setsWhen,
                                    datedApart: relative != nil || typed != nil)
}

@MainActor
struct SwitcherStudy1201Tests {

    // MARK: 1. An amount, by when (the user's rule, 2026-12-01)

    /// JB, 2026-12-14: an amount with no time frame is a goal only with a verb before it
    /// ("Read 90 pages", carrying over until met, as the rule of 2026-12-01 had it); with no
    /// verb it stays in the name ("Chen 2 pies": "there are no verbs in 'Chen 2 pies'").
    /// And (JB, 2026-12-14, the general test in place of word lists) the amount is effort, built
    /// up over sittings (time, distance, pages, reps, measures, money), not how many things are
    /// done in one go ("Buy 3 lemons", "Bake 40 cupcakes").
    @Test("A verb and an amount of effort with no day, date or time is a goal (it carries over: the add row's default)", arguments: [
        ("Read 90 pages", 90.0), ("Practice piano 2 hours", 120), ("Run 5 miles", 5), ("Do 50 push-ups", 50),
        ("Drink 8 glasses of water", 8), ("Save $150 for the trip", 150), ("Write 2000 words", 2000),
    ])
    func verbAndAmountIsAGoal(_ text: String, _ target: Double) {
        let task = smartAdd(text)
        #expect(task.type == .goal, "\(text): \(task.type)")
        #expect(task.goalTarget == target, "\(text)")
    }

    @Test("An amount with no verb, or not of effort, and no time frame is a plain task, the amount in its name", arguments: [
        "Chen 2 pies", "Diaz 40 cupcakes", "Smith 12 chairs", "chen 2 pies", "Clam bake 2 dozen", "Bake sale 3 tables",
        "Buy 3 lemons", "Bake 40 cupcakes", "Make 3 calls", "Swim meet 3 events", "Learn 2 new songs",
    ])
    func amountAloneIsAName(_ text: String) {
        let task = smartAdd(text)
        #expect(task.type == .checkbox, "\(text): \(task.type)")
        #expect(task.goalTarget == nil)
        #expect(task.title.lowercased() == text.lowercased(), "\(text): \(task.title)")
    }

    @Test("A verb that names a thing, with no amount, is a plain task on its day (\"Clam bake on Saturday\", JB)")
    func clamBakeOnSaturday() {
        let task = smartAdd("Clam bake on Saturday")
        #expect(task.type == .checkbox)
        #expect(task.goalTarget == nil)
        #expect(task.title == "Clam bake", "\(task.title)")
        #expect(task.day == 7 || task.lastDay != nil, "on Saturday")
    }

    @Test("Verbs the tagger reads, and the list's, before the amount; names, nouns and amounts first aren't", arguments: [
        ("Read 90 pages", true), ("Practice piano 2 hours", true), ("Stretch 15 min", true), ("Walk dog 30 min", true),
        ("Learn 2 new songs", true), ("Drink 8 glasses of water", true), ("Save $150 for the trip", true),
        ("Chen 2 pies", false), ("Diaz 40 cupcakes", false), ("Mom 3 boxes", false), ("Chen's 2 pies", false),
        ("2 pies for Chen", false), ("Groceries", false), ("Clam bake 20 people", false), ("clam bake on Saturday", false),
        ("Bake sale 3 tables", false), ("Clam bake 2 dozen", false), ("Bake 40 cupcakes", true), ("Kim 4 chairs", false),
    ])
    func verbs(_ text: String, _ isAction: Bool) {
        #expect(ActionWords.hasVerbBeforeAmount(text) == isAction, "\(text)")
    }

    /// The word classes are a system download a device can lack (the iOS 26.3 simulator's never
    /// came, 2026-12-15): without them an amount of effort stands in for the verb (JB, 2026-12-15,
    /// "Use the unit alone").
    @Test("Without Apple's word model, an amount of effort stands in for the verb", arguments: [
        ("Practice piano 2 hours", true), ("Walk dog 30 min", true), ("Read 90 pages", true), ("Run 5 miles", true),
        ("Save $150 for the trip", true), ("Do 50 push-ups", true),
        ("Chen 2 pies", false), ("Diaz 40 cupcakes", false), ("Kim 4 chairs", false), ("Clam bake 2 dozen", false),
        ("Bake sale 3 tables", false), ("2 hours of piano", false), ("Groceries", false),
    ])
    func verbsWithoutTheWordModel(_ text: String, _ isAction: Bool) {
        #expect(ActionWords.hasVerbBeforeAmount(text, wordModel: false) == isAction, "\(text)")
    }

    @Test("Without the word model, an amount of effort is a goal; things done in one go and amounts with no verb aren't", arguments: [
        ("Practice piano 2 hours", GoalUnitKind.time, "", true), ("Walk dog 30 min", .time, "", true),
        ("Read 90 pages", .custom, "pages", true), ("Save $150 for the trip", .custom, "dollars", true),
        ("Buy 3 lemons", .custom, "lemons", false), ("Chen 2 pies", .custom, "pies", false),
        ("Bake 40 cupcakes", .custom, "cupcakes", false), ("Make 3 calls", .custom, "calls", false),
    ])
    func amountToDoWithoutTheWordModel(_ text: String, _ kind: GoalUnitKind, _ unit: String, _ isGoal: Bool) {
        #expect(ActionWords.isAmountToDo(text, kind: kind, unit: unit, wordModel: false) == isGoal, "\(text)")
    }

    @Test("The model's goal from an amount with no time frame is a plain task too")
    func modelsAmountAloneIsAName() async throws {
        let task = try await smartAdd("Chen 2 pies", model: ParsedTask(title: "Chen", type: .goal, goalTarget: 2, goalUnit: "pies"))
        #expect(task.type == .checkbox)
        #expect(task.title == "Chen 2 pies")
    }

    @Test("A time frame keeps the goal", arguments: [
        "Run 20 miles this week", "Run 20 km a week", "Read 90 pages by Saturday", "Chen 2 pies until done", "Call mom 3 times this week", "Buy 3 lemons this week",
        "No-spend days: 3 this week", "Billable hours 25 this week",
    ])
    func timeFrameKeepsTheGoal(_ text: String) {
        #expect(smartAdd(text).type == .goal, "\(text)")
    }

    @Test("An amount with a day or a time is a one-time task, the amount in its name (\"Diaz 40 cupcakes Saturday 9am\": Priya, Linda, Tom)", arguments: [
        ("Diaz 40 cupcakes Saturday 9am", "Diaz 40 cupcakes 9am", 7 as Int?),
        ("Read 90 pages Saturday", "Read 90 pages", 7),
        ("Diaz 40 cupcakes 9am", "Diaz 40 cupcakes 9am", nil),
        ("Chen 2 dozen lemon bars fri", "Chen 2 dozen lemon bars", 6),
        ("Buy 12 eggs tomorrow", "Buy 12 eggs", nil),
    ])
    func amountWithADayIsATask(text: String, title: String, weekday: Int?) {
        let task = smartAdd(text)
        #expect(task.type == .checkbox, "was a goal")
        #expect(task.goalTarget == nil)
        #expect(task.title == title)
        #expect(task.mode == .oneTime)
        if let weekday { #expect(task.day == weekday) }
    }

    /// What Apple Intelligence answered on the user's iPhone (2026-12-03, greedy): the amount
    /// out of its name ("Diaz cupcakes", "Buy eggs"), or a list. The name is still the words',
    /// the amount in it (the user: "The 40 cupcakes part might be important").
    @Test("With Apple Intelligence's answer too, an amount with a day or a time stays in the name", arguments: [
        ("Diaz 40 cupcakes Saturday 9am", ParsedTask(title: "Diaz cupcakes", type: .goal, goalTarget: 40, goalUnit: "cupcakes"), "Diaz 40 cupcakes 9am"),
        ("Diaz 40 cupcakes 9am", ParsedTask(title: "Diaz cupcakes", type: .goal, mode: .repeating, goalTarget: 40, goalUnit: "cupcakes"), "Diaz 40 cupcakes 9am"),
        ("Read 90 pages Saturday", ParsedTask(title: "Read", type: .goal, goalTarget: 90, goalUnit: "pages"), "Read 90 pages"),
        ("Buy 12 eggs tomorrow", ParsedTask(title: "Buy eggs", type: .goal, goalTarget: 12), "Buy 12 eggs"),
        ("Chen 2 dozen lemon bars fri", ParsedTask(title: "Chen", type: .list, items: ["lemon bars"]), "Chen 2 dozen lemon bars"),
    ])
    func modelsAmountStaysInTheName(text: String, model: ParsedTask, title: String) async throws {
        let task = try await smartAdd(text, model: model)
        #expect(task.type == .checkbox)
        #expect(task.goalTarget == nil)
        #expect(task.title == title)
        #expect(task.mode == .oneTime)
    }

    @Test("An amount with a deadline is a one-time goal until then", arguments: [
        "Read 90 pages by Saturday", "Read 90 pages due Friday", "Run 20 km before Sunday",
    ])
    func amountWithADeadlineIsAOneTimeGoal(text: String) {
        let task = smartAdd(text)
        #expect(task.type == .goal)
        #expect(task.goalTarget != nil)
        #expect(task.mode == .oneTime)
    }

    @Test("A deadline makes a goal One-Time, though a date read apart had made it carry over until then")
    func deadlineGoalIsOneTime() {
        var carried = rules("Read 90 pages")
        carried.mode = .carryOver  // as the add row gives a task with "by Saturday" (`finishSmartAdd`)
        let goal = TaskTextHints.goalByWhen(carried, text: "Read 90 pages by Saturday", words: "Read 90 pages",
                                            setsWhen: true, datedApart: true)
        #expect(goal.type == .goal && goal.mode == .oneTime)
    }

    @Test("A date read apart from the words keeps its own mode; the amount stays in the name")
    func amountWithADateApart() {
        let sale = smartAdd("Bake sale Saturday Feb 20, bring 2 pies")
        #expect(sale.type == .checkbox, "was a goal of 2 pies")
        #expect(sale.title == "Bake sale, bring 2 pies")
        let reading = smartAdd("Read 90 pages next Thursday")
        #expect(reading.type == .checkbox)
        #expect(reading.title == "Read 90 pages")
    }

    @Test("How often keeps a goal, with or without a day", arguments: [
        "Read 20 pages every Monday", "Drink 8 glasses of water every day", "Meditate 10 min daily",
        "Run 3x per week", "Read 90 pages this week",
    ])
    func howOftenKeepsAGoal(text: String) {
        #expect(smartAdd(text).type == .goal)
    }

    // MARK: 2. A written-out date's time

    @Test("A time after a written-out date stays in the name (Linda: \"Cardiologist Dr. Patel Thursday Jan 21 at 10:30\")", arguments: [
        ("Cardiologist Dr. Patel Thursday Jan 21 at 10:30", "Cardiologist Dr. Patel at 10:30"),
        ("Dentist Jan 21 3pm", "Dentist 3pm"),
        ("Dentist Jan 21 at 3 PM", "Dentist at 3 PM"),
        ("Pick up cake Jan 21 2:30pm sharp", "Pick up cake 2:30pm sharp"),
    ])
    func timeAfterAWrittenDate(text: String, title: String) throws {
        let found = try #require(TypedDate.find(in: text, earliest: day(2027, 1, 13), today: day(2027, 1, 13),
                                                calendar: TestClock(2027, 1, 13).calendar))
        #expect(found.day == day(2027, 1, 21))
        #expect(found.titleWithoutDate == title, "the time went with the date")
        #expect(!found.phrase.contains(":") && !found.phrase.lowercased().contains("pm"), "the phrase is the date alone")
    }

    @Test("A year after a date is still the date's, not a time")
    func yearIsTheDates() throws {
        let found = try #require(TypedDate.find(in: "Renew passport Feb 26 2027", earliest: day(2027, 1, 13), today: day(2027, 1, 13),
                                                calendar: TestClock(2027, 1, 13).calendar))
        #expect(found.titleWithoutDate == "Renew passport")
        #expect(found.day == day(2027, 2, 26))
    }

    // MARK: 3. A comma after a date

    @Test("Punctuation after a date joins the word before it (Linda: \"Bake sale , bring\")")
    func commaAfterADate() throws {
        let found = try #require(TypedDate.find(in: "Bake sale Saturday Feb 20, bring 2 pies", earliest: day(2027, 1, 13),
                                                today: day(2027, 1, 13), calendar: TestClock(2027, 1, 13).calendar))
        #expect(found.titleWithoutDate == "Bake sale, bring 2 pies", "was \"Bake sale , bring 2 pies\"")
    }

    // MARK: 4. A short day before a time range

    @Test("A short day name before a time range is the task's day; the range stays in the name (Tom's shifts)", arguments: [
        ("Shift Wed 7p-7a", "Shift 7p-7a", 4),
        ("Shift Thu 7p-7a", "Shift 7p-7a", 5),
        ("Shift Tue 7a-7p", "Shift 7a-7p", 3),
        ("Shift Fri 7pm-7am", "Shift 7pm-7am", 6),
        ("Shift Sat 7:30a-3:30p", "Shift 7:30a-3:30p", 7),
        ("Shift Wednesday 7a-7p", "Shift 7a-7p", 4),
        ("Shift mon 9-5pm", "Shift 9-5pm", 2),
        ("Shift wed 7p", "Shift 7p", 4),
    ])
    func shortDayBeforeATimeRange(text: String, title: String, weekday: Int) {
        #expect(TaskTextHints.weekdayNamed(text.lowercased()) == weekday)
        #expect(TaskTextHints.holdsDayOrDate(text, today: day(2099, 3, 4), earliest: day(2099, 3, 4), firstWeekday: 2,
                                             calendar: TestClock(2099, 3, 4).calendar), "Return reads it")
        let parsed = rules(text)
        #expect(parsed.day == weekday)
        #expect(parsed.title == title)
        #expect(parsed.mode == .oneTime, "a day says One-Time, as \"Call mom Sunday\" does")
        #expect(parsed.type == .checkbox, "a time isn't an amount")
    }

    @Test("Numbers that aren't times still aren't a day's (no am or pm on either end)")
    func plainRangesArent() {
        #expect(TaskTextHints.weekdayNamed("read ch. 3-5 wed") == 4, "a day at the end, as before")
        #expect(TaskTextHints.weekdayNamed("wed 3-5 chapters") == nil)
        #expect(rules("Read ch. 3-5 wed").title == "Read ch. 3-5", "a plain range before the day is the name's")
    }

    // MARK: 5. A late bill in the drop-down

    @Test("A late bill says \"late\" in the drop-down's Dates, as its card does, not \"until\" a day gone by (Marcus, Linda)")
    func lateBillInTheDropDown() throws {
        let d = Phone(2099, 3, 4)
        let card = d.firstCard.id
        let bill = try #require(d.store.addTask(categoryID: card, title: "Pay Amex", mode: .oneTime))
        d.store.setTaskDate(categoryID: card, taskID: bill, lastDay: day(2099, 3, 6), repeats: .monthly)
        d.open(2099, 3, 10)
        let week = try #require(d.store.selectedWeek)
        let item = try #require(d.store.weekOverview(for: week).items(.dates).first { $0.task.title == "Pay Amex" },
                                "listed as due this week")
        #expect(item.task.isOverdue(today: d.store.currentDay))
        let page = WeekPanelPage(store: d.store, week: week, group: .dates, kept: .constant([]), maxListHeight: 400, onShow: { _ in })
        let words = page.detail(item)
        #expect(words.contains("late"), "was \"until Fri, Mar 6\"")
        #expect(!words.contains { $0.hasPrefix("until") })
        #expect(words.contains("Fri, Mar 6"))
    }

    // MARK: 7. Leaving Repeating with a date

    @Test("Leaving Repeating, a task with a date takes the date's day, not the day it repeated on (Zoe's \"Sun\")")
    func leavingRepeatingTakesTheDatesDay() throws {
        let d = Phone(2099, 3, 4)  // a Wednesday
        let card = d.firstCard.id
        let exam = try #require(d.store.addTask(categoryID: card, title: "BIO 340 exam", mode: .oneTime))
        d.store.setTaskDate(categoryID: card, taskID: exam, lastDay: day(2099, 3, 6))  // Friday
        #expect(d.here("BIO 340 exam").first?.dayOfWeek == 6)
        d.store.updateTaskMode(categoryID: card, taskID: exam, mode: .repeating)
        d.store.setTaskDay(categoryID: card, taskID: exam, day: 1)  // every Sunday, until the date
        #expect(d.here("BIO 340 exam").first?.dayOfWeek == 1)

        d.store.updateTaskMode(categoryID: card, taskID: exam, mode: .oneTime)
        let oneTime = try #require(d.here("BIO 340 exam").first)
        #expect(oneTime.dayOfWeek == 6, "it read \"Sun\" beside its Friday date")
        #expect(oneTime.expiresOn == day(2099, 3, 6))

        d.store.updateTaskMode(categoryID: card, taskID: exam, mode: .repeating)
        d.store.setTaskDay(categoryID: card, taskID: exam, day: 1)
        d.store.updateTaskMode(categoryID: card, taskID: exam, mode: .carryOver)
        #expect(d.here("BIO 340 exam").first?.dayOfWeek == 6, "Carry Over too")
    }

    @Test("Leaving Repeating with a date in a later week: no day here, as a date weeks off gives none")
    func leavingRepeatingWithALaterDate() throws {
        let d = Phone(2099, 3, 4)
        let card = d.firstCard.id
        let essay = try #require(d.store.addTask(categoryID: card, title: "Essay", mode: .repeating))
        d.store.setTaskDay(categoryID: card, taskID: essay, day: 1)
        d.store.setTaskDate(categoryID: card, taskID: essay, lastDay: day(2099, 3, 27))
        d.store.updateTaskMode(categoryID: card, taskID: essay, mode: .carryOver)
        let task = try #require(d.here("Essay").first)
        #expect(task.dayOfWeek == nil, "it kept Sunday beside a date three weeks off")
        #expect(task.expiresOn == day(2099, 3, 27))
    }

    // MARK: 8. Last Week after a skipped week

    @Test("After a skipped week, Last Week says \"Since\" though only one week was saved (Jordan: \"Week of Jan 18\" on Feb 1)")
    func sinceAfterASkippedWeek() throws {
        let d = Phone(2099, 3, 4)
        _ = d.store.takeRollUpForNewWeek()
        _ = try #require(d.store.addTask(categoryID: d.firstCard.id, title: "Take out the trash", mode: .repeating))
        _ = try #require(d.store.addTask(categoryID: d.firstCard.id, title: "Dentist", mode: .oneTime))
        d.open(2099, 3, 11)
        let next = try #require(d.store.takeRollUpForNewWeek())
        #expect(!next.isSinceBreak, "the week before: \"Last Week\"")
        _ = try #require(d.store.addTask(categoryID: d.firstCard.id, title: "Call the plumber", mode: .oneTime))

        // The week of Mar 16 never opened; back on Mar 25.
        d.open(2099, 3, 25)
        let rollUp = try #require(d.store.takeRollUpForNewWeek())
        #expect(rollUp.weekStart == day(2099, 3, 9) && rollUp.throughWeek == day(2099, 3, 9), "the week last used, as before")
        #expect(rollUp.isSinceBreak, "it read \"Last Week · Week of Mar 9\" two weeks on")
    }
}
