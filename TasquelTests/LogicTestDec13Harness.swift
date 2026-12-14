//
//  LogicTestDec13Harness.swift
//  TasquelTests
//
//  The /logic-test of 2026-12-13: 1.3's rules since the Dec 12 logic test's fixes (9d62b7b):
//  missed dates giving way (and dates missed while away, noted for Last Week), Skip on any
//  date that repeats (and on a next one shown ahead), the drop-down's Skipped with Bring Back,
//  Every Week and its Week Of, the Set and add-row Hide Until, duplicates that tell dates and
//  times apart, and the "is due" / "is" reminder wording. The controls as the UI calls them,
//  and the invariants they add (28–33), on top of the four earlier harness files.
//  `checkToday` runs every set; `checkTodaySurvivesRelaunch` the relaunch checks.
//

import Testing
import Foundation
@testable import Tasquel

// MARK: - The controls, as the UI calls them

extension LogicPhone {
    /// Skip on a date's next one shown ahead in a later week (its "Not here yet" pop-up's
    /// "Skip Apr 21": `skipForeseen`). Only on a row shown ahead (`isForeseen`), in a week that
    /// isn't past.
    @discardableResult
    func skipAhead(_ prefix: String, in name: String) -> Bool {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return false }
        guard store.isForeseen(t.id) else { Issue.record("“\(t.title)” in \(name) isn't a next one shown ahead: no “Skip” pop-up"); return false }
        return store.skipForeseen(t.id)
    }

    /// The week's drop-down ▸ Skipped (`skipped(in:)`), for the week on screen.
    var skippedLines: [ChecklistStore.SkippedLine] { store.skipped(in: week) }

    /// Skipped's Bring Back on the line of that name (and date, if given): `store.bringBack`,
    /// only where the line offers it.
    @discardableResult
    func bringBack(_ prefix: String, date: DayKey? = nil) -> Bool {
        guard let line = skippedLines.first(where: { $0.title.lowercased().hasPrefix(prefix.lowercased()) && (date == nil || $0.date == date) }) else {
            Issue.record("Skipped lists no “\(prefix)”\(date.map { " on \($0)" } ?? "")"); return false
        }
        guard line.canBringBack else { Issue.record("Skipped's “\(line.title)” offers no Bring Back"); return false }
        return store.bringBack(line)
    }

    /// Last Week's Bring on a row of Left Behind (the sheet that opened, or `store.rollUp`):
    /// a date missed while the app wasn't opened (`notedMissed`) is made here (`bringMissed`);
    /// anything else comes into this week carrying over (`bringIntoCurrentWeek`), as
    /// `LastWeekSheet` does.
    @discardableResult
    func bringFromLastWeek(_ prefix: String, _ rollUp: WeekRollUp?) -> UUID? {
        guard let rollUp, let item = rollUp.leftBehind.first(where: { $0.task.title.lowercased().hasPrefix(prefix.lowercased()) }) else {
            Issue.record("Last Week's Left Behind lists no “\(prefix)”"); return nil
        }
        if rollUp.notedMissed.contains(item.id) { return store.bringMissed(taskID: item.id) }
        let id = store.bringIntoCurrentWeek(categoryID: item.categoryID, taskID: item.id,
                                            fromWeekStarting: item.weekStart ?? rollUp.weekStart, mode: .carryOver)
        store.addedElsewhere = nil
        return id
    }

    /// The date's calendar on a Repeating task: its Repeat menu starts on Every Week (`ExpiryPicker
    /// .isRepeating`), so Set saves the date as Every Week, its weekday the task's day. Dated in a
    /// later week, Set asks "Hide until the week of …?" (`asksHideFirst`): `hide` is the answer,
    /// `.weekOf` (Hide Until Week of …) or `.always` (Don't Hide). The same pick made in the
    /// Repeat menu's Hide Until first saves the same (`setAnswering`, `calendarPickAnswers`).
    func setEveryWeek(_ prefix: String, in name: String, _ day: DayKey, hide: RepeatShows = .always) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        if t.mode != .repeating { Issue.record("“\(t.title)” isn't Repeating: its Repeat menu doesn't start on Every Week") }
        setDate(prefix, in: name, day, repeats: .everyDays, repeatWeek: 7, hideUntil: hide)
    }

    /// The reminders the phone has scheduled (`expiryReminders`), by title.
    func reminders(for prefix: String) -> [ExpiryReminder] {
        store.expiryReminders.filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }
    }
}

// MARK: - The invariants of Dec 13

extension LogicPhone {
    /// Every invariant: 1–11 (Nov 29), 12–17 (Dec 7), 18–23 (Dec 10), 24–27 (Dec 12) and
    /// today's 28–33.
    func checkToday(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        checkEvery(step, sourceLocation: sourceLocation)
        checkDec13(step, sourceLocation: sourceLocation)
        checkDec14(step, sourceLocation: sourceLocation)
    }

    /// `checkEverySurvivesRelaunch`, and the week's Skipped and the noted missed dates the same.
    func checkTodaySurvivesRelaunch(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        checkEverySurvivesRelaunch(step, sourceLocation: sourceLocation)
        guard let viewed = store.selectedWeek else { return }
        let again = Self.makeStore(directory: directory, defaults: defaults, clock: clock)
        again.navigateToDate(store.selectedDate)
        guard let shown = again.selectedWeek else { Issue.record("\(step): no week after relaunch", sourceLocation: sourceLocation); return }
        #expect(again.skipped(in: shown) == store.skipped(in: viewed),
                "\(step): the week of \(viewed.startDay)'s Skipped differs after relaunch", sourceLocation: sourceLocation)
        #expect(again.weeks.map { $0.missedDates ?? [] } == store.weeks.map { $0.missedDates ?? [] },
                "\(step): the missed dates noted differ after relaunch", sourceLocation: sourceLocation)
    }

    /// 28–33, from CLAUDE.md's lines of 2026-12-12 night and 12-13. Name the step as for `check`.
    func checkDec13(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        let s = store
        let today = s.currentDay
        let thisWeek = s.weekStartDay(containing: s.currentDate)
        func fail(_ ok: Bool, _ message: @autoclosure () -> String) {
            #expect(ok, "\(step): \(message())", sourceLocation: sourceLocation)
        }
        var shown = s.weeks
        if let viewed = s.selectedWeek, !shown.contains(where: { $0.id == viewed.id }) { shown.append(viewed) }
        let preview = s.previewWeek(for: clock.weeks(1, from: s.selectedDate))
        if !shown.contains(where: { $0.id == preview.id }) { shown.append(preview) }
        func isDone(_ t: ChecklistTask) -> Bool { t.isCompleted || (t.taskType == .goal && t.goalIsComplete) }

        // 28. Missed dates give way (CLAUDE.md, Missed dates, the user's pick (b) of 2026-12-12:
        //     "a repeat's date gone by unfinished stays, late, until its next one comes, then gives
        //     way: from the week holding its next one it isn't carried (`givesWayIn`)"; "Bills
        //     (`staysUntilPaid`) still stay late until paid, one row"):
        //     (a) no unfinished task marked to give way in a week is in that week or a later one;
        //     (b) in this week and later ones, no card holds a late date of a repeat (dated before
        //     the week, not an unpaid bill) beside a later one of the same name.
        for week in shown {
            for card in week.categories {
                for task in card.tasks where !isDone(task) {
                    // (In its own date's week it's history there, not carried: only a copy
                    // carried past its date into the week its next one is in breaks the rule.)
                    if let gives = task.givesWayIn, let date = task.expiresOn, date < week.startDay {
                        fail(week.startDay < gives, "“\(task.title)” (\(task.expiresOn.map(\.description) ?? "no date")) gives way in the week of \(gives), but it's in \(card.name) in the week of \(week.startDay)")
                    }
                }
                guard week.startDay >= thisWeek else { continue }
                let open = card.tasks.filter { !isDone($0) && $0.expiresOn != nil }
                for late in open where late.expiresOn! < week.startDay && late.isPastDue != true && !late.staysUntilPaid {
                    if let next = open.first(where: { $0.id != late.id && DuplicateNames.key($0.title) == DuplicateNames.key(late.title)
                        && $0.expiresOn! > late.expiresOn! && $0.dateRepeat != nil }) {
                        fail(false, "“\(late.title)” late (\(late.expiresOn!)) beside its next one (\(next.expiresOn!)) in \(card.name), week of \(week.startDay)")
                    }
                }
            }
        }

        // 29. A skipped date isn't due (CLAUDE.md, Skip a date: "`skipDate` moves its date on to
        //     the next one … its untouched copies on the way going"; a next one shown ahead
        //     skipped: "the line keeps the date (`skipsDates`) … `nextRepeatDate` steps over it"):
        //     (a) no task is dated on a date its own skips list holds;
        //     (b) while a skip can come back (`canBringBack`), no unfinished task of its name in
        //     its card, this week or later, is dated on the skipped date (one that moved on).
        for week in shown {
            for card in week.categories {
                for task in card.tasks {
                    if let date = task.expiresOn, task.skipsDates?.contains(date) == true {
                        fail(false, "“\(task.title)” in \(card.name), week of \(week.startDay), is dated \(date), a date its line skips")
                    }
                }
            }
        }
        for week in s.weeks {
            for skipped in week.skippedDates ?? [] where skipped.movedFrom != nil && s.canBringBack(skipped) {
                let name = week.categories.first { $0.id == skipped.categoryID }?.name ?? ""
                for other in shown where other.startDay >= thisWeek {
                    for card in other.categories where card.name.caseInsensitiveCompare(name) == .orderedSame {
                        for task in card.tasks where !isDone(task) && task.expiresOn == skipped.date
                            && DuplicateNames.key(task.title) == DuplicateNames.key(skipped.title) {
                            fail(false, "“\(task.title)” is still dated \(skipped.date) in \(card.name), week of \(other.startDay), though that date was skipped (in the week of \(week.startDay))")
                        }
                    }
                }
            }
        }

        // 30. Dates missed while away (CLAUDE.md: "Dates that came and went while the app wasn't
        //     opened are noted in the week it was opened in (`Week.missedDates` …)"): each noted
        //     date is before today, not skipped by its line, each card's task noted once a week,
        //     its dates once each; none of them is still a date an unfinished task of that name
        //     and card is dated on in this week or later (missed and still to do at once).
        for week in s.weeks {
            var names: Set<String> = []
            for noted in week.missedDates ?? [] {
                let key = "\(noted.categoryName.lowercased())|\(DuplicateNames.key(noted.task.title))"
                fail(names.insert(key).inserted, "“\(noted.task.title)” is noted missed twice in the week of \(week.startDay)")
                fail(Set(noted.dates).count == noted.dates.count, "“\(noted.task.title)”'s missed dates repeat a date: \(noted.dates)")
                for date in noted.dates {
                    fail(date < today, "“\(noted.task.title)” is noted missed on \(date), not yet gone by (today \(today))")
                    fail(noted.task.skipsDates?.contains(date) != true, "“\(noted.task.title)” is noted missed on \(date), a date its line skipped")
                }
                for other in shown where other.startDay >= thisWeek {
                    for card in other.categories where card.name.caseInsensitiveCompare(noted.categoryName) == .orderedSame {
                        for task in card.tasks where !isDone(task) && DuplicateNames.key(task.title) == DuplicateNames.key(noted.task.title) {
                            if let date = task.expiresOn, noted.dates.contains(date) {
                                fail(false, "“\(task.title)” is noted missed on \(date) and still to do on it in \(card.name), week of \(other.startDay)")
                            }
                        }
                    }
                }
            }
        }

        // 31. Every Week (CLAUDE.md, Date repeats, the user, 2026-12-13: "A Repeating task's first
        //     date starts on Every Week … the date's weekday becomes its day … there every week
        //     from this one: Don't Hide, the default … Week Of … picked, the task hides until its
        //     date's week … then every week on its day"): a Repeating task on Every Week has its
        //     date's weekday as its day; with Week Of, in this week or later, it's in no week
        //     before its date's week.
        for week in shown {
            for card in week.categories {
                for task in card.tasks where task.mode == .repeating && task.dateRepeat == .everyDays && task.dateRepeatWeek == 7 {
                    guard let date = task.expiresOn else { continue }
                    let weekday = s.calendar.component(.weekday, from: date.date(in: s.calendar))
                    fail(task.dayOfWeek == weekday, "“\(task.title)” repeats every week from \(date), a \(weekday) (1 Sunday), but its day is \(task.dayOfWeek.map(String.init) ?? "none"), week of \(week.startDay)")
                    if task.dateRepeatShows == .weekOf, week.startDay >= thisWeek {
                        fail(week.startDay >= s.weekStartDay(containing: date.date(in: s.calendar)),
                             "“\(task.title)” hides until the week of its date (\(date)), but it's in \(card.name) in the week of \(week.startDay)")
                    }
                }
            }
        }

        // 32. Duplicates (CLAUDE.md, Duplicates: "never two with different dates or different
        //     times (bug 1, the switcher study of 2026-12-12)"): every task marked Duplicate has
        //     one of its name in its card with no date apart from its and no time apart from its.
        for week in shown {
            for card in week.categories {
                let marked = card.duplicateTaskIDs
                for task in card.tasks where marked.contains(task.id) {
                    let alike = card.tasks.contains { other in
                        other.id != task.id && DuplicateNames.key(other.title) == DuplicateNames.key(task.title)
                            && (other.expiresOn == nil || task.expiresOn == nil || other.expiresOn == task.expiresOn)
                            && (other.timeOfDay == nil || task.timeOfDay == nil || other.timeOfDay == task.timeOfDay)
                    }
                    fail(alike, "“\(task.title)” in \(card.name), week of \(week.startDay), is marked Duplicate, but every other “\(task.title)” there has another date or time")
                }
            }
        }

        // 33. Date Reminders (CLAUDE.md, Date Reminders, "one per category name, title and date
        //     … checked off there means none"; a skipped date moves on): no reminder for a date
        //     a task's line skips, nor for a skipped date that can still come back.
        var skippedByTitle: [String: Set<String>] = [:]
        for week in s.weeks {
            for card in week.categories { for task in card.tasks { for d in task.skipsDates ?? [] { skippedByTitle[task.title, default: []].insert(d.description) } } }
            for skipped in week.skippedDates ?? [] where skipped.movedFrom != nil && s.canBringBack(skipped) {
                skippedByTitle[skipped.title, default: []].insert(skipped.date.description)
            }
        }
        for reminder in s.expiryReminders {
            guard let date = reminder.id.split(separator: "|").last.map(String.init) else { continue }
            for (title, dates) in skippedByTitle where dates.contains(date)
                && (reminder.title.hasPrefix("\(title) is ") || reminder.title.hasPrefix("\(title) ends ")) {
                fail(false, "a Date Reminder “\(reminder.title)” comes for \(date), a skipped date")
            }
        }
    }
}
