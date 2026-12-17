//
//  LogicTest13Harness.swift
//  TasquelTests
//
//  The /logic-test of 2026-12-07 (1.3 on `release-1.3`, uncommitted work included): 1.3's
//  controls as the UI calls them (Move to…, Uncheck All, a task's time and alert, Mark Done
//  and Snooze from a notification, a tapped alert, Search and its tap, a card closed folding
//  its lists, Add Cancel Link's ✕, the rating ask) and the invariants 1.3 adds, on top of the
//  2026-11-29 harness (`LogicPhone`, LogicTestHarness.swift). `checkAll` runs both sets.
//

import Testing
import Foundation
@testable import Tasquel

// MARK: - 1.3's controls, as the UI calls them

extension LogicPhone {
    /// The task's checkbox (`toggleTask`): checks a list's items too, or unchecks it.
    func tick(_ prefix: String, in name: String) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        store.toggleTask(categoryID: cardID(name), taskID: t.id)
    }

    /// An item's (or sub-task's) checkbox (`toggleSubtask`).
    func tickItem(_ item: String, of prefix: String, in name: String) {
        guard let t = find(prefix, in: name), let s = t.subtasks.first(where: { $0.title == item }) else {
            Issue.record("no item “\(item)” in “\(prefix)” in \(name)"); return
        }
        store.toggleSubtask(categoryID: cardID(name), taskID: t.id, subtaskID: s.id)
    }

    /// An item added in the list's Add Item row (`addSubtask`).
    func addItem(_ title: String, to prefix: String, in name: String) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        _ = store.addSubtask(categoryID: cardID(name), taskID: t.id, title: title)
    }

    /// The items as the card shows them, with Sort Checked Items as set (`SubTask.shown`).
    func shownItems(_ prefix: String, in name: String) -> [String] {
        guard let t = find(prefix, in: name) else { return [] }
        return SubTask.shown(t.subtasks, checkedLast: store.sortsCheckedItems).map(\.title)
    }

    /// The task's swipe right ▸ Move, or its options' Move to…: into another card of this week
    /// (`moveTask(categoryID:taskID:toCategoryID:)`), with a delete's Undo.
    func moveTo(_ prefix: String, from name: String, to other: String) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        store.moveTask(categoryID: cardID(name), taskID: t.id, toCategoryID: cardID(other))
    }

    /// A list's swipe right ▸ Uncheck All (`uncheckAll`), with a delete's Undo.
    func uncheckAll(_ prefix: String, in name: String) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        store.uncheckAll(categoryID: cardID(name), taskID: t.id)
    }

    /// The options' Time page: a time (minutes after midnight) and an alert that many minutes
    /// before it (0 at the time; nil no alert), or nil for no time (`setTaskTime`).
    func setTime(_ prefix: String, in name: String, _ time: Int?, alert: Int? = 0) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        store.setTaskTime(categoryID: cardID(name), taskID: t.id, time: time, alertMinutesBefore: alert)
    }

    /// Undo, in the "Deleted … · Undo" message (also Moved and Unchecked).
    func undo() { store.undoLastDelete() }

    /// A swipe left ▸ trash (`deleteTask`), with Undo.
    func delete(_ prefix: String, in name: String) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        store.deleteTask(categoryID: cardID(name), taskID: t.id)
    }

    /// The pending time alerts, as TasquelApp hands them to iOS (`store.timeAlerts`).
    var alerts: [TimeAlert] { store.timeAlerts }

    /// The alerts for a task named `title` (as the notification's title says).
    func alerts(for title: String) -> [TimeAlert] { store.timeAlerts.filter { $0.title == title } }

    /// The clock moves to the alert's moment (it arrives, with the app in the background: no
    /// new-day step runs, as iOS shows it without opening the app). Forward only.
    func waitFor(_ alert: TimeAlert) {
        precondition(alert.moment >= clock.now, "time only goes forward")
        clock.now = alert.moment
    }

    /// The notification's Mark Done, with Tasquel maybe in the background
    /// (`TaskNotifications.onMarkDone` → `completeFromAlert`). Returns whether it checked one off.
    @discardableResult
    func markDone(_ alert: TimeAlert) -> Bool {
        store.completeFromAlert(line: alert.line, day: alert.from)
    }

    /// The notification's Remind Me in 1 Hour (`hour`) or Remind Me Tomorrow
    /// (`TaskNotifications.onSnooze` → `store.snoozeAlert`, with the notification's day and
    /// moment).
    func snooze(_ alert: TimeAlert, hour: Bool) {
        store.snoozeAlert(line: alert.line, from: alert.from, hour: hour, alertMoment: alert.moment)
    }

    /// A tap on the notification: the app opens (as `comeBack`, if it was away), and the screen
    /// goes to the alert's day's week and the task there (`showAlertTask`: `navigateToDate`,
    /// `shownTask(ofLine:)`). Returns the task it lit, if it found one.
    @discardableResult
    func tapAlert(_ alert: TimeAlert, wasAway: Bool = true) -> ChecklistTask? {
        if wasAway { comeBack() }
        let start = store.weekStartDay(containing: alert.from.date(in: store.calendar))
        if store.selectedWeek?.startDay != start { store.navigateToDate(start.adding(days: 3).date(in: store.calendar)) }
        guard let found = store.shownTask(ofLine: alert.line) else { return nil }
        return store.selectedWeek?.categories.first { $0.id == found.categoryID }?.tasks.first { $0.id == found.taskID }
    }

    /// The drop-down's search field (`store.search`).
    func search(_ words: String) -> [SearchResult] { store.search(words) }

    /// A search result tapped (`showInCard`, or `showTask` for another week): the screen goes
    /// to its week, and a folded list opens (`unfoldIfList`).
    func open(_ result: SearchResult) {
        if let start = result.item.weekStart, start != store.selectedWeek?.startDay {
            store.navigateToDate(start.adding(days: 3).date(in: store.calendar))
        }
        guard let week = store.selectedWeek,
              let card = week.categories.first(where: { $0.name.caseInsensitiveCompare(result.item.categoryName) == .orderedSame }),
              let task = card.tasks.first(where: { $0.id == result.item.id }) else { return }
        if task.taskType == .list, task.isListFolded {
            store.setListFolded(categoryID: card.id, taskID: task.id, folded: false)
        }
    }

    /// A card closed by its arrow, Close All or a pull: its lists fold
    /// (`foldListsAfterClosing` → `store.foldLists`).
    func closeCard(_ name: String) { store.foldLists(categoryID: cardID(name)) }

    /// A list's chevron (`setListFolded`).
    func fold(_ prefix: String, in name: String, _ folded: Bool) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        store.setListFolded(categoryID: cardID(name), taskID: t.id, folded: folded)
    }

    /// Add Cancel Link's ✕ (`skipCancelLink`).
    func skipCancelLink(_ prefix: String, in name: String) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        store.skipCancelLink(categoryID: cardID(name), taskID: t.id)
    }

    /// The holiday look and character the header shows for the week on screen, in the US
    /// (`HolidayMark.of`, `CameoKind.of` with ContentView's today).
    func holidayLook(region: String = "US") -> (mark: HolidayMark?, cameo: CameoKind?) {
        let start = week.startDay
        return (HolidayMark.of(start, firstWeekday: store.firstWeekday, calendar: store.calendar, region: region, today: today),
                CameoKind.of(start, firstWeekday: store.firstWeekday, calendar: store.calendar, region: region, today: today))
    }

    /// Settings ▸ App Icon (`AppIconChoice.save`), and the icon iOS is asked for with the
    /// theme in use (`iconName(for:)`: nil is the app's own).
    func pickIcon(_ choice: AppIconChoice) { choice.save(in: defaults) }
    var iconAskedFor: String? { AppIconChoice.stored(in: defaults).iconName(for: store.appearanceMode) }
}

// MARK: - The invariants 1.3 adds

extension LogicPhone {
    /// Every invariant: the 1.2 test's (`check`) and 1.3's (`check13`).
    func checkAll(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        check(step, sourceLocation: sourceLocation)
        check13(step, sourceLocation: sourceLocation)
        check13Late(step, sourceLocation: sourceLocation)
    }

    /// 1.3's invariants (12–17), from CLAUDE.md's 1.3 lines. Name the step as for `check`.
    func check13(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        let s = store
        let today = s.currentDay
        let now = clock.now
        let currentStart = s.weekStartDay(containing: now)
        let lines = TaskLines(s.weeks)
        func fail(_ ok: Bool, _ message: @autoclosure () -> String) {
            #expect(ok, "\(step): \(message())", sourceLocation: sourceLocation)
        }
        // A later saved week as it will be once it's on screen (`weekAsItWillBe`), as the alerts
        // read it: an edit to this week reaches its untouched copies when the week is next
        // synced (on navigating, a new day, a launch), and until then the saved one lags (the
        // logic test of 2026-12-13: Felix's Piano moved to Wednesday from this week).
        var willBe: [DayKey: Week] = [:]
        func savedWeek(holding day: DayKey) -> Week? {
            let start = s.weekStartDay(containing: day.date(in: s.calendar))
            guard s.weeks.contains(where: { $0.startDay == start }) else { return nil }
            return s.weekAsItWillBe(startingOn: start, &willBe, lines: lines)
        }
        func isDone(_ t: ChecklistTask) -> Bool { t.isCompleted || (t.taskType == .goal && t.goalIsComplete) }

        // 12. Time alerts (`timeAlerts`; "Time alerts (1.3 step 5) … notify on the days
        //     `ChecklistTask.alertsOn` gives: its day, or its date; with neither, every day until
        //     it's done; none once done or past its last day … the next seven days', soonest
        //     first, at most `TimeAlert.limit`"; "Snoozed … only while that week's copy still has
        //     its alert and isn't done").
        let alerts = s.timeAlerts
        fail(Set(alerts.map(\.id)).count == alerts.count, "a time alert is listed twice")
        fail(alerts.count <= TimeAlert.limit, "\(alerts.count) time alerts, over the limit of \(TimeAlert.limit)")
        fail(zip(alerts, alerts.dropFirst()).allSatisfy { $0.moment <= $1.moment }, "time alerts aren't soonest first")
        for alert in alerts {
            let isSnooze = alert.id.hasPrefix("snooze|"), isCustom = alert.id.hasPrefix("custom|")
            let isOwn = !isSnooze && !isCustom
            let what = "the \(isSnooze ? "snoozed " : isCustom ? "custom " : "")alert for “\(alert.title)” on \(alert.day)"
            fail(alert.moment > now, "\(what) is at \(alert.moment), already gone by")
            if isOwn {
                // It comes in the week ahead; a day or a week before its day it may be for a
                // day up to a week later (1.3, 2026-12-08: "timeAlerts looks at days up to two
                // weeks ahead for alerts that come in the week ahead").
                let horizon = s.calendar.startOfDay(for: today.adding(days: 7).date(in: s.calendar))
                fail(alert.moment < horizon, "\(what) comes at \(alert.moment), not in the coming seven days")
                fail(alert.day >= today && alert.day <= today.adding(days: 13), "\(what) is for a day past the two weeks it looks at")
            }
            // A snoozed one is judged by the week of the alert it came from (`TimeAlert.from`).
            guard let week = savedWeek(holding: alert.from) else { continue }  // a week built ahead: as it will be
            let copies = week.categories.flatMap(\.tasks).filter { lines.first(of: $0.id) == alert.line }
            fail(copies.count <= 1, "\(what): \(copies.count) copies of the task in the week of \(week.startDay)")
            guard let task = copies.first else {
                // A saved week without the task: only one that will gain it by sync (a later week).
                fail(week.startDay > currentStart, "\(what): the task isn't in that week (\(week.startDay))")
                continue
            }
            fail(!isDone(task) || week.startDay > currentStart, "\(what), though it's done in that week")
            fail(task.takesTime, "\(what), though a goal takes no time (a days task aside)")
            if isCustom {
                // Custom… (`alertAt`): "one notification then", at its own day and minute.
                fail(task.timeOfDay != nil && task.alertAt != nil, "\(what), though the task there has no custom alert")
                if let custom = task.alertAt {
                    fail(alert.day == custom.day, "\(what), but the task's custom alert is on \(custom.day)")
                    let at = s.calendar.date(bySettingHour: custom.minute / 60, minute: custom.minute % 60, second: 0, of: custom.day.date(in: s.calendar))
                    fail(alert.moment == at, "\(what) is at \(alert.moment), not the custom \(custom.day) \(custom.minute / 60):\(String(format: "%02d", custom.minute % 60))")
                }
            } else {
                // A snooze of a Custom… alert (`alertAt`) has no minutes before: it's the task's too.
                // A days task's daily alert comes back once its Custom… has gone by (decision 6,
                // 2026-12-16), at its time, on a day after the Custom… one.
                let daysAfterCustom = task.isDaysTask && task.alertAt.map { $0.day < alert.day } == true
                fail(task.timeOfDay != nil && (task.alertMinutesBefore != nil || daysAfterCustom
                                               || (alert.id.hasPrefix("snooze|") && task.alertAt != nil)),
                     "\(what), though the task there has no time or alert")
            }
            // A snooze past a task's date comes while it's unfinished, unless it repeats (JB, 2026-12-13);
            // so does a Custom… alert set past it (JB's pick 5b, 2026-12-14).
            if let last = task.expiresOn, !((alert.id.hasPrefix("snooze|") || isCustom) && task.mode != .repeating) {
                fail(alert.day <= last, "\(what), past its last day \(last)")
            }
            // Mark Done only on a checkbox's (fix 8: a goal isn't done by a tap, nor a list).
            fail(!alert.canMarkDone || task.taskType == .checkbox, "\(what) offers Mark Done, though it's a \(task.taskType)")
            // A Day goal only on its planned days, until that day's amount is in (fix 9).
            if task.isDayGoal, isOwn {
                let weekday = s.calendar.component(.weekday, from: alert.day.date(in: s.calendar))
                fail(task.goalPlans(weekday: weekday), "\(what), a day off its plan \(task.goalWeekdays ?? [])")
                fail(task.isLimitGoal || !task.goalIsMet(onWeekday: weekday) || week.startDay > currentStart,
                     "\(what), though that day's amount is in")
            }
            if isOwn {
                if let own = task.day(inWeekStarting: week.startDay, firstWeekday: s.firstWeekday) {
                    fail(alert.day == own, "\(what), but its day that week is \(own)")
                }
                // A day or a week before by the calendar, at the same clock time (1 Day Before,
                // 1 Week Before: `TaskTime.dayBefore`, `weekBefore`); else minutes before.
                if let time = task.timeOfDay, let before = task.alertMinutesBefore,
                   let at = s.calendar.date(bySettingHour: time / 60, minute: time % 60, second: 0, of: alert.day.date(in: s.calendar)),
                   let earlier = s.calendar.date(byAdding: .day, value: -(before / 1440), to: at) {
                    fail(alert.moment == s.calendar.date(byAdding: .minute, value: -(before % 1440), to: earlier),
                         "\(what) is at \(alert.moment), not \(before) min before \(time / 60):\(String(format: "%02d", time % 60))")
                }
                fail(alert.title == task.title, "\(what) says “\(alert.title)”, the task is “\(task.title)”")
            }
        }
        // 12b. Every alert due later today is listed (unless the limit's full of sooner ones):
        //      each unfinished task in this week with a time and an alert that alerts today.
        if let current = s.weeks.first(where: { $0.startDay == currentStart }), s.alertsAtTaskTimes {
            let listed = Set(alerts.filter { !$0.id.hasPrefix("snooze|") && !$0.id.hasPrefix("custom|") }.map(\.id))
            for card in current.categories {
                for task in card.tasks where task.timeOfDay != nil && task.alertMinutesBefore != nil && !isDone(task) {
                    if let last = task.expiresOn, last < today { continue }
                    // A goal takes no time, a days task aside (JB, 2026-12-15, `takesTime`).
                    if !task.takesTime { continue }
                    let own = task.day(inWeekStarting: currentStart, firstWeekday: s.firstWeekday)
                    let date = task.expiresWithWeek ? nil : task.expiresOn
                    guard own.map({ $0 == today }) ?? date.map({ $0 == today }) ?? true else { continue }
                    // Its reminders switched off: nothing comes (the Reminder switch, 2026-12-13).
                    if task.remindersOff == true { continue }
                    // A Day goal alerts only on its planned days, until that day's amount is in
                    // (the 1.3 logic test's fix 9).
                    if task.isDayGoal {
                        let weekday = s.calendar.component(.weekday, from: today.date(in: s.calendar))
                        if !task.goalPlans(weekday: weekday) || !task.goalCounts(weekday: weekday)
                            || (!task.isLimitGoal && task.goalIsMet(onWeekday: weekday)) { continue }
                    }
                    let time = task.timeOfDay!, before = task.alertMinutesBefore!
                    if before >= 1440 { continue }  // a day or a week before: it came on an earlier day
                    guard let at = s.calendar.date(bySettingHour: time / 60, minute: time % 60, second: 0, of: today.date(in: s.calendar)),
                          let moment = s.calendar.date(byAdding: .minute, value: -before, to: at), moment > now else { continue }
                    let full = alerts.count == TimeAlert.limit && (alerts.last?.moment ?? .distantFuture) < moment
                    fail(full || listed.contains("\(lines.first(of: task.id))|\(today)"),
                         "“\(task.title)” in \(card.name) has its time today, \(time / 60):\(String(format: "%02d", time % 60)), but no alert")
                }
            }
        }

        // 13. Search (`search`; "each line once at this week's copy, else the nearest later,
        //     else the latest earlier week … This week's unfinished ones first, then this
        //     week's done, later weeks', earlier weeks'"): searching a task of this week by its
        //     name finds it, once, at this week's copy; every result is a task of the week it
        //     names, holding the words.
        if let current = s.weeks.first(where: { $0.startDay == currentStart }) {
            var asked = Set<String>()
            for card in current.categories {
                for task in card.tasks.prefix(12) {
                    let words = task.title.trimmingCharacters(in: .whitespaces)
                    guard !words.isEmpty, asked.insert(words.lowercased()).inserted else { continue }
                    let results = s.search(words)
                    let resultLines = results.map { lines.first(of: $0.id) }
                    fail(Set(resultLines).count == resultLines.count, "searching “\(words)” lists one task twice")
                    let mine = results.filter { lines.first(of: $0.id) == lines.first(of: task.id) }
                    fail(mine.count == 1 && mine.first?.id == task.id && mine.first?.item.weekStart == currentStart,
                         "searching “\(words)” doesn't find this week's “\(task.title)” in \(card.name) (found \(mine.map { "\($0.item.weekStart.map(\.description) ?? "?")" }))")
                    if let hit = mine.first { fail(hit.item.categoryName == card.name, "searching “\(words)” names \(hit.item.categoryName), not \(card.name)") }
                    // Order: this week's unfinished, this week's done, then other weeks.
                    let ranks = results.map { r -> Int in
                        r.item.weekStart == currentStart ? (r.item.task.isCompleted || (r.item.task.taskType == .goal && r.item.task.goalWasMet) ? 1 : 0) : 2
                    }
                    fail(zip(ranks, ranks.dropFirst()).allSatisfy { $0 <= $1 }, "searching “\(words)”: results out of order \(ranks)")
                    for r in results {
                        let week = s.weeks.first { $0.startDay == r.item.weekStart }
                        let there = week?.categories.flatMap(\.tasks).first { $0.id == r.id }
                        fail(there != nil, "searching “\(words)” finds “\(r.item.task.title)”, not in the week of \(r.item.weekStart.map(\.description) ?? "?")")
                        fail(r.item.task.title.localizedStandardContains(words) || (r.matchedItem?.localizedStandardContains(words) ?? false),
                             "searching “\(words)” finds “\(r.item.task.title)”, which doesn't hold the words")
                    }
                }
            }
        }

        // 14. Checked items (Sort Checked Items: "the latest check first among the checked …
        //     cleared on uncheck and Uncheck All"): an unchecked item has no check number, and
        //     the card shows unchecked items first in their saved order, then the checked, the
        //     latest check first.
        for week in s.weeks {
            for card in week.categories {
                for task in card.tasks where !task.subtasks.isEmpty {
                    let at = "“\(task.title)” in \(card.name), week of \(week.startDay)"
                    for item in task.subtasks where !item.isCompleted {
                        fail(item.checkNumber == nil, "\(at): unchecked “\(item.title)” keeps check number \(item.checkNumber!)")
                    }
                    let shown = SubTask.shown(task.subtasks, checkedLast: true)
                    let unchecked = task.subtasks.filter { !$0.isCompleted }.map(\.id)
                    fail(Array(shown.prefix(unchecked.count).map(\.id)) == unchecked, "\(at): unchecked items aren't first, in their order")
                    let numbers = shown.dropFirst(unchecked.count).compactMap(\.checkNumber)
                    fail(zip(numbers, numbers.dropFirst()).allSatisfy { $0 >= $1 }, "\(at): checked items aren't latest first (\(numbers))")
                }
            }
        }

        // 15. Add Cancel Link's ✕ ("sets `skipsCancelLink` on the task's line from that week on
        //     … copies take it"): once a week's copy has it, every later copy has it.
        var skippedFrom: [UUID: DayKey] = [:]
        for week in s.weeks {
            for task in week.categories.flatMap(\.tasks) where task.skipsCancelLink {
                let line = lines.first(of: task.id)
                skippedFrom[line] = min(skippedFrom[line] ?? week.startDay, week.startDay)
            }
        }
        for week in s.weeks {
            for card in week.categories {
                for task in card.tasks where !task.skipsCancelLink {
                    if let from = skippedFrom[lines.first(of: task.id)], week.startDay > from {
                        fail(false, "“\(task.title)” in \(card.name), week of \(week.startDay), offers a cancel link again (✕ in the week of \(from))")
                    }
                }
            }
        }

        // 16. The rating ask ("the week after a week of 8+ tasks at least 75% done, from its
        //     second day, 7+ days with changes, 2+ past weeks with something done, once a
        //     version"): when the store says ask, those all hold.
        let version = AppInfo.version()
        if s.shouldAskForRating(version: version, isFirstLaunchOfVersion: false) {
            let last = s.weeks.first { $0.startDay == currentStart.adding(days: -7) }
            let tasks = last?.categories.flatMap(\.tasks) ?? []
            let done = tasks.filter { $0.isCompleted || ($0.taskType == .goal && $0.goalWasMet) }.count
            fail(today != currentStart, "the rating ask would come on the week's first day")
            fail(tasks.count >= 8 && done * 4 >= tasks.count * 3, "the rating ask would come after a week of \(done) of \(tasks.count) done")
            fail(s.ratingActiveDays >= 7, "the rating ask would come after \(s.ratingActiveDays) days with changes")
            let withDone = s.weeks.filter { $0.startDay < currentStart && $0.categories.contains { $0.tasks.contains { $0.isCompleted || ($0.taskType == .goal && $0.goalWasMet) } } }
            fail(withDone.count >= 2, "the rating ask would come with \(withDone.count) past weeks with something done")
            fail(!askedVersions.contains(version), "the rating ask would come again in \(version)")
        }

        // 17. Pinned tasks after a move: covered by 3 (at most two a card). One copy a week of a
        //     moved task: covered by 2.
    }

    /// The relaunch check (`checkSurvivesRelaunch`) and 1.3's settings and lists: time alerts,
    /// snoozes, reminder settings, Sort Checked Items, the icon picked, and search.
    func checkAllSurvivesRelaunch(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        checkSurvivesRelaunch(step, sourceLocation: sourceLocation)
        let again = Self.makeStore(directory: directory, defaults: defaults, clock: clock)
        #expect(again.timeAlerts == store.timeAlerts, "\(step): time alerts differ after relaunch", sourceLocation: sourceLocation)
        #expect(again.snoozedAlerts == store.snoozedAlerts, "\(step): snoozes differ after relaunch", sourceLocation: sourceLocation)
        #expect(again.expiryReminderDaysBefore == store.expiryReminderDaysBefore && again.expiryReminderTime == store.expiryReminderTime
                && again.remindsBeforeExpiry == store.remindsBeforeExpiry && again.alertsAtTaskTimes == store.alertsAtTaskTimes,
                "\(step): Settings ▸ Reminders differ after relaunch", sourceLocation: sourceLocation)
        #expect(again.sortsCheckedItems == store.sortsCheckedItems, "\(step): Sort Checked Items differs after relaunch", sourceLocation: sourceLocation)
        let words = Set(store.weeks.flatMap { $0.categories.flatMap { $0.tasks.map { $0.title.split(separator: " ").first.map(String.init) ?? "" } } })
            .filter { $0.count >= 3 }.sorted().prefix(10)
        for word in words {
            #expect(again.search(word) == store.search(word), "\(step): searching “\(word)” differs after relaunch", sourceLocation: sourceLocation)
        }
    }
}

// MARK: - The Diaz check: what's typed is kept

extension LogicPhone {
    /// Words the spec lets a reader drop when it takes a part into a field: "on Friday",
    /// "by", "due", "until", "before" a date, "at" a time, "every"/"each" a repeat, "remind me
    /// to" (Smart Add naming rules, Dates in Smart Add, `TaskTextHints`).
    static let dropped: Set<String> = ["on", "at", "by", "due", "until", "till", "before", "every", "each", "remind", "me", "to",
                                       "the", "of", "this", "next", "in", "a", "an", "per", "for"]
    static let weekdayWords: Set<String> = ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday",
                                            "mon", "tue", "tues", "wed", "thu", "thur", "thurs", "fri", "sat", "sun",
                                            "mondays", "tuesdays", "wednesdays", "thursdays", "fridays", "saturdays", "sundays",
                                            "today", "tonight", "tomorrow", "tmrw", "weekend", "wknd"]
    static let monthWords: Set<String> = ["january", "february", "march", "april", "may", "june", "july", "august", "september",
                                          "october", "november", "december", "jan", "feb", "mar", "apr", "jun", "jul", "aug",
                                          "sep", "sept", "oct", "nov", "dec", "week", "weeks", "month", "months", "year", "years", "days", "day",
                                          // every N (2026-12-10): "every four weeks", "quarterly"
                                          "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
                                          "quarter", "quarterly", "fortnight"]
    static let countWords = ["one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7]
    static let repeatWords: Set<String> = ["daily", "weekly", "monthly", "yearly", "annually", "biweekly", "fortnightly", "other", "every", "each",
                                           // "everyday", read as "every day" (2026-12-12)
                                           "everyday", "quarterly"]

    /// After a typed line is added: every word of it is in the task's name or items, or in a
    /// field the task shows (a day or date, a time, a goal's amount and unit, a repeat, a link),
    /// or is one the spec drops. A word changed into another counts as lost.
    func checkKept(typed: String, _ placed: (id: UUID, weekStart: DayKey)?, _ step: String,
                   sourceLocation: SourceLocation = #_sourceLocation) {
        guard let placed, let week = (store.weeks.first { $0.startDay == placed.weekStart } ?? (store.selectedWeek?.startDay == placed.weekStart ? store.selectedWeek : nil)),
              let task = week.categories.flatMap(\.tasks).first(where: { $0.id == placed.id }) else {
            Issue.record("\(step): “\(typed)” added nothing", sourceLocation: sourceLocation); return
        }
        func words(_ s: String) -> [String] {
            s.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
        }
        let kept = Set(words(task.title) + task.subtasks.flatMap { words($0.title) } + (task.goalUnit.map(words) ?? [])
                       + (task.offeredDate.map { words($0.typedTitle) } ?? []))
        var lost: [String] = []
        let typedWords = words(TaskLink.split(typed)?.words ?? typed)
        for word in typedWords where !kept.contains(word) && !Self.dropped.contains(word) {
            let hasDay = task.dayOfWeek != nil || task.expiresOn != nil || task.offeredDate != nil
            if hasDay, Self.weekdayWords.contains(word) || Self.monthWords.contains(word) { continue }
            // "first / second / third / fourth / last Saturday of every month" (1.3: Every Month on
            // its weekday; "the last week of the month").
            if hasDay, ["first", "second", "third", "fourth", "last"].contains(word) { continue }
            // "2 weeks from friday", "3 days after monday" (the logic test of 2026-12-13, fix 8):
            // the whole phrase is the date.
            if task.expiresOn != nil, ["from", "after", "days", "day", "weeks", "week", "wks", "wk"].contains(word),
               typed.lowercased().range(of: #"\b(days?|weeks?|wks?)\s+(from|after)\b"#, options: .regularExpression) != nil { continue }
            if hasDay, word.allSatisfy(\.isNumber) || word.hasSuffix("st") || word.hasSuffix("nd") || word.hasSuffix("rd") || word.hasSuffix("th") { continue }
            if task.timeOfDay != nil, word == "am" || word == "pm" || word == "noon" || word.range(of: #"^\d{1,4}(am|pm|a|p)?$"#, options: .regularExpression) != nil { continue }
            if task.taskType == .goal, word.allSatisfy({ $0.isNumber }) || word.range(of: #"^\d+[a-z]+$"#, options: .regularExpression) != nil { continue }
            // A time goal's unit is its kind, not `goalUnit` ("meditate 10 min daily": 10 minutes).
            if task.taskType == .goal, task.goalKind == .time,
               ["min", "mins", "minute", "minutes", "hr", "hrs", "hour", "hours", "h", "m"].contains(word) { continue }
            if task.mode == .repeating || task.dateRepeat != nil || task.taskType == .goal, Self.repeatWords.contains(word) { continue }
            // A Day goal's planned days ("weekdays", "weekends"; CLAUDE.md: Smart Add's day lists).
            if task.isDayGoal, ["weekdays", "weekday", "weekends", "weekend", "daily",
                                "weeknights", "weeknight", "weeknightly"].contains(word) { continue }
            // "week night(s)", "week day(s)" (`TaskTextHints.weekdayWords`, 2026-12-16) and "a day",
            // "per day" (a Day goal's period): the 2026-12-16 logic test counted these as lost.
            if task.isDayGoal, ["night", "nights", "day", "days"].contains(word),
               typed.lowercased().range(of: #"\b(week\s+(nights?|days?)|(a|per|each|every)\s+day)\b"#, options: .regularExpression) != nil { continue }
            // "every day" / "each day": a Day goal's days ("Every day", `daysTaskWords`; Priya's
            // "foam roll every day", 2026-12-12).
            if task.isDayGoal, word == "day",
               typed.lowercased().range(of: #"\b(every|each)\s+day\b"#, options: .regularExpression) != nil { continue }
            // …and its named days ("gym mon wed fri", "tues and thurs"): a day name that's one of
            // `goalWeekdays`, and "and" or "&" between two of them (the 2026-12-10 logic test
            // counted these as lost).
            let planned = Set(task.goalWeekdays ?? [])
            let numbers = ["sun": 1, "mon": 2, "tue": 3, "wed": 4, "thu": 5, "fri": 6, "sat": 7]
            if Self.weekdayWords.contains(word), let n = numbers[String(word.prefix(3))], planned.contains(n) { continue }
            // A list's parts, split at "and" or "then" (`clauses`): Marco's "payroll 1st and 15th"
            // (the logic test of 2026-12-12).
            if word == "and" || word == "then", task.taskType == .list, !task.subtasks.isEmpty { continue }
            // Two a month, "the 2nd and 4th Monday" (2026-12-11): "and" between its places.
            if word == "and", task.dateRepeat == .monthlyWeekday, (task.dateRepeatWeek ?? 0) >= 10 { continue }
            if word == "and", planned.count >= 2,
               typed.lowercased().range(of: #"\b(sun|mon|tue|wed|thu|fri|sat)[a-z]*\s+and\s+(sun|mon|tue|wed|thu|fri|sat)"#, options: .regularExpression) != nil { continue }
            // "every week" on a repeat, "every 3 weeks" (the logic test of 2026-12-13 counted
            // "week" as lost: `repeatWords` had no "week").
            if task.mode == .repeating || task.dateRepeat != nil, ["week", "weeks", "wk", "wks"].contains(word),
               typed.lowercased().range(of: #"\b(every|each|a|per|other)\s+(\w+\s+)?(week|weeks|wk|wks)\b"#, options: .regularExpression) != nil { continue }
            // "3 days a week": a Day goal's Days (`goalDays`; the same run counted it as lost).
            if task.isDayGoal, ["days", "day", "times", "a", "per", "week", "wk"].contains(word) || word == task.goalDays.map(String.init)
                || Self.countWords[word] == task.goalDays,
               typed.lowercased().range(of: #"\b(\d|one|two|three|four|five|six|seven)\s+(days?|times)\s+(a|per|each)\s+(week|wk)\b"#, options: .regularExpression) != nil { continue }
            // "this week" after a goal's amount ("'this week' after an amount leaves the name too").
            if task.taskType == .goal, ["this", "week", "wk"].contains(word),
               typed.lowercased().range(of: #"\d[^,]*,?\s+this\s+(week|wk)\b"#, options: .regularExpression) != nil { continue }
            lost.append(word)
        }
        let fields = [task.dayOfWeek.map { "day \($0)" }, task.expiresOn.map { "date \($0)" }, task.offeredDate.map { "offered \($0.day)" },
                      task.timeOfDay.map { "time \($0 / 60):\(String(format: "%02d", $0 % 60))" },
                      task.goalTarget.map { "goal \($0) \(task.goalUnit ?? "")" }, task.link.map { "link \($0.host() ?? "")" }]
            .compactMap { $0 }.joined(separator: ", ")
        #expect(lost.isEmpty, "\(step): “\(typed)” became “\(task.title)” (\(task.taskType), \(task.mode)\(fields.isEmpty ? "" : ", " + fields)); \(lost.map { "“\($0)”" }.joined(separator: ", ")) in no field and not in the name",
                sourceLocation: sourceLocation)
    }
}
