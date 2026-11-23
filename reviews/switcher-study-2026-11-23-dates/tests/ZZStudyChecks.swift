import Testing
import Foundation
@testable import Tasquel

@MainActor
private func studyStore(clock: TestClock) -> ChecklistStore {
    let directory = FileManager.default.temporaryDirectory.appending(path: "ZZStudy-\(UUID().uuidString)")
    try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let defaults = UserDefaults(suiteName: "ZZStudy-\(UUID().uuidString)")!
    return ChecklistStore(directory: directory, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
}

@MainActor
struct ZZStudyChecks {
    @Test("A date that runs out mid-week, with the app opened the day after, reaches next week's roll-up")
    func ranOutMidWeekOpenedDaily() throws {
        let clock = TestClock(2099, 3, 4)   // a Wednesday
        let store = studyStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        let roadmap = try #require(store.addTask(categoryID: card.id, title: "Draft the roadmap", mode: .carryOver))
        store.setTaskDate(categoryID: card.id, taskID: roadmap, lastDay: DayKey(year: 2099, month: 3, day: 5))  // Thursday
        // Opened on Friday, as on a phone used daily.
        clock.now = clock.calendar.date(byAdding: .day, value: 2, to: clock.now)!
        store.navigateToDate(clock.now)
        store.removeExpiredTasks()
        let stillThere = store.weeks.flatMap { $0.categories.flatMap(\.tasks) }.contains { $0.id == roadmap }
        print("STUDY ranOut: saved anywhere after Friday open = \(stillThere)")
        clock.now = clock.weeks(1, from: clock.now)
        store.navigateToDate(clock.now)
        let rollUp = store.weekRollUp()
        print("STUDY ranOut: leftBehind = \(rollUp?.leftBehind.map(\.task.title) ?? []), ranOut has it = \(rollUp?.ranOut.contains(roadmap) ?? false)")
        #expect(rollUp?.leftBehind.contains { $0.task.id == roadmap } == true)
    }

    @Test("Dump: what the rules make of the testers' phrases")
    func dumpPhrases() async throws {
        let clock = TestClock(2026, 12, 2)
        let store = studyStore(clock: clock)
        let today = store.currentDay
        let phrases = [
            "Remind me to call the pharmacy on Wednesday", "Doctor appointment on the 14th at 10:30", "Bridge club every other Thursday",
            "Take out the recycling every Monday night", "Grandson's birthday December 19th", "Water the poinsettia every three days",
            "Pay the electric bill by the 20th", "Church bake sale next Saturday", "Get the car serviced in a month",
            "Call my sister the day after tomorrow", "Hair cut appointment Friday at 2", "Remind me to send the Christmas cards on December 10th",
            "Call the plumber on wensday", "Buy stamps tomorow", "Library books due thurs day", "Remind me to pick up my prescription tomorrow at 3pm",
            "Board deck due next Fri", "Call donor tmrw 3pm", "Budget review every other Tuesday", "Submit grant Dec 15", "Renew insurance in 3 weeks",
            "Payroll every 2nd Friday", "Quarterly report end of month", "Follow up with Sam in a few days", "Inbox zero every weekday",
            "Dentist 12/9 at 2", "Expense report eow", "Prep agenda for mon mtg", "Book flights nxt wk", "Pick up dry cleaning sat",
            "Pay Amex on the 20th", "Grant report due Friday", "Call board chair Thu",
            "mow smith yd thurs", "invoice 12/5", "order 40 bags mulch wed", "est 22 oak st fri", "call supplier mon am",
            "fix trailer light this wknd", "aeration jobs 2wks", "renew truck reg by 12/31", "henderson job 3 days", "leaf cleanup sat 8am",
            "bid on park contract by the 15th", "pick up 3 yds topsoil", "seed 5000 sqft lot 7 tues", "start johnson patio next week",
            "start johnson patio next monday", "mow patel every thurs", "check irrigation every other mon",
        ]
        var lines: [String] = []
        for text in phrases {
            let relative = RelativeDate.find(in: text, today: today, firstWeekday: store.firstWeekday, calendar: store.calendar)
            let typed = relative == nil ? TypedDate.withRepeat(TypedDate.find(in: text, earliest: today, today: today, calendar: store.calendar),
                                                                in: text, earliest: today, today: today) : nil
            let words = relative?.titleWithoutDate ?? typed?.titleWithoutDate ?? text
            let parsed = try? await AppleIntelligenceTaskParser.parse(words) { ParsedTask(title: $0) }
            let p = parsed ?? TaskTextHints.refine(ParsedTask(title: words), from: words)
            let day = TaskTextHints.relativeDay(text, today: today, calendar: store.calendar)
            lines.append("\(text) => title=\"\(p.title)\" type=\(p.type) mode=\(p.mode) day=\(p.day.map(String.init) ?? "-") relDay=\(day.map(String.init) ?? "-") goal=\(p.goalTarget.map { "\($0)" } ?? "-")\(p.goalUnit.isEmpty ? "" : " \(p.goalUnit)") relative=\(relative.map { "\($0.day)\($0.isWholeWeek ? " week" : "")" } ?? "-") typed=\(typed.map { "\($0.day) \($0.phrase)\($0.repeats.map { " \($0)" } ?? "")" } ?? "-") saysMode=\(TaskTextHints.saysMode(words))")
        }
        try lines.joined(separator: "\n").write(toFile: "<scratchpad>/switcher-study-2026-11-23-dates/phrases.txt", atomically: true, encoding: .utf8)
        print("STUDY phrases written")
    }
}
