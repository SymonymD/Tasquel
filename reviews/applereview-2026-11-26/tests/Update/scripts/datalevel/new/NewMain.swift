import Foundation

// 1.2 opening what 1.1.1 saved (OldMain's <scenario>/before), as the update does. Writes
// <scenario>/new-view.txt (the same dump as old-view.txt, to diff), <scenario>/after/ (the
// files once 1.2 has saved), and prints CHECK/FAIL lines for what should hold.

var failures = 0
func check(_ ok: Bool, _ what: String) {
    print(ok ? "CHECK ok: \(what)" : "FAIL: \(what)")
    if !ok { failures += 1 }
}

@main
struct NewDriver {
    static func main() throws {
        let out = URL(fileURLWithPath: CommandLine.arguments[1])
        for name in ["monday-retro", "sunday-seasonal"] { try run(out: out, name: name) }
        print("NEW DONE failures=\(failures)")
        exit(failures == 0 ? 0 : 1)
    }

    static func allTasks(_ store: ChecklistStore) -> [(DayKey, String, ChecklistTask)] {
        store.weeks.flatMap { w in w.categories.flatMap { c in c.tasks.map { (w.startDay, c.name, $0) } } }
    }

    static func run(out: URL, name: String) throws {
        print("=== \(name)")
        let dir = out.appending(path: name)
        let before = dir.appending(path: "before")
        let after = dir.appending(path: "after")
        copyDir(before, after)
        let suite = "TasquelUpdate-new-\(name)"
        let defaults = importDefaults(before.appending(path: "defaults.plist"), suite: suite)
        let clock = Clock(2026, 11, 26)
        func launch() -> ChecklistStore {
            let s = ChecklistStore(directory: after, defaults: defaults, now: { clock.now }, calendar: { clock.calendar }, appVersion: "1.2")
            s.navigateToDate(clock.now)
            return s
        }

        // First 1.2 launch, Thursday Nov 26.
        var store = launch()
        check(store.persistenceError == nil, "\(name): 1.2 reads 1.1.1's files")
        check(store.showsWhatsNewButton, "\(name): What's New pill shows for the updater")
        let rollUp = store.takeRollUpForNewWeek()
        print("INFO \(name): Last Week on first 1.2 launch: \(rollUp.map { "weeks \($0.weekStart)…\($0.throughWeek) done=\($0.done.map(\.task.title)) goals=\($0.goals.map(\.task.title)) carried=\($0.carriedOver.map(\.task.title)) leftBehind=\($0.leftBehind.map(\.task.title)) ranOut=\($0.ranOut.count)" } ?? "none")")
        var view = dumpStore(store, clock: clock, from: clock.date(2026, 10, 19), weeks: 11, header: "1.2 opened 2026-11-26")

        // Nothing 1.2 added appears on 1.1.1's tasks.
        let tasks = allTasks(store)
        check(tasks.allSatisfy { $0.2.link == nil && $0.2.subtasks.allSatisfy { $0.link == nil } }, "\(name): no task gains a link")
        check(tasks.allSatisfy { $0.2.dateRepeat == nil }, "\(name): no task gains a date repeat")
        check(tasks.allSatisfy { $0.2.goalPeriod == nil || $0.2.goalPeriod == .week }, "\(name): 1.1.1 goals are Week goals")
        check(tasks.allSatisfy { $0.2.goalLimit == nil }, "\(name): no goal becomes a limit")
        check(tasks.allSatisfy { $0.2.isPastDue == nil }, "\(name): no task is late")
        check(tasks.allSatisfy { $0.2.offeredDate == nil }, "\(name): no date offered")
        check(tasks.allSatisfy { !$0.2.keepsDuplicate }, "\(name): no Keep Both")
        let dupes = store.selectedWeek!.categories.first { $0.name == "Errands" }!
        let groceries = dupes.tasks.first { $0.title == "Groceries" }
        check(groceries.map { $0.subtasks.filter { $0.title == "Milk" }.count == 2 } ?? false, "\(name): both Milk items kept")
        check(groceries.map { !$0.duplicateSubtaskIDs.isEmpty } ?? false, "\(name): duplicates still flagged")

        // Relaunch twice: the same.
        for i in 1...2 {
            store = launch()
            let again = dumpStore(store, clock: clock, from: clock.date(2026, 10, 19), weeks: 11, header: "1.2 opened 2026-11-26")
            check(again == view, "\(name): relaunch \(i) shows the same")
            if again != view { try again.write(to: dir.appending(path: "new-view-relaunch\(i).txt"), atomically: true, encoding: .utf8) }
        }
        copyDir(after, dir.appending(path: "after-nov26"))
        check(store.takeRollUpForNewWeek() == nil, "\(name): Last Week doesn't open again this week")
        check(store.showsWhatsNewButton, "\(name): pill still there on relaunch (not opened yet)")

        // Old goals: same target, step and progress; what + adds.
        for (_, c, t) in allTasks(store).filter({ $0.0 == store.selectedWeek!.startDay && $0.2.taskType == .goal }) {
            print("INFO \(name): goal \(c)/\(t.title): \(fmt(t.goalProgress))/\(fmt(t.goalTarget)) step=\(fmt(t.goalStep)) + adds \(fmt(t.goalStepOrAutomatic)) days=\(t.goalDays.map(String.init) ?? "nil") \(t.goalFraction)")
        }

        // Reminders the same as 1.1.1's.
        print("INFO \(name): reminders \(store.expiryReminders.map { "\($0.day) \($0.title)" }.sorted())")

        // Later opens, compared with 1.1.1's own (old-view.txt).
        for (y, m, d) in [(2026, 11, 30), (2026, 12, 8)] {
            clock.set(y, m, d)
            store = launch()
            _ = store.takeRollUpForNewWeek()
            view += dumpStore(store, clock: clock, from: clock.date(2026, 10, 19), weeks: 11, header: "1.2 opened \(y)-\(m)-\(d)")
        }
        try view.write(to: dir.appending(path: "new-view.txt"), atomically: true, encoding: .utf8)

        // New features on old data (a fresh copy of the update, Nov 26).
        let feat = dir.appending(path: "features")
        copyDir(before, feat)
        let fd = importDefaults(before.appending(path: "defaults.plist"), suite: suite + "-f")
        clock.set(2026, 11, 26)
        func flaunch() -> ChecklistStore {
            let s = ChecklistStore(directory: feat, defaults: fd, now: { clock.now }, calendar: { clock.calendar }, appVersion: "1.2")
            s.navigateToDate(clock.now)
            return s
        }
        store = flaunch()
        func card(_ n: String) -> UUID { store.selectedWeek!.categories.first { $0.name == n }!.id }
        func task(_ c: String, _ t: String) -> ChecklistTask? { store.selectedWeek!.categories.first { $0.name == c }?.tasks.first { $0.title == t } }
        // Every Month on Pay rent (Dec 1).
        if let rent = task("Appointments", "Pay rent") {
            store.setTaskDate(categoryID: card("Appointments"), taskID: rent.id, lastDay: DayKey(year: 2026, month: 12, day: 1), repeats: .monthly)
        }
        // Every 2 Weeks on Trash out (repeating, Thursday): as the Repeat menu does it.
        if let trash = task("Home", "Trash out") {
            store.updateTaskMode(categoryID: card("Home"), taskID: trash.id, mode: .carryOver)
            store.setTaskDate(categoryID: card("Home"), taskID: trash.id, lastDay: DayKey(year: 2026, month: 11, day: 26), repeats: .everyTwoWeeks)
        }
        // Pushups to a Day goal: 7 a day, every day.
        if let p = task("Fitness", "Pushups") {
            store.setGoalTarget(categoryID: card("Fitness"), taskID: p.id, target: 7, kind: .quantity)
            store.setGoalStep(categoryID: card("Fitness"), taskID: p.id, step: nil, days: 7, period: .day)
            store.logGoal(categoryID: card("Fitness"), taskID: p.id, amount: 1)
        }
        // Read: + once.
        if let r = task("Study", "Read") { store.logGoal(categoryID: card("Study"), taskID: r.id, amount: r.goalStepOrAutomatic) }
        // A link on an old task (data level only: no lookup here).
        if let pp = task("Work", "Renew passport") {
            store.setTaskLink(categoryID: card("Work"), taskID: pp.id, link: URL(string: "https://travel.state.gov/passport"))
        }
        // Swipe to delete (the trash's tap): Expense report.
        if let e = task("Work", "Expense report") { store.deleteTask(categoryID: card("Work"), taskID: e.id) }
        store.clearUndo()
        let featView1 = dumpStore(store, clock: clock, from: clock.date(2026, 11, 16), weeks: 6, header: "features after edits")
        store = flaunch()
        let featView2 = dumpStore(store, clock: clock, from: clock.date(2026, 11, 16), weeks: 6, header: "features after edits")
        check(featView1 == featView2, "\(name): new features on old data survive a relaunch")
        try (featView1 + "\n\n" + featView2).write(to: dir.appending(path: "features-view.txt"), atomically: true, encoding: .utf8)
        check(task("Work", "Renew passport")?.link != nil, "\(name): link kept on the old task")
        check(task("Appointments", "Pay rent")?.dateRepeat == .monthly, "\(name): Every Month kept")
        check(task("Fitness", "Pushups")?.goalPeriod == .day, "\(name): Day goal kept")
        check(task("Work", "Expense report") == nil, "\(name): swipe-deleted task stays deleted")
        if let t = task("Home", "Trash out") { print("INFO \(name): Trash out after Every 2 Weeks: mode=\(t.mode) date=\(t.expiresOn.map { "\($0)" } ?? "nil") repeat=\(t.dateRepeat.map { $0.rawValue } ?? "nil") day=\(t.dayOfWeek.map(String.init) ?? "nil")") }
        copyDir(feat, dir.appending(path: "features-nov26"))
        // Two weeks on: Trash out comes back on Dec 10.
        clock.set(2026, 12, 10)
        store = flaunch()
        let trashLater = store.weeks.flatMap { w in w.categories.flatMap { $0.tasks.filter { $0.title == "Trash out" }.map { (w.startDay, $0) } } }
        print("INFO \(name): Trash out copies by Dec 10: \(trashLater.map { "\($0.0): date=\($0.1.expiresOn.map { "\($0)" } ?? "nil") mode=\($0.1.mode) done=\($0.1.isCompleted) repeat=\($0.1.dateRepeat.map { $0.rawValue } ?? "nil")" })")
        UserDefaults.standard.removePersistentDomain(forName: suite)
        UserDefaults.standard.removePersistentDomain(forName: suite + "-f")
    }
}
