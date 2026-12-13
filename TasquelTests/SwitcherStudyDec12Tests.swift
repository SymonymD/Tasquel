import Foundation
import Testing
@testable import Tasquel

/// The switcher study of 2026-12-12's fixes in the store (`reviews/switcher-study-2026-12-12/`;
/// the user chose bugs 1–13, (b) for missed dates and (a) for Skip on any repeat). On the logic
/// test's harness (`LogicTestHarness.swift` and the ones after it), which calls the store as the
/// screens and the notifications do.
@MainActor
struct SwitcherStudyDec12Tests {
    private static func d(_ m: Int, _ day: Int, _ year: Int = 2099) -> DayKey { DayKey(year: year, month: m, day: day) }

    private func rows(_ phone: LogicPhone, _ prefix: String, in card: String) -> [ChecklistTask] {
        phone.tasks(card).filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }
    }

    private func dates(_ tasks: [ChecklistTask]) -> String {
        tasks.map { $0.expiresOn?.description ?? "-" }.joined(separator: ", ")
    }

    private func phoneWithCard(_ card: String, clock: TestClock = TestClock(2099, 3, 4)) -> LogicPhone {
        let phone = LogicPhone(clock: clock)
        if !phone.hasCard(card) { phone.store.addCategory(name: card, symbol: "house") }
        return phone
    }

    // MARK: - Bug 1: Duplicate ignored dates and times

    @Test("Bug 1: one name on different dates, or at different times, isn't a duplicate")
    func duplicateComparesDatesAndTimes() {
        var morning = ChecklistTask(title: "Pills", mode: .repeating), evening = ChecklistTask(title: "Pills", mode: .repeating)
        morning.timeOfDay = 8 * 60
        evening.timeOfDay = 20 * 60
        #expect(Category(name: "H", symbol: "s", tasks: [morning, evening]).duplicateTaskIDs.isEmpty, "morning and evening pills")
        var first = ChecklistTask(title: "Pay contractor", mode: .carryOver), fifteenth = ChecklistTask(title: "Pay contractor", mode: .carryOver)
        first.expiresOn = Self.d(1, 1)
        fifteenth.expiresOn = Self.d(1, 15)
        #expect(Category(name: "H", symbol: "s", tasks: [first, fifteenth]).duplicateTaskIDs.isEmpty, "the 1st and the 15th")
        evening.timeOfDay = 8 * 60
        #expect(Category(name: "H", symbol: "s", tasks: [morning, evening]).duplicateTaskIDs.count == 2, "the same time still is")
        fifteenth.expiresOn = Self.d(1, 1)
        #expect(Category(name: "H", symbol: "s", tasks: [first, fifteenth]).duplicateTaskIDs.count == 2, "the same date still is")
        let undated = ChecklistTask(title: "Pay contractor", mode: .carryOver)
        #expect(Category(name: "H", symbol: "s", tasks: [first, undated]).duplicateTaskIDs.count == 2, "a dated one and one with no date")
    }

    // MARK: - Missed dates, the user's pick (b)

    @Test("(b): a missed date stays late in its week, then gives way to its next one; Last Week says missed")
    func lateCopyGivesWayToItsNext() {
        let phone = phoneWithCard("Chores")   // Wed Mar 4, 2099; weeks from Monday
        phone.addTyped("Recycling", in: "Chores", mode: .carryOver, date: Self.d(3, 6), repeats: .everyTwoWeeks)
        phone.pass(days: 3)   // Sat Mar 7: Friday's not done
        let late = rows(phone, "Recycling", in: "Chores")
        #expect(late.count == 1 && late.first?.expiresOn == Self.d(3, 6), "Friday's, late: \(dates(late))")
        let rollUp = phone.pass(days: 2)   // Mon Mar 9
        let here = rows(phone, "Recycling", in: "Chores")
        #expect(here.count == 1 && here.first?.expiresOn == Self.d(3, 20), "only the next one: \(dates(here))")
        #expect(phone.card("Chores").duplicateTaskIDs.isEmpty)
        let missed = rollUp?.leftBehind.first { $0.task.title == "Recycling" }
        #expect(missed.map { rollUp?.missed[$0.id] } == [Self.d(3, 6)], "Left Behind: missed Mar 6")
        #expect(missed.map { rollUp?.backOn[$0.id] } == Self.d(3, 20), "next Mar 20")
        phone.pass(days: 21)   // Mon Mar 30: Mar 20 missed too, gone by Apr 3's week
        let later = rows(phone, "Recycling", in: "Chores")
        #expect(later.count == 1 && later.first?.expiresOn == Self.d(4, 3), "never a pile: \(dates(later))")
        phone.checkEvery("recycling")
    }

    @Test("(b): back after weeks away, a date missed this week is here, late; one before is in Last Week")
    func missedThisWeekIsHereLate() {
        let phone = phoneWithCard("Work")
        // Dana's invoices: the 2nd and 4th Monday (Mar 9, Mar 23, Apr 13, Apr 27).
        phone.addTyped("Send invoices", in: "Work", mode: .carryOver, date: Self.d(3, 9), repeats: .monthlyWeekday, repeatWeek: 24)
        phone.pass(days: 6)   // Tue Mar 10
        phone.tick("Send invoices", in: "Work")
        let rollUp = phone.pass(days: 38)   // Fri Apr 17
        let here = rows(phone, "Send invoices", in: "Work")
        #expect(here.count == 1 && here.first?.expiresOn == Self.d(4, 13) && here.first?.isCompleted == false,
                "Monday's, late, this week: \(dates(here))")
        let missed = rollUp?.leftBehind.first { $0.task.title == "Send invoices" }
        #expect(missed.map { rollUp?.missed[$0.id] } == [Self.d(3, 23)], "Left Behind: missed Mar 23")
        #expect(missed.map { rollUp?.backOn[$0.id] } == Self.d(4, 27))
        phone.pass(days: 3)   // Mon Apr 20: Apr 27's week; Monday's gives way
        let next = rows(phone, "Send invoices", in: "Work")
        #expect(next.count == 1 && next.first?.expiresOn == Self.d(4, 27), "\(dates(next))")
        phone.checkEvery("invoices")
    }

    @Test("(b): dates gone by while the app wasn't opened are listed once, on the task's row, and Bring brings it")
    func datesWhileAwayAreListed() {
        let phone = phoneWithCard("Work")
        phone.addTyped("Shift", in: "Work", mode: .carryOver, date: Self.d(3, 7), repeats: .everyDays, repeatWeek: 3)
        let rollUp = phone.pass(days: 19)   // Mon Mar 23: Mar 7 … Mar 22 gone by
        let here = rows(phone, "Shift", in: "Work")
        #expect(here.count == 1 && here.first?.expiresOn == Self.d(3, 25), "only the next shift: \(dates(here))")
        let shifts = rollUp?.leftBehind.filter { $0.task.title == "Shift" } ?? []
        #expect(shifts.count == 1, "one row: \(shifts.count)")
        let missed = shifts.first.flatMap { rollUp?.missed[$0.id] } ?? []
        #expect(missed == [Self.d(3, 7), Self.d(3, 10), Self.d(3, 13), Self.d(3, 16), Self.d(3, 19), Self.d(3, 22)], "\(missed)")
        // A next week's Last Week doesn't list them again.
        let nextRollUp = phone.pass(days: 7)
        #expect(nextRollUp?.leftBehind.contains { $0.task.title == "Shift" && (nextRollUp?.missed[$0.id]?.first ?? Self.d(12, 31)) < Self.d(3, 23) } != true)
        phone.checkEvery("shifts")
    }

    @Test("(b): only noted dates (no late copy anywhere): Bring makes the task here, and the row goes")
    func bringNotedMissed() {
        let phone = phoneWithCard("Work")
        phone.addTyped("Water plants", in: "Work", mode: .carryOver, date: Self.d(3, 5), repeats: .everyDays, repeatWeek: 4)
        phone.pass(days: 1)   // Thu Mar 5
        phone.tick("Water plants", in: "Work")
        let rollUp = phone.pass(days: 11)   // Mon Mar 16: Mar 9 and Mar 13 gone by unopened
        guard let row = rollUp?.leftBehind.first(where: { $0.task.title == "Water plants" }) else {
            Issue.record("no Water plants in Left Behind"); return
        }
        #expect(rollUp?.notedMissed.contains(row.id) == true)
        #expect(rollUp?.missed[row.id] == [Self.d(3, 9), Self.d(3, 13)])
        #expect(phone.store.bringMissed(taskID: row.id) != nil)
        let here = rows(phone, "Water plants", in: "Work")
        #expect(here.contains { $0.expiresOn == nil && $0.mode == .carryOver && !$0.isCompleted }, "brought, no date: \(dates(here))")
        #expect(phone.store.weekRollUp()?.leftBehind.contains { $0.task.title == "Water plants" } != true, "the row went")
        phone.checkEvery("water plants")
    }

    @Test("A repeat on a weekday of the month isn't a bill: missed, it gives way to its next one (the user, 2026-12-13)")
    func monthlyWeekdayGivesWay() {
        let phone = phoneWithCard("Union")   // Wed Mar 4, 2099
        phone.addTyped("Union meeting", in: "Union", mode: .carryOver, date: Self.d(3, 10), repeats: .monthlyWeekday, repeatWeek: 2)
        let reminder = phone.store.expiryReminders.first { $0.title.hasPrefix("Union meeting") }
        #expect(reminder?.title == "Union meeting is tomorrow", "a day it's on, not due: \(reminder?.title ?? "none")")
        phone.pass(days: 7)   // Wed Mar 11: Tuesday's meeting missed
        let late = rows(phone, "Union meeting", in: "Union")
        #expect(late.contains { $0.expiresOn == Self.d(3, 10) && $0.isPastDue != true }, "late, not an unpaid bill: \(dates(late))")
        #expect(late.allSatisfy { !$0.staysUntilPaid })
        phone.pass(days: 26)   // Mon Apr 6: April's 2nd Tuesday, Apr 14, has come back
        let here = rows(phone, "Union meeting", in: "Union")
        #expect(here.count == 1 && here.first?.expiresOn == Self.d(4, 14), "only the next one: \(dates(here))")
        phone.checkEvery("union meeting")
    }

    @Test("(b): a bill still stays late until it's paid, one row")
    func billStaysUntilPaid() {
        let phone = phoneWithCard("Bills")
        phone.addTyped("Rent", in: "Bills", mode: .carryOver, date: Self.d(3, 6), repeats: .monthly)
        phone.pass(days: 33)   // Mon Apr 6: Mar 6 unpaid
        let rent = rows(phone, "Rent", in: "Bills")
        #expect(rent.contains { $0.expiresOn == Self.d(3, 6) && $0.isPastDue == true }, "March's, late: \(dates(rent))")
        #expect(rent.allSatisfy { $0.givesWayIn == nil })
        phone.checkEvery("rent")
    }

    @Test("(b): a yearly list gone by stays late until next year's comes back")
    func yearlyListStaysUntilNext() {
        let phone = phoneWithCard("Home", clock: TestClock(2099, 12, 16))
        phone.addTyped("Gift list", in: "Home", mode: .carryOver, date: Self.d(12, 25), repeats: .yearly)
        phone.pass(days: 20)   // Jan 5, 2100
        #expect(rows(phone, "Gift list", in: "Home").contains { $0.expiresOn == Self.d(12, 25) }, "still here, late")
        phone.checkEvery("gift list")
    }

    @Test("(b): two a month, Carry Over, gone by: late until its next one comes, then gives way")
    func twoAMonthGivesWay() {
        let phone = phoneWithCard("Family")
        // Mar 2099: 2nd Friday Mar 13, 4th Friday Mar 27.
        phone.addTyped("Kids to Dad's", in: "Family", mode: .carryOver, date: Self.d(3, 13), repeats: .monthlyWeekday, repeatWeek: 24)
        phone.pass(days: 10)   // Sat Mar 14
        let late = rows(phone, "Kids to Dad's", in: "Family")
        #expect(late.contains { $0.expiresOn == Self.d(3, 13) && $0.mode == .carryOver }, "late, still Carry Over: \(dates(late))")
        phone.pass(days: 2)   // Mon Mar 16: Mar 27's week (it comes back a week before)
        let next = rows(phone, "Kids to Dad's", in: "Family")
        #expect(next.count == 1 && next.first?.expiresOn == Self.d(3, 27), "\(dates(next))")
        phone.checkEvery("two a month")
    }

    // MARK: - Skip any date of a repeat, the user's pick (a), with bug 6 and A5

    /// The line's tasks anywhere: week, title and date.
    private func everywhere(_ phone: LogicPhone, _ prefix: String) -> [(week: DayKey, task: ChecklistTask)] {
        phone.store.weeks.flatMap { week in
            week.categories.flatMap { $0.tasks }.filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }.map { (week.startDay, $0) }
        }
    }

    @Test("(a): Skip on a carry-over date that repeats moves it on to its next date; Bring Back undoes it")
    func skipADateMovesItOn() {
        let phone = phoneWithCard("Chores")   // Wed Mar 4, 2099
        phone.store.skipCountdown = 3600
        phone.addTyped("Recycling", in: "Chores", mode: .carryOver, date: Self.d(3, 6), repeats: .everyTwoWeeks)
        phone.startSkip("Recycling", in: "Chores")
        #expect(phone.store.pendingSkips.first?.date == Self.d(3, 6), "it counts down to skip Friday's")
        phone.confirmSkip("Recycling", in: "Chores")
        #expect(rows(phone, "Recycling", in: "Chores").isEmpty, "gone from this week")
        let all = everywhere(phone, "Recycling")
        #expect(all.count == 1 && all.first?.task.expiresOn == Self.d(3, 20) && all.first?.week == Self.d(3, 9),
                "Mar 20's, in the week before it: \(all.map { "\($0.week) \($0.task.expiresOn?.description ?? "-")" })")
        #expect(all.first?.task.dateRepeat == .everyTwoWeeks, "still repeating")
        let skipped = phone.store.selectedWeek?.skippedDates ?? []
        #expect(skipped.count == 1 && skipped.first?.date == Self.d(3, 6) && skipped.first?.next == Self.d(3, 20))
        #expect(skipped.first.map(phone.store.canBringBack) == true)
        phone.checkEvery("skipped")
        phone.store.bringBackSkippedDate(taskID: skipped.first!.taskID, date: Self.d(3, 6))
        let back = rows(phone, "Recycling", in: "Chores")
        #expect(back.count == 1 && back.first?.expiresOn == Self.d(3, 6), "back with Friday: \(dates(back))")
        #expect(everywhere(phone, "Recycling").count == 1, "and not still in next week")
        #expect(phone.store.selectedWeek?.skippedDates == nil, "its line goes")
        phone.checkEvery("brought back")
        phone.pass(days: 3)   // Sat Mar 7
        phone.checkEvery("after")
    }

    @Test("(a), bug 6: Skip in the week of its date, shown ahead in this week's card, moves this week's copy on")
    func skipFromLaterWeekMovesThisWeeksCopy() {
        let phone = phoneWithCard("Club")   // Wed Mar 4
        phone.store.skipCountdown = 3600
        // Monthly, Thu Mar 12: it comes back a week before, so this week holds it ("Next Thu").
        phone.addTyped("Book club", in: "Club", mode: .carryOver, date: Self.d(3, 12), repeats: .monthly)
        #expect(rows(phone, "Book club", in: "Club").count == 1, "here, ahead of its date")
        phone.view(weeksAhead: 1)
        #expect(rows(phone, "Book club", in: "Club").count == 1, "and in its date's week")
        phone.startSkip("Book club", in: "Club")
        phone.confirmSkip("Book club", in: "Club")
        #expect(rows(phone, "Book club", in: "Club").isEmpty, "gone from its date's week")
        #expect(phone.store.selectedWeek?.skippedDates?.count == 1, "with its faint line there")
        phone.viewToday()
        #expect(rows(phone, "Book club", in: "Club").isEmpty, "and this week no longer promises Mar 12")
        let all = everywhere(phone, "Book club")
        #expect(all.count == 1 && all.first?.task.expiresOn == Self.d(4, 12),
                "Apr 12's: \(all.map { "\($0.week) \($0.task.expiresOn?.description ?? "-")" })")
        phone.checkEvery("bug 6")
    }

    @Test("(a): Skip on a next one shown ahead keeps its date skipped by the line; the next comes instead")
    func skipForeseenRow() {
        let phone = phoneWithCard("Me")   // Wed Mar 4
        phone.addTyped("Haircut", in: "Me", mode: .oneTime, date: Self.d(3, 21), repeats: .monthly)
        phone.view(weeksAhead: 7)   // week of Apr 20: Apr 21's shown ahead (One-Time: in its date's week)
        guard let ahead = phone.tasks("Me").first(where: { $0.title == "Haircut" }), phone.store.isForeseen(ahead.id) else {
            Issue.record("no Haircut shown ahead in the week of Apr 20"); return
        }
        #expect(ahead.expiresOn == Self.d(4, 21))
        #expect(phone.store.skipForeseen(ahead.id))
        #expect(!phone.tasks("Me").contains { $0.title == "Haircut" }, "not shown there now")
        let skipped = phone.store.selectedWeek?.skippedDates ?? []
        #expect(skipped.first?.date == Self.d(4, 21) && skipped.first?.next == Self.d(5, 21) && skipped.first?.movedFrom == nil)
        phone.viewToday()
        phone.pass(days: 18)   // Sun Mar 22: Mar 21's gone by
        let all = everywhere(phone, "Haircut").filter { $0.task.expiresOn ?? Self.d(1, 1) > Self.d(3, 21) }
        #expect(all.count == 1 && all.first?.task.expiresOn == Self.d(5, 21),
                "May 21's next, Apr 21 skipped: \(all.map { "\($0.week) \($0.task.expiresOn?.description ?? "-")" })")
        phone.checkEvery("skipped ahead")
    }

    @Test("(a): Bring Back on a skip shown ahead puts the date back")
    func bringBackForeseen() {
        let phone = phoneWithCard("Me")
        phone.addTyped("Haircut", in: "Me", mode: .oneTime, date: Self.d(3, 21), repeats: .monthly)
        phone.view(weeksAhead: 7)
        guard let ahead = phone.tasks("Me").first(where: { $0.title == "Haircut" }) else { Issue.record("none ahead"); return }
        phone.store.skipForeseen(ahead.id)
        guard let skipped = phone.store.selectedWeek?.skippedDates?.first else { Issue.record("no line"); return }
        #expect(phone.store.canBringBack(skipped))
        #expect(phone.store.bringBackSkippedDate(taskID: skipped.taskID, date: skipped.date))
        #expect(phone.tasks("Me").contains { $0.title == "Haircut" && $0.expiresOn == Self.d(4, 21) }, "shown ahead again")
        #expect(everywhere(phone, "Haircut").allSatisfy { $0.task.skipsDates == nil })
        phone.checkEvery("brought back ahead")
    }

    @Test("A5: a week's Skip leaves its line; Bring Back puts the task back where it was")
    func bringBackWeeklySkip() {
        let phone = phoneWithCard("Gym")
        phone.store.skipCountdown = 3600
        phone.addTyped("Legs", in: "Gym", mode: .repeating)
        phone.addTyped("Arms", in: "Gym", mode: .repeating)   // on top
        phone.view(weeksAhead: 1)
        phone.startSkip("Legs", in: "Gym")
        phone.confirmSkip("Legs", in: "Gym")
        #expect(rows(phone, "Legs", in: "Gym").isEmpty)
        #expect(phone.store.selectedWeek?.skippedTasks?.count == 1)
        #expect(phone.store.bringBackSkippedTask(phone.store.selectedWeek!.skippedTasks!.first!.task.id))
        #expect(phone.tasks("Gym").map(\.title) == ["Arms", "Legs"], "back in its place: \(phone.tasks("Gym").map(\.title))")
        #expect(phone.store.selectedWeek?.skippedTasks == nil)
        phone.viewToday()
        phone.pass(days: 5)   // Mon Mar 9: that week is here, Legs and all
        #expect(phone.tasks("Gym").map(\.title).sorted() == ["Arms", "Legs"])
        phone.checkEvery("weekly brought back")
    }

    @Test("The drop-down's Skipped lists the week's skips with their cards, a date's and a week's; Bring Back takes one off")
    func skippedGroupListsTheWeeksSkips() {
        let phone = phoneWithCard("Chores")   // Wed Mar 4, 2099
        phone.store.skipCountdown = 3600
        phone.addTyped("Recycling", in: "Chores", mode: .carryOver, date: Self.d(3, 6), repeats: .everyTwoWeeks)
        phone.addTyped("Vacuum", in: "Chores", mode: .repeating)
        phone.startSkip("Recycling", in: "Chores")
        phone.confirmSkip("Recycling", in: "Chores")
        phone.startSkip("Vacuum", in: "Chores")
        phone.confirmSkip("Vacuum", in: "Chores")
        let listed = phone.store.skipped(in: phone.week)
        #expect(listed.map(\.title).sorted() == ["Recycling", "Vacuum"], "\(listed.map(\.title))")
        #expect(listed.allSatisfy { $0.categoryName == "Chores" && $0.canBringBack })
        #expect(listed.first { $0.title == "Recycling" }?.date == Self.d(3, 6), "a date's skip says its date")
        #expect(listed.first { $0.title == "Vacuum" }.map { $0.date == nil } == true, "a week's skip has none")
        guard let vacuum = listed.first(where: { $0.title == "Vacuum" }) else { Issue.record("no Vacuum"); return }
        #expect(phone.store.bringBack(vacuum))
        #expect(phone.store.skipped(in: phone.week).map(\.title) == ["Recycling"], "brought back, off the list")
        #expect(rows(phone, "Vacuum", in: "Chores").count == 1, "and back in its card")
        phone.checkEvery("skipped group")
        phone.pass(days: 7)   // Wed Mar 11: that week has gone by
        guard let last = phone.store.weeks.first(where: { $0.startDay == Self.d(3, 2) }) else { Issue.record("no week of Mar 2"); return }
        #expect(phone.store.skipped(in: last).map { "\($0.title) \($0.canBringBack)" } == ["Recycling false"],
                "a past week lists its skips, view only")
        phone.checkEvery("a week on")
    }

    // MARK: - Bugs 4, 9, 11

    @Test("Bug 4: the Weeks calendar rings every date of a repeat under a week apart")
    func calendarAndLaterWalkTheRepeat() {
        let phone = phoneWithCard("Work")   // Wed Mar 4; every 3 days from Thu Mar 5: Mar 8, 11, 14, 17…
        phone.addTyped("Shift", in: "Work", mode: .carryOver, date: Self.d(3, 5), repeats: .everyDays, repeatWeek: 3)
        let next = phone.store.calendarDates(weekStartingOn: Self.d(3, 9))
        #expect(next.days == [Self.d(3, 11), Self.d(3, 14)], "\(next.days.sorted().map(\.description))")
        #expect(next.cards.first?.dates == [Self.d(3, 11), Self.d(3, 14)])
        let this = phone.store.calendarDates(weekStartingOn: Self.d(3, 2))
        #expect(this.days == [Self.d(3, 5), Self.d(3, 8)], "\(this.days.sorted().map(\.description))")
        phone.view(weeksAhead: 1)
        #expect(rows(phone, "Shift", in: "Work").count == 1, "one row of the line in a week")
        phone.checkEvery("every 3 days")
        phone.viewToday()
        phone.pass(days: 5)   // Mon Mar 9
        phone.checkEvery("next week")
    }

    @Test("Bug 9: search reads later saved weeks as they will be: a repeat deleted this week isn't found there")
    func searchSkipsDeletedInLaterWeeks() {
        let phone = phoneWithCard("Gym")
        phone.addTyped("Yoga", in: "Gym", mode: .repeating)
        phone.view(weeksAhead: 1)
        phone.addTyped("Swim", in: "Gym", mode: .oneTime)   // next week saved, Yoga's copy in it
        phone.viewToday()
        guard let yoga = phone.find("Yoga", in: "Gym") else { Issue.record("no Yoga"); return }
        phone.store.deleteTask(categoryID: phone.cardID("Gym"), taskID: yoga.id)
        #expect(phone.store.search("Yoga").isEmpty, "\(phone.store.search("Yoga").map { $0.item.weekStart?.description ?? "-" })")
        #expect(phone.store.search("Swim").count == 1)
        phone.checkEvery("search")
    }

    @Test("Bug 11: in Dates, a task whose date has gone by sorts by that date, ahead of today's")
    func lateSortsByItsDate() {
        let phone = phoneWithCard("Bills", clock: TestClock(2099, 2, 25))   // Wed Feb 25
        phone.addTyped("Rent", in: "Bills", mode: .carryOver, date: Self.d(2, 26), repeats: .monthly)   // Thursday
        phone.pass(days: 7)   // Wed Mar 4: Feb 26 unpaid, carried here, late
        phone.addTyped("Call bank", in: "Bills", mode: .oneTime, day: 4)
        let titles = phone.store.weekOverview(for: phone.week).dates.map(\.task.title)
        #expect(titles.first == "Rent", "\(titles)")
        phone.checkEvery("late first")
    }
    @Test("A3: a reminder says a date's day, “Dentist is tomorrow”; a whole week's, that it ends; a deadline's, that it's due")
    func reminderWords() {
        let phone = phoneWithCard("Home")   // Wed Mar 4
        phone.addTyped("Dentist", in: "Home", mode: .oneTime, date: Self.d(3, 6))
        phone.addTyped("Library books", in: "Home", mode: .carryOver, date: Self.d(3, 6))
        let id = phone.store.addTask(categoryID: phone.cardID("Home"), title: "Gifts", mode: .oneTime)!
        phone.store.setTaskExpiry(categoryID: phone.cardID("Home"), taskID: id, lastDay: Self.d(3, 8), wholeWeek: true)
        let reminders = phone.store.expiryReminders
        let byTitle = Dictionary(reminders.map { ($0.title, $0.body) }, uniquingKeysWith: { a, _ in a })
        #expect(byTitle["Dentist is tomorrow"]?.hasPrefix("It's on Friday, March 6") == true, "\(reminders.map(\.title))")
        #expect(byTitle["Library books is due tomorrow"] != nil, "\(reminders.map(\.title))")
        #expect(byTitle.keys.contains { $0.hasPrefix("Gifts ends ") }, "\(reminders.map(\.title))")
        #expect(!reminders.contains { $0.title.contains("expires") })
    }

    @Test("A date that repeats and gives way to its next is a day it's on, “Jack's birthday is tomorrow”; a bill and a one-off deadline are due")
    func reminderForARepeatingDateIsItsDay() {
        let phone = phoneWithCard("Home")   // Wed Mar 4
        phone.addTyped("Jack's birthday", in: "Home", mode: .carryOver, date: Self.d(3, 6), repeats: .yearly)
        phone.addTyped("Rent", in: "Home", mode: .carryOver, date: Self.d(3, 6), repeats: .monthly)
        phone.addTyped("Library books", in: "Home", mode: .carryOver, date: Self.d(3, 6))
        let reminders = phone.store.expiryReminders
        let byTitle = Dictionary(reminders.map { ($0.title, $0.body) }, uniquingKeysWith: { a, _ in a })
        #expect(byTitle["Jack's birthday is tomorrow"]?.hasPrefix("It's on Friday, March 6") == true, "\(reminders.map(\.title))")
        #expect(byTitle["Rent is due tomorrow"] != nil, "a bill stays until paid: \(reminders.map(\.title))")
        #expect(byTitle["Library books is due tomorrow"] != nil, "a one-off deadline: \(reminders.map(\.title))")
    }

    @Test("(b) and the order rule: a next one placed in a later saved week keeps its line's place there (Marco's produce invoice)")
    func nextOneKeepsItsPlaceInASavedWeek() {
        let phone = phoneWithCard("Vendors", clock: TestClock(2099, 9, 16))   // Wed Sep 16
        phone.addTyped("pay produce invoice", in: "Vendors", mode: .carryOver, date: Self.d(9, 29), repeats: .everyTwoWeeks)
        phone.addTyped("order turkeys", in: "Vendors", mode: .carryOver, date: Self.d(11, 20))
        phone.addTyped("linen service", in: "Vendors", mode: .carryOver, date: Self.d(9, 21), repeats: .everyTwoWeeks)
        // A week saved far ahead (Dec 7), its card without turkeys (Nov 20 is gone by then):
        // the late invoice is carried into it as later weeks catch up, and it decided the place.
        phone.view(weeksAhead: 12)
        phone.addTyped("Hood cleaning", in: "Vendors", mode: .oneTime)
        phone.viewToday()
        for _ in 0..<14 {
            phone.pass(days: 1)
            phone.checkEvery("day \(phone.today)")
        }
    }

    @Test("(a) on a Repeating task whose date repeats: the skip keeps one line, no second task repeating by date (Marco's staff meeting)")
    func skipKeepsOneLineOnARepeatingTask() {
        let phone = phoneWithCard("Staff", clock: TestClock(2099, 11, 18))   // Wed Nov 18
        phone.addTyped("staff meeting Wednesday", in: "Staff", mode: .repeating, date: Self.d(12, 2), repeats: .monthlyWeekday, repeatWeek: 13)
        phone.pass(days: 12)   // Mon Nov 30: the week of Dec 2's meeting
        phone.checkEvery("Nov 30")
        phone.startSkip("staff", in: "Staff")
        phone.countdownEnds()
        phone.checkEvery("skipped")
        // Dec 2 goes by: no second meeting comes from last week's copy.
        phone.pass(days: 3)
        phone.checkEvery("Dec 3")
        let meetings = phone.store.weeks.flatMap { $0.categories.filter { $0.name == "Staff" }.flatMap(\.tasks) }
            .filter { $0.dateRepeat != nil }
        #expect(meetings.map(\.expiresOn) == [Self.d(12, 16)], "one meeting repeats, Dec 16: \(meetings.map { $0.expiresOn?.description ?? "-" })")
    }

    // MARK: - Every Week in the date's Repeat menu (the user, 2026-12-13)

    @Test("Every Week: a Repeating task dated next week goes on every week after it, as one row")
    func everyWeekKeepsAWeeklyTaskGoing() {
        let phone = phoneWithCard("Chores")   // Wed Mar 4, 2099; weeks from Monday
        phone.addTyped("Bins", in: "Chores", mode: .repeating)
        phone.setDate("Bins", in: "Chores", Self.d(3, 11), repeats: .everyDays, repeatWeek: 7)   // Wed next week
        #expect(phone.find("Bins", in: "Chores")?.dateRepeat == .everyDays)
        for (offset, date) in [(0, Self.d(3, 11)), (1, Self.d(3, 11)), (2, Self.d(3, 18)), (3, Self.d(3, 25))] {
            phone.view(weeksAhead: offset)
            let here = rows(phone, "Bins", in: "Chores")
            #expect(here.count == 1 && here.first?.expiresOn == date, "week +\(offset): one Bins, on \(date): \(dates(here))")
        }
        phone.viewToday()
        for week in 1...4 {
            phone.pass(days: 7)
            let here = rows(phone, "Bins", in: "Chores")
            #expect(here.count == 1 && here.first?.mode == .repeating, "\(week) weeks on: \(dates(here))")
            phone.checkEvery("Every Week, \(week) weeks on")
        }
        // Without it, the date is its last day, as before: gone the week after.
        phone.addTyped("Mop", in: "Chores", mode: .repeating)
        let lastDay = phone.today.adding(days: 7)
        phone.setDate("Mop", in: "Chores", lastDay)
        phone.pass(days: 14)
        #expect(rows(phone, "Mop", in: "Chores").isEmpty, "a date that doesn't repeat ends a weekly task")
        phone.checkEverySurvivesRelaunch("Every Week")
    }

    @Test("Every Week is every 7 days: said as Every Week; Hide Until Week Of or Don't Hide, never asked")
    func everyWeekIsSevenDays() {
        #expect(DateRepeat.everyDays.menuLabel(on: Self.d(3, 11), week: 7) == "Every Week")
        #expect(DateRepeat.everyDays.words(on: Self.d(3, 11), week: 7) == "every week")
        #expect(DateRepeat.everyDays.summaryWords(on: Self.d(3, 11), week: 14) == "every 2 weeks")
        #expect(DateRepeat.everyDays.closedLabel(on: Self.d(3, 11), week: 7) == "Every Week")
        #expect(DateRepeat.everyDays.next(after: Self.d(3, 11), day: 11, week: 7) == Self.d(3, 18))
        #expect(RepeatShows.choices(for: .everyDays, week: 7) == [.weekOf, .always])
        #expect(RepeatShows.defaultChoice(for: .everyDays, week: 7) == .always, "none saved: Don't Hide, there every week")
        #expect(DateRepeat.everyDays.comesBack(before: Self.d(3, 22), shows: nil, week: 7) == nil, "none saved: at once")
        #expect(DateRepeat.everyDays.comesBack(before: Self.d(3, 15), shows: .weekOf, week: 7) == Self.d(3, 15))
        #expect(!ChecklistTask.newlyAsksHideUntil(.everyDays, week: 7, had: nil, mode: .repeating), "no question box")
        #expect(RepeatShows.choices(for: .everyDays, week: 14).isEmpty, "every 2 weeks unchanged")
    }

    // MARK: - Week Of (the user, 2026-12-13: "a 'Week of' option for Hide Until for repeating
    // tasks set with a specific date and no other instructions")

    @Test("Week Of: a Repeating task dated in a later week is hidden until then, then every week on its day")
    func weekOfHidesARepeatingTaskUntilItsDatesWeek() {
        let phone = phoneWithCard("Chores")   // Wed Mar 4, 2099; weeks from Monday
        phone.addTyped("Haircut", in: "Chores", mode: .repeating)
        phone.setDate("Haircut", in: "Chores", Self.d(3, 15), repeats: .everyDays, repeatWeek: 7, hideUntil: .weekOf)   // Sun next week
        #expect(rows(phone, "Haircut", in: "Chores").isEmpty, "hidden this week: \(dates(rows(phone, "Haircut", in: "Chores")))")
        phone.view(weeksAhead: 1)
        let next = rows(phone, "Haircut", in: "Chores")
        #expect(next.count == 1 && next.first?.expiresOn == Self.d(3, 15), "its date's week: \(dates(next))")
        #expect(next.first?.dayOfWeek == 1, "Sunday, its date's weekday")
        #expect(next.first?.dateRepeatShows == .weekOf && next.first?.asksHideUntil != true)
        phone.view(weeksAhead: 2)
        let after = rows(phone, "Haircut", in: "Chores")
        #expect(after.count == 1 && after.first?.expiresOn == Self.d(3, 22), "the week after: \(dates(after))")
        phone.viewToday()
        for week in 1...4 {
            phone.pass(days: 7)
            let here = rows(phone, "Haircut", in: "Chores")
            #expect(here.count == 1 && here.first?.mode == .repeating && here.first?.dayOfWeek == 1, "\(week) weeks on: \(dates(here))")
            phone.checkEvery("Week Of, \(week) weeks on")
        }
        phone.checkEverySurvivesRelaunch("Week Of")
    }

    @Test("Every Week dated this week: stays, its date's weekday its day, every week on")
    func everyWeekThisWeekTakesItsDay() {
        let phone = phoneWithCard("Chores")   // Wed Mar 4, 2099
        phone.addTyped("Bins", in: "Chores", mode: .repeating, day: 5)   // every Thursday
        phone.setDate("Bins", in: "Chores", Self.d(3, 6), repeats: .everyDays, repeatWeek: 7, hideUntil: .weekOf)   // Fri
        let here = rows(phone, "Bins", in: "Chores")
        #expect(here.count == 1 && here.first?.dayOfWeek == 6, "Friday now, its date's day: \(String(describing: here.first?.dayOfWeek))")
        for week in 1...3 {
            phone.pass(days: 7)
            let on = rows(phone, "Bins", in: "Chores")
            #expect(on.count == 1 && on.first?.dayOfWeek == 6, "\(week) weeks on: \(dates(on))")
        }
        phone.checkEverySurvivesRelaunch("Every Week this week")
    }

    @Test("A new Repeating task added with an Every Week date after this week stays here, on its date's day")
    func newEveryWeekTaskStaysHere() {
        let phone = phoneWithCard("Chores")   // Wed Mar 4, 2099
        phone.addTyped("Haircut", in: "Chores", mode: .repeating, date: Self.d(3, 15), repeats: .everyDays, repeatWeek: 7)
        let here = rows(phone, "Haircut", in: "Chores")
        #expect(here.count == 1 && here.first?.dayOfWeek == 1 && here.first?.dateRepeatShows == nil, "this week, Sundays: \(dates(here))")
        phone.view(weeksAhead: 1)
        #expect(rows(phone, "Haircut", in: "Chores").count == 1, "next week too")
        phone.checkEverySurvivesRelaunch("new Every Week")
    }

    @Test("A Repeating task given an Every Week date after this week stays here unless Week Of is picked")
    func everyWeekDateStaysUnlessWeekOfIsPicked() {
        let phone = phoneWithCard("Chores")   // Wed Mar 4, 2099; weeks from Monday
        phone.addTyped("Haircut", in: "Chores", mode: .repeating)
        phone.setDate("Haircut", in: "Chores", Self.d(3, 22), repeats: .everyDays, repeatWeek: 7)   // Sun in 2 weeks, no pick
        let here = rows(phone, "Haircut", in: "Chores")
        #expect(here.count == 1 && here.first?.dayOfWeek == 1, "still here, Sundays: \(dates(here))")
        for week in 1...3 {
            phone.pass(days: 7)
            let on = rows(phone, "Haircut", in: "Chores")
            #expect(on.count == 1 && on.first?.mode == .repeating && on.first?.dayOfWeek == 1, "\(week) weeks on: \(dates(on))")
            phone.checkEvery("Every Week, no pick, \(week) weeks on")
        }
        phone.checkEverySurvivesRelaunch("Every Week, no pick")
    }


    @Test("Any day with a time is every day by then: an alert gone by today first comes tomorrow")
    func anyDayReminderStartsTomorrowOnceItsMomentHasGone() {
        let clock = TestClock(2099, 3, 4, hour: 11)
        clock.now = clock.now.addingTimeInterval(33 * 60)   // Wed Mar 4, 11:33 AM
        let phone = phoneWithCard("Home", clock: clock)
        phone.addTyped("Water plants", in: "Home")
        phone.setTime("Water plants", in: "Home", 12 * 60, alert: 60)   // 12 PM, an hour before
        let moments = phone.store.timeAlerts.filter { $0.title == "Water plants" }.map(\.moment).sorted()
        let first = moments.first.map { clock.calendar.dateComponents([.day, .hour, .minute], from: $0) }
        #expect(first?.day == 5 && first?.hour == 11 && first?.minute == 0, "tomorrow at 11: \(String(describing: first))")
        #expect(moments.count >= 6, "and every day after: \(moments.count)")
    }

    /// Reminder's wheel turns any lead (the user, 2026-12-13): said in hours and minutes,
    /// saved and read back, up to a week and a day before.
    @Test func turnedLeadsAreSaidAndKept() throws {
        #expect(TaskTime.alertWords(90) == "1 hr 30 min before")
        #expect(TaskTime.alertWords(45) == "45 min before")
        #expect(TaskTime.alertWords(60) == "1 hour before")
        #expect(TaskTime.alertWords(120) == "2 hr before")
        #expect(TaskTime.alertWords(1530) == "1 day 1 hr 30 min before")
        #expect(TaskTime.alertBody(time: 720, before: 90, category: "Home").hasPrefix("In 1 hr 30 min, at "))
        var task = ChecklistTask(title: "Water plants")
        task.timeOfDay = 9 * 60
        task.alertMinutesBefore = TaskTime.weekBefore + 120
        let back = try JSONDecoder().decode(ChecklistTask.self, from: JSONEncoder().encode(task))
        #expect(back.alertMinutesBefore == TaskTime.weekBefore + 120, "a week before, two hours earlier, kept")
    }
}
