import Foundation

// Shared by the 1.2 (old) and 1.3 (new) data-level drivers: a clock, and a dump of what
// the store shows, made only from API both versions have, so the two dumps can be diffed.

final class Clock {
    var now: Date
    let calendar: Calendar
    init(_ y: Int, _ m: Int, _ d: Int, hour: Int = 12) {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        calendar = c
        now = c.date(from: DateComponents(year: y, month: m, day: d, hour: hour))!
    }
    func set(_ y: Int, _ m: Int, _ d: Int, hour: Int = 12) {
        now = calendar.date(from: DateComponents(year: y, month: m, day: d, hour: hour))!
    }
    func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
    }
}

func fmt(_ v: Double?) -> String { v.map { String(format: "%g", $0) } ?? "nil" }

/// One line per task, in the order the card shows them.
func describe(_ t: ChecklistTask, firstWeekday: Int) -> String {
    var s = "  - [\(t.isCompleted ? "x" : " ")] \"\(t.title)\" type=\(t.taskType.rawValue) mode=\(t.mode.rawValue)"
    if t.isPinned { s += " PINNED" }
    if t.isListFolded { s += " folded" }
    if let d = t.dayOfWeek { s += " day=\(d)" }
    if let e = t.expiresOn { s += " date=\(e)\(t.expiresWithWeek ? "(week)" : "")" }
    if t.hasOwnTitle { s += " ownTitle" }
    if t.keepsDuplicate { s += " keepBoth" }
    if let r = t.dateRepeat { s += " repeat=\(r.rawValue)/\(t.dateRepeatDay.map(String.init) ?? "-")" }
    if t.isPastDue == true { s += " LATE" }
    if let l = t.link { s += " link=\(l.absoluteString)" }
    if t.modeBeforeThisWeekOnly != nil { s += " modeBefore=\(t.modeBeforeThisWeekOnly!.mode.rawValue)" }
    if t.taskType == .goal {
        s += " goal \(fmt(t.goalProgress))/\(fmt(t.goalTarget)) kind=\(t.goalKind.rawValue) unit=\(t.goalUnit ?? "-") step=\(fmt(t.goalStep)) stepUsed=\(fmt(t.goalStepOrAutomatic)) days=\(t.goalDays.map(String.init) ?? "nil") period=\(t.goalPeriod?.rawValue ?? "nil") limit=\(t.goalLimit ?? false) weekdays=\(t.goalWeekdays ?? []) dayProg=\(t.goalDayProgress ?? []) complete=\(t.goalIsComplete)"
    }
    for sub in t.subtasks { s += "\n      [\(sub.isCompleted ? "x" : " ")] \(sub.title)" }
    return s
}

func dumpStore(_ store: ChecklistStore, clock: Clock, from: Date, weeks: Int, header: String) -> String {
    var out = "# \(header)\n"
    out += "today=\(store.currentDay) firstWeekday=\(store.firstWeekday) appearance=\(store.appearanceMode.rawValue) retro=\(store.retroColor.rawValue) sort=\(store.categorySort.rawValue) welcomeSeen=\(store.hasSeenWelcome) reminders=\(store.remindsBeforeExpiry) calendar=\(store.calendarEventsEnabled) persistenceError=\(store.persistenceError ?? "nil")\n"
    out += "saved categories: \(store.savedCategories.map { "\($0.name)(\($0.symbol))" }.joined(separator: ", "))\n"
    out += "saved weeks: \(store.weeks.map { "\($0.startDay)" }.sorted().joined(separator: ", "))\n"
    out += "reminders:\n"
    for r in store.expiryReminders.sorted(by: { $0.day < $1.day || ($0.day == $1.day && $0.title < $1.title) }) {
        out += "  \(r.day) \(r.title) | \(r.body)\n"
    }
    let savedDate = store.selectedDate
    for i in 0..<weeks {
        let day = clock.calendar.date(byAdding: .day, value: 7 * i + 3, to: from)!
        store.navigateToDate(day)
        guard let week = store.selectedWeek else { out += "## week of \(day): nil\n"; continue }
        let stored = store.weeks.contains { $0.id == week.id }
        out += "## week \(week.startDay) \(stored ? "saved" : "preview")\n"
        for card in store.sortedCategories(week.categories) {
            out += "* \(card.name) (\(card.symbol))\(card.isPinned ? " PINNED" : "")\(card.isThisWeekOnly ? " THIS-WEEK-ONLY" : "")\n"
            for t in card.orderedTasks(firstWeekday: store.firstWeekday) {
                out += describe(t, firstWeekday: store.firstWeekday) + "\n"
            }
        }
    }
    store.navigateToDate(savedDate)
    return out
}

func copyDir(_ from: URL, _ to: URL) {
    try? FileManager.default.removeItem(at: to)
    try! FileManager.default.copyItem(at: from, to: to)
}

func exportDefaults(suite: String, to url: URL) {
    let dict = UserDefaults.standard.persistentDomain(forName: suite) ?? [:]
    (dict as NSDictionary).write(to: url, atomically: true)
}

/// A fresh suite holding what was exported.
func importDefaults(_ url: URL, suite: String) -> UserDefaults {
    UserDefaults.standard.removePersistentDomain(forName: suite)
    let dict = (NSDictionary(contentsOf: url) as? [String: Any]) ?? [:]
    UserDefaults.standard.setPersistentDomain(dict, forName: suite)
    return UserDefaults(suiteName: suite)!
}
