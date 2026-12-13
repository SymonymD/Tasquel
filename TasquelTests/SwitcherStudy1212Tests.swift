import Testing
import Foundation
import CoreGraphics
@testable import Tasquel

/// The switcher study of 2026-12-12 (`reviews/switcher-study-2026-12-12/`): its fixes that are
/// rules. The screen's (pop-ups cut off, the days goal's Day row, the App Icon carousel at large
/// sizes, the icons VoiceOver read) are in `SwitcherStudy1212UITests`.
@MainActor
struct SwitcherStudy1212Tests {
    private func day(_ year: Int, _ month: Int, _ day: Int) -> DayKey { DayKey(year: year, month: month, day: day) }

    private func makeStore(_ clock: TestClock) -> ChecklistStore {
        let directory = FileManager.default.temporaryDirectory.appending(path: "SwitcherStudy1212-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let defaults = UserDefaults(suiteName: "SwitcherStudy1212-\(UUID().uuidString)")!
        return ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
    }

    /// The task's options' weekday, as `TaskOptionsPicker.pickDay` hands it to the store
    /// (`onSelectDate` → `setTaskDate`, the calendar's own call).
    private func pick(_ weekday: Int, on taskID: UUID, in cardID: UUID, of store: ChecklistStore) throws {
        let task = try #require(store.viewedTask(cardID, taskID))
        let date = try #require(task.expiresOn)
        let moved = try #require(TaskOptionsPicker.dateMoved(date, repeats: task.dateRepeat, week: task.dateRepeatWeek, to: weekday,
                                                             firstWeekday: store.firstWeekday, today: store.currentDay))
        store.setTaskDate(categoryID: cardID, taskID: taskID, lastDay: moved.day, repeats: task.dateRepeat, repeatWeek: moved.week)
    }

    // MARK: Bug 7: a weekday on a date that repeats moves the date and keeps the repeat

    @Test("Marcus: F on a one-time Wed Dec 30, every 2 weeks, moves it to Fri Jan 1, still every 2 weeks")
    func everyTwoWeeksMovesToTheDay() throws {
        let store = makeStore(TestClock(2026, 12, 16))
        let card = try #require(store.selectedWeek?.categories.first)
        store.navigateToDate(store.midweek(day(2026, 12, 28)))
        let previewCardID = try #require(store.selectedWeek?.categories.first { $0.name == card.name }?.id)
        let report = try #require(store.addTask(categoryID: previewCardID, title: "Expense report", mode: .oneTime))
        let cardID = try #require(store.selectedWeek?.categories.first { $0.name == card.name }?.id)
        store.setTaskDate(categoryID: cardID, taskID: report, lastDay: day(2026, 12, 30), repeats: .everyTwoWeeks)

        try pick(6, on: report, in: cardID, of: store)
        let task = try #require(store.viewedTask(cardID, report), "still in the week of Dec 28")
        #expect(task.expiresOn == day(2027, 1, 1))
        #expect(task.dateRepeat == .everyTwoWeeks, "the repeat stays")
        #expect(task.dateRepeatDay == 1, "follows the new date")
        #expect(task.mode == .oneTime)
    }

    @Test("A day gone by in the date's week: the next such weekday")
    func dayGoneByIsNextWeeks() throws {
        let store = makeStore(TestClock(2026, 12, 16))  // a Wednesday
        let cardID = try #require(store.selectedWeek?.categories.first?.id)
        let gym = try #require(store.addTask(categoryID: cardID, title: "Swim lesson", mode: .carryOver))
        store.setTaskDate(categoryID: cardID, taskID: gym, lastDay: day(2026, 12, 18), repeats: .everyTwoWeeks)

        try pick(2, on: gym, in: cardID, of: store)  // Monday the 14th has gone by
        let task = try #require(store.viewedTask(cardID, gym))
        #expect(task.expiresOn == day(2026, 12, 21))
        #expect(task.dateRepeat == .everyTwoWeeks)
        #expect(task.mode == .carryOver, "a carry-over task stays here until its date")

        try pick(5, on: gym, in: cardID, of: store)  // Thursday of the date's week, Dec 24
        #expect(store.viewedTask(cardID, gym)?.expiresOn == day(2026, 12, 24))
        try pick(5, on: gym, in: cardID, of: store)  // the same day again: nothing moves
        #expect(store.viewedTask(cardID, gym)?.expiresOn == day(2026, 12, 24))
    }

    @Test("Every Month on its weekday takes the new date's place in the month, as the calendar does")
    func monthlyWeekdayFollows() throws {
        let store = makeStore(TestClock(2026, 12, 16))
        let cardID = try #require(store.selectedWeek?.categories.first?.id)
        let haircut = try #require(store.addTask(categoryID: cardID, title: "Haircut", mode: .carryOver))
        store.setTaskDate(categoryID: cardID, taskID: haircut, lastDay: day(2027, 1, 9), repeats: .monthlyWeekday)  // the 2nd Saturday
        #expect(store.viewedTask(cardID, haircut)?.dateRepeatWeek == 2)

        try pick(6, on: haircut, in: cardID, of: store)
        var task = try #require(store.viewedTask(cardID, haircut))
        #expect(task.expiresOn == day(2027, 1, 8))
        #expect(task.dateRepeat == .monthlyWeekday)
        #expect(task.dateRepeatWeek == 2, "the 2nd Friday")

        // The last Saturday (Jan 30), moved to that week's Sunday, the 31st: the last Sunday.
        store.setTaskDate(categoryID: cardID, taskID: haircut, lastDay: day(2027, 1, 30), repeats: .monthlyWeekday, repeatWeek: -1)
        try pick(1, on: haircut, in: cardID, of: store)
        task = try #require(store.viewedTask(cardID, haircut))
        #expect(task.expiresOn == day(2027, 1, 31))
        #expect(task.dateRepeatWeek == -1)
    }

    @Test("Every Month by its day and every N days follow the new date and keep their count")
    func monthlyAndEveryNFollow() throws {
        let store = makeStore(TestClock(2026, 12, 16))
        let cardID = try #require(store.selectedWeek?.categories.first?.id)
        let rent = try #require(store.addTask(categoryID: cardID, title: "Rent", mode: .carryOver))
        store.setTaskDate(categoryID: cardID, taskID: rent, lastDay: day(2027, 1, 15), repeats: .monthly)
        try pick(2, on: rent, in: cardID, of: store)
        var task = try #require(store.viewedTask(cardID, rent))
        #expect(task.expiresOn == day(2027, 1, 11))
        #expect(task.dateRepeat == .monthly && task.dateRepeatDay == 11)

        let hair = try #require(store.addTask(categoryID: cardID, title: "Cut hair", mode: .carryOver))
        store.setTaskDate(categoryID: cardID, taskID: hair, lastDay: day(2026, 12, 18), repeats: .everyDays, repeatWeek: 40)
        try pick(3, on: hair, in: cardID, of: store)  // Tuesday the 15th has gone by
        task = try #require(store.viewedTask(cardID, hair))
        #expect(task.expiresOn == day(2026, 12, 22))
        #expect(task.dateRepeat == .everyDays && task.dateRepeatWeek == 40, "still every 40 days")
    }

    @Test("Weeks from Sunday: the date's own week is Sunday to Saturday")
    func sundayWeeks() {
        // Sat Jan 9, 2027; its Sunday-start week is Jan 3–9: Monday is the 4th.
        let moved = TaskOptionsPicker.dateMoved(day(2027, 1, 9), repeats: .monthly, week: nil, to: 2, firstWeekday: 1, today: day(2026, 12, 16))
        #expect(moved?.day == day(2027, 1, 4))
        // From Monday it's Jan 4–10: Sunday is the 10th.
        #expect(TaskOptionsPicker.dateMoved(day(2027, 1, 9), repeats: .monthly, week: nil, to: 1, firstWeekday: 2, today: day(2026, 12, 16))?.day
                == day(2027, 1, 10))
    }

    @Test("A date that doesn't repeat isn't moved: a day still takes it away")
    func noRepeatNoMove() {
        #expect(TaskOptionsPicker.dateMoved(day(2026, 12, 30), repeats: nil, week: nil, to: 6, firstWeekday: 2, today: day(2026, 12, 16)) == nil)
    }

    // MARK: Bug 10: Custom…'s first moment is never after the task

    private func moment(_ day: DayKey, _ hour: Int, _ minute: Int = 0) -> AlertMoment { AlertMoment(day: day, minute: hour * 60 + minute) }

    @Test("Theo: a 7 AM shift today offers an hour before it, not tomorrow")
    func todayAnHourBefore() {
        let shift = day(2026, 12, 20)
        #expect(TaskOptionsPicker.customAlertDefault(date: shift, time: 7 * 60, today: shift, minute: 5 * 60)
                == moment(shift, 6))
    }

    @Test("Once an hour before has gone by: the next quarter hour, never past the task")
    func nextQuarterHour() {
        let shift = day(2026, 12, 20)
        #expect(TaskOptionsPicker.customAlertDefault(date: shift, time: 7 * 60, today: shift, minute: 6 * 60 + 30)
                == moment(shift, 6, 45))
        #expect(TaskOptionsPicker.customAlertDefault(date: shift, time: 7 * 60, today: shift, minute: 6 * 60 + 45)
                == moment(shift, 7), "a quarter hour exactly: the next one")
        #expect(TaskOptionsPicker.customAlertDefault(date: shift, time: 7 * 60 + 10, today: shift, minute: 7 * 60 + 1)
                == moment(shift, 7, 10), "the next quarter hour would be after the task: its own time")
        // Gone by altogether: the next quarter hour is all there is.
        #expect(TaskOptionsPicker.customAlertDefault(date: shift, time: 7 * 60, today: shift, minute: 9 * 60 + 2)
                == moment(shift, 9, 15))
        #expect(TaskOptionsPicker.customAlertDefault(date: shift, time: 7 * 60, today: shift, minute: 23 * 60 + 50)
                == moment(day(2026, 12, 21), 0), "over midnight")
    }

    @Test("A date still days off: the day before at its time, as before")
    func dayBefore() {
        #expect(TaskOptionsPicker.customAlertDefault(date: day(2026, 12, 25), time: 9 * 60, today: day(2026, 12, 12), minute: 10 * 60)
                == moment(day(2026, 12, 24), 9))
        // Tomorrow's task, while today's same time is still to come: today at that time.
        #expect(TaskOptionsPicker.customAlertDefault(date: day(2026, 12, 21), time: 7 * 60, today: day(2026, 12, 20), minute: 5 * 60)
                == moment(day(2026, 12, 20), 7))
        // Tomorrow's 7 AM task at 10 PM: today's 7 and 6 AM are gone, so the next quarter hour.
        #expect(TaskOptionsPicker.customAlertDefault(date: day(2026, 12, 21), time: 7 * 60, today: day(2026, 12, 20), minute: 22 * 60)
                == moment(day(2026, 12, 20), 22, 15))
    }

    @Test("No date: the task is today's")
    func noDateIsToday() {
        #expect(TaskOptionsPicker.customAlertDefault(date: nil, time: 18 * 60, today: day(2026, 12, 12), minute: 12 * 60)
                == moment(day(2026, 12, 12), 17))
    }

    // MARK: Bug 13: the App Icon carousel shows there's more

    private let count = AppIconChoice.allCases.count

    /// Where tile `index` starts: after Match Theme come its line (1pt) and a gap.
    private func start(_ index: Int, width: CGFloat, leading: CGFloat, spacing: CGFloat) -> CGFloat {
        leading + CGFloat(index) * (width + spacing) + (index > 0 ? 1 + spacing : 0)
    }

    @Test("A tile always peeks in, half shown, where they don't all fit",
          arguments: [(362.0, 74.0, 16.0, 12.0), (362.0, 148.0, 16.0, 12.0), (343.0, 74.0, 16.0, 12.0),
                      (343.0, 148.0, 16.0, 12.0), (400.0, 74.0, 16.0, 12.0), (330.0, 74.0, 0.0, 10.0),
                      (330.0, 148.0, 0.0, 10.0)])
    func tilePeeks(_ visible: Double, _ natural: Double, _ leading: Double, _ spacing: Double) {
        let width = SettingsSheet.appIconTileWidth(visible: visible, natural: natural, count: count, leading: leading, spacing: spacing)
        #expect(width >= max(68, natural * 0.75), "room for the picture and its name: \(width)")
        let halves = (0..<count).map { start($0, width: width, leading: leading, spacing: spacing) + width / 2 }
        #expect(halves.contains { abs($0 - visible) < 0.5 }, "one tile cut in half by the edge: \(width)")
        #expect(start(2, width: width, leading: leading, spacing: spacing) < visible, "at least two pictures and a peek")
    }

    @Test("Where all six fit (an iPad), they keep their own width")
    func allFit() {
        #expect(SettingsSheet.appIconTileWidth(visible: 700, natural: 74, count: count, leading: 16, spacing: 12) == 74)
    }

    @Test("At Accessibility L on a 17 Pro: two pictures and half of the third, not two and nothing")
    func largeTextPeek() {
        let width = SettingsSheet.appIconTileWidth(visible: 362, natural: 148, count: count, leading: 16, spacing: 12)
        #expect(abs(start(2, width: width, leading: 16, spacing: 12) + width / 2 - 362) < 0.5, "\(width)")
    }
}
