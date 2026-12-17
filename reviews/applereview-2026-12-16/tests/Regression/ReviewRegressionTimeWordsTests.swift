//  /applereview 2026-12-16, regression reviewer: around fix 12 (24-hour times read as the
//  time) and the paste/Tab line splitting of fixes 8/13. Prints REVIEW lines.

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct ReviewRegressionTimeWordsTests {
    private func read(_ words: String) -> SmartAddReading {
        let clock = TestClock(2026, 12, 16)   // Wednesday
        return SmartAddReading.read(words, today: DayKey(clock.now, in: clock.calendar), firstWeekday: 2,
                                    calendar: clock.calendar, defaultMode: .carryOver)
    }

    private func log(_ words: String) -> SmartAddReading {
        let r = read(words)
        print("REVIEW: '\(words)' -> title='\(r.task.title)' time=\(String(describing: r.task.timeOfDay)) type=\(r.task.type) reads=\(r.readsAnything) found=\(String(describing: TaskTextHints.timeOfDayFound(words)))")
        return r
    }

    // MARK: fix 12 itself, still working

    @Test("24-hour times are read", arguments: [("Call mom friday 21:00", 1260), ("Train 07:15", 435), ("Gym 05:30", 330), ("Meeting 13:00", 780)])
    func twentyFour(words: String, minutes: Int) {
        #expect(log(words).task.timeOfDay == minutes)
    }

    @Test("Unchanged: \"10:30\" alone, \"at 5\" is 5 PM, \"9pm\"")
    func unchanged() {
        #expect(log("Call 10:30").task.timeOfDay == nil, "10:30 alone stays ambiguous")
        #expect(log("Call mom at 5").task.timeOfDay == 17 * 60)
        #expect(log("Call mom at 10:30").task.timeOfDay == 10 * 60 + 30)
        #expect(log("Call mom 9pm").task.timeOfDay == 21 * 60)
    }

    // MARK: things that look like times but aren't

    @Test("Not times: verses, scores and ratios keep their numbers in the name",
          arguments: ["John 3:16", "Read John 13:34", "Matthew 18:20", "score 14:12", "ratio 16:9",
                      "Run marathon in 03:45", "Watch 20:20 documentary"])
    func notTimes(words: String) {
        let r = log(words)
        #expect(r.task.timeOfDay == nil, "\(words) was read as a time \(String(describing: r.task.timeOfDay))")
        if r.readsAnything { #expect(r.task.title.contains(":"), "\(words) lost its numbers: '\(r.task.title)'") }
    }

    @Test("Two 24-hour times: neither is lost (kept as the time, or left in the name)",
          arguments: ["Shift wed 13:00-21:00", "Shift wed 13:00 - 21:00", "Call 13:00 or 15:00"])
    func twoTimes(words: String) {
        let r = log(words)
        _ = log(words.replacingOccurrences(of: "13:00", with: "1pm").replacingOccurrences(of: "21:00", with: "9pm").replacingOccurrences(of: "15:00", with: "3pm"))
        #expect(r.task.timeOfDay != nil || r.task.title.contains("13:00"), "'\(words)' -> '\(r.task.title)', no time: both times gone")
    }

    // MARK: fixes 8/13: TypedLines

    @Test("A Tab ends a line; a paste's last line is a line")
    func typedLines() {
        let t = TypedLines("Milk\tEggs")
        #expect(t?.lines == ["Milk"] && t?.rest == "Eggs")
        #expect(t?.restAsALine.lines == ["Milk", "Eggs"])
        let one = TypedLines("dentist dec 22\n")
        print("REVIEW: single pasted line with a newline -> lines=\(String(describing: one?.lines)) rest='\(one?.rest ?? "-")'")
    }
}
