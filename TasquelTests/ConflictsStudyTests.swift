//
//  ConflictsStudyTests.swift
//  TasquelTests
//
//  The switcher study of 2026-11-25 (`reviews/switcher-study-2026-11-25-conflicts/`): four
//  testers set 1.2's features against each other and 1.1's. The user chose to fix all ten
//  collisions it found and its recommendations 2–5. Each test is one of them, as the tester
//  met it. The days are in 2099, so nothing here is near a real today.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
private final class Day {
    let clock: TestClock
    private(set) var store: ChecklistStore
    let directory: URL
    let defaults: UserDefaults

    init(_ year: Int, _ month: Int, _ day: Int) {
        clock = TestClock(year, month, day)
        directory = FileManager.default.temporaryDirectory.appending(path: "ConflictsStudyTests-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defaults = UserDefaults(suiteName: "ConflictsStudyTests-\(UUID().uuidString)")!
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
    }

    func relaunch() {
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

    func card(_ name: String) -> Tasquel.Category? {
        store.selectedWeek?.categories.first { $0.name == name }
    }

    /// The viewed week's tasks of that name, in any card.
    func here(_ title: String) -> [ChecklistTask] {
        store.selectedWeek!.categories.flatMap(\.tasks).filter { $0.title == title }
    }

    /// The saved week starting on that day, as saved (no next dates shown).
    func saved(_ year: Int, _ month: Int, _ day: Int) -> Week? {
        store.weeks.first { $0.startDay == DayKey(year: year, month: month, day: day) }
    }
}

private func day(_ year: Int, _ month: Int, _ day: Int) -> DayKey { DayKey(year: year, month: month, day: day) }

@MainActor
struct ConflictsStudyTests {

    // MARK: 1. Last Week and names

    @Test("Last Week: an unfinished One-Time task is Left Behind though a carried task of its name is here (Dana)")
    func leftBehindBesideACarriedNamesake() throws {
        let d = Day(2099, 3, 4)  // a Wednesday, weeks from Monday
        let card = d.firstCard.id
        _ = try #require(d.store.addTask(categoryID: card, title: "Budget review", mode: .carryOver))
        let once = try #require(d.store.addTask(categoryID: card, title: "Budget review", mode: .oneTime))
        d.store.setTaskDay(categoryID: card, taskID: once, day: 5)  // Thursday
        d.open(2099, 3, 9)
        #expect(d.here("Budget review").count == 1, "the carry-over one came along")
        let rollUp = try #require(d.store.weekRollUp())
        #expect(rollUp.leftBehind.contains { $0.task.id == once }, "the One-Time one is left behind, to Bring")
    }

    @Test("Last Week: one typed again this week by hand isn't listed as left behind")
    func typedAgainIsNotLeftBehind() throws {
        let d = Day(2099, 3, 4)
        let once = try #require(d.store.addTask(categoryID: d.firstCard.id, title: "Call the bank", mode: .oneTime))
        d.open(2099, 3, 9)
        _ = try #require(d.store.addTask(categoryID: d.firstCard.id, title: "Call the bank", mode: .oneTime))
        #expect(d.store.weekRollUp()?.leftBehind.contains { $0.task.id == once } != true)
    }

    // MARK: 2. A card added after a later week was saved

    @Test("A card added this week is in a later week saved before it, when that week comes (Rosa's Kids School)")
    func cardReachesEarlySavedWeek() throws {
        let d = Day(2099, 3, 4)
        let car = try #require(d.store.addTask(categoryID: d.firstCard.id, title: "Car inspection", mode: .oneTime))
        d.store.setTaskDate(categoryID: d.firstCard.id, taskID: car, lastDay: day(2099, 3, 19))
        #expect(d.saved(2099, 3, 16) != nil, "the date saved the week of Mar 16")
        d.store.addCategory(name: "Kids School", symbol: "book")
        d.open(2099, 3, 17)
        #expect(d.card("Kids School") != nil, "there when its week comes")
        #expect(d.here("Car inspection").count == 1)
    }

    @Test("…and when that week was skipped, in the weeks after it")
    func cardReachesSkippedWeek() throws {
        let d = Day(2099, 3, 4)
        let car = try #require(d.store.addTask(categoryID: d.firstCard.id, title: "Car inspection", mode: .oneTime))
        d.store.setTaskDate(categoryID: d.firstCard.id, taskID: car, lastDay: day(2099, 3, 19))
        d.store.addCategory(name: "Kids School", symbol: "book")
        d.open(2099, 3, 25)
        #expect(d.card("Kids School") != nil)
        #expect(d.saved(2099, 3, 16)?.categories.contains { $0.name == "Kids School" } == true)
    }

    @Test("A card deleted from a later week isn't brought back by its final sync")
    func deletedCardStaysDeleted() throws {
        let d = Day(2099, 3, 4)
        d.store.addCategory(name: "Kids School", symbol: "book")
        d.look(2099, 3, 18)
        let later = try #require(d.card("Kids School"))
        d.store.deleteCategory(later.id)
        d.open(2099, 3, 17)
        #expect(d.card("Kids School") == nil)
    }

    // MARK: 3. Looking ahead at a date that repeats

    @Test("A monthly bill's next ones show in later weeks, ahead of time, without being saved there (Rosa's January)")
    func nextDatesShowAhead() throws {
        let d = Day(2099, 3, 4)
        let card = d.firstCard.id
        let bill = try #require(d.store.addTask(categoryID: card, title: "Water bill", mode: .carryOver))
        d.store.setTaskDate(categoryID: card, taskID: bill, lastDay: day(2099, 3, 15), repeats: .monthly)
        d.look(2099, 4, 8)  // the week of Apr 6: a week before Apr 15
        let april = try #require(d.here("Water bill").first)
        #expect(april.expiresOn == day(2099, 4, 15))
        #expect(d.store.isForeseen(april.id), "shown, not saved")
        #expect(d.store.weeks.allSatisfy { !$0.categories.flatMap(\.tasks).contains { $0.id == april.id } })
        d.look(2099, 3, 31)
        #expect(d.here("Water bill").isEmpty, "not before it comes back")
        d.look(2099, 5, 6)
        #expect(d.here("Water bill").first?.expiresOn == day(2099, 5, 15), "and the month after")

        // An edit in that week saves the week, not the next one shown in it.
        d.look(2099, 4, 8)
        _ = try #require(d.store.addTask(categoryID: d.firstCard.id, title: "Taxes", mode: .oneTime))
        #expect(d.saved(2099, 4, 6)?.categories.flatMap(\.tasks).contains { $0.title == "Water bill" } == false)
        #expect(d.here("Water bill").count == 1, "still shown")

        // Once March's date has gone by, April's is placed for real: still one.
        d.open(2099, 3, 16)
        d.look(2099, 4, 8)
        // April's once; March's, unpaid, is there too, late beside it (unpaid bills carry until
        // they're checked off; the week saved ahead catches up before April's is placed, the
        // 1.3 logic test of 2026-12-10).
        let aprils = d.here("Water bill").filter { $0.expiresOn == day(2099, 4, 15) }
        #expect(aprils.count == 1)
        #expect(aprils.first.map { d.store.isForeseen($0.id) } == false)
        #expect(d.here("Water bill").contains { $0.expiresOn == day(2099, 3, 15) && $0.isPastDue == true })
    }

    // MARK: 4–5. A Day goal's first week

    @Test("Planned days, set up midweek, count only the ones left (Walt's Mon and Thu, Nadia's weekdays)")
    func plannedDaysInFirstWeek() throws {
        let d = Day(2099, 3, 4)  // Wednesday
        let card = d.firstCard.id
        let pressure = try #require(d.store.addTask(categoryID: card, title: "Blood pressure", mode: .repeating, type: .goal))
        d.store.setGoalTarget(categoryID: card, taskID: pressure, target: 1)
        d.store.setGoalStep(categoryID: card, taskID: pressure, step: nil, period: .day, weekdays: [2, 5])
        #expect(d.here("Blood pressure").first?.goalDaysNeeded == 1, "Thursday is all that's left of Mon and Thu")
        let sugar = try #require(d.store.addTask(categoryID: card, title: "No sugar", mode: .repeating, type: .goal))
        d.store.setGoalTarget(categoryID: card, taskID: sugar, target: 1)
        d.store.setGoalStep(categoryID: card, taskID: sugar, step: nil, period: .day, weekdays: [2, 3, 4, 5, 6])
        #expect(d.here("No sugar").first?.goalDaysNeeded == 3, "Wed, Thu and Fri")
        let gone = try #require(d.store.addTask(categoryID: card, title: "Piano", mode: .repeating, type: .goal))
        d.store.setGoalTarget(categoryID: card, taskID: gone, target: 1)
        d.store.setGoalStep(categoryID: card, taskID: gone, step: nil, period: .day, weekdays: [2, 3])
        #expect(d.here("Piano").first?.goalDaysNeeded == 1, "none of Mon and Tue left: still one day, any day")
        d.open(2099, 3, 9)
        #expect(d.here("Blood pressure").first?.goalDaysNeeded == 2, "next week, both")
        #expect(d.here("No sugar").first?.goalDaysNeeded == 5)
    }

    @Test("A week-start change keeps a new goal's first week from the day it was set up (Nadia)")
    func weekStartChangeKeepsSetUpDay() throws {
        let d = Day(2099, 3, 4)  // Wednesday
        let card = d.firstCard.id
        let habit = try #require(d.store.addTask(categoryID: card, title: "Stretch", mode: .repeating, type: .goal))
        d.store.setGoalTarget(categoryID: card, taskID: habit, target: 1)
        d.store.setGoalStep(categoryID: card, taskID: habit, step: nil, days: 7, period: .day)
        #expect(d.here("Stretch").first?.goalDaysNeeded == 5, "Wed to Sun")
        d.store.setWeekStartsOnSunday(true)
        let task = try #require(d.here("Stretch").first)
        #expect(task.goalOpenWeekdays == [4, 5, 6, 7], "Wed to Sat")
        #expect(task.goalDaysNeeded == 4)
        #expect(!task.goalCounts(weekday: 3) && !task.goalCounts(weekday: 1), "Tuesday and Sunday came before it")
        d.store.setWeekStartsOnSunday(false)
        #expect(d.here("Stretch").first?.goalOpenWeekdays == [1, 4, 5, 6, 7], "and back")
    }

    @Test("A first week saved as a count of days (1.2's earlier builds) reads as those days")
    func legacyCountDecodes() throws {
        let json = #"{"title":"Walk","taskType":"goal","goalTarget":30,"goalPeriod":"day","goalDaysAvailable":5}"#
        let decoder = JSONDecoder()
        decoder.userInfo[.firstWeekday] = Week.monday
        let task = try decoder.decode(ChecklistTask.self, from: Data(json.utf8))
        #expect(task.goalOpenWeekdays == [1, 4, 5, 6, 7])
        let encoded = String(decoding: try JSONEncoder().encode(task), as: UTF8.self)
        #expect(!encoded.contains("goalDaysAvailable"))
    }

    // MARK: 6. A limit with nothing logged

    @Test("Last Week calls a limit over only when it went over (Nadia's screen time)")
    func limitOverOnlyWhenOver() {
        var limit = ChecklistTask(title: "Screen time", mode: .repeating, taskType: .goal)
        limit.goalTarget = 120
        limit.goalUnitKind = .time
        limit.goalPeriod = .day
        limit.goalDays = 5
        limit.goalLimit = true
        #expect(LastWeekSheet.howFar(limit) == "nothing logged · 0 of 5 days")
        limit.logGoal(60, onWeekday: 2)
        limit.logGoal(90, onWeekday: 3)
        #expect(LastWeekSheet.howFar(limit) == "kept under on 2 of 5 days")
        limit.logGoal(200, onWeekday: 4)
        #expect(LastWeekSheet.howFar(limit).hasPrefix("over · "))
    }

    // MARK: 7. "monthly" and "every month"

    @Test("With a date that repeats, monthly and every month say no mode (Rosa's car payment)")
    func repeatWordsSayNoMode() {
        for text in ["Car payment on the 20th monthly", "Netflix every month on the 3rd", "Electric bill due the 15th every month"] {
            #expect(!TaskTextHints.saysMode(text, dateRepeats: true), "\(text)")
        }
        #expect(TaskTextHints.saysMode("Water plants weekly", dateRepeats: false))
        #expect(TaskTextHints.saysMode("Gym monthly", dateRepeats: false), "with no date, still a cue")
    }

    // MARK: Bills in Smart Add

    @Test("A bill is offered every month, as a deadline; once-only payments aren't")
    func billsAreMonthlyDeadlines() throws {
        for text in ["pay electric bill dec 29th", "Rent on the 1st", "Car payment Jan 20", "Netflix Dec 3", "Pay the water Dec 9",
                     "Mortgage due Jan 1", "Phone bill 12/18"] {
            #expect(TypedDate.isBill(text), "\(text)")
            #expect(TypedDate.repeatIn(text) == .monthly, "\(text)")
        }
        for text in ["Rent a kayak Saturday", "Pay the plumber Dec 3", "Invoice Acme Dec 3", "Dentist Dec 22", "Rental car Dec 20",
                     "Cancel Netflix trial Dec 29", "Spotify gift card for Sam", "Sign up for iCloud"] {
            #expect(!TypedDate.isBill(text), "\(text)")
        }
        #expect(TypedDate.repeatIn("Car insurance premium annual") == .yearly, "a yearly bill says so")
        #expect(TypedDate.repeatIn("Pay rent weekly") == nil, "another schedule said")
        let found = try #require(TypedDate.find(in: "pay electric bill dec 29th", earliest: day(2099, 11, 25), today: day(2099, 11, 25),
                                                calendar: TestClock(2099, 11, 25).calendar))
        #expect(found.isDeadline(in: "pay electric bill dec 29th"))
        let offered = try #require(TypedDate.withRepeat(found, in: "pay electric bill dec 29th", earliest: day(2099, 11, 25), today: day(2099, 11, 25)))
        #expect(offered.day == day(2099, 12, 29))
        #expect(offered.repeats == .monthly)
        #expect(offered.titleWithoutDate.lowercased() == "pay electric bill")
        let rent = try #require(TypedDate.withRepeat(nil, in: "Pay rent on the 1st", earliest: day(2099, 11, 25), today: day(2099, 11, 25)))
        #expect(rent.day == day(2099, 12, 1), "the 1st's next date")
    }

    // MARK: 8. A mode change and a date

    @Test("Made One-Time, a task dated weeks off goes to its date's week, and says so (Nadia's dentist)")
    func oneTimeMovesToItsDate() throws {
        let d = Day(2099, 3, 4)
        let card = d.firstCard.id
        let dentist = try #require(d.store.addTask(categoryID: card, title: "Dentist", mode: .carryOver))
        d.store.setTaskDate(categoryID: card, taskID: dentist, lastDay: day(2099, 3, 25))
        #expect(d.here("Dentist").count == 1, "carrying over until then")
        d.store.updateTaskMode(categoryID: card, taskID: dentist, mode: .oneTime)
        #expect(d.here("Dentist").isEmpty)
        #expect(d.saved(2099, 3, 23)?.categories.flatMap(\.tasks).contains { $0.title == "Dentist" && $0.mode == .oneTime } == true)
        #expect(d.store.addedElsewhere?.weekStart == day(2099, 3, 23))
    }

    // MARK: Rec 2. A date offered on the task's line

    // Since 2026-12-10 a date found is set at once (no Set Date), and one saved offered is set at
    // the next launch (`setSavedOffers`).
    @Test("A date offered and saved is set at the next launch; Set Date sets it, ✕ drops it")
    func offeredDateStays() throws {
        let d = Day(2099, 3, 4)
        let card = d.firstCard.id
        let cardiologist = try #require(d.store.addTask(categoryID: card, title: "Cardiologist Mar 20", mode: .carryOver))
        d.store.offerDate(OfferedDate(day: day(2099, 3, 20), repeats: nil, title: "Cardiologist", typedTitle: "Cardiologist Mar 20",
                                      isDeadline: false, wordsSayMode: false), taskID: cardiologist)
        _ = try #require(d.store.addTask(categoryID: card, title: "Groceries", mode: .carryOver))
        d.relaunch()
        // A date weeks off stays here, carrying over until then (the user's pick (a), 2026-12-09;
        // it went into its date's week, One-Time, until then).
        let kept = try #require(d.here("Cardiologist").first, "a date weeks off: it stays")
        #expect(kept.expiresOn == day(2099, 3, 20) && kept.mode == .carryOver && kept.offeredDate == nil)

        let rent = try #require(d.store.addTask(categoryID: card, title: "Pay rent Apr 1", mode: .carryOver))
        d.store.offerDate(OfferedDate(day: day(2099, 4, 1), repeats: .monthly, title: "Pay rent", typedTitle: "Pay rent Apr 1",
                                      isDeadline: true, wordsSayMode: false), taskID: rent)
        d.store.setOfferedDate(categoryID: card, taskID: rent)
        let paid = try #require(d.here("Pay rent").first)
        #expect(paid.mode == .carryOver && paid.dateRepeat == .monthly && paid.expiresOn == day(2099, 4, 1), "a bill stays in front of you")

        let party = try #require(d.store.addTask(categoryID: card, title: "Party Mar 7", mode: .carryOver))
        d.store.offerDate(OfferedDate(day: day(2099, 3, 7), repeats: nil, title: "Party", typedTitle: "Party Mar 7",
                                      isDeadline: false, wordsSayMode: false), taskID: party)
        d.store.dismissOfferedDate(categoryID: card, taskID: party)
        #expect(d.store.viewedTask(card, party)?.offeredDate == nil)
        #expect(d.store.viewedTask(card, party)?.expiresOn == nil)
    }

    // MARK: Rec 3. A week-start change moving a task says so

    @Test("A week-start change that moves a task out of the week says which, with Show")
    func weekStartMoveIsNoted() throws {
        let d = Day(2099, 3, 4)  // Wednesday, weeks Mon Mar 2 – Sun Mar 8
        let card = d.firstCard.id
        let grandma = try #require(d.store.addTask(categoryID: card, title: "Call grandma", mode: .oneTime))
        d.store.setTaskDay(categoryID: card, taskID: grandma, day: 1)  // Sunday, Mar 8
        d.store.setWeekStartsOnSunday(true)  // Sun Mar 1 – Sat Mar 7: Mar 8 is next week's
        let note = try #require(d.store.stayedNote)
        #expect(note.title.contains("Call grandma"))
        #expect(note.show?.weekStart == day(2099, 3, 8))
    }

    // MARK: Rec 5a. Coming Up

    @Test("Coming Up lists what's dated after this week, soonest first, with a monthly bill's next ones")
    func comingUpLists() throws {
        let d = Day(2099, 3, 4)
        let card = d.firstCard.id
        let dentist = try #require(d.store.addTask(categoryID: card, title: "Dentist", mode: .oneTime))
        d.store.setTaskDate(categoryID: card, taskID: dentist, lastDay: day(2099, 3, 25))
        let bill = try #require(d.store.addTask(categoryID: card, title: "Water bill", mode: .carryOver))
        d.store.setTaskDate(categoryID: card, taskID: bill, lastDay: day(2099, 3, 15), repeats: .monthly)
        let list = d.store.comingUp(after: d.store.selectedWeek!)
        let names = list.map { "\($0.task.title) \($0.task.expiresOn.map { "\($0.month)/\($0.day)" } ?? "")" }
        #expect(names == ["Water bill 3/15", "Dentist 3/25"], "a bill once, at its soonest")
        #expect(list.first { $0.task.title == "Dentist" }?.weekStart == day(2099, 3, 23))
        d.open(2099, 3, 10)
        let later = d.store.comingUp(after: d.store.selectedWeek!)
        #expect(later.first { $0.task.title == "Water bill" }?.task.expiresOn == day(2099, 4, 15), "then the next one")
        #expect(later.first { $0.task.title == "Water bill" }?.weekStart == day(2099, 4, 6), "where it comes back")
    }

    // MARK: Rec 5b. A bill stays until it's paid

    @Test("An unpaid monthly bill carries over, late, until it's checked off; next month's still comes (Rosa)")
    func unpaidBillCarriesOver() throws {
        let d = Day(2099, 3, 4)
        let card = d.firstCard.id
        let bill = try #require(d.store.addTask(categoryID: card, title: "Water bill", mode: .oneTime))
        d.store.setTaskDate(categoryID: card, taskID: bill, lastDay: day(2099, 3, 6), repeats: .monthly)
        d.open(2099, 3, 7)
        let late = try #require(d.here("Water bill").first)
        #expect(late.isPastDue == true && late.mode == .carryOver)
        #expect(late.isOverdue(today: d.store.currentDay))
        d.open(2099, 3, 10)
        let carried = try #require(d.here("Water bill").first { $0.expiresOn == day(2099, 3, 6) })
        #expect(carried.isOverdue(today: d.store.currentDay), "still there next week, late")
        #expect(d.store.weekOverview(for: d.store.selectedWeek!).dates.contains { $0.task.id == carried.id }, "in Dates, late")
        #expect(d.store.weekRollUp()?.leftBehind.contains { $0.task.title == "Water bill" } != true, "not left behind")
        d.store.toggleTask(categoryID: d.firstCard.id, taskID: carried.id)
        d.open(2099, 3, 17)
        #expect(d.here("Water bill").allSatisfy { $0.expiresOn != day(2099, 3, 6) }, "paid: it doesn't carry on")
        d.look(2099, 4, 8)
        #expect(d.here("Water bill").contains { $0.expiresOn == day(2099, 4, 6) }, "April's came, One-Time in its date's week")
    }

    @Test("After weeks away, an unpaid bill is in this week")
    func unpaidBillAfterAGap() throws {
        let d = Day(2099, 3, 4)
        let card = d.firstCard.id
        let bill = try #require(d.store.addTask(categoryID: card, title: "Water bill", mode: .carryOver))
        d.store.setTaskDate(categoryID: card, taskID: bill, lastDay: day(2099, 3, 6), repeats: .monthly)
        d.open(2099, 3, 25)
        #expect(d.here("Water bill").contains { $0.expiresOn == day(2099, 3, 6) && $0.isPastDue == true })
    }

    @Test("A yearly date still runs out: a birthday doesn't carry over")
    func yearlyStillRunsOut() throws {
        let d = Day(2099, 3, 4)
        let card = d.firstCard.id
        let birthday = try #require(d.store.addTask(categoryID: card, title: "Mom's birthday", mode: .oneTime))
        d.store.setTaskDate(categoryID: card, taskID: birthday, lastDay: day(2099, 3, 6), repeats: .yearly)
        d.open(2099, 3, 10)
        #expect(d.here("Mom's birthday").isEmpty)
    }

    // MARK: Rec 5c–d. Steps and today's amount

    @Test("A few things a day step by 1; a Day limit by a quarter; others still do the day")
    func smallerSteps() {
        func dayGoal(_ target: Double, kind: GoalUnitKind = .quantity, limit: Bool = false) -> ChecklistTask {
            var task = ChecklistTask(title: "Goal", mode: .repeating, taskType: .goal)
            task.goalTarget = target
            task.goalUnitKind = kind
            task.goalPeriod = .day
            task.goalLimit = limit ? true : nil
            return task
        }
        #expect(dayGoal(2).goalStepOrAutomatic == 1, "Walt's pills")
        #expect(dayGoal(8).goalStepOrAutomatic == 1, "water")
        #expect(dayGoal(120, kind: .time, limit: true).goalStepOrAutomatic == 30, "Nadia's 2h screen time")
        #expect(dayGoal(30, kind: .time).goalStepOrAutomatic == 30, "a walk still one tap")
        #expect(dayGoal(10000).goalStepOrAutomatic == 10000)
    }

    @Test("A Day goal says today's amount in the current week (Walt: \"it didn't save\")")
    func todaysAmount() {
        var pills = ChecklistTask(title: "Pills", mode: .repeating, taskType: .goal)
        pills.goalTarget = 2
        pills.goalPeriod = .day
        pills.goalDays = 7
        pills.logGoal(1, onWeekday: 4)
        let calendar = TestClock(2099, 3, 4).calendar
        #expect(pills.goalShownFraction(today: day(2099, 3, 4), calendar: calendar) == "1/2 today")
        #expect(pills.goalShownFraction(today: nil, calendar: calendar) == "0/7 days")
    }
}
