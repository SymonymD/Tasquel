//
//  HolidayEndTests.swift
//  TasquelTests
//
//  1.3 step 6, the user's V1.3 item "Set holiday animations to end day after holiday, not run
//  all week": in the current week, the mark's holiday look and the character stop the day
//  after the holiday (Thanksgiving's Friday, Dec 26, Jan 2). A week paged to keeps the week
//  rule.
//

import Testing
import Foundation
@testable import Tasquel

struct HolidayEndTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }()
    private let monday = 2

    private func d(_ year: Int, _ month: Int, _ day: Int) -> DayKey { DayKey(year: year, month: month, day: day) }
    private func mark(week: DayKey, today: DayKey, region: String = "US") -> HolidayMark? {
        HolidayMark.of(week, firstWeekday: monday, calendar: calendar, region: region, today: today)
    }
    private func cameo(today: DayKey, region: String = "US") -> CameoKind? {
        CameoKind.of(today, firstWeekday: monday, calendar: calendar, region: region, today: today)
    }

    @Test("Thanksgiving (Thu Nov 26, 2026): through Friday, then nothing for the rest of the week")
    func thanksgiving() {
        let week = d(2026, 11, 23)
        #expect(mark(week: week, today: d(2026, 11, 23)) == .thanksgiving)
        #expect(mark(week: week, today: d(2026, 11, 27)) == .thanksgiving, "the day after")
        #expect(mark(week: week, today: d(2026, 11, 28)) == nil)
        #expect(mark(week: week, today: d(2026, 11, 29)) == nil)
        #expect(cameo(today: d(2026, 11, 27)) == .turkey)
        #expect(cameo(today: d(2026, 11, 28)) == nil)
    }

    @Test("Canada's (Mon Oct 12, 2026): through Tuesday")
    func canada() {
        let week = d(2026, 10, 12)
        #expect(mark(week: week, today: d(2026, 10, 13), region: "CA") == .thanksgiving)
        #expect(mark(week: week, today: d(2026, 10, 14), region: "CA") == nil)
    }

    @Test("Christmas lights through Dec 26, then confetti from New Year's Eve's week through Jan 2")
    func christmasAndNewYear() {
        #expect(mark(week: d(2026, 12, 14), today: d(2026, 12, 20)) == .holidaySeason, "the week before")
        #expect(mark(week: d(2026, 12, 21), today: d(2026, 12, 26)) == .holidaySeason)
        #expect(mark(week: d(2026, 12, 21), today: d(2026, 12, 27)) == nil)
        #expect(cameo(today: d(2026, 12, 26)) == .raccoon)
        #expect(cameo(today: d(2026, 12, 27)) == nil)
        #expect(mark(week: d(2026, 12, 28), today: d(2027, 1, 2)) == .newYear)
        #expect(mark(week: d(2026, 12, 28), today: d(2027, 1, 3)) == nil)
    }

    @Test("A week paged to, ahead or back, keeps the week rule")
    func otherWeeksKeepTheWeekRule() {
        #expect(mark(week: d(2026, 11, 23), today: d(2026, 12, 2)) == .thanksgiving, "looked back at")
        #expect(mark(week: d(2026, 12, 21), today: d(2026, 12, 2)) == .holidaySeason, "looked ahead at")
        #expect(mark(week: d(2026, 12, 28), today: d(2026, 12, 27)) == .newYear, "next week, from Christmas's Sunday")
    }
}
