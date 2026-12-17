import Testing
import Foundation
@testable import Tasquel

/// JB, 2026-12-16: "study for cfp every week night at 9pm" was a Repeating checkbox, where
/// "study for cfp every day at 9pm" is a days task (day dots) at 9. Weeknights and weekdays are
/// Monday to Friday, weekends Saturday and Sunday: the same days task, on those days.
@MainActor
struct PhoneFeedbackWeeknightTests {
    /// Wednesday morning, Dec 16.
    private let clock = TestClock(2026, 12, 16, hour: 5)

    /// What Smart Add (the rules) made of the words.
    private func added(_ typed: String) throws -> ChecklistTask {
        let p = LogicPhone(clock: clock)
        let placed = try #require(p.smartAdd(typed, in: "Errands"))
        return try #require(p.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.id == placed.id })
    }

    /// What the card under the field reads as the words are typed.
    private func reading(_ typed: String) -> SmartAddReading {
        SmartAddReading.read(typed, today: DayKey(clock.now, in: clock.calendar), firstWeekday: 2,
                             calendar: clock.calendar, defaultMode: .carryOver)
    }

    @Test("Weeknights and weekdays, however they're written, are a days task on Mon–Fri at the time", arguments: [
        "study for cfp every week night at 9pm", "study for cfp every weeknight at 9pm", "study for cfp each weeknight at 9pm",
        "study for cfp every week-night at 9pm", "study for cfp on weeknights at 9pm", "study for cfp weeknights at 9pm",
        "study for cfp week nights at 9pm", "study for cfp weeknightly at 9pm", "study for cfp at 9pm every week night",
        "Every weeknight at 9pm study for cfp", "Study for CFP every weeknight 9pm", "study for cfp every weekday at 9pm",
        "study for cfp every week day at 9pm", "study for cfp weekdays at 9pm", "study for cfp on week days at 9pm",
        "study for cfp every weekday night at 9pm",
    ])
    func weeknightsAtATime(_ typed: String) throws {
        let task = try added(typed)
        #expect(task.title.lowercased() == "study for cfp", "\(task.title)")
        #expect(task.taskType == .goal && task.isDayGoal && task.isDaysTask, "dots to tick")
        #expect(task.goalWeekdays == [2, 3, 4, 5, 6], "\(String(describing: task.goalWeekdays))")
        #expect(task.goalDays == 5)
        #expect(task.mode == .repeating)
        #expect(task.timeOfDay == 21 * 60, "\(String(describing: task.timeOfDay))")
        #expect(task.alertMinutesBefore == 0, "alerts at 9, as every day does")
    }

    @Test("And with no time", arguments: [
        "study for cfp every week night", "study for cfp every weeknight", "study for cfp on weeknights",
        "study for cfp weeknights", "study for cfp every week day",
    ])
    func weeknightsAlone(_ typed: String) throws {
        let task = try added(typed)
        #expect(task.title == "Study for cfp", "\(task.title)")
        #expect(task.isDaysTask && task.goalWeekdays == [2, 3, 4, 5, 6] && task.mode == .repeating)
        #expect(task.timeOfDay == nil)
    }

    @Test("Weekends are Saturday and Sunday, with a time after them too", arguments: [
        "hike every weekend at 9am", "hike on weekends at 9am", "hike weekends at 9am", "hike weekends",
    ])
    func weekends(_ typed: String) throws {
        let task = try added(typed)
        #expect(task.title == "Hike", "\(task.title)")
        #expect(task.isDaysTask && task.goalWeekdays == [1, 7] && task.mode == .repeating,
                "\(task.taskType) \(String(describing: task.goalWeekdays))")
        #expect(task.timeOfDay == (typed.contains("9am") ? 9 * 60 : nil))
    }

    @Test("Every day at 9pm is as it was: every day, at 9")
    func everyDayUnchanged() throws {
        let task = try added("study for cfp every day at 9pm")
        #expect(task.title.lowercased() == "study for cfp")
        #expect(task.isDaysTask && (task.goalDays ?? 7) == 7 && task.goalWeekdays == nil)
        #expect(task.timeOfDay == 21 * 60 && task.mode == .repeating)
    }

    @Test("Every night, nightly, each night, every evening and every morning are every day", arguments: [
        ("study for cfp every night at 7pm", 19 * 60), ("study for cfp nightly at 7pm", 19 * 60),
        ("study for cfp each night at 7pm", 19 * 60), ("study for cfp every evening", nil),
        ("study for cfp every morning at 6am", 6 * 60), ("study for cfp each morning", nil),
    ])
    func everyNight(_ typed: String, _ time: Int?) throws {
        let task = try added(typed)
        #expect(task.title == "Study for cfp", "\(task.title)")
        #expect(task.isDaysTask && (task.goalDays ?? 7) == 7 && task.goalWeekdays == nil,
                "every day, not Mon–Fri: \(String(describing: task.goalDays)) \(String(describing: task.goalWeekdays))")
        #expect(task.mode == .repeating)
        #expect(task.timeOfDay == time)
        // Set up on a Wednesday, this week needs only the days left, Wed to Sun (JB, 2026-12-16:
        // "ah, right"), as "every day" does.
        #expect(task.goalOpenWeekdays == [1, 4, 5, 6, 7], "\(String(describing: task.goalOpenWeekdays))")
    }

    @Test("Every night reads as every day as it's typed, and not before")
    func everyNightAsTyped() {
        let partway = reading("study for cfp every nigh")
        #expect(partway.task.type != .goal, "\(partway.task.type)")
        let night = reading("study for cfp every night at 7pm")
        #expect(night.task.isDaysTask && night.task.goalWeekdays == nil && (night.task.goalDays ?? 7) == 7)
        #expect(night.task.timeOfDay == 19 * 60)
    }

    @Test("Night as a word in a name stays plain", arguments: ["Night shift notes", "Date night ideas", "Pack night bag"])
    func nightInAName(_ typed: String) throws {
        let task = try added(typed)
        #expect(task.title == typed)
        #expect(task.taskType == .checkbox && task.goalWeekdays == nil)
    }

    @Test("Week words that aren't Mon–Fri are as they were", arguments: [
        ("call mom every week", "Call mom", TaskType.checkbox, TaskMode?.some(.repeating)),
        ("call mom every week at 9pm", "Call mom", .checkbox, .repeating),
        ("weekly report", "Weekly report", .checkbox, nil),
        ("Weeknight dinner ideas", "Weeknight dinner ideas", .checkbox, nil),
        ("plan the weekday schedule", "plan the weekday schedule", .checkbox, nil),  // as typed: no rule read it
    ])
    func otherWeekWords(_ typed: String, _ title: String, _ type: TaskType, _ mode: TaskMode?) throws {
        let task = try added(typed)
        #expect(task.title == title, "\(task.title)")
        #expect(task.taskType == type, "\(task.taskType)")
        #expect(task.goalWeekdays == nil)
        if let mode { #expect(task.mode == mode, "\(task.mode)") }
    }

    @Test("The card reads each step of the typing: Repeating at “every week”, Mon–Fri at “night”")
    func asTyped() {
        let week = reading("study for cfp every week")
        #expect(week.task.type == .checkbox && week.task.mode == .repeating, "\(week.task.type)")
        for typed in ["study for cfp every week night", "study for cfp every weeknight", "study for cfp every week night at 9pm"] {
            let read = reading(typed)
            #expect(read.task.type == .goal && read.task.goalWeekdays == [2, 3, 4, 5, 6], "\(typed): \(read.task.type)")
            #expect(read.task.title.lowercased() == "study for cfp", "\(typed): \(read.task.title)")
        }
        #expect(reading("study for cfp every week night at 9pm").task.timeOfDay == 21 * 60)
    }

    @Test("The plain rules read Mon–Fri from every way of writing it", arguments: [
        "every weeknight", "every week night", "each week-night", "on weeknights", "weeknights", "week nights",
        "weeknightly", "every weekday", "every week day", "weekdays", "on week days",
    ])
    func namedDays(_ words: String) {
        #expect(TaskTextHints.namedWeekdays("study " + words) == [2, 3, 4, 5, 6], "\(words)")
        #expect(TaskTextHints.daysPerWeek("study " + words) == 5, "\(words)")
    }
}

/// The new task's options show Smart Add's picks before it's added (JB's design, 2026-12-14:
/// the type and mode button opens them "preset with Smart Add's picks"): a days task's days
/// too, picked in the Day row, where it showed Any (2026-12-16).
@MainActor
struct NewTaskPanelDaysTests {
    private let clock = TestClock(2026, 12, 16, hour: 5)

    private func reading(_ typed: String) -> SmartAddReading {
        SmartAddReading.read(typed, today: DayKey(clock.now, in: clock.calendar), firstWeekday: 2,
                             calendar: clock.calendar, defaultMode: .carryOver)
    }

    private func preset(_ typed: String, pickedType: Bool = false, picked: [Int]?? = .none) -> [Int]? {
        let read = reading(typed)
        return AddTaskRowCard.panelPlanDays(reading: read, type: pickedType ? .checkbox : read.task.type,
                                           pickedType: pickedType, pickedDays: picked)
    }

    @Test("The days Smart Add read are the Day row's", arguments: [
        ("study for cfp every week night at 9pm", [2, 3, 4, 5, 6]),
        ("soccer practice tues thurs 4:30pm", [3, 5]),
        ("hike weekends at 9am", [1, 7]),
        ("gym mon wed fri", [2, 4, 6]),
    ])
    func fromTheReading(_ typed: String, _ days: [Int]) {
        #expect(preset(typed) == days, "\(typed)")
    }

    @Test("No days of its own: the Day row is the task's day, as before", arguments: [
        "Dentist thu", "Run 15 miles a week", "call mom every week",
    ])
    func noPlan(_ typed: String) {
        #expect(preset(typed) == nil, "\(typed)")
    }

    @Test("Every day: all seven, so a tap takes one out (JB, 2026-12-17)")
    func everyDay() {
        #expect(preset("study for cfp every day at 9pm") == Array(1...7))
    }

    @Test("Days picked win; Any takes them away; a type picked is no days task")
    func picks() {
        #expect(preset("study for cfp every week night at 9pm", picked: .some([2, 4])) == [2, 4])
        #expect(preset("study for cfp every week night at 9pm", picked: .some(nil)) == nil)
        #expect(preset("study for cfp every week night at 9pm", pickedType: true) == nil)
    }
}

