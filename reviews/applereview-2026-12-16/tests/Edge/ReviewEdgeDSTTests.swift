//  /applereview 2026-12-16, Edge reviewer: a 9 PM alert comes at 9 PM across the DST change
//  (Mar 14 2027, New York), in a zone without DST, and far east and west.

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct ReviewEdgeDSTTests {
    private func store(_ clock: TestClock) throws -> ChecklistStore {
        let directory = FileManager.default.temporaryDirectory.appending(path: "ReviewEdgeDST-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent)!,
                              now: { [clock] in clock.now }, calendar: { [clock] in clock.calendar })
    }

    private func wallClock(_ date: Date, _ calendar: Calendar) -> String {
        let c = calendar.dateComponents([.month, .day, .hour, .minute], from: date)
        return "\(c.month!)/\(c.day!) \(c.hour!):\(String(format: "%02d", c.minute!))"
    }

    @Test("Sunday 9 PM on the DST day, a week before, and a day before come at 9 PM wall clock",
          arguments: ["America/New_York", "America/Phoenix", "Asia/Tokyo", "Pacific/Kiritimati", "Pacific/Pago_Pago"])
    func ninePMAcrossDST(zone: String) throws {
        let clock = TestClock(2027, 3, 10, timeZone: zone)   // Wed; week Mon Mar 8 – Sun Mar 14
        let s = try store(clock)
        let card = s.selectedWeek!.categories[0]
        let a = try #require(s.addTask(categoryID: card.id, title: "Sunday call", mode: .repeating))
        s.setTaskDay(categoryID: card.id, taskID: a, day: 1)  // Sunday
        s.setTaskTime(categoryID: card.id, taskID: a, time: 21 * 60, alertMinutesBefore: 0)
        let b = try #require(s.addTask(categoryID: card.id, title: "Day before", mode: .repeating))
        s.setTaskDay(categoryID: card.id, taskID: b, day: 1)
        s.setTaskTime(categoryID: card.id, taskID: b, time: 21 * 60, alertMinutesBefore: 24 * 60)
        let c = try #require(s.addTask(categoryID: card.id, title: "Half hour", mode: .repeating))
        s.setTaskDay(categoryID: card.id, taskID: c, day: 1)
        s.setTaskTime(categoryID: card.id, taskID: c, time: 21 * 60, alertMinutesBefore: 30)
        let alerts = s.timeAlerts
        for alert in alerts { print("REVIEW: \(zone) \(alert.title) -> \(wallClock(alert.moment, clock.calendar))") }
        let sunday = alerts.filter { $0.title.contains("Sunday call") }.map { wallClock($0.moment, clock.calendar) }
        #expect(sunday.contains("3/14 21:00"), "\(sunday)")
        let before = alerts.filter { $0.title.contains("Day before") }.map { wallClock($0.moment, clock.calendar) }
        #expect(before.contains("3/13 21:00"), "\(before)")
        let half = alerts.filter { $0.title.contains("Half hour") }.map { wallClock($0.moment, clock.calendar) }
        #expect(half.contains("3/14 20:30"), "\(half)")
    }
}
