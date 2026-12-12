import Foundation
import Testing
@testable import Tasquel

@MainActor
private func makeIsolatedStore(clock: TestClock, directory: URL? = nil, suite: String? = nil) -> ChecklistStore {
    let directory = directory ?? FileManager.default.temporaryDirectory.appending(path: "SkipThisWeekTests-\(UUID().uuidString)")
    try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let defaults = UserDefaults(suiteName: suite ?? "SkipThisWeekTests-\(UUID().uuidString)")!
    return ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
}

/// Skip on a repeating task's swipe, beside the trash (the user, 2026-12-08: "a second button
/// next to the trash icon that only appears for repeating tasks"): gone from this week only,
/// back the week after, unchecked, as a deleted one never is (a deleted repeating task stops
/// repeating). The skipped task is kept with its week (`Week.skippedTasks`), so the week after
/// is built from it, a copy saved ahead keeps following it, and its line goes on.
@MainActor
struct SkipThisWeekTests {
    private func day(_ d: Int) -> DayKey { DayKey(year: 2099, month: 3, day: d) }

    /// Wednesday, March 4, 2099, with "Gym" repeating in the first card.
    private func setUp() throws -> (ChecklistStore, TestClock, UUID, UUID) {
        let clock = TestClock(2099, 3, 4)
        let store = makeIsolatedStore(clock: clock)
        let card = store.selectedWeek!.categories[0].id
        let gym = try #require(store.addTask(categoryID: card, title: "Gym", mode: .repeating))
        return (store, clock, card, gym)
    }

    private func titles(_ week: Week?) -> [String] {
        week?.categories[0].tasks.map(\.title) ?? []
    }

    @Test("Skipped: gone from this week, with Undo; the week after has it, unchecked")
    func skipThisWeek() throws {
        let (store, clock, card, gym) = try setUp()
        store.toggleTask(categoryID: card, taskID: gym)
        store.skipThisWeek(categoryID: card, taskID: gym)
        #expect(!titles(store.selectedWeek).contains("Gym"), "gone from this week")
        #expect(store.lastDelete?.verb == "Skipped")
        #expect(store.lastDelete?.symbol == "forward.end")

        store.navigateToDate(clock.weeks(1, from: clock.now))
        let next = try #require(store.selectedWeek?.categories[0].tasks.first { $0.title == "Gym" }, "back the week after")
        #expect(next.mode == .repeating && !next.isCompleted)
    }

    @Test("Undo puts it back")
    func undo() throws {
        let (store, _, card, gym) = try setUp()
        store.skipThisWeek(categoryID: card, taskID: gym)
        store.undoLastDelete()
        #expect(store.viewedTask(card, gym) != nil)
        #expect((store.selectedWeek?.skippedTasks ?? []).isEmpty)
    }

    @Test("Only a repeating task is skipped")
    func onlyRepeating() throws {
        let (store, _, card, _) = try setUp()
        let call = try #require(store.addTask(categoryID: card, title: "Call mom", mode: .carryOver))
        store.skipThisWeek(categoryID: card, taskID: call)
        #expect(store.viewedTask(card, call) != nil)
        #expect(store.lastDelete == nil)
    }

    @Test("A copy saved ahead in next week keeps following it")
    func savedNextWeekKeepsIt() throws {
        let (store, clock, card, gym) = try setUp()
        store.navigateToDate(clock.weeks(1, from: clock.now))
        _ = store.addTask(categoryID: store.selectedWeek!.categories[0].id, title: "Saved", mode: .oneTime)
        #expect(titles(store.selectedWeek).contains("Gym"))
        store.navigateToDate(clock.now)
        store.skipThisWeek(categoryID: card, taskID: gym)
        store.navigateToDate(clock.weeks(1, from: clock.now))
        #expect(titles(store.selectedWeek).filter { $0 == "Gym" }.count == 1, "still there, once")
    }

    @Test("Skipped in next week: not synced back there; the week after has it")
    func skipInALaterWeek() throws {
        let (store, clock, _, _) = try setUp()
        store.navigateToDate(clock.weeks(1, from: clock.now))
        let next = store.selectedWeek!
        let copy = try #require(next.categories[0].tasks.first { $0.title == "Gym" })
        store.skipThisWeek(categoryID: next.categories[0].id, taskID: copy.id)
        store.navigateToDate(clock.now)
        store.navigateToDate(clock.weeks(1, from: clock.now))
        #expect(!titles(store.selectedWeek).contains("Gym"), "skipped there: sync doesn't bring it back")
        store.navigateToDate(clock.weeks(2, from: clock.now))
        #expect(titles(store.selectedWeek).contains("Gym"), "the week after")
    }

    @Test("Its line goes on through a skipped copy: the week after's copy is still Gym's")
    func lineGoesOn() throws {
        let (store, clock, _, gym) = try setUp()
        // Next week saved, its copy of Gym skipped there; the week after saved too.
        store.navigateToDate(clock.weeks(1, from: clock.now))
        let nextCard = store.selectedWeek!.categories[0].id
        _ = store.addTask(categoryID: nextCard, title: "Saved", mode: .oneTime)
        let skipped = try #require(store.selectedWeek?.categories[0].tasks.first { $0.title == "Gym" })
        store.skipThisWeek(categoryID: nextCard, taskID: skipped.id)
        store.navigateToDate(clock.weeks(2, from: clock.now))
        _ = store.addTask(categoryID: store.selectedWeek!.categories[0].id, title: "Saved too", mode: .oneTime)
        let later = try #require(store.selectedWeek?.categories[0].tasks.first { $0.title == "Gym" })
        #expect(later.copiedFrom == skipped.id, "copied from the skipped one")
        #expect(TaskLines(store.weeks).first(of: later.id) == gym)
    }

    @Test("Kept after a relaunch: a week later, it's back")
    func survivesRelaunch() throws {
        let clock = TestClock(2099, 3, 4)
        let directory = FileManager.default.temporaryDirectory.appending(path: "SkipThisWeekTests-\(UUID().uuidString)")
        let suite = "SkipThisWeekTests-\(UUID().uuidString)"
        let store = makeIsolatedStore(clock: clock, directory: directory, suite: suite)
        let card = store.selectedWeek!.categories[0].id
        let gym = try #require(store.addTask(categoryID: card, title: "Gym", mode: .repeating))
        store.skipThisWeek(categoryID: card, taskID: gym)
        #expect(store.selectedWeek?.skippedTasks?.map(\.task.title) == ["Gym"])

        clock.now = clock.weeks(1, from: clock.now)
        let again = makeIsolatedStore(clock: clock, directory: directory, suite: suite)
        #expect(titles(again.selectedWeek).contains("Gym"))
        let lastWeek = again.weeks.first { $0.startDay == day(2) }
        #expect(lastWeek?.skippedTasks?.map(\.task.title) == ["Gym"], "kept with its week")
    }
}
