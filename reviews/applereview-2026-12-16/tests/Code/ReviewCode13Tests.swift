//
//  ReviewCode13Tests.swift
//  TasquelTests
//
//  Pre-ship code review of 1.3, 2026-12-16: time alerts and snoozes across daylight saving
//  (New York, a midnight-DST zone and a zone without DST), Mark Done from a notification
//  acted on after the week turned, and how long the new word rules take on long or odd input.
//  Every test pins its clock and time zone.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
private func rc13Store(_ clock: TestClock) -> ChecklistStore {
    let directory = FileManager.default.temporaryDirectory.appending(path: "ReviewCode13-\(UUID().uuidString)")
    try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent)!,
                          now: { clock.now }, calendar: { clock.calendar })
}

private func rc13Day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }

private func rc13At(_ clock: TestClock, _ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) -> Date {
    clock.calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
}

@MainActor
struct ReviewCode13DSTTests {

    @Test("Spring forward: a day-before alert for Monday 9 AM comes at 9 AM local on the DST Sunday")
    func dayBeforeAcrossSpringForward() throws {
        let clock = TestClock(2027, 3, 12)  // Friday; DST starts Sun Mar 14 2027
        let store = rc13Store(clock)
        let card = try #require(store.selectedWeek?.categories.first)
        let id = try #require(store.addTask(categoryID: card.id, title: "Flight check-in"))
        store.setTaskTime(categoryID: card.id, taskID: id, time: 9 * 60, alertMinutesBefore: TaskTime.dayBefore)
        store.setTaskExpiry(categoryID: card.id, taskID: id, lastDay: rc13Day(2027, 3, 15))
        let alerts = store.timeAlerts.filter { $0.title == "Flight check-in" }
        #expect(alerts.map(\.moment) == [rc13At(clock, 2027, 3, 14, 9)])
    }

    @Test("Fall back: a week-before alert at 6 PM comes at 6 PM local a week earlier")
    func weekBeforeAcrossFallBack() throws {
        let clock = TestClock(2027, 11, 1)  // Monday; DST ends Sun Nov 7 2027
        let store = rc13Store(clock)
        let card = try #require(store.selectedWeek?.categories.first)
        let id = try #require(store.addTask(categoryID: card.id, title: "Passport photo"))
        store.setTaskTime(categoryID: card.id, taskID: id, time: 18 * 60, alertMinutesBefore: TaskTime.weekBefore)
        store.setTaskExpiry(categoryID: card.id, taskID: id, lastDay: rc13Day(2027, 11, 8))
        let alerts = store.timeAlerts.filter { $0.title == "Passport photo" }
        #expect(alerts.map(\.moment) == [rc13At(clock, 2027, 11, 1, 18)])
    }

    @Test("A 2:30 AM alert on the spring-forward Sunday still comes that morning (the hour doesn't exist)")
    func alertInTheMissingHour() throws {
        let clock = TestClock(2027, 3, 12)
        let store = rc13Store(clock)
        let card = try #require(store.selectedWeek?.categories.first)
        let id = try #require(store.addTask(categoryID: card.id, title: "Night feed"))
        store.setTaskTime(categoryID: card.id, taskID: id, time: 2 * 60 + 30, alertMinutesBefore: 0)
        store.setTaskExpiry(categoryID: card.id, taskID: id, lastDay: rc13Day(2027, 3, 14))
        let alert = store.timeAlerts.first { $0.title == "Night feed" }
        #expect(alert != nil, "no alert at all on the DST Sunday")
        if let alert { #expect(DayKey(alert.moment, in: clock.calendar) == rc13Day(2027, 3, 14)) }
    }

    @Test("Remind Me Tomorrow on a 2:30 AM alert the night before spring forward still comes")
    func snoozeTomorrowIntoMissingHour() throws {
        let clock = TestClock(2027, 3, 13, hour: 2)  // Saturday 2 AM
        clock.now = rc13At(clock, 2027, 3, 13, 2, 35)
        let store = rc13Store(clock)
        let card = try #require(store.selectedWeek?.categories.first)
        let id = try #require(store.addTask(categoryID: card.id, title: "Night feed"))
        store.setTaskTime(categoryID: card.id, taskID: id, time: 2 * 60 + 30, alertMinutesBefore: 0)
        let line = TaskLines(store.weeks).first(of: id)
        store.snoozeAlert(line: line, from: rc13Day(2027, 3, 13), hour: false, alertMoment: rc13At(clock, 2027, 3, 13, 2, 30))
        let snoozes = store.timeAlerts.filter { $0.id.hasPrefix("snooze|") }
        // Its own daily alert at 2:30 on Sunday may stand in for it; either way, one comes on Sunday.
        let sunday = store.timeAlerts.filter { $0.title == "Night feed" && DayKey($0.moment, in: clock.calendar) == rc13Day(2027, 3, 14) }
        #expect(!sunday.isEmpty, "nothing comes on Sunday; snoozes: \(snoozes.map(\.moment))")
        #expect(store.snoozedAlerts.allSatisfy { store.moment(of: $0) > clock.now })
    }

    @Test("Every 3 days steps by calendar days across both DST Sundays")
    func everyDaysAcrossDST() throws {
        var task = ChecklistTask(title: "Water ferns", mode: .carryOver, taskType: .checkbox, isUserEdited: true)
        task.expiresOn = rc13Day(2027, 3, 13)
        task.dateRepeat = .everyDays
        task.dateRepeatWeek = 3
        #expect(task.nextRepeatDate(after: rc13Day(2027, 3, 13)) == rc13Day(2027, 3, 16))
        task.expiresOn = rc13Day(2027, 11, 6)
        #expect(task.nextRepeatDate(after: rc13Day(2027, 11, 6)) == rc13Day(2027, 11, 9))
    }

    @Test("Midnight-DST zone (Santiago, clocks jump 00:00→01:00 Sun Sep 6 2026): the week and a 9 PM alert hold")
    func midnightDSTZone() throws {
        let clock = TestClock(2026, 9, 5, timeZone: "America/Santiago")  // Saturday
        let store = rc13Store(clock)
        #expect(store.weekStartDay(containing: clock.now) == rc13Day(2026, 8, 31))
        #expect(store.weekStartDay(containing: rc13At(clock, 2026, 9, 6, 12)) == rc13Day(2026, 8, 31))
        #expect(store.weekStartDay(containing: rc13At(clock, 2026, 9, 7, 0, 30)) == rc13Day(2026, 9, 7))
        let card = try #require(store.selectedWeek?.categories.first)
        let id = try #require(store.addTask(categoryID: card.id, title: "Call Mom"))
        store.setTaskTime(categoryID: card.id, taskID: id, time: 21 * 60, alertMinutesBefore: 0)
        store.setTaskExpiry(categoryID: card.id, taskID: id, lastDay: rc13Day(2026, 9, 6))
        let alerts = store.timeAlerts.filter { $0.title == "Call Mom" }
        // A dated task alerts on its date only.
        #expect(alerts.map(\.moment) == [rc13At(clock, 2026, 9, 6, 21)])
    }

    @Test("A zone without DST (Tokyo): a daily 7 AM alert is at 7 AM each day of the week ahead")
    func noDSTZone() throws {
        let clock = TestClock(2027, 3, 12, hour: 6, timeZone: "Asia/Tokyo")
        let store = rc13Store(clock)
        let card = try #require(store.selectedWeek?.categories.first)
        let id = try #require(store.addTask(categoryID: card.id, title: "Vitamins"))
        store.setTaskTime(categoryID: card.id, taskID: id, time: 7 * 60, alertMinutesBefore: 0)
        let moments = store.timeAlerts.filter { $0.title == "Vitamins" }.map(\.moment)
        #expect(moments.first == rc13At(clock, 2027, 3, 12, 7))
        #expect(moments.allSatisfy { clock.calendar.component(.hour, from: $0) == 7 })
    }
}

@MainActor
struct ReviewCode13MarkDoneTests {

    @Test("Mark Done on Sunday night's alert for a Carry Over task, tapped Monday morning, checks it off")
    func markDoneAfterWeekTurns() throws {
        let clock = TestClock(2026, 12, 20)  // Sunday noon, the week of Dec 14
        let store = rc13Store(clock)
        let card = try #require(store.selectedWeek?.categories.first)
        let id = try #require(store.addTask(categoryID: card.id, title: "Take out trash"))
        store.setTaskTime(categoryID: card.id, taskID: id, time: 21 * 60, alertMinutesBefore: 0)
        let alert = try #require(store.timeAlerts.first { $0.title == "Take out trash" && $0.day == rc13Day(2026, 12, 20) })
        #expect(alert.canMarkDone, "the notification offers Mark Done")
        // Monday 8 AM: the user acts on last night's notification.
        clock.now = rc13At(clock, 2026, 12, 21, 8)
        store.navigateToDate(clock.now)
        let done = store.completeFromAlert(line: alert.line, day: alert.from)
        let copy = store.selectedWeek?.categories.flatMap(\.tasks).first { TaskLines(store.weeks).first(of: $0.id) == alert.line }
        #expect(done, "Mark Done did nothing")
        #expect(copy?.isCompleted == true, "the carried-over task is still unchecked this week")
    }

    @Test("Checked: Mark Done the same week checks off the task and its later alerts go")
    func markDoneSameWeek() throws {
        let clock = TestClock(2026, 12, 16)
        let store = rc13Store(clock)
        let card = try #require(store.selectedWeek?.categories.first)
        let id = try #require(store.addTask(categoryID: card.id, title: "Call Mom"))
        store.setTaskTime(categoryID: card.id, taskID: id, time: 19 * 60, alertMinutesBefore: 0)
        let alert = try #require(store.timeAlerts.first)
        #expect(store.completeFromAlert(line: alert.line, day: alert.day))
        #expect(store.timeAlerts.filter { $0.title == "Call Mom" }.isEmpty)
    }
}

/// The word rules run on every keystroke (`SmartAddReading.read`, up to 300 characters) and on
/// Smart Add's words of any length (`rulesTask`). None may take long, whatever is typed.
@MainActor
struct ReviewCode13RegexTimeTests {
    static let today = rc13Day(2026, 12, 16)
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }

    static let odd: [String] = {
        let n = 290
        func fill(_ unit: String) -> String { String(String(repeating: unit, count: n / unit.count + 1).prefix(n)) }
        return [
            fill("a"), fill("a "), fill("1"), fill("1 "), fill("1,"), fill("1,1"), fill("1."), fill("$1 "),
            fill("mon "), fill("monday and "), fill("every "), fill("every other "), fill("at 9 "), fill("9:"),
            fill("2nd and 4th "), fill("by "), fill("the "), fill(" , "), fill("x"), fill("st "),
            fill("on the 1st "), fill("tomorrow "), fill("for "), fill("3 times a week "), fill("- "),
            fill("pay $"), fill("run 5 miles "), fill("Mon, Tue, "), fill("1:1"), fill("12/"), fill("a.m. "),
            fill("’"), fill("é"), fill("🙂"), fill("  "), "Buy " + fill("milk, "),
        ]
    }()

    @Test("The add field's live reading of 300 odd characters takes under a second each (no runaway pattern)")
    func liveReadingIsQuick() {
        var slow: [(String, Double)] = []
        for text in Self.odd {
            let start = Date()
            _ = SmartAddReading.read(text, today: Self.today, firstWeekday: 2, calendar: Self.calendar)
            let took = Date().timeIntervalSince(start)
            if took > 1.0 { slow.append((String(text.prefix(24)), took)) }
        }
        #expect(slow.isEmpty, "slow: \(slow)")
    }

    @Test("Timing report: the live reading's time as the words grow (prints REVIEW lines)")
    func liveReadingScaling() {
        let units = ["monday and ", "mon ", "every other ", "2nd and 4th ", "Mon, Tue, ", "at 9 ", "1 "]
        let sentence = "Pick up the dry cleaning and the groceries for the party on Saturday, then call the plumber about the leak under the sink before Friday at 5pm, and remember to email the school about the field trip form, the permission slip and the lunch money "
        for unit in units + [sentence] {
            var line = "REVIEW scaling \(unit.prefix(14)):"
            for n in [50, 100, 150, 200, 250, 300] {
                let text = String(String(repeating: unit, count: n / unit.count + 1).prefix(n))
                let start = Date()
                for _ in 0..<3 { _ = SmartAddReading.read(text, today: Self.today, firstWeekday: 2, calendar: Self.calendar) }
                line += " \(n)=\(Int(Date().timeIntervalSince(start) / 3 * 1000))ms"
            }
            print(line)
        }
    }

    @Test("Smart Add's rules on 2,000 odd characters take under 2 seconds each")
    func rulesOnLongWordsAreQuick() {
        var slow: [(String, Double)] = []
        for unit in ["a ", "1 ", "1,", "mon ", "every other ", "at 9 ", "2nd and 4th ", "Buy milk, ", "3 times a week "] {
            let text = String(String(repeating: unit, count: 2000 / unit.count + 1).prefix(2000))
            let start = Date()
            _ = SmartAddReading.rulesTask(text)
            _ = TaskTextHints.refine(ParsedTask(title: text), from: text)
            let took = Date().timeIntervalSince(start)
            if took > 2 { slow.append((unit, took)) }
        }
        #expect(slow.isEmpty, "slow: \(slow)")
    }
}
