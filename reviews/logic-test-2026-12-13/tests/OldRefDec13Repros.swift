import Testing
import Foundation
@testable import Tasquel

/// Repros of this run's causes that need nothing new since 9d62b7b, so they run on both
/// 9d62b7b (the Dec 12 logic test's fixes) and 07e3f59 (today): new or already there.
/// Only the older harness calls (LogicTestHarness, Dec 12, 1.3 and 1.3 Late).
@MainActor
struct OldRefDec13Repros {
    static let zone = "America/Chicago"
    static func work(_ p: LogicPhone) {
        if !p.hasCard("Work") { p.store.addCategory(name: "Work", symbol: "briefcase") }
    }

    /// K2 in Hana's shape: Carry Over date repeats in one card, lived day by day.
    @Test("OldRef K2: Hana's shifts and union meeting, day by day for two weeks, order kept")
    func k2Order() {
        let p = LogicPhone(clock: TestClock(2100, 2, 1, hour: 12, timeZone: Self.zone))
        Self.work(p)
        _ = p.smartAdd("shift every 3 days", in: "Work")
        _ = p.smartAdd("union meeting 1st and 3rd wednesday", in: "Work")
        _ = p.smartAdd("night shift every 4 days", in: "Work")
        for _ in 0..<20 {
            p.pass(days: 1)
            for t in p.tasks("Work") where t.title.lowercased().hasPrefix("shift") && !t.isCompleted && t.expiresOn == p.today {
                p.store.toggleTask(categoryID: p.cardID("Work"), taskID: t.id)
            }
            p.checkEvery("K2 \(p.today)")
        }
    }

    /// H1: a next one placed a week early, carried into its date's week, has no day.
    @Test("OldRef H1: a shift dated in this week has its date's weekday as its day")
    func h1DayOfDatedCopy() {
        let p = LogicPhone(clock: TestClock(2100, 2, 1, hour: 12, timeZone: Self.zone))
        Self.work(p)
        _ = p.smartAdd("shift every 3 days", in: "Work")
        for _ in 0..<21 {
            p.pass(days: 1)
            for t in p.tasks("Work") where t.title.lowercased().hasPrefix("shift") && !t.isCompleted && t.expiresOn == p.today {
                p.store.toggleTask(categoryID: p.cardID("Work"), taskID: t.id)
            }
        }
        let start = p.week.startDay, end = start.adding(days: 6)
        for t in p.tasks("Work") where t.title.lowercased().hasPrefix("shift") {
            guard let d = t.expiresOn, d >= start, d <= end else { continue }
            let weekday = p.clock.calendar.component(.weekday, from: d.date(in: p.clock.calendar))
            #expect(t.dayOfWeek == weekday, "“\(t.title)” dated \(d) in its own week has day \(t.dayOfWeek.map(String.init) ?? "none"), not \(weekday)")
        }
    }

    /// F5: a Friday 6 PM task given a later week's date, then Remove Date.
    @Test("OldRef F5: Friday 6 PM, a later date, then Remove Date: one alert or its day back")
    func f5RemoveDate() {
        let p = LogicPhone(clock: TestClock(2099, 10, 1, timeZone: "America/Denver"))
        _ = p.addTyped("Call grandma", in: "Errands", day: 6, time: 18 * 60)
        p.setDate("Call grandma", in: "Errands", DayKey(year: 2099, month: 10, day: 30))
        p.setDate("Call grandma", in: "Errands", nil)
        let g = p.find("Call grandma", in: "Errands")
        let days = p.store.timeAlerts.filter { $0.title == "Call grandma" }.map(\.day)
        #expect(g?.dayOfWeek == 6 || days.count <= 1, "after Remove Date: day \(g?.dayOfWeek.map(String.init) ?? "none"), alerts \(days)")
    }

    /// A4: "invoice acme 2 weeks from friday".
    @Test("OldRef A4: “invoice acme 2 weeks from friday” is Invoice acme on the Friday two weeks on")
    func a4TwoWeeksFromFriday() {
        let p = LogicPhone(clock: TestClock(2099, 11, 30, timeZone: "America/New_York"))
        let placed = p.smartAdd("invoice acme 2 weeks from friday", in: "Errands")
        let t = placed.flatMap { id in p.store.weeks.flatMap(\.categories).flatMap(\.tasks).first { $0.id == id.id } }
        #expect(t?.title.lowercased() == "invoice acme" && t?.expiresOn == DayKey(year: 2099, month: 12, day: 18),  // typed case kept, as fix 8 checks
                "became “\(t?.title ?? "-")” dated \(t?.expiresOn?.description ?? "-")")
    }
}
