import Testing
import Foundation
@testable import Tasquel

// The user's phone feedback of 2026-12-11 (reviews/logic-test-2026-12-10/phone-feedback-2026-12-11.md).

// MARK: - A card's order never changes from week to week

@MainActor
struct PhoneFeedbackOrderTests {
    /// The two tasks these tests add, in the card's order (its starter tasks aside).
    private func errands(_ p: LogicPhone) -> [String] {
        p.tasks("Errands").map { $0.title.lowercased() }.filter { $0 == "cut hair saturday" || $0 == "other task" }
    }

    /// "cut hair first saturday every month" on Fri Dec 11 2026 (Monday weeks, the default):
    /// Sat Jan 2, then every first Saturday, Don't Hide.
    /// New tasks go on top: the one added last is first.
    private func haircut(first: Bool) throws -> LogicPhone {
        let p = LogicPhone(clock: TestClock(2026, 12, 11))
        if first { _ = p.addTyped("Other task", in: "Errands") }
        let placed = try #require(p.smartAdd("cut hair first saturday every month", in: "Errands"))
        if !first { _ = p.addTyped("Other task", in: "Errands") }
        let question = try #require(p.store.hideUntilQuestion)
        #expect(question.taskID == placed.id)
        p.store.setHideUntil(categoryID: question.categoryID, taskID: question.taskID, .always)
        return p
    }

    @Test("A haircut's next one, shown ahead, sits where the haircut did, one a week, with its type and mode",
          arguments: [true, false])
    func shownAheadInItsPlace(cutHairFirst: Bool) throws {
        let p = try haircut(first: cutHairFirst)
        let expected = cutHairFirst ? ["cut hair saturday", "other task"] : ["other task", "cut hair saturday"]
        #expect(errands(p) == expected)
        for ahead in 1...8 {
            p.view(weeksAhead: ahead)
            #expect(errands(p) == expected, "\(p.week.startDay): \(errands(p))")
        }
        // The week of Dec 28 holds Jan 2's, and not yet Feb 6's beside it.
        p.view(p.day(2026, 12, 28))
        #expect(p.tasks("Errands").first { $0.title == "cut hair Saturday" }?.expiresOn == p.day(2027, 1, 2))
        // The week after shows Feb 6's, ahead.
        p.view(p.day(2027, 1, 4))
        let next = try #require(p.tasks("Errands").first { $0.title == "cut hair Saturday" })
        #expect(next.expiresOn == p.day(2027, 2, 6))
        #expect(p.store.isForeseen(next.id))
    }

    @Test("Placed for real (Jan 3), the next one keeps its line's place", arguments: [true, false])
    func placedInItsPlace(cutHairFirst: Bool) throws {
        let p = try haircut(first: cutHairFirst)
        _ = p.pass(days: 23)  // Sun Jan 3: Jan 2's has gone by
        let expected = cutHairFirst ? ["cut hair saturday", "other task"] : ["other task", "cut hair saturday"]
        let shown = p.week.categories.first { $0.name == "Errands" }!
            .tasks.filter { !$0.isExpired(before: p.week.startDay, today: p.today) && ($0.expiresOn.map { $0 >= p.today } ?? true) }
        #expect(shown.map { $0.title.lowercased() }.filter(expected.contains) == expected, "\(shown.map(\.title))")
        #expect(shown.first { $0.title == "cut hair Saturday" }?.expiresOn == p.day(2027, 2, 6))
        p.check("next one placed")
    }

    @Test("Hide Until moves a task into its later week in its place, and says “Moved to …” where it was")
    func hideUntilKeepsThePlace() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 11))
        let placed = try #require(p.smartAdd("cut hair first saturday every month", in: "Errands"))
        _ = p.addTyped("Other task", in: "Errands")  // on top: Other task, then cut hair
        let card = p.cardID("Errands")
        let above = try #require(p.tasks("Errands").first)
        #expect(p.store.setHideUntil(categoryID: card, taskID: placed.id, .weekBefore))
        #expect(!p.tasks("Errands").contains { $0.title == "cut hair Saturday" })
        let note = try #require(p.store.leaving.first { $0.id == placed.id })
        #expect(note.isMovedNote && note.countsDown && !note.canUndo)
        #expect(note.after == above.id, "in its place: after the task above it")
        #expect(note.target == p.day(2026, 12, 21), "the week before Jan 2's week")
        p.view(p.day(2026, 12, 21))
        #expect(errands(p) == ["other task", "cut hair saturday"], "\(errands(p))")
        p.check("hide until moved")
    }

    @Test("Where a task from another week goes: after the nearest one above it that's here, else before one below, else first")
    func placeLikeBefore() {
        let a = ChecklistTask(title: "A"), b = ChecklistTask(title: "B"), c = ChecklistTask(title: "C")
        var copyOfA = ChecklistTask(title: "A2"); copyOfA.carriedFrom = a.id
        let namesakeOfC = ChecklistTask(title: "c ")
        let other = ChecklistTask(title: "New")
        #expect(ChecklistStore.placeLikeBefore(b.id, in: [a, b, c], among: [other, copyOfA, namesakeOfC]) == 2, "after A's copy")
        #expect(ChecklistStore.placeLikeBefore(b.id, in: [b, c], among: [other, namesakeOfC]) == 1, "before C, by name")
        #expect(ChecklistStore.placeLikeBefore(a.id, in: [a], among: [other]) == 0, "first")
        #expect(ChecklistStore.placeLikeBefore(other.id, in: [a], among: [b]) == nil)
    }
}

// MARK: - Two a month: "Scouts on the 2nd and 4th Monday"

@MainActor
struct PhoneFeedbackTwoAMonthTests {
    private let today = DayKey(year: 2026, month: 12, day: 11)
    private var calendar: Calendar { TestClock(2026, 12, 11).calendar }

    @Test("Read as one repeat on both places, dated the sooner, the words out of the name", arguments: [
        ("Scouts on the 2nd and 4th Monday", "Scouts", 14, 24),
        ("scouts every 2nd & 4th monday", "scouts", 14, 24),
        ("Book club every first and third tuesday of the month", "Book club", 15, 13),
        ("Market 1st friday & 3rd friday monthly", "Market", 18, 13),
        ("Cleaning the 2nd and last saturday", "Cleaning", 12, 25),
        ("Choir on the first and third Mondays", "Choir", 21, 13),
        // Read as nothing before 2026-12-11 (`MonthlyWeekdayPhraseTests.notRead`).
        ("Recycling every first and third monday", "Recycling", 21, 13),
        ("Recycling the 1st & 3rd saturday of the month", "Recycling", 19, 13),
        ("book club 1st and 3rd thursday of the month", "book club", 17, 13),
        ("Recycling every 1st monday and 3rd monday", "Recycling", 21, 13),
        ("Recycling every first monday & the third monday of the month", "Recycling", 21, 13),
    ])
    func reads(text: String, title: String, day: Int, week: Int) {
        let found = RelativeDate.find(in: text, today: today, firstWeekday: 2, calendar: calendar)
        #expect(found?.repeats == .monthlyWeekday, "\(text)")
        #expect(found?.repeatWeek == week, "\(text): \(String(describing: found?.repeatWeek))")
        #expect(found?.day == DayKey(year: 2026, month: 12, day: day), "\(text): \(String(describing: found?.day))")
        #expect(found?.titleWithoutDate == title, "\(text): \(String(describing: found?.titleWithoutDate))")
    }

    @Test("Two weekdays are no one repeat")
    func twoWeekdays() {
        let found = RelativeDate.find(in: "gym 1st monday and 3rd friday", today: today, firstWeekday: 2, calendar: calendar)
        #expect(found?.repeats != .monthlyWeekday)
    }

    @Test("Its dates: each place in turn, month after month")
    func nextDates() {
        var date = DayKey(year: 2026, month: 12, day: 14)
        var dates: [DayKey] = []
        for _ in 0..<5 {
            date = DateRepeat.monthlyWeekday.next(after: date, day: date.day, week: 24)
            dates.append(date)
        }
        #expect(dates == [DayKey(year: 2026, month: 12, day: 28), DayKey(year: 2027, month: 1, day: 11),
                          DayKey(year: 2027, month: 1, day: 25), DayKey(year: 2027, month: 2, day: 8),
                          DayKey(year: 2027, month: 2, day: 22)], "\(dates)")
        // The last: Saturday Dec 12 (2nd), then Dec 26 (last), Jan 9 (2nd), Jan 30 (last).
        var last = DayKey(year: 2026, month: 12, day: 12)
        var lasts: [DayKey] = []
        for _ in 0..<3 {
            last = DateRepeat.monthlyWeekday.next(after: last, day: last.day, week: 25)
            lasts.append(last)
        }
        #expect(lasts == [DayKey(year: 2026, month: 12, day: 26), DayKey(year: 2027, month: 1, day: 9),
                          DayKey(year: 2027, month: 1, day: 30)], "\(lasts)")
    }

    @Test("Words, places, Hide Until and the calendar keeping both places")
    func words() {
        let date = DayKey(year: 2026, month: 12, day: 14)
        #expect(DateRepeat.places(24) == [2, 4])
        #expect(DateRepeat.places(25) == [2, -1])
        #expect(DateRepeat.places(2) == [2])
        #expect(DateRepeat.places(22) == nil && DateRepeat.places(46) == nil && DateRepeat.places(6) == nil)
        #expect(DateRepeat.twoAMonth(4, 2) == 24 && DateRepeat.twoAMonth(-1, 2) == 25 && DateRepeat.twoAMonth(3, 3) == nil)
        #expect(DateRepeat.monthlyWeekday.summaryWords(on: date, week: 24) == "every 2nd & 4th Monday")
        #expect(DateRepeat.monthlyWeekday.words(on: date, week: 24) == "every month on the second and fourth Monday")
        #expect(DateRepeat.monthlyWeekday.closedLabel(on: date, week: 24) == "Every 2nd & 4th Mon")
        #expect(DateRepeat.monthlyWeekday.menuLabel(on: date, week: 24) == "Every Month (on the 2nd & 4th Monday)")
        #expect(RepeatShows.choices(for: .monthlyWeekday, week: 24).isEmpty, "two weeks apart: each a week before, as Every 2 Weeks")
        #expect(RepeatShows.defaultChoice(for: .monthlyWeekday, week: 24) == nil)
        #expect(DateRepeat.monthlyWeekday.comesBack(before: DayKey(year: 2026, month: 12, day: 28), shows: nil, week: 24)
                == DayKey(year: 2026, month: 12, day: 21))
        #expect(DateRepeat.week(following: 24, to: DayKey(year: 2026, month: 12, day: 28)) == 24, "the 4th: both kept")
        #expect(DateRepeat.week(following: 24, to: DayKey(year: 2026, month: 12, day: 21)) == 3, "the 3rd: a place of its own")
        #expect(DateRepeat.monthlyWeekday.number(24) == 24 && DateRepeat.monthlyWeekday.number(22) == nil)
    }

    @Test("By ✨: “Scouts Monday”, a checkbox, Dec 14, no list, no question; the 4th Monday's comes the week before")
    func scouts() throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 11))
        var modelRead: [String] = []
        let placed = try #require(p.smartAdd("Scouts on the 2nd and 4th Monday", in: "Errands", model: { words in
            modelRead.append(words)
            return ParsedTask(title: words)
        }))
        // The model reads the name alone: with "and 4th Monday" in it, it made a list of it.
        #expect(modelRead.allSatisfy { $0 == "Scouts" }, "\(modelRead)")
        let task = try #require(p.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.id == placed.id })
        #expect(task.title == "Scouts Monday", "its weekday stays in the name")
        #expect(task.taskType == .checkbox, "\(task.taskType)")
        #expect(task.subtasks.isEmpty)
        #expect(task.expiresOn == p.day(2026, 12, 14))
        #expect(task.dateRepeat == .monthlyWeekday && task.dateRepeatWeek == 24)
        #expect(p.store.hideUntilQuestion == nil)
        _ = p.pass(days: 4)  // Tue Dec 15: Dec 14's has gone by
        let scouts = p.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.filter { $0.title == "Scouts Monday" }
        #expect(scouts.contains { $0.expiresOn == p.day(2026, 12, 28) && $0.dateRepeatWeek == 24 },
                "\(scouts.map { String(describing: $0.expiresOn) })")
        p.view(p.day(2026, 12, 28))
        #expect(p.tasks("Errands").contains { $0.title == "Scouts Monday" && $0.expiresOn == p.day(2026, 12, 28) })
        p.view(p.day(2026, 12, 21))
        #expect(p.tasks("Errands").contains { $0.title == "Scouts Monday" && $0.expiresOn == p.day(2026, 12, 28) },
                "the 4th Monday's is in the week before it, \"Next Mon\" (2026-12-11)")
        p.check("scouts")
    }

    @Test("Saved and read back: both places stay")
    func savedAndRead() throws {
        var task = ChecklistTask(title: "Scouts")
        task.expiresOn = DayKey(year: 2026, month: 12, day: 14)
        task.dateRepeat = .monthlyWeekday
        task.dateRepeatWeek = 24
        let read = try JSONDecoder().decode(ChecklistTask.self, from: JSONEncoder().encode(task))
        #expect(read.dateRepeat == .monthlyWeekday && read.dateRepeatWeek == 24)
        #expect(read.nextRepeatDate(after: DayKey(year: 2026, month: 12, day: 14)) == DayKey(year: 2026, month: 12, day: 28))
    }
}

// MARK: - A month's weekday stays in the name

@MainActor
struct PhoneFeedbackWeekdayNameTests {
    /// The user, 2026-12-11: "seems like the task should be 'Cut hair Saturday' with, on current
    /// week, just 'Jan 2 - in 3 weeks' under the task".
    @Test("By ✨, a month's weekday stays in the name, once", arguments: [
        ("cut hair first saturday every month", "cut hair Saturday"),
        ("Scouts on the 2nd and 4th Monday", "Scouts Monday"),
        ("Book club every last thursday", "Book club Thursday"),
        ("Saturday haircut first saturday of every month", "Saturday haircut"),
        ("Pay rent first of every month", "Pay rent"),
        ("cut hair every 40 days", "cut hair"),
    ])
    func named(typed: String, title: String) throws {
        let p = LogicPhone(clock: TestClock(2026, 12, 11))
        let placed = try #require(p.smartAdd(typed, in: "Errands"))
        let task = try #require(p.store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.first { $0.id == placed.id })
        #expect(task.title == title)
    }

    @Test("Read alone: the weekday, for the name; none for other dates")
    func readAlone() {
        let calendar = Calendar.weekDates(in: TimeZone(identifier: "America/New_York")!)
        let today = DayKey(year: 2026, month: 12, day: 11)
        let read = RelativeDate.find(in: "cut hair first saturday every month", today: today, firstWeekday: 2, calendar: calendar)
        #expect(read?.weekday == 7)
        #expect(read?.titleWithoutDate == "cut hair", "the model reads the name without it")
        #expect(read?.named("Cut hair") == "Cut hair Saturday")
        #expect(read?.named("Cut hair on saturdays") == "Cut hair on saturdays")
        let next = RelativeDate.find(in: "dentist next thursday", today: today, firstWeekday: 2, calendar: calendar)
        #expect(next?.weekday == nil)
        #expect(next?.named("dentist") == "dentist")
    }
}
