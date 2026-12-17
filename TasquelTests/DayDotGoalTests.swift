import Testing
@testable import Tasquel

/// JB, 2026-12-17: day-dot goals' names and menu.
@MainActor struct DayDotGoalTests {
    private func read(_ words: String) -> SmartAddReading {
        SmartAddReading.read(words, today: DayKey(year: 2026, month: 12, day: 16), firstWeekday: 2, calendar: .weekDates())
    }

    @Test("An “of” after the amount leaves with it", arguments: [
        ("Drink 48oz of water every day", "Drink water"), ("Drink 8 glasses of water a day", "Drink water")])
    func ofGoes(words: String, title: String) {
        #expect(read(words).task.title == title)
    }
}

@MainActor struct DayDotGoalPlanTests {
    @Test("An every-day goal's Day row shows all seven days, so a tap takes one out")
    func everyDayPlan() {
        let r = SmartAddReading.read("Drink 48oz of water every day", today: DayKey(year: 2026, month: 12, day: 16), firstWeekday: 2, calendar: .weekDates())
        #expect(r.task.goalPeriod == .day)
        #expect(AddTaskRowCard.panelPlanDays(reading: r, type: .goal, pickedType: false, pickedDays: nil) == Array(1...7))
        #expect(AddTaskRowCard.panelPlanDays(reading: r, type: .goal, pickedType: false, pickedDays: .some([6])) == [6])
    }
}
