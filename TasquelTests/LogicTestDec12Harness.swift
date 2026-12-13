//
//  LogicTestDec12Harness.swift
//  TasquelTests
//
//  The /logic-test of 2026-12-12: 1.3's rules since the Dec 10 test (two a month, every N
//  days or months, a task's order week to week, Skip's countdown, days tasks and a daily goal's
//  time, the Weeks calendar's rings and chips) as the UI calls them, and the invariants they
//  add (24–27), on top of LogicTestHarness.swift (Nov 29), LogicTest13Harness.swift (Dec 7)
//  and LogicTest13LateHarness.swift (Dec 10). `checkEvery` runs all four sets.
//
//  Skip's countdown runs on real seconds; the phone sets it to an hour (`makeStore`), so it
//  never ends by itself: its end is `countdownEnds()`. Leaving the app (`comeBack`, `pass`,
//  `fly`, `relaunch`) skips what's counting down first, as the app does going to the background.
//

import Testing
import Foundation
@testable import Tasquel

// MARK: - The controls, as the UI calls them

extension LogicPhone {
    /// A Repeating task's swipe ▸ Skip (2026-12-12): the task stays, faded and taking no taps,
    /// while "Skipping this week · 5" counts down under it with Undo and Confirm
    /// (`beginSkip`). With `voiceOver` there's no count: it waits for Undo or Confirm.
    /// Only in a week that isn't past, on a task that isn't a next one shown ahead.
    func startSkip(_ prefix: String, in name: String, voiceOver: Bool = false) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        // A Repeating task's swipe skips its week, one whose date repeats its date (the switcher
        // study of 2026-12-12, pick (a)).
        guard ChecklistStore.canSkip(t) else { Issue.record("“\(t.title)” has no Skip on its swipe"); return }
        store.beginSkip(categoryID: cardID(name), taskID: t.id, countsDown: !voiceOver)
    }

    /// The countdown's Undo, under the task: it stays, nothing changed (`cancelSkip`).
    func undoSkip(_ prefix: String, in name: String) {
        guard let t = find(prefix, in: name), store.pendingSkips.contains(where: { $0.taskID == t.id }) else {
            Issue.record("no Skip counting down under “\(prefix)” in \(name)"); return
        }
        store.cancelSkip(t.id)
    }

    /// The countdown's Confirm: the task bounces away (`beginSkipVanish`), then it's skipped
    /// (`confirmSkip`), as `SkipCountdownRow` does.
    func confirmSkip(_ prefix: String, in name: String) {
        guard let t = find(prefix, in: name), store.pendingSkips.contains(where: { $0.taskID == t.id }) else {
            Issue.record("no Skip counting down under “\(prefix)” in \(name)"); return
        }
        store.beginSkipVanish(t.id, lasting: 3600)
        store.confirmSkip(t.id)
    }

    /// Five seconds go by: every Skip counting down (not one waiting for VoiceOver) runs out
    /// and its task bounces away and goes, as the row does at 0, or the store's timer with the
    /// card closed. The fake clock doesn't move: five seconds.
    func countdownEnds() {
        for skip in store.pendingSkips where skip.ends != nil {
            store.beginSkipVanish(skip.taskID, lasting: 3600)
            store.confirmSkip(skip.taskID, token: skip.token)
        }
    }

    /// Hours go by with the app open on screen (no trip to the background, so a Skip counting
    /// down or waiting for VoiceOver isn't skipped by leaving): at midnight iOS posts a
    /// significant time change and ContentView's `handleDayChange` runs. On the current week
    /// that has just gone by, it goes to today's week (`navigateToDate(today)`); on a week that
    /// isn't past, it reads it again (`navigateToDate(selectedDate)`).
    func passWhileOpen(hours: Int) {
        precondition(hours >= 0, "time only goes forward")
        let previousWeek = store.weekStartDay(containing: clock.now)
        clock.now = clock.calendar.date(byAdding: .hour, value: hours, to: clock.now)!
        guard store.persistenceError == nil, let week = store.selectedWeek else { return }
        if week.startDay == previousWeek && store.isPastWeek(week) {
            store.navigateToDate(clock.now)
        } else if !store.isPastWeek(week) {
            store.navigateToDate(store.selectedDate)
        }
    }

    /// Settings ▸ Week ▸ Start on Sunday (or Monday): `setWeekStartsOnSunday`. In the app,
    /// Settings is a sheet over the cards: a Skip counting down keeps counting.
    func setSundayWeeks(_ sunday: Bool) { store.setWeekStartsOnSunday(sunday) }

    /// A days task's dot tapped (`toggleGoalDay`): its day ticked, or unticked. Only today or a
    /// day gone by, in the current week (`weekday`: 1 Sunday … 7 Saturday).
    func tick(_ prefix: String, in name: String, weekday: Int) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        guard t.isDayGoal else { Issue.record("“\(t.title)” has no day dots"); return }
        store.toggleGoalDay(categoryID: cardID(name), taskID: t.id, weekday: weekday)
    }

    /// A task held by its handle and moved one place up (-1) or down (+1) among the tasks
    /// pinned like it (`moveTask(by:)`); the card is then the user's own order that week.
    func drag(_ prefix: String, in name: String, by offset: Int) {
        guard let t = find(prefix, in: name) else { Issue.record("no “\(prefix)” in \(name)"); return }
        store.moveTask(categoryID: cardID(name), taskID: t.id, by: offset)
    }

    /// The calendar's Weeks: the week holding `day` as its row shows it: the days ringed and
    /// the chips (`calendarDates`; the picked week's chips, by card).
    func calendarWeek(of day: DayKey) -> CalendarWeekDates {
        store.calendarDates(weekStartingOn: store.weekStartDay(containing: day.date(in: store.calendar)))
    }

    /// A chip tapped: the sheet goes down, the cards go to that week (`onPick` →
    /// `navigateToDate`), and the card opens with its dated tasks lit (screen only).
    func tapChip(_ card: String, weekOf day: DayKey) {
        let week = calendarWeek(of: day)
        guard week.cards.contains(where: { $0.name.caseInsensitiveCompare(card) == .orderedSame }) else {
            Issue.record("no chip “\(card)” under the week of \(day)"); return
        }
        view(day)
    }
}

// MARK: - The invariants of Dec 12

extension LogicPhone {
    /// Every invariant: the Nov 29 set (`check`, 1–11), Dec 7 (12–17), Dec 10 (18–23) and
    /// today's (24–27).
    func checkEvery(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        checkAll(step, sourceLocation: sourceLocation)
        checkDec12(step, sourceLocation: sourceLocation)
    }

    /// `checkAllSurvivesRelaunch`, and the Weeks calendar the same for the week on screen.
    func checkEverySurvivesRelaunch(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        checkAllSurvivesRelaunch(step, sourceLocation: sourceLocation)
        guard let viewed = store.selectedWeek else { return }
        let again = Self.makeStore(directory: directory, defaults: defaults, clock: clock)
        again.navigateToDate(store.selectedDate)
        #expect(again.calendarDates(weekStartingOn: viewed.startDay) == store.calendarDates(weekStartingOn: viewed.startDay),
                "\(step): the Weeks calendar's row for the week of \(viewed.startDay) differs after relaunch", sourceLocation: sourceLocation)
    }

    /// 24–27, from CLAUDE.md's lines of 2026-12-11 and 12-12 and the user's rules. Name the
    /// step as for `check`.
    func checkDec12(_ step: String, sourceLocation: SourceLocation = #_sourceLocation) {
        let s = store
        let today = s.currentDay
        let lines = TaskLines(s.weeks)
        func fail(_ ok: Bool, _ message: @autoclosure () -> String) {
            #expect(ok, "\(step): \(message())", sourceLocation: sourceLocation)
        }
        var shown = s.weeks
        if let viewed = s.selectedWeek, !shown.contains(where: { $0.id == viewed.id }) { shown.append(viewed) }
        let preview = s.previewWeek(for: clock.weeks(1, from: s.selectedDate))
        if !shown.contains(where: { $0.id == preview.id }) { shown.append(preview) }

        // 24. Skip's countdown (CLAUDE.md, the Skip line, 2026-12-12: "`store.beginSkip` notes a
        //     `PendingSkip` and the task stays … a week change (`navigateToDate`) or the app
        //     going to the background skips what's counting down first"): each Skip counting
        //     down is on the week on screen, its task there, in its card, Repeating; one a task.
        var seen: Set<UUID> = []
        for skip in s.pendingSkips {
            fail(seen.insert(skip.taskID).inserted, "two Skips count down under one task")
            fail(skip.weekStart == s.selectedWeek?.startDay,
                 "a Skip counts down for the week of \(skip.weekStart), but the week of \(s.selectedWeek?.startDay.description ?? "?") is on screen (a week change skips it first)")
            let task = s.selectedWeek?.categories.first { $0.id == skip.categoryID }?.tasks.first { $0.id == skip.taskID }
            fail(task != nil, "a Skip counts down under a task that isn't in its card on screen")
            if let task { fail(task.mode == .repeating, "“\(task.title)” counts down a Skip, but it's \(task.mode), not Repeating") }
        }

        // 25. A task's order never changes week to week (the user, 2026-12-11: "The order of
        //     tasks in cards should not change week to week"; "Copies a week makes itself follow
        //     the week before already (`orderLikeSource`); new tasks go first"; one the app
        //     places in another week "takes its line's place there"): in two weeks one after the
        //     other, the tasks of a card that are in both (the same line, else the same name,
        //     once each) are in the same order, unless the user reordered the card in either week
        //     (`userOrderedCategories`, a drag).
        let byStart = Dictionary(shown.map { ($0.startDay, $0) }, uniquingKeysWith: { first, _ in first })
        for later in shown {
            guard let earlier = byStart[later.startDay.adding(days: -7)] else { continue }
            let reordered = Set(((earlier.userOrderedCategories ?? []) + (later.userOrderedCategories ?? [])).map { $0.lowercased() })
            for card in later.categories where !reordered.contains(card.name.lowercased()) {
                guard let before = earlier.categories.first(where: { $0.name.caseInsensitiveCompare(card.name) == .orderedSame }) else { continue }
                let names = before.tasks.map { DuplicateNames.key($0.title) }
                let laterNames = card.tasks.map { DuplicateNames.key($0.title) }
                var ranks: [(title: String, rank: Int)] = []
                for task in card.tasks {
                    let line = lines.first(of: task.id)
                    var rank = before.tasks.firstIndex { lines.first(of: $0.id) == line || $0.id == task.carriedFrom || $0.id == task.repeatsFrom }
                    let key = DuplicateNames.key(task.title)
                    if rank == nil, names.filter({ $0 == key }).count == 1, laterNames.filter({ $0 == key }).count == 1 {
                        rank = names.firstIndex(of: key)
                    }
                    if let rank { ranks.append((task.title, rank)) }
                }
                for (a, b) in zip(ranks, ranks.dropFirst()) where a.rank > b.rank {
                    fail(false, "“\(a.title)” is above “\(b.title)” in \(card.name), week of \(later.startDay), but below it the week before")
                    break
                }
            }
        }

        // 26. No Day goal holds an amount for a day after today ("+ and a typed amount go to
        //     today"; a picked day is "a gone-by day's dot in the current week"; "A Day goal in a
        //     week that hasn't started takes no amount"; days tasks: "a tap on a day up to today in
        //     the current week checks it off"; copies: "a Day goal starts the week with none").
        for week in shown {
            for card in week.categories {
                for task in card.tasks where task.isDayGoal {
                    guard let days = task.goalDayProgress else { continue }
                    for (index, amount) in days.enumerated() where amount > 0 {
                        let weekday = index + 1  // Sunday first
                        let day = week.startDay.adding(days: (weekday - s.firstWeekday + 7) % 7)
                        fail(day <= today, "“\(task.title)” in \(card.name), week of \(week.startDay), has \(amount) logged on \(day), after today (\(today))")
                    }
                }
            }
        }

        // 27. The Weeks calendar (2026-12-10/12, "today is green … days with a task's date get a
        //     purple ring (the next ones of a date that repeats too) … Chips: … one per card with a
        //     task dated on that row's days … how many tasks are dated"): for the week on screen,
        //     its ringed days are the days its cards' tasks are dated within the week, and each
        //     chip counts its card's; a past week shows what it held; a past week never saved
        //     ("a past week never saved returns empty") none.
        //     In this week and later ones, every date of a repeat that falls in the week, not only
        //     its row's (the switcher study of 2026-12-12, bug 4: every 3 days has two or three).
        func expected(_ week: Week) -> (days: Set<DayKey>, counts: [String: Int]) {
            let end = week.startDay.adding(days: 6)
            var days: Set<DayKey> = [], counts: [String: Int] = [:]
            for card in week.categories {
                var dated = card.tasks.compactMap(\.expiresOn).filter { $0 >= week.startDay && $0 <= end }
                if !s.isPastWeek(week) {
                    var marked = Set(card.tasks.compactMap { t in t.expiresOn.map { "\(DuplicateNames.key(t.title))|\($0)" } })
                    for task in card.tasks where task.dateRepeat != nil && !task.expiresWithWeek {
                        guard var at = task.expiresOn else { continue }
                        while let next = task.nextRepeatDate(after: at), next <= end {
                            at = next
                            if next >= week.startDay, marked.insert("\(DuplicateNames.key(task.title))|\(next)").inserted { dated.append(next) }
                        }
                    }
                }
                guard !dated.isEmpty else { continue }
                days.formUnion(dated)
                counts[card.name.lowercased(), default: 0] += dated.count
            }
            return (days, counts)
        }
        var compared = s.weeks.filter { s.isPastWeek($0) }
        if let viewed = s.selectedWeek, !compared.contains(where: { $0.startDay == viewed.startDay }) { compared.append(viewed) }
        for week in compared {
            let rings = s.calendarDates(weekStartingOn: week.startDay)
            let want = expected(week)
            let counts = Dictionary(rings.cards.map { ($0.name.lowercased(), $0.dates.count) }, uniquingKeysWith: +)
            fail(rings.days == want.days,
                 "the Weeks calendar rings \(rings.days.sorted().map(\.description)) for the week of \(week.startDay), whose cards are dated \(want.days.sorted().map(\.description))")
            fail(counts == want.counts, "the Weeks calendar's chips for the week of \(week.startDay) count \(counts), its cards \(want.counts)")
        }
        if let first = s.weeks.map(\.startDay).min() {
            let before = first.adding(days: -7)
            if s.isPastWeek(before.date(in: s.calendar)) {
                fail(s.calendarDates(weekStartingOn: before) == CalendarWeekDates(), "the week of \(before), never saved, has rings or chips")
            }
        }
    }
}

extension ChecklistStore {
    /// Whether the week holding `date` has gone by.
    func isPastWeek(_ date: Date) -> Bool { weekStartDay(containing: date) < weekStartDay(containing: currentDate) }
}
