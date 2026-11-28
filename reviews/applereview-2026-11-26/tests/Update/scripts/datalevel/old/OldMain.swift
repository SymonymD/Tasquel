import Foundation

// 1.1.1 (62bd333) as a long-time user lives it, through the store calls the UI makes. Every
// "open" is a new launch (a new ChecklistStore on the same files). Writes:
//   <out>/<scenario>/before/        the files as 1.1.1 left them (+ defaults.plist)
//   <out>/<scenario>/old-view.txt   what 1.1.1 itself shows when opened on Nov 26 (and later)

@main
struct OldDriver {
    static func main() throws {
        let out = URL(fileURLWithPath: CommandLine.arguments[1])
        try run(out: out, name: "monday-retro", sunday: false, appearance: .retro, lastOpen: (2026, 11, 25))
        try run(out: out, name: "sunday-seasonal", sunday: true, appearance: .seasonal, lastOpen: (2026, 11, 18))
        print("OLD DONE")
    }

    static func run(out: URL, name: String, sunday: Bool, appearance: AppearanceMode, lastOpen: (Int, Int, Int)) throws {
        let dir = out.appending(path: name)
        try? FileManager.default.removeItem(at: dir)
        let data = dir.appending(path: "live")
        try FileManager.default.createDirectory(at: data, withIntermediateDirectories: true)
        let suite = "TasquelUpdate-old-\(name)"
        UserDefaults.standard.removePersistentDomain(forName: suite)
        let defaults = UserDefaults(suiteName: suite)!
        let clock = Clock(2026, 10, 27)
        var store: ChecklistStore!
        func open(_ y: Int, _ m: Int, _ d: Int) {
            clock.set(y, m, d)
            store = ChecklistStore(directory: data, defaults: defaults, now: { clock.now }, calendar: { clock.calendar }, appVersion: "1.1.1")
            store.navigateToDate(clock.now)
            precondition(store.persistenceError == nil)
        }
        func card(_ n: String) -> UUID { store.selectedWeek!.categories.first { $0.name == n }!.id }
        func task(_ c: String, _ t: String) -> UUID { store.selectedWeek!.categories.first { $0.name == c }!.tasks.first { $0.title == t }!.id }
        func add(_ c: String, _ t: String, _ mode: TaskMode = .carryOver, _ type: TaskType = .checkbox) -> UUID {
            store.addTask(categoryID: card(c), title: t, mode: mode, type: type)!
        }
        func sub(_ c: String, _ t: UUID, _ items: [String], checked: Set<String> = []) {
            for i in items { store.addSubtask(categoryID: card(c), taskID: t, title: i) }
            let task = store.selectedWeek!.categories.first { $0.name == c }!.tasks.first { $0.id == t }!
            for s in task.subtasks where checked.contains(s.title) {
                store.toggleSubtask(categoryID: card(c), taskID: t, subtaskID: s.id)
                if items.filter({ $0 == s.title }).count > 1 { break }
            }
        }
        func goal(_ c: String, _ t: UUID, target: Double, kind: GoalUnitKind, unit: String = "", step: Double?, days: Int?, progress: Double) {
            store.setGoalTarget(categoryID: card(c), taskID: t, target: target, kind: kind, unit: unit)
            store.setGoalStep(categoryID: card(c), taskID: t, step: step, days: days)
            store.updateGoalProgress(categoryID: card(c), taskID: t, progress: progress)
        }
        func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }

        // Tue Oct 27: first launch, onboarding done.
        open(2026, 10, 27)
        store.dismissWelcome()
        if sunday { store.setWeekStartsOnSunday(true) }
        store.setAppearance(appearance)
        if appearance == .retro { store.setRetroColor(.amber) }
        store.addCategory(name: "Home", symbol: "house")
        store.addCategory(name: "Trip", symbol: "airplane", thisWeekOnly: true)
        store.addCategory(name: "Temp", symbol: "star")

        let groceries = add("Errands", "Groceries", .repeating, .list)
        sub("Errands", groceries, ["Milk", "Eggs", "Bread", "Milk"], checked: ["Eggs"])
        let dry = add("Errands", "Pick up dry cleaning")
        store.toggleTask(categoryID: card("Errands"), taskID: dry)
        let library = add("Errands", "Return library books")
        store.setTaskDate(categoryID: card("Errands"), taskID: library, lastDay: day(2026, 11, 27))
        _ = add("Errands", "Email Bob", .oneTime)
        _ = add("Errands", "Email Bob", .oneTime)

        let report = add("Work", "Quarterly report")
        sub("Work", report, ["Draft", "Review", "Send"], checked: ["Draft"])
        store.setTaskPinned(categoryID: card("Work"), taskID: report, pinned: true)
        let sync = add("Work", "Team sync", .repeating)
        store.setTaskDay(categoryID: card("Work"), taskID: sync, day: 3)  // Tuesday
        let expense = add("Work", "Expense report")
        store.setTaskPinned(categoryID: card("Work"), taskID: expense, pinned: true)
        let passport = add("Work", "Renew passport")
        store.setTaskDate(categoryID: card("Work"), taskID: passport, lastDay: day(2027, 3, 15))
        let monthEnd = add("Work", "Month-end close")
        store.setTaskDate(categoryID: card("Work"), taskID: monthEnd, lastDay: day(2026, 11, 30), wholeWeek: true)

        let run = add("Fitness", "Run", .repeating, .goal)
        goal("Fitness", run, target: 20, kind: .custom, unit: "km", step: 5, days: nil, progress: 10)
        let piano = add("Fitness", "Practice piano", .repeating, .goal)
        goal("Fitness", piano, target: 300, kind: .time, step: nil, days: 5, progress: 60)
        let pushups = add("Fitness", "Pushups", .repeating, .goal)
        goal("Fitness", pushups, target: 49, kind: .quantity, step: 7, days: 7, progress: 14)
        let water = add("Fitness", "Water glasses", .repeating, .goal)
        goal("Fitness", water, target: 10, kind: .quantity, step: nil, days: nil, progress: 4)

        let read = add("Study", "Read", .carryOver, .goal)
        goal("Study", read, target: 300, kind: .custom, unit: "pages", step: nil, days: 5, progress: 120)
        let essay = add("Study", "Essay", .carryOver, .goal)
        goal("Study", essay, target: 25, kind: .quantity, step: nil, days: 5, progress: 5)

        let dentist = add("Appointments", "Dentist", .oneTime)
        store.setTaskDay(categoryID: card("Appointments"), taskID: dentist, day: 6)  // Friday
        let rent = add("Appointments", "Pay rent")
        store.setTaskDate(categoryID: card("Appointments"), taskID: rent, lastDay: day(2026, 12, 1))

        let faucet = add("Home", "Fix faucet")
        sub("Home", faucet, ["Buy washer", "Install"], checked: ["Buy washer"])
        let packing = add("Home", "Packing list", .carryOver, .list)
        sub("Home", packing, ["Socks", "Charger"], checked: ["Socks"])
        store.setListFolded(categoryID: card("Home"), taskID: packing, folded: true)
        let plants = add("Home", "Water plants", .repeating)
        store.setTaskDay(categoryID: card("Home"), taskID: plants, day: 7)  // Saturday
        let trash = add("Home", "Trash out", .repeating)
        store.setTaskDay(categoryID: card("Home"), taskID: trash, day: 5)  // Thursday
        let gone = add("Home", "Deleted task")
        store.deleteTask(categoryID: card("Home"), taskID: gone)
        store.clearUndo()

        _ = add("Trip", "Book hotel")
        _ = add("Trip", "Print tickets", .repeating)
        _ = add("Temp", "Scratch")
        store.deleteCategory(card("Temp"))
        store.clearUndo()

        store.setCategoryPinned(categoryID: card("Home"), pinned: true)
        store.setCategoryPinned(categoryID: card("Work"), pinned: true)
        store.setCategoryOrder(["Home", "Work", "Study", "Errands", "Appointments", "Fitness", "Trip"])

        // Week 2.
        open(2026, 11, 3)
        store.toggleTask(categoryID: card("Work"), taskID: task("Work", "Team sync"))
        store.updateGoalProgress(categoryID: card("Fitness"), taskID: task("Fitness", "Run"), progress: 15)
        let call = add("Home", "Call plumber", .oneTime)
        store.toggleTask(categoryID: card("Home"), taskID: call)
        _ = add("Errands", "Buy stamps", .oneTime)  // left unfinished: One-Time, left behind

        // Week 3.
        open(2026, 11, 10)
        let gifts = add("Errands", "Christmas gifts", .carryOver, .list)
        sub("Errands", gifts, ["Sam", "Alex", "Wrapping paper"], checked: ["Alex"])
        store.setTaskDate(categoryID: card("Errands"), taskID: gifts, lastDay: day(2026, 12, 25))
        let renamed = task("Study", "Essay")
        store.renameTask(categoryID: card("Study"), taskID: renamed, newTitle: "Essay draft")

        // Week 4: edits ahead in next week.
        open(2026, 11, 17)
        let form = add("Work", "Submit form")
        store.setTaskDate(categoryID: card("Work"), taskID: form, lastDay: day(2026, 11, 24))
        _ = add("Errands", "Order turkey", .oneTime)
        store.toggleTask(categoryID: card("Errands"), taskID: task("Errands", "Order turkey"))
        let done = add("Study", "Flashcards", .carryOver)
        store.toggleTask(categoryID: card("Study"), taskID: done)
        store.updateGoalProgress(categoryID: card("Study"), taskID: task("Study", "Read"), progress: 180)
        store.navigateToDate(clock.date(2026, 11, 25))
        store.renameTask(categoryID: card("Work"), taskID: task("Work", "Quarterly report"), newTitle: "Quarterly report v2")
        store.deleteTask(categoryID: card("Home"), taskID: task("Home", "Water plants"))
        store.clearUndo()
        store.navigateToDate(clock.now)

        if lastOpen == (2026, 11, 25) {
            // Wed Nov 25: the last 1.1.1 launch, the day before the update.
            open(2026, 11, 25)
            store.updateGoalProgress(categoryID: card("Fitness"), taskID: task("Fitness", "Pushups"), progress: 21)
            let g = store.selectedWeek!.categories.first { $0.name == "Errands" }!.tasks.first { $0.title == "Groceries" }!
            let bread = g.subtasks.first { $0.title == "Bread" }!
            store.toggleSubtask(categoryID: card("Errands"), taskID: g.id, subtaskID: bread.id)
            let pie = add("Errands", "Buy pie", .oneTime)
            store.setTaskDay(categoryID: card("Errands"), taskID: pie, day: 5)  // Thursday
            let idea = add("Home", "Old idea")
            store.deleteTask(categoryID: card("Home"), taskID: idea)
            store.clearUndo()
        }

        // The files as 1.1.1 left them.
        let before = dir.appending(path: "before")
        copyDir(data, before)
        exportDefaults(suite: suite, to: before.appending(path: "defaults.plist"))

        // What 1.1.1 itself would show from Nov 26 on (on a copy).
        var view = ""
        for (y, m, d) in [(2026, 11, 26), (2026, 11, 30), (2026, 12, 8)] {
            let copy = dir.appending(path: "old-open-\(m)-\(d)")
            copyDir(before, copy)
            let s2 = "TasquelUpdate-oldview-\(name)-\(m)-\(d)"
            let defaults2 = importDefaults(before.appending(path: "defaults.plist"), suite: s2)
            clock.set(y, m, d)
            let s = ChecklistStore(directory: copy, defaults: defaults2, now: { clock.now }, calendar: { clock.calendar }, appVersion: "1.1.1")
            s.navigateToDate(clock.now)
            view += dumpStore(s, clock: clock, from: clock.date(2026, 10, 19), weeks: 11, header: "1.1.1 opened \(y)-\(m)-\(d)")
            UserDefaults.standard.removePersistentDomain(forName: s2)
        }
        try view.write(to: dir.appending(path: "old-view.txt"), atomically: true, encoding: .utf8)
    }
}
