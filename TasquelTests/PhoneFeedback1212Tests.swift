import Testing
import Foundation
@testable import Tasquel

/// The user, 2026-12-12: "study for CFP every day at 4pm" is a day-dot goal alerting at 4,
/// with "a rule that looks for 'every day' or 'everyday' or 'daily'"; "water plants at 8am"
/// stays a checkbox with its time and alert.
@MainActor
struct PhoneFeedbackEverydayTests {
    /// What Smart Add (the rules) made of the words, on Saturday morning, Dec 12.
    private func added(_ typed: String) throws -> ChecklistTask {
        let p = LogicPhone(clock: TestClock(2026, 12, 12, hour: 8))
        let placed = try #require(p.smartAdd(typed, in: "Errands"))
        return try #require(p.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.id == placed.id })
    }

    @Test("Everyday, every day, daily and each day make a day-dot goal at its time, alerting then",
          arguments: ["study for CFP every day at 4pm", "study for CFP everyday at 4pm", "study for CFP daily at 4pm",
                      "study for CFP each day at 4pm", "study for CFP at 4pm everyday", "Everyday at 4pm study for CFP",
                      "everyday study for CFP at 4pm", "study for CFP everyday, 4pm", "Study for CFP Everyday 4pm"])
    func dailyAtATime(_ typed: String) throws {
        let task = try added(typed)
        #expect(task.title.lowercased() == "study for cfp", "\(task.title)")
        #expect(task.taskType == .goal && task.isDayGoal && task.isDaysTask, "dots to tick")
        #expect((task.goalDays ?? 7) == 7 && task.goalWeekdays == nil, "every day (needing only Sat and Sun this week, set up on a Saturday)")
        #expect(task.mode == .repeating)
        #expect(task.timeOfDay == 16 * 60)
        #expect(task.alertMinutesBefore == 0, "alerts at 4")
    }

    @Test("Everyday with no time is a day-dot goal too")
    func everydayAlone() throws {
        let task = try added("study for CFP everyday")
        #expect(task.title == "Study for CFP")
        #expect(task.isDaysTask && (task.goalDays ?? 7) == 7)
        #expect(task.timeOfDay == nil)
    }

    @Test("Everyday describing a thing stays in the name", arguments: [
        ("buy everyday essentials", "buy everyday essentials"),
        ("Pack everyday bag", "Pack everyday bag"),
    ])
    func everydayAsAWord(_ typed: String, _ title: String) throws {
        let task = try added(typed)
        #expect(task.title == title)
        #expect(task.taskType == .checkbox)
    }

    @Test("Water plants at 8am stays a checkbox, with its time and an alert at it")
    func timeAlone() throws {
        let task = try added("Water plants at 8am")
        #expect(task.title == "Water plants")
        #expect(task.taskType == .checkbox)
        #expect(task.timeOfDay == 8 * 60 && task.alertMinutesBefore == 0)
    }

    @Test("Splitting everyday", arguments: [
        ("study everyday", "study every day"),
        ("Everyday at 4pm study", "Every day at 4pm study"),
        ("study everyday at 4pm", "study every day at 4pm"),
        ("study everyday for 30 min", "study every day for 30 min"),
        ("stretch everyday morning", "stretch every day morning"),
        ("buy everyday essentials", "buy everyday essentials"),
        ("everyday", "every day"),
        ("study every day", "study every day"),
    ])
    func split(_ text: String, _ expected: String) {
        #expect(AppleIntelligenceTaskParser.everydaySplit(text) == expected)
    }
}

/// The user, 2026-12-12: "Don list" with Smart Add became a carry-over list called "Note", and
/// "[something] list" with Return a checkbox where Smart Add made a list.
@MainActor
struct PhoneFeedbackListNameTests {
    /// The model's draft, read by the rules as Smart Add reads it.
    private func smartAdd(_ typed: String, model: ParsedTask) async throws -> ParsedTask {
        try await AppleIntelligenceTaskParser.parse(typed) { _ in model }
    }

    @Test("A model's name that shares no word with the words is replaced by the words as typed")
    func nameFromTheWords() async throws {
        // The words go to the model as "Note: Don list"; it named the list after the label.
        let don = try await smartAdd("Don list", model: ParsedTask(title: "Note", type: .list, mode: .carryOver))
        #expect(don.title == "Don list" && don.type == .list)
        let checkbox = try await smartAdd("call Dana", model: ParsedTask(title: "Note"))
        #expect(checkbox.title == "Call Dana")
        // A name from the words stays the model's.
        let zoo = try await smartAdd("Go to the zoo", model: ParsedTask(title: "Go to zoo"))
        #expect(zoo.title == "Go to zoo")
        let packing = try await smartAdd("Packing list", model: ParsedTask(title: "Packing", type: .list))
        #expect(packing.title == "Packing" && packing.type == .list)
    }

    @Test("Return reads a line ending in list with Smart Add, as the sparkles do")
    func returnReadsAList() {
        let today = DayKey(year: 2026, month: 12, day: 12)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        for typed in ["Don list", "Grocery list", "christmas gift list", "Packing checklist", "To-do list", "Reading list."] {
            #expect(TaskTextHints.readsOnReturn(typed, today: today, firstWeekday: 2, calendar: calendar), "\(typed)")
        }
        for typed in ["list", "Make a list of gifts", "list taxes", "Gym bag", "Listen to podcast", "Blacklist"] {
            #expect(!TaskTextHints.readsOnReturn(typed, today: today, firstWeekday: 2, calendar: calendar), "\(typed)")
        }
    }
}
