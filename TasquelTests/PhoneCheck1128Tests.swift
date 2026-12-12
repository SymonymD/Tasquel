import Foundation
import Testing
@testable import Tasquel

// What the user found on the phone, 2026-11-28, after the review's fixes: − on a Day goal took
// from other days once its own day was empty; a Day goal could be logged in a week that hadn't
// started (nothing showed for it); the note for a task gone into another week said why, not
// where. Dates in 2099; the clock is the store's.

@MainActor
private final class PhoneDay {
    let clock: TestClock
    let store: ChecklistStore

    init(_ year: Int, _ month: Int, _ day: Int) {
        clock = TestClock(year, month, day)
        let directory = FileManager.default.temporaryDirectory.appending(path: "PhoneCheck1128Tests-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let defaults = UserDefaults(suiteName: "PhoneCheck1128Tests-\(UUID().uuidString)")!
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
    }

    var cardName: String { store.weeks.first!.categories[0].name }
    var card: Tasquel.Category { store.selectedWeek!.categories.first { $0.name == cardName }! }
    func task(_ title: String) -> ChecklistTask? { card.tasks.first { $0.title == title } }
    func log(_ title: String, _ amount: Double, on weekday: Int? = nil) throws {
        let id = try #require(task(title)?.id)
        store.logGoal(categoryID: card.id, taskID: id, amount: amount, onWeekday: weekday)
    }
    /// A Day limit or goal of `target` a day, repeating, so next week has it too. Set up on the
    /// week's first day, so the days gone by take amounts (a day before set-up takes nothing,
    /// the logic test of 2026-12-12).
    func dayGoal(_ title: String, target: Double, limit: Bool = false) throws {
        let today = clock.now
        clock.now = store.startOfWeek(containing: today).addingTimeInterval(12 * 3600)
        defer { clock.now = today }
        let id = try #require(store.addTask(categoryID: card.id, title: title, mode: .repeating, type: .goal))
        store.setGoalTarget(categoryID: card.id, taskID: id, target: target, kind: .time)
        store.setGoalStep(categoryID: card.id, taskID: id, step: 15, period: .day, limit: limit)
    }
    func weekGoal(_ title: String, target: Double) throws {
        let id = try #require(store.addTask(categoryID: card.id, title: title, mode: .repeating, type: .goal))
        store.setGoalTarget(categoryID: card.id, taskID: id, target: target)
    }
}

private let monday = 2, tuesday = 3, wednesday = 4, thursday = 5

@MainActor
struct PhoneCheckDayGoalMinusTests {
    @Test("− on a day picked from its dot takes back only that day's amount, never the next day's")
    func minusOnPickedDayStopsAtItsZero() throws {
        let d = PhoneDay(2099, 11, 26)               // Thursday; weeks start Monday
        try d.dayGoal("Screen time", target: 120, limit: true)
        try d.log("Screen time", 30)                 // today, Thursday
        try d.log("Screen time", 15, on: tuesday)
        try d.log("Screen time", -15, on: tuesday)
        try d.log("Screen time", -15, on: tuesday)   // past Tuesday's zero
        try d.log("Screen time", -15, on: tuesday)
        let task = try #require(d.task("Screen time"))
        #expect(task.goalProgress(onWeekday: tuesday) == 0)
        #expect(task.goalProgress(onWeekday: thursday) == 30, "Thursday keeps its 30 minutes")
        #expect(task.goalProgress == 30)
    }

    @Test("− today, with nothing today, doesn't take from the days before")
    func minusTodayAtZeroLeavesEarlierDays() throws {
        let d = PhoneDay(2099, 11, 26)
        try d.dayGoal("Screen time", target: 120, limit: true)
        try d.log("Screen time", 45, on: wednesday)
        try d.log("Screen time", -15)                // today, Thursday: nothing to take back
        let task = try #require(d.task("Screen time"))
        #expect(task.goalProgress(onWeekday: wednesday) == 45)
        #expect(task.goalProgress == 45)
    }

    @Test("− on a Day goal takes back from its own day while it has some")
    func minusTakesFromItsDay() throws {
        let d = PhoneDay(2099, 11, 26)
        try d.dayGoal("Read", target: 60)
        try d.log("Read", 30, on: monday)
        try d.log("Read", 45)
        try d.log("Read", -15, on: monday)
        let task = try #require(d.task("Read"))
        #expect(task.goalProgress(onWeekday: monday) == 15)
        #expect(task.goalProgress(onWeekday: thursday) == 45)
        #expect(task.goalProgress == 60)
    }

    @Test("Must not change: − on a Week goal still takes back from the week's total")
    func weekGoalMinusTakesFromTotal() throws {
        let d = PhoneDay(2099, 11, 26)
        try d.weekGoal("Pages", target: 300)
        try d.log("Pages", 40, on: monday)
        try d.log("Pages", -30)                      // today has none; the total does
        let task = try #require(d.task("Pages"))
        #expect(task.goalProgress == 10)
    }
}

@MainActor
struct PhoneCheckWeekNotStartedTests {
    @Test("A Day goal in a week that hasn't started takes no amount")
    func dayGoalInNextWeekTakesNothing() throws {
        let d = PhoneDay(2099, 11, 26)
        try d.dayGoal("Water", target: 8)
        d.store.navigateToDate(d.clock.calendar.date(from: DateComponents(year: 2099, month: 12, day: 2, hour: 12))!)
        #expect(d.store.selectedWeek?.startDay == DayKey(year: 2099, month: 11, day: 30))
        try d.log("Water", 1)
        #expect((d.task("Water")?.goalProgress ?? 0) == 0, "nothing logged on a week to come")
    }

    @Test("Must not change: a Week goal in next week still takes an amount")
    func weekGoalInNextWeekStillLogs() throws {
        let d = PhoneDay(2099, 11, 26)
        try d.weekGoal("Pages", target: 300)
        d.store.navigateToDate(d.clock.calendar.date(from: DateComponents(year: 2099, month: 12, day: 2, hour: 12))!)
        try d.log("Pages", 20)
        #expect(d.task("Pages")?.goalProgress == 20)
    }
}

@MainActor
struct PhoneCheckHandOverNoteTests {
    @Test("A task gone into another week: \"Added Clean sink · one-time · Week of Nov 30\"")
    func noteSaysTheWeek() {
        let calendar = Calendar.weekDates()
        let now = calendar.date(from: DateComponents(year: 2099, month: 11, day: 26, hour: 12))!
        let message = AddTaskRowCard.handOverMessage("Clean sink · one-time", week: DayKey(year: 2099, month: 11, day: 30),
                                                  now: now, locale: Locale(identifier: "en_US"))
        #expect(message == "Added Clean sink · one-time · Week of Nov 30")
    }

    @Test("A week in another year says its year")
    func noteSaysTheYearWhenNotThisYear() {
        let calendar = Calendar.weekDates()
        let now = calendar.date(from: DateComponents(year: 2099, month: 12, day: 30, hour: 12))!
        let message = AddTaskRowCard.handOverMessage("Party · one-time", week: DayKey(year: 2100, month: 1, day: 4),
                                                  now: now, locale: Locale(identifier: "en_US"))
        #expect(message == "Added Party · one-time · Week of Jan 4, 2100")
    }
}

/// "Pay rent 310 copeland first of every month" on the phone, 2026-11-28: Apple Intelligence
/// made it a carry-over goal of 310; the date wasn't read ("first" in words); the typo pass
/// made the street "cropland".
@MainActor
struct PhoneCheckSmartAddRentTests {
    @Test("A bill is never a goal, whatever number the model took for an amount")
    func billIsNeverAGoal() async throws {
        let parsed = try await AppleIntelligenceTaskParser.parse("Pay rent 310 copeland") { _ in
            ParsedTask(title: "Pay rent", type: .goal, mode: .carryOver, goalTarget: 310)
        }
        #expect(parsed.type == .checkbox)
        #expect(parsed.goalTarget == nil)
        #expect(parsed.title.lowercased() == "pay rent 310 copeland", "the name keeps the address")
    }

    @Test("Must not change: the model's goal with an amount in the words stays a goal")
    func goalWithAmountStays() async throws {
        let parsed = try await AppleIntelligenceTaskParser.parse("Read 300 pages") { _ in
            ParsedTask(title: "Read", type: .goal, goalTarget: 300, goalKind: .custom, goalUnit: "pages")
        }
        #expect(parsed.type == .goal && parsed.goalTarget == 300)
    }

    @Test("A day of the month in words, with every month: \"first of every month\"", arguments: [
        ("Pay rent 310 copeland first of every month", 1, "Pay rent 310 copeland"),
        ("Rent on the first of the month", 1, "Rent"),
        ("Pay the card the fifteenth of each month", 15, "Pay the card"),
        ("Car payment first day of every month", 1, "Car payment"),
        ("HOA dues twenty-first of every month", 21, "HOA dues"),
    ])
    func ordinalWordDay(text: String, day: Int, title: String) throws {
        let today = DayKey(year: 2099, month: 11, day: 26)
        let found = try #require(TypedDate.withRepeat(nil, in: text, earliest: today, today: today), "\(text)")
        #expect(found.day == DayKey(year: 2099, month: day >= 26 ? 11 : 12, day: day))
        #expect(found.repeats == .monthly)
        #expect(found.titleWithoutDate == title)
    }

    @Test("Must not change: \"first\" that isn't a day of the month")
    func firstThatIsntADay() {
        let today = DayKey(year: 2099, month: 11, day: 26)
        #expect(TypedDate.withRepeat(nil, in: "First aid kit every month", earliest: today, today: today) == nil)
    }

    @Test("A name typed in lowercase isn't \"corrected\" (copeland stayed a street, not cropland)")
    func lowercaseNameKept() {
        #expect(AppleIntelligenceTaskParser.correctingTypos("Pay rent 310 copeland first of every month")
                == "Pay rent 310 copeland first of every month")
        let fixed = AppleIntelligenceTaskParser.fixingTypos(ParsedTask(title: "Pay rent 310 copeland"), typed: "pay rent 310 copeland")
        #expect(fixed.title == "Pay rent 310 copeland")
    }
}
