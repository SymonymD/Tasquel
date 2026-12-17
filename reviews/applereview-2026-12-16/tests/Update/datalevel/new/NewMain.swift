import Foundation

// 1.3 opening what 1.2 saved (OldMain's <scenario>/before), as the update does. Writes
// <scenario>/new-view.txt (the same dump as old-view.txt, each day from a fresh copy, to diff),
// <scenario>/after-dec16/ (the files once 1.3 has launched three times), <scenario>/features/
// (1.3's new things used on old data, for 1.2 to read back), and prints CHECK/FAIL/INFO lines.

var failures = 0
func check(_ ok: Bool, _ what: String) {
    print(ok ? "CHECK ok: \(what)" : "FAIL: \(what)")
    if !ok { failures += 1 }
}

/// 1.3's new per-task fields, set or not.
func newFields(_ t: ChecklistTask) -> [String] {
    var f: [String] = []
    if t.timeOfDay != nil { f.append("timeOfDay=\(t.timeOfDay!)") }
    if t.alertMinutesBefore != nil { f.append("alertMinutesBefore") }
    if t.alertAt != nil { f.append("alertAt") }
    if t.remindersOff != nil { f.append("remindersOff") }
    if t.dateIsDay != nil { f.append("dateIsDay=\(t.dateIsDay!)") }
    if t.dayBeforeDate != nil { f.append("dayBeforeDate") }
    if t.subtasks.contains(where: { $0.checkNumber != nil }) { f.append("item checkNumber") }
    if t.dateRepeatWeek != nil { f.append("dateRepeatWeek") }
    if t.dateRepeatShows != nil { f.append("dateRepeatShows=\(t.dateRepeatShows!)") }
    if t.asksHideUntil != nil { f.append("asksHideUntil") }
    if t.givesWayIn != nil { f.append("givesWayIn") }
    if t.skipsDates != nil { f.append("skipsDates") }
    return f
}

@main
struct NewDriver {
    static let viewDays: [(Int, Int, Int)] = [(2026, 12, 16), (2026, 12, 22), (2027, 1, 5), (2027, 1, 13), (2027, 2, 2)]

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
        let clock = Clock(2026, 12, 16)

        // What 1.3 shows on each day, each from a fresh copy of 1.2's files (as old-view.txt).
        var view = ""
        for (y, m, d) in viewDays {
            let copy = dir.appending(path: "new-open-\(m)-\(d)")
            copyDir(before, copy)
            let s2 = "TasquelUpdate13-newview-\(name)-\(m)-\(d)"
            let dd = importDefaults(before.appending(path: "defaults.plist"), suite: s2)
            clock.set(y, m, d)
            let s = ChecklistStore(directory: copy, defaults: dd, now: { clock.now }, calendar: { clock.calendar }, appVersion: "1.3")
            s.navigateToDate(clock.now)
            view += dumpStore(s, clock: clock, from: clock.date(2026, 11, 30), weeks: 12, header: "opened \(y)-\(m)-\(d)")
            if (y, m, d) == (2026, 12, 16) {
                let late = allTasks(s).filter { $0.2.isPastDue == true }.map { "\($0.0) \($0.1)/\($0.2.title)" }
                print("INFO \(name): late on Dec 16 in 1.3: \(late)")
            }
            UserDefaults.standard.removePersistentDomain(forName: s2)
        }
        try view.write(to: dir.appending(path: "new-view.txt"), atomically: true, encoding: .utf8)

        // The update itself: first 1.3 launch Wed Dec 16, then relaunches.
        let after = dir.appending(path: "after")
        copyDir(before, after)
        let suite = "TasquelUpdate13-new-\(name)"
        let defaults = importDefaults(before.appending(path: "defaults.plist"), suite: suite)
        clock.set(2026, 12, 16)
        func launch() -> ChecklistStore {
            let s = ChecklistStore(directory: after, defaults: defaults, now: { clock.now }, calendar: { clock.calendar }, appVersion: "1.3")
            s.navigateToDate(clock.now)
            return s
        }
        var store = launch()
        check(store.persistenceError == nil, "\(name): 1.3 reads 1.2's files")
        check(store.showsWhatsNewButton, "\(name): What's New pill shows for the updater")
        let rollUp = store.takeRollUpForNewWeek()
        print("INFO \(name): Last Week on first 1.3 launch: \(rollUp.map { "weeks \($0.weekStart)…\($0.throughWeek) done=\($0.done.map(\.task.title)) goals=\($0.goals.map(\.task.title)) carried=\($0.carriedOver.map(\.task.title)) leftBehind=\($0.leftBehind.map(\.task.title)) ranOut=\($0.ranOut.count) missed=\($0.missed.count)" } ?? "none")")
        check(store.expiryReminderDaysBefore == 1 && store.expiryReminderTime == 9 * 60, "\(name): Settings ▸ Reminders defaults: the day before, 9 AM (found \(store.expiryReminderDaysBefore), \(store.expiryReminderTime))")
        check(store.remindsBeforeExpiry, "\(name): Date Reminders still on")
        let firstView = dumpStore(store, clock: clock, from: clock.date(2026, 11, 30), weeks: 12, header: "1.3 launch")

        let tasks = allTasks(store)
        let gained = tasks.filter { !newFields($0.2).isEmpty }
        for g in gained { print("INFO \(name): gained new fields: \(g.0) \(g.1)/\(g.2.title): \(newFields(g.2))") }
        check(tasks.allSatisfy { $0.2.timeOfDay == nil && $0.2.alertMinutesBefore == nil && $0.2.alertAt == nil }, "\(name): no task gains a time or alert")
        check(tasks.allSatisfy { $0.2.skipsDates == nil }, "\(name): no task gains a skip")
        check(store.weeks.allSatisfy { ($0.skippedTasks ?? []).isEmpty && ($0.skippedDates ?? []).isEmpty }, "\(name): no week gains a skipped task or date")
        check(store.timeAlerts.isEmpty, "\(name): no time alerts scheduled for 1.2's tasks (found \(store.timeAlerts.map(\.title)))")
        print("INFO \(name): reminders 1.3 \(store.expiryReminders.map { "\($0.day) \($0.time) \($0.title)" }.sorted())")
        let groceries = store.selectedWeek!.categories.first { $0.name == "Errands" }!.tasks.first { $0.title == "Groceries" }
        check(groceries.map { $0.subtasks.filter { $0.title == "Milk" }.count == 2 } ?? false, "\(name): both Milk items kept")

        for i in 1...2 {
            store = launch()
            let again = dumpStore(store, clock: clock, from: clock.date(2026, 11, 30), weeks: 12, header: "1.3 launch")
            check(again == firstView, "\(name): relaunch \(i) shows the same")
            if again != firstView { try again.write(to: dir.appending(path: "new-view-relaunch\(i).txt"), atomically: true, encoding: .utf8) }
        }
        check(store.takeRollUpForNewWeek() == nil, "\(name): Last Week doesn't open again this week")
        copyDir(after, dir.appending(path: "after-dec16"))
        exportDefaults(suite: suite, to: dir.appending(path: "after-dec16/defaults.plist"))

        // 1.3's new things on 1.2's tasks, Wed Dec 16.
        func card(_ n: String) -> UUID { store.selectedWeek!.categories.first { $0.name == n }!.id }
        func task(_ c: String, _ t: String) -> ChecklistTask? { store.selectedWeek!.categories.first { $0.name == c }?.tasks.first { $0.title == t } }
        if let t = task("Work", "Team sync") {  // a time and a reminder 10 minutes before
            store.setTaskTime(categoryID: card("Work"), taskID: t.id, time: 9 * 60 + 30, alertMinutesBefore: 10)
        }
        if let t = task("Home", "Trash out") { store.skipThisWeek(categoryID: card("Home"), taskID: t.id) }
        if let t = task("Bills", "Pay rent") { _ = store.skipDate(categoryID: card("Bills"), taskID: t.id) }
        if let t = task("Errands", "Buy pie") { store.moveTask(categoryID: card("Errands"), taskID: t.id, toCategoryID: card("Home")) }
        if let t = task("Errands", "Groceries") { store.uncheckAll(categoryID: card("Errands"), taskID: t.id) }
        if let t = task("Home", "Fix faucet") { store.setTaskDay(categoryID: card("Home"), taskID: t.id, day: store.firstWeekday == 1 ? 2 : 2) }  // Monday: gone by
        store.clearUndo()
        let f1 = dumpStore(store, clock: clock, from: clock.date(2026, 12, 7), weeks: 4, header: "features")
        store = launch()
        let f2 = dumpStore(store, clock: clock, from: clock.date(2026, 12, 7), weeks: 4, header: "features")
        check(f1 == f2, "\(name): new features on old data survive a relaunch")
        try (f1 + "\n\n" + f2).write(to: dir.appending(path: "features-view.txt"), atomically: true, encoding: .utf8)
        check(task("Work", "Team sync")?.timeOfDay == 570, "\(name): time kept on the old task")
        check(store.timeAlerts.contains { $0.title.contains("Team sync") }, "\(name): its alert is scheduled (\(store.timeAlerts.map { "\($0.day) \($0.title)" }))")
        check(task("Home", "Trash out") == nil, "\(name): skipped Trash out is out of this week")
        if name == "monday-retro" { check(task("Home", "Buy pie") != nil && task("Errands", "Buy pie") == nil, "\(name): Buy pie moved to Home") }
        check(task("Errands", "Groceries")?.subtasks.allSatisfy { !$0.isCompleted } == true, "\(name): Groceries unchecked")
        if let f = task("Home", "Fix faucet") { print("INFO \(name): Fix faucet given Monday (gone by): day=\(f.dayOfWeek.map(String.init) ?? "nil") date=\(f.expiresOn.map { "\($0)" } ?? "nil") \(newFields(f))") }
        if let r = store.weeks.flatMap({ w in w.categories.flatMap { $0.tasks.filter { $0.title == "Pay rent" }.map { (w.startDay, $0) } } }).first {
            print("INFO \(name): Pay rent after Skip: in \(r.0) date=\(r.1.expiresOn.map { "\($0)" } ?? "nil")")
        }
        let feat = dir.appending(path: "features")
        copyDir(after, feat)
        exportDefaults(suite: suite, to: feat.appending(path: "defaults.plist"))
        // Next week: Trash out back.
        clock.set(2026, 12, 22)
        store = launch()
        check(task("Home", "Trash out") != nil, "\(name): Trash out back the week after its skip")
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }
}
