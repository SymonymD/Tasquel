//
//  MonthlyWeekdayTests.swift
//  TasquelTests
//
//  Every Month on its weekday (the 2nd Saturday, the last Friday): the model.
//  `docs/plans/2026-12-09-monthly-weekday-design.md`.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct MonthlyWeekdayTests {
    private let cal = Calendar.weekDates(in: TimeZone(identifier: "UTC")!)

    private func weekdayTask(_ date: DayKey, week: Int?) -> ChecklistTask {
        var task = ChecklistTask(title: "Market")
        task.expiresOn = date
        task.dateRepeat = .monthlyWeekday
        task.dateRepeatWeek = week
        return task
    }

    @Test func weekOfMonthByDay() {
        #expect(DateRepeat.weekOfMonth(DayKey(year: 2026, month: 12, day: 5)) == 1)
        #expect(DateRepeat.weekOfMonth(DayKey(year: 2026, month: 12, day: 14)) == 2)
        #expect(DateRepeat.weekOfMonth(DayKey(year: 2026, month: 12, day: 28)) == 4)
        #expect(DateRepeat.weekOfMonth(DayKey(year: 2026, month: 12, day: 29)) == -1)
    }

    @Test func lastOfItsWeekday() {
        #expect(DateRepeat.isLastOfItsWeekday(DayKey(year: 2026, month: 12, day: 26), calendar: cal))
        #expect(!DateRepeat.isLastOfItsWeekday(DayKey(year: 2026, month: 12, day: 24), calendar: cal))
    }

    @Test func nextWeekdayOfMonth() {
        let r = DateRepeat.monthlyWeekday
        #expect(r.next(after: DayKey(year: 2026, month: 12, day: 12), day: 12, week: 2) == DayKey(year: 2027, month: 1, day: 9))
        #expect(r.next(after: DayKey(year: 2026, month: 12, day: 26), day: 26, week: -1) == DayKey(year: 2027, month: 1, day: 30))
        #expect(r.next(after: DayKey(year: 2026, month: 12, day: 24), day: 24, week: 4) == DayKey(year: 2027, month: 1, day: 28))
        #expect(r.next(after: DayKey(year: 2028, month: 1, day: 25), day: 25, week: -1) == DayKey(year: 2028, month: 2, day: 29))
        #expect(r.next(after: DayKey(year: 2027, month: 1, day: 26), day: 26, week: -1) == DayKey(year: 2027, month: 2, day: 23))
        #expect(r.next(after: DayKey(year: 2026, month: 12, day: 29), day: 29, week: -1) == DayKey(year: 2027, month: 1, day: 26))
    }

    @Test func nextOnOrAfterSkipsMonths() {
        let r = DateRepeat.monthlyWeekday
        let next = r.next(after: DayKey(year: 2026, month: 12, day: 12), day: 12, week: 2,
                          onOrAfter: DayKey(year: 2027, month: 3, day: 1))
        #expect(next == DayKey(year: 2027, month: 3, day: 13))
    }

    @Test func taskNextRepeatDate() {
        let task = weekdayTask(DayKey(year: 2026, month: 12, day: 12), week: 2)
        #expect(task.nextRepeatDate(after: DayKey(year: 2026, month: 12, day: 12)) == DayKey(year: 2027, month: 1, day: 9))
        #expect(task.nextRepeatDate(onOrAfter: DayKey(year: 2027, month: 2, day: 1)) == DayKey(year: 2027, month: 2, day: 13))
    }

    @Test func weekKeptThroughSaveAndLoad() throws {
        let task = weekdayTask(DayKey(year: 2026, month: 12, day: 12), week: 2)
        let data = try JSONEncoder().encode(task)
        let back = try JSONDecoder().decode(ChecklistTask.self, from: data)
        #expect(back.dateRepeat == .monthlyWeekday)
        #expect(back.dateRepeatWeek == 2)

        var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        json["dateRepeatWeek"] = 7
        let bad = try JSONDecoder().decode(ChecklistTask.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(bad.dateRepeatWeek == nil)
        json.removeValue(forKey: "dateRepeatWeek")
        let none = try JSONDecoder().decode(ChecklistTask.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(none.dateRepeatWeek == nil)
    }

    @Test func copiesKeepTheWeek() {
        let source = weekdayTask(DayKey(year: 2026, month: 12, day: 12), week: 2)
        var copy = ChecklistTask(title: "Market")
        copy.takeExpiry(from: source)
        #expect(copy.dateRepeatWeek == 2)
    }

    @Test func wordsAndMark() {
        let second = weekdayTask(DayKey(year: 2026, month: 12, day: 12), week: 2)
        #expect(second.repeatWords == "every month on the second Saturday")
        #expect(second.dateRepeat?.closedLabel(on: second.expiresOn, week: second.dateRepeatWeek) == "Every 2nd Sat")
        let last = weekdayTask(DayKey(year: 2026, month: 12, day: 25), week: -1)
        #expect(last.repeatWords == "every month on the last Friday")
        #expect(last.dateRepeat?.closedLabel(on: last.expiresOn, week: last.dateRepeatWeek) == "Every last Fri")
        var plain = ChecklistTask(title: "Rent")
        plain.expiresOn = DayKey(year: 2026, month: 12, day: 1)
        plain.dateRepeat = .monthly
        #expect(plain.repeatWords == "every month")
    }

    @Test("The calendar's words: the menu's items, the closed menu's, the summary's (Task 6)")
    func calendarWords() {
        let dec12 = DayKey(year: 2026, month: 12, day: 12)
        let dec26 = DayKey(year: 2026, month: 12, day: 26)
        #expect(DateRepeat.monthly.menuLabel(on: dec12, week: nil) == "Every Month (on the 12th)")
        #expect(DateRepeat.monthly.menuLabel(on: DayKey(year: 2026, month: 12, day: 1), week: nil) == "Every Month (on the 1st)")
        #expect(DateRepeat.monthlyWeekday.menuLabel(on: dec12, week: 2) == "Every Month (on the 2nd Saturday)")
        #expect(DateRepeat.monthlyWeekday.menuLabel(on: dec26, week: -1) == "Every Month (on the last Saturday)")
        #expect(DateRepeat.yearly.menuLabel(on: dec12, week: nil) == "Every Year")
        #expect(DateRepeat.everyTwoWeeks.menuLabel(on: dec12, week: nil) == "Every 2 Weeks")
        #expect(DateRepeat.monthlyWeekday.closedLabel(on: dec12, week: 2) == "Every 2nd Sat")
        #expect(DateRepeat.monthlyWeekday.closedLabel(on: DayKey(year: 2026, month: 12, day: 25), week: -1) == "Every last Fri")
        #expect(DateRepeat.monthly.closedLabel(on: dec12, week: nil) == "Every Month")
        #expect(DateRepeat.yearly.closedLabel(on: dec12, week: nil) == "Every Year")
        // The summary and the options' hint on one line (the Task 6 review: "the 2nd Saturday of
        // every month" took a second line on a 17 Pro and cut the month's last week off).
        #expect(DateRepeat.monthlyWeekday.summaryWords(on: dec12, week: 2) == "every 2nd Saturday")
        #expect(DateRepeat.monthlyWeekday.summaryWords(on: dec26, week: -1) == "every last Saturday")
        #expect(DateRepeat.monthly.summaryWords(on: dec12, week: nil) == "every month")
        #expect(DateRepeat.yearly.summaryWords(on: dec12, week: nil) == "every year")
        let calendar = Calendar.weekDates()
        #expect(ExpiryPicker.summary(picked: dec12, wholeWeek: false, repeats: .monthlyWeekday, repeatWeek: 2, lateSince: nil,
                                     calendar: calendar) == "Sat, Dec 12, then every 2nd Saturday")
        #expect(ExpiryPicker.summary(picked: dec26, wholeWeek: false, repeats: .monthlyWeekday, repeatWeek: -1, lateSince: nil,
                                     calendar: calendar) == "Sat, Dec 26, then every last Saturday")
        #expect(ExpiryPicker.summary(picked: dec12, wholeWeek: false, repeats: .monthly, lateSince: nil,
                                     calendar: calendar) == "Sat, Dec 12, then every month")
        #expect(ExpiryPicker.summary(picked: dec12, wholeWeek: false, repeats: .yearly, lateSince: nil,
                                     calendar: calendar) == "Sat, Dec 12, then every year")
        // VoiceOver keeps the full words.
        #expect(ExpiryPicker.summary(picked: dec12, wholeWeek: false, repeats: .monthlyWeekday, repeatWeek: 2, lateSince: nil,
                                     calendar: calendar, spoken: true) == "Sat, Dec 12, then every month on the second Saturday")
        #expect(ExpiryPicker.summary(picked: dec12, wholeWeek: false, repeats: .monthly, lateSince: nil,
                                     calendar: calendar, spoken: true) == "Sat, Dec 12, then every month")

        // The options' hint, the same words.
        let options = TaskOptionsPicker(type: .checkbox, mode: .carryOver, theme: .system, rc: .green,
                                        onSelectType: { _ in }, onSelectMode: { _ in },
                                        date: dec26, dateRepeat: .monthlyWeekday, dateRepeatWeek: -1,
                                        onSelectDate: { _, _, _, _ in })
        #expect(options.hint == "Sat, Dec 26, then every last Saturday")
        #expect(options.spokenHint == "Sat, Dec 26, then every month on the last Saturday")
        #expect(options.hintIsOneLine)
        let monthly = TaskOptionsPicker(type: .checkbox, mode: .carryOver, theme: .system, rc: .green,
                                        onSelectType: { _ in }, onSelectMode: { _ in },
                                        date: dec12, dateRepeat: .monthly, onSelectDate: { _, _, _, _ in })
        #expect(monthly.hint == "Sat, Dec 12, then every month")
        #expect(monthly.spokenHint == monthly.hint)
        #expect(!monthly.hintIsOneLine, "as it was")
    }

    /// A rent set for the 31st is dated Nov 30 in November (`DateRepeat.clamped`) and still
    /// repeats on the 31st (`dateRepeatDay`): its menu said "on the 30th" (the final review,
    /// 2026-12-10).
    @Test("The menu's Every Month says the day the repeat was set for, on the date it has")
    func menuSaysTheSavedDay() {
        let nov30 = DayKey(year: 2026, month: 11, day: 30)
        #expect(DateRepeat.monthly.menuLabel(on: nov30, week: nil, day: 31) == "Every Month (on the 31st)")
        #expect(DateRepeat.monthly.menuLabel(on: nov30, week: nil, day: nil) == "Every Month (on the 30th)")
        #expect(DateRepeat.monthlyWeekday.menuLabel(on: DayKey(year: 2026, month: 12, day: 12), week: 2, day: 31)
                == "Every Month (on the 2nd Saturday)", "a weekday's isn't by its day")
        // The calendar: the saved day while the date picked is the task's own and it repeats by it.
        #expect(ExpiryPicker.monthlyItemLabel(picked: nov30, current: nov30, currentRepeat: .monthly, currentRepeatDay: 31)
                == "Every Month (on the 31st)")
        #expect(ExpiryPicker.monthlyItemLabel(picked: DayKey(year: 2026, month: 12, day: 15), current: nov30,
                                              currentRepeat: .monthly, currentRepeatDay: 31)
                == "Every Month (on the 15th)", "another date: its own day")
        #expect(ExpiryPicker.monthlyItemLabel(picked: nov30, current: nov30, currentRepeat: .yearly, currentRepeatDay: 31)
                == "Every Month (on the 30th)", "Set saves the date's own day for a kind newly picked")
        #expect(ExpiryPicker.monthlyItemLabel(picked: nov30, current: nil, currentRepeat: nil, currentRepeatDay: nil)
                == "Every Month (on the 30th)")
    }

    @Test("A new date: a weekday's place follows it, the last only where the new date is the last")
    func placeFollowsTheDate() {
        #expect(DateRepeat.week(following: -1, to: DayKey(year: 2026, month: 12, day: 26)) == -1, "the 4th and the last")
        #expect(DateRepeat.week(following: -1, to: DayKey(year: 2026, month: 12, day: 19)) == 3)
        #expect(DateRepeat.week(following: 2, to: DayKey(year: 2026, month: 12, day: 26)) == 4)
        #expect(DateRepeat.week(following: 2, to: DayKey(year: 2026, month: 12, day: 30)) == -1, "a fifth is the last")
        #expect(DateRepeat.week(following: nil, to: DayKey(year: 2026, month: 12, day: 3)) == 1)
    }

    @Test("Hide Until's default by kind: what no choice saved reads as")
    func hideUntilDefault() {
        #expect(RepeatShows.defaultChoice(for: .monthly) == .weekBefore)
        #expect(RepeatShows.defaultChoice(for: .monthlyWeekday) == .weekBefore)
        #expect(RepeatShows.defaultChoice(for: .yearly) == .monthBefore)
        #expect(RepeatShows.defaultChoice(for: .everyTwoWeeks) == nil)
        // The same as the kind's own rule (`comesBack(before:shows: nil)`).
        let jan15 = DayKey(year: 2027, month: 1, day: 15)
        for kind in [DateRepeat.monthly, .monthlyWeekday, .yearly] {
            #expect(kind.comesBack(before: jan15, shows: RepeatShows.defaultChoice(for: kind)) == kind.comesBack(before: jan15, shows: nil))
        }
    }
}

// MARK: - The store: one way to a next date, everywhere

/// A store on a test clock, opened on the days a person would (as `DateRepeatScenarioTests`'
/// scenario, whose helper is private to its file).
@MainActor
private final class WeekdayScenario {
    let clock: TestClock
    private(set) var store: ChecklistStore
    let cardName: String
    private let directory: URL
    private let defaults: UserDefaults

    init(_ year: Int, _ month: Int, _ day: Int) {
        clock = TestClock(year, month, day)
        directory = FileManager.default.temporaryDirectory.appending(path: "MonthlyWeekdayTests-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defaults = UserDefaults(suiteName: "MonthlyWeekdayTests-\(UUID().uuidString)")!
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
        cardName = store.selectedWeek!.categories[0].name
    }

    /// What this build adds to a saved task that 1.2 doesn't know: the weekday's place, and
    /// (later in the plan) Hide Until and its question.
    static let newIn13: Set<String> = ["dateRepeatWeek", "dateRepeatShows", "asksHideUntil"]

    /// The app launched again on its files, as another version wrote them: `keys` taken out
    /// of checklist.json, and `replacing` swapped in its text.
    func relaunch(stripping keys: Set<String> = [], replacing: (String, String)? = nil) throws {
        func strip(_ value: Any) -> Any {
            if let object = value as? [String: Any] { return object.filter { !keys.contains($0.key) }.mapValues(strip) }
            if let array = value as? [Any] { return array.map(strip) }
            return value
        }
        let file = directory.appending(path: "checklist.json")
        let stripped = strip(try JSONSerialization.jsonObject(with: Data(contentsOf: file)))
        var text = try #require(String(data: JSONSerialization.data(withJSONObject: stripped, options: [.prettyPrinted]), encoding: .utf8))
        if let (old, new) = replacing {
            #expect(text.contains(old))
            text = text.replacingOccurrences(of: old, with: new)
        }
        try text.write(to: file, atomically: true, encoding: .utf8)
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
        #expect(store.persistenceError == nil, "it loads")
    }

    var savedText: String { (try? String(contentsOf: directory.appending(path: "checklist.json"), encoding: .utf8)) ?? "" }

    var cardID: UUID { store.selectedWeek!.categories.first { $0.name == cardName }!.id }

    /// The app opened at noon that day: this week on screen.
    func open(_ year: Int, _ month: Int, _ day: Int) {
        clock.now = clock.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
        store.navigateToDate(clock.now)
    }

    /// Another week on the screen, the clock where it is (Go to Week).
    func look(_ year: Int, _ month: Int, _ day: Int) {
        store.navigateToDate(clock.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!)
    }

    /// The week on screen's tasks of that name in the card.
    func here(_ title: String) -> [ChecklistTask] {
        store.selectedWeek!.categories.first { $0.name == cardName }?.tasks.filter { $0.title == title } ?? []
    }

    /// Every saved week's tasks of that name, oldest week first.
    func everywhere(_ title: String) -> [(week: DayKey, task: ChecklistTask)] {
        store.weeks.sorted { $0.startDay < $1.startDay }.flatMap { week in
            week.categories.flatMap(\.tasks).filter { $0.title == title }.map { (week.startDay, $0) }
        }
    }

    /// The saved ones still to come, dated today or later, each date once (a task and its
    /// carried copies are one), soonest first.
    func upcoming(_ title: String) -> [(week: DayKey, task: ChecklistTask)] {
        everywhere(title).filter { ($0.task.expiresOn ?? DayKey(year: 1, month: 1, day: 1)) >= store.currentDay }
            .reduce(into: []) { found, item in
                if !found.contains(where: { $0.task.expiresOn == item.task.expiresOn }) { found.append(item) }
            }
            .sorted { ($0.task.expiresOn ?? $0.week) < ($1.task.expiresOn ?? $1.week) }
    }

    /// A task of the card dated `date`, repeating every month on its weekday's `week`th place.
    func add(_ title: String, _ mode: TaskMode, on date: DayKey, week: Int?, type: TaskType = .checkbox) throws -> UUID {
        let id = try #require(store.addTask(categoryID: cardID, title: title, mode: mode, type: type))
        if type == .goal { store.setGoalTarget(categoryID: cardID, taskID: id, target: 20, kind: .custom, unit: "km") }
        store.setTaskDate(categoryID: cardID, taskID: id, lastDay: date, repeats: .monthlyWeekday, repeatWeek: week)
        return id
    }
}

private func dk(_ year: Int, _ month: Int, _ day: Int) -> DayKey { DayKey(year: year, month: month, day: day) }

/// Every part of the store finds a weekday repeat's next date the one way
/// (`ChecklistTask.nextRepeatDate`), and every place that sets, copies or clears
/// `dateRepeatDay` does the same to `dateRepeatWeek`. Thursday, Dec 10, 2026, weeks from
/// Monday: the 2nd Thursday, so January's is Jan 14 (by the day of the month it'd be Jan 10).
@MainActor
struct MonthlyWeekdayStoreTests {

    @Test("Its next one is on its weekday next month: carry-over a week before, one-time in its date's week")
    func nextOnePlacedOnItsWeekday() throws {
        let s = WeekdayScenario(2026, 12, 10)
        _ = try s.add("Book club", .carryOver, on: dk(2026, 12, 10), week: 2)
        let pottery = try s.add("Pottery", .oneTime, on: dk(2026, 12, 10), week: 2)
        s.store.toggleTask(categoryID: s.cardID, taskID: pottery)
        #expect(s.here("Book club").first?.dateRepeatWeek == 2, "set with the date")

        s.open(2026, 12, 11)
        let next = try #require(s.upcoming("Book club").first)
        #expect(next.task.expiresOn == dk(2027, 1, 14), "the 2nd Thursday, not Jan 10")
        #expect(next.week == dk(2027, 1, 4), "a week before it")
        #expect(next.task.dateRepeat == .monthlyWeekday)
        #expect(next.task.dateRepeatWeek == 2)
        let once = try #require(s.upcoming("Pottery").first)
        #expect(once.task.expiresOn == dk(2027, 1, 14))
        #expect(once.week == dk(2027, 1, 11), "one-time: in its date's week")
        #expect(once.task.dateRepeatWeek == 2)
        #expect(s.everywhere("Book club").filter { $0.task.expiresOn == dk(2026, 12, 10) }
                    .allSatisfy { $0.task.dateRepeat == nil && $0.task.dateRepeatWeek == nil },
                "the one gone by stops repeating, its week cleared with it")
    }

    @Test("A later week shows the next one ahead, on its weekday")
    func laterWeekShowsItAhead() throws {
        let s = WeekdayScenario(2026, 12, 10)
        _ = try s.add("Book club", .carryOver, on: dk(2026, 12, 10), week: 2)
        s.look(2027, 1, 6)
        let ahead = try #require(s.here("Book club").first { $0.expiresOn == dk(2027, 1, 14) })
        #expect(s.store.isForeseen(ahead.id), "shown, not saved")
        #expect(ahead.dateRepeatWeek == 2)
        s.look(2026, 12, 30)
        #expect(!s.here("Book club").contains { $0.expiresOn.map { $0 > dk(2026, 12, 10) } == true },
                "not in the week before (Jan 10's would be)")
    }

    @Test("The drop-down's Later lists it on its weekday")
    func comingUpListsIt() throws {
        let s = WeekdayScenario(2026, 12, 10)
        _ = try s.add("Book club", .carryOver, on: dk(2026, 12, 10), week: 2)
        let later = s.store.comingUp(after: s.store.selectedWeek!)
        let club = try #require(later.first { $0.task.title == "Book club" })
        #expect(club.task.expiresOn == dk(2027, 1, 14))
        #expect(club.weekStart == dk(2027, 1, 4), "where it comes back")
        #expect(!later.contains { $0.task.expiresOn == dk(2027, 1, 10) })
    }

    @Test("Weeks from Sunday: the next one keeps its date and its place")
    func weekStartChangeKeepsIt() throws {
        let s = WeekdayScenario(2026, 12, 10)
        _ = try s.add("Book club", .carryOver, on: dk(2026, 12, 10), week: 2)
        s.open(2026, 12, 11)
        s.store.setWeekStartsOnSunday(true)
        let next = try #require(s.upcoming("Book club").first)
        #expect(next.task.expiresOn == dk(2027, 1, 14))
        #expect(next.task.dateRepeat == .monthlyWeekday)
        #expect(next.task.dateRepeatWeek == 2)
        s.open(2027, 1, 15)
        #expect(s.upcoming("Book club").first?.task.expiresOn == dk(2027, 2, 11), "and February's 2nd Thursday")
    }

    @Test("A bill on its weekday stays, late, until it's paid; the next one still comes")
    func unpaidBillStaysLate() throws {
        let s = WeekdayScenario(2026, 12, 10)
        _ = try s.add("Pay rent", .oneTime, on: dk(2027, 1, 1), week: 1)
        s.open(2027, 1, 2)
        let late = try #require(s.here("Pay rent").first { $0.expiresOn == dk(2027, 1, 1) })
        #expect(late.isPastDue == true, "an Every Month bill, either kind")
        #expect(late.mode == .carryOver)
        #expect(late.isOverdue(today: s.store.currentDay))
        let next = try #require(s.upcoming("Pay rent").first)
        #expect(next.task.expiresOn == dk(2027, 2, 5), "the 1st Friday of February")
        #expect(next.task.dateRepeatWeek == 1)
        s.open(2027, 1, 4)
        #expect(s.here("Pay rent").contains { $0.expiresOn == dk(2027, 1, 1) && $0.isPastDue == true }, "carried, late")
    }

    @Test("The reminder ahead is for the next one on its weekday")
    func reminderForTheNextOne() throws {
        let s = WeekdayScenario(2026, 12, 10)
        _ = try s.add("Book club", .carryOver, on: dk(2026, 12, 10), week: 2)
        let reminders = s.store.expiryReminders
        let reminder = try #require(reminders.first { $0.day == dk(2027, 1, 13) }, "\(reminders.map { "\($0.day) \($0.title)" })")
        #expect(reminder.title.hasPrefix("Book club"))
        #expect(reminder.time == ExpiryReminder.defaultTime)
        #expect(!reminders.contains { $0.day == dk(2027, 1, 9) })
    }

    @Test("The Weeks calendar rings the next one")
    func calendarRingsTheNextOne() throws {
        let s = WeekdayScenario(2026, 12, 10)
        _ = try s.add("Book club", .carryOver, on: dk(2026, 12, 10), week: 2)
        #expect(s.store.calendarDates(weekStartingOn: dk(2027, 1, 11)).days.contains(dk(2027, 1, 14)))
        #expect(!s.store.calendarDates(weekStartingOn: dk(2027, 1, 4)).days.contains(dk(2027, 1, 10)))
    }

    @Test("Last Week says when a goal left behind is back, on its weekday")
    func lastWeekSaysBackOnItsWeekday() throws {
        let s = WeekdayScenario(2026, 12, 10)
        // "Run 20 km": a one-time goal of 20 km, not met.
        let run = try s.add("Run", .oneTime, on: dk(2026, 12, 10), week: 2, type: .goal)
        s.open(2026, 12, 14)
        let rollUp = try #require(s.store.weekRollUp())
        let row = try #require(rollUp.leftBehind.first { $0.task.id == run })
        #expect(rollUp.backOn[row.task.id] == dk(2027, 1, 14))
    }

    @Test("A 1.2 file still loads with its dates and repeats; an unknown kind reads as no repeat")
    func filesStillLoad() throws {
        let s = WeekdayScenario(2026, 12, 10)
        let rent = try #require(s.store.addTask(categoryID: s.cardID, title: "Rent", mode: .carryOver))
        s.store.setTaskDate(categoryID: s.cardID, taskID: rent, lastDay: dk(2027, 1, 1), repeats: .monthly)
        let gifts = try #require(s.store.addTask(categoryID: s.cardID, title: "Gifts", mode: .carryOver))
        s.store.setTaskDate(categoryID: s.cardID, taskID: gifts, lastDay: dk(2026, 12, 25), repeats: .yearly)
        _ = try s.add("Book club", .carryOver, on: dk(2026, 12, 10), week: 2)
        #expect(s.savedText.contains("dateRepeatWeek"), "saved with its place")

        try s.relaunch(stripping: WeekdayScenario.newIn13)
        #expect(!s.savedText.contains("dateRepeatWeek"))
        let rentBack = try #require(s.here("Rent").first)
        #expect(rentBack.expiresOn == dk(2027, 1, 1) && rentBack.dateRepeat == .monthly && rentBack.dateRepeatDay == 1)
        let giftsBack = try #require(s.here("Gifts").first)
        #expect(giftsBack.expiresOn == dk(2026, 12, 25) && giftsBack.dateRepeat == .yearly)
        let club = try #require(s.here("Book club").first)
        #expect(club.expiresOn == dk(2026, 12, 10) && club.dateRepeat == .monthlyWeekday && club.dateRepeatWeek == nil)
        #expect(club.nextRepeatDate(after: dk(2026, 12, 10)) == dk(2027, 1, 14), "its place read from its date")

        // A kind this build doesn't know, as 1.2 reads "monthlyWeekday": the task and its date
        // stay, with no repeat.
        try s.relaunch(replacing: ("\"monthlyWeekday\"", "\"monthlyFortnight\""))
        let unknown = try #require(s.here("Book club").first)
        #expect(unknown.expiresOn == dk(2026, 12, 10))
        #expect(unknown.dateRepeat == nil)
        #expect(s.here("Rent").first?.dateRepeat == .monthly)
    }

    // MARK: The last one, where its place isn't its date's (the 4th Saturday that's also the last)

    @Test("The last Saturday stays the last everywhere: Jan 30, not Jan 23 (the 4th, as Dec 26 also is)")
    func lastSaturdayEverywhere() throws {
        let s = WeekdayScenario(2026, 12, 26)
        _ = try s.add("Market", .carryOver, on: dk(2026, 12, 26), week: -1)
        #expect(s.here("Market").first?.dateRepeatWeek == -1)

        #expect(s.store.expiryReminders.contains { $0.day == dk(2027, 1, 29) && $0.title.hasPrefix("Market") })
        let later = s.store.comingUp(after: s.store.selectedWeek!)
        #expect(later.first { $0.task.title == "Market" }?.task.expiresOn == dk(2027, 1, 30), "Later")
        #expect(s.store.calendarDates(weekStartingOn: dk(2027, 1, 25)).days.contains(dk(2027, 1, 30)), "the calendar's ring")
        #expect(!s.store.calendarDates(weekStartingOn: dk(2027, 1, 18)).days.contains(dk(2027, 1, 23)))
        s.look(2027, 1, 27)
        #expect(s.here("Market").contains { $0.expiresOn == dk(2027, 1, 30) && $0.dateRepeatWeek == -1 }, "shown ahead")
        s.look(2027, 1, 13)
        #expect(!s.here("Market").contains { $0.expiresOn == dk(2027, 1, 23) })

        s.open(2026, 12, 27)
        let next = try #require(s.upcoming("Market").first)
        #expect(next.task.expiresOn == dk(2027, 1, 30))
        #expect(next.week == dk(2027, 1, 18), "a week before it")
        #expect(next.task.dateRepeatWeek == -1)
    }

    @Test("Later copies take the place with the repeat, and lose it with it")
    func copiesTakeAndLoseThePlace() throws {
        let s = WeekdayScenario(2026, 12, 10)
        let club = try #require(s.store.addTask(categoryID: s.cardID, title: "Book club", mode: .carryOver))
        // Next week saved, with the task's carried copy.
        s.look(2026, 12, 16)
        _ = s.store.addTask(categoryID: s.cardID, title: "Taxes", mode: .oneTime)
        s.look(2026, 12, 10)
        s.store.setTaskDate(categoryID: s.cardID, taskID: club, lastDay: dk(2026, 12, 26), repeats: .monthlyWeekday, repeatWeek: -1)
        // Next week's copy had no date: it takes the date and the repeat together as it
        // follows (a date that repeats is one date; the 1.3 logic test of 2026-12-10).
        #expect(s.everywhere("Book club").allSatisfy { ($0.task.dateRepeat == nil) == ($0.task.expiresOn == nil) })
        s.look(2026, 12, 16)
        s.look(2026, 12, 10)
        let copies = s.everywhere("Book club")
        #expect(copies.count == 2)
        #expect(copies.allSatisfy { $0.task.dateRepeat == .monthlyWeekday && $0.task.dateRepeatWeek == -1 }, "\(copies.map(\.task.dateRepeatWeek))")

        // Every Month by date: no place kept.
        s.store.setTaskDate(categoryID: s.cardID, taskID: club, lastDay: dk(2026, 12, 26), repeats: .monthly)
        #expect(s.everywhere("Book club").allSatisfy { $0.task.dateRepeat == .monthly && $0.task.dateRepeatWeek == nil })

        s.store.setTaskDate(categoryID: s.cardID, taskID: club, lastDay: dk(2026, 12, 26), repeats: .monthlyWeekday)
        #expect(s.here("Book club").first?.dateRepeatWeek == 4, "none given: its date's place")

        // A whole week, or no date: no repeat, and no place.
        s.store.setTaskDate(categoryID: s.cardID, taskID: club, lastDay: dk(2026, 12, 27), wholeWeek: true, repeats: .monthlyWeekday, repeatWeek: 4)
        #expect(s.here("Book club").first.map { $0.dateRepeat == nil && $0.dateRepeatWeek == nil } == true)
        s.store.setTaskDate(categoryID: s.cardID, taskID: club, lastDay: dk(2026, 12, 26), repeats: .monthlyWeekday, repeatWeek: -1)
        s.store.setTaskDate(categoryID: s.cardID, taskID: club, lastDay: nil)
        #expect(s.everywhere("Book club").allSatisfy { $0.task.dateRepeat == nil && $0.task.dateRepeatWeek == nil })
    }

    @Test("Added from words or the add row's calendar, with its place")
    func addedWithItsPlace() throws {
        let s = WeekdayScenario(2026, 12, 10)
        var cut = ParsedTask(title: "Cut hair", mode: .carryOver)
        cut.lastDay = dk(2027, 1, 2)
        cut.dateRepeat = .monthlyWeekday
        cut.dateRepeatWeek = 1
        _ = try #require(s.store.addParsedTask(cut, categoryID: s.cardID))
        #expect(s.everywhere("Cut hair").first?.task.dateRepeatWeek == 1)

        var market = ParsedTask(title: "Market", mode: .carryOver)
        market.lastDay = dk(2026, 12, 26)
        market.dateRepeat = .monthlyWeekday
        _ = try #require(s.store.addParsedTask(market, categoryID: s.cardID))
        #expect(s.everywhere("Market").first?.task.dateRepeatWeek == 4, "none given: its date's place")

        var rent = ParsedTask(title: "Rent", mode: .carryOver)
        rent.lastDay = dk(2027, 1, 1)
        rent.dateRepeat = .monthly
        rent.dateRepeatWeek = 1
        _ = try #require(s.store.addParsedTask(rent, categoryID: s.cardID))
        #expect(s.everywhere("Rent").first.map { $0.task.dateRepeat == .monthly && $0.task.dateRepeatWeek == nil } == true, "only the weekday kind keeps one")
    }
}
