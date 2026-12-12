//
//  LogicTest12FixTests.swift
//  TasquelTests
//
//  The 1.2 logic test's findings (2026-11-29, `reviews/logic-test-2026-11-29/REPORT.md`),
//  fixed in 1.3 (the user, 2026-11-30: "start with the bug fixes"). Each test is the finding's
//  repro, on the logic test's harness (`LogicPhone`), invariants checked along the way.
//

import Testing
import Foundation
@testable import Tasquel

private enum Links {
    static let moodA = "https://www.instagram.com/p/C1moodA/"
    static let moodB = "https://www.instagram.com/p/C2moodB/"
    static let orionSOW = "https://docs.google.com/document/d/1OrionSOW/edit"
    static let lyraSOW = "https://docs.google.com/document/d/1LyraSOW/edit"
}

@MainActor
struct LogicTest12FixTests {
    private func allTasks(_ p: LogicPhone, _ title: String) -> [ChecklistTask] {
        p.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.filter { $0.title == title }
    }

    // MARK: 1. A bill paid on its day, then a month away

    @Test("1: a monthly bill paid on its day, then a month away: next month's comes back, late")
    func billAfterAGapComesBackLate() throws {
        let p = LogicPhone(clock: TestClock(2099, 12, 16))  // Wed; the week of Mon Dec 14
        p.store.addCategory(name: "Bills", symbol: "dollarsign.circle")
        let bill = try #require(p.addTyped("Car payment", in: "Bills", date: p.day(2099, 12, 18), repeats: .monthly))
        p.pass(days: 2)  // Fri Dec 18: paid on its day, then away
        p.store.toggleTask(categoryID: p.cardID("Bills"), taskID: bill.id)
        p.check("bill gap, paid")
        p.pass(days: 33)  // Wed Jan 20: January's (Jan 18) has gone by while away
        p.check("bill gap, back")
        let here = try #require(p.task("Car payment", in: "Bills"), "January's car payment is in this week")
        #expect(here.expiresOn == p.day(2100, 1, 18), "due Jan 18: \(String(describing: here.expiresOn))")
        #expect(here.isPastDue == true, "late")
        #expect(!here.isCompleted)
        // Paid late, February's comes as usual.
        p.store.toggleTask(categoryID: p.cardID("Bills"), taskID: here.id)
        p.pass(days: 30)  // Fri Feb 19
        p.check("bill gap, February")
        #expect(allTasks(p, "Car payment").contains { $0.expiresOn == p.day(2100, 2, 18) }, "February's")
    }

    @Test("1: two months away: the first missed bill comes back, late, and only one")
    func billAfterTwoMonthsOneLateCopy() throws {
        let p = LogicPhone(clock: TestClock(2099, 12, 16))
        p.store.addCategory(name: "Bills", symbol: "dollarsign.circle")
        let bill = try #require(p.addTyped("Car payment", in: "Bills", date: p.day(2099, 12, 18), repeats: .monthly))
        p.pass(days: 2)
        p.store.toggleTask(categoryID: p.cardID("Bills"), taskID: bill.id)
        p.pass(days: 65)  // Mon Feb 21: Jan 18 and Feb 18 gone by
        p.check("bill two months")
        let here = p.tasks("Bills").filter { $0.title == "Car payment" }
        #expect(here.count == 1, "one car payment here: \(here.map { "\($0.expiresOn.map { "\($0)" } ?? "-")" })")
        #expect(here.first?.expiresOn == p.day(2100, 1, 18) && here.first?.isPastDue == true, "January's, late")
    }

    @Test("1: a bill paid, then away: next month's reminder is there all the same, once")
    func reminderForNextOneWhileAway() throws {
        let p = LogicPhone(clock: TestClock(2099, 12, 16))
        p.store.addCategory(name: "Bills", symbol: "dollarsign.circle")
        let bill = try #require(p.addTyped("Car payment", in: "Bills", date: p.day(2099, 12, 18), repeats: .monthly))
        p.pass(days: 2)  // Fri Dec 18: paid, then away
        p.store.toggleTask(categoryID: p.cardID("Bills"), taskID: bill.id)
        let january = p.store.expiryReminders.filter { $0.day == p.day(2100, 1, 17) }
        #expect(january.map(\.title) == ["Car payment is due tomorrow"], "\(p.store.expiryReminders.map { "\($0.day) \($0.title)" })")
        // Opened the next day, January's is placed: still one reminder for it, and February's ahead.
        p.pass(days: 1)
        p.check("reminders, next one placed")
        #expect(p.store.expiryReminders.filter { $0.day == p.day(2100, 1, 17) }.count == 1)
        #expect(p.store.expiryReminders.contains { $0.day == p.day(2100, 2, 17) })
    }

    @Test("1: a birthday every year, a year away, still skips to its next date")
    func yearlyStillSkips() throws {
        let p = LogicPhone(clock: TestClock(2099, 3, 2))
        p.store.addCategory(name: "Family", symbol: "person.2")
        let bday = try #require(p.addTyped("Mom's birthday", in: "Family", date: p.day(2099, 3, 6), repeats: .yearly))
        p.pass(days: 4)
        p.store.toggleTask(categoryID: p.cardID("Family"), taskID: bday.id)
        p.pass(days: 400)  // Apr 2100: Mar 6, 2100 has gone by
        p.check("birthday away a year")
        let dates = allTasks(p, "Mom's birthday").compactMap(\.expiresOn)
        #expect(dates.contains(p.day(2101, 3, 6)), "next year's: \(dates)")
        #expect(!dates.contains(p.day(2100, 3, 6)), "the missed one isn't brought back: \(dates)")
    }

    // MARK: 2. Namesakes need the same link

    @Test("2: a link alone this week reaches next week, where another same-site link alone is")
    func namesakeNeedsSameLink() throws {
        let p = LogicPhone(clock: TestClock(2099, 6, 14))  // Sunday
        p.store.addCategory(name: "Clients", symbol: "briefcase")
        p.view(weeksAhead: 1)
        p.pressReturn(Links.lyraSOW, in: "Clients")
        p.viewToday()
        p.pressReturn(Links.orionSOW, in: "Clients")
        p.check("namesake, step 1")
        p.view(weeksAhead: 1)
        #expect(p.tasks("Clients").contains { $0.link?.absoluteString == Links.orionSOW }, "next week has this week's doc")
        p.pass(days: 1)
        #expect(p.tasks("Clients").contains { $0.link?.absoluteString == Links.orionSOW }, "Monday: it carried over")
        #expect(p.tasks("Clients").contains { $0.link?.absoluteString == Links.lyraSOW }, "Monday: next week's own doc is still there")
        p.check("namesake, step 2")
    }

    // MARK: 3. A list of same-site links

    @Test("3: a list of two Instagram links keeps each item's link in a later week's copy")
    func itemLinksFollowedByLink() throws {
        let p = LogicPhone(clock: TestClock(2099, 6, 14))
        p.store.addCategory(name: "Reading", symbol: "book")
        p.pressReturn("Moodboard \(Links.moodA) \(Links.moodB)", in: "Reading")
        p.view(weeksAhead: 1)
        p.pressReturn("Read later", in: "Reading")
        p.viewToday()
        p.view(weeksAhead: 1)
        let copy = try #require(p.task("Moodboard", in: "Reading"))
        #expect(copy.subtasks.map { $0.link?.absoluteString } == [Links.moodA, Links.moodB],
                "each item's link: \(copy.subtasks.map { $0.link?.absoluteString ?? "-" })")
        p.check("item links")
    }

    // MARK: 4. ✕ during a delete's Undo

    @Test("4: ✕ on an offered date, made after a delete, holds after that delete's Undo")
    func dismissOfferSurvivesUndo() throws {
        let p = LogicPhone(clock: TestClock(2099, 6, 22))
        p.store.addCategory(name: "Admin", symbol: "tray")
        p.pressReturn("Old receipt scan", in: "Admin")
        // (Smart Add sets a date at once since 2026-12-10: an offer saved from before.)
        let admin = p.cardID("Admin")
        let renewID = try #require(p.store.addTask(categoryID: admin, title: "Renew domain 7/15", mode: .carryOver))
        p.store.offerDate(OfferedDate(day: DayKey(year: 2099, month: 7, day: 15), repeats: nil, title: "Renew domain",
                                      typedTitle: "Renew domain 7/15", isDeadline: false, wordsSayMode: false), taskID: renewID)
        let old = try #require(p.task("Old receipt scan", in: "Admin"))
        let renew = try #require(p.tasks("Admin").first { $0.offeredDate != nil })
        p.store.deleteTask(categoryID: admin, taskID: old.id)
        p.store.dismissOfferedDate(categoryID: admin, taskID: renew.id)
        p.store.undoLastDelete()
        #expect(p.task("Old receipt scan", in: "Admin") != nil, "the delete is undone")
        #expect(p.tasks("Admin").first { $0.id == renew.id }?.offeredDate == nil, "the ✕ holds")
        p.check("offer undo")
    }

    // MARK: 5. Smart Add in a Just this week card

    @Test("5: Smart Add “Meditate 10 min daily” in a Just this week card is One-Time there, and the card stays")
    func smartAddInJustThisWeekCard() throws {
        let p = LogicPhone()
        p.store.dismissWelcome()
        p.store.addCategory(name: "Night shifts", symbol: "moon.stars", thisWeekOnly: true)
        p.smartAdd("Meditate 10 min daily", in: "Night shifts")
        #expect(p.isThisWeekOnly("Night shifts"))
        #expect(p.find("Meditate", in: "Night shifts")?.mode == .oneTime)
        p.check("just this week, step 1")
        p.pass(days: 7)
        #expect(!p.hasCard("Night shifts"), "a Just this week card doesn't come back next week")
    }

    // MARK: 6. Last Week after a break

    @Test("6: back from a break, Last Week counts each goal once and no limit for a week never opened")
    func lastWeekAfterBreakCountsOnce() throws {
        let p = LogicPhone()  // Wed Mar 4, 2099
        p.store.dismissWelcome()
        p.store.addCategory(name: "Health", symbol: "heart")
        p.pass(days: 5)  // Mon Mar 9
        p.smartAdd("Takeout no more than 2 times this week", in: "Health")
        p.pickMode(.repeating, "Takeout", in: "Health")
        let run = try #require(p.addTyped("Run", in: "Health", type: .goal))
        p.store.setGoalTarget(categoryID: p.cardID("Health"), taskID: run.id, target: 20, kind: .custom, unit: "miles")
        p.typeAmount(5, "Run", in: "Health")
        p.tap("Takeout", in: "Health")
        p.addTyped("Book CPR class", in: "Health", date: p.day(2099, 3, 25))  // saves the week of Mar 23 early
        p.viewToday()
        p.check("break, step 1")
        let roll = try #require(p.pass(days: 21), "Last Week opens")  // Mon Mar 30
        p.check("break, step 2")
        #expect(roll.limitsKept.count == 1, "one limit kept, the week used: \(LastWeekSheet.summary(roll))")
        #expect(roll.goalsPartway.filter { $0.task.title == "Run" }.count == 1, "Run, partway once: \(LastWeekSheet.summary(roll))")
    }

    // MARK: 7. A renamed later copy

    @Test("7: a renamed later copy keeps its name after its source is checked, that week looked at, and unchecked")
    func renamedCopyKeepsName() throws {
        let p = LogicPhone(clock: TestClock(2099, 12, 14))
        p.store.addCategory(name: "Home", symbol: "house")
        p.addTyped("Fix the leaky faucet", in: "Home")
        p.view(weeksAhead: 4)
        let copy = try #require(p.task("Fix the leaky faucet", in: "Home"))
        p.store.renameTask(categoryID: p.cardID("Home"), taskID: copy.id, newTitle: "Faucet: call the plumber")
        p.viewToday()
        let original = try #require(p.task("Fix the leaky faucet", in: "Home"))
        p.store.toggleTask(categoryID: p.cardID("Home"), taskID: original.id)
        p.view(weeksAhead: 4)
        p.viewToday()
        p.store.toggleTask(categoryID: p.cardID("Home"), taskID: original.id)
        p.check("rename, unchecked")
        p.view(weeksAhead: 4)
        #expect(p.tasks("Home").map(\.title) == ["Faucet: call the plumber"], "January has \(p.tasks("Home").map(\.title))")
    }

    /// Still open (1.3): with a week saved in between, the copy between goes first, and January's
    /// copy then has nothing linking it to the task it came from, so its name isn't found again.
    @Test("7, still open: the same, with a week saved in between (Christmas week's card), so January's is a copy of a copy")
    func renamedCopyKeepsNameThroughASavedWeek() throws {
        let p = LogicPhone(clock: TestClock(2099, 12, 14))
        p.store.addCategory(name: "Home", symbol: "house")
        p.addTyped("Fix the leaky faucet", in: "Home")
        p.view(weeksAhead: 1)
        p.addTyped("Hang the lights", in: "Home")  // saves the week between
        p.view(weeksAhead: 4)
        let copy = try #require(p.task("Fix the leaky faucet", in: "Home"))
        p.store.renameTask(categoryID: p.cardID("Home"), taskID: copy.id, newTitle: "Faucet: call the plumber")
        p.viewToday()
        let original = try #require(p.task("Fix the leaky faucet", in: "Home"))
        p.store.toggleTask(categoryID: p.cardID("Home"), taskID: original.id)
        p.view(weeksAhead: 1)
        p.view(weeksAhead: 4)
        #expect(!p.tasks("Home").contains { $0.title == "Faucet: call the plumber" }, "gone with its checked-off task")
        p.viewToday()
        p.store.toggleTask(categoryID: p.cardID("Home"), taskID: original.id)
        p.view(weeksAhead: 1)
        p.view(weeksAhead: 4)
        p.check("rename through a saved week")
        let faucets = p.tasks("Home").map(\.title).filter { $0.localizedCaseInsensitiveContains("faucet") }
        withKnownIssue("a copy of a copy loses its name: the copy between it and its task went first") {
            #expect(faucets == ["Faucet: call the plumber"], "January has \(faucets)")
        }
        #expect(faucets.count == 1, "one faucet task in January, whatever its name")
    }

    // MARK: 8. A date before the later week on screen

    @Test("8: “Order gifts by Dec 15” typed on January's page is read, and goes into its date's week")
    func dateBeforeViewedWeekIsRead() throws {
        let p = LogicPhone(clock: TestClock(2099, 12, 14))
        p.store.addCategory(name: "Family", symbol: "person.2")
        p.view(weeksAhead: 4)
        let placed = try #require(p.pressReturn("Order gifts by Dec 15", in: "Family"))
        #expect(placed.weekStart == p.day(2099, 12, 14), "into this week, Dec 15's: \(placed.weekStart)")
        let task = p.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.id == placed.id }
        #expect(task?.offeredDate?.day == p.day(2099, 12, 15) || task?.expiresOn == p.day(2099, 12, 15),
                "Dec 15: “\(task?.title ?? "-")”, offered \(String(describing: task?.offeredDate?.day))")
        p.check("date before the week")
    }

    // MARK: 9. Same-day bills marked

    @Test("9: two Rents due the same day in one card are marked Duplicate")
    func sameDayRentsMarked() throws {
        let p = LogicPhone(clock: TestClock(2100, 1, 13))  // Wed; the week of Jan 11
        p.store.addCategory(name: "Bills", symbol: "dollarsign.circle")
        let rent = try #require(p.pressReturn("Rent due on the 1st every month", in: "Bills"))
        p.store.setOfferedDate(categoryID: p.cardID("Bills"), taskID: rent.id)
        let again = try #require(p.addTyped("Rent", in: "Bills", date: p.day(2100, 2, 1), repeats: .monthly))
        // Both carry over here until the 1st (a new task's date is "by then", 2026-12-09; the
        // second went One-Time into Feb 1's week before, the screen following it).
        #expect(p.week.startDay == p.day(2100, 1, 11))
        let rents = p.tasks("Bills").filter { $0.title == "Rent" }
        #expect(rents.count == 2)
        #expect(p.card("Bills").duplicateTaskIDs.contains(again.id), "marked Duplicate")
    }
}
