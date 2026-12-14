//
//  LogicTestDec14Harness.swift
//  TasquelTests
//
//  The /logic-test of 2026-12-14 (run the night of Dec 13): JB's changes after the Dec 13
//  fixes. A day is a date on a task that isn't Repeating (the Day row, Smart Add, the add row,
//  a mode change, saved tasks: `setTaskDay`, `dayDate`, `giveDaysTheirDates`, `dateIsDay`);
//  Remind Me Tomorrow comes past a task's date unless it repeats; the Reminder switch
//  (`remindersOff`) silences a task's alert and its date reminder; Smart Add keeps only typed
//  words in a name; the day, date and time beside a name are no longer buttons (the type/mode
//  pop-up is the one way in). The controls as the UI calls them, and invariants 34–36, run by
//  `checkToday` after the earlier sets.
//

import Testing
import Foundation
@testable import Tasquel

// MARK: - The controls, as the UI calls them

extension LogicPhone {
    /// The type/mode pop-up's Day row (`TaskOptionsPicker.dayRow` → `store.setTaskDay`): a
    /// weekday 1 (Sunday) … 7 (Saturday), or nil for Any.
    func pickDay(_ prefix: String, in name: String, _ day: Int?) {
        guard let t = find(prefix, in: name), let c = week.categories.first(where: { $0.name == name }) else {
            Issue.record("no “\(prefix)” in \(name)"); return
        }
        store.setTaskDay(categoryID: c.id, taskID: t.id, day: day)
    }

    /// The switch beside Reminder, in the type/mode pop-up or the edit mode's calendar
    /// (`store.setRemindersOff`): `on` false switches the task's reminders off. Shown only while
    /// something would notify (its own alert, or a date with Date Reminders on).
    func switchReminders(_ prefix: String, in name: String, on: Bool) {
        guard let t = find(prefix, in: name), let c = week.categories.first(where: { $0.name == name }) else {
            Issue.record("no “\(prefix)” in \(name)"); return
        }
        let hasOwn = t.hasOwnAlert
        let datesRemind = store.remindsBeforeExpiry && t.expiresOn != nil
        if !hasOwn && !datesRemind { Issue.record("“\(t.title)” has nothing to remind about: the pop-up shows no switch") }
        store.setRemindersOff(categoryID: c.id, taskID: t.id, off: !on)
    }
}

// MARK: - The invariants of Dec 14

extension LogicPhone {
    /// 34–36, from CLAUDE.md and JB's words of 2026-12-13. Name the step as for `check`.
    func checkDec14(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        let s = store
        func fail(_ ok: Bool, _ message: @autoclosure () -> String) {
            #expect(ok, "\(step): \(message())", sourceLocation: sourceLocation)
        }
        var shown = s.weeks.filter { !s.isPastWeek($0) }
        if let viewed = s.selectedWeek, !s.isPastWeek(viewed), !shown.contains(where: { $0.id == viewed.id }) { shown.append(viewed) }
        let gregorian = Calendar.weekDates(in: s.calendar.timeZone)

        // 34. A day is a date off Repeating (JB, 2026-12-13: "keeping days without dates may be
        //     more of a problem"; `setTaskDay`): in a week that isn't past, a task that isn't
        //     Repeating, isn't a goal and whose date doesn't repeat, with a day, has a date (not a
        //     whole week's) on that weekday.
        for week in shown {
            for card in week.categories {
                for task in card.tasks where task.mode != .repeating && task.taskType != .goal && task.dateRepeat == nil {
                    guard let day = task.dayOfWeek else { continue }
                    guard let date = task.expiresOn, !task.expiresWithWeek else {
                        fail(false, "“\(task.title)” in \(card.name), week of \(week.startDay), \(task.mode): day \(Weekday.name(day, short: true)) with no date")
                        continue
                    }
                    let weekday = gregorian.component(.weekday, from: date.date(in: gregorian))
                    fail(weekday == day, "“\(task.title)” in \(card.name), week of \(week.startDay): day \(Weekday.name(day, short: true)) but dated \(date) (\(Weekday.name(weekday, short: true)))")
                }
            }
        }

        // 35. Reminders off (`remindersOff`, the switch beside Reminder): nothing notifies for the
        //     task: no time alert (own, Custom… or snoozed) whose copy in its week has it off, and
        //     no Date Reminder for a date whose copy has it off.
        let lines = TaskLines(s.weeks)
        var memo: [DayKey: Week] = [:]
        for alert in s.timeAlerts {
            let start = s.weekStartDay(containing: alert.from.date(in: s.calendar))
            let week = s.weekAsItWillBe(startingOn: start, &memo, lines: lines)
            if let copy = week.categories.flatMap(\.tasks).first(where: { lines.first(of: $0.id) == alert.line }), copy.remindersOff == true {
                fail(false, "a time alert (\(alert.id)) for “\(copy.title)”, whose reminders are off, on \(alert.day)")
            }
        }
        for reminder in s.expiryReminders {
            let parts = reminder.id.split(separator: "|")
            guard parts.count >= 2, let line = UUID(uuidString: String(parts[0])) else { continue }
            let date = String(parts[1])
            for week in shown {
                for task in week.categories.flatMap(\.tasks) where lines.first(of: task.id) == line && task.expiresOn?.description == date {
                    fail(task.remindersOff != true, "a Date Reminder (\(reminder.title)) for “\(task.title)”, whose reminders are off")
                }
            }
        }

        // 36. A date from a day is a date (`dateIsDay` only with one).
        for week in shown {
            for card in week.categories {
                for task in card.tasks where task.dateIsDay == true {
                    fail(task.expiresOn != nil, "“\(task.title)” in \(card.name), week of \(week.startDay): marked dated by its day, with no date")
                }
            }
        }
    }
}
