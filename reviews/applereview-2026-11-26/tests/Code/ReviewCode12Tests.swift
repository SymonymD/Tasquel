//
//  ReviewCode12Tests.swift
//  TasquelTests
//
//  Pre-ship code review of 1.2, 2026-11-26: Last Week's once-a-week opening across a
//  week-start change and a flight west, Day goals on DST Sundays, Every 2 Weeks across a
//  week-start switch, Smart Add's rules on long lines, and page-name lookups never running
//  from a test store. Fixed calendars and time zones (America/New_York unless it says
//  otherwise); each test asserts what should happen.
//

import Testing
import Foundation
@testable import Tasquel

// MARK: - Helpers (copies of the private ones elsewhere)

@MainActor
private func review12Store(_ clock: TestClock) -> ChecklistStore {
    let directory = FileManager.default.temporaryDirectory.appending(path: "ReviewCode12-\(UUID().uuidString)")
    try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let defaults = UserDefaults(suiteName: "ReviewCode12-\(UUID().uuidString)")!
    return ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
}

private func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }

/// A moment by local wall-clock time in `clock`'s zone.
private func moment(_ clock: TestClock, _ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) -> Date {
    clock.calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
}

@MainActor
private func allTasks(_ store: ChecklistStore) -> [(week: DayKey, task: ChecklistTask)] {
    store.weeks.flatMap { week in week.categories.flatMap { $0.tasks.map { (week.startDay, $0) } } }
}

// MARK: - Last Week opens by itself once a week

@MainActor
struct ReviewCodeRollUpOnceTests {
    /// Last week has something to say (a one-time task left behind), and this week's
    /// roll-up has already opened by itself.
    private func storeWithRollUpTaken(_ clock: TestClock, sundayStart: Bool = false) throws -> ChecklistStore {
        let store = review12Store(clock)
        if sundayStart { store.setWeekStartsOnSunday(true) }
        let card = try #require(store.selectedWeek?.categories.first)
        _ = try #require(store.addTask(categoryID: card.id, title: "Call the plumber", mode: .oneTime))
        clock.now = clock.weeks(1, from: clock.now)
        store.navigateToDate(clock.now)
        #expect(store.takeRollUpForNewWeek() != nil, "the first open in the new week")
        #expect(store.takeRollUpForNewWeek() == nil, "once")
        return store
    }

    @Test("Changing weeks to start on Sunday midweek doesn't open Last Week by itself a second time that week")
    func noSecondRollUpAfterSwitchToSunday() throws {
        let clock = TestClock(2026, 11, 19)   // Thu, week of Mon Nov 16; then Thu Nov 26
        let store = try storeWithRollUpTaken(clock)
        store.setWeekStartsOnSunday(true)
        // The app comes back from the background (ContentView.openRollUpIfNewWeek).
        #expect(store.takeRollUpForNewWeek() == nil,
                "already opened by itself this week (lastRollUpWeek \(String(describing: store.lastRollUpWeek)) wasn't moved with the weeks)")
    }

    @Test("Changing weeks to start on Monday midweek doesn't open Last Week by itself a second time that week")
    func noSecondRollUpAfterSwitchToMonday() throws {
        let clock = TestClock(2026, 11, 19)
        let store = try storeWithRollUpTaken(clock, sundayStart: true)
        store.setWeekStartsOnSunday(false)
        #expect(store.takeRollUpForNewWeek() == nil,
                "already opened by itself this week (lastRollUpWeek \(String(describing: store.lastRollUpWeek)) wasn't moved with the weeks)")
    }

    @Test("Flying west across Monday midnight and back doesn't reopen Last Week (it's an earlier week there)")
    func noRollUpAfterFlyingWestAndBack() throws {
        let clock = TestClock(2026, 11, 25)          // Wed, week of Nov 23
        let store = review12Store(clock)
        let card = try #require(store.selectedWeek?.categories.first)
        _ = try #require(store.addTask(categoryID: card.id, title: "Call the plumber", mode: .oneTime))
        clock.now = moment(clock, 2026, 11, 30, 1)   // 1 AM Monday in New York: a new week
        store.navigateToDate(clock.now)
        #expect(store.takeRollUpForNewWeek() != nil, "the first open in the new week")
        // Los Angeles: 10 PM Sunday, the week before.
        clock.calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        store.navigateToDate(clock.now)
        #expect(store.takeRollUpForNewWeek() == nil, "an earlier week than the one it last opened in")
        // Back in New York: the week it already opened in.
        clock.calendar.timeZone = TimeZone(identifier: "America/New_York")!
        clock.now = moment(clock, 2026, 11, 30, 9)
        store.navigateToDate(clock.now)
        #expect(store.takeRollUpForNewWeek() == nil, "already opened by itself this week")
    }
}

// MARK: - Day goals on DST Sundays

@MainActor
struct ReviewCodeDayGoalDSTTests {
    /// Each zone's DST Sundays (and a plain Sunday in Tokyo), at the hours around midnight.
    static let cases: [(zone: String, sunday: DayKey)] = [
        ("America/New_York", day(2026, 3, 8)), ("America/New_York", day(2026, 11, 1)),
        ("America/New_York", day(2027, 3, 14)), ("America/New_York", day(2027, 11, 7)),
        // Midnight doesn't happen on Sept 6 in Santiago (00:00 → 01:00); Apr 5 starts at 00:00 after a repeated 23:00.
        ("America/Santiago", day(2026, 9, 6)), ("America/Santiago", day(2026, 4, 5)),
        ("Asia/Tokyo", day(2026, 11, 1)),
    ]

    @Test("+ on a Day goal on a DST Sunday logs Sunday, and the closed card says today's amount", arguments: [0, 1, 12, 23])
    func dayGoalOnDSTSunday(hour: Int) throws {
        for (zone, sunday) in Self.cases {
            let clock = TestClock(sunday.year, sunday.month, sunday.day, hour: 12, timeZone: zone)
            clock.now = moment(clock, sunday.year, sunday.month, sunday.day, hour, 30)
            #expect(DayKey(clock.now, in: clock.calendar) == sunday, "\(zone) \(sunday) \(hour):30 is that Sunday")
            let store = review12Store(clock)
            let card = try #require(store.selectedWeek?.categories.first)
            #expect(store.selectedWeek?.startDay == sunday.adding(days: -6), "\(zone): the week of the Monday before")
            let id = try #require(store.addTask(categoryID: card.id, title: "Water", mode: .repeating, type: .goal))
            store.setGoalTarget(categoryID: card.id, taskID: id, target: 8)
            store.setGoalStep(categoryID: card.id, taskID: id, step: nil, period: .day)
            store.logGoal(categoryID: card.id, taskID: id, amount: 1)
            let task = try #require(store.viewedTask(card.id, id))
            #expect(task.goalDayProgress?[0] == 1, "\(zone) \(sunday) \(hour):30: logged on Sunday (index 0), got \(String(describing: task.goalDayProgress))")
            #expect(task.goalShownFraction(today: store.currentDay, calendar: clock.calendar) == "1/8 today", "\(zone) \(sunday) \(hour):30")
            // Sunday is the week's last day here; set up on it, only it counts.
            #expect(task.goalOpenWeekdays == [1], "\(zone): set up on the week's last day")
        }
    }
}

// MARK: - Every 2 Weeks across a week-start switch

@MainActor
struct ReviewCodeEveryTwoWeeksSwitchTests {
    @Test("Every other Thursday, one-time, then weeks start on Sunday (on a Sunday): the next one is in its date's Sunday week")
    func everyOtherThursdayAcrossSwitch() throws {
        let clock = TestClock(2026, 11, 23)       // Mon, weeks from Monday
        let store = review12Store(clock)
        let card = try #require(store.selectedWeek?.categories.first)
        let id = try #require(store.addTask(categoryID: card.id, title: "Bridge club", mode: .oneTime))
        store.setTaskDate(categoryID: card.id, taskID: id, lastDay: day(2026, 12, 3), repeats: .everyTwoWeeks)
        #expect(allTasks(store).filter { $0.task.title == "Bridge club" }.map(\.week) == [day(2026, 11, 30)], "in its date's week")

        clock.now = moment(clock, 2026, 11, 29, 12)   // Sunday: the switch moves weeks 6 days on
        store.navigateToDate(clock.now)
        store.setWeekStartsOnSunday(true)
        let afterSwitch = allTasks(store).filter { $0.task.title == "Bridge club" }
        #expect(afterSwitch.map(\.week) == [day(2026, 11, 29)], "still in the week holding Dec 3: \(afterSwitch.map(\.week))")
        #expect(afterSwitch.first?.task.expiresOn == day(2026, 12, 3))
        #expect(afterSwitch.first?.task.dayOfWeek == 5, "on Thursday")

        clock.now = moment(clock, 2026, 12, 4, 9)     // the day after
        store.navigateToDate(clock.now)
        store.removeExpiredTasks()
        let after = allTasks(store).filter { $0.task.title == "Bridge club" }
        let next = after.filter { $0.task.dateRepeat == .everyTwoWeeks }
        #expect(next.map(\.week) == [day(2026, 12, 13)], "the next one in Dec 17's Sunday week: \(after.map { ($0.week, $0.task.expiresOn) })")
        #expect(next.first?.task.expiresOn == day(2026, 12, 17))
        #expect(next.first?.task.dayOfWeek == 5)
        #expect(!after.contains { $0.week == day(2026, 12, 6) }, "not the week between")
    }
}

// MARK: - Smart Add's rules on long lines

@MainActor
struct ReviewCodeSmartAddSpeedTests {
    /// About 500 characters each: a long pasted line. (At 3,000 the "a-a-a-…" one takes
    /// ~1.8 s on a loaded simulator, roughly quadratic; nobody types that.)
    static let lines: [String] = [
        String(repeating: "a-", count: 250) + "s 5 a day",
        "Read 1" + String(repeating: ",000", count: 120) + " pages a week",
        String(repeating: "every other ", count: 40) + "tuesday",
        String(repeating: "on the 1st ", count: 45) + "of every month",
        String(repeating: "9 ", count: 250) + "times a week",
        "Dentist " + String(repeating: "12/9 ", count: 100),
        String(repeating: "run 3 miles ", count: 40) + "no more than 4 hours",
        String(repeating: "x", count: 500) + " tomorrow",
        String(repeating: "pay the electric bill ", count: 22) + "dec 29th",
        String(repeating: "10am ", count: 100) + "by friday",
    ]

    @Test("Return's check and the rules finish quickly on a long pasted line (they run on the main thread)",
          arguments: lines.indices)
    func longLineIsQuick(index: Int) {
        let text = Self.lines[index]
        let clock = TestClock(2026, 11, 26)
        let today = day(2026, 11, 26)
        // The spell checker's first use loads it (seconds on a busy Mac): not what's timed.
        _ = AppleIntelligenceTaskParser.correctingTypos("every other tuesday wensday tomorow")
        let started = ContinuousClock.now
        let corrected = AppleIntelligenceTaskParser.correctingTypos(text)
        _ = TaskTextHints.holdsDayOrDate(corrected, today: today, earliest: today, firstWeekday: 2, calendar: clock.calendar)
        let relative = RelativeDate.find(in: corrected, today: today, firstWeekday: 2, calendar: clock.calendar)
        let typed = TypedDate.withRepeat(TypedDate.find(in: corrected, earliest: today, today: today, calendar: clock.calendar),
                                         in: corrected, earliest: today, today: today)
        let words = relative?.titleWithoutDate ?? typed?.titleWithoutDate ?? corrected
        _ = TaskTextHints.refine(ParsedTask(title: words), from: words)
        let elapsed = ContinuousClock.now - started
        print("REVIEW smart add line \(index) (\(text.count) chars): \(elapsed)")
        #expect(elapsed < .seconds(2), "line \(index) (\(text.count) chars) took \(elapsed)")
    }
}

// MARK: - Page-name lookups

@MainActor
struct ReviewCodeLinkLookupTests {
    @Test("A store made for tests (or throwaway data) has no page namer: a link alone never starts a lookup")
    func testStoreNeverLooksUp() throws {
        let clock = TestClock(2026, 11, 26)
        let store = review12Store(clock)
        #expect(store.linkNamer == nil)
        let card = try #require(store.selectedWeek?.categories.first)
        let link = URL(string: "https://open.spotify.com/track/4PTG3Z")!
        let id = try #require(store.addTask(categoryID: card.id, title: TaskLink.siteName(link), mode: .carryOver))
        store.setTaskLink(categoryID: card.id, taskID: id, link: link)
        #expect(store.pageNameLookup == nil, "no request")
        #expect(store.viewedTask(card.id, id)?.title == "Spotify")
    }

    @Test("A page name that comes after the task was renamed leaves the new name alone")
    func renamedMeanwhileKeepsItsName() throws {
        let clock = TestClock(2026, 11, 26)
        let store = review12Store(clock)
        let card = try #require(store.selectedWeek?.categories.first)
        let link = URL(string: "https://open.spotify.com/track/4PTG3Z")!
        let id = try #require(store.addTask(categoryID: card.id, title: "Spotify", mode: .carryOver))
        store.setTaskLink(categoryID: card.id, taskID: id, link: link)
        store.renameTask(categoryID: card.id, taskID: id, newTitle: "Gym song")
        store.takePageName("Never Gonna Give You Up", taskID: id, link: link)
        #expect(store.viewedTask(card.id, id)?.title == "Gym song")
    }
}

// MARK: - Smart Add's rules on words that change length when lowercased

@MainActor
struct ReviewCodeSmartAddUnicodeTests {
    /// "İ" lowercases to two scalars, "ß" uppercases to two, emoji and combining marks are
    /// several: a range found in the lowercased words used on the typed ones would cut in
    /// the wrong place, or trap.
    static let lines: [String] = [
        "İstanbul trip 3 hrs next Thursday", "İİİİ read 20 pages a day by friday", "STRAẞE 5 km every other tuesday",
        "Café ☕️ 2 cups a day", "🎄 Christmas list dec 25 every year", "Ödev 12/9", "ﬁle taxes by the 15th of every month",
        "Pay İŞ bill dec 29th", "Run 3 miles 🏃🏽‍♀️ no more than 4 hours", "e\u{301}e\u{301} 150 g tomorrow",
        "İ 2h 30m a day weekdays", "Gym Mon Wed Fri İ", "Ⅻ in two weeks", "Water 8 glasses a day İ every day at 7 AM",
    ]

    @Test("Smart Add's rules read words with İ, ẞ, emoji and accents without cutting them", arguments: lines)
    func unicodeWords(text: String) {
        let clock = TestClock(2026, 11, 26)
        let today = day(2026, 11, 26)
        let corrected = AppleIntelligenceTaskParser.correctingTypos(text)
        _ = TaskTextHints.holdsDayOrDate(corrected, today: today, earliest: today, firstWeekday: 2, calendar: clock.calendar)
        let relative = RelativeDate.find(in: corrected, today: today, firstWeekday: 2, calendar: clock.calendar)
        let typed = TypedDate.withRepeat(TypedDate.find(in: corrected, earliest: today, today: today, calendar: clock.calendar),
                                         in: corrected, earliest: today, today: today)
        let words = relative?.titleWithoutDate ?? typed?.titleWithoutDate ?? corrected
        let parsed = TaskTextHints.refine(ParsedTask(title: words), from: words)
        print("REVIEW unicode '\(text)' → '\(parsed.title)' date \(String(describing: relative?.day ?? typed?.day))")
        #expect(!parsed.title.isEmpty, "\(text)")
        // The name keeps the typed letters it started with (nothing cut mid-character).
        for mark in ["İ", "ẞ", "☕️", "🎄", "Ö", "ﬁ", "🏃🏽‍♀️", "e\u{301}", "Ⅻ"] where text.contains(mark) {
            #expect(parsed.title.contains(mark) || words.contains(mark), "\(text) → \(parsed.title)")
        }
    }
}
