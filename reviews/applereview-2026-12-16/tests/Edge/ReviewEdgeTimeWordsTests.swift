//  /applereview 2026-12-16, Edge reviewer: 24-hour times and decimal commas as people in
//  24-hour, comma-decimal regions type them.

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct ReviewEdgeTimeWordsTests {
    private func read(_ words: String) -> SmartAddReading {
        let clock = TestClock(2026, 12, 16)   // Wednesday
        return SmartAddReading.read(words, today: DayKey(clock.now, in: clock.calendar), firstWeekday: 2,
                                    calendar: clock.calendar, defaultMode: .carryOver)
    }

    @Test("A 24-hour time is read as the time, not left in the name",
          arguments: ["Call mom friday 21:00", "Dentist friday 14:30", "Train 07:15"])
    func twentyFourHour(words: String) {
        let expected: [String: Int] = ["Call mom friday 21:00": 1260, "Dentist friday 14:30": 870, "Train 07:15": 435]
        let minutes = expected[words]!
        let r = read(words)
        print("REVIEW: '\(words)' -> title='\(r.task.title)' time=\(String(describing: r.task.timeOfDay)) kind=\(r.kind) reads=\(r.readsAnything) rules='\(SmartAddReading.rulesTask(words).title)' \(SmartAddReading.rulesTask(words).type)")
        #expect(r.task.timeOfDay == minutes, "\(words): \(String(describing: r.task.timeOfDay))")
        #expect(!r.task.title.contains(":"), "\(r.task.title)")
    }

    @Test("Already read: \"at 21:00\" and \"9pm\"")
    func atTimes() {
        #expect(read("Call mom friday at 21:00").task.timeOfDay == 21 * 60)
        #expect(read("Call mom friday 9pm").task.timeOfDay == 21 * 60)
    }

    @Test("A decimal comma amount")
    func decimalComma() {
        let r = read("Run 2,5 km a week")
        print("REVIEW: 'Run 2,5 km a week' -> type=\(r.task.type) title='\(r.task.title)' target=\(String(describing: r.task.goalTarget))")
        let dot = read("Run 2.5 km a week")
        print("REVIEW: 'Run 2.5 km a week' -> type=\(dot.task.type) title='\(dot.task.title)' target=\(String(describing: dot.task.goalTarget))")
    }
}
