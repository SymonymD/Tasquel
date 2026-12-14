//
//  CopyRuleTests.swift
//  TasquelTests
//
//  1.2 step 1 (docs/plans/2026-11-17-step-1-copies.md): one rule for whether a week already
//  has a task. These pin down what sync and bringing a task back do, so the change to one
//  rule can't change anything else. Tests named "Changed:" are the deliberate changes.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
private func copyStore(_ clock: TestClock) -> ChecklistStore {
    let url = FileManager.default.temporaryDirectory.appending(path: "CopyRule-\(UUID().uuidString)")
    try! FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return ChecklistStore(directory: url, defaults: UserDefaults(suiteName: "CopyRule-\(UUID().uuidString)")!,
                          now: { clock.now }, calendar: { clock.calendar })
}

private func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }

private func task(_ title: String, _ mode: TaskMode, carriedFrom: UUID? = nil, repeatsFrom: UUID? = nil,
                  isCompleted: Bool = false, edited: Bool = false) -> ChecklistTask {
    var task = ChecklistTask(title: title, isCompleted: isCompleted, mode: mode)
    task.carriedFrom = carriedFrom
    task.repeatsFrom = repeatsFrom
    task.isUserEdited = edited
    return task
}

@MainActor @Suite(.serialized)
struct CopyRuleTests {
    let clock = TestClock(2099, 3, 4)  // a Wednesday; weeks from Monday
    var this: Date { clock.now }
    var next: Date { clock.weeks(1, from: clock.now) }
    // The Mondays of last week, this week and next week.
    let lastStart = day(2099, 2, 23), thisStart = day(2099, 3, 2), nextStart = day(2099, 3, 9)

    private func card(_ store: ChecklistStore, _ name: String) throws -> Tasquel.Category {
        try #require(store.selectedWeek?.categories.first { $0.name == name }, "no \(name) in the week viewed")
    }

    private func titles(_ store: ChecklistStore, _ name: String) -> [String] {
        store.selectedWeek?.categories.first { $0.name == name }?.tasks.map(\.title) ?? []
    }

    /// A store viewing this week with the cards named, and next week saved (a task in its
    /// Other card), so next week syncs with this week each time it's viewed.
    private func storeWithNextWeekSaved(_ names: [String]) throws -> ChecklistStore {
        let store = copyStore(clock)
        for name in names + ["Other"] { store.addCategory(name: name, symbol: "star") }
        store.navigateToDate(next)
        try #require(store.addTask(categoryID: card(store, "Other").id, title: "Saves next week", mode: .oneTime) != nil)
        store.navigateToDate(this)
        return store
    }

    // MARK: Carry Over

    @Test("A copy linked to its source's own source is next week's copy: it follows, and no second one comes")
    func carryOverCopyLinkedToSourcesSource() throws {
        let store = copyStore(clock)
        let first = task("Report", .carryOver)
        var source = task("Report final", .carryOver, carriedFrom: first.id)
        source.hasOwnTitle = true
        let copy = task("Report", .carryOver, carriedFrom: first.id)
        store.weeks = [
            Week(startDay: lastStart, categories: [Category(name: "Work", symbol: "star", tasks: [first])]),
            Week(startDay: thisStart, categories: [Category(name: "Work", symbol: "star", tasks: [source])]),
            Week(startDay: nextStart, categories: [Category(name: "Work", symbol: "star", tasks: [copy])]),
        ]
        store.navigateToDate(next)
        let tasks = try card(store, "Work").tasks
        #expect(tasks.map(\.title) == ["Report final"])
        #expect(tasks.first?.id == copy.id && tasks.first?.carriedFrom == source.id)
    }

    @Test("A copy linked further back is still next week's copy: one, not two")
    func carryOverCopyLinkedFurtherBack() throws {
        let store = copyStore(clock)
        let first = task("Report", .carryOver)
        let between = task("Report", .carryOver, carriedFrom: first.id)
        let source = task("Report", .carryOver, carriedFrom: between.id)
        let copy = task("Report", .carryOver, carriedFrom: first.id)
        store.weeks = [
            Week(startDay: day(2099, 2, 16), categories: [Category(name: "Work", symbol: "star", tasks: [first])]),
            Week(startDay: lastStart, categories: [Category(name: "Work", symbol: "star", tasks: [between])]),
            Week(startDay: thisStart, categories: [Category(name: "Work", symbol: "star", tasks: [source])]),
            Week(startDay: nextStart, categories: [Category(name: "Work", symbol: "star", tasks: [copy])]),
        ]
        store.navigateToDate(next)
        #expect(titles(store, "Work") == ["Report"])
    }

    @Test("A task typed into next week by hand, with the same name and mode, is its copy there: no second one")
    func carryOverTypedAgainNextWeek() throws {
        let store = try storeWithNextWeekSaved(["Home"])
        store.navigateToDate(next)
        _ = store.addTask(categoryID: try card(store, "Home").id, title: "Call mom", mode: .carryOver)
        store.navigateToDate(this)
        _ = store.addTask(categoryID: try card(store, "Home").id, title: "Call mom", mode: .carryOver)
        store.navigateToDate(next)
        #expect(titles(store, "Home") == ["Call mom"])
    }

    @Test("A copy changed to One-Time next week is still its copy: the task isn't copied again")
    func carryOverCopyChangedNextWeek() throws {
        let store = try storeWithNextWeekSaved(["Home"])
        _ = store.addTask(categoryID: try card(store, "Home").id, title: "Laundry", mode: .carryOver)
        store.navigateToDate(next)
        let copy = try #require(try card(store, "Home").tasks.first { $0.title == "Laundry" })
        store.updateTaskMode(categoryID: try card(store, "Home").id, taskID: copy.id, mode: .oneTime)
        store.navigateToDate(this)
        store.navigateToDate(next)
        #expect(titles(store, "Home") == ["Laundry"])
        #expect(try card(store, "Home").tasks.first?.mode == .oneTime)
    }

    @Test("A checked copy made before copies were linked still counts by name, and isn't adopted")
    func checkedUnlinkedCopyCounts() throws {
        let store = copyStore(clock)
        let source = task("Grocery", .carryOver)
        let old = task("Grocery", .carryOver, isCompleted: true)
        store.weeks = [
            Week(startDay: thisStart, categories: [Category(name: "Errands", symbol: "cart", tasks: [source])]),
            Week(startDay: nextStart, categories: [Category(name: "Errands", symbol: "cart", tasks: [old])]),
        ]
        store.navigateToDate(next)
        let tasks = try card(store, "Errands").tasks
        #expect(tasks.map(\.id) == [old.id])
        #expect(tasks.first?.carriedFrom == nil && tasks.first?.isCompleted == true)
    }

    @Test("Changed: Gym on Monday and Gym on Wednesday both carry into a saved next week",
          .disabled("A day is a date off Repeating since 2026-12-13 (JB's try-out): their copies carry dates from this week, not days"))
    func sameNameOtherDayCarries() throws {
        let store = try storeWithNextWeekSaved(["Health"])
        let health = try card(store, "Health").id
        let monday = try #require(store.addTask(categoryID: health, title: "Gym", mode: .carryOver))
        store.setTaskDay(categoryID: health, taskID: monday, day: 2)
        store.navigateToDate(next)
        store.navigateToDate(this)
        let wednesday = try #require(store.addTask(categoryID: health, title: "Gym", mode: .carryOver))
        store.setTaskDay(categoryID: health, taskID: wednesday, day: 4)
        store.navigateToDate(next)
        #expect(try card(store, "Health").tasks.map(\.dayOfWeek) == [2, 4])
    }

    @Test("Changed: a One-Time task of the same name next week doesn't stop a carry-over: both are there")
    func oneTimeByHandDoesntStopCarryOver() throws {
        let store = try storeWithNextWeekSaved(["Home"])
        store.navigateToDate(next)
        _ = store.addTask(categoryID: try card(store, "Home").id, title: "Call mom", mode: .oneTime)
        store.navigateToDate(this)
        _ = store.addTask(categoryID: try card(store, "Home").id, title: "Call mom", mode: .carryOver)
        store.navigateToDate(next)
        #expect(try card(store, "Home").tasks.map(\.mode) == [.oneTime, .carryOver])
        #expect(try card(store, "Home").duplicateTaskIDs.count == 2, "both marked Duplicate")
    }

    @Test("Changed: names compare as the Duplicate mark does: “call  Mom” typed next week is this week's “Call mom”")
    func namesCompareAsDuplicates() throws {
        let store = try storeWithNextWeekSaved(["Home"])
        store.navigateToDate(next)
        _ = store.addTask(categoryID: try card(store, "Home").id, title: "call  Mom", mode: .carryOver)
        store.navigateToDate(this)
        _ = store.addTask(categoryID: try card(store, "Home").id, title: "Call mom", mode: .carryOver)
        store.navigateToDate(next)
        #expect(titles(store, "Home") == ["call  Mom"])
    }

    // MARK: Repeating

    @Test("A repeating copy linked to its source's own source follows, and no second one comes")
    func repeatingCopyLinkedToSourcesSource() throws {
        let store = copyStore(clock)
        let first = task("Gym", .repeating)
        let source = task("Gym 6am", .repeating, repeatsFrom: first.id)
        let copy = task("Gym", .repeating, repeatsFrom: first.id)
        store.weeks = [
            Week(startDay: lastStart, categories: [Category(name: "Health", symbol: "heart", tasks: [first])]),
            Week(startDay: thisStart, categories: [Category(name: "Health", symbol: "heart", tasks: [source])]),
            Week(startDay: nextStart, categories: [Category(name: "Health", symbol: "heart", tasks: [copy])]),
        ]
        store.navigateToDate(next)
        let tasks = try card(store, "Health").tasks
        #expect(tasks.map(\.title) == ["Gym 6am"])
        #expect(tasks.first?.id == copy.id && tasks.first?.repeatsFrom == source.id)
    }

    @Test("A One-Time task of the same name next week doesn't stop a repeating task")
    func oneTimeByHandDoesntStopRepeating() throws {
        let store = try storeWithNextWeekSaved(["Health"])
        store.navigateToDate(next)
        _ = store.addTask(categoryID: try card(store, "Health").id, title: "Gym", mode: .oneTime)
        store.navigateToDate(this)
        _ = store.addTask(categoryID: try card(store, "Health").id, title: "Gym", mode: .repeating)
        store.navigateToDate(next)
        #expect(try card(store, "Health").tasks.map(\.mode) == [.oneTime, .repeating])
        clock.now = clock.weeks(2, from: clock.now)
        store.navigateToDate(clock.now)
        #expect(try card(store, "Health").tasks.map(\.mode) == [.repeating], "and it keeps repeating")
    }

    @Test("A repeating copy changed next week is still its copy: it isn't added again")
    func repeatingCopyChangedNextWeek() throws {
        let store = try storeWithNextWeekSaved(["Health"])
        _ = store.addTask(categoryID: try card(store, "Health").id, title: "Gym", mode: .repeating)
        store.navigateToDate(next)
        let copy = try #require(try card(store, "Health").tasks.first { $0.title == "Gym" })
        store.updateTaskMode(categoryID: try card(store, "Health").id, taskID: copy.id, mode: .oneTime)
        store.navigateToDate(this)
        store.navigateToDate(next)
        #expect(try card(store, "Health").tasks.map(\.mode) == [.oneTime])
    }

    @Test("An untouched repeating copy made before copies were linked is adopted, and follows a rename")
    func unlinkedRepeatingCopyAdopted() throws {
        let store = copyStore(clock)
        let source = task("Gym", .repeating)
        let old = task("Gym", .repeating)
        store.weeks = [
            Week(startDay: thisStart, categories: [Category(name: "Health", symbol: "heart", tasks: [source])]),
            Week(startDay: nextStart, categories: [Category(name: "Health", symbol: "heart", tasks: [old])]),
        ]
        store.navigateToDate(next)
        #expect(try card(store, "Health").tasks.map(\.id) == [old.id])
        #expect(try card(store, "Health").tasks.first?.repeatsFrom == source.id)
        store.navigateToDate(this)
        store.renameTask(categoryID: try card(store, "Health").id, taskID: source.id, newTitle: "Gym 6am")
        store.navigateToDate(next)
        #expect(titles(store, "Health") == ["Gym 6am"])
    }

    @Test("Changed: a repeating task typed into next week first isn't added there a second time")
    func repeatingTypedNextWeekFirst() throws {
        let store = try storeWithNextWeekSaved(["Health"])
        store.navigateToDate(next)
        _ = store.addTask(categoryID: try card(store, "Health").id, title: "Gym", mode: .repeating)
        store.navigateToDate(this)
        _ = store.addTask(categoryID: try card(store, "Health").id, title: "Gym", mode: .repeating)
        store.navigateToDate(next)
        #expect(titles(store, "Health") == ["Gym"])
    }

    // MARK: Both

    @Test("A task switched from Carry Over to Repeating and back has one copy next week each time")
    func modeSwitchKeepsOneCopy() throws {
        let store = try storeWithNextWeekSaved(["Home"])
        let id = try #require(store.addTask(categoryID: try card(store, "Home").id, title: "Laundry", mode: .carryOver))
        store.navigateToDate(next)
        store.navigateToDate(this)
        store.updateTaskMode(categoryID: try card(store, "Home").id, taskID: id, mode: .repeating)
        store.navigateToDate(next)
        #expect(try card(store, "Home").tasks.map(\.mode) == [.repeating])
        #expect(try card(store, "Home").tasks.first?.repeatsFrom == id)
        store.navigateToDate(this)
        store.updateTaskMode(categoryID: try card(store, "Home").id, taskID: id, mode: .carryOver)
        store.navigateToDate(next)
        #expect(try card(store, "Home").tasks.map(\.mode) == [.carryOver])
        #expect(try card(store, "Home").tasks.first?.carriedFrom == id)
    }

    @Test("A card added this week reaches a saved next week with its repeating and carry-over tasks, once")
    func newCardReachesSavedNextWeek() throws {
        let store = try storeWithNextWeekSaved([])
        store.addCategory(name: "Garden", symbol: "leaf")
        _ = store.addTask(categoryID: try card(store, "Garden").id, title: "Water", mode: .repeating)
        _ = store.addTask(categoryID: try card(store, "Garden").id, title: "Buy seeds", mode: .carryOver)
        store.navigateToDate(next)
        #expect(titles(store, "Garden") == ["Water", "Buy seeds"])
        store.navigateToDate(this)
        store.navigateToDate(next)
        #expect(titles(store, "Garden") == ["Water", "Buy seeds"])
    }

    @Test("Changed: a card next week lacks by name is found through its tasks' copies, so nothing comes twice")
    func cardFoundThroughCopies() throws {
        let store = copyStore(clock)
        let gym = task("Gym", .repeating)
        let call = task("Call bank", .carryOver)
        let gymCopy = task("Gym", .repeating, repeatsFrom: gym.id)
        store.weeks = [
            Week(startDay: thisStart, categories: [Category(name: "Errands", symbol: "cart", tasks: [gym, call])]),
            Week(startDay: nextStart, categories: [Category(name: "Job", symbol: "cart", tasks: [gymCopy])]),
        ]
        store.navigateToDate(next)
        #expect(store.selectedWeek?.categories.map(\.name) == ["Job"], "no second card")
        #expect(titles(store, "Job") == ["Gym", "Call bank"], "its missing carry-over comes into the card it's in")
    }

    @Test("A carried copy checked off next week, its task then made Repeating, stays as the user's own beside the repeating copy")
    func checkedCopyLeftByModeChange() throws {
        let store = try storeWithNextWeekSaved(["Home"])
        let id = try #require(store.addTask(categoryID: try card(store, "Home").id, title: "Laundry", mode: .carryOver))
        store.navigateToDate(next)
        let copy = try #require(try card(store, "Home").tasks.first { $0.title == "Laundry" })
        store.toggleTask(categoryID: try card(store, "Home").id, taskID: copy.id)
        store.navigateToDate(this)
        store.updateTaskMode(categoryID: try card(store, "Home").id, taskID: id, mode: .repeating)
        store.navigateToDate(next)
        let tasks = try card(store, "Home").tasks
        #expect(tasks.map(\.mode) == [.carryOver, .repeating])
        #expect(tasks.first?.isCompleted == true && tasks.first?.id == copy.id, "the checked one stays")
        #expect(tasks.last?.repeatsFrom == id && tasks.last?.isCompleted == false)
        store.navigateToDate(this)
        store.navigateToDate(next)
        #expect(try card(store, "Home").tasks.count == 2, "and stays two, not three")
        store.navigateToDate(clock.weeks(2, from: clock.now))
        #expect(try card(store, "Home").tasks.map(\.mode) == [.repeating], "it keeps repeating")
    }

    @Test("Changed: a repeating goal started next week, its task then made Carry Over, stays as the user's own, and the carry-over comes too")
    func startedRepeatingCopyLeftByModeChange() throws {
        let store = try storeWithNextWeekSaved(["Health"])
        let id = try #require(store.addTask(categoryID: try card(store, "Health").id, title: "Swim", mode: .repeating, type: .goal))
        store.setGoalTarget(categoryID: try card(store, "Health").id, taskID: id, target: 3)
        store.navigateToDate(next)
        let copy = try #require(try card(store, "Health").tasks.first { $0.title == "Swim" })
        store.updateGoalProgress(categoryID: try card(store, "Health").id, taskID: copy.id, progress: 1)
        store.navigateToDate(this)
        store.updateTaskMode(categoryID: try card(store, "Health").id, taskID: id, mode: .carryOver)
        store.navigateToDate(next)
        let tasks = try card(store, "Health").tasks
        #expect(tasks.map(\.mode) == [.repeating, .carryOver])
        #expect(tasks.first?.id == copy.id && tasks.first?.goalProgress == 1, "the started one stays")
        #expect(tasks.last?.carriedFrom == id)
    }

    // From the review of the change (2026-11-17).

    @Test("A copy changed next week, its task then made Repeating, stays the user's own, and the task repeats beside it from then on")
    func editedCopyLeftByModeChange() throws {
        let store = try storeWithNextWeekSaved(["Home"])
        let id = try #require(store.addTask(categoryID: try card(store, "Home").id, title: "Laundry", mode: .carryOver))
        store.navigateToDate(next)
        let copy = try #require(try card(store, "Home").tasks.first { $0.title == "Laundry" })
        store.setTaskDay(categoryID: try card(store, "Home").id, taskID: copy.id, day: 3)
        store.navigateToDate(this)
        store.updateTaskMode(categoryID: try card(store, "Home").id, taskID: id, mode: .repeating)
        store.navigateToDate(next)
        let tasks = try card(store, "Home").tasks
        #expect(tasks.map(\.mode) == [.carryOver, .repeating])
        #expect(tasks.first?.id == copy.id && tasks.first?.dayOfWeek == 3, "the changed one stays as it is")
        #expect(tasks.last?.repeatsFrom == id)
        store.navigateToDate(clock.weeks(2, from: clock.now))
        #expect(try card(store, "Home").tasks.contains { $0.mode == .repeating }, "and it keeps repeating")
    }

    @Test("Changed: a repeating copy changed next week, its task then made Carry Over, stays the user's own, and the carry-over comes too")
    func editedRepeatingCopyLeftByModeChange() throws {
        let store = try storeWithNextWeekSaved(["Home"])
        let id = try #require(store.addTask(categoryID: try card(store, "Home").id, title: "Laundry", mode: .repeating))
        store.navigateToDate(next)
        let copy = try #require(try card(store, "Home").tasks.first { $0.title == "Laundry" })
        store.setTaskDay(categoryID: try card(store, "Home").id, taskID: copy.id, day: 3)
        store.navigateToDate(this)
        store.updateTaskMode(categoryID: try card(store, "Home").id, taskID: id, mode: .carryOver)
        store.navigateToDate(next)
        #expect(try card(store, "Home").tasks.map(\.mode) == [.repeating, .carryOver])
        #expect(try card(store, "Home").tasks.last?.carriedFrom == id)
    }

    @Test("Two repeating tasks of one name and day both reach a saved next week, and a new card brings both")
    func twoRepeatingNamesakes() throws {
        let store = try storeWithNextWeekSaved(["Health"])
        _ = store.addTask(categoryID: try card(store, "Health").id, title: "Gym", mode: .repeating)
        store.navigateToDate(next)
        store.navigateToDate(this)
        _ = store.addTask(categoryID: try card(store, "Health").id, title: "Gym", mode: .repeating)
        store.addCategory(name: "Garden", symbol: "leaf")
        for _ in 0..<2 { _ = store.addTask(categoryID: try card(store, "Garden").id, title: "Water", mode: .repeating) }
        store.navigateToDate(next)
        #expect(titles(store, "Health") == ["Gym", "Gym"])
        #expect(titles(store, "Garden") == ["Water", "Water"])
    }

    @Test("Changed: two carry-over tasks of one name and day both carry into a saved next week")
    func twoCarryOverNamesakes() throws {
        let store = try storeWithNextWeekSaved(["Home"])
        _ = store.addTask(categoryID: try card(store, "Home").id, title: "Call mom", mode: .carryOver)
        store.navigateToDate(next)
        store.navigateToDate(this)
        _ = store.addTask(categoryID: try card(store, "Home").id, title: "Call mom", mode: .carryOver)
        store.navigateToDate(next)
        #expect(titles(store, "Home") == ["Call mom", "Call mom"])
    }

    @Test("A copy linked past its source follows the task in its own mode when the week before holds that task twice")
    func followsSourceInItsMode() throws {
        let store = copyStore(clock)
        let first = task("Swim", .repeating)
        // Left by 1.1.1 after a mode change: a checked carry-over copy and a repeating one.
        let checked = task("Swim", .carryOver, carriedFrom: first.id, isCompleted: true)
        let repeating = task("Swim", .repeating, repeatsFrom: first.id)
        var copy = task("Swim laps", .repeating, repeatsFrom: first.id)
        copy.hasOwnTitle = true
        store.weeks = [
            Week(startDay: lastStart, categories: [Category(name: "Health", symbol: "heart", tasks: [first])]),
            Week(startDay: thisStart, categories: [Category(name: "Health", symbol: "heart", tasks: [checked, repeating])]),
            Week(startDay: nextStart, categories: [Category(name: "Health", symbol: "heart", tasks: [copy])]),
        ]
        store.navigateToDate(next)
        let tasks = try card(store, "Health").tasks
        #expect(tasks.map(\.id) == [copy.id])
        #expect(tasks.first?.title == "Swim laps" && tasks.first?.repeatsFrom == repeating.id)
    }

    // MARK: Bringing a task back

    @Test("Brought back, a task whose copy is in another card is already here")
    func bringBackFindsCopyInAnotherCard() throws {
        let store = copyStore(clock)
        store.addCategory(name: "Errands2", symbol: "cart")
        let past = try card(store, "Errands2").id
        let id = try #require(store.addTask(categoryID: past, title: "Return books", mode: .carryOver))
        let lastWeek = store.selectedWeek!.startDay
        clock.now = clock.weeks(1, from: clock.now)
        store.navigateToDate(clock.now)
        #expect(store.renameCategory(try card(store, "Errands2").id, newName: "Shopping"))
        store.addCategory(name: "Errands2", symbol: "cart")
        let copy = try #require(try card(store, "Shopping").tasks.first { $0.title == "Return books" })

        #expect(store.bringIntoCurrentWeek(categoryID: past, taskID: id, fromWeekStarting: lastWeek, mode: .repeating) == nil)
        #expect(store.addedElsewhere?.title == "Already in this week" && store.addedElsewhere?.taskID == copy.id)
        #expect(titles(store, "Errands2").isEmpty)
    }

    @Test("Changed: brought back from a card renamed since, a task goes into the renamed card")
    func bringBackIntoRenamedCard() throws {
        let store = copyStore(clock)
        store.addCategory(name: "Errands2", symbol: "cart")
        let past = try card(store, "Errands2").id
        let books = try #require(store.addTask(categoryID: past, title: "Return books", mode: .oneTime))
        _ = store.addTask(categoryID: past, title: "Gym", mode: .repeating)
        let lastWeek = store.selectedWeek!.startDay
        clock.now = clock.weeks(1, from: clock.now)
        store.navigateToDate(clock.now)
        #expect(store.renameCategory(try card(store, "Errands2").id, newName: "Shopping"))

        let copy = try #require(store.bringIntoCurrentWeek(categoryID: past, taskID: books, fromWeekStarting: lastWeek, mode: .carryOver))
        #expect(!(store.selectedWeek?.categories.contains { $0.name == "Errands2" } ?? true), "the old name doesn't come back")
        #expect(try card(store, "Shopping").tasks.map(\.title) == ["Return books", "Gym"], "brought back: on top (1.3)")
        #expect(store.addedElsewhere?.taskID == copy && store.addedElsewhere?.categoryName == "Shopping")
    }

    @Test("Changed: brought back as Repeating, a task comes even when a One-Time task of its name is here")
    func bringBackRepeatingBesideOneTime() throws {
        let store = copyStore(clock)
        store.addCategory(name: "Tasquel", symbol: "star")
        let past = try card(store, "Tasquel").id
        let list = try #require(store.addTask(categoryID: past, title: "v1.2", mode: .oneTime))
        let lastWeek = store.selectedWeek!.startDay
        clock.now = clock.weeks(1, from: clock.now)
        store.navigateToDate(clock.now)
        _ = store.addTask(categoryID: try card(store, "Tasquel").id, title: "v1.2", mode: .oneTime)

        let copy = try #require(store.bringIntoCurrentWeek(categoryID: past, taskID: list, fromWeekStarting: lastWeek, mode: .repeating))
        #expect(try card(store, "Tasquel").tasks.map(\.mode) == [.repeating, .oneTime], "brought back: on top (1.3)")
        #expect(store.addedElsewhere?.taskID == copy && store.addedElsewhere?.title == "Brought to this week")
    }
}

// MARK: - TaskLines

@MainActor
struct TaskLinesTests {
    private func week(_ start: DayKey, _ tasks: [ChecklistTask], card: String = "Work") -> Week {
        Week(startDay: start, categories: [Category(name: card, symbol: "star", tasks: tasks)])
    }

    @Test("A line goes back to its first task through either link; a task that isn't a copy is its own first")
    func firstOfALine() {
        let first = task("Report", .carryOver)
        let second = task("Report", .repeating, carriedFrom: first.id)
        let third = task("Report", .repeating, repeatsFrom: second.id)
        let other = task("Report", .carryOver)
        let lines = TaskLines([week(day(2099, 3, 2), [first, other]), week(day(2099, 3, 9), [second]), week(day(2099, 3, 16), [third])])
        #expect(lines.first(of: third.id) == first.id && lines.first(of: second.id) == first.id)
        #expect(lines.first(of: other.id) == other.id && lines.first(of: UUID()) != first.id)
        #expect(lines.sameLine(third.id, first.id) && !lines.sameLine(third.id, other.id))
        #expect(lines.isCopy(third.id, of: first.id) && lines.isCopy(third.id, of: second.id))
        #expect(!lines.isCopy(first.id, of: third.id) && !lines.isCopy(first.id, of: first.id), "only later copies")
        #expect(lines.isCopy(third.id, ofAny: [other.id, second.id]))
    }

    @Test("A link sync changes is noted; a loop in damaged data ends")
    func notedLinksAndLoops() {
        let first = task("A", .repeating)
        var copy = task("A", .repeating)
        let lines = TaskLines([week(day(2099, 3, 2), [first]), week(day(2099, 3, 9), [copy])])
        #expect(lines.first(of: copy.id) == copy.id)
        copy.repeatsFrom = first.id
        lines.note(copy)
        #expect(lines.first(of: copy.id) == first.id)

        var a = task("A", .carryOver), b = task("B", .carryOver)
        a.carriedFrom = b.id
        b.carriedFrom = a.id
        let looped = TaskLines([week(day(2099, 3, 2), [a, b])])
        _ = looped.first(of: a.id)
        #expect(!looped.isCopy(a.id, of: UUID()))
    }

    @Test("Same name is the Duplicate mark's: capitals and spaces aside, the same day, and the mode sync goes by")
    func namesakes() {
        var gym = task("Gym", .repeating)
        gym.dayOfWeek = 2
        var typed = task("  gym ", .repeating)
        typed.dayOfWeek = 2
        #expect(typed.isNamesake(of: gym, as: .repeating))
        #expect(!typed.isNamesake(of: gym, as: .carryOver), "another mode")
        typed.dayOfWeek = 4
        #expect(!typed.isNamesake(of: gym, as: .repeating), "another day")
        var parked = task("Gym", .oneTime)
        parked.dayOfWeek = 2
        parked.modeBeforeThisWeekOnly = ChecklistTask.SavedMode(mode: .repeating, wasUserEdited: false)
        #expect(parked.isNamesake(of: gym, as: .repeating), "in a This week only card, the mode it had")
    }

    @Test("A card is found by its name, else as the card its card was renamed to; never a card the other week has by name")
    func cardsAcrossWeeks() {
        let books = task("Return books", .carryOver)
        let gym = task("Gym", .repeating)
        let past = Week(startDay: day(2099, 3, 2), categories: [
            Category(name: "Errands", symbol: "cart", tasks: [books, gym]),
            Category(name: "Work", symbol: "star"),
        ])
        let now = Week(startDay: day(2099, 3, 9), categories: [
            Category(name: "Work", symbol: "star", tasks: [task("Gym", .repeating, repeatsFrom: gym.id)]),
            Category(name: "Shopping", symbol: "cart", tasks: [task("Gym", .repeating, repeatsFrom: gym.id)]),
        ])
        let lines = TaskLines([past, now])
        #expect(now.cardIndex(for: past.categories[1], of: past, lines: lines) == 0, "by name")
        #expect(now.cardIndex(for: past.categories[0], of: past, lines: lines) == 1, "Shopping, not Work, which the past week has")
        #expect(now.cardIndex(for: Category(name: "Garden", symbol: "leaf"), of: past, lines: lines) == nil)
    }
}

// MARK: - Keep Both (the Duplicate mark's choices, 2026-11-18)

@MainActor @Suite(.serialized)
struct KeepBothTests {
    let clock = TestClock(2099, 3, 4)  // a Wednesday; weeks from Monday

    private func card(_ store: ChecklistStore, _ name: String) throws -> Tasquel.Category {
        try #require(store.selectedWeek?.categories.first { $0.name == name })
    }

    @Test("Kept beside each other, a name's tasks aren't marked; a new one marks them all again")
    func keptGroups() {
        var gym1 = ChecklistTask(title: "Gym", mode: .oneTime), gym2 = ChecklistTask(title: "gym ", mode: .oneTime)
        #expect(Category(name: "H", symbol: "s", tasks: [gym1, gym2]).duplicateTaskIDs.count == 2)
        gym1.keepsDuplicate = true
        #expect(Category(name: "H", symbol: "s", tasks: [gym1, gym2]).duplicateTaskIDs.count == 2, "one kept isn't enough")
        gym2.keepsDuplicate = true
        #expect(Category(name: "H", symbol: "s", tasks: [gym1, gym2]).duplicateTaskIDs.isEmpty)
        let gym3 = ChecklistTask(title: "Gym", mode: .oneTime)
        #expect(Category(name: "H", symbol: "s", tasks: [gym1, gym2, gym3]).duplicateTaskIDs.count == 3, "a new one marks all three")
        var milk1 = SubTask(title: "Milk"), milk2 = SubTask(title: "Milk")
        milk1.keepsDuplicate = true
        milk2.keepsDuplicate = true
        #expect(ChecklistTask(title: "Groceries", subtasks: [milk1, milk2], taskType: .list).duplicateSubtaskIDs.isEmpty, "items too")
    }

    @Test("Keep Both keeps the tasks of that name and day in the card, and isn't an edit; copies next week aren't marked")
    func keepBothInTheStore() throws {
        let store = copyStoreForKeepBoth()
        store.addCategory(name: "Health", symbol: "heart")
        let health = try card(store, "Health").id
        let a = try #require(store.addTask(categoryID: health, title: "Gym", mode: .repeating))
        _ = store.addTask(categoryID: health, title: "Gym", mode: .repeating)
        let wednesday = try #require(store.addTask(categoryID: health, title: "Gym", mode: .repeating))
        store.setTaskDay(categoryID: health, taskID: wednesday, day: 4)
        #expect(try card(store, "Health").duplicateTaskIDs.count == 2, "the two without a day")
        store.keepDuplicates(categoryID: health, taskID: a)
        let tasks = try card(store, "Health").tasks
        #expect(tasks.filter(\.keepsDuplicate).count == 2 && !tasks.last!.keepsDuplicate, "only that name and day")
        #expect(try card(store, "Health").duplicateTaskIDs.isEmpty)
        store.navigateToDate(clock.weeks(1, from: clock.now))
        #expect(try card(store, "Health").duplicateTaskIDs.isEmpty, "next week's copies aren't marked either")
    }

    @Test("Kept after next week was saved, its untouched copies there take it as they follow")
    func keepBothReachesSavedCopies() throws {
        let store = copyStoreForKeepBoth()
        store.addCategory(name: "Health", symbol: "heart")
        store.addCategory(name: "Other", symbol: "star")
        let health = try card(store, "Health").id
        let a = try #require(store.addTask(categoryID: health, title: "Gym", mode: .carryOver))
        _ = store.addTask(categoryID: health, title: "Gym", mode: .carryOver)
        store.navigateToDate(clock.weeks(1, from: clock.now))
        _ = store.addTask(categoryID: try card(store, "Other").id, title: "Saves next week", mode: .oneTime)
        #expect(try card(store, "Health").duplicateTaskIDs.count == 2)
        store.navigateToDate(clock.now)
        store.keepDuplicates(categoryID: health, taskID: a)
        store.navigateToDate(clock.weeks(1, from: clock.now))
        #expect(try card(store, "Health").duplicateTaskIDs.isEmpty)
    }

    @Test("Data from before Keep Both loads unkept, and Keep Both is saved")
    func savedAndLoaded() throws {
        let old = #"{"id":"6F9619FF-8B86-D011-B42D-00CF4FC964FF","title":"Gym","subtasks":[{"title":"Milk"}]}"#
        let task = try JSONDecoder().decode(ChecklistTask.self, from: Data(old.utf8))
        #expect(!task.keepsDuplicate && task.subtasks.first?.keepsDuplicate == false)
        var kept = task
        kept.keepsDuplicate = true
        kept.subtasks[0].keepsDuplicate = true
        let again = try JSONDecoder().decode(ChecklistTask.self, from: JSONEncoder().encode(kept))
        #expect(again.keepsDuplicate && again.subtasks[0].keepsDuplicate)
    }

    @Test("Bringing a task back beside one of its name in another mode asks; Keep Both adds it, kept, and Make That One changes that one")
    func bringBackAsks() throws {
        for choice in ["keep", "make"] {
            let store = copyStoreForKeepBoth()
            store.addCategory(name: "Tasquel", symbol: "star")
            let past = try card(store, "Tasquel").id
            let list = try #require(store.addTask(categoryID: past, title: "v1.2", mode: .oneTime))
            let lastWeek = store.selectedWeek!.startDay
            clock.now = clock.weeks(1, from: clock.now)
            store.navigateToDate(clock.now)
            let here = try #require(store.addTask(categoryID: try card(store, "Tasquel").id, title: "v1.2", mode: .oneTime))

            #expect(store.namesakeInCurrentWeek(categoryID: past, taskID: list, fromWeekStarting: lastWeek, mode: .oneTime) == nil,
                    "One-Time brings nothing")
            let other = try #require(store.namesakeInCurrentWeek(categoryID: past, taskID: list, fromWeekStarting: lastWeek, mode: .repeating))
            #expect(other.title == "v1.2" && other.mode == .oneTime && other.cardName == "Tasquel")
            if choice == "keep" {
                let copy = try #require(store.bringIntoCurrentWeek(categoryID: past, taskID: list, fromWeekStarting: lastWeek,
                                                                   mode: .repeating, keepingBoth: true))
                #expect(try card(store, "Tasquel").tasks.map(\.id) == [copy, here], "brought back: on top (1.3)")
                #expect(try card(store, "Tasquel").duplicateTaskIDs.isEmpty, "kept: neither is marked")
            } else {
                store.giveNamesakeMode(categoryID: past, taskID: list, fromWeekStarting: lastWeek, mode: .repeating)
                let tasks = try card(store, "Tasquel").tasks
                #expect(tasks.map(\.id) == [here] && tasks.first?.mode == .repeating, "that one repeats; nothing added")
                #expect(store.addedElsewhere?.title == "Made Repeating" && store.addedElsewhere?.taskID == here)
                let pastTask = store.weeks.first { $0.startDay == lastWeek }?.categories.flatMap(\.tasks).first { $0.id == list }
                #expect(pastTask?.mode == .repeating, "the past week records the mode, as bringing it back does")
                #expect(store.namesakeInCurrentWeek(categoryID: past, taskID: list, fromWeekStarting: lastWeek, mode: .repeating) == nil,
                        "asked again, it's already here")
            }
            clock.now = clock.weeks(-1, from: clock.now)
        }
    }

    private func copyStoreForKeepBoth() -> ChecklistStore {
        let url = FileManager.default.temporaryDirectory.appending(path: "KeepBoth-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return ChecklistStore(directory: url, defaults: UserDefaults(suiteName: "KeepBoth-\(UUID().uuidString)")!,
                              now: { clock.now }, calendar: { clock.calendar })
    }
}
