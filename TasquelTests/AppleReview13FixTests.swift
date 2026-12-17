//  The 2026-12-16 review's fixes (`reviews/applereview-2026-12-16/`; JB chose all 18, (a) for 9).

import Testing
import Foundation
@testable import Tasquel

private final class AR13Day {
    let clock: TestClock
    let directory: URL
    let defaults: UserDefaults
    var store: ChecklistStore

    init(_ year: Int, _ month: Int, _ day: Int, appVersion: String = "1.3") {
        clock = TestClock(year, month, day)
        directory = FileManager.default.temporaryDirectory.appending(path: "AppleReview13FixTests-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defaults = UserDefaults(suiteName: "AppleReview13FixTests-\(UUID().uuidString)")!
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar },
                               appVersion: appVersion)
    }

    func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date {
        clock.calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    func relaunch(on date: Date, appVersion: String) {
        clock.now = date
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar },
                               appVersion: appVersion)
    }

    func titles(inWeek start: DayKey) -> [String] {
        store.weeks.first { $0.startDay == start }?.categories.flatMap(\.tasks).map(\.title) ?? []
    }
}

@MainActor
struct AppleReview13FixTests {

    // MARK: 9 (a): what 1.2 let run out stays gone on the update

    /// "Submit form", Carry Over, dated Fri Dec 11 and not done: 1.2 left it out of the week of
    /// Dec 14. The first 1.3 launch, on Dec 16, keeps it out, and later weeks too.
    @Test("9a: a date 1.2 let run out before its last week doesn't come back late on the update")
    func ranOutIn12StaysGone() throws {
        let d = AR13Day(2026, 12, 9, appVersion: "1.2")
        let card = try #require(d.store.selectedWeek?.categories.first)
        let id = try #require(d.store.addTask(categoryID: card.id, title: "Submit form", mode: .carryOver))
        d.store.setTaskExpiry(categoryID: card.id, taskID: id, lastDay: DayKey(year: 2026, month: 12, day: 11))
        // The week of Dec 14 saved as 1.2 left it, without the task (made here while it's still ahead).
        d.store.navigateToDate(d.at(2026, 12, 16))
        let next = try #require(d.store.selectedWeek?.categories.first)
        _ = d.store.addTask(categoryID: next.id, title: "Call the bank", mode: .oneTime)
        let dec14 = DayKey(year: 2026, month: 12, day: 14)
        #expect(!d.titles(inWeek: dec14).contains("Submit form"), "setup: 1.2's week of Dec 14 lacks it")
        // 1.2 opened that week on Dec 14: its final sync done, still without the task.
        let file = d.directory.appending(path: "checklist.json")
        var weeks = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [[String: Any]])
        for i in weeks.indices where (weeks[i]["startDay"] as? String) == "2026-12-14" { weeks[i]["didFinalSync"] = true }
        try JSONSerialization.data(withJSONObject: weeks).write(to: file)

        d.relaunch(on: d.at(2026, 12, 16), appVersion: "1.3")
        #expect(!d.titles(inWeek: dec14).contains("Submit form"), "it came back on the update")
        d.store.navigateToDate(d.at(2026, 12, 23))
        _ = d.store.addTask(categoryID: try #require(d.store.selectedWeek?.categories.first).id, title: "Wrap gifts", mode: .oneTime)
        #expect(!d.titles(inWeek: DayKey(year: 2026, month: 12, day: 21)).contains("Submit form"))
        // A relaunch changes nothing.
        d.relaunch(on: d.at(2026, 12, 16), appVersion: "1.3")
        #expect(!d.titles(inWeek: dec14).contains("Submit form"))
    }

    /// Must not change: a date running out from the week 1.2 last opened waits, late, as 1.3 does.
    @Test("9a: a date running out in 1.2's last week still waits, late, after the update")
    func runningOutInLastWeekStillWaits() throws {
        let d = AR13Day(2026, 12, 14, appVersion: "1.2")
        let card = try #require(d.store.selectedWeek?.categories.first)
        let id = try #require(d.store.addTask(categoryID: card.id, title: "Return library books", mode: .carryOver))
        d.store.setTaskExpiry(categoryID: card.id, taskID: id, lastDay: DayKey(year: 2026, month: 12, day: 15))
        d.relaunch(on: d.at(2026, 12, 23), appVersion: "1.3")
        #expect(d.titles(inWeek: DayKey(year: 2026, month: 12, day: 21)).contains("Return library books"))
    }

    /// A week 1.2 saved ahead while browsing isn't one it opened: a date running out after
    /// 1.2's last use still waits, late.
    @Test("9a: a week saved ahead in 1.2 isn't its last week")
    func weekSavedAheadIsNotLastOpened() throws {
        let d = AR13Day(2026, 12, 2, appVersion: "1.2")
        let card = try #require(d.store.selectedWeek?.categories.first)
        let id = try #require(d.store.addTask(categoryID: card.id, title: "Submit form", mode: .carryOver))
        d.store.setTaskExpiry(categoryID: card.id, taskID: id, lastDay: DayKey(year: 2026, month: 12, day: 4))
        d.store.navigateToDate(d.at(2026, 12, 16))
        _ = d.store.addTask(categoryID: try #require(d.store.selectedWeek?.categories.first).id, title: "Call the bank", mode: .oneTime)
        d.relaunch(on: d.at(2026, 12, 16), appVersion: "1.3")
        #expect(d.titles(inWeek: DayKey(year: 2026, month: 12, day: 14)).contains("Submit form"))
    }

    /// Must not change: an install that never ran 1.2 has nothing to keep.
    @Test("9a: a 1.3 install keeps a deadline gone by, late")
    func newInstallKeepsDeadline() throws {
        let d = AR13Day(2026, 12, 9)
        let card = try #require(d.store.selectedWeek?.categories.first)
        let id = try #require(d.store.addTask(categoryID: card.id, title: "Submit form", mode: .carryOver))
        d.store.setTaskExpiry(categoryID: card.id, taskID: id, lastDay: DayKey(year: 2026, month: 12, day: 11))
        d.relaunch(on: d.at(2026, 12, 16), appVersion: "1.3")
        #expect(d.titles(inWeek: DayKey(year: 2026, month: 12, day: 14)).contains("Submit form"))
    }

    // MARK: JB on the phone, 2026-12-16

    @Test("Bass quiz: added in this week, Don't Hide keeps it here")
    func bassQuizStays() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 16))
        let placed = try #require(p.smartAdd("Bass quiz second tuesday of every month", in: "Errands"))
        #expect(placed.weekStart == DayKey(year: 2026, month: 12, day: 14), "\(placed.weekStart)")
        p.store.setHideUntil(categoryID: p.cardID("Errands"), taskID: placed.id, .always)
        #expect(p.store.selectedWeek?.startDay == DayKey(year: 2026, month: 12, day: 14))
        #expect(p.store.selectedWeek?.categories.flatMap(\.tasks).contains { $0.id == placed.id } == true)
    }

    @Test("A model's empty list for dated words is a checkbox; a list word keeps it")
    func noEmptyListForADate() {
        let model = ParsedTask(title: "Dancing lessons", type: .list, mode: .carryOver)
        #expect(TaskTextHints.noEmptyListForADate(model, typed: "Dancing lessons last friday of every month").type == .checkbox)
        let packing = ParsedTask(title: "Packing list", type: .list, mode: .carryOver)
        #expect(TaskTextHints.noEmptyListForADate(packing, typed: "Packing list friday").type == .list)
    }

    @Test("An amount every Monday is a Day goal on Monday, staying in this week")
    func amountEveryWeekdayIsADayGoal() throws {
        var model = ParsedTask(title: "Twenty pushups", type: .goal, mode: .repeating)
        model.goalTarget = 20
        model.day = 2
        let task = TaskTextHints.refine(model, from: "Twenty pushups every monday")
        #expect(task.goalPeriod == .day)
        #expect(task.goalWeekdays == [2])
        #expect(task.goalDays == 1)
        #expect(task.goalTarget == 20)
        #expect(task.mode == .repeating)
        #expect(task.day == nil)
        let run = TaskTextHints.refine(SmartAddReading.rulesTask("run 3 miles every saturday"), from: "run 3 miles every saturday")
        #expect(run.goalPeriod == .day && run.goalWeekdays == [7] && run.goalTarget == 3, "\(run)")
        // Unchanged: two days are a days plan already; a checkbox every Monday stays one.
        #expect(TaskTextHints.refine(SmartAddReading.rulesTask("gym every monday"), from: "gym every monday").type == .checkbox)
    }

    // MARK: 6: Mark Done after the week turns

    @Test("6: Mark Done on Sunday night's alert, tapped Monday, checks off the Carry Over task's copy")
    func markDoneAfterWeekTurns() throws {
        let d = AR13Day(2026, 12, 20)
        let card = try #require(d.store.selectedWeek?.categories.first)
        let id = try #require(d.store.addTask(categoryID: card.id, title: "Take out trash", mode: .carryOver))
        d.store.setTaskTime(categoryID: card.id, taskID: id, time: 21 * 60, alertMinutesBefore: 0)
        let alert = try #require(d.store.timeAlerts.first { $0.title == "Take out trash" && $0.day == DayKey(year: 2026, month: 12, day: 20) })
        d.clock.now = d.at(2026, 12, 21, 8)
        d.store.navigateToDate(d.clock.now)
        #expect(d.store.completeFromAlert(line: alert.line, day: alert.from))
        let lines = TaskLines(d.store.weeks)
        let copy = d.store.selectedWeek?.categories.flatMap(\.tasks).first { lines.first(of: $0.id) == alert.line }
        #expect(copy?.isCompleted == true)
    }

    @Test("6: a Repeating task's alert from last week checks off nothing this week")
    func markDoneAfterWeekTurnsRepeating() throws {
        let d = AR13Day(2026, 12, 20)
        let card = try #require(d.store.selectedWeek?.categories.first)
        let id = try #require(d.store.addTask(categoryID: card.id, title: "Water plants", mode: .repeating))
        d.store.setTaskTime(categoryID: card.id, taskID: id, time: 21 * 60, alertMinutesBefore: 0)
        let alert = try #require(d.store.timeAlerts.first { $0.title == "Water plants" && $0.day == DayKey(year: 2026, month: 12, day: 20) })
        d.clock.now = d.at(2026, 12, 21, 8)
        d.store.navigateToDate(d.clock.now)
        #expect(!d.store.completeFromAlert(line: alert.line, day: alert.from))
    }

    // MARK: 12: 24-hour times

    @Test("12: 24-hour times are read", arguments: [("Call mom friday 21:00", 1260), ("Dentist friday 14:30", 870), ("Gym today 06:30", 390), ("Train 07:15", 435)])
    func twentyFourHour(words: String, minutes: Int) {
        #expect(TaskTextHints.timeOfDayFound(words)?.minutes == minutes)
    }

    @Test("12: unchanged: \"at 5\" is 5 PM, \"9am\" 9, and a bare 10:30 is no time")
    func twelveHourUnchanged() {
        #expect(TaskTextHints.timeOfDayFound("Call mom at 5")?.minutes == 17 * 60)
        #expect(TaskTextHints.timeOfDayFound("Call mom 9am")?.minutes == 9 * 60)
        #expect(TaskTextHints.timeOfDayFound("Read chapter 10:30") == nil)
        for words in ["Read John 13:34", "Watch 20:20 documentary", "Run marathon in 03:45", "Shift wed 13:00-21:00"] {
            #expect(TaskTextHints.timeOfDayFound(words) == nil, "\(words)")
        }
        for words in ["Plank 01:30", "Hold 00:45", "Read Luke 15:11-32", "Matthew 18:20", "score 14:12",
                      "Run 5k in 22:30", "Half marathon 1:13:45", "Dentist 14:30"] {
            #expect(TaskTextHints.timeOfDayFound(words) == nil, "\(words)")
        }
    }

    // MARK: 8, 13: pasted lines and Tab

    @Test("13: a Tab ends a line as Return does")
    func tabEndsALine() throws {
        let typed = try #require(TypedLines("Milk\tEggs"))
        #expect(typed.lines == ["Milk"])
        #expect(typed.rest == "Eggs")
    }

    @Test("8: a paste's last line is a line too")
    func pastedLastLine() throws {
        let typed = try #require(TypedLines("Milk\nEggs\nBread")).restAsALine
        #expect(typed.lines == ["Milk", "Eggs", "Bread"])
        #expect(typed.rest.isEmpty)
        #expect(TypedLines("Milk\n")!.restAsALine.lines == ["Milk"])
    }

    @Test("8: a paste is told from Return by what was inserted")
    func pasteOrReturn() {
        #expect(TypedLines.pastesLines(from: "", to: "Milk\nEggs"))
        #expect(TypedLines.pastesLines(from: "Buy ", to: "Buy Milk\nEggs\n"))
        #expect(TypedLines.pastesLines(from: "a long selected line", to: "Milk\nEggs"), "over a longer selection")
        #expect(!TypedLines.pastesLines(from: "Call mom", to: "Call mom\n"), "Return")
        #expect(!TypedLines.pastesLines(from: "Call dont friday", to: "Call don't\n friday"), "Return mid-line after an autocorrection")
        #expect(!TypedLines.pastesLines(from: "Call mo", to: "Call mom \n"), "a QuickType word, then Return")
        #expect(!TypedLines.pastesLines(from: "Milk", to: "Milk eggs"), "no line break")
        #expect(!TypedLines.pastesLines(from: "", to: "Dentist Dec 22\n"), "one line with its break: typed at once by a UI test, read as Return")
        #expect(!TypedLines.pastesLines(from: "", to: "d"), "a key")
        #expect(!TypedLines.pastesLines(from: "", to: "run 5 miles a week\n\n"), "Returns alone after a line")
    }

    // MARK: 5, 15, 16, 18: words

    @Test("5, 16, 18: Help says the gone-by day rule, finds search and App Icon, and bakes pies")
    func helpWords() {
        let text = HelpSheet.sections.flatMap(\.items).map { "\($0.title) \($0.detail)" }.joined(separator: " ")
        #expect(!text.contains("A new task given a day gone by goes into next week"))
        #expect(!text.contains("Chen 2 pies"))
        #expect(text.contains("Bake 2 pies"))
        #expect(!HelpSearch.entries(matching: "search").isEmpty)
        #expect(!HelpSearch.entries(matching: "app icon").isEmpty)
    }

    @Test("15: What's New points to the bar over the keyboard")
    func whatsNewBar() {
        let text = WhatsNew.items.map(\.detail).joined(separator: " ")
        #expect(!text.contains("beside Add Task"))
        #expect(text.contains("bar over the keyboard"))
    }
}

/// The regression review's last note (2026-12-16): a 24-hour range isn't a date, its times stay
/// in the name.
@MainActor struct TwentyFourHourRangeTests {
    @Test("“Shift 13:00-21:00” keeps its times and gets no date", arguments: ["Shift 13:00-21:00", "Shift wed 13:00-21:00"])
    func rangeKept(words: String) {
        let r = SmartAddReading.read(words, today: DayKey(year: 2026, month: 12, day: 16), firstWeekday: 2, calendar: .weekDates())
        #expect(r.task.lastDay == nil, "no date read from a time range")
        if r.readsAnything { #expect(r.task.title.contains("13:00-21:00"), "'\(r.task.title)'") }
        #expect(TypedDate.isWrittenOutDate("Dec 12-15") && TypedDate.isWrittenOutDate("12/15") && TypedDate.isWrittenOutDate("2026-12-16"))
    }
}
