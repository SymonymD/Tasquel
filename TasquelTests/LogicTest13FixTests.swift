import Foundation
import Testing
@testable import Tasquel

/// The 1.3 logic test's fixes (`reviews/logic-test-2026-12-07/`; the user chose 1–6 and 11,
/// and (a) for decisions 7–10, 2026-12-07). Each starts from a tester's repro, on the
/// harness (`LogicTestHarness.swift`, `LogicTest13Harness.swift`), which calls the store as
/// the screens and the notifications do.
@MainActor
struct LogicTest13FixTests {

    // MARK: - 1 and 10: Move to… and Just this week

    @Test("1: a carry-over task moved into a Just this week card gets Carry Over back when the card stops being just this week")
    func movedIntoJustThisWeekRemembersItsMode() throws {
        let p = LogicPhone(clock: TestClock(2099, 11, 30))
        p.store.addCategory(name: "Moving day", symbol: "truck.box", thisWeekOnly: true)
        p.addTyped("Return router", in: "Errands")
        p.moveTo("Return router", from: "Errands", to: "Moving day")
        #expect(p.find("Return router", in: "Moving day")?.mode == .oneTime, "One-Time there, as anything added there is")
        p.store.setCategoryThisWeekOnly(p.cardID("Moving day"), false)
        #expect(p.find("Return router", in: "Moving day")?.mode == .carryOver)
        p.checkAll("1, router")
    }

    @Test("10: a repeating list moved into a Just this week card for a week and back out is Repeating again, and comes back next week")
    func movedOutOfJustThisWeekGetsItsModeBack() throws {
        let p = LogicPhone(clock: TestClock(2099, 11, 16))
        p.store.addCategory(name: "Invitational", symbol: "flag", thisWeekOnly: true)
        p.addTyped("Meet bag", in: "Fitness", type: .list, mode: .repeating)
        p.addItem("Spikes", to: "Meet bag", in: "Fitness")
        p.moveTo("Meet bag", from: "Fitness", to: "Invitational")
        #expect(p.find("Meet bag", in: "Invitational")?.mode == .oneTime)
        p.moveTo("Meet bag", from: "Invitational", to: "Fitness")
        let back = try #require(p.find("Meet bag", in: "Fitness"))
        #expect(back.mode == .repeating && back.modeBeforeThisWeekOnly == nil)
        p.checkAll("10, back")
        p.pass(days: 7)
        #expect(p.find("Meet bag", in: "Fitness") != nil, "a repeating list comes back next week")
    }

    @Test("10: a card's own task moved out of it once it's Just this week gets its mode back, and its new card's switch on and off leaves it so")
    func cardsOwnTaskMovedOut() throws {
        let p = LogicPhone(clock: TestClock(2099, 11, 30))
        p.store.addCategory(name: "Moving day", symbol: "truck.box")
        p.addTyped("Confirm movers", in: "Moving day")
        p.store.setCategoryThisWeekOnly(p.cardID("Moving day"), true)
        p.moveTo("Confirm movers", from: "Moving day", to: "Errands")
        #expect(p.find("Confirm movers", in: "Errands")?.mode == .carryOver)
        p.store.setCategoryThisWeekOnly(p.cardID("Errands"), true)
        p.store.setCategoryThisWeekOnly(p.cardID("Errands"), false)
        #expect(p.find("Confirm movers", in: "Errands")?.mode == .carryOver)
        p.checkAll("10, movers")
    }

    // MARK: - 2: Move to… in a week saved ahead

    @Test("2: a task moved in a week saved ahead stays where it was moved, visit after visit")
    func moveInSavedLaterWeekSticks() throws {
        let p = LogicPhone(clock: TestClock(2099, 11, 30))
        p.addTyped("Pack desk", in: "Errands")
        p.view(weeksAhead: 1)
        p.addTyped("Book elevator", in: "Study")  // next week saved, with Pack desk's copy
        p.moveTo("Pack desk", from: "Errands", to: "Study")
        for visit in 1...2 {
            p.viewToday()
            p.view(weeksAhead: 1)
            let cards = p.week.categories.filter { $0.tasks.contains { $0.title == "Pack desk" } }.map(\.name)
            #expect(cards == ["Study"], "visit \(visit): in \(cards)")
        }
        p.viewToday()
        #expect(p.find("Pack desk", in: "Errands") != nil, "this week's is where it was")
        p.checkAll("2")
    }

    // MARK: - 3, 4 and 7: snoozes

    @Test("3: Remind Me Tomorrow on a one-time task's alert on the week's last day comes on Monday, from last week's task")
    func snoozeAcrossTheWeekEnd() throws {
        let p = LogicPhone(clock: TestClock(2099, 12, 6, hour: 12))  // Sunday
        p.addTyped("Drop keys", in: "Errands", mode: .oneTime, time: 17 * 60)
        let alert = try #require(p.alerts(for: "Drop keys").first)
        p.waitFor(alert)
        p.snooze(alert, hour: false)
        let snoozed = try #require(p.alerts.first { $0.id.hasPrefix("snooze|") })
        #expect(snoozed.day == p.today.adding(days: 1), "Monday")
        #expect(snoozed.from == alert.day, "Mark Done and a tap find Sunday's task")
        #expect(!snoozed.canMarkDone, "last week's task can't be checked off from it once that week has gone by")
        p.checkAll("3, Sunday")
        p.pass(days: 1, hour: 9)
        #expect(p.alerts.contains { $0.id == snoozed.id }, "still coming at 5 PM")
        p.checkAll("3, Monday")
    }

    @Test("3: Remind Me Tomorrow on Sunday's repeating task, then checked off Sunday: no snooze on Monday")
    func snoozeOfATaskDoneInItsWeek() throws {
        let p = LogicPhone(clock: TestClock(2099, 11, 8, hour: 7))  // Sunday
        p.addTyped("Refill pill organizer", in: "Errands", mode: .repeating, day: 1, time: 8 * 60, alert: 0)
        let alert = try #require(p.alerts(for: "Refill pill organizer").first { $0.day == p.today })
        p.waitFor(alert)
        p.snooze(alert, hour: false)
        p.tick("Refill pill organizer", in: "Errands")
        #expect(p.alerts(for: "Refill pill organizer").allSatisfy { !$0.id.hasPrefix("snooze|") })
        p.checkAll("3, done")
    }

    @Test("4: Remind Me Tomorrow on a one-time task's alert on its date comes the next day (JB, 2026-12-13)")
    func snoozePastTheLastDay() throws {
        let p = LogicPhone(clock: TestClock(2099, 11, 10, hour: 9))
        p.addTyped("Dermatology", in: "Appointments", mode: .oneTime, date: DayKey(year: 2099, month: 11, day: 10),
                   time: 10 * 60, alert: 0)
        let alert = try #require(p.alerts(for: "Dermatology").first)
        p.waitFor(alert)
        p.snooze(alert, hour: false)
        #expect(p.alerts(for: "Dermatology").map(\.day) == [DayKey(year: 2099, month: 11, day: 11)])
        p.checkAll("4")
    }

    @Test("7: Remind Me Tomorrow, then a flight west: one alert the next morning, at the alert's time where she is")
    func snoozeFollowsTheZone() throws {
        let p = LogicPhone(clock: TestClock(2099, 11, 21, hour: 7))  // Saturday, New York
        p.addTyped("Call Dad's nurse", in: "Errands", time: 8 * 60, alert: 0)  // no day: every day
        let alert = try #require(p.alerts(for: "Call Dad's nurse").first { $0.day == p.today })
        p.waitFor(alert)
        p.snooze(alert, hour: false)
        let sunday = DayKey(year: 2099, month: 11, day: 22)
        #expect(p.alerts(for: "Call Dad's nurse").filter { $0.day == sunday }.count == 1)
        p.fly(to: "America/Los_Angeles")
        let after = p.alerts(for: "Call Dad's nurse").filter { $0.day == sunday }
        #expect(after.count == 1, "\(after.map(\.id))")
        let eight = p.store.calendar.date(bySettingHour: 8, minute: 0, second: 0, of: sunday.date(in: p.store.calendar))
        #expect(after.first?.moment == eight)
        p.checkAll("7")
    }

    @Test("7: Remind Me Tomorrow on a task with a day keeps its clock time across a flight, and a relaunch")
    func tomorrowSnoozeFloats() throws {
        let p = LogicPhone(clock: TestClock(2099, 11, 20, hour: 7))  // Friday, New York
        p.addTyped("Pharmacy", in: "Errands", mode: .repeating, day: 6, time: 9 * 60 + 30, alert: 0)  // Friday 9:30
        let alert = try #require(p.alerts(for: "Pharmacy").first)
        p.waitFor(alert)
        p.snooze(alert, hour: false)  // Saturday 9:30
        p.fly(to: "America/Los_Angeles")
        let snoozed = try #require(p.alerts(for: "Pharmacy").first { $0.id.hasPrefix("snooze|") })
        let saturday = DayKey(year: 2099, month: 11, day: 21)
        #expect(snoozed.day == saturday)
        #expect(snoozed.moment == p.store.calendar.date(bySettingHour: 9, minute: 30, second: 0, of: saturday.date(in: p.store.calendar)))
        p.checkAllSurvivesRelaunch("7, relaunch")
    }

    @Test("Remind Me in 1 Hour stays a moment: an hour from now, wherever she is")
    func hourSnoozeIsAMoment() throws {
        let p = LogicPhone(clock: TestClock(2099, 11, 20, hour: 7))
        p.addTyped("Pharmacy", in: "Errands", mode: .repeating, day: 6, time: 9 * 60 + 30, alert: 0)
        let alert = try #require(p.alerts(for: "Pharmacy").first)
        p.waitFor(alert)
        let now = p.clock.now
        p.snooze(alert, hour: true)
        p.fly(to: "America/Los_Angeles")
        let snoozed = try #require(p.alerts(for: "Pharmacy").first { $0.id.hasPrefix("snooze|") })
        #expect(snoozed.moment == now.addingTimeInterval(3600))
    }

    @Test("A snooze saved before the fix (a moment, no day) still comes, judged by the week it falls in")
    func oldSnoozeStillComes() throws {
        let p = LogicPhone(clock: TestClock(2099, 11, 18, hour: 7))  // Wednesday
        p.addTyped("Water plants", in: "Errands", mode: .oneTime, day: 4, time: 6 * 60 + 30, alert: 0)  // gone by
        let line = try #require(p.find("Water plants", in: "Errands")).id
        let at = try #require(p.store.calendar.date(bySettingHour: 13, minute: 0, second: 0, of: p.clock.now))
        let old = try JSONDecoder().decode(SnoozedAlert.self, from: Data(#"{"line":"\#(line.uuidString)","until":\#(at.timeIntervalSinceReferenceDate)}"#.utf8))
        #expect(old.from == nil && old.day == nil)
        p.store.snoozedAlerts = [old]
        #expect(p.alerts(for: "Water plants").map(\.moment) == [at])
    }

    // MARK: - 5 and 8: Mark Done only on a checkbox

    @Test("5: Mark Done on a notification delivered while the task was a checkbox does nothing once it's a goal")
    func markDoneLeavesAGoal() throws {
        let p = LogicPhone(clock: TestClock(2099, 10, 26, hour: 7))
        p.addTyped("Evening pills", in: "Errands", mode: .repeating, time: 8 * 60, alert: 0)
        let alert = try #require(p.alerts(for: "Evening pills").first { $0.day == p.today })
        #expect(alert.canMarkDone)
        p.waitFor(alert)
        let task = try #require(p.find("Evening pills", in: "Errands"))
        p.store.updateTaskType(categoryID: p.cardID("Errands"), taskID: task.id, type: .goal)
        p.store.setGoalTarget(categoryID: p.cardID("Errands"), taskID: task.id, target: 2)
        #expect(!p.markDone(alert))
        #expect(p.find("Evening pills", in: "Errands")?.isCompleted == false)
    }

    @Test("8: a list's notification has no Mark Done, and an old one's does nothing; the repeating organizer still alerts next Sunday")
    func noMarkDoneOnAList() throws {
        let p = LogicPhone(clock: TestClock(2099, 12, 6, hour: 9))  // Sunday
        p.addTyped("Pill organizer", in: "Errands", type: .list, mode: .repeating, day: 1, time: 18 * 60, alert: 0)
        for d in ["Mon", "Tue", "Wed"] { p.addItem(d, to: "Pill organizer", in: "Errands") }
        let refill = try #require(p.alerts(for: "Pill organizer").first)
        #expect(!refill.canMarkDone)
        p.waitFor(refill)
        #expect(!p.markDone(refill))
        #expect(p.find("Pill organizer", in: "Errands")?.subtasks.allSatisfy { !$0.isCompleted } == true)
        p.pass(days: 1, hour: 8)
        #expect(!p.alerts(for: "Pill organizer").isEmpty, "next Sunday's refill alert")
        p.checkAll("8")
    }

    // MARK: - 9: Day goals' alerts

    // Since JB, 2026-12-15, only a days task (a Day goal of 1, no unit) takes a time of the
    // goals ("Can we just omit time/alert for weekly goals?"): these are days tasks now, and a
    // Day goal of an amount alerts never.

    @Test("9: a days task alerts only on its planned days, and not once that day is ticked")
    func dayGoalAlertsOnItsDays() throws {
        let p = LogicPhone(clock: TestClock(2099, 10, 26, hour: 5))  // Monday
        // Its time once it's a days task: a new goal's time is dropped as it's added.
        p.addTyped("Morning run", in: "Fitness", type: .goal, mode: .repeating)
        let task = try #require(p.find("Morning run", in: "Fitness"))
        p.store.setGoalTarget(categoryID: p.cardID("Fitness"), taskID: task.id, target: 1)
        p.store.setGoalStep(categoryID: p.cardID("Fitness"), taskID: task.id, step: 1, days: 3, period: .day, weekdays: [2, 4, 6])
        p.store.setTaskTime(categoryID: p.cardID("Fitness"), taskID: task.id, time: 6 * 60, alertMinutesBefore: 10)
        let days = Set(p.alerts(for: "Morning run").map(\.day))
        let monday = p.today
        #expect(days == [monday, monday.adding(days: 2), monday.adding(days: 4)], "Mon, Wed, Fri: \(days.sorted())")
        p.tap("Morning run", in: "Fitness", times: 1)  // Monday ticked before 5:50
        #expect(!p.alerts(for: "Morning run").contains { $0.day == monday }, "Monday's is in")
        #expect(p.alerts(for: "Morning run").contains { $0.day == monday.adding(days: 2) })
        // Three a day is a goal with an amount: no time, no alerts.
        p.store.setGoalTarget(categoryID: p.cardID("Fitness"), taskID: task.id, target: 3)
        #expect(p.alerts(for: "Morning run").isEmpty)
        p.checkAll("9")
    }

    @Test("9: a days task with no planned days alerts every day until that day is ticked; a goal of an amount, never")
    func dayGoalWithoutPlan() throws {
        let p = LogicPhone(clock: TestClock(2099, 10, 26, hour: 5))
        p.addTyped("Water", in: "Fitness", type: .goal, mode: .repeating)
        let task = try #require(p.find("Water", in: "Fitness"))
        p.store.setGoalTarget(categoryID: p.cardID("Fitness"), taskID: task.id, target: 1)
        p.store.setGoalStep(categoryID: p.cardID("Fitness"), taskID: task.id, step: 1, days: 7, period: .day)
        p.store.setTaskTime(categoryID: p.cardID("Fitness"), taskID: task.id, time: 9 * 60, alertMinutesBefore: 0)
        #expect(p.alerts(for: "Water").count == 7)
        p.tap("Water", in: "Fitness", times: 1)
        #expect(p.alerts(for: "Water").count == 6)
        p.store.setGoalTarget(categoryID: p.cardID("Fitness"), taskID: task.id, target: 2)
        #expect(p.alerts(for: "Water").isEmpty)
    }

    // MARK: - 6 and 11: typed words

    @Test("6: “return U-Haul by Sunday 6pm” with a model's goal of 6 is a checkbox at 6 PM, carrying over until Sunday")
    func deadlineTimeIsNoGoal() throws {
        let p = LogicPhone(clock: TestClock(2099, 12, 7, hour: 9))
        let placed = p.smartAdd("return U-Haul by Sunday 6pm", in: "Errands", model: { _ in
            var t = ParsedTask(title: "Return U-Haul", type: .goal, mode: .oneTime)
            t.goalTarget = 6
            t.goalUnit = "pm"
            return t
        })
        let task = try #require(p.tasks("Errands").first { $0.id == placed?.id })
        #expect(task.taskType == .checkbox && task.goalTarget == nil)
        #expect(task.timeOfDay == 18 * 60)
        p.checkAll("6")
    }

    @Test("6: an amount that isn't a time still makes the model's goal with a deadline (“read 50 pages by Friday 6pm”)")
    func deadlineGoalStillAGoal() throws {
        let p = LogicPhone(clock: TestClock(2099, 12, 7, hour: 9))
        let placed = p.smartAdd("read 50 pages by Friday 6pm", in: "Study", model: { _ in
            var t = ParsedTask(title: "Read", type: .goal, mode: .oneTime)
            t.goalTarget = 50
            t.goalUnit = "pages"
            return t
        })
        let task = try #require(p.tasks("Study").first { $0.id == placed?.id })
        #expect(task.taskType == .goal && task.goalTarget == 50)
    }

    @Test("6: a model's goal of 6 “dinner” named “Team”, from “Team dinner 6pm Thursday”: a checkbox named “Team dinner”, at 6 PM on Thursday")
    func droppedGoalKeepsItsWords() throws {
        let p = LogicPhone(clock: TestClock(2099, 11, 2, hour: 9))  // Monday
        let placed = p.smartAdd("Team dinner 6pm Thursday", in: "Work", model: { _ in
            var t = ParsedTask(title: "Team", type: .goal, mode: .oneTime)
            t.goalTarget = 6
            t.goalUnit = "dinner"
            return t
        })
        let task = try #require(p.tasks("Work").first { $0.id == placed?.id })
        #expect(task.taskType == .checkbox && task.goalTarget == nil)
        #expect(task.title == "Team dinner")
        #expect(task.timeOfDay == 18 * 60 && task.dayOfWeek == 5)
        p.checkKept(typed: "Team dinner 6pm Thursday", placed, "6, Team dinner")
        // Jamal's stub: the first word for a name, and an amount not in the words at all.
        let stub = p.smartAdd("Team dinner Thursday at 6pm", in: "Work", model: { _ in
            var t = ParsedTask(title: "Team", type: .goal, mode: .oneTime)
            t.goalTarget = 20
            t.goalUnit = "miles"
            return t
        })
        let second = try #require(p.tasks("Work").first { $0.id == stub?.id })
        #expect(second.taskType == .checkbox && second.title == "Team dinner", "“\(second.title)”")
        p.checkKept(typed: "Team dinner Thursday at 6pm", stub, "6, Team dinner, stub")
    }

    @Test("11: “Run 20 miles, this week” is named “Run”, as without the comma")
    func commaBeforeThisWeek() throws {
        let p = LogicPhone(clock: TestClock(2099, 11, 2, hour: 9))
        for words in ["Run 20 miles, this week", "Run 20 miles this week", "Run 20 km, a week"] {
            let placed = p.smartAdd(words, in: "Fitness")
            let task = try #require(p.tasks("Fitness").first { $0.id == placed?.id })
            #expect(task.title == "Run", "“\(words)” is named “\(task.title)”")
            #expect(task.goalTarget == 20)
        }
    }
}
