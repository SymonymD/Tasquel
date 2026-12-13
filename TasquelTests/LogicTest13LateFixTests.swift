import Foundation
import Testing
@testable import Tasquel

/// The second 1.3 logic test's fixes (`reviews/logic-test-2026-12-10/`; the user chose 1–6,
/// and (a) for decisions 8, 9 and 10, 2026-12-10). Each starts from a tester's repro, on the
/// harness (`LogicTestHarness.swift`, `LogicTest13Harness.swift`, `LogicTest13LateHarness.swift`),
/// which calls the store as the screens and the notifications do.
@MainActor
struct LogicTest13LateFixTests {

    // MARK: - 3: days before a time

    @Test("3: days before a time are all read: “gym mon wed fri 6am” is a Day goal on Mon, Wed and Fri at 6:00, by ✨ and by Return")
    func daysBeforeATime() {
        for typed in ["gym mon wed fri 6am", "gym mon, wed, fri 6am", "gym Mon Wed Fri at 6am"] {
            for byReturn in [false, true] {
                let p = LogicPhone(clock: TestClock(2099, 12, 30))
                let placed = byReturn ? p.pressReturn(typed, in: "Fitness") : p.smartAdd(typed, in: "Fitness")
                let gym = p.find("gym", in: "Fitness")
                #expect(gym?.goalWeekdays == [2, 4, 6] && gym?.mode == .repeating && gym?.timeOfDay == 6 * 60,
                        "“\(typed)”\(byReturn ? " by Return" : ""): \(gym.map { "\($0.title) \($0.taskType) \($0.mode) \(String(describing: $0.goalWeekdays)) \(String(describing: $0.timeOfDay))" } ?? "nothing")")
                p.checkKept(typed: typed, placed, "3, \(typed)")
            }
        }
    }

    @Test("3: “soccer practice tues thurs 4:30pm” keeps both days, with “and” or a comma too")
    func twoDaysBeforeATime() {
        for typed in ["soccer practice tues thurs 4:30pm", "Soccer practice Tue, Thu 4:30pm", "soccer practice tues and thurs at 4:30pm"] {
            let p = LogicPhone(clock: TestClock(2099, 10, 1, hour: 8))
            p.store.addCategory(name: "Kids", symbol: "star")
            let placed = p.smartAdd(typed, in: "Kids")
            let soccer = p.find("soccer", in: "Kids")
            #expect(soccer?.goalWeekdays == [3, 5] && soccer?.timeOfDay == 16 * 60 + 30,
                    "“\(typed)”: \(soccer.map { "\($0.title) \(String(describing: $0.goalWeekdays)) \(String(describing: $0.timeOfDay))" } ?? "nothing")")
            p.checkKept(typed: typed, placed, "3, \(typed)")
        }
    }

    @Test("3: one day before a time is still that day, once: “Dentist Thursday 3pm for Ava”")
    func oneDayBeforeATimeUnchanged() {
        let p = LogicPhone(clock: TestClock(2099, 12, 28))
        p.smartAdd("Dentist Thursday 3pm for Ava", in: "Errands")
        let dentist = p.find("Dentist", in: "Errands")
        #expect(dentist?.dayOfWeek == 5 && dentist?.mode == .oneTime && dentist?.timeOfDay == 15 * 60)
    }

    // MARK: - 2: a Custom… alert on the next date

    @Test("2: next year's property tax gets its Custom… alert as many days before its date as this year's had, so it isn't left with an alert a year gone by and no reminder")
    func customAlertMovesWithTheNextDate() throws {
        let p = LogicPhone(clock: TestClock(2099, 11, 18))
        p.store.addCategory(name: "Bills", symbol: "dollarsign")
        p.addTyped("property tax", in: "Bills", date: p.day(2099, 12, 10), repeats: .yearly)
        p.setCustomAlert("property tax", in: "Bills", time: 17 * 60, on: p.day(2099, 12, 8), at: 20 * 60)
        p.pass(days: 23)  // Fri Dec 11: next year's is placed
        let next = p.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.title == "property tax" && $0.expiresOn == p.day(2100, 12, 10) }
        let tax = try #require(next, "next year's tax is placed")
        #expect(tax.alertAt == AlertMoment(day: p.day(2100, 12, 8), minute: 20 * 60), "its alert: \(String(describing: tax.alertAt))")
        p.checkAll("2, tax")
    }

    // MARK: - 1: next dates, with later weeks saved before a change

    private func copies(_ p: LogicPhone, _ prefix: String) -> [(week: DayKey, card: String, task: ChecklistTask)] {
        p.store.weeks.sorted { $0.startDay < $1.startDay }.flatMap { w in
            w.categories.flatMap { c in c.tasks.filter { $0.title.lowercased().hasPrefix(prefix.lowercased()) }.map { (w.startDay, c.name, $0) } }
        }
    }

    @Test("1: a monthly bill moved to the 4th Friday with next week saved: February's comes once, on Feb 26, and later saved copies agree with their dates")
    func placeChangedWithNextWeekSaved() {
        let p = LogicPhone(clock: TestClock(2100, 1, 19))
        p.store.addCategory(name: "Bills", symbol: "dollarsign")
        p.store.addCategory(name: "House", symbol: "house")
        p.addTyped("water bill", in: "Bills", date: p.day(2100, 1, 29), repeats: .monthlyWeekday, repeatWeek: -1)
        p.view(weeksAhead: 1); p.pressReturn("Paint Unit B hallway", in: "House"); p.viewToday()  // next week saved
        p.setDate("water bill", in: "Bills", p.day(2100, 1, 22), repeats: .monthlyWeekday, repeatWeek: 4)
        p.checkAll("1, the 4th Friday")
        p.pass(days: 3, hour: 18)  // Fri Jan 22
        p.tick("water bill", in: "Bills")
        p.pass(days: 1, hour: 9)   // Sat Jan 23
        let later = copies(p, "water bill").filter { $0.task.expiresOn.map { $0 > p.day(2100, 1, 22) } == true }
        #expect(later.map(\.task.expiresOn) == [p.day(2100, 2, 26)], "\(later.map { "\($0.week) \($0.task.expiresOn?.description ?? "-")" })")
        p.checkAll("1, February's")
    }

    @Test("1: a plain monthly date moved from the 29th to the 22nd with next week saved, then paid: the next one comes")
    func dateChangedWithNextWeekSaved() {
        let p = LogicPhone(clock: TestClock(2100, 1, 18))
        p.addTyped("Water bill", in: "Errands", date: p.day(2100, 1, 29), repeats: .monthly)
        p.view(weeksAhead: 1); p.addTyped("Paint hallway", in: "Errands"); p.viewToday()
        p.setDate("Water bill", in: "Errands", p.day(2100, 1, 22), repeats: .monthly)
        p.pass(days: 4)  // Fri Jan 22
        p.tick("Water bill", in: "Errands")
        p.pass(days: 1)
        #expect(copies(p, "water bill").contains { $0.task.expiresOn == p.day(2100, 2, 22) && !$0.task.isCompleted },
                "\(copies(p, "water bill").map { "\($0.week) \($0.task.expiresOn?.description ?? "-") \($0.task.isCompleted)" })")
        p.checkAll("1, plain monthly")
    }

    @Test("1: a weekly Repeating goal given a monthly date, with a week saved ahead: later copies never repeat without a date, and the next one comes")
    func repeatingGoalGivenAMonthlyDate() {
        let p = LogicPhone(clock: TestClock(2099, 12, 30))
        p.smartAdd("meditate 10 min daily", in: "Fitness")  // a Day goal, Repeating
        p.view(weeksAhead: 3); p.addTyped("Dentist", in: "Errands"); p.viewToday()  // a week saved ahead
        p.setDate("meditate", in: "Fitness", p.day(2100, 1, 8), repeats: .monthly)
        p.checkAll("1, meditate dated Jan 8, every month")
        p.answerHideUntil("meditate", in: "Fitness", .always)
        p.pass(days: 11)  // Sun Jan 10
        #expect(p.find("meditate", in: "Fitness") != nil, "meditate is gone from this week")
        #expect(copies(p, "meditate").contains { $0.task.expiresOn == p.day(2100, 2, 8) }, "no next one on Feb 8")
        p.checkAll("1, meditate after its date")
    }

    @Test("1: a bill moved to a new card, with a week saved before the card existed: its next one comes, in that card")
    func billInNewCardWithWeekSavedAhead() {
        let p = LogicPhone(clock: TestClock(2099, 12, 30))  // Wed
        p.view(weeksAhead: 4); p.addTyped("Dentist", in: "Errands"); p.viewToday()  // the week of Jan 25, saved ahead
        p.store.addCategory(name: "Money", symbol: "dollarsign.circle")
        p.pressReturn("pay credit card first week of the month", in: "Errands")  // Jan 1, every month
        p.moveTo("pay credit card", from: "Errands", to: "Money")
        p.pass(days: 2)  // Fri Jan 1
        p.tick("pay credit card", in: "Money")
        p.pass(days: 1)  // Jan 2: Feb 1's comes back Jan 25
        #expect(copies(p, "pay credit").contains { $0.card == "Money" && $0.task.expiresOn == p.day(2100, 2, 1) && !$0.task.isCompleted },
                "\(copies(p, "pay credit").map { "\($0.week) [\($0.card)] \($0.task.expiresOn?.description ?? "-")" })")
        p.checkAll("1, next payment")
    }

    @Test("1: a 1 Day Before alert set after next week was saved: Settings doesn't remind of next month's water bill")
    func ownAlertWithNextWeekSaved() {
        let p = LogicPhone(clock: TestClock(2099, 11, 18))
        p.store.addCategory(name: "Bills", symbol: "dollarsign")
        p.store.addCategory(name: "House", symbol: "house")
        p.smartAdd("water bill last friday of the month", in: "Bills")  // Nov 27, every last Friday
        p.view(weeksAhead: 1); p.pressReturn("Paint Unit B hallway", in: "House"); p.viewToday()  // next week saved
        p.setTime("water bill", in: "Bills", 18 * 60, alert: TaskTime.dayBefore)
        let reminders = p.store.expiryReminders.filter { $0.title.lowercased().hasPrefix("water bill") }
        #expect(reminders.isEmpty, "Settings reminds on \(reminders.map(\.day))")
    }

    // MARK: - 4 and 5: Skip This Week

    /// Lena's grocery list, Repeating, skipped in next week, which was saved ahead.
    private func listSkippedInWeekSavedAhead() -> LogicPhone {
        let p = LogicPhone(clock: TestClock(2099, 10, 5, hour: 8, timeZone: "America/Chicago"))
        p.store.addCategory(name: "Home", symbol: "house")
        p.addTyped("Groceries", in: "Home", type: .list, mode: .repeating)
        for item in ["Milk", "Eggs"] { p.addItem(item, to: "Groceries", in: "Home") }
        p.view(weeksAhead: 1)
        p.addTyped("Bake sale cookies", in: "Home")  // next week saved
        p.skip("Groceries", in: "Home")
        p.viewToday()
        return p
    }

    @Test("4: an item added to this week's list after it was skipped in a week saved ahead is on the list the week after the skip")
    func skipFollowsNewItems() {
        let p = listSkippedInWeekSavedAhead()
        p.addItem("Butter", to: "Groceries", in: "Home")
        p.view(weeksAhead: 2)
        #expect(p.find("Groceries", in: "Home")?.subtasks.map(\.title).contains("Butter") == true)
        p.viewToday()
        p.pass(days: 14)
        #expect(p.find("Groceries", in: "Home")?.subtasks.map(\.title).contains("Butter") == true)
        p.checkAll("4, Butter")
    }

    @Test("4: a list renamed this week after a skip in a week saved ahead comes back the week after under its new name")
    func skipFollowsARename() {
        let p = listSkippedInWeekSavedAhead()
        p.store.renameTask(categoryID: p.cardID("Home"), taskID: p.find("Groceries", in: "Home")!.id, newTitle: "Grocery run")
        p.view(weeksAhead: 2)
        #expect(p.tasks("Home").map(\.title).contains("Grocery run"), "\(p.tasks("Home").map(\.title))")
        p.checkAll("4, renamed")
    }

    @Test("4: a list deleted this week after a skip in a week saved ahead stops repeating: it doesn't come back the week after the skip")
    func skipEndsWithADelete() {
        let p = listSkippedInWeekSavedAhead()
        p.delete("Groceries", in: "Home")
        p.view(weeksAhead: 2)
        #expect(p.find("Groceries", in: "Home") == nil)
        p.viewToday()
        p.pass(days: 14)
        #expect(p.find("Groceries", in: "Home") == nil)
        p.checkAll("4, deleted")
    }

    @Test("5: a Repeating task with an Every Month date, skipped in its date's week, comes back for next month's date")
    func skipKeepsTheMonthlyLine() {
        let p = LogicPhone(clock: TestClock(2099, 10, 5, hour: 9, timeZone: "America/Chicago"))  // Mon
        p.store.addCategory(name: "Kids", symbol: "star")
        p.addTyped("Bring PTA snacks", in: "Kids", mode: .repeating, day: 3, date: p.day(2099, 10, 6), repeats: .monthlyWeekday, repeatWeek: 1)
        p.skip("Bring PTA snacks", in: "Kids")
        for d in [2, 7, 7, 7, 7] {
            p.pass(days: d)
            p.checkAll("5, snacks, \(p.today)")
        }
        #expect(copies(p, "Bring PTA snacks").contains { $0.task.expiresOn == p.day(2099, 11, 3) },
                "\(copies(p, "Bring PTA snacks").map { "\($0.week) \($0.task.expiresOn?.description ?? "-")" })")
    }

    // MARK: - 6: The switch to Sunday weeks

    @Test("6: a skip keeps its day when weeks start on Sunday: Thanksgiving week's Tuesday stays skipped, the next Tuesday comes")
    func skipKeepsItsDayAfterSundayWeeks() {
        let p = LogicPhone(clock: TestClock(2099, 11, 10, hour: 9, timeZone: "America/Chicago"))  // Tue, Monday weeks
        p.store.addCategory(name: "Kids", symbol: "star")
        p.addTyped("Soccer practice", in: "Kids", mode: .repeating, day: 3)
        p.view(p.day(2099, 11, 24))
        p.addTyped("Brine the turkey", in: "Kids", day: 4)  // Thanksgiving week (Nov 23–29) saved
        p.skip("Soccer practice", in: "Kids")
        p.viewToday()
        p.pass(days: 5)  // Sun Nov 15
        p.store.setWeekStartsOnSunday(true)
        p.view(p.day(2099, 11, 24))  // Thanksgiving week, now Sun Nov 22
        #expect(p.find("Brine", in: "Kids") != nil)
        #expect(p.find("Soccer practice", in: "Kids") == nil, "Tue Nov 24's practice was skipped")
        p.view(p.day(2099, 12, 1))
        #expect(p.find("Soccer practice", in: "Kids") != nil, "Tue Dec 1's practice wasn't")
        p.checkAll("6, skip and Sunday weeks")
        p.viewToday()
        p.pass(days: 21)
        p.checkAll("6, three weeks on")
    }

    @Test("6: a Hide Until move keeps its week when weeks start on Sunday: a month before Sun Mar 14 is the week of Sun Feb 14")
    func hideUntilKeepsItsWeekAfterSundayWeeks() {
        let p = LogicPhone(clock: TestClock(2099, 12, 30))  // Wed
        p.smartAdd("Mom's birthday March 14 every year", in: "Errands")
        let mom = p.find("Mom", in: "Errands")!
        p.store.setOfferedDate(categoryID: p.cardID("Errands"), taskID: mom.id)
        #expect(p.answerHideUntil("Mom", in: "Errands", .monthBefore))  // the week of Mon Feb 8
        p.store.setWeekStartsOnSunday(true)
        let back = p.store.weekOfDate(DayKey(year: 2100, month: 2, day: 14))
        #expect(back == DayKey(year: 2100, month: 2, day: 14))
        let held = copies(p, "Mom's birthday").map(\.week)
        #expect(held.allSatisfy { $0 >= back } && !held.isEmpty, "in \(held)")
        p.checkAll("6, Hide Until and Sunday weeks")
        p.store.setWeekStartsOnSunday(false)
        let backMonday = p.store.weekOfDate(DayKey(year: 2100, month: 2, day: 14))
        let heldMonday = copies(p, "Mom's birthday").map(\.week)
        #expect(heldMonday.allSatisfy { $0 >= backMonday } && heldMonday.contains(backMonday), "back on Mondays: \(heldMonday)")
        p.checkAll("6, and back to Monday weeks")
    }

    // MARK: - 8a: A Hide Until choice that comes back sooner

    /// Desmond's insurance, Every Year on Feb 1 2100, made Every Month with 1 Week Before from
    /// this week (Tue Jan 19): it moved to the week of Jan 25.
    private func insuranceMovedAhead() -> (LogicPhone, UUID) {
        let p = LogicPhone(clock: TestClock(2100, 1, 19, hour: 9, timeZone: "America/Chicago"))
        p.store.addCategory(name: "Bills", symbol: "dollarsign")
        let card = p.cardID("Bills")
        let id = p.store.addTask(categoryID: card, title: "Renew landlord insurance", mode: .carryOver)!
        p.store.setTaskDate(categoryID: card, taskID: id, lastDay: DayKey(year: 2100, month: 2, day: 1), repeats: .yearly)
        _ = p.store.setHideUntil(categoryID: card, taskID: id, .monthBefore)
        #expect(p.find("Renew landlord", in: "Bills") != nil, "a month before is Jan 1: it stays")
        p.store.setTaskDate(categoryID: card, taskID: id, lastDay: DayKey(year: 2100, month: 2, day: 1), repeats: .monthly)
        #expect(p.store.setHideUntil(categoryID: card, taskID: id, .weekBefore))
        #expect(p.find("Renew landlord", in: "Bills") == nil, "moved to the week of Jan 25")
        p.view(weeksAhead: 1)
        let there = p.find("Renew landlord", in: "Bills")!
        return (p, there.id)
    }

    @Test("8a: back to Every Year, 1 Month Before, from next week: the insurance comes back to this week")
    func soonerChoiceBringsItBack() {
        let (p, id) = insuranceMovedAhead()
        let card = p.cardID("Bills")
        p.store.setTaskDate(categoryID: card, taskID: id, lastDay: DayKey(year: 2100, month: 2, day: 1), repeats: .yearly)
        #expect(p.store.setHideUntil(categoryID: card, taskID: id, .monthBefore))
        p.viewToday()
        #expect(p.find("Renew landlord", in: "Bills") != nil, "a month before is Jan 1, gone by: this week")
        p.checkAll("8a, sooner")
        p.pass(days: 7)
        #expect(p.find("Renew landlord", in: "Bills") != nil, "carried over until its date")
        p.checkAll("8a, a week on")
    }

    @Test("8a: Show Always from next week brings it to this week")
    func showAlwaysBringsItBack() {
        let (p, id) = insuranceMovedAhead()
        #expect(p.store.setHideUntil(categoryID: p.cardID("Bills"), taskID: id, .always))
        p.viewToday()
        #expect(p.find("Renew landlord", in: "Bills") != nil)
        p.checkAll("8a, Show Always")
    }

    @Test("8a: a sooner choice in a week further on brings it to the week it now comes back in, not this one")
    func soonerChoiceToItsWeek() {
        let p = LogicPhone(clock: TestClock(2100, 1, 5, hour: 9, timeZone: "America/Chicago"))  // Tue
        p.store.addCategory(name: "Bills", symbol: "dollarsign")
        let card = p.cardID("Bills")
        let id = p.store.addTask(categoryID: card, title: "Pay property tax", mode: .carryOver)!
        p.store.setTaskDate(categoryID: card, taskID: id, lastDay: DayKey(year: 2100, month: 3, day: 15), repeats: .monthly)
        #expect(p.store.setHideUntil(categoryID: card, taskID: id, .weekBefore))  // the week of Mar 8
        p.view(p.day(2100, 3, 10))
        let there = p.find("Pay property tax", in: "Bills")!
        p.store.setTaskDate(categoryID: p.cardID("Bills"), taskID: there.id, lastDay: DayKey(year: 2100, month: 3, day: 15), repeats: .yearly)
        #expect(p.store.setHideUntil(categoryID: p.cardID("Bills"), taskID: there.id, .monthBefore))
        let weeks = copies(p, "Pay property tax").map(\.week)
        #expect(weeks.min() == DayKey(year: 2100, month: 2, day: 15), "a month before Mar 15 is the week of Feb 15: \(weeks)")
        p.checkAll("8a, to its week")
    }

    // MARK: - 10a: Just this week and a date after the week

    @Test("10a: a task dated after the week keeps its card from being Just this week, and the store says which")
    func laterDateKeepsTheCard() {
        let p = LogicPhone(clock: TestClock(2099, 10, 26, hour: 9, timeZone: "America/Chicago"))
        p.store.addCategory(name: "Kids", symbol: "star")
        _ = p.pressReturn("PTA meeting 1st tuesday of the month 6:30pm", in: "Kids")
        _ = p.answerHideUntil("PTA", in: "Kids", .always)  // stays here, carrying over until Nov 3
        let card = p.week.categories.first { $0.name == "Kids" }!
        #expect(p.store.keepsCardFromThisWeekOnly(card)?.title.hasPrefix("PTA") == true)
        p.store.setCategoryThisWeekOnly(p.cardID("Kids"), true)
        #expect(p.week.categories.first { $0.name == "Kids" }?.isThisWeekOnly == false)
        #expect(p.find("PTA", in: "Kids")?.mode == .carryOver)
        p.checkAll("10a, switch refused")
        p.pass(days: 8)  // Tue Nov 3
        #expect(p.find("PTA", in: "Kids") != nil, "on its day")
        p.pass(days: 2)
        let comes = p.find("PTA", in: "Kids") != nil || (1...5).contains { k in
            p.view(weeksAhead: k)
            defer { p.viewToday() }
            return p.find("PTA", in: "Kids") != nil
        }
        #expect(comes, "December's meeting is coming")
        p.checkAll("10a, after Nov 3")
    }

    @Test("10a: a card with nothing dated after the week still turns Just this week on")
    func plainCardTurnsOn() {
        let p = LogicPhone(clock: TestClock(2099, 10, 26, hour: 9, timeZone: "America/Chicago"))
        p.store.addCategory(name: "Trip", symbol: "airplane")
        p.addTyped("Pack", in: "Trip")
        let card = p.week.categories.first { $0.name == "Trip" }!
        #expect(p.store.keepsCardFromThisWeekOnly(card) == nil)
        p.store.setCategoryThisWeekOnly(p.cardID("Trip"), true)
        #expect(p.week.categories.first { $0.name == "Trip" }?.isThisWeekOnly == true)
        p.checkAll("10a, plain card")
    }

    @Test("10a: a monthly line typed into a Just this week card keeps its repeat, the card coming back for it")
    func monthlyLineKeepsItsRepeat() {
        let p = LogicPhone(clock: TestClock(2100, 3, 17))
        p.store.addCategory(name: "Spring Trip", symbol: "airplane", thisWeekOnly: true)
        _ = p.smartAdd("pay parking first week of the month", in: "Spring Trip")
        let t = p.find("pay parking", in: "Spring Trip")
        #expect(t?.dateRepeat == .monthly, "\(String(describing: t?.dateRepeat))")
        #expect(t?.mode == .carryOver)
        #expect(p.week.categories.first { $0.name == "Spring Trip" }?.isThisWeekOnly == false)
        p.checkAll("10a, parking")
    }

    @Test("10a: a task dated after the week moved into a Just this week card keeps its mode, the card coming back for it")
    func moveToKeepsTheCard() {
        let p = LogicPhone(clock: TestClock(2099, 10, 26, hour: 9, timeZone: "America/Chicago"))
        p.store.addCategory(name: "Kids", symbol: "star")
        p.store.addCategory(name: "Trip", symbol: "airplane", thisWeekOnly: true)
        _ = p.pressReturn("PTA meeting 1st tuesday of the month 6:30pm", in: "Kids")
        _ = p.answerHideUntil("PTA", in: "Kids", .always)
        let pta = p.find("PTA", in: "Kids")!
        p.store.moveTask(categoryID: p.cardID("Kids"), taskID: pta.id, toCategoryID: p.cardID("Trip"))
        #expect(p.find("PTA", in: "Trip")?.mode == .carryOver)
        #expect(p.isThisWeekOnly("Trip") == false)
        p.checkAll("10a, moved in")
        p.pass(days: 8)
        #expect(p.find("PTA", in: "Trip") != nil, "on its day")
        p.checkAll("10a, moved in, on its day")
    }

    @Test("10a: a task with no later date moved into a Just this week card is still One-Time there (the 1.3 logic test's pick 1)")
    func moveToUndatedStaysOneTime() {
        let p = LogicPhone(clock: TestClock(2099, 10, 26, hour: 9, timeZone: "America/Chicago"))
        p.store.addCategory(name: "Kids", symbol: "star")
        p.store.addCategory(name: "Trip", symbol: "airplane", thisWeekOnly: true)
        p.addTyped("Pack snacks", in: "Kids")
        p.store.moveTask(categoryID: p.cardID("Kids"), taskID: p.find("Pack snacks", in: "Kids")!.id, toCategoryID: p.cardID("Trip"))
        #expect(p.find("Pack snacks", in: "Trip")?.mode == .oneTime)
        #expect(p.isThisWeekOnly("Trip"))
    }

    // MARK: - Fix 1's follow-up: the same next dates after a relaunch

    @Test("1: next dates read from a week saved ahead keep their reminders' and shown copies' IDs through a relaunch")
    func nextDatesSameAfterRelaunch() {
        let p = LogicPhone(clock: TestClock(2099, 11, 18, hour: 9, timeZone: "America/Chicago"))  // Wed
        p.store.addCategory(name: "Bills", symbol: "dollarsign")
        p.view(weeksAhead: 1)
        p.addTyped("Gutters", in: "Bills")  // next week saved, before the mortgage
        p.viewToday()
        let card = p.cardID("Bills")
        let rent = p.store.addTask(categoryID: card, title: "Mortgage", mode: .carryOver)!
        p.store.setTaskDate(categoryID: card, taskID: rent, lastDay: DayKey(year: 2099, month: 12, day: 1), repeats: .monthly)
        _ = p.store.setHideUntil(categoryID: card, taskID: rent, .always)
        // Next week, as saved, has no mortgage: its copy there comes only as it's read.
        #expect(p.store.weeks.first { $0.startDay == DayKey(year: 2099, month: 11, day: 23) }?
            .categories.flatMap(\.tasks).contains { $0.title == "Mortgage" } == false)
        let first = Set(p.store.expiryReminders.map(\.id))
        _ = p.store.selectedWeek  // a change and back: the heads worked out again
        p.addTyped("Leaf pickup", in: "Bills")
        let second = Set(p.store.expiryReminders.filter { !$0.title.hasPrefix("Leaf") }.map(\.id))
        #expect(first.isSubset(of: second) || first == second, "reminders' IDs changed: \(first.symmetricDifference(second))")
        p.view(weeksAhead: 5)
        let shown = p.tasks("Bills").filter { p.store.isForeseen($0.id) }.map(\.id)
        p.addTyped("Salt the walk", in: "Bills")
        let again = p.tasks("Bills").filter { p.store.isForeseen($0.id) }.map(\.id)
        #expect(shown == again, "a next one shown ahead kept its ID")
        p.viewToday()
        p.checkAllSurvivesRelaunch("1, relaunch")
    }

    @Test("3: a model's list of the days and the time (“wed”, “fri”, “6am”) is days too", arguments: [
        ("gym mon wed fri 6am", "gym mon", ["wed", "fri", "6am"], [2, 4, 6]),
        ("gym Mon Wed Fri at 6am", "gym Mon", ["Wed", "Fri", "at", "6am"], [2, 4, 6]),
        ("soccer practice tues thurs 4:30pm", "soccer practice tues thurs 4:30pm", ["thurs", "4:30pm"], [3, 5]),
    ])
    func modelListOfDaysAndATime(typed: String, title: String, items: [String], days: [Int]) {
        let p = LogicPhone(clock: TestClock(2099, 12, 30))
        let placed = p.smartAdd(typed, in: "Fitness", model: { _ in
            var t = ParsedTask(title: title, type: .list)
            t.items = items
            return t
        })
        let task = p.tasks("Fitness").first { $0.id == placed?.id }
        #expect(task?.taskType != .list, "\(String(describing: task?.taskType)) \(task?.subtasks.map(\.title) ?? [])")
        #expect(Set(task?.goalWeekdays ?? task.flatMap { $0.dayOfWeek.map { [$0] } } ?? []) == Set(days) || task?.goalWeekdays == days,
                "\(String(describing: task?.goalWeekdays)) \(String(describing: task?.dayOfWeek))")
        p.checkKept(typed: typed, placed, "3, model list, \(typed)")
    }
}
