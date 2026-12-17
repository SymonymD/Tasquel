import Foundation

// 1.2 (release-1.2, 8fd396f, build 16) as a long-time user lives it, through the store calls
// the UI makes. Every "open" is a new launch (a new ChecklistStore on the same files). Writes:
//   <out>/<scenario>/before/        the files as 1.2 left them (+ defaults.plist)
//   <out>/<scenario>/old-view.txt   what 1.2 itself shows when opened Dec 16 and later

@main
struct OldDriver {
    static func main() throws {
        if CommandLine.arguments[1] == "--read" {
            // 1.2 opening files 1.3 saved (a user restoring a newer backup into 1.2).
            let src = URL(fileURLWithPath: CommandLine.arguments[2])
            let dir = URL(fileURLWithPath: CommandLine.arguments[2] + "-read-by-1.2")
            copyDir(src, dir)  // 1.2 re-saves what it reads; keep 1.3's files as they were
            let clock = Clock(2026, 12, 16)
            let suite = "TasquelUpdate13-oldreads"
            let d = importDefaults(dir.appending(path: "defaults.plist"), suite: suite)
            let s = ChecklistStore(directory: dir, defaults: d, now: { clock.now }, calendar: { clock.calendar }, appVersion: "1.2")
            s.navigateToDate(clock.now)
            print("OLDREADS persistenceError=\(s.persistenceError ?? "nil") weeks=\(s.weeks.count)")
            let v = dumpStore(s, clock: clock, from: clock.date(2026, 11, 30), weeks: 6, header: "1.2 reads 1.3")
            try v.write(to: URL(fileURLWithPath: CommandLine.arguments[3]), atomically: true, encoding: .utf8)
            UserDefaults.standard.removePersistentDomain(forName: suite)
            return
        }
        let out = URL(fileURLWithPath: CommandLine.arguments[1])
        try run(out: out, name: "monday-retro", sunday: false, appearance: .retro, lastOpen: (2026, 12, 15))
        try run(out: out, name: "sunday-seasonal", sunday: true, appearance: .seasonal, lastOpen: (2026, 12, 9))
        print("OLD DONE")
    }

    /// The days both versions are opened on, after the update (Wed Dec 16).
    static let viewDays: [(Int, Int, Int)] = [(2026, 12, 16), (2026, 12, 22), (2027, 1, 5), (2027, 1, 13), (2027, 2, 2)]

    static func run(out: URL, name: String, sunday: Bool, appearance: AppearanceMode, lastOpen: (Int, Int, Int)) throws {
        let dir = out.appending(path: name)
        try? FileManager.default.removeItem(at: dir)
        let data = dir.appending(path: "live")
        try FileManager.default.createDirectory(at: data, withIntermediateDirectories: true)
        let suite = "TasquelUpdate13-old-\(name)"
        UserDefaults.standard.removePersistentDomain(forName: suite)
        let defaults = UserDefaults(suiteName: suite)!
        let clock = Clock(2026, 11, 30)
        var store: ChecklistStore!
        func open(_ y: Int, _ m: Int, _ d: Int) {
            clock.set(y, m, d)
            store = ChecklistStore(directory: data, defaults: defaults, now: { clock.now }, calendar: { clock.calendar }, appVersion: "1.2")
            store.navigateToDate(clock.now)
            _ = store.takeRollUpForNewWeek()
            precondition(store.persistenceError == nil)
        }
        func card(_ n: String) -> UUID { store.selectedWeek!.categories.first { $0.name == n }!.id }
        func task(_ c: String, _ t: String) -> UUID { store.selectedWeek!.categories.first { $0.name == c }!.tasks.first { $0.title == t }!.id }
        @discardableResult
        func add(_ c: String, _ t: String, _ mode: TaskMode = .carryOver, _ type: TaskType = .checkbox) -> UUID {
            store.addTask(categoryID: card(c), title: t, mode: mode, type: type)!
        }
        func sub(_ c: String, _ t: UUID, _ items: [String], checked: Set<String> = []) {
            for i in items { _ = store.addSubtask(categoryID: card(c), taskID: t, title: i) }
            let task = store.selectedWeek!.categories.first { $0.name == c }!.tasks.first { $0.id == t }!
            var done = Set<String>()
            for s in task.subtasks where checked.contains(s.title) && !done.contains(s.title) {
                store.toggleSubtask(categoryID: card(c), taskID: t, subtaskID: s.id)
                done.insert(s.title)
            }
        }
        func goal(_ c: String, _ t: UUID, target: Double, kind: GoalUnitKind, unit: String = "", step: Double?,
                  days: Int? = nil, period: GoalPeriod? = nil, weekdays: [Int]? = nil, limit: Bool = false) {
            store.setGoalTarget(categoryID: card(c), taskID: t, target: target, kind: kind, unit: unit)
            store.setGoalStep(categoryID: card(c), taskID: t, step: step, days: days, period: period, weekdays: weekdays, limit: limit)
        }
        func log(_ c: String, _ t: String, _ amount: Double) { store.logGoal(categoryID: card(c), taskID: task(c, t), amount: amount) }
        func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }

        // Mon Nov 30: 1.2 installed, onboarding done.
        open(2026, 11, 30)
        store.dismissWelcome()
        if sunday { store.setWeekStartsOnSunday(true) }
        store.setAppearance(appearance)
        if appearance == .retro { store.setRetroColor(.amber) }
        store.addCategory(name: "Home", symbol: "house")
        store.addCategory(name: "Bills", symbol: "dollarsign.circle")
        store.addCategory(name: "Temp", symbol: "star")

        // Errands: a repeating list with checks and a duplicate item; done, dated, duplicates.
        let groceries = add("Errands", "Groceries", .repeating, .list)
        sub("Errands", groceries, ["Milk", "Eggs", "Bread", "Milk"], checked: ["Eggs"])
        let dry = add("Errands", "Pick up dry cleaning")
        store.toggleTask(categoryID: card("Errands"), taskID: dry)
        add("Errands", "Email Bob", .oneTime)
        let bob2 = add("Errands", "Email Bob", .oneTime)
        store.keepDuplicates(categoryID: card("Errands"), taskID: bob2)

        // Work: sub-tasks, pins, a day, a date months away, a whole-week date.
        let report = add("Work", "Quarterly report")
        sub("Work", report, ["Draft", "Review", "Send"], checked: ["Draft"])
        store.setTaskPinned(categoryID: card("Work"), taskID: report, pinned: true)
        let sync = add("Work", "Team sync", .repeating)
        store.setTaskDay(categoryID: card("Work"), taskID: sync, day: 3)  // Tuesday
        let expense = add("Work", "Expense report")
        store.setTaskPinned(categoryID: card("Work"), taskID: expense, pinned: true)
        let passport = add("Work", "Renew passport")
        store.setTaskDate(categoryID: card("Work"), taskID: passport, lastDay: day(2027, 3, 15))
        let close = add("Work", "Year-end close")
        store.setTaskDate(categoryID: card("Work"), taskID: close, lastDay: day(2026, 12, 31), wholeWeek: true)
        let standup = add("Work", "Standup notes", .repeating)
        store.setTaskDay(categoryID: card("Work"), taskID: standup, day: 2)  // Monday

        // Fitness: Week goals, Day goals, a limit.
        let run = add("Fitness", "Run", .repeating, .goal)
        goal("Fitness", run, target: 20, kind: .custom, unit: "km", step: 5)
        let water = add("Fitness", "Water glasses", .repeating, .goal)
        goal("Fitness", water, target: 8, kind: .quantity, step: 1, period: .day)
        let pushups = add("Fitness", "Pushups", .repeating, .goal)
        goal("Fitness", pushups, target: 30, kind: .quantity, step: 10, period: .day, weekdays: [2, 4, 6])
        let coffee = add("Fitness", "Coffee", .repeating, .goal)
        goal("Fitness", coffee, target: 3, kind: .quantity, step: 1, period: .day, limit: true)
        let piano = add("Fitness", "Practice piano", .repeating, .goal)
        goal("Fitness", piano, target: 300, kind: .time, step: 60)

        // Study: a carry-over goal, renamed later.
        let read = add("Study", "Read", .carryOver, .goal)
        goal("Study", read, target: 300, kind: .custom, unit: "pages", step: 50)
        let essay = add("Study", "Essay", .carryOver, .goal)
        goal("Study", essay, target: 25, kind: .quantity, step: 5)

        // Appointments: a One-Time day, repeats.
        let dentist = add("Appointments", "Dentist", .oneTime)
        store.setTaskDay(categoryID: card("Appointments"), taskID: dentist, day: 6)  // Friday
        let bday = add("Appointments", "Mom's birthday card")
        store.setTaskDate(categoryID: card("Appointments"), taskID: bday, lastDay: day(2027, 1, 8), repeats: .yearly)

        // Home: sub-tasks, a folded list, a repeating day, every 2 weeks, a deleted task.
        let faucet = add("Home", "Fix faucet")
        sub("Home", faucet, ["Buy washer", "Install"], checked: ["Buy washer"])
        let packing = add("Home", "Packing list", .carryOver, .list)
        sub("Home", packing, ["Socks", "Charger"], checked: ["Socks"])
        store.setListFolded(categoryID: card("Home"), taskID: packing, folded: true)
        let plants = add("Home", "Water plants", .repeating)
        store.setTaskDay(categoryID: card("Home"), taskID: plants, day: 7)  // Saturday
        let trash = add("Home", "Trash out", .repeating)
        store.setTaskDay(categoryID: card("Home"), taskID: trash, day: 5)  // Thursday
        let mow = add("Home", "Clean gutters")
        store.setTaskDate(categoryID: card("Home"), taskID: mow, lastDay: day(2026, 12, 3), repeats: .everyTwoWeeks)
        let gone = add("Home", "Deleted task")
        store.deleteTask(categoryID: card("Home"), taskID: gone)
        store.clearUndo()

        // Bills: every month on the 31st, an unpaid bill going late, a paid one.
        let rent = add("Bills", "Pay rent")
        store.setTaskDate(categoryID: card("Bills"), taskID: rent, lastDay: day(2026, 12, 31), repeats: .monthly)
        let phone = add("Bills", "Phone bill")
        store.setTaskDate(categoryID: card("Bills"), taskID: phone, lastDay: day(2026, 12, 10), repeats: .monthly)
        let power = add("Bills", "Electric bill")
        store.setTaskDate(categoryID: card("Bills"), taskID: power, lastDay: day(2026, 12, 4), repeats: .monthly)

        add("Temp", "Scratch")
        store.deleteCategory(card("Temp"))
        store.clearUndo()

        store.setCategoryPinned(categoryID: card("Home"), pinned: true)
        store.setCategoryPinned(categoryID: card("Work"), pinned: true)
        store.setCategoryOrder(["Home", "Work", "Bills", "Study", "Errands", "Appointments", "Fitness"])

        log("Fitness", "Run", 5)
        log("Fitness", "Water glasses", 6)
        log("Study", "Read", 50)

        // Thu Dec 3.
        open(2026, 12, 3)
        store.toggleTask(categoryID: card("Bills"), taskID: task("Bills", "Electric bill"))  // paid
        log("Fitness", "Coffee", 2)
        log("Fitness", "Practice piano", 60)

        // Week of Dec 7.
        open(2026, 12, 8)
        store.toggleTask(categoryID: card("Work"), taskID: task("Work", "Team sync"))
        log("Fitness", "Run", 10)
        let call = add("Home", "Call plumber", .oneTime)
        store.toggleTask(categoryID: card("Home"), taskID: call)
        add("Errands", "Buy stamps", .oneTime)  // left unfinished: One-Time, left behind
        let gifts = add("Errands", "Christmas gifts", .carryOver, .list)
        sub("Errands", gifts, ["Sam", "Alex", "Wrapping paper"], checked: ["Alex"])
        store.setTaskDate(categoryID: card("Errands"), taskID: gifts, lastDay: day(2026, 12, 24))
        let form = add("Work", "Submit form")
        store.setTaskDate(categoryID: card("Work"), taskID: form, lastDay: day(2026, 12, 11))  // runs out unfinished
        store.renameTask(categoryID: card("Study"), taskID: task("Study", "Essay"), newTitle: "Essay draft")
        log("Study", "Read", 100)
        // Edits ahead in the week of Dec 21 (Christmas week).
        store.navigateToDate(clock.date(2026, 12, 23))
        store.renameTask(categoryID: card("Work"), taskID: task("Work", "Team sync"), newTitle: "Team sync (holiday)")
        store.deleteTask(categoryID: card("Home"), taskID: task("Home", "Water plants"))
        store.clearUndo()
        store.navigateToDate(clock.now)

        if lastOpen == (2026, 12, 15) {
            // Week of Dec 14 (Monday scenario only): last 1.2 launch Tue Dec 15.
            open(2026, 12, 14)
            store.addCategory(name: "Trip", symbol: "airplane", thisWeekOnly: true)
            add("Trip", "Book hotel")
            add("Trip", "Print tickets", .repeating)
            open(2026, 12, 15)
            let lib = add("Errands", "Return library books")
            store.setTaskDate(categoryID: card("Errands"), taskID: lib, lastDay: day(2026, 12, 18))
            let wrap = add("Errands", "Wrap gifts")
            store.setTaskDate(categoryID: card("Errands"), taskID: wrap, lastDay: day(2026, 12, 23))
            log("Fitness", "Pushups", 10)
            log("Fitness", "Water glasses", 3)
            let g = store.selectedWeek!.categories.first { $0.name == "Errands" }!.tasks.first { $0.title == "Groceries" }!
            if let bread = g.subtasks.first(where: { $0.title == "Bread" }) {
                store.toggleSubtask(categoryID: card("Errands"), taskID: g.id, subtaskID: bread.id)
            }
            let pie = add("Errands", "Buy pie", .oneTime)
            store.setTaskDay(categoryID: card("Errands"), taskID: pie, day: 5)  // Thursday
            let idea = add("Home", "Old idea")
            store.deleteTask(categoryID: card("Home"), taskID: idea)
            store.clearUndo()
        }

        // The files as 1.2 left them.
        let before = dir.appending(path: "before")
        copyDir(data, before)
        exportDefaults(suite: suite, to: before.appending(path: "defaults.plist"))

        // What 1.2 itself would show from Dec 16 on (each on a fresh copy, like the update).
        var view = ""
        for (y, m, d) in viewDays {
            let copy = dir.appending(path: "old-open-\(m)-\(d)")
            copyDir(before, copy)
            let s2 = "TasquelUpdate13-oldview-\(name)-\(m)-\(d)"
            let defaults2 = importDefaults(before.appending(path: "defaults.plist"), suite: s2)
            clock.set(y, m, d)
            let s = ChecklistStore(directory: copy, defaults: defaults2, now: { clock.now }, calendar: { clock.calendar }, appVersion: "1.2")
            s.navigateToDate(clock.now)
            view += dumpStore(s, clock: clock, from: clock.date(2026, 11, 30), weeks: 12, header: "opened \(y)-\(m)-\(d)")
            UserDefaults.standard.removePersistentDomain(forName: s2)
        }
        try view.write(to: dir.appending(path: "old-view.txt"), atomically: true, encoding: .utf8)

        // The other way: 1.3's saved files (written by the new driver into <scenario>/new-saved)
        // are read by OldReadsNew below.
    }
}
