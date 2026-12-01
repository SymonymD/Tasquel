//
//  DateRepeatTests.swift
//  TasquelTests
//
//  1.2 step 4: Every Month and Every Year. A repeat changes nothing about the date's rules
//  (a carry-over task stays until its date, a one-time one goes into its date's week); once
//  the date has gone by, the next one comes: a one-time task in its next date's week, a
//  carry-over one a week (Every Month) or a month (Every Year) ahead of its next date
//  (`docs/plans/2026-11-17-release-1.2.md`; the user, 2026-11-22). The whole story over weeks,
//  months and years is in `DateRepeatScenarioTests`.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
private func makeIsolatedStore(clock: TestClock, directory: URL? = nil) -> ChecklistStore {
    let directory = directory ?? {
        let url = FileManager.default.temporaryDirectory.appending(path: "DateRepeatTests-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()
    let defaults = UserDefaults(suiteName: "DateRepeatTests-\(UUID().uuidString)")!
    return ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
}

private func day(_ year: Int, _ month: Int, _ day: Int) -> DayKey { DayKey(year: year, month: month, day: day) }

@MainActor
struct DateRepeatTests {

    // MARK: The next date

    @Test("Every Month: a month later, the 29th–31st on a shorter month's last day, then back")
    func monthlyNext() {
        #expect(DateRepeat.monthly.next(after: day(2099, 1, 15), day: 15) == day(2099, 2, 15))
        #expect(DateRepeat.monthly.next(after: day(2099, 12, 1), day: 1) == day(2100, 1, 1), "over the year's end")
        #expect(DateRepeat.monthly.next(after: day(2099, 1, 31), day: 31) == day(2099, 2, 28))
        #expect(DateRepeat.monthly.next(after: day(2099, 2, 28), day: 31) == day(2099, 3, 31), "back to the 31st")
        #expect(DateRepeat.monthly.next(after: day(2099, 3, 31), day: 31) == day(2099, 4, 30))
        #expect(DateRepeat.monthly.next(after: day(2096, 1, 30), day: 30) == day(2096, 2, 29), "a leap year's February")
    }

    @Test("Every Year: a year later; Feb 29 is Feb 28 in other years, and Feb 29 again in a leap year")
    func yearlyNext() {
        #expect(DateRepeat.yearly.next(after: day(2099, 3, 14), day: 14) == day(2100, 3, 14))
        #expect(DateRepeat.yearly.next(after: day(2096, 2, 29), day: 29) == day(2097, 2, 28))
        #expect(DateRepeat.yearly.next(after: day(2099, 2, 28), day: 29) == day(2100, 2, 28), "2100 isn't a leap year")
        #expect(DateRepeat.yearly.next(after: day(2103, 2, 28), day: 29) == day(2104, 2, 29))
    }

    @Test("Months the app wasn't opened in are skipped: the next date is the first not yet past")
    func skipsMissedDates() {
        #expect(DateRepeat.monthly.next(after: day(2099, 1, 1), day: 1, onOrAfter: day(2099, 5, 20)) == day(2099, 6, 1))
        #expect(DateRepeat.monthly.next(after: day(2099, 1, 1), day: 1, onOrAfter: day(2099, 6, 1)) == day(2099, 6, 1), "today counts")
        #expect(DateRepeat.yearly.next(after: day(2095, 3, 14), day: 14, onOrAfter: day(2099, 3, 15)) == day(2100, 3, 14))
    }

    // MARK: Setting it

    @Test("A repeat keeps the task's mode: carry-over stays here until its date, one-time goes into its date's week")
    func settingKeepsTheMode() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        let rent = try #require(store.addTask(categoryID: card.id, title: "Rent", mode: .carryOver))
        let first = day(2099, 3, 31)
        store.setTaskDate(categoryID: card.id, taskID: rent, lastDay: first, repeats: .monthly)
        let here = try #require(store.viewedTask(card.id, rent), "it stays in front of you until its date")
        #expect(here.mode == .carryOver)
        #expect(here.dateRepeat == .monthly)
        #expect(here.dateRepeatDay == 31)
        #expect(here.expiresOn == first)

        let dentist = try #require(store.addTask(categoryID: card.id, title: "Dentist", mode: .oneTime))
        store.setTaskDate(categoryID: card.id, taskID: dentist, lastDay: day(2099, 4, 14), repeats: .yearly)
        #expect(store.viewedTask(card.id, dentist) == nil, "a one-time task goes to its date's week, as without the repeat")
        let moved = try #require(store.weeks.first { $0.startDay == store.weekOfDate(day(2099, 4, 14)) }?
            .categories.first { $0.name == card.name }?.tasks.first { $0.title == "Dentist" })
        #expect(moved.mode == .oneTime)
        #expect(moved.dateRepeat == .yearly)
    }

    @Test("A date this week can repeat too; another mode keeps it; taking the date away, or a whole week, ends it")
    func endingTheRepeat() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        func task(_ id: UUID) -> ChecklistTask { store.viewedTask(card.id, id)! }
        let bill = try #require(store.addTask(categoryID: card.id, title: "Phone bill", mode: .oneTime))
        store.setTaskDate(categoryID: card.id, taskID: bill, lastDay: day(2099, 3, 6), repeats: .monthly)
        #expect(task(bill).dateRepeat == .monthly)
        #expect(task(bill).mode == .oneTime)

        store.updateTaskMode(categoryID: card.id, taskID: bill, mode: .carryOver)
        #expect(task(bill).dateRepeat == .monthly, "the mode and the repeat are separate choices")

        store.setTaskDate(categoryID: card.id, taskID: bill, lastDay: day(2099, 3, 6), repeats: .yearly)
        #expect(task(bill).dateRepeat == .yearly, "only the repeat changed, and it's kept")
        store.setTaskExpiry(categoryID: card.id, taskID: bill, lastDay: nil)
        #expect(task(bill).dateRepeat == nil, "no date, no repeat")

        store.setTaskDate(categoryID: card.id, taskID: bill, lastDay: day(2099, 3, 7), wholeWeek: true, repeats: .monthly)
        #expect(task(bill).dateRepeat == nil, "a whole week doesn't repeat by month")
    }

    @Test("A new task added with a date that repeats follows the date's rules for its mode")
    func newTaskRepeats() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        var parsed = ParsedTask(title: "Mom's birthday", mode: .oneTime)
        parsed.lastDay = day(2099, 5, 14)
        parsed.dateRepeat = .yearly
        let placed = try #require(store.placeParsedTask(parsed, categoryID: card.id))
        #expect(placed.weekStart == store.weekOfDate(day(2099, 5, 14)), "one-time: its date's week")
        let task = try #require(store.weeks.first { $0.startDay == placed.weekStart }?
            .categories.first { $0.name == card.name }?.tasks.first { $0.id == placed.id })
        #expect(task.mode == .oneTime)
        #expect(task.dateRepeat == .yearly)
        #expect(task.dateRepeatDay == 14)

        var rent = ParsedTask(title: "Rent", mode: .carryOver)
        rent.lastDay = day(2099, 4, 1)
        rent.dateRepeat = .monthly
        let kept = try #require(store.placeParsedTask(rent, categoryID: card.id))
        #expect(kept.weekStart == store.selectedWeek!.startDay, "carry-over: here until its date")
        #expect(store.viewedTask(card.id, kept.id)?.dateRepeat == .monthly)
    }

    // MARK: When the date goes by

    @Test("Once its date has gone by, a new one, unchecked, goes into the week of the next date; the old one stops repeating")
    func placesTheNextOne() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        let rent = try #require(store.addTask(categoryID: card.id, title: "Rent", mode: .oneTime))
        store.setTaskDate(categoryID: card.id, taskID: rent, lastDay: day(2099, 3, 5), repeats: .monthly)
        store.toggleTask(categoryID: card.id, taskID: rent)

        clock.now = clock.calendar.date(byAdding: .day, value: 2, to: clock.now)!  // Fri Mar 6
        store.navigateToDate(clock.now)

        #expect(store.viewedTask(card.id, rent)?.dateRepeat == nil, "still here, checked, until the week ends; no longer repeating")
        let april = try #require(store.weeks.first { $0.startDay == store.weekOfDate(day(2099, 4, 5)) })
        let next = try #require(april.categories.first { $0.name == card.name }?.tasks.first { $0.title == "Rent" })
        #expect(next.expiresOn == day(2099, 4, 5))
        #expect(next.isCompleted == false)
        #expect(next.dateRepeat == .monthly)
        #expect(next.mode == .oneTime)
        #expect(next.dayOfWeek == store.calendar.component(.weekday, from: day(2099, 4, 5).date(in: store.calendar)))
        #expect(next.id != rent)

        // Only once: opening the app again doesn't add a second.
        store.navigateToDate(clock.now)
        store.removeExpiredTasks()
        let rents = store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.filter { $0.title == "Rent" && $0.expiresOn == day(2099, 4, 5) }
        #expect(rents.count == 1)
    }

    @Test("A week that came and went unopened keeps its task as history, no longer repeating; a paid bill's first missed date comes back late; the next is the first date not past")
    func pastWeekKeepsHistory() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        let thisWeek = store.selectedWeek!.startDay
        let bills = try #require(store.addTask(categoryID: card.id, title: "Bills", mode: .oneTime, type: .list))
        _ = store.addSubtask(categoryID: card.id, taskID: bills, title: "Water")
        store.setTaskDate(categoryID: card.id, taskID: bills, lastDay: day(2099, 3, 6), repeats: .monthly)
        let item = try #require(store.viewedTask(card.id, bills)?.subtasks.first)
        store.toggleSubtask(categoryID: card.id, taskID: bills, subtaskID: item.id)

        // Away until mid-May: April's and May's dates went by too.
        clock.now = clock.calendar.date(from: DateComponents(year: 2099, month: 5, day: 12, hour: 12))!
        store.navigateToDate(clock.now)

        let old = try #require(store.weeks.first { $0.startDay == thisWeek }?
            .categories.first { $0.name == card.name }?.tasks.first { $0.id == bills })
        #expect(old.dateRepeat == nil, "history: it stays, and doesn't repeat again")
        let all = store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.filter { $0.title == "Bills" }
        // (The late one carries over, so later saved weeks have copies of it too.)
        #expect(Set(all.compactMap(\.expiresOn)) == [day(2099, 3, 6), day(2099, 4, 6), day(2099, 6, 6)],
                "March's, April's late, and June's (May's is skipped)")
        // A bill paid, then a month away: its next one comes back, late (1.3, the 1.2 logic test's 1).
        let late = try #require(store.selectedWeek?.categories.first { $0.name == card.name }?.tasks.first { $0.title == "Bills" })
        #expect(late.expiresOn == day(2099, 4, 6) && late.isPastDue == true && late.mode == .carryOver, "April's, late, carrying over")
        #expect(late.dateRepeat == nil, "the late one doesn't repeat: the next one does")
        let next = try #require(all.first { $0.expiresOn == day(2099, 6, 6) })
        #expect(next.expiresOn == day(2099, 6, 6))
        #expect(next.dateRepeat == .monthly)
        #expect(next.subtasks.allSatisfy { !$0.isCompleted }, "next month's items are all to do")
    }

    @Test("A goal that repeats by its date starts from zero")
    func goalStartsFromZero() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        let save = try #require(store.addTask(categoryID: card.id, title: "Savings", mode: .oneTime, type: .goal))
        store.setGoalTarget(categoryID: card.id, taskID: save, target: 300, kind: .custom, unit: "dollars")
        store.updateGoalProgress(categoryID: card.id, taskID: save, progress: 120)
        store.setTaskDate(categoryID: card.id, taskID: save, lastDay: day(2099, 3, 4), repeats: .monthly)
        clock.now = clock.calendar.date(byAdding: .day, value: 1, to: clock.now)!
        store.navigateToDate(clock.now)
        let next = try #require(store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.title == "Savings" && $0.id != save })
        #expect(next.goalProgress == 0)
        #expect(next.goalTarget == 300)
    }

    // MARK: Smart Add's words

    @Test("Smart Add reads Every Month or Every Year from the words", arguments: [
        ("Pay rent every month", DateRepeat?.some(.monthly)),
        ("Phone bill monthly", .monthly),
        ("Rent on the 1st of each month", .monthly),
        ("Mom's birthday", .yearly),
        ("Our anniversary", .yearly),
        ("Renew the car registration every year", .yearly),
        ("Dentist checkup annually", .yearly),
        ("Plan Sam's birthday party", nil),
        ("Buy birthday gift", nil),
        ("Read 2 books a month", nil),
        ("Call grandma", nil),
    ])
    func repeatWords(text: String, repeats: DateRepeat?) {
        #expect(TypedDate.repeatIn(text) == repeats)
    }

    @Test("A date typed with a repeat offers both, the repeat words out of the name; a birthday keeps its name")
    func typedDateWithRepeat() throws {
        let today = day(2099, 3, 4)
        let calendar = Calendar.weekDates()
        let birthday = try #require(TypedDate.withRepeat(
            TypedDate.find(in: "Mom's birthday May 14", earliest: today, today: today, calendar: calendar),
            in: "Mom's birthday May 14", earliest: today, today: today))
        #expect(birthday.day == day(2099, 5, 14))
        #expect(birthday.repeats == .yearly)
        #expect(birthday.titleWithoutDate == "Mom's birthday")

        let bill = try #require(TypedDate.withRepeat(
            TypedDate.find(in: "Pay water bill 3/20 every month", earliest: today, today: today, calendar: calendar, locale: Locale(identifier: "en_US")),
            in: "Pay water bill 3/20 every month", earliest: today, today: today))
        #expect(bill.repeats == .monthly)
        #expect(bill.titleWithoutDate == "Pay water bill")

        let plain = TypedDate.withRepeat(
            TypedDate.find(in: "Dentist May 14", earliest: today, today: today, calendar: calendar),
            in: "Dentist May 14", earliest: today, today: today)
        #expect(plain?.repeats == nil, "a date alone doesn't repeat")
    }

    @Test("\"Every month\" with a day of the month and no date written: that day's next date", arguments: [
        ("Pay rent on the 1st of every month", 2099, 4, 1, "Pay rent"),
        ("Rent monthly on the 15th", 2099, 3, 15, "Rent"),
        ("Credit card every month on the 4th", 2099, 3, 4, "Credit card"),
        ("Car payment the 31st every month", 2099, 3, 31, "Car payment"),
    ] as [(String, Int, Int, Int, String)])
    func dayOfMonth(text: String, year: Int, month: Int, dayOfMonth: Int, title: String) throws {
        let today = day(2099, 3, 4)
        let found = try #require(TypedDate.withRepeat(nil, in: text, earliest: today, today: today))
        #expect(found.day == day(year, month, dayOfMonth))
        #expect(found.repeats == .monthly)
        #expect(found.titleWithoutDate == title)
    }

    @Test("A day of the month without \"every month\" isn't a date")
    func dayOfMonthAlone() {
        let today = day(2099, 3, 4)
        #expect(TypedDate.withRepeat(nil, in: "Finish on the 15th", earliest: today, today: today) == nil)
        #expect(TypedDate.withRepeat(nil, in: "Read 4 books monthly", earliest: today, today: today) == nil, "no day of the month")
    }

    @Test("Saved and loaded again, a task keeps its repeat; older files without one load as before")
    func savesAndLoads() throws {
        let clock = TestClock(2099, 3, 4)
        let directory = FileManager.default.temporaryDirectory.appending(path: "DateRepeatTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = makeIsolatedStore(clock: clock, directory: directory)
        let card = store.selectedWeek!.categories[0]
        let bill = try #require(store.addTask(categoryID: card.id, title: "Phone bill", mode: .oneTime))
        store.setTaskDate(categoryID: card.id, taskID: bill, lastDay: day(2099, 3, 6), repeats: .monthly)
        let reloaded = makeIsolatedStore(clock: clock, directory: directory)
        let task = try #require(reloaded.selectedWeek?.categories.flatMap(\.tasks).first { $0.id == bill })
        #expect(task.dateRepeat == .monthly)
        #expect(task.dateRepeatDay == 6)

        let old = #"{"title":"Old","mode":"oneTime","expiresOn":"2099-03-06","dateRepeat":"fortnightly","dateRepeatDay":40}"#
        let decoded = try JSONDecoder().decode(ChecklistTask.self, from: Data(old.utf8))
        #expect(decoded.dateRepeat == nil, "an unknown repeat reads as none")
        #expect(decoded.dateRepeatDay == nil)
        #expect(decoded.expiresOn == day(2099, 3, 6))
    }
}
