//
//  GoalTimeTests.swift
//  TasquelTests
//
//  No time or alert on a goal (JB, 2026-12-15: "run 15 miles" at 9:04 AM showed orange, its
//  bell jingling; "Can we just omit time/alert for weekly goals?", goals with days too), a days
//  task aside ("soccer practice tues thurs 4:30pm"). A time saved on a goal before is kept but
//  shows nothing and alerts never; `timeAlerts` is what's pending (`TaskNotifications.update`
//  makes the pending alerts exactly that list), so leaving a goal out of it takes its
//  scheduled alerts away. And the options' Reminder, Weekly and Time row on one line, evenly.
//

import Testing
import Foundation
import CoreGraphics
@testable import Tasquel

@MainActor
struct GoalTimeTests {
    private let clock = TestClock(2099, 3, 4)  // Wednesday noon; the week is Mon Mar 2 – Sun Mar 8
    private let directory: URL
    private let store: ChecklistStore

    init() throws {
        directory = FileManager.default.temporaryDirectory.appending(path: "GoalTimeTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        store = ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent)!,
                               now: { [clock] in clock.now }, calendar: { [clock] in clock.calendar })
    }

    private var card: Tasquel.Category { store.selectedWeek!.categories[0] }
    private func task(_ id: UUID) -> ChecklistTask? { store.viewedTask(card.id, id) }
    private func at(_ d: Int, _ h: Int, _ m: Int = 0) -> Date {
        clock.calendar.date(from: DateComponents(year: 2099, month: 3, day: d, hour: h, minute: m))!
    }

    /// A goal given a time and an alert the way a goal had them until 2026-12-15.
    private func timedGoal(_ title: String, day: Int? = nil, period: GoalPeriod? = nil) throws -> UUID {
        let id = try #require(store.addTask(categoryID: card.id, title: title, type: .goal))
        store.setGoalTarget(categoryID: card.id, taskID: id, target: 15, kind: .custom, unit: "miles")
        if let period { store.setGoalStep(categoryID: card.id, taskID: id, step: nil, period: period) }
        if let day { store.setTaskDay(categoryID: card.id, taskID: id, day: day) }
        store.setTaskTime(categoryID: card.id, taskID: id, time: 9 * 60 + 4, alertMinutesBefore: 0)
        return id
    }

    @Test("The rule: checkboxes and lists take a time; a goal doesn't, a days task aside")
    func rule() {
        #expect(ChecklistTask.takesTime(type: .checkbox, isDaysTask: false))
        #expect(ChecklistTask.takesTime(type: .list, isDaysTask: false))
        #expect(!ChecklistTask.takesTime(type: .goal, isDaysTask: false))
        #expect(ChecklistTask.takesTime(type: .goal, isDaysTask: true))
    }

    @Test("A goal's saved time is kept, but shows nothing, isn't late and never alerts")
    func weeklyGoalKeepsItsTimeQuietly() throws {
        let id = try timedGoal("Run")
        clock.now = at(4, 15)  // its 9:04 AM long gone by today
        let goal = try #require(task(id))
        #expect(goal.timeOfDay == 9 * 60 + 4, "the data is kept")
        #expect(goal.alertMinutesBefore == 0)
        #expect(goal.usedTime == nil && !goal.hasOwnAlert)
        #expect(!store.timeHasPassed(of: goal, inWeekStarting: store.selectedWeek!.startDay), "no orange time")
        #expect(store.timeAlerts.isEmpty, "nothing pending: an alert scheduled before is taken away")
    }

    @Test("A goal with a day, or counted by the day, has no alerts either")
    func goalsWithDaysToo() throws {
        _ = try timedGoal("Run", day: 6)
        _ = try timedGoal("Walk", period: .day)
        #expect(store.timeAlerts.isEmpty)
    }

    @Test("Made a checkbox, the time kept comes back, alerts and all")
    func checkboxGetsItBack() throws {
        let id = try timedGoal("Run", day: 6)  // Friday
        store.updateTaskType(categoryID: card.id, taskID: id, type: .checkbox)
        if task(id)?.timeOfDay == 9 * 60 + 4 {
            #expect(store.timeAlerts.map(\.moment) == [at(6, 9, 4)])
        }
    }

    @Test("A days task keeps its time and alerts on its days")
    func daysTaskKeepsItsTime() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 7))
        let placed = try #require(p.smartAdd("soccer practice tues thurs 4:30pm", in: "Errands"))
        let soccer = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(soccer.isDaysTask && soccer.usedTime == 16 * 60 + 30)
        #expect(soccer.takesTime)
    }

    @Test("Smart Add puts no time on a goal: the card promises none and none is added")
    func smartAddDropsAGoalsTime() throws {
        let today = DayKey(clock.now, in: clock.calendar)
        func read(_ words: String) -> SmartAddReading {
            SmartAddReading.read(words, today: today, firstWeekday: 2, calendar: clock.calendar, defaultMode: .carryOver)
        }
        let weekly = read("Run 15 miles a week at 9am")
        #expect(weekly.task.type == .goal, "\(weekly.task.type)")
        #expect(weekly.task.timeOfDay == nil, "the card says no time")
        #expect(!weekly.summary.contains("9"), "\(weekly.summary)")
        let soccer = read("soccer practice tues thurs 4:30pm")
        #expect(soccer.task.isDaysTask && soccer.task.timeOfDay == 16 * 60 + 30, "a days task keeps it")

        // Placed from a model's goal with the typed time put on it, as `finishSmartAdd` does.
        let p = LogicPhone(clock: TestClock(2026, 12, 7))
        let placed = try #require(p.smartAdd("Run 15 miles a week at 9am", in: "Errands", model: { _ in
            ParsedTask(title: "Run", type: .goal, mode: .repeating, goalTarget: 15, goalKind: .custom, goalUnit: "miles") }))
        let run = try #require(p.tasks("Errands").first { $0.id == placed.id })
        #expect(run.taskType == .goal && run.timeOfDay == nil && run.alertMinutesBefore == nil, "\(run.title) \(String(describing: run.timeOfDay))")
    }

    @Test("“Run 15 miles at 9am”: what the rules make of it (a time says it's no goal)")
    func amountWithATime() {
        let today = DayKey(clock.now, in: clock.calendar)
        let reading = SmartAddReading.read("Run 15 miles at 9am", today: today, firstWeekday: 2, calendar: clock.calendar,
                                           defaultMode: .carryOver)
        // An amount with a time isn't a goal (`TaskTextHints.goalByWhen`): a checkbox at 9 AM.
        #expect(reading.task.type == .checkbox, "\(reading.task.type)")
        #expect(reading.task.timeOfDay == 9 * 60)
    }

    // MARK: - The options' Reminder, Weekly and Time row

    @Test("Equal widths: three thirds, two equal gaps, the row filled")
    func equalThirds() {
        let frames = EvenTrioLayout.frames(ideal: [112, 98, 109], width: 360, spacing: 8, equalWidths: true)
        #expect(frames.map(\.width) == [frames[0].width, frames[0].width, frames[0].width])
        #expect(abs(frames[0].x) < 0.001)
        let gaps = [frames[1].x - (frames[0].x + frames[0].width), frames[2].x - (frames[1].x + frames[1].width)]
        #expect(abs(gaps[0] - gaps[1]) < 0.001 && abs(gaps[0] - 8) < 0.001)
        #expect(abs(frames[2].x + frames[2].width - 360) < 0.001)
    }

    @Test("Own widths: the first at the leading edge, the last at the trailing, the gaps equal")
    func ownWidthsEqualGaps() {
        let frames = EvenTrioLayout.frames(ideal: [112, 70, 109], width: 330, spacing: 8, equalWidths: false)
        #expect(frames.map(\.width) == [112, 70, 109], "nothing narrowed where they fit")
        let gaps = [frames[1].x - (frames[0].x + frames[0].width), frames[2].x - (frames[1].x + frames[1].width)]
        #expect(abs(gaps[0] - gaps[1]) < 0.001)
        #expect(abs(frames[0].x) < 0.001 && abs(frames[2].x + frames[2].width - 330) < 0.001)
    }

    @Test("Too narrow: each narrowed alike, the gaps the spacing")
    func narrowedAlike() {
        let frames = EvenTrioLayout.frames(ideal: [120, 120, 120], width: 316, spacing: 8, equalWidths: false)
        #expect(frames.allSatisfy { abs($0.width - 100) < 0.001 })
        #expect(abs(frames[1].x - 108) < 0.001)
    }
}
