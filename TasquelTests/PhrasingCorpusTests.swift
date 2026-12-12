//
//  PhrasingCorpusTests.swift
//  TasquelTests
//
//  A phrasing test's fast half (2026-12-06, `reviews/phrasing-test-2026-12-06-cancel-links/`):
//  every phrase through Smart Add as the add row adds it with nothing picked and the rules
//  alone (`LogicPhone.smartAdd`, a copy of `smartAdd` and `finishSmartAdd`), each on a fresh
//  phone, with what was made written as JSON lines. The screen's half,
//  `PhrasingProbeUITests`, takes ~15 s a phrase; this takes a second or two for all of them,
//  with today fixed. Skipped unless given the files:
//    TEST_RUNNER_PHRASINGS_IN=<phrases.json> TEST_RUNNER_PHRASINGS_OUT=<out.jsonl> \
//    [TEST_RUNNER_PHRASINGS_TODAY=2026-12-06] xcodebuild test … -only-testing:TasquelTests/PhrasingCorpusTests
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct PhrasingCorpusTests {
    @Test("Each phrase, through Smart Add's rules", .enabled(if: ProcessInfo.processInfo.environment["PHRASINGS_IN"] != nil))
    func phrasings() throws {
        let environment = ProcessInfo.processInfo.environment
        let input = try #require(environment["PHRASINGS_IN"])
        let output = try #require(environment["PHRASINGS_OUT"])
        let today = (environment["PHRASINGS_TODAY"] ?? "2026-12-06").split(separator: "-").compactMap { Int($0) }
        try #require(today.count == 3)
        let phrases = try JSONDecoder().decode([String].self, from: Data(contentsOf: URL(fileURLWithPath: input)))
        var lines = Data()
        for phrase in phrases {
            // Late afternoon, as the screen's run was.
            let phone = LogicPhone(clock: TestClock(today[0], today[1], today[2], hour: 17))
            phone.store.addCategory(name: "Inbox", symbol: "tray")
            let thisWeek = phone.week.startDay
            var result: [String: Any] = ["typed": phrase]
            if let placed = phone.smartAdd(phrase, in: "Inbox"),
               let task = phone.store.weeks.first(where: { $0.startDay == placed.weekStart })?
                .categories.flatMap(\.tasks).first(where: { $0.id == placed.id }) {
                result["title"] = task.title
                result["type"] = "\(task.taskType)"
                result["mode"] = "\(task.mode)"
                result["weeksAhead"] = (placed.weekStart.date(in: phone.store.calendar).timeIntervalSince(
                    thisWeek.date(in: phone.store.calendar)) / (7 * 86_400)).rounded()
                if let day = task.dayOfWeek { result["day"] = day }
                if let last = task.expiresOn { result["lastDay"] = Self.text(last) }
                if task.expiresWithWeek { result["lastDayIsWeek"] = true }
                if let repeats = task.dateRepeat { result["dateRepeat"] = "\(repeats)" }
                if let week = task.dateRepeatWeek { result["dateRepeatWeek"] = week }
                if task.dateRepeat != nil, let day = task.dateRepeatDay { result["dateRepeatDay"] = day }
                if let offer = task.offeredDate {
                    result["offered"] = Self.text(offer.day) + (offer.repeats.map { " \($0)" } ?? "")
                        + (offer.isDeadline ? " deadline" : "")
                }
                if let link = task.link {
                    result["link"] = CancelLink.service(for: link)?.name ?? link.absoluteString
                }
                if task.offersCancelLink { result["offersCancelLink"] = true }
                if task.taskType == .goal {
                    result["goal"] = "\(task.goalTarget.map { GoalNumber.fieldText($0, locale: Locale(identifier: "en_US")) } ?? "-") \(task.goalUnit ?? "")"
                        .trimmingCharacters(in: .whitespaces)
                }
                if let time = task.timeOfDay { result["time"] = String(format: "%d:%02d", time / 60, time % 60) }
            } else {
                result["error"] = "nothing added"
            }
            lines.append(try JSONSerialization.data(withJSONObject: result, options: [.sortedKeys]))
            lines.append(0x0A)
        }
        try lines.write(to: URL(fileURLWithPath: output))
    }

    private static func text(_ day: DayKey) -> String { String(format: "%04d-%02d-%02d", day.year, day.month, day.day) }
}
