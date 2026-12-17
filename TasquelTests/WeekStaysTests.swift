import Foundation
import Testing
@testable import Tasquel

/// A task that goes into another week leaves the screen where it is (the user, 2026-12-08:
/// "Keep the week where it is when a task is assigned to a future week, with a pop-up …
/// followed by keeping the task … in the current week for 3 seconds with a 'Moving to week
/// of …' with countdown under the task before it disappears"). The store keeps what left
/// (`leaving`), the card shows it in its old place, faded, until its countdown ends.
@MainActor
private func makeIsolatedStore(clock: TestClock) -> ChecklistStore {
    let directory = FileManager.default.temporaryDirectory.appending(path: "WeekStaysTests-\(UUID().uuidString)")
    try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let defaults = UserDefaults(suiteName: "WeekStaysTests-\(UUID().uuidString)")!
    return ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
}

@MainActor
struct WeekStaysTests {
    private func day(_ d: Int) -> DayKey { DayKey(year: 2099, month: 3, day: d) }

    /// Wednesday, March 4, 2099: the week of Mon Mar 2.
    private func store() -> (ChecklistStore, TestClock, UUID) {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        return (store, clock, store.selectedWeek!.categories[0].id)
    }

    @Test("A one-time task dated into a later week leaves from its place, with no Undo; the screen stays")
    func datedTaskLeaves() throws {
        let (store, _, card) = store()
        let first = try #require(store.addTask(categoryID: card, title: "First", mode: .oneTime))
        let exam = try #require(store.addTask(categoryID: card, title: "Exam", mode: .oneTime))
        let order = store.selectedWeek!.categories[0].orderedTasks(firstWeekday: store.firstWeekday).map(\.id)
        let before = order.firstIndex(of: exam).flatMap { $0 > 0 ? order[$0 - 1] : nil }
        let viewed = store.selectedWeek!.startDay
        store.setTaskDate(categoryID: card, taskID: exam, lastDay: day(20))

        #expect(store.selectedWeek!.startDay == viewed, "the store's week doesn't move")
        #expect(store.viewedTask(card, exam) == nil, "gone from this week")
        let leaving = try #require(store.leaving.first)
        #expect(store.leaving.count == 1)
        #expect(leaving.task.title == "Exam" && leaving.categoryID == card && leaving.weekStart == viewed)
        #expect(leaving.target == day(16), "the week of its date")
        #expect(leaving.after == before, "its place: after the task before it")
        #expect(!leaving.canUndo, "moved, not added")
        #expect(!leaving.countsDown, "waiting for the pop-up")
        #expect(store.addedElsewhere?.weekStart == day(16), "the pop-up's word")
        _ = first
    }

    @Test("A new task for a day gone by leaves from the top of the unpinned ones, with Undo")
    func newTaskLeaves() throws {
        let (store, _, card) = store()
        let pinned = try #require(store.addTask(categoryID: card, title: "Pinned", mode: .oneTime))
        store.setTaskPinned(categoryID: card, taskID: pinned, pinned: true)
        _ = store.addTask(categoryID: card, title: "Other", mode: .oneTime)
        var parsed = ParsedTask(title: "Call dentist", mode: .oneTime)
        parsed.keepsMode = true  // One-Time picked: a day gone by sends it to next week (typed, it stays here: pick 4a, 2026-12-16).
        parsed.day = 2  // Monday: gone by on a Wednesday
        let placed = try #require(store.placeParsedTask(parsed, categoryID: card))
        #expect(placed.weekStart == day(9))
        let leaving = try #require(store.leaving.first)
        #expect(leaving.id == placed.id && leaving.task.title == "Call dentist")
        #expect(leaving.target == day(9) && leaving.categoryID == card)
        #expect(leaving.after == pinned, "first among the unpinned, where a new task goes")
        #expect(leaving.canUndo)
    }

    @Test("Undo while it's leaving takes the new task back from the week it went to")
    func undoWhileLeaving() throws {
        let (store, _, card) = store()
        var parsed = ParsedTask(title: "Call dentist", mode: .oneTime)
        parsed.keepsMode = true  // One-Time picked: a day gone by sends it to next week (typed, it stays here: pick 4a, 2026-12-16).
        parsed.day = 2
        let placed = try #require(store.placeParsedTask(parsed, categoryID: card))
        #expect(store.hasTask(placed.id, inWeekStarting: day(9)))
        store.undoLeaving(placed.id)
        #expect(!store.hasTask(placed.id, inWeekStarting: day(9)), "taken back")
        #expect(store.leaving.isEmpty)
        #expect(store.addedElsewhere == nil, "no pop-up for something taken back")
    }

    @Test("The countdown starts once the pop-up goes; its end takes the row away")
    func countdown() throws {
        let (store, _, card) = store()
        var parsed = ParsedTask(title: "Call dentist", mode: .oneTime)
        parsed.keepsMode = true  // One-Time picked: a day gone by sends it to next week (typed, it stays here: pick 4a, 2026-12-16).
        parsed.day = 2
        let placed = try #require(store.placeParsedTask(parsed, categoryID: card))
        store.startLeavingCountdown()
        #expect(store.leaving.first?.countsDown == true)
        store.endLeaving(placed.id)
        #expect(store.leaving.isEmpty)
        #expect(store.hasTask(placed.id, inWeekStarting: day(9)), "it stays where it went")
    }

    @Test("Going to another week ends what was leaving this one")
    func weekChangeEndsIt() throws {
        let (store, clock, card) = store()
        var parsed = ParsedTask(title: "Call dentist", mode: .oneTime)
        parsed.keepsMode = true  // One-Time picked: a day gone by sends it to next week (typed, it stays here: pick 4a, 2026-12-16).
        parsed.day = 2
        _ = try #require(store.placeParsedTask(parsed, categoryID: card))
        store.navigateToDate(clock.weeks(1, from: clock.now))
        #expect(store.leaving.isEmpty)
    }

    @Test("A task added in its own week leaves nothing")
    func staysHere() throws {
        let (store, _, card) = store()
        var parsed = ParsedTask(title: "Call dentist", mode: .oneTime)
        parsed.keepsMode = true  // One-Time picked: a day gone by sends it to next week (typed, it stays here: pick 4a, 2026-12-16).
        parsed.day = 6  // Friday: still to come
        _ = try #require(store.placeParsedTask(parsed, categoryID: card))
        #expect(store.leaving.isEmpty)
    }

    @Test("Where it went: this week, next week, or the week of a date, with the year when not this year's")
    func weekPhrase() {
        let (store, _, _) = store()
        #expect(store.weekPhrase(day(2)) == "this week")
        #expect(store.weekPhrase(day(9)) == "next week")
        #expect(store.weekPhrase(day(16)) == "the week of Mar 16")
        #expect(store.weekPhrase(DayKey(year: 2100, month: 1, day: 4)) == "the week of Jan 4, 2100")
    }
}
