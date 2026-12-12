//
//  ZZLiveCheckTests.swift: /logic-test 2026-12-10, phase 6. The same calls on release-1.2 and on
//  1.3, to tell what's new from what's live. Each prints one LIVECHECK line; nothing is asserted.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
private final class LivePhone {
    var now: Date
    let calendar: Calendar
    let store: ChecklistStore
    init(_ y: Int, _ m: Int, _ d: Int) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "America/New_York")!
        calendar = cal
        now = cal.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let defaults = UserDefaults(suiteName: "livecheck-\(UUID().uuidString)")!
        var box: LivePhone?
        store = ChecklistStore(directory: dir, defaults: defaults, now: { box?.now ?? Date() }, calendar: { cal })
        box = self
        store.navigateToDate(now)
    }
    func go(_ y: Int, _ m: Int, _ d: Int) {
        now = calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
        store.navigateToDate(now)
    }
    func view(_ y: Int, _ m: Int, _ d: Int) {
        store.navigateToDate(calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!)
    }
    func card(_ name: String) -> UUID? { store.selectedWeek?.categories.first { $0.name == name }?.id }
    func task(_ title: String, in card: String) -> UUID? {
        store.selectedWeek?.categories.first { $0.name == card }?.tasks.first { $0.title == title }?.id
    }
    func everywhere(_ title: String) -> String {
        store.weeks.sorted { $0.startDay < $1.startDay }.flatMap { week in
            week.categories.flatMap { c in c.tasks.filter { $0.title == title }.map {
                "\(week.startDay) \(c.name): \($0.expiresOn.map { "\($0)" } ?? "-") \($0.dateRepeat.map { "\($0)" } ?? "no repeat")\($0.isCompleted ? " done" : "")"
            } }
        }.joined(separator: "; ")
    }
}

@MainActor
struct ZZLiveCheckTests {
    @Test("Live check: 'gym mon wed fri 6am' and without the time")
    func gymDays() async throws {
        for line in ["gym mon wed fri 6am", "gym mon wed fri", "gym mon, wed, fri 6am"] {
            let parsed = try await RulesOnlyTaskParser(delay: 0).parse(line)
            print("LIVECHECK gym | \(line) → \(parsed.map { "\($0.title) | \($0.type) | \($0.mode) | days \($0.goalWeekdays ?? []) | day \($0.day.map(String.init) ?? "-")" } ?? "nil")")
        }
    }

    @Test("Live check: a monthly date changed with next week saved (plain Every Month)")
    func dateChangedWithNextWeekSaved() {
        let p = LivePhone(2100, 1, 18)   // Mon
        let errands = p.card("Errands")!
        let bill = p.store.addTask(categoryID: errands, title: "Water bill")!
        p.store.setTaskDate(categoryID: errands, taskID: bill, lastDay: DayKey(year: 2100, month: 1, day: 29), repeats: .monthly)
        p.view(2100, 1, 27)                // next week: save it with a task of its own
        _ = p.store.addTask(categoryID: p.card("Errands")!, title: "Paint hallway")
        p.view(2100, 1, 20)
        p.store.setTaskDate(categoryID: errands, taskID: bill, lastDay: DayKey(year: 2100, month: 1, day: 22), repeats: .monthly)
        p.go(2100, 1, 22)
        p.store.toggleTask(categoryID: p.card("Errands")!, taskID: p.task("Water bill", in: "Errands")!)
        p.go(2100, 1, 23)
        print("LIVECHECK datechange | Jan 23 | \(p.everywhere("Water bill"))")
        p.go(2100, 2, 2)
        print("LIVECHECK datechange | Feb 2 | \(p.everywhere("Water bill"))")
        p.go(2100, 2, 24)
        print("LIVECHECK datechange | Feb 24 | \(p.everywhere("Water bill"))")
    }

    @Test("Live check: a bill in a card added after a later week was saved")
    func newCardWithWeekSavedAhead() {
        let p = LivePhone(2100, 1, 18)
        p.view(2100, 2, 24)                // the week of Feb 22: saved early
        _ = p.store.addTask(categoryID: p.card("Errands")!, title: "Plan trip")
        p.view(2100, 1, 20)
        p.store.addCategory(name: "Money", symbol: "dollarsign.circle")
        let money = p.card("Money")!
        let pay = p.store.addTask(categoryID: money, title: "Pay card")!
        p.store.setTaskDate(categoryID: money, taskID: pay, lastDay: DayKey(year: 2100, month: 2, day: 1), repeats: .monthly)
        p.go(2100, 2, 1)
        if let m = p.card("Money"), let t = p.task("Pay card", in: "Money") { p.store.toggleTask(categoryID: m, taskID: t) }
        p.go(2100, 2, 2)
        print("LIVECHECK newcard | Feb 2 | \(p.everywhere("Pay card")) | Feb 22 has Money: \(p.store.weeks.first { $0.startDay == DayKey(year: 2100, month: 2, day: 22) }?.categories.contains { $0.name == "Money" } ?? false)")
        p.go(2100, 3, 2)
        print("LIVECHECK newcard | Mar 2 | \(p.everywhere("Pay card"))")
    }
}
