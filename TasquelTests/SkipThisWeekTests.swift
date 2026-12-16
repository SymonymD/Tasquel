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

    @Test("Skipped: gone from this week, no Undo message (it counted down first); the week after has it, unchecked")
    func skipThisWeek() throws {
        let (store, clock, card, gym) = try setUp()
        store.toggleTask(categoryID: card, taskID: gym)
        store.skipThisWeek(categoryID: card, taskID: gym)
        #expect(!titles(store.selectedWeek).contains("Gym"), "gone from this week")
        #expect(store.lastDelete == nil, "Undo was under it while it counted down (the user, 2026-12-12)")

        store.navigateToDate(clock.weeks(1, from: clock.now))
        let next = try #require(store.selectedWeek?.categories[0].tasks.first { $0.title == "Gym" }, "back the week after")
        #expect(next.mode == .repeating && !next.isCompleted)
    }

    @Test("Skip counts down with the task still there; Undo keeps it, Confirm skips it")
    func countsDownFirst() throws {
        let (store, _, card, gym) = try setUp()
        store.beginSkip(categoryID: card, taskID: gym)
        #expect(store.viewedTask(card, gym) != nil, "still there while it counts down")
        #expect(store.pendingSkips.map(\.taskID) == [gym])
        store.cancelSkip(gym)
        #expect(store.pendingSkips.isEmpty)
        #expect(store.viewedTask(card, gym) != nil, "Undo keeps it")
        #expect((store.selectedWeek?.skippedTasks ?? []).isEmpty)

        store.beginSkip(categoryID: card, taskID: gym)
        store.confirmSkip(gym)
        #expect(store.viewedTask(card, gym) == nil, "Confirm skips it now")
        #expect(store.selectedWeek?.skippedTasks?.map(\.task.title) == ["Gym"])
        #expect(store.pendingSkips.isEmpty)
    }

    /// Waits for the store's own timer to skip it, up to 200 looks 50 ms apart: on a busy main
    /// thread (the full suite, 2026-12-16) it runs late, and a fixed wait against the clock
    /// failed there while the skip still came, a moment later. Counted in looks, not by the
    /// clock: another test held the main thread ~18 s on iOS 27.2, and a deadline by the clock
    /// had passed by the first look after it, before the timer's turn, queued behind it.
    private func waitFor(_ store: ChecklistStore, looks: Int = 200, _ done: () -> Bool) async throws {
        for _ in 0..<looks where !done() { try await Task.sleep(for: .milliseconds(50)) }
    }

    @Test("Its countdown over, it's skipped, even with its card closed (the store's own timer)")
    func countdownEnds() async throws {
        let (store, _, card, gym) = try setUp()
        store.skipCountdown = 0.1
        store.beginSkip(categoryID: card, taskID: gym)
        try await waitFor(store) { store.pendingSkips.isEmpty }
        #expect(store.viewedTask(card, gym) == nil)
        #expect(store.pendingSkips.isEmpty)
    }

    @Test("Undo, then Skip again: the first Skip's timer doesn't cut the second one short")
    func undoThenSkipAgain() async throws {
        let (store, _, card, gym) = try setUp()
        store.skipCountdown = 0.3
        store.beginSkip(categoryID: card, taskID: gym)
        store.cancelSkip(gym)
        try await Task.sleep(for: .seconds(0.2))
        store.skipCountdown = 30
        store.beginSkip(categoryID: card, taskID: gym)
        try await Task.sleep(for: .seconds(0.8))
        #expect(store.viewedTask(card, gym) != nil, "still counting down")
        #expect(store.pendingSkips.count == 1)
    }

    @Test("Bouncing away, it's still there until the bounce is over; the countdown's timer doesn't cut it short")
    func vanishThenSkip() async throws {
        let (store, _, card, gym) = try setUp()
        store.skipCountdown = 0.1
        store.beginSkip(categoryID: card, taskID: gym)
        store.beginSkipVanish(gym, lasting: 1)
        #expect(store.pendingSkips.first?.isVanishing == true)
        try await Task.sleep(for: .seconds(0.8))
        #expect(store.viewedTask(card, gym) != nil, "the countdown's own timer left it to the bounce")
        try await waitFor(store) { store.pendingSkips.isEmpty }
        #expect(store.viewedTask(card, gym) == nil, "skipped once it's over, with its card closed too")
        #expect(store.pendingSkips.isEmpty)
    }

    @Test("The bounce: up a little, down, back, then away to nothing")
    func vanishShape() {
        #expect(SkipVanish.scale(0) == 1)
        #expect(abs(SkipVanish.scale(0.18) - 1.06) < 0.001, "swells")
        #expect(abs(SkipVanish.scale(0.38) - 0.84) < 0.001, "dips")
        #expect(abs(SkipVanish.scale(0.52) - 0.92) < 0.001, "bounces back")
        #expect(SkipVanish.scale(1) < 0.05, "shrunk away")
        #expect(SkipVanish.opacity(0.5) == 1 && SkipVanish.opacity(1) == 0)
    }

    @Test("A week change skips what's counting down, in its own week")
    func weekChangeSkipsIt() throws {
        let (store, clock, card, gym) = try setUp()
        store.beginSkip(categoryID: card, taskID: gym)
        store.navigateToDate(clock.weeks(1, from: clock.now))
        #expect(store.pendingSkips.isEmpty)
        #expect(titles(store.selectedWeek).contains("Gym"), "next week has it")
        store.navigateToDate(clock.now)
        #expect(!titles(store.selectedWeek).contains("Gym"), "skipped this week")
        #expect(store.selectedWeek?.skippedTasks?.map(\.task.title) == ["Gym"])
    }

    @Test("Only a repeating task is skipped")
    func onlyRepeating() throws {
        let (store, _, card, _) = try setUp()
        let call = try #require(store.addTask(categoryID: card, title: "Call mom", mode: .carryOver))
        store.beginSkip(categoryID: card, taskID: call)
        #expect(store.pendingSkips.isEmpty)
        store.skipThisWeek(categoryID: card, taskID: call)
        #expect(store.viewedTask(card, call) != nil)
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
