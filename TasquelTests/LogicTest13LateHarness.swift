//
//  LogicTest13LateHarness.swift
//  TasquelTests
//
//  The /logic-test of 2026-12-10: 1.3's last rules (2026-12-08 to 12-10) as the UI calls them
//  (Skip This Week, a Custom… alert, the date's calendar with its repeat and Hide Until, the
//  Hide Until question on a task's line) and the invariants they add (18–23), on top of the
//  2026-11-29 harness (LogicTestHarness.swift) and the 2026-12-07 one (LogicTest13Harness.swift).
//  `checkAll` runs all three sets.
//

import Testing
import Foundation
@testable import Tasquel

// MARK: - 1.3's last controls, as the UI calls them

extension LogicPhone {
    /// A repeating task's swipe ▸ Skip (only a Repeating task's swipe has it), its countdown run
    /// out (since 2026-12-12: `beginSkip`, then `confirmSkip`; no Undo message, the countdown's
    /// Undo was under the task). For the countdown itself, the Dec 12 harness's `startSkip`.
    func skip(_ prefix: String, in name: String) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        guard t.mode == .repeating else { Issue.record("“\(t.title)” isn't Repeating: its swipe has no Skip"); return }
        store.beginSkip(categoryID: cardID(name), taskID: t.id)
        store.confirmSkip(t.id)
    }

    /// The options' Time page with Custom…: a time, and one alert at a date and minute of its own
    /// (`alertAt`; it replaces minutes before).
    func setCustomAlert(_ prefix: String, in name: String, time: Int, on day: DayKey, at minute: Int) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        store.setTaskTime(categoryID: cardID(name), taskID: t.id, time: time, alertMinutesBefore: nil,
                          alertAt: AlertMoment(day: day, minute: minute))
    }

    /// The date's calendar (edit mode's calendar, a date mark, or the options' Day row ▸
    /// calendar), as `TaskRowCard` saves it: Set saves the date (a day, or a whole week) with its
    /// repeat and, for Every Month on its weekday, its place (`setTaskDate`); then a Hide Until
    /// picked in its section (Every Month and Every Year on a task that isn't One-Time) is
    /// answered when it changes the choice in effect, answers the line's question, or came with a
    /// new repeat (`calendarPickAnswers`, `setHideUntil`). Set with only Hide Until changed saves
    /// no date. Nil `day`: Remove Date.
    func setDate(_ prefix: String, in name: String, _ day: DayKey?, wholeWeek: Bool = false,
                 repeats: DateRepeat? = nil, repeatWeek: Int? = nil, hideUntil pick: RepeatShows? = nil) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        let id = cardID(name)
        let unchanged = day != nil && day == t.expiresOn && wholeWeek == t.expiresWithWeek && repeats == t.dateRepeat
            && (repeats != .monthlyWeekday || repeatWeek == nil || repeatWeek == t.dateRepeatWeek)
        if !unchanged {
            store.setTaskDate(categoryID: id, taskID: t.id, lastDay: day, wholeWeek: wholeWeek, repeats: repeats, repeatWeek: repeatWeek)
        }
        guard let pick, t.mode != .oneTime,
              let now = store.selectedWeek?.categories.first(where: { $0.id == id })?.tasks.first(where: { $0.id == t.id }) else { return }
        let repeatChanged = (wholeWeek ? nil : repeats) != t.dateRepeat
        if now.calendarPickAnswers(pick, repeatChanged: repeatChanged) {
            store.setHideUntil(categoryID: id, taskID: t.id, pick)
        }
    }

    /// The question on a task's line, "Hide until: [1 Week Before] [1 Month Before] [Show
    /// Always]" (`setHideUntil`): shown while the task asks (`asksHideUntil`) and isn't One-Time,
    /// not in a past week, nor while a date offer is on its line; its pills are the repeat's
    /// choices. Returns whether the task moved (the row slides away, no pop-up).
    @discardableResult
    func answerHideUntil(_ prefix: String, in name: String, _ choice: RepeatShows) -> Bool {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return false }
        // The type and mode menu's Hide Until line (JB, 2026-12-16; the line's question before):
        // a task that isn't One-Time, dated after this week, its date's choices.
        guard t.mode != .oneTime, !store.isPastWeek(week), let date = t.expiresOn, t.expiresWithWeek != true,
              date > store.weekOfDate(store.currentDay).adding(days: 6),
              RepeatShows.choices(forDate: t.dateRepeat, week: t.dateRepeatWeek).contains(choice) else {
            Issue.record("“\(t.title)” in \(name) shows no Hide Until line with \(choice)"); return false
        }
        return store.setHideUntil(categoryID: cardID(name), taskID: t.id, choice)
    }
}

// MARK: - The invariants of 1.3's last rules

extension LogicPhone {
    /// 18–23, from CLAUDE.md's 1.3 lines of 2026-12-08 to 12-10. Name the step as for `check`.
    func check13Late(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        let s = store
        let today = s.currentDay
        let currentStart = s.weekStartDay(containing: clock.now)
        let lines = TaskLines(s.weeks)
        func fail(_ ok: Bool, _ message: @autoclosure () -> String) {
            #expect(ok, "\(step): \(message())", sourceLocation: sourceLocation)
        }
        // The saved weeks, the one on screen and the page beside it, as `check` reads them.
        var shown = s.weeks
        if let viewed = s.selectedWeek, !shown.contains(where: { $0.id == viewed.id }) { shown.append(viewed) }
        let preview = s.previewWeek(for: clock.weeks(1, from: s.selectedDate))
        if !shown.contains(where: { $0.id == preview.id }) { shown.append(preview) }
        let gregorian = Calendar(identifier: .gregorian)
        func daysIn(_ d: DayKey) -> Int {
            gregorian.range(of: .day, in: .month, for: gregorian.date(from: DateComponents(year: d.year, month: d.month, day: 1))!)!.count
        }
        // Two places a month as `dateRepeatWeek` keeps them (2026-12-11): two digits, earlier
        // first, 5 the last; or one place, 1…4 or -1.
        func places(_ n: Int?) -> [Int]? {
            guard let n else { return nil }
            if [1, 2, 3, 4, -1].contains(n) { return [n] }
            let a = n / 10, b = n % 10
            return (1...4).contains(a) && (2...5).contains(b) && a < b ? [a, b == 5 ? -1 : b] : nil
        }
        // "every 40 days" (2–3650 days), "every 3 months" (2–120), 2026-12-10.
        func count(_ kind: DateRepeat?, _ n: Int?) -> Int? {
            guard let n else { return nil }
            switch kind {
            case .everyDays?: return (2...3650).contains(n) ? n : nil
            case .everyMonths?: return (2...120).contains(n) ? n : nil
            default: return nil
            }
        }
        // CLAUDE.md: Every Month either kind 1 Week Before and Don't Hide; Every Year all three;
        // Every 2 Weeks, two a month and every N days under 28 none; every N from 28 days the
        // first two, from 60 days (and months) all three.
        func offered(_ kind: DateRepeat?, _ n: Int? = nil) -> Set<RepeatShows> {
            switch kind {
            case .monthlyWeekday? where places(n)?.count == 2: return []
            case .monthly?, .monthlyWeekday?: return [.weekBefore, .always]
            case .yearly?: return [.weekBefore, .monthBefore, .always]
            // Every Week: hidden until its date's week, or there every week (the user, 2026-12-13).
            case .everyDays? where n == 7: return [.weekOf, .always]
            case .everyDays?, .everyMonths?:
                guard let c = count(kind, n) else { return [] }
                let days = kind == .everyDays ? c : c * 30
                return days < 28 ? [] : days < 60 ? [.weekBefore, .always] : [.weekBefore, .monthBefore, .always]
            default: return []
            }
        }

        // The earliest date each card name and task name has in the saved weeks: a task dated
        // later is a next one of a date that repeats (`placeNextDates`: next ones aren't linked).
        var earliest: [String: DayKey] = [:]
        for week in s.weeks {
            for card in week.categories {
                for task in card.tasks {
                    guard let date = task.expiresOn else { continue }
                    let key = "\(card.name.lowercased())|\(DuplicateNames.key(task.title))"
                    earliest[key] = min(earliest[key] ?? date, date)
                }
            }
        }

        for week in shown where !s.isPastWeek(week) {
            for card in week.categories {
                for task in card.tasks {
                    let at = "“\(task.title)” in \(card.name), week of \(week.startDay)"
                    // 18. Every Month on its weekday ("`DateRepeat.monthlyWeekday` … with
                    //     `ChecklistTask.dateRepeatWeek` (1…4, or -1 for the last …) … The weekday is
                    //     the date's own; a next date is the same place next month"): a place only
                    //     with that repeat, and the date is that place of its month.
                    //     (Since 2026-12-10/11 the number also holds two places a month, "the 2nd
                    //     & 4th Monday", and every N days' or months' count.)
                    if let place = task.dateRepeatWeek {
                        switch task.dateRepeat {
                        case .monthlyWeekday?:
                            fail(places(place) != nil, "\(at): its weekday place \(place) isn't 1…4, the last, or two of them")
                        case .everyDays?, .everyMonths?:
                            fail(count(task.dateRepeat, place) != nil, "\(at): every \(place) \(task.dateRepeat == .everyDays ? "days" : "months") is out of range")
                        default:
                            fail(false, "\(at) keeps a number (\(place)) but repeats \(task.dateRepeat.map { "\($0)" } ?? "never")")
                        }
                    }
                    if task.dateRepeat == .everyDays || task.dateRepeat == .everyMonths {
                        fail(task.dateRepeatWeek != nil, "\(at) repeats every N with no N")
                    }
                    if task.dateRepeat == .monthlyWeekday {
                        if let date = task.expiresOn, let ps = places(task.dateRepeatWeek) {
                            let ordinal = (date.day - 1) / 7 + 1, isLast = date.day + 7 > daysIn(date)
                            let ok = ps.contains { $0 == -1 ? isLast : $0 == ordinal }
                            fail(ok, "\(at) repeats on the \(ps.map { $0 == -1 ? "last" : "#\($0)" }.joined(separator: " & ")) weekday of the month, but is dated \(date)")
                        } else {
                            fail(false, "\(at) repeats on its weekday with no date or no place")
                        }
                    }
                    // 19. Hide Until ("`RepeatShows`: … `choices(for:)` gives Every Month, either
                    //     kind, 1 Week Before and Show Always, Every Year all three, Every 2 Weeks
                    //     none"; "cleared with the repeat"; the question "on the task only (copies
                    //     start without it, as does every next one)"): a choice only where its repeat
                    //     offers it; the question only where there's a choice, never on a copy.
                    if let shows = task.dateRepeatShows {
                        fail(offered(task.dateRepeat, task.dateRepeatWeek).contains(shows), "\(at) hides until \(shows), which \(task.dateRepeat.map { "\($0)" } ?? "no repeat") \(task.dateRepeatWeek.map { "(\($0)) " } ?? "")doesn't offer")
                    }
                    if task.asksHideUntil == true {
                        fail(!offered(task.dateRepeat, task.dateRepeatWeek).isEmpty, "\(at) asks Hide Until, with \(task.dateRepeat.map { "\($0)" } ?? "no repeat"), which offers no choice")
                        // A copy whose repeat was set in its own week is the task there (`setDateRepeat`,
                        // "on the task only"): only a carried copy starts without it, and copies ahead.
                        fail(task.carriedFrom == nil && (task.repeatsFrom == nil || week.startDay <= currentStart), "\(at) asks Hide Until, but it's a copy (copies start without the question)")
                    }
                    // 23. A next one comes back by its Hide Until ("A next date comes back by it:
                    //     … `max(week of the come-back date, this week)`"; a week before, a month
                    //     before (clamped), Show Always at once; none saved is the kind's default):
                    //     a next one of an Every Month or Every Year date is never in a week before
                    //     the one its come-back day is in. (A task typed again by hand with the same
                    //     name and a later date counts as a next one here: judge such a failure by hand.)
                    //     (Since 2026-12-11 a repeat with no choice, Every 2 Weeks, two a month or
                    //     every N days under 28, comes back a week before.)
                    let key = "\(card.name.lowercased())|\(DuplicateNames.key(task.title))"
                    if let kind = task.dateRepeat, let date = task.expiresOn, !task.expiresWithWeek,
                       let first = earliest[key], first < date {
                        let choices = offered(kind, task.dateRepeatWeek)
                        let shows = choices.isEmpty ? .weekBefore : task.dateRepeatShows ?? (kind == .yearly ? .monthBefore : .weekBefore)
                        if shows != .always {
                            var back = date.adding(days: -7)
                            if shows == .monthBefore {
                                let month = date.month == 1 ? 12 : date.month - 1, year = date.month == 1 ? date.year - 1 : date.year
                                back = DayKey(year: year, month: month, day: min(date.day, daysIn(DayKey(year: year, month: month, day: 1))))
                            }
                            let backWeek = s.weekStartDay(containing: back.date(in: s.calendar))
                            fail(week.startDay >= backWeek,
                                 "\(at): its next date \(date) hides until \(shows), so it comes back in the week of \(backWeek), not before")
                        }
                    }
                }
            }
        }

        // 20. Skip This Week ("it takes the task out of this week only, back next week unchecked
        //     … in a later week dismissed there as a delete is, so sync doesn't bring it back";
        //     `skippedTasks`: "the week after is built and synced from `withSkippedTasks`"): a
        //     skipped task isn't in the week it was skipped in, and the week after, where its card
        //     is and it wasn't deleted, has it back.
        for week in s.weeks where !s.isPastWeek(week) || week.startDay == currentStart.adding(days: -7) {
            for skipped in week.skippedTasks ?? [] {
                let line = lines.first(of: skipped.task.id)
                let at = "“\(skipped.task.title)”, skipped for the week of \(week.startDay)"
                if !s.isPastWeek(week) {
                    fail(!week.categories.contains { $0.tasks.contains { lines.first(of: $0.id) == line } }, "\(at), is in that week")
                }
                let nextStart = week.startDay.adding(days: 7)
                // A saved later week as it will be once viewed (sync catches it up then), as the
                // calendar reads it (Ruth, 2026-12-12: raw, a skip's return wasn't in it yet).
                var memo: [DayKey: Week] = [:]
                let next = s.weeks.contains(where: { $0.startDay == nextStart })
                    ? s.weekAsItWillBe(startingOn: nextStart, &memo, lines: lines)
                    : (preview.startDay == nextStart ? preview : nil)
                // A task whose date is over before the week after doesn't come back there (a
                // repeating one "repeats until then"; a monthly one's next date comes instead).
                guard let next, !s.isPastWeek(next), !(skipped.task.expiresOn.map { $0 < nextStart } ?? false),
                      let name = week.categories.first(where: { $0.id == skipped.categoryID })?.name,
                      let card = next.categories.first(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }),
                      !(next.dismissedCarryOvers ?? []).contains(where: { lines.first(of: $0) == line }),
                      !(next.dismissedRepeating ?? []).contains(skipped.task.title) else { continue }
                // …or skipped there too (a second week's Skip; the Dec 12 proof).
                let back = next.categories.contains { $0.tasks.contains { lines.first(of: $0.id) == line } }
                    || card.tasks.contains { $0.isNamesake(of: skipped.task, as: .repeating) }
                    || (next.skippedTasks ?? []).contains { lines.first(of: $0.task.id) == line }
                fail(back, "\(at), isn't back in \(card.name) the week after (\(nextStart))")
            }
        }

        // 21. A task's own alert and Settings' reminder ("A task with its own alert gets no
        //     Settings reminder before its date while Time Alerts are on (`hasOwnAlert`)"; "the
        //     copy in the week the reminder falls in decides, else the latest before it"): no
        //     expiration reminder for a line whose deciding copy has a time and an alert.
        if s.alertsAtTaskTimes {
            for reminder in s.expiryReminders {
                let parts = reminder.id.split(separator: "|")
                guard parts.count == 2, let line = UUID(uuidString: String(parts[0])) else { continue }
                let holding = s.weekStartDay(containing: reminder.day.date(in: s.calendar))
                let copy = s.weeks.filter { $0.startDay <= holding }.sorted { $0.startDay > $1.startDay }
                    .lazy.compactMap { $0.categories.flatMap(\.tasks).first { lines.first(of: $0.id) == line } }.first
                if let copy {
                    fail(!(copy.timeOfDay != nil && (copy.alertMinutesBefore != nil || copy.alertAt != nil)),
                         "a Settings reminder on \(reminder.day) for “\(copy.title)”, which has its own alert")
                }
            }
        }

        // 22. Rows leaving the week on screen ("the task stays where it was, faded, … then leaves
        //     (`store.leaving` …); a week change ends them"): each is on the week on screen, and
        //     its task is in the week it went to.
        for gone in s.leaving {
            fail(gone.weekStart == s.selectedWeek?.startDay,
                 "“\(gone.task.title)” shows leaving the week of \(gone.weekStart), but the week of \(s.selectedWeek?.startDay.description ?? "?") is on screen")
            fail(s.hasTask(gone.task.id, inWeekStarting: gone.target),
                 "“\(gone.task.title)” shows leaving for the week of \(gone.target), but it isn't there")
        }
        _ = today
    }
}
