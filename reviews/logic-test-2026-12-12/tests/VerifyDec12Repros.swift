//
//  VerifyDec12Repros.swift: repros written while verifying the 2026-12-12 logic test.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct VerifyDec12Repros {
    /// Found by Lena's Dec 10 file in the baseline (her two-a-month scouts), not specific to two
    /// a month: on a Sunday the switch to Sunday weeks moves every week six days on, and a saved
    /// later week's untouched carried copy of a task dated that Monday stays, past its date.
    @Test("Repro: Sunday weeks on a Sunday leave a carried copy in a saved week after its date")
    func sundaySwitchLeavesACopyPastItsDate() {
        let phone = LogicPhone(clock: TestClock(2099, 10, 1, timeZone: "America/Chicago"))
        phone.store.addCategory(name: "Kids", symbol: "star")
        _ = phone.smartAdd("pay piano teacher nov 23 every month", in: "Kids")
        for _ in 0..<44 { _ = phone.pass(days: 1) }   // Sat Nov 14
        for ahead in [1, 2] {                          // two weeks saved ahead
            phone.view(weeksAhead: ahead)
            _ = phone.addTyped("plan \(ahead)", in: "Kids")
        }
        phone.viewToday()
        _ = phone.pass(days: 1)                        // Sun Nov 15
        phone.setSundayWeeks(true)
        let late = phone.store.weeks.filter { $0.startDay == phone.day(2099, 11, 29) }
            .flatMap(\.categories).flatMap(\.tasks).filter { $0.title.hasPrefix("pay piano") && ($0.expiresOn ?? .init(year: 3000, month: 1, day: 1)) < phone.day(2099, 11, 29) }
        #expect(late.isEmpty, "the week of Nov 29 still holds the Nov 23 copy: \(late.map { "\($0.title)@\($0.expiresOn!)" })")
    }

    /// Desmond's "property tax due dec 10 every year" (passed Dec 10, fails from Dec 11 on): the
    /// system's date detector reads "due <date>" as a span from the real now, and finds nothing
    /// once that day has gone by in the real calendar.
    @Test("Repro: “due <date>” isn't read once the date has gone by in real time")
    func dueDateReadByTheRealClock() {
        let phone = LogicPhone(clock: TestClock(2099, 1, 2))
        phone.store.addCategory(name: "Bills", symbol: "dollarsign.circle")
        let gone = Calendar(identifier: .gregorian).date(byAdding: .day, value: -2, to: Date())!
        let words = gone.formatted(.dateTime.month(.abbreviated).day().locale(Locale(identifier: "en_US")))
        let placed = phone.pressReturn("property tax due \(words.lowercased())", in: "Bills")
        let t = placed.flatMap { p in phone.store.weeks.first { $0.startDay == p.weekStart }?.categories.flatMap(\.tasks).first { $0.id == p.id } }
        #expect(t?.expiresOn != nil, "“property tax due \(words.lowercased())” got no date: “\(t?.title ?? "-")”")
    }
}
