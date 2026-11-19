import Testing
import Foundation
@testable import Tasquel

/// The holidays' characters by the mark (`HolidayCameo`): which week is whose.
struct HolidayCameoTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }

    @Test("Christmas week is the week holding December 25, by the week start, and never reaches into January")
    func christmasWeek() {
        // 2026: Christmas is a Friday.
        let monday = 2, sunday = 1
        for day in 21...27 { #expect(Christmas.isWeek(of: DayKey(year: 2026, month: 12, day: day), firstWeekday: monday, calendar: calendar)) }
        #expect(!Christmas.isWeek(of: DayKey(year: 2026, month: 12, day: 20), firstWeekday: monday, calendar: calendar))
        #expect(!Christmas.isWeek(of: DayKey(year: 2026, month: 12, day: 28), firstWeekday: monday, calendar: calendar))
        #expect(Christmas.isWeek(of: DayKey(year: 2026, month: 12, day: 20), firstWeekday: sunday, calendar: calendar), "weeks from Sunday")
        #expect(!Christmas.isWeek(of: DayKey(year: 2026, month: 12, day: 27), firstWeekday: sunday, calendar: calendar))
        // 2028: Christmas is a Monday, so its Monday week ends on the 31st.
        #expect(Christmas.isWeek(of: DayKey(year: 2028, month: 12, day: 31), firstWeekday: monday, calendar: calendar))
        #expect(!Christmas.isWeek(of: DayKey(year: 2029, month: 1, day: 1), firstWeekday: monday, calendar: calendar))
        #expect(!Christmas.isWeek(of: DayKey(year: 2028, month: 12, day: 24), firstWeekday: monday, calendar: calendar))
    }

    @Test("Each character's run is short, and its week isn't the other's")
    func characters() {
        #expect(CameoKind.turkey.duration == 2.5)
        #expect(CameoKind.raccoon.duration == 3.7, "the raccoon's longest run, which What's New waits for")
        #expect(CameoRun(kind: .raccoon, raccoon: .back).duration == 2.7)
        #expect(CameoRun(kind: .turkey).duration == 2.5)
        for year in 2026...2035 {
            guard let thanksgiving = Thanksgiving.day(in: year, region: "US") else { continue }
            #expect(!Christmas.isWeek(of: thanksgiving, firstWeekday: 2, calendar: calendar), "\(year)")
        }
    }

    @Test("The raccoon goes a new way each time, behind the title only where there's room")
    func raccoonRuns() {
        for last in RaccoonDrawing.Run.allCases {
            for _ in 0..<20 {
                #expect(CameoRun.nextRaccoonRun(after: last, titleRoom: true) != last)
                #expect(CameoRun.nextRaccoonRun(after: last, titleRoom: false) != .title)
            }
        }
        // Every way comes up.
        let picked = Set((0..<60).map { _ in CameoRun.nextRaccoonRun(after: nil, titleRoom: true) })
        #expect(picked == Set(RaccoonDrawing.Run.allCases))
        // A 17 Pro's title starts ~116pt in, the raccoon out at 70: room. A title filling the
        // row (large text) starts at 56: none.
        #expect(RaccoonDrawing.hasRoom(titleStart: 116, outX: 70))
        #expect(!RaccoonDrawing.hasRoom(titleStart: 56, outX: 70))
    }
}
