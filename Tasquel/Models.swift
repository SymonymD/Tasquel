import Foundation

// MARK: - Task Mode

enum TaskMode: String, Codable, CaseIterable {
    case carryOver
    case repeating
    /// This week only.
    case oneTime

    /// Menu order: this week only, then the two that reach into later weeks.
    static let ordered: [TaskMode] = [.oneTime, .carryOver, .repeating]

    var label: String {
        switch self {
        case .carryOver: "Carry Over"
        case .repeating: "Repeating"
        case .oneTime: "One-Time"
        }
    }

    var symbol: String {
        switch self {
        case .carryOver: "arrow.uturn.forward"
        case .repeating: "repeat"
        case .oneTime: "1.circle"
        }
    }

    var hint: String {
        switch self {
        case .carryOver: "Moves to next week if unfinished"
        case .repeating: "Comes back every week, unchecked"
        case .oneTime: "This week only"
        }
    }
}

// MARK: - Date Repeat

/// Every Month or Every Year (1.2 step 4: rent, bills, birthdays): a dated task that comes
/// back for its next date once its date has gone by, in the week of that date. Picked in the
/// date's calendar; a date on a weekly repeating task means every week until then instead, so
/// a date never repeats by month or year unless this was picked.
enum DateRepeat: String, Codable, CaseIterable {
    /// Every second week, on its date's weekday: "every other Tuesday" (the dates study,
    /// 2026-11-23: all four testers asked). An older build reads it as no repeat.
    case everyTwoWeeks
    case monthly
    /// Every month on its date's weekday and place in the month: the 2nd Saturday, the last
    /// Friday (`ChecklistTask.dateRepeatWeek`), or two places, the 2nd and 4th Monday
    /// (`places`; the user, 2026-12-11, "Scouts on the 2nd and 4th Monday"). An older build
    /// reads it as no repeat.
    case monthlyWeekday
    case yearly
    /// Every so many days, the task's `dateRepeatWeek` (2…3650): "cut hair every 40 days",
    /// "wash the car every 6 weeks" (42). The user, 2026-12-10: "every 40 days" made a goal of
    /// 40. An older build reads it as no repeat.
    case everyDays
    /// Every so many months on the day of the month, the task's `dateRepeatWeek` (2…120):
    /// "every 3 months", "quarterly", "every 2 years" (24). An older build reads it as no repeat.
    case everyMonths

    var label: String {
        switch self {
        case .everyTwoWeeks: "Every 2 Weeks"
        case .monthly, .monthlyWeekday: "Every Month"
        case .yearly: "Every Year"
        case .everyDays: "Every Few Days"
        case .everyMonths: "Every Few Months"
        }
    }

    /// "every month", for hints and VoiceOver.
    var words: String {
        switch self {
        case .everyTwoWeeks: "every 2 weeks"
        case .monthly, .monthlyWeekday: "every month"
        case .yearly: "every year"
        case .everyDays: "every few days"
        case .everyMonths: "every few months"
        }
    }

    /// Whether the kind keeps a number in the task's `dateRepeatWeek`: a weekday's place in
    /// the month, or the days or months between dates.
    var hasNumber: Bool { self == .monthlyWeekday || self == .everyDays || self == .everyMonths }

    /// `number` where `self` keeps it (`dateRepeatWeek`), else nil: a weekday's place 1…4 or -1,
    /// 2…3650 days, 2…120 months.
    func number(_ number: Int?) -> Int? {
        guard let number else { return nil }
        switch self {
        case .monthlyWeekday: return Self.places(number) != nil ? number : nil
        case .everyDays: return (2...3650).contains(number) ? number : nil
        case .everyMonths: return (2...120).contains(number) ? number : nil
        case .everyTwoWeeks, .monthly, .yearly: return nil
        }
    }

    /// The places in the month an Every Month on its weekday keeps (`ChecklistTask.dateRepeatWeek`):
    /// one, 1…4 or -1 (the last), or two a month, written as two digits, the earlier first and 5
    /// for the last (24: the 2nd and 4th; 35: the 3rd and the last). Nil for any other number.
    nonisolated static func places(_ week: Int?) -> [Int]? {
        guard let week else { return nil }
        if [1, 2, 3, 4, -1].contains(week) { return [week] }
        let first = week / 10, second = week % 10
        guard (1...4).contains(first), (2...5).contains(second), first < second else { return nil }
        return [first, second == 5 ? -1 : second]
    }

    /// Two places a month as `dateRepeatWeek` keeps them (`places`), in either order; nil for
    /// the same place twice.
    nonisolated static func twoAMonth(_ one: Int, _ other: Int) -> Int? {
        let digits = [one, other].map { $0 == -1 ? 5 : $0 }.sorted()
        guard digits[0] < digits[1] else { return nil }
        return places(digits[0] * 10 + digits[1]) != nil ? digits[0] * 10 + digits[1] : nil
    }

    /// Two places a month (`places`): dates about two weeks apart.
    func isTwoAMonth(_ week: Int?) -> Bool {
        self == .monthlyWeekday && (Self.places(week)?.count ?? 0) == 2
    }

    /// "every 40 days", "every 6 weeks", "every 3 months", "every 2 years" for `.everyDays` and
    /// `.everyMonths` with their number; nil otherwise.
    private func everyWords(_ week: Int?) -> String? {
        guard let n = number(week) else { return nil }
        switch self {
        // 7 days is Every Week, the date's Repeat menu's (the user, 2026-12-13).
        case .everyDays: return n == 7 ? "every week" : n % 7 == 0 ? "every \(n / 7) weeks" : "every \(n) days"
        case .everyMonths: return n % 12 == 0 ? "every \(n / 12) years" : "every \(n) months"
        default: return nil
        }
    }

    /// The same, capitalized: "Every 40 Days".
    private func everyLabel(_ week: Int?) -> String? {
        everyWords(week)?.split(separator: " ").map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ")
    }

    /// Roughly how many days apart its dates are, for the Hide Until choices.
    func daysApart(_ week: Int?) -> Int {
        switch self {
        case .everyTwoWeeks: 14
        case .monthly: 30
        case .monthlyWeekday: isTwoAMonth(week) ? 14 : 30
        case .yearly: 365
        case .everyDays: number(week) ?? 0
        case .everyMonths: (number(week) ?? 0) * 30
        }
    }

    // MARK: Words for a date (Every Month on its weekday says which)

    /// "every month on the second Saturday" for a date on its weekday's place in the month
    /// (`week`, else `date`'s own), for hints and VoiceOver; else `words`.
    func words(on date: DayKey?, week: Int?) -> String {
        if let every = everyWords(week) { return every }
        guard let (places, weekday) = weekdayPlace(on: date, week: week) else { return words }
        return "every month on the \(places.map(Self.spokenPlace).joined(separator: " and ")) \(Weekday.name(weekday, short: false))"
    }

    /// After the date in the calendar's summary and the options' hint: "every 2nd Saturday",
    /// "every last Saturday" ("Sat, Dec 12, then …"), on one line; else `words`. ("The 2nd
    /// Saturday of every month" took a second line on a 17 Pro, and the calendar's month went
    /// into scrolling, its last week cut off: the Task 6 review, 2026-12-10.) VoiceOver hears
    /// `words(on:week:)`, "every month on the second Saturday".
    func summaryWords(on date: DayKey?, week: Int?) -> String {
        if let every = everyWords(week) { return every }
        guard let (places, weekday) = weekdayPlace(on: date, week: week) else { return words }
        return "every \(Self.shortPlaces(places)) \(Weekday.name(weekday, short: false))"
    }

    /// The calendar's Repeat menu item for `date`: "Every Month (on the 12th)", "Every Month (on
    /// the 2nd Saturday)", like Google Calendar's (the design, 2026-12-09); else `label`. `day`:
    /// the day of the month Every Month repeats on where it isn't the date's (`dateRepeatDay`: a
    /// rent for the 31st is dated Nov 30 in November, and is "on the 31st"); nil, the date's.
    func menuLabel(on date: DayKey, week: Int?, day: Int? = nil) -> String {
        switch self {
        case .monthly: return "Every Month (on the \(WeekDayStrip.ordinal(day.flatMap { (1...31).contains($0) ? $0 : nil } ?? date.day)))"
        case .monthlyWeekday:
            guard let (places, weekday) = weekdayPlace(on: date, week: week) else { return label }
            return "Every Month (on the \(Self.shortPlaces(places)) \(Weekday.name(weekday, short: false)))"
        case .everyTwoWeeks, .yearly: return label
        case .everyDays, .everyMonths: return everyLabel(week) ?? label
        }
    }

    /// The closed menu's words: "Every 2nd Sat", "Every last Fri", short enough to keep Reminder
    /// beside it on an SE; else `label`.
    func closedLabel(on date: DayKey?, week: Int?) -> String {
        if let every = everyLabel(week) { return every }
        guard let (places, weekday) = weekdayPlace(on: date, week: week) else { return label }
        return "Every \(Self.shortPlaces(places)) \(Weekday.name(weekday))"
    }

    /// For `.monthlyWeekday` on `date`: its places in the month (`week`'s when it's one, else the
    /// date's own) and its weekday (1 Sunday … 7 Saturday), in the Gregorian calendar like every
    /// date shown. Nil for the other kinds, or with no date.
    private func weekdayPlace(on date: DayKey?, week: Int?) -> (places: [Int], weekday: Int)? {
        guard self == .monthlyWeekday, let date, let places = Self.places(self.week(week, for: date)) else { return nil }
        let calendar = Calendar.weekDates(in: TimeZone(identifier: "UTC")!)
        return (places, calendar.component(.weekday, from: date.date(in: calendar)))
    }

    /// "2nd", "2nd & 4th": places in the month, written.
    private static func shortPlaces(_ places: [Int]) -> String {
        places.map(shortPlace).joined(separator: " & ")
    }

    /// "second", "last": a place in the month, spoken.
    private static func spokenPlace(_ place: Int) -> String {
        switch place {
        case 1: "first"
        case 2: "second"
        case 3: "third"
        case 4: "fourth"
        default: "last"
        }
    }

    /// "2nd", "last": a place in the month, written.
    private static func shortPlace(_ place: Int) -> String {
        place == -1 ? "last" : WeekDayStrip.ordinal(place)
    }

    /// A weekday repeat's place for a newly picked date (the calendar keeps the kind as the date
    /// changes): the date's own, except that the last stays the last where the new date is
    /// its month's last of its weekday (the 26th, both the 4th and the last Saturday).
    nonisolated static func week(following old: Int?, to date: DayKey) -> Int {
        let utc = Calendar.weekDates(in: TimeZone(identifier: "UTC")!)
        // Two a month stay two a month while the new date is on one of them.
        if let old, let places = places(old), places.count == 2,
           places.contains(weekOfMonth(date)) || (places.contains(-1) && isLastOfItsWeekday(date, calendar: utc)) {
            return old
        }
        return old == -1 && isLastOfItsWeekday(date, calendar: utc) ? -1 : weekOfMonth(date)
    }

    /// The next date after `date` for a task set for the `day`th (1–31): a month later, or
    /// a year. A day the month doesn't have falls on its last day, so the 31st is Apr 30 and
    /// Feb 28 (29), then the 31st again; Feb 29 is Feb 28 in other years.
    func next(after date: DayKey, day: Int) -> DayKey {
        next(after: date, day: day, week: nil)
    }

    /// As `next(after:day:)`; `week` (1…4, or -1 for the last) is the place of the weekday in
    /// its month for `.monthlyWeekday`, else read from `date`.
    func next(after date: DayKey, day: Int, week: Int?) -> DayKey {
        switch self {
        case .everyTwoWeeks:
            return date.adding(days: 14)
        case .monthly:
            let month = date.month == 12 ? 1 : date.month + 1
            let year = date.month == 12 ? date.year + 1 : date.year
            return Self.clamped(year: year, month: month, day: day)
        case .monthlyWeekday:
            let calendar = Calendar.weekDates(in: TimeZone(identifier: "UTC")!)
            let weekday = calendar.component(.weekday, from: date.date(in: calendar))
            let month = date.month == 12 ? 1 : date.month + 1
            let year = date.month == 12 ? date.year + 1 : date.year
            // Two a month: the next of either place, later this month or in the next.
            if let places = Self.places(week), places.count == 2 {
                let later = [(date.year, date.month), (year, month)].flatMap { year, month in
                    places.compactMap { RelativeDate.weekdayOfMonth($0, weekday: weekday, month: month, year: year, calendar: calendar) }
                }
                if let next = later.filter({ $0 > date }).min() { return next }
            }
            // 1…4 and -1 always exist; the same weekday on the 1st-7th, and so on.
            return RelativeDate.weekdayOfMonth(Self.places(week)?.first ?? Self.weekOfMonth(date), weekday: weekday, month: month,
                                               year: year, calendar: calendar)
                ?? Self.clamped(year: year, month: month, day: day)
        case .yearly:
            return Self.clamped(year: date.year + 1, month: date.month, day: day)
        case .everyDays:
            return date.adding(days: number(week) ?? 1)
        case .everyMonths:
            let months = date.month - 1 + (number(week) ?? 1)
            return Self.clamped(year: date.year + months / 12, month: months % 12 + 1, day: day)
        }
    }

    /// The place in the month a task repeating this way keeps (`ChecklistTask.dateRepeatWeek`):
    /// for `.monthlyWeekday`, `week` when it's one (1…4, or -1 for the last), else `date`'s own
    /// (`weekOfMonth`); nil for the other kinds, which go by the day of the month.
    func week(_ week: Int?, for date: DayKey) -> Int? {
        if self == .everyDays || self == .everyMonths { return number(week) }
        guard self == .monthlyWeekday else { return nil }
        if let week, Self.places(week) != nil { return week }
        return Self.weekOfMonth(date)
    }

    /// Where `date`'s weekday falls in its month: 1…4 for days 1–28, -1 (the last) for 29–31.
    nonisolated static func weekOfMonth(_ date: DayKey) -> Int {
        date.day > 28 ? -1 : (date.day - 1) / 7 + 1
    }

    /// Whether no later day of the month has `date`'s weekday (the 4th Saturday that's also the last).
    nonisolated static func isLastOfItsWeekday(_ date: DayKey, calendar: Calendar) -> Bool {
        let utc = Calendar.weekDates(in: calendar.timeZone)
        let length = utc.range(of: .day, in: .month, for: date.date(in: calendar))?.count ?? 28
        return date.day + 7 > length
    }

    /// The first date after `date` that's `earliest` or later (months the app wasn't opened
    /// in are skipped).
    func next(after date: DayKey, day: Int, onOrAfter earliest: DayKey) -> DayKey {
        next(after: date, day: day, week: nil, onOrAfter: earliest)
    }

    func next(after date: DayKey, day: Int, week: Int?, onOrAfter earliest: DayKey) -> DayKey {
        // A weekday's place is read once, from the date it started from, so a 5th-week date
        // stays "the last" as it moves month to month.
        let week = week ?? (self == .monthlyWeekday ? Self.weekOfMonth(date) : nil)
        var next = self.next(after: date, day: day, week: week)
        // (At most a few hundred steps even for years away; bounded anyway.)
        for _ in 0..<2400 where next < earliest { next = self.next(after: next, day: day, week: week) }
        return next
    }

    /// When the next one comes back, for a task that carries over until its date (or repeats
    /// weekly until then): a week before an Every Month or Every 2 Weeks date, a month before an
    /// Every Year one (Dec 25's on Nov 25; Mar 31's on the last day of February). It's in its cards from that
    /// day's week on. (A one-time one comes back in its date's week, `ChecklistStore.placeNextDates`.)
    func comesBack(before date: DayKey) -> DayKey {
        comesBack(before: date, shows: nil) ?? date
    }

    /// The same with the task's Hide Until (`RepeatShows`): nil `shows` is the rule above;
    /// `.weekBefore` a week, `.monthBefore` a month (clamped); `.always` nil, at once. A repeat
    /// with no choice (Every 2 Weeks, two a month, every N days under four weeks) ignores it and
    /// comes back a week before, so the task is there in the week between: "Next Tue", then "Tue"
    /// (the user, 2026-12-11, "jump rope every other tuesday"; in its own week until then, the
    /// week between without it).
    func comesBack(before date: DayKey, shows: RepeatShows?, week: Int? = nil) -> DayKey? {
        if RepeatShows.choices(for: self, week: week).isEmpty { return date.adding(days: -7) }
        switch shows {
        case .always:
            return nil
        case .weekBefore:
            return date.adding(days: -7)
        case .monthBefore:
            return Self.monthBefore(date)
        case .weekOf:
            return date
        // Every Week with none picked: Don't Hide (Week Of only when picked; the user, 2026-12-13).
        case nil where self == .everyDays && week == 7:
            return nil
        case nil:
            return self == .yearly ? Self.monthBefore(date) : date.adding(days: -7)
        }
    }

    private nonisolated static func monthBefore(_ date: DayKey) -> DayKey {
        let month = date.month == 1 ? 12 : date.month - 1
        let year = date.month == 1 ? date.year - 1 : date.year
        return clamped(year: year, month: month, day: date.day)
    }

    /// "a week", "a month": how far ahead the next one comes back (`comesBack(before:)`), for Help
    /// and hints.
    var lead: String {
        switch self {
        case .everyTwoWeeks: "a week"
        case .monthly, .monthlyWeekday: "a week"
        case .yearly: "a month"
        case .everyDays, .everyMonths: "a week"
        }
    }

    /// The `day`th of the month, or its last day when it's shorter.
    static func clamped(year: Int, month: Int, day: Int) -> DayKey {
        let calendar = Calendar.weekDates(in: TimeZone(identifier: "UTC")!)
        let first = calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? .distantPast
        let length = calendar.range(of: .day, in: .month, for: first)?.count ?? 28
        return DayKey(year: year, month: month, day: min(max(day, 1), length))
    }
}

// MARK: - Hide Until

/// When the next one of a date that repeats shows in its cards (a task's `dateRepeatShows`):
/// a week or a month before its date, or at once. Nil on a task: the kind's own rule
/// (`DateRepeat.comesBack`). Every 2 Weeks has no choice.
/// Hide Until's question, for ContentView's pop-up (`ChecklistStore.hideUntilQuestion`): the task
/// asking, its choices, and its date and repeat in words ("Sun, Jan 10, then every month").
nonisolated struct HideUntilQuestion: Equatable, Identifiable {
    let categoryID: UUID
    let taskID: UUID
    let title: String
    let choices: [RepeatShows]
    let when: String
    var id: UUID { taskID }
}

nonisolated enum RepeatShows: String, Codable, CaseIterable {
    /// `weekOf`: Every Week's, hidden until its date's week (the user, 2026-12-13: a Repeating
    /// task given a date, with no other instructions, "a 'Week of' option for Hide Until"; the
    /// calendar says "Week of Dec 14"). Older builds read it as none, a week before.
    case weekBefore, monthBefore, always, weekOf

    var label: String {
        switch self {
        case .weekBefore: "1 Week Before"
        case .monthBefore: "1 Month Before"
        case .weekOf: "Week Of"
        // "Don't Hide", not "Show Always" (the user, 2026-12-10). The case keeps its name.
        case .always: "Don't Hide"
        }
    }

    /// The choices `repeats` offers (`week`: its number, for Every N Days and Every N Months):
    /// none under four weeks apart (Every 2 Weeks, every 3 days: each comes a week before,
    /// `DateRepeat.comesBack`), a week before from four weeks, a month before too from about two
    /// months.
    static func choices(for repeats: DateRepeat, week: Int? = nil) -> [RepeatShows] {
        switch repeats {
        // Every Week: every week (Don't Hide, the default), or hidden until its first date's
        // week when Week Of is picked (the calendar offers it a Repeating task dated after this
        // week; `ExpiryPicker.hideChoices`).
        case .everyDays where week == 7: return [.weekOf, .always]
        // Two a month are about two weeks apart: each a week before, as Every 2 Weeks.
        case .monthlyWeekday where repeats.isTwoAMonth(week): return []
        case .monthly, .monthlyWeekday: return [.weekBefore, .always]
        case .yearly: return [.weekBefore, .monthBefore, .always]
        case .everyTwoWeeks: return []
        case .everyDays, .everyMonths:
            let days = repeats.daysApart(week)
            return days < 28 ? [] : days < 60 ? [.weekBefore, .always] : [.weekBefore, .monthBefore, .always]
        }
    }

    /// The choice no choice saved reads as (`DateRepeat.comesBack(before:shows: nil)`): a week
    /// before for Every Month, a month before for Every Year; nil for a kind with no choice.
    static func defaultChoice(for repeats: DateRepeat, week: Int? = nil) -> RepeatShows? {
        switch repeats {
        case .monthlyWeekday where repeats.isTwoAMonth(week): nil
        case .monthly, .monthlyWeekday: .weekBefore
        case .yearly: .monthBefore
        case .everyTwoWeeks: nil
        // Every Week: none saved is Don't Hide, there every week from now (the user, 2026-12-13:
        // "have the hide option of 'Week of'", an option, not what a date does by itself).
        case .everyDays where week == 7: .always
        case .everyDays, .everyMonths: choices(for: repeats, week: week).isEmpty ? nil : .weekBefore
        }
    }

    /// `shows` where `repeats` offers it, else nil (the kind's default): a choice outlives a
    /// change of kind only where the new kind has it (an Every Year task's 1 Month Before, made
    /// Every Month, reads as a week before).
    static func kept(_ shows: RepeatShows?, for repeats: DateRepeat?, week: Int? = nil) -> RepeatShows? {
        guard let shows, let repeats, choices(for: repeats, week: week).contains(shows) else { return nil }
        return shows
    }
}

// MARK: - Task Type

enum TaskType: String, Codable, CaseIterable {
    case checkbox
    case goal
    /// A checklist of items (stored as sub-tasks) that checks itself off when every item is checked.
    case list

    var label: String {
        switch self {
        case .checkbox: "Checkbox"
        case .goal: "Goal"
        case .list: "List"
        }
    }

    var symbol: String {
        switch self {
        case .checkbox: "checkmark.circle"
        case .goal: "target"
        case .list: "list.bullet"
        }
    }
}

// MARK: - Goal Unit

/// How category cards are ordered on the main screen.
enum CategorySortOrder: String, Codable, CaseIterable {
    /// As the user arranged them (hold and drag).
    case manual
    /// Most recently edited first.
    case recentFirst
    /// Least recently edited first.
    case oldestFirst

    var label: String {
        switch self {
        case .manual: "Manual"
        case .recentFirst: "Recently Edited First"
        case .oldestFirst: "Least Recently Edited First"
        }
    }
}

/// What a goal counts. Time goals store their target and progress in minutes.
extension GoalUnitKind {
    /// An amount without floating-point dust: ten steps of 0.1 make 1, not 0.9999999999999999
    /// (shown as "1/1" but never met), and three back from 0.3 make 0, not 2.8e-17.
    static func cleaned(_ value: Double) -> Double {
        guard value.isFinite else { return value }
        return (value * 1_000_000).rounded() / 1_000_000
    }
}

/// A goal counted for the week (a total) or per day (dots): `ChecklistTask.goalPeriod`.
/// A value this version doesn't know reads as Week.
enum GoalPeriod: String, Codable, CaseIterable {
    case week
    case day

    var label: String { self == .week ? "Week" : "Day" }

    init(from decoder: Decoder) throws {
        self = GoalPeriod(rawValue: (try? decoder.singleValueContainer().decode(String.self)) ?? "") ?? .week
    }
}

enum GoalUnitKind: String, Codable, CaseIterable {
    case quantity
    case time
    case custom

    var label: String {
        switch self {
        case .quantity: "Quantity"
        case .time: "Time"
        case .custom: "Custom"
        }
    }

    /// The largest goal target or progress (minutes, for time goals). Keeps numbers
    /// readable and well inside what formatting can handle.
    static let maxValue: Double = 999_999

    /// An amount carried across a switch to or from Time: a count of 2 is 2 hours, 70 minutes
    /// is 1.17 (to two places, as a number field shows it); other switches keep it. The one
    /// rule for a goal's progress (the editor's, and its repeating copies' in later weeks).
    static func converted(_ value: Double, from old: GoalUnitKind, to new: GoalUnitKind) -> Double {
        guard (old == .time) != (new == .time), value.isFinite else { return value }
        return new == .time ? min((value * 60).rounded(), maxValue) : (value / 60 * 100).rounded() / 100
    }

    /// A goal value for display: "1h 30m" for time, otherwise the number with up to two
    /// decimals and no trailing ".0" ("2.5", "3").
    func format(_ value: Double) -> String {
        let value = value.isFinite ? min(max(value, 0), Self.maxValue) : 0
        guard self == .time else {
            return value.formatted(.number.precision(.fractionLength(0...2)))
        }
        let minutes = Int(value.rounded())
        let hours = minutes / 60, remainder = minutes % 60
        if hours == 0 { return "\(remainder)m" }
        return remainder == 0 ? "\(hours)h" : "\(hours)h \(remainder)m"
    }
}

// MARK: - Goal Numbers

enum GoalNumber {
    /// Reads a typed amount in the user's locale ("2,5" in German, "2.5" or "1,000" in
    /// English). Falls back to a plain "2.5", which can be typed or pasted anywhere.
    static func parse(_ text: String, locale: Locale = .current) -> Double? {
        let text = text.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return nil }
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        let value = formatter.number(from: text)?.doubleValue ?? Double(text)
        guard let value, value.isFinite else { return nil }
        return value
    }

    /// A saved amount for an input field, in the user's locale: "5", "2,5", no grouping.
    static func fieldText(_ value: Double, locale: Locale = .current) -> String {
        let value = value.isFinite ? min(max(value, 0), GoalUnitKind.maxValue) : 0
        return value.formatted(.number.precision(.fractionLength(0...2)).grouping(.never).locale(locale))
    }
}

// MARK: - Sub-Task

struct SubTask: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var isCompleted: Bool = false
    /// Kept beside another item of its name (the Duplicate mark's Keep Both): not marked while
    /// every item of that name is kept. Copies take it. (`ChecklistTask.keepsDuplicate`)
    var keepsDuplicate = false
    /// Its link (`TaskLink`), as a task's: a Spotify Tracks list of links (the user,
    /// 2026-11-19). Copies keep it; an untouched copy's item follows a new one
    /// (`ChecklistStore.itemPairs`).
    var link: URL? = nil
    /// Its check's place in the order its task's items were checked (1, 2, 3…; the latest
    /// highest), for its place among the checked: the latest first (the user, 2026-12-06).
    /// Nil while unchecked, and for checks from before 1.3. A number, not a time: saved
    /// times keep whole seconds, and two checks in one second came back tied.
    var checkNumber: Int? = nil

    /// A following copy's item, taking its source item's link and Keep Both (the Duplicate
    /// mark's); its own ID, name and check stay.
    func following(_ source: SubTask) -> SubTask {
        var item = self
        item.link = source.link
        item.keepsDuplicate = source.keepsDuplicate
        return item
    }

    /// Items as shown (Settings ▸ Sort Checked Items, the user's ask, 2026-11-18, as Notes
    /// does): with `checkedLast`, the unchecked ones first in their saved order, so an
    /// unchecked item goes back to its place, then the checked, the latest check first (the
    /// user, 2026-12-06: "the checked-off item should be moved to the top of the checked list
    /// items"); ones checked together (the list's own check), and ones from before 1.3 (no
    /// number, after the rest), in their saved order. Only how they're shown: `subtasks`
    /// never moves.
    static func shown(_ items: [SubTask], checkedLast: Bool) -> [SubTask] {
        guard checkedLast else { return items }
        let checked = items.enumerated().filter { $0.element.isCompleted }.sorted { a, b in
            let (na, nb) = (a.element.checkNumber ?? 0, b.element.checkNumber ?? 0)
            return na != nb ? na > nb : a.offset < b.offset
        }
        return items.filter { !$0.isCompleted } + checked.map(\.element)
    }
}

// MARK: - Models

struct ChecklistTask: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var isCompleted: Bool = false
    var mode: TaskMode = .carryOver
    var subtasks: [SubTask] = []
    var taskType: TaskType = .checkbox
    var goalTarget: Double? = nil
    var goalProgress: Double? = nil
    var goalUnit: String? = nil
    /// What the goal counts. `nil` for goals saved before units had a kind; see `goalKind`.
    var goalUnitKind: GoalUnitKind? = nil
    /// How much the goal's + and − buttons add or take away (minutes for time goals).
    /// `nil` picks one from the target.
    var goalStep: Double? = nil
    /// For a Day goal (`goalPeriod`): how many days of the week it needs (1…7; nil is 7).
    /// A Week goal has no days (1.1.1's Smart Add saved them with a step; they're kept, unused).
    var goalDays: Int? = nil
    /// Week (nil, the default: a total for the week, made up on any day) or Day (a day's
    /// amount, `goalTarget`, on `goalDays` days, shown as dots). The user, 2026-11-23: "I have
    /// 49 pullups as a goal for the week, working out to 7 a day. some days I don't feel up to
    /// it, and make up for it the next day", and dots for "meditate on mon, wed, fri".
    var goalPeriod: GoalPeriod? = nil
    /// For a Day goal set up partway through its week: the days it can count there, the
    /// calendar's weekdays from the day it was set up to the week's end (a Wednesday in a week
    /// from Monday: Wed, Thu, Fri, Sat, Sun). That week it needs no more than these, so the
    /// days before it don't count against it (Dev and Walt, the goals study, 2026-11-23:
    /// started on a Wednesday, "2/7 days"), and of its planned days only these (Walt's "Mon and
    /// Thu", set up on a Wednesday, needed 2 that week, the conflicts study, 2026-11-25). The
    /// days themselves, not a count: a count read from the week's first day lit the wrong days
    /// once the week started on Sunday instead (Nadia, the same study). Nil: the whole week.
    /// Copies in later weeks have none.
    var goalOpenWeekdays: [Int]? = nil
    /// A Day goal's planned days, the calendar's weekdays (1 Sunday … 7 Saturday): "Mon, Wed,
    /// Fri", weekdays (Sofia, Amara and Lena, the goals study, 2026-11-24: "Mon, Wed, Fri"
    /// became any 3 days, and Tuesday asked for the podcast). Its days needed are as many;
    /// a day off the plan still counts. Nil: any days (`goalDays` of them).
    var goalWeekdays: [Int]? = nil
    /// A goal to stay under, `goalTarget` the most: "Admin no more than 4 hours", "Calories
    /// under 2,300 a day" (Amara and Jamal, the goals study, 2026-11-24: going over was
    /// "done"). It's never checked off; a week (or a day) kept under is met. Nil: a goal to reach.
    var goalLimit: Bool? = nil
    /// What was logged on each day of the task's week: seven amounts, Sunday first (the
    /// calendar's weekday − 1). + and a typed amount go to today. `goalProgress` stays the
    /// week's total and can hold more than these: progress with no day (from before days were
    /// kept, carried from another week, or logged in a week that isn't the current one).
    var goalDayProgress: [Double]? = nil
    /// Amounts logged on days no longer in the task's week, by date ("yyyy-MM-dd"): a
    /// week-start change moved the week off them (`ChecklistStore.keepGoalDaysAfterWeekShift`).
    /// Counted in `goalProgress`, on no day; one whose date is in the week again after another
    /// change goes back onto its day, so switching back restores every day (the user, 2026-11-27:
    /// amounts keep their dates). Never copied to another week's task. Nil: none.
    var goalOffWeekProgress: [String: Double]? = nil
    /// For a task carried over from the week before: the task it was copied from.
    var carriedFrom: UUID? = nil
    /// For a repeating task's copy in a later week: the task it repeats, so renames and
    /// other changes reach the copy instead of adding a second one.
    var repeatsFrom: UUID? = nil
    /// Set when the user adds or changes the task in its own week. Syncing with the week
    /// before then leaves it as it is: it isn't updated, removed, or adopted as a copy.
    var isUserEdited = false
    /// A copy renamed in its own week keeps that name. A rename alone doesn't make it the
    /// user's own (`isUserEdited`): syncing with the week before still updates everything else
    /// in it, and it leaves with its source like any copy (the user's choice, 2026-11-12:
    /// "Bugs 1.0.2" this week, next week's copy renamed "Bugs 1.0.3", what's left of 1.0.2
    /// still going to 1.0.3). Renamed back to its source's name, it follows renames again.
    var hasOwnTitle = false
    /// In a "This week only" card: the mode the task had before it was made one-time there,
    /// put back when This week only is turned off. Nil for other tasks.
    var modeBeforeThisWeekOnly: SavedMode? = nil
    /// A list with its items folded away (its chevron). Not an edit: it doesn't make the task
    /// the user's own. Copies made for later weeks take it with them. Only lists fold.
    var isListFolded = false
    /// Pinned to the top of its card (in the card's edit mode, up to `Category.maxPinnedTasks`).
    /// Not an edit, like a fold, and copies made for later weeks take it with them.
    var isPinned = false
    /// The task's last day: picked with the calendar in its card's edit mode, as a date or as a
    /// week (its last day). Past it, it stays in its card, ran out (`hasRunOut`), until the
    /// week ends, and never carries over or repeats into a week after it; earlier weeks keep
    /// it. Nil: it doesn't expire.
    var expiresOn: DayKey? = nil
    /// The day the expiration was set (once for the checkbox's ring, which went 2026-11-23).
    var expirySetOn: DayKey? = nil
    /// The expiration was picked as a whole week (`expiresOn` is that week's last day).
    var expiresWithWeek = false
    /// The day of the week it's for, as the calendar's weekday (1 Sunday … 7 Saturday), so
    /// it stays the same day whichever day weeks start on. Picked in the type and mode
    /// picker (or from Smart Add's "on Friday"); copies in later weeks keep it. Nil: any day.
    var dayOfWeek: Int? = nil
    /// The day `dayOfWeek` was picked for this task, so a day given after it had gone by
    /// this week isn't "late": nothing was missed (on a Saturday, "every Tuesday" for the
    /// trash showed "Tue · late" at once, 2026-11-14). Copies don't take it.
    var daySetOn: DayKey? = nil
    /// The day a date in a later week took away (`setTaskDate`: a day and a date are one choice),
    /// given back when the date goes (the user's pick 15a, the logic test of 2026-12-13: Felix's
    /// "Call grandma" Friday 6 PM, given Oct 30 and then Remove Date, was any day, its alert
    /// every day). A day set since forgets it. Copies keep it.
    var dayBeforeDate: Int? = nil
    /// Its date came from a day picked or typed (a day is a date off Repeating, 2026-12-13):
    /// made Repeating, the date goes and the day stays every week's. Any date set since forgets
    /// it (`setTaskExpiry`). Copies keep it.
    var dateIsDay: Bool? = nil
    /// Its reminders switched off (the options' and the calendar's switch beside Reminder; JB,
    /// 2026-12-13): neither its own alert nor a date reminder notifies, both kept for switching
    /// back on. Copies keep it.
    var remindersOff: Bool? = nil
    /// A time of day, in minutes after midnight (1.3 step 5, a time and an alert on a task):
    /// shown beside its day, the task's day being its day, or today's for one with none.
    /// Copies in later weeks keep it. Nil: no time. Its alert notifies on the days in
    /// `alertsOn` (`ChecklistStore.timeAlerts`).
    var timeOfDay: Int? = nil
    /// With a time: an alert that many minutes before it (0 at the time). Nil: no alert.
    var alertMinutesBefore: Int? = nil
    /// With a time: an alert at a date and time of its own (Custom… on the Time page), in
    /// place of `alertMinutesBefore`'s (1.3; the user, 2026-12-08). One notification then.
    var alertAt: AlertMoment? = nil

    /// An alert of its own, before its time or at a date and time: in place of Settings'
    /// reminder before its date (`ChecklistStore.expiryReminders`).
    var hasOwnAlert: Bool { usedTime != nil && (alertMinutesBefore != nil || alertAt != nil) }
    /// Kept beside another task of its name in its card (the Duplicate mark's Keep Both, the
    /// user's ask, 2026-11-18): not marked while every task of that name and day is kept, and a
    /// new one marks them all again. Not an edit, like a pin; copies take it, so next week's
    /// aren't marked either.
    var keepsDuplicate = false
    /// Its link (`TaskLink`, 1.2): opened from the button after its name. Copies keep it and
    /// follow it, like the name. Nil: none.
    var link: URL? = nil
    /// Add Cancel Link's ✕ (`offersCancelLink`): no more offers. Not an edit; copies take it.
    var skipsCancelLink = false

    /// A checkbox still to do, with no link, whose name is about ending a subscription or
    /// trial of a service Tasquel has no page for (`CancelLink.offersLink`): its row offers
    /// Add Cancel Link, until one is added or its ✕ is tapped (1.3; the user, 2026-12-06).
    var offersCancelLink: Bool {
        taskType == .checkbox && link == nil && !skipsCancelLink && !isCompleted && CancelLink.offersLink(for: title)
    }
    /// Every Month or Every Year (1.2 step 4): once its date (`expiresOn`) has gone by, a new,
    /// unchecked task like it goes into the week of its next date, with that date, and this one
    /// stops repeating (it's history in its own week). Only with a date, and only One-Time: the
    /// task lives in the week of each date. Nil: the date doesn't repeat.
    var dateRepeat: DateRepeat? = nil
    /// The day of the month it was set for, so a task for the 31st falls on Apr 30 and comes
    /// back to the 31st in May. Nil: `expiresOn`'s day.
    var dateRepeatDay: Int? = nil
    /// The repeat's number (`DateRepeat.number`): with `.monthlyWeekday`, which of its weekday
    /// in the month, 1…4 or -1 for the last (nil: read from the date's day, a 29th–31st is the
    /// last); with `.everyDays` and `.everyMonths`, the days or months between its dates.
    /// (The key kept its first name, from 1.3's weekday repeats.)
    var dateRepeatWeek: Int? = nil
    /// Hide Until: when the next one of a date that repeats shows. Nil: the kind's own rule
    /// (a week before an Every Month date, a month before an Every Year one).
    var dateRepeatShows: RepeatShows? = nil
    /// Hide Until's question (a pop-up since 2026-12-10, `ChecklistStore.hideUntilQuestion`; a
    /// line under the name before, the user's sketch): asked once the task gets Every Month (either kind) or Every Year in a
    /// mode other than One-Time (`newlyAsksHideUntil`), from Smart Add, Return or the add row's
    /// calendar (`ChecklistStore.placeParsedTask`), or its own calendar and a date offered
    /// (`ChecklistStore.setDateRepeat`), and kept until it's answered
    /// (`ChecklistStore.setHideUntil`) or the repeat ends. Saved; copies don't take it (not in
    /// `takeExpiry`). Nil: not asked. Kept through a change to One-Time on purpose (Just this
    /// week turned off puts the mode back, and the question with it), so the row asks only
    /// while the task isn't One-Time.
    var asksHideUntil: Bool? = nil
    /// Its date, which repeats, went by with it unfinished: an unpaid bill. It doesn't run out;
    /// it carries over, late, until it's checked off, and the next one still comes (Rosa, the
    /// conflicts study, 2026-11-25: a bill that "ran out" was a dealbreaker). Set when its next
    /// one is placed (`ChecklistStore.placeNextDates`); a new date takes it away. Copies take it.
    var isPastDue: Bool? = nil
    /// A date of a repeat that went by unfinished: kept, late, until its next one comes. The
    /// first day of the week holding its line's next one (`ChecklistStore.placeNextDates`):
    /// from that week on it's gone (`isExpired`), so it doesn't carry over into it, and Last
    /// Week lists it as missed ("missed Dec 18 · next Jan 1"). Not a bill: unpaid, a bill stays
    /// until it's paid (`isPastDue`). The user's pick (b), the switcher study of 2026-12-12:
    /// Theo's shifts and union meeting, Jordan's recycling and allowance, Marcus's expense
    /// report stayed "late" beside their next ones for weeks, each marked Duplicate. Copies
    /// take it; a new date takes it away.
    var givesWayIn: DayKey? = nil
    /// Dates of its repeat skipped (`ChecklistStore.skipDate`; the user's pick (a), the switcher
    /// study of 2026-12-12: Christmas's handoff, a traded shift, the Christmas Eve retro, a
    /// paused bill): its next date steps over them (`nextRepeatDate`). Copies take it.
    var skipsDates: [DayKey]? = nil
    /// Its items were checked or unchecked in its own week. A repeating list comes back with
    /// its checks (d4016f8; the user, 2026-11-26: "make sure it comes back checked", a standing
    /// grocery list unchecked item by item for what's needed), and a later week's untouched
    /// copy keeps taking its source's checks (`followingRepeating`) until its own are changed:
    /// a week saved ahead came back as it was saved, unticked, while a new week came back
    /// ticked (Riley, the release study, 2026-11-26). Copies don't take it. Nil: not changed.
    var checksChangedHere: Bool? = nil
    /// A date Smart Add found in the words, offered on the task's line until it's set or
    /// dismissed (`OfferedDate`). Not an edit. Nil: none.
    var offeredDate: OfferedDate? = nil

    /// Whether the list's items are folded away right now (another type keeps the setting
    /// but always shows its sub-tasks).
    var isFolded: Bool { taskType == .list && isListFolded }

    /// A task's mode as it was, and whether the user had changed the task, so turning This
    /// week only off leaves it exactly as before.
    struct SavedMode: Codable, Equatable {
        var mode: TaskMode
        var wasUserEdited: Bool
    }

    /// The mode syncing goes by: a copy made one-time in a This week only card still
    /// follows (or leaves with) its source by the mode it had, and stays deleted like one.
    var syncMode: TaskMode { modeBeforeThisWeekOnly?.mode ?? mode }

    /// A bill: an Every Month date on a day of the month, or every so many months (the user's
    /// pick 18a, the logic test of 2026-12-12: Marco's quarterly hood cleaning, set One-Time, ran
    /// out unpaid), on a task that isn't Repeating or a goal. Unpaid, it stays past its date,
    /// late (`markUnpaidBills`), so its reminder says it's due. Any other date that repeats is a
    /// day it's on, Every Month on a weekday too, once or twice a month (the user, 2026-12-13:
    /// "first Tuesday" is a meeting, and bills fall on a date; Theo's union meeting stayed late
    /// beside the next one): missed, it gives way to its next one (Missed dates).
    var staysUntilPaid: Bool {
        (dateRepeat == .monthly || dateRepeat == .everyMonths) && syncMode != .repeating && taskType != .goal
    }

    /// A deadline: a Carry Over task with a date. Past it, it stays, late, until it's done,
    /// as an unpaid bill does, and carries over with it (the user's pick, 2026-12-08, after
    /// the switcher study: Dana's "Return library books by Thu" ran out while she was away).
    /// A One-Time task's date is when it's for: past it, it goes after its week ("was Dec 17").
    /// A date that repeats too: the one gone by stays, late, until its next one comes, then
    /// gives way (`givesWayIn`; the user's pick (b), the switcher study of 2026-12-12), two a
    /// month as well (it ran out on its day, the pick 16a of that morning's logic test). A bill
    /// stays until it's paid. "A Christmas gift list would also stay late after Christmas until
    /// you check it off" (the user, knowingly): its next one comes back a month before next
    /// Christmas.
    var staysUntilDone: Bool {
        expiresOn != nil && syncMode == .carryOver
    }

    /// Its date is when it's due, not a day it's on: a bill until it's paid, or a deadline
    /// whose date doesn't repeat ("Return library books is due tomorrow"). Any other date that
    /// repeats gives way to its next one (Missed dates), so it's a day it's on: "Jack's
    /// birthday is tomorrow" (the user, 2026-12-13; it said "is due tomorrow").
    var isDue: Bool {
        staysUntilPaid || (staysUntilDone && dateRepeat == nil)
    }

    /// The goal's unit kind. Older goals count a quantity, or a custom unit if one was typed.
    var goalKind: GoalUnitKind {
        goalUnitKind ?? ((goalUnit ?? "").isEmpty ? .quantity : .custom)
    }

    /// Something done on a copy in its own week: checked, an item checked, or (a repeating
    /// copy, which starts from zero) goal progress. Sync leaves it; Just this week keeps it.
    var isStartedCopy: Bool {
        isCompleted || subtasks.contains(where: \.isCompleted) || (syncMode == .repeating && (goalProgress ?? 0) != 0)
    }

    /// The unit name shown after the numbers (custom goals only).
    var goalUnitLabel: String? {
        guard goalKind == .custom, let unit = goalUnit, !unit.isEmpty else { return nil }
        return unit
    }

    /// A Day goal's amount on `weekday` (today's, in the current week): "1/2 today", "20m /
    /// 30m today", "1h / 2h max today". A closed card said "0/5 days" with today half done, so
    /// a pill logged "didn't save" (Walt, the conflicts study, 2026-11-25). A limit gone over
    /// says by how much, "30m over today", and a day off its plan with nothing logged, "off
    /// today", as the open card does: they said "2h 30m / 2h max today" in grey and "0/1
    /// today" on a rest day (Dev, the release study, 2026-11-26).
    func goalTodayFraction(weekday: Int) -> String {
        let amount = goalProgress(onWeekday: weekday), most = goalTarget ?? 0
        if goalIsOver(onWeekday: weekday) { return "\(goalKind.format(amount - most)) over today" }
        if amount == 0, !goalPlans(weekday: weekday) { return "off today" }
        let logged = goalKind.format(amount)
        let target = goalKind.format(most) + (isLimitGoal ? " max" : "")
        return (goalKind == .time ? "\(logged) / \(target)" : "\(logged)/\(target)") + " today"
    }

    /// What a closed card and the drop-down say of a goal so far: `goalFraction`, or in the
    /// current week a Day goal's today (`goalTodayFraction`); `today` is that day, if the week
    /// is the current one.
    func goalShownFraction(today: DayKey?, calendar: Calendar) -> String {
        guard isDayGoal, let today else { return goalFraction }
        return goalTodayFraction(weekday: calendar.component(.weekday, from: today.date(in: calendar)))
    }

    /// A limit gone over in what `goalShownFraction` says, shown orange (`Theme.late`): a Week
    /// limit's total, or a Day limit's today in the current week.
    func goalShownIsOver(today: DayKey?, calendar: Calendar) -> Bool {
        guard isLimitGoal else { return false }
        guard isDayGoal else { return goalIsOver }
        guard let today else { return false }
        return goalIsOver(onWeekday: calendar.component(.weekday, from: today.date(in: calendar)))
    }

    var goalFraction: String {
        if isDayGoal { return "\(goalDaysMet)/\(goalDaysNeeded) \(goalDaysNeeded == 1 ? "day" : "days")" }
        let progress = goalKind.format(goalProgress ?? 0)
        let target = goalKind.format(goalTarget ?? 0) + (isLimitGoal ? " max" : "")
        return goalKind == .time ? "\(progress) / \(target)" : "\(progress)/\(target)"
    }

    /// Met: a Week goal's total reaches its target; a Day goal's day's amount is reached on as
    /// many days as it needs (any days of the week). A limit is never checked off: it's kept
    /// (`goalIsKept`), or not, as the week goes.
    var goalIsComplete: Bool {
        guard let target = goalTarget, target > 0, !isLimitGoal else { return false }
        if isDayGoal { return goalDaysMet >= goalDaysNeeded }
        return (goalProgress ?? 0) >= target - 1e-9
    }

    /// A goal to stay under (`goalLimit`).
    var isLimitGoal: Bool { taskType == .goal && goalLimit == true }

    /// A limit kept so far: a Week limit's total no more than its most; a Day limit kept on as
    /// many days as it needs (a day kept: something logged, no more than the most).
    var goalIsKept: Bool {
        guard isLimitGoal, let target = goalTarget, target > 0 else { return false }
        if isDayGoal { return goalDaysMet >= goalDaysNeeded }
        return (goalProgress ?? 0) <= target + 1e-9
    }

    /// A limit gone over: a Week limit's total, or that day's amount (`goalIsOver(onWeekday:)`).
    var goalIsOver: Bool {
        guard isLimitGoal, !isDayGoal, let target = goalTarget, target > 0 else { return false }
        return (goalProgress ?? 0) > target + 1e-9
    }

    /// A limit gone over at all: a Week limit's total, or a Day limit's day.
    var goalWentOver: Bool { isDayGoal ? (1...7).contains { goalIsOver(onWeekday: $0) } : goalIsOver }

    func goalIsOver(onWeekday weekday: Int) -> Bool {
        guard isLimitGoal, let target = goalTarget, target > 0 else { return false }
        return goalProgress(onWeekday: weekday) > target + 1e-9
    }

    /// Met, or kept for a limit: what Last Week counts as done.
    var goalWasMet: Bool { isLimitGoal ? goalIsKept : goalIsComplete }

    /// A goal counted per day (`goalPeriod`).
    var isDayGoal: Bool { taskType == .goal && goalPeriod == .day }

    /// Whether it takes a time of day: not a goal (JB, 2026-12-15: "run 15 miles" at 9:04 AM
    /// showed orange, its bell jingling; "Can we just omit time/alert for weekly goals?", every
    /// goal counting by the week, days or none), save a days task, a day's tick on its days
    /// ("soccer practice tues thurs 4:30pm", the user, 2026-12-10; "study for CFP every day at
    /// 4pm", 2026-12-12), which is a goal only underneath (JB, 2026-12-15, on a decision card:
    /// "Keep time for days tasks"). A daily reminder for goals waits for
    /// a fitness package (the 1.3 plan's later list). `takesTime(type:isDaysTask:)` for the
    /// options and Smart Add.
    var takesTime: Bool { Self.takesTime(type: taskType, isDaysTask: isDaysTask) }

    nonisolated static func takesTime(type: TaskType, isDaysTask: Bool) -> Bool {
        type != .goal || isDaysTask
    }

    /// Its time of day where it takes one (`takesTime`), else nil: a time saved on a goal
    /// before 2026-12-15 is kept, coming back if it's made a checkbox or a list, but shows
    /// nothing and never alerts meanwhile (its pending alerts go at the next update, as
    /// `timeAlerts` no longer lists them).
    var usedTime: Int? { takesTime ? timeOfDay : nil }

    /// A days task: a Day goal of once a day with no unit, from days alone ("soccer practice
    /// tues thurs 4:30pm", "Meditate daily", "Gym 3 days a week"). Its row has the week's dots,
    /// its days outlined, a tap ticking one, and no steps; Smart Add opens no goal settings for it
    /// (the user, 2026-12-10: "the user just wants to look at it and say 'oh right, soccer
    /// practice is at 4:30 on tuesday and thursday'").
    var isDaysTask: Bool {
        isDayGoal && !isLimitGoal && goalTarget == 1 && goalKind != .time
            && (goalUnit ?? "").trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// A days task's days in words, after its name: "Tue, Thu", "Mon–Fri", "Every day", "3 days
    /// a week".
    func daysTaskWords(firstWeekday: Int, short: Bool = true) -> String {
        if let days = goalWeekdays, !days.isEmpty {
            return days.count == 7 ? "Every day" : Weekday.list(days, firstWeekday: firstWeekday, short: short)
        }
        let count = goalDays ?? 7
        return count >= 7 ? "Every day" : count == 1 ? "1 day a week" : "\(count) days a week"
    }

    /// The days a Day goal needs: its planned days, else `goalDays` (else 7). In the week it
    /// was set up partway through, only what that week has left (`goalOpenWeekdays`): its
    /// planned days from then on (at least one: a day off the plan still counts), or no more
    /// days than are left.
    var goalDaysNeeded: Int {
        let open = goalOpenWeekdays.map { Set($0.filter { (1...7).contains($0) }) }.flatMap { $0.isEmpty ? nil : $0 }
        let planned = goalWeekdays.map { Set($0.filter { (1...7).contains($0) }) }.flatMap { $0.isEmpty ? nil : $0 }
        if let planned {
            guard let open else { return planned.count }
            return min(max(planned.intersection(open).count, 1), open.count)
        }
        let days = goalDays.flatMap { (1...7).contains($0) ? $0 : nil } ?? 7
        return min(days, open?.count ?? 7)
    }

    /// Whether a Day goal can count `weekday` in its week: not a day before it was set up
    /// there (`goalOpenWeekdays`).
    func goalCounts(weekday: Int) -> Bool {
        guard let open = goalOpenWeekdays, !open.isEmpty else { return true }
        return open.contains(weekday)
    }

    /// The weekdays from `weekday` to the end of a week starting on `firstWeekday` (the
    /// calendar's weekdays, 1 Sunday … 7 Saturday): what a Day goal set up on `weekday` can
    /// count that week. Nil on the week's first day (the whole week).
    static func openWeekdays(from weekday: Int, firstWeekday: Int) -> [Int]? {
        guard (1...7).contains(weekday), (1...7).contains(firstWeekday) else { return nil }
        let order = (0..<7).map { (firstWeekday - 1 + $0) % 7 + 1 }
        guard let index = order.firstIndex(of: weekday), index > 0 else { return nil }
        return Array(order[index...]).sorted()
    }

    /// What was logged on a day of the task's week (1 Sunday … 7 Saturday).
    func goalProgress(onWeekday weekday: Int) -> Double {
        guard let days = goalDayProgress, (1...7).contains(weekday), days.count == 7 else { return 0 }
        return days[weekday - 1]
    }

    /// Whether a Day goal's amount was reached on that day.
    /// The day's amount reached, or for a limit, kept: something logged, no more than the most.
    func goalIsMet(onWeekday weekday: Int) -> Bool {
        guard let target = goalTarget, target > 0 else { return false }
        let logged = goalProgress(onWeekday: weekday)
        if isLimitGoal { return logged > 0 && logged <= target + 1e-9 }
        return logged >= target - 1e-9
    }

    /// One of a Day goal's planned days (any day when it has none).
    /// Whether a Day goal's day takes a tick or an amount: not a faint day before it was set up
    /// that week with nothing on it (the user's pick 15a, the logic test of 2026-12-12: Monday's
    /// tick on a days task set up Wednesday finished its week and cancelled Thursday's alert).
    /// A day off its plan still counts, and takes them.
    func takesAmount(onWeekday weekday: Int) -> Bool {
        goalCounts(weekday: weekday) || goalProgress(onWeekday: weekday) != 0
    }

    func goalPlans(weekday: Int) -> Bool {
        guard let planned = goalWeekdays, !planned.isEmpty else { return true }
        return planned.contains(weekday)
    }

    /// The days of the week a Day goal's amount was reached.
    var goalDaysMet: Int { (1...7).filter { goalIsMet(onWeekday: $0) }.count }

    /// The goal with `amount` logged on `weekday` (nil: no day, as in a week that isn't the
    /// current one); a negative amount takes back from that day first, then from the latest
    /// day before it with some, then from what has no day, never below zero. The total is
    /// kept to `GoalUnitKind.maxValue`, and the days never add up to more than it.
    mutating func logGoal(_ amount: Double, onWeekday weekday: Int?, firstWeekday: Int = 1) {
        // The week's days in its own order (Monday first, or Sunday), for "the days before".
        let first = (1...7).contains(firstWeekday) ? firstWeekday : 1
        let order = (0..<7).map { (first - 1 + $0) % 7 + 1 }
        guard amount.isFinite, amount != 0 else { return }
        var days = goalDayProgress?.count == 7 ? goalDayProgress! : Array(repeating: 0, count: 7)
        let total = goalProgress ?? 0
        if amount > 0 {
            let added = min(amount, GoalUnitKind.maxValue - total)
            guard added > 0 else { return }
            goalProgress = GoalUnitKind.cleaned(total + added)
            if let weekday, (1...7).contains(weekday) { days[weekday - 1] = GoalUnitKind.cleaned(days[weekday - 1] + added) }
        } else {
            // A Day goal's − is for its day (today, or the one picked from its dot): it takes
            // back that day's amount and stops at its zero. It took from the days before, then
            // the latest, so a − past a picked day's zero emptied the next day (the user, on the
            // phone, 2026-11-28). A Week goal's − takes back from the week's total.
            let dayHas = isDayGoal ? weekday.flatMap { (1...7).contains($0) ? days[$0 - 1] : nil } : nil
            var left = min(-amount, total, dayHas ?? .infinity)
            guard left > 0 else { return }
            let newTotal = GoalUnitKind.cleaned(total - left)
            goalProgress = newTotal
            if let weekday, let at = order.firstIndex(of: weekday) {
                for day in order[...at].reversed() where left > 1e-9 {
                    let taken = min(days[day - 1], left)
                    days[day - 1] = GoalUnitKind.cleaned(days[day - 1] - taken)
                    left -= taken
                }
            }
            // The rest comes from what has no day; past that, from the latest days.
            var excess = days.reduce(0, +) - newTotal
            for day in order.reversed() where excess > 1e-9 {
                let taken = min(days[day - 1], excess)
                days[day - 1] = GoalUnitKind.cleaned(days[day - 1] - taken)
                excess -= taken
            }
        }
        goalDayProgress = days.allSatisfy({ $0 == 0 }) ? nil : days
        keepOffWeekWithinTotal()
    }

    /// Keeps the amounts off the week (`goalOffWeekProgress`) within what has no day, the
    /// total less the days', taking from the latest dates first: − takes back from the days,
    /// then from what has no day, so a later week-start change never brings back more than
    /// the total holds.
    mutating func keepOffWeekWithinTotal() {
        guard var off = goalOffWeekProgress, !off.isEmpty else { return }
        let offTotal: Double = off.values.reduce(0, +)
        let daysTotal: Double = goalDayProgress?.reduce(0, +) ?? 0
        var excess: Double = offTotal + daysTotal - (goalProgress ?? 0)
        for key in off.keys.sorted(by: >) where excess > 1e-9 {
            let amount = off[key] ?? 0, taken = min(amount, excess)
            off[key] = amount - taken > 1e-9 ? GoalUnitKind.cleaned(amount - taken) : nil
            excess -= taken
        }
        goalOffWeekProgress = off.isEmpty ? nil : off
    }

    /// A Day goal's day marked done (its amount, at least) or not (nothing), from its dot.
    mutating func setGoal(done: Bool, onWeekday weekday: Int) {
        guard let target = goalTarget, target > 0, (1...7).contains(weekday) else { return }
        let now = goalProgress(onWeekday: weekday)
        let wanted = done ? max(now, target) : 0
        if wanted > now { logGoal(wanted - now, onWeekday: weekday) }
        else if wanted < now {
            var days = goalDayProgress ?? Array(repeating: 0, count: 7)
            days[weekday - 1] = 0
            goalProgress = GoalUnitKind.cleaned(max(0, (goalProgress ?? 0) - now))
            goalDayProgress = days.allSatisfy({ $0 == 0 }) ? nil : days
            keepOffWeekWithinTotal()
        }
    }

    /// A Week goal's target counted per day, or a Day goal's for the week: the switch in the
    /// goal editor. Day → Week is the day's amount × its days (7 a day on 7 days is 49); Week →
    /// Day the target ÷ the days, rounded up to a whole minute, or a whole number when the
    /// target was one (49 is 7; 150 pages ÷ 7 is 22).
    static func target(_ target: Double, from old: GoalPeriod, to new: GoalPeriod, days: Int, kind: GoalUnitKind) -> Double {
        guard old != new, target.isFinite, target > 0 else { return target }
        let days = Double((1...7).contains(days) ? days : 7)
        if new == .week { return GoalUnitKind.cleaned(min(target * days, GoalUnitKind.maxValue)) }
        let share = target / days
        // Whole minutes; a whole number from 10 up (150 pages a week is 22 a day); else to
        // two places (3 L a week was 1 L a day, the goals study, 2026-11-24: 0.43 rounded up).
        if kind == .time { return max(1, (share - 1e-9).rounded(.up)) }
        if target == target.rounded(), share >= 10 { return (share - 1e-9).rounded(.up) }
        return GoalUnitKind.cleaned(((share - 1e-9) * 100).rounded(.up) / 100)
    }

    /// How much of the task is done, 0...1, for its card's ring: all of it once checked; for a
    /// goal, its progress as a share of its target (1 of 3 is a third); for a list or a task
    /// with sub-tasks, the share of them checked (2 of 5 is two fifths); else none.
    var doneShare: Double {
        if isCompleted { return 1 }
        if taskType == .goal {
            guard let target = goalTarget, target > 0 else { return 0 }
            if isDayGoal { return min(Double(goalDaysMet) / Double(goalDaysNeeded), 1) }
            // A Week limit isn't progress toward something: none.
            if isLimitGoal { return 0 }
            guard let share = goalProgress.map({ $0 / target }), share.isFinite else { return 0 }
            return min(max(share, 0), 1)
        }
        guard !subtasks.isEmpty else { return 0 }
        return Double(subtasks.filter(\.isCompleted).count) / Double(subtasks.count)
    }

    /// What the goal's + and − add: its `goalStep` when set (the editor's Step), else for a
    /// Week goal a day's share of the target (`automaticStep`, over 7 days), for a Day goal
    /// the day's amount, so one tap does the day. But a count of 14 or fewer goes 1 at a time,
    /// as a Week goal's does ("Pills 2 a day" stepped +2, both at once: Walt, the conflicts
    /// study, 2026-11-25), and a Day limit by a quarter of its most (a limit isn't done in a
    /// tap: "Screen time under 2h a day" stepped +2h, Nadia).
    var goalStepOrAutomatic: Double {
        if let step = goalStep, step > 0 { return step }
        if isDayGoal, let target = goalTarget, target > 0 {
            if goalKind != .time, target <= 14 { return 1 }
            if isLimitGoal { return Self.friendlyStep(atLeast: target / 4 - 1e-9, isTime: goalKind == .time) }
            return target
        }
        return Self.automaticStep(forTarget: goalTarget ?? 0, kind: goalKind)
    }

    /// A goal's step when none is set: a day's share of the target, the target ÷ its Days
    /// (7 when blank), rounded up to a step people add up (`friendlyStep`), so at most Days
    /// taps reach it: 70 minutes steps by 10, 1h 30m by 15 (6 taps), $150 by 25, 20,000
    /// words by 3,000. (Rounded up to a whole number until 2026-11-23: four goal testers
    /// couldn't add up +4m, +13m, +$22 or +2,858; the user chose friendly steps, sometimes
    /// fewer taps than Days.)
    static func automaticStep(forTarget target: Double, days: Int? = nil, kind: GoalUnitKind = .quantity) -> Double {
        guard target.isFinite, target > 0 else { return 1 }
        // A count of 14 or fewer goes 1 at a time: 10 jobs and 10 stickers a week went by 2
        // (Lena and Grace, the goals study, 2026-11-24).
        if kind != .time, target <= 14 { return 1 }
        let days = Double(days.flatMap { (1...7).contains($0) ? $0 : nil } ?? 7)
        // (Less a hair, so an exact share like 70 ÷ 7 isn't rounded up past 10.)
        return friendlyStep(atLeast: target / days - 1e-9, isTime: kind == .time)
    }

    /// The least step at or above `share` that people add up: minutes 1, 2, 5, 10, 15, 20,
    /// 30, 45, 60, 90, 120, then whole hours; other amounts a whole number up to 10, then
    /// 15, 20, 25, 30, 40, 50, 75, 100, 150 and so on.
    static func friendlyStep(atLeast share: Double, isTime: Bool) -> Double {
        guard share.isFinite, share > 0 else { return 1 }
        if isTime {
            for step in [1.0, 2, 5, 10, 15, 20, 30, 45, 60, 90, 120] where step >= share { return step }
            return (share / 60).rounded(.up) * 60
        }
        if share <= 10 { return max(1, share.rounded(.up)) }
        var scale = 10.0
        while scale < 1e9 {
            for multiple in [1.0, 1.5, 2, 2.5, 3, 4, 5, 7.5] where multiple * scale >= share { return multiple * scale }
            scale *= 10
        }
        return share.rounded(.up)
    }
}

extension SubTask {
    /// Decodes leniently so files from older (or newer) versions still load.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        isCompleted = try container.decodeIfPresent(Bool.self, forKey: .isCompleted) ?? false
        keepsDuplicate = (try? container.decodeIfPresent(Bool.self, forKey: .keepsDuplicate)) ?? false
        link = (try? container.decodeIfPresent(URL.self, forKey: .link)) ?? nil
        checkNumber = (try? container.decodeIfPresent(Int.self, forKey: .checkNumber)) ?? nil
    }
}

extension ChecklistTask {
    /// Decodes leniently: a missing field gets its default and an unknown mode, type or
    /// unit falls back to the default, so one odd task can't stop every week loading.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        isCompleted = try container.decodeIfPresent(Bool.self, forKey: .isCompleted) ?? false
        mode = (try? container.decodeIfPresent(TaskMode.self, forKey: .mode)) ?? .carryOver
        subtasks = try container.decodeIfPresent([SubTask].self, forKey: .subtasks) ?? []
        taskType = (try? container.decodeIfPresent(TaskType.self, forKey: .taskType)) ?? .checkbox
        goalTarget = try container.decodeIfPresent(Double.self, forKey: .goalTarget)
        goalProgress = try container.decodeIfPresent(Double.self, forKey: .goalProgress)
        goalUnit = try container.decodeIfPresent(String.self, forKey: .goalUnit)
        goalUnitKind = try? container.decodeIfPresent(GoalUnitKind.self, forKey: .goalUnitKind)
        goalStep = try? container.decodeIfPresent(Double.self, forKey: .goalStep)
        goalDays = (try? container.decodeIfPresent(Int.self, forKey: .goalDays)).flatMap { (1...7).contains($0) ? $0 : nil }
        goalPeriod = (try? container.decodeIfPresent(GoalPeriod.self, forKey: .goalPeriod)) ?? nil
        goalOpenWeekdays = (try? container.decodeIfPresent([Int].self, forKey: .goalOpenWeekdays))
            .map { Array(Set($0.filter { (1...7).contains($0) })).sorted() }.flatMap { $0.isEmpty ? nil : $0 }
        // Saved by 1.2's builds before 2026-11-25 as a count of days left (never shipped):
        // those days at the end of the week.
        if goalOpenWeekdays == nil,
           let left = (try? decoder.container(keyedBy: LegacyKeys.self).decodeIfPresent(Int.self, forKey: .goalDaysAvailable)) ?? nil,
           (1...6).contains(left) {
            let first = decoder.userInfo[.firstWeekday] as? Int ?? Week.monday
            let order = (0..<7).map { (first - 1 + $0) % 7 + 1 }
            goalOpenWeekdays = Array(order.suffix(left)).sorted()
        }
        goalWeekdays = (try? container.decodeIfPresent([Int].self, forKey: .goalWeekdays))
            .map { Array(Set($0.filter { (1...7).contains($0) })).sorted() }.flatMap { $0.isEmpty ? nil : $0 }
        goalLimit = (try? container.decodeIfPresent(Bool.self, forKey: .goalLimit)) ?? nil
        goalDayProgress = (try? container.decodeIfPresent([Double].self, forKey: .goalDayProgress))
            .flatMap { $0.count == 7 && $0.allSatisfy { $0.isFinite && $0 >= 0 } ? $0 : nil }
        goalOffWeekProgress = (try? container.decodeIfPresent([String: Double].self, forKey: .goalOffWeekProgress))
            .map { $0.filter { DayKey(saved: $0.key) != nil && $0.value.isFinite && $0.value > 0 } }
            .flatMap { $0.isEmpty ? nil : $0 }
        carriedFrom = try container.decodeIfPresent(UUID.self, forKey: .carriedFrom)
        repeatsFrom = try container.decodeIfPresent(UUID.self, forKey: .repeatsFrom)
        isUserEdited = try container.decodeIfPresent(Bool.self, forKey: .isUserEdited) ?? false
        hasOwnTitle = (try? container.decodeIfPresent(Bool.self, forKey: .hasOwnTitle)) ?? false
        modeBeforeThisWeekOnly = (try? container.decodeIfPresent(SavedMode.self, forKey: .modeBeforeThisWeekOnly)) ?? nil
        isListFolded = (try? container.decodeIfPresent(Bool.self, forKey: .isListFolded)) ?? false
        isPinned = (try? container.decodeIfPresent(Bool.self, forKey: .isPinned)) ?? false
        expiresOn = (try? container.decodeIfPresent(DayKey.self, forKey: .expiresOn)) ?? nil
        expirySetOn = (try? container.decodeIfPresent(DayKey.self, forKey: .expirySetOn)) ?? nil
        expiresWithWeek = (try? container.decodeIfPresent(Bool.self, forKey: .expiresWithWeek)) ?? false
        dayOfWeek = (try? container.decodeIfPresent(Int.self, forKey: .dayOfWeek)).flatMap { (1...7).contains($0) ? $0 : nil }
        daySetOn = (try? container.decodeIfPresent(DayKey.self, forKey: .daySetOn)) ?? nil
        dayBeforeDate = (try? container.decodeIfPresent(Int.self, forKey: .dayBeforeDate)).flatMap { (1...7).contains($0) ? $0 : nil }
        dateIsDay = (try? container.decodeIfPresent(Bool.self, forKey: .dateIsDay)) == true ? true : nil
        remindersOff = (try? container.decodeIfPresent(Bool.self, forKey: .remindersOff)) == true ? true : nil
        // (Left out until 2026-12-02: a time and its alert were gone after a relaunch.)
        timeOfDay = (try? container.decodeIfPresent(Int.self, forKey: .timeOfDay)).flatMap { (0..<24 * 60).contains($0) ? $0 : nil }
        alertMinutesBefore = timeOfDay == nil ? nil
            : (try? container.decodeIfPresent(Int.self, forKey: .alertMinutesBefore)).flatMap { (0..<TaskTime.weekBefore + TaskTime.dayBefore).contains($0) ? $0 : nil }
        alertAt = timeOfDay == nil ? nil
            : (try? container.decodeIfPresent(AlertMoment.self, forKey: .alertAt)).flatMap { (0..<24 * 60).contains($0.minute) ? $0 : nil }
        keepsDuplicate = (try? container.decodeIfPresent(Bool.self, forKey: .keepsDuplicate)) ?? false
        link = (try? container.decodeIfPresent(URL.self, forKey: .link)) ?? nil
        skipsCancelLink = (try? container.decodeIfPresent(Bool.self, forKey: .skipsCancelLink)) ?? false
        dateRepeat = (try? container.decodeIfPresent(DateRepeat.self, forKey: .dateRepeat)) ?? nil
        dateRepeatDay = (try? container.decodeIfPresent(Int.self, forKey: .dateRepeatDay)).flatMap { (1...31).contains($0) ? $0 : nil }
        dateRepeatWeek = dateRepeat?.number((try? container.decodeIfPresent(Int.self, forKey: .dateRepeatWeek)) ?? nil)
        // Every N Days or Months with no number to go by: no repeat.
        if dateRepeat == .everyDays || dateRepeat == .everyMonths, dateRepeatWeek == nil { dateRepeat = nil }
        dateRepeatShows = (try? container.decodeIfPresent(RepeatShows.self, forKey: .dateRepeatShows)) ?? nil
        asksHideUntil = (try? container.decodeIfPresent(Bool.self, forKey: .asksHideUntil)).flatMap { $0 == true ? true : nil }
        isPastDue = (try? container.decodeIfPresent(Bool.self, forKey: .isPastDue)).flatMap { $0 == true ? true : nil }
        givesWayIn = (try? container.decodeIfPresent(DayKey.self, forKey: .givesWayIn)) ?? nil
        skipsDates = (try? container.decodeIfPresent([DayKey].self, forKey: .skipsDates)).flatMap { $0?.isEmpty == false ? $0 : nil }
        checksChangedHere = (try? container.decodeIfPresent(Bool.self, forKey: .checksChangedHere)).flatMap { $0 == true ? true : nil }
        offeredDate = (try? container.decodeIfPresent(OfferedDate.self, forKey: .offeredDate)) ?? nil
        // A Week goal saved before 1.2 with Days (1.1's Days 5 | 7) and Step on Auto: its step
        // was the target ÷ those days, rounded up to a whole number (1.1's Auto), which 1.2's
        // Auto (÷ 7, friendly) doesn't read. It keeps the step it had, typed in as its Step,
        // and the days go: 1.1.1's "Read 300 pages, 5 days" stepped +60, then +50 after the
        // update (the 2026-11-26 review; 1.2's friendly steps would make it +75). 1.2 never
        // saves days on a Week goal.
        if taskType == .goal, goalPeriod != .day, goalStep == nil, let days = goalDays, days < 7 {
            if let target = goalTarget, target.isFinite, target > 0 {
                goalStep = max(1, (target / Double(days) - 1e-9).rounded(.up))
            }
            goalDays = nil
        }
    }

    /// Keys a file may hold that the task no longer has.
    private enum LegacyKeys: String, CodingKey { case goalDaysAvailable }
}

extension ChecklistTask {
    /// Its next date, for a date that repeats: the first after its date that's `earliest` or
    /// later. Nil when it doesn't repeat.
    func nextRepeatDate(onOrAfter earliest: DayKey) -> DayKey? {
        guard let dateRepeat, let date = expiresOn else { return nil }
        return steppingOverSkips(dateRepeat.next(after: date, day: dateRepeatDay ?? date.day, week: dateRepeatWeek, onOrAfter: earliest))
    }

    /// `date`, or the next date after it not skipped (`skipsDates`).
    private func steppingOverSkips(_ date: DayKey) -> DayKey {
        guard let skips = skipsDates, !skips.isEmpty, let dateRepeat else { return date }
        let own = expiresOn ?? date
        var date = date
        for _ in 0..<skips.count where skips.contains(date) {
            date = dateRepeat.next(after: date, day: dateRepeatDay ?? own.day, week: dateRepeat.week(dateRepeatWeek, for: own))
        }
        return date
    }

    /// Its next date after `date`, whatever today is: the one way every part of the store
    /// steps a date that repeats on, one after another. Nil when it doesn't repeat. A day of
    /// the month or a place not kept are its own date's, not `date`'s, so a chain of dates
    /// doesn't drift (the 31st falls on Apr 30 and is the 31st again in May; a last Saturday
    /// that falls on the 4th stays the last).
    func nextRepeatDate(after date: DayKey) -> DayKey? {
        guard let dateRepeat else { return nil }
        let own = expiresOn ?? date
        return steppingOverSkips(dateRepeat.next(after: date, day: dateRepeatDay ?? own.day, week: dateRepeat.week(dateRepeatWeek, for: own)))
    }

    /// Whether Skip skips its date (the user's pick (a), the switcher study of 2026-12-12): a
    /// date that repeats, on a day (not a whole week). Any mode; a Repeating task without one
    /// skips its week.
    var skipsByDate: Bool { dateRepeat != nil && expiresOn != nil && !expiresWithWeek }

    /// When the next one, dated `next`, shows in its cards (`DateRepeat.comesBack`, by its Hide Until).
    func comesBack(before next: DayKey) -> DayKey? {
        dateRepeat?.comesBack(before: next, shows: dateRepeatShows, week: dateRepeatWeek)
    }

    /// Whether a task in `mode` given `repeats`, having had `old`, asks Hide Until
    /// (`asksHideUntil`): a repeat that offers the choice, new to it (not when `old` offered it
    /// already: Every Month made Every Year keeps its answer), and not One-Time, whose dates
    /// each go into their own week.
    static func newlyAsksHideUntil(_ repeats: DateRepeat?, week: Int? = nil, had old: DateRepeat?, oldWeek: Int? = nil,
                                   mode: TaskMode) -> Bool {
        // Every Week asks nothing: the calendar's Week Of is its choice, picked or not.
        guard mode != .oneTime, let repeats, !(repeats == .everyDays && week == 7),
              !RepeatShows.choices(for: repeats, week: week).isEmpty else { return false }
        return old.map { RepeatShows.choices(for: $0, week: oldWeek).isEmpty } ?? true
    }

    /// Whether Hide Until picked in the date's calendar (`ExpiryPicker.HideUntil`) answers, read
    /// against the task as Set left it (the date and its repeat saved first): a choice its repeat
    /// offers that changes the one in effect (the one saved, else the kind's default,
    /// `RepeatShows.defaultChoice`, which is what none saved reads as: `setHideUntil` takes nil
    /// and the default as different, and would mark the task edited, or move one, for a pick
    /// that changes nothing), or answers its line's question, or was picked with a new repeat
    /// in the same Set (`repeatChanged`): Every Year's 1 Month Before made Every Month reads as
    /// a week before, so 1 Week Before picked with it looked like no change, and the task was
    /// left where it was (the final review, 2026-12-10).
    func calendarPickAnswers(_ shows: RepeatShows, repeatChanged: Bool) -> Bool {
        guard let kind = dateRepeat, RepeatShows.choices(for: kind, week: dateRepeatWeek).contains(shows) else { return false }
        return repeatChanged || asksHideUntil == true
            || shows != (dateRepeatShows ?? RepeatShows.defaultChoice(for: kind, week: dateRepeatWeek))
    }

    /// "every month on the second Saturday" for VoiceOver and hints, else the repeat's words
    /// (`DateRepeat.words(on:week:)`: weekday names in the Gregorian calendar, as every date shown).
    var repeatWords: String? {
        dateRepeat?.words(on: expiresOn, week: dateRepeatWeek)
    }

    /// Gone from a week once its last day is before `cutoff`: the week's first day
    /// (`ChecklistStore.expiryCutoff`).
    /// An unpaid bill (`isPastDue`) never is, nor a deadline (`staysUntilDone`) whose date has
    /// really gone by (before `today`): it carries over until it's checked off. A deadline still
    /// ahead of today is gone from later weeks past it, as if it will be done by then: a later
    /// week's preview showed March's bill beside April's (`ConflictsStudyTests`), as bills
    /// stay only once their date has gone by unpaid. A missed date of a repeat is, unfinished,
    /// from the week its next one is in (`givesWayIn`).
    func isExpired(before cutoff: DayKey, today: DayKey) -> Bool {
        guard isPastDue != true, let date = expiresOn else { return false }
        // Given way: from the week holding its next one, and in its own week once its date has
        // gone by there (the user's pick 16a, the logic test of 2026-12-13: Hana's night shift
        // showed Feb 9 and Feb 13 beside Feb 17; an Every Week Piano on Don't Hide showed twice).
        if let week = givesWayIn, !isCompleted, cutoff >= week, date < max(cutoff, today) { return true }
        guard date < cutoff else { return false }
        return !(staysUntilDone && date < today)
    }

    /// Roughly how far off its date is from `today`, for its date mark: "tomorrow", "in 9
    /// days", "in 3 weeks", "in 4 months". Nil without a date, or on or after it. (It replaced
    /// the checkbox's ring, which read as a goal's progress, the user, 2026-11-23.)
    func timeLeft(from today: DayKey) -> String? {
        guard let end = expiresOn else { return nil }
        return Self.timeLeft(days: today.days(to: end))
    }

    static func timeLeft(days: Int) -> String? {
        switch days {
        case ..<1: nil
        case 1: "tomorrow"
        case ..<14: "in \(days) days"
        case ..<60: "in \((days + 3) / 7) weeks"
        default: "in \((days + 15) / 30) months"
        }
    }

    /// A date (a task's last day, from the type and mode popup or the edit mode's clock)
    /// for a task in the week starting `weekStart`: a one-time task dated after that week
    /// carries over until then, or it would be gone first. Other modes stay.
    static func dateMode(_ mode: TaskMode, lastDay: DayKey, weekStart: DayKey) -> TaskMode {
        mode == .oneTime && lastDay > weekStart.adding(days: 6) ? .carryOver : mode
    }

    /// A date inside the task's week (not a whole week) is also its day (1 Sunday … 7
    /// Saturday), so it shows on that day. Nil for a date in a later week.
    static func dateWeekday(_ lastDay: DayKey, wholeWeek: Bool, weekStart: DayKey, calendar: Calendar) -> Int? {
        guard !wholeWeek, lastDay >= weekStart, lastDay <= weekStart.adding(days: 6) else { return nil }
        return calendar.component(.weekday, from: lastDay.date(in: calendar))
    }

    /// Copies (carried over, repeating, or following their source) keep the expiration and
    /// the day.
    mutating func takeExpiry(from source: ChecklistTask) {
        expiresOn = source.expiresOn
        expirySetOn = source.expirySetOn
        expiresWithWeek = source.expiresWithWeek
        dayOfWeek = source.dayOfWeek
        dayBeforeDate = source.dayBeforeDate
        dateIsDay = source.dateIsDay
        remindersOff = source.remindersOff
        timeOfDay = source.timeOfDay
        alertMinutesBefore = source.alertMinutesBefore
        alertAt = source.alertAt
        // A carried copy repeats by its date as its source does (one next one for them all,
        // `ChecklistStore.placeNextDates`).
        dateRepeat = source.dateRepeat
        dateRepeatDay = source.dateRepeatDay
        dateRepeatWeek = source.dateRepeatWeek
        dateRepeatShows = source.dateRepeatShows
        // An unpaid bill stays one, a missed date gives way where its source does, and a date
        // offered stays offered, in its copies.
        isPastDue = source.isPastDue
        givesWayIn = source.givesWayIn
        skipsDates = source.skipsDates
        offeredDate = source.offeredDate
    }

    /// The task's day in the week starting `start` (weeks start on `firstWeekday`, 1 Sunday
    /// or 2 Monday). Nil without a day.
    func day(inWeekStarting start: DayKey, firstWeekday: Int) -> DayKey? {
        dayOfWeek.map { start.adding(days: Weekday.offset($0, firstWeekday: firstWeekday)) }
    }

    /// The day it's for in the week starting `start`: its day of the week there, else its
    /// date when that's in the week (not a whole week's). A day and a date are one thing in
    /// their week (the user, 2026-11-22: a task for today wasn't under the drop-down's Dates).
    /// Nil: neither. Not saved: each week's copy of a task for Tuesdays has that week's Tuesday.
    func dueDay(inWeekStarting start: DayKey, firstWeekday: Int) -> DayKey? {
        if let day = day(inWeekStarting: start, firstWeekday: firstWeekday) { return day }
        guard let date = expiresOn, !expiresWithWeek, date >= start, date <= start.adding(days: 6) else { return nil }
        return date
    }

    /// Its day, or its date, has gone by and it isn't done: shown as late. Only in the current
    /// week (in a past one every day has gone by; a carried copy's day comes round again next
    /// week).
    func isLate(inWeekStarting start: DayKey, firstWeekday: Int, today: DayKey) -> Bool {
        guard !isCompleted, today < start.adding(days: 7) else { return false }
        if let day = day(inWeekStarting: start, firstWeekday: firstWeekday), day < today {
            // Given the day after it had gone by: nothing was missed.
            if daySetOn.map({ $0 <= day }) ?? true { return true }
        }
        return hasRunOut(inWeekStarting: start, today: today) || isOverdue(today: today)
    }

    /// An unpaid bill (`isPastDue`) or a deadline (`staysUntilDone`) in a week whose today is
    /// after its date: late, wherever it has carried to.
    func isOverdue(today: DayKey) -> Bool {
        guard isPastDue == true || staysUntilDone, !isCompleted, !(taskType == .goal && goalIsComplete),
              let date = expiresOn else { return false }
        return date < today
    }

    /// Whether its time's alert comes on `day`, in the week starting `start` (the user,
    /// 2026-12-02: alerts that notify): on its day, or its date; with neither (or a whole
    /// week's date), every day until it's done, as the bell jingles; a Day goal only on its
    /// planned days, until that day's amount is in. None without a time
    /// and an alert, once done, past its last day, or on a day outside that week (next week's
    /// copy, on screen beside this week's, doesn't jingle today).
    func alertsOn(_ day: DayKey, inWeekStarting start: DayKey, firstWeekday: Int) -> Bool {
        guard remindersOff != true, usedTime != nil, alertMinutesBefore != nil, !isCompleted, !(taskType == .goal && goalIsComplete),
              day >= start, day < start.adding(days: 7) else { return false }
        if let last = expiresOn, last < day { return false }
        // A Day goal on its planned days only (any when it has none), and not once that day's
        // amount is in: "Morning run" on Mon, Wed, Fri nudged every morning, and after the run
        // was logged (the 1.3 logic test). A limit's day isn't met by reaching its most.
        if isDayGoal {
            let calendar = Calendar.weekDates()
            let weekday = calendar.component(.weekday, from: day.date(in: calendar))
            guard goalPlans(weekday: weekday), goalCounts(weekday: weekday) else { return false }
            if !isLimitGoal, goalIsMet(onWeekday: weekday) { return false }
        }
        if datesAfter(weekStarting: start) { return false }
        if let own = self.day(inWeekStarting: start, firstWeekday: firstWeekday) { return own == day }
        if let date = expiresOn, !expiresWithWeek { return date == day }
        return true
    }

    /// A Repeating task on Every Week (every 7 days): in every week on its day, so a date of
    /// it gone by isn't missed, or left behind (the user's pick 13a, the logic test of
    /// 2026-12-13: Amara's weekly team sync came back from three weeks away as three dates
    /// missed).
    var isEveryWeekRepeating: Bool { mode == .repeating && dateRepeat == .everyDays && dateRepeatWeek == 7 }

    /// Whether its date repeats and is after the week starting `start`: its time is for that
    /// date, not for its day this week. A Repeating task Skip moved on stays in the week with
    /// its day, and rang at its time anyway (Felix's piano, the logic test of 2026-12-13).
    func datesAfter(weekStarting start: DayKey) -> Bool {
        guard dateRepeat != nil, let date = expiresOn, !expiresWithWeek else { return false }
        return date >= start.adding(days: 7)
    }

    /// Something to uncheck: the task, or one of its items (Uncheck All, 1.3 step 4).
    var hasCheckedItems: Bool { isCompleted || subtasks.contains(where: \.isCompleted) }

    /// The day its time is for in the week starting `start`, seen on `today` (the row's time
    /// turns orange once it has passed; the user, 2026-12-08): its day, or its date (one before
    /// the week too: it's late); with neither, or a whole week's date, today, every day until
    /// it's done, as its alert; a Day goal's today only on its planned days, until that day's
    /// amount is in. Nil without a time, once done, for a date after the week, or with no day
    /// for a week that isn't `today`'s.
    func timeDay(today: DayKey, inWeekStarting start: DayKey, firstWeekday: Int) -> DayKey? {
        guard usedTime != nil, !isCompleted, !(taskType == .goal && goalIsComplete) else { return nil }
        let end = start.adding(days: 7)
        if datesAfter(weekStarting: start) { return nil }
        if let own = day(inWeekStarting: start, firstWeekday: firstWeekday) { return own }
        if let date = expiresOn, !expiresWithWeek { return date < end ? date : nil }
        guard today >= start, today < end else { return nil }
        if let last = expiresOn, last < today { return nil }
        if isDayGoal {
            let calendar = Calendar.weekDates()
            let weekday = calendar.component(.weekday, from: today.date(in: calendar))
            guard goalPlans(weekday: weekday), goalCounts(weekday: weekday) else { return nil }
            if !isLimitGoal, goalIsMet(onWeekday: weekday) { return nil }
        }
        return today
    }

    /// Its date has gone by in the current week, unfinished: it stays in its card, "ran out",
    /// until the week ends, and Last Week then lists it (the user, 2026-11-23: deleted the
    /// day after, it went without a word).
    func hasRunOut(inWeekStarting start: DayKey, today: DayKey) -> Bool {
        guard !isCompleted, !(taskType == .goal && goalIsComplete), isPastDue != true, !staysUntilDone,
              let date = expiresOn, date < today else { return false }
        return date >= start && today < start.adding(days: 7)
    }
}

/// A reminder before a task's last day, the day before at 9 AM unless Settings ▸ Reminders
/// says otherwise (`ChecklistStore.expiryReminderDaysBefore`, `expiryReminderTime`), scheduled
/// as a local notification by `TaskNotifications`, the only part that's Apple's.
struct ExpiryReminder: Equatable {
    static let defaultTime = 9 * 60
    /// The same for a task and its date in every week, so rescheduling replaces it.
    let id: String
    /// "Gifts is tomorrow"; for a bill or a deadline (`staysUntilPaid`, `staysUntilDone`), "Rent
    /// is due tomorrow"
    let title: String
    /// "It's on Thursday, December 25, in Errands."; "It's due Tuesday, December 1, in Bills."
    let body: String
    /// The day it comes.
    let day: DayKey
    /// When on that day, in minutes after midnight.
    let time: Int
}

/// A task's alert at a date and time of its own (`ChecklistTask.alertAt`, Custom… on the
/// Time page): the day, and the clock time in minutes after midnight, so it follows the
/// phone's zone as a task's time does.
struct AlertMoment: Codable, Equatable, Hashable {
    var day: DayKey
    var minute: Int
}

/// A time alert snoozed from its notification ("Remind Me in 1 Hour", "Remind Me Tomorrow"):
/// it comes once more, while the task of `line` isn't done (`ChecklistStore.timeAlerts`).
/// Saved in settings.json, so it outlasts the app being closed.
struct SnoozedAlert: Codable, Equatable {
    let line: UUID
    /// When it comes: in 1 Hour's moment; for Tomorrow, the moment as it was snoozed (`day`
    /// and `minute` decide where the phone is then).
    let until: Date
    /// The day of the alert snoozed: that week's copy of the task decides whether it still
    /// comes (a one-time task snoozed on the week's last day has none in the next, and never
    /// came; the 1.3 logic test). Nil in one saved before: the week `until` falls in.
    var from: DayKey? = nil
    /// Remind Me Tomorrow: the day it comes, and the alert's clock time (minutes after
    /// midnight), so it follows the phone's zone as the task's own alerts do (a moment, it came
    /// beside the task's own alert after a flight west; the 1.3 logic test). Nil for in 1 Hour.
    var day: DayKey? = nil
    var minute: Int? = nil
}

/// A notification at a task's time, less its alert's minutes, on a day it alerts
/// (`ChecklistTask.alertsOn`; `ChecklistStore.timeAlerts`, scheduled by `TaskNotifications`).
struct TimeAlert: Equatable {
    /// iOS keeps 64 pending notifications; the expiration reminders need room too.
    static let limit = 48
    /// The task's line and the day ("<line>|<yyyy-MM-dd>"), the same each time it's worked
    /// out, so scheduling again replaces it.
    let id: String
    /// The task's line (`TaskLines`): Mark Done finds that day's copy by it.
    let line: UUID
    /// The day it comes.
    let day: DayKey
    /// The day of the alert it's for, whose week's copy Mark Done and a tap find: `day` for a
    /// task's own alert; for a snoozed one, the day of the alert snoozed (`SnoozedAlert.from`).
    let from: DayKey
    let title: String
    /// "7:00 PM, in Family"; "In 15 minutes, at 7:00 PM, in Family" (`TaskTime.alertBody`).
    let body: String
    let moment: Date
    /// The notification offers Mark Done: a checkbox's, in its own week.
    let canMarkDone: Bool
}

struct Category: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var symbol: String
    var tasks: [ChecklistTask] = []
    /// Added "for this week only": not rolled forward into later weeks.
    var isThisWeekOnly = false
    /// Pinned to the start of the grid (in Edit), whatever the card sort; any number of
    /// cards (two at most until 2026-11-19, the user: "remove the limit"). Later weeks'
    /// cards with its name take it too. Not an edit.
    var isPinned = false

    /// How many tasks a card can pin.
    static let maxPinnedTasks = 2

    /// The tasks as the card shows them: pinned ones first, then the rest, each in its saved
    /// order. (Pinning doesn't move a task in `tasks`, so it goes back to its place without.)
    /// A day doesn't move it either: tasks with a day went first, and a task given Today
    /// jumped to the top of a long card, out of sight (the user, 2026-11-22: "should
    /// probably leave it where it is"). `firstWeekday` is kept for the callers.
    func orderedTasks(firstWeekday: Int) -> [ChecklistTask] {
        tasks.filter(\.isPinned) + tasks.filter { !$0.isPinned }
    }

    /// The tasks as the card shows them (`orderedTasks`); with a day picked in the day strip
    /// (`day`), only that day's and those with no day.
    func shownTasks(firstWeekday: Int, day: Int?, weekStart: DayKey? = nil, today: DayKey? = nil) -> [ChecklistTask] {
        let ordered = orderedTasks(firstWeekday: firstWeekday)
        guard let day else { return ordered }
        // On today's own pill, the late ones too: what's left to do today includes them (a
        // tester's unfinished Friday task was hidden on Saturday, 2026-11-14).
        var lateWeek: DayKey?
        if let weekStart, let today, weekStart.adding(days: Weekday.offset(day, firstWeekday: firstWeekday)) == today {
            lateWeek = weekStart
        }
        return ordered.filter { task in
            task.dayOfWeek == nil || task.dayOfWeek == day
                || lateWeek.map { task.isLate(inWeekStarting: $0, firstWeekday: firstWeekday, today: today!) } == true
        }
    }

    /// The tasks `taskID` can be moved among: the ones pinned like it, so a move never goes
    /// against the card's order.
    func reorderGroup(for taskID: UUID) -> [ChecklistTask] {
        guard let task = tasks.first(where: { $0.id == taskID }) else { return [] }
        return tasks.filter { $0.isPinned == task.isPinned }
    }

    var pinnedTaskCount: Int { tasks.filter(\.isPinned).count }

    var completedCount: Int { tasks.filter(\.isCompleted).count }
    var totalCount: Int { tasks.count }
    /// How much of the card is done, 0...1, for its ring: each task counts for an equal part,
    /// and a goal, list or task with sub-tasks on its way fills part of its own (`doneShare`).
    var doneFraction: Double {
        tasks.isEmpty ? 0 : tasks.map(\.doneShare).reduce(0, +) / Double(tasks.count)
    }
}

// MARK: - Weekdays

/// Days of the week as the calendar numbers them: 1 Sunday … 7 Saturday.
enum Weekday {
    /// How many days after the week's first day `weekday` is (weeks start on `firstWeekday`).
    static func offset(_ weekday: Int, firstWeekday: Int) -> Int {
        ((weekday - firstWeekday) % 7 + 7) % 7
    }

    /// The seven weekdays in the week's order.
    static func ordered(firstWeekday: Int) -> [Int] {
        (0..<7).map { (firstWeekday - 1 + $0) % 7 + 1 }
    }

    /// "Mon, Wed, Fri", "Mon–Fri", "Sat, Sun", in the week's order; not short, as VoiceOver
    /// says them, "Monday, Wednesday, Friday", "Monday to Friday".
    static func list(_ weekdays: [Int], firstWeekday: Int, short: Bool = true) -> String {
        let days = ordered(firstWeekday: firstWeekday).filter(weekdays.contains)
        if days == [2, 3, 4, 5, 6] { return short ? "Mon–Fri" : "Monday to Friday" }
        return days.map { name($0, short: short) }.joined(separator: ", ")
    }

    /// "M", "T", in the user's language.
    static func letter(_ weekday: Int) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = .current
        return calendar.veryShortWeekdaySymbols[(weekday - 1 + 7) % 7]
    }

    /// "Mon", "Thursday", in the user's language.
    static func name(_ weekday: Int, short: Bool = true) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = .current
        let names = short ? calendar.shortWeekdaySymbols : calendar.weekdaySymbols
        return names[(weekday - 1 + 7) % 7]
    }
}

// MARK: - Duplicates

/// Tasks in a card, or items in a list, with the same name: both are marked Duplicate.
enum DuplicateNames {
    /// A name as duplicates are compared: capitals and extra spaces don't count, so
    /// "Call  mom " is "call mom".
    static func key(_ name: String) -> String {
        name.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// The ones whose name another of them also has (blank names aside), unless every one of
    /// that name was kept beside the others (`kept`, the mark's Keep Both); one that wasn't
    /// marks them all again.
    static func duplicated<T: Identifiable>(_ items: [T], name: (T) -> String, kept: (T) -> Bool = { _ in false }) -> Set<T.ID> {
        var byName: [String: [T]] = [:]
        for item in items {
            let key = key(name(item))
            if !key.isEmpty { byName[key, default: []].append(item) }
        }
        return Set(byName.values.filter { $0.count > 1 && !$0.allSatisfy(kept) }.joined().map(\.id))
    }
}

extension Category {
    /// Tasks another task in this card is a duplicate of (`ChecklistTask.isDuplicate(of:)`),
    /// unless both were kept beside each other (Keep Both); one that wasn't marks them again.
    var duplicateTaskIDs: Set<UUID> {
        var found = Set<UUID>()
        let named = Dictionary(grouping: tasks.filter { !DuplicateNames.key($0.title).isEmpty }, by: { DuplicateNames.key($0.title) })
        for alike in named.values where alike.count > 1 {
            for task in alike where alike.contains(where: { other in
                other.id != task.id && other.isDuplicate(of: task) && !(other.keepsDuplicate && task.keepsDuplicate)
            }) {
                found.insert(task.id)
            }
        }
        return found
    }
}

extension ChecklistTask {
    /// What the Duplicate mark counts as the same task (and the one rule for copies,
    /// `isNamesake`, besides the day): the same name, capitals and extra spaces aside, the same
    /// link (or both none), and the same day:
    /// - the same day, or both none: "Gym" on Monday and "Gym" on Wednesday is a plan, not a
    ///   slip (a tester's Mon/Wed/Fri gym days were all marked, 2026-11-14);
    /// - or one with no day dated on the other's: a bill carried into its date's week has no
    ///   day, and one typed with that date has its weekday (the 1.2 logic test's 9).
    /// Two songs both named "Spotify" while their names are found (or offline) are two songs
    /// (2026-11-19). Never two tasks dated on different days, or at different times of day: a
    /// late copy of a repeat beside its next one, the contractor on the 1st and on the 15th, the
    /// morning and the evening pills (the switcher study of 2026-12-12: all six testers saw
    /// "Duplicate" on these and thought the app had doubled their tasks).
    func isDuplicate(of other: ChecklistTask) -> Bool {
        let name = DuplicateNames.key(title)
        guard !name.isEmpty, name == DuplicateNames.key(other.title),
              link?.absoluteString == other.link?.absoluteString else { return false }
        if let date = expiresOn, let otherDate = other.expiresOn, date != otherDate { return false }
        if let time = timeOfDay, let otherTime = other.timeOfDay, time != otherTime { return false }
        return dayOfWeek == other.dayOfWeek
            || (dayOfWeek == nil && weekdayOfDate.map { $0 == other.dayOfWeek } == true)
            || (other.dayOfWeek == nil && other.weekdayOfDate.map { $0 == dayOfWeek } == true)
    }

    /// The weekday of its date, when it has one (not a whole week's).
    var weekdayOfDate: Int? {
        guard let expiresOn, !expiresWithWeek else { return nil }
        let calendar = Calendar.weekDates()
        return calendar.component(.weekday, from: expiresOn.date(in: calendar))
    }
}

extension ChecklistTask {
    /// Sub-tasks or list items with the same name and link (or both none) as another one of
    /// this task's: a list of songs all named "Spotify" until their names come isn't marked.
    var duplicateSubtaskIDs: Set<UUID> {
        Dictionary(grouping: subtasks, by: { $0.link?.absoluteString ?? "" }).values.reduce(into: Set<UUID>()) { found, alike in
            found.formUnion(DuplicateNames.duplicated(alike, name: \.title, kept: \.keepsDuplicate))
        }
    }
}

extension Category {
    /// Decodes leniently, like tasks: one category missing a field mustn't stop the whole
    /// file from loading (`isThisWeekOnly` is also missing in data saved before it existed).
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "Untitled"
        symbol = try container.decodeIfPresent(String.self, forKey: .symbol) ?? "folder"
        tasks = try container.decodeIfPresent([ChecklistTask].self, forKey: .tasks) ?? []
        isThisWeekOnly = try container.decodeIfPresent(Bool.self, forKey: .isThisWeekOnly) ?? false
        isPinned = (try? container.decodeIfPresent(Bool.self, forKey: .isPinned)) ?? false
    }
}

// MARK: - Week Calendar

extension Calendar {
    /// The calendar for week dates: always Gregorian, in `timeZone` (the user's by
    /// default), whatever calendar the device is set to. Saved days ("2026-10-19") and
    /// week starts are Gregorian year/month/day numbers. Nonisolated, like `DayKey`: plain date
    /// math, usable off the main actor.
    nonisolated static func weekDates(in timeZone: TimeZone = .current) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}

extension Locale {
    /// The phone's language and region with the Gregorian calendar, for every date shown:
    /// the weeks are Gregorian, so the dates are too. With a region whose calendar is another
    /// (Saudi Arabia's Islamic one), the week's title read "Week of 29 Jumada I" over day
    /// pills numbered 9 … 15 (the 2026-11-15 review; the user's default, Gregorian everywhere).
    static var gregorian: Locale {
        var components = Locale.Components(locale: .autoupdatingCurrent)
        components.calendar = .gregorian
        return Locale(components: components)
    }
}

// MARK: - Day

/// A calendar date with no time of day or time zone, saved as "2026-10-19". Weeks are
/// identified by the day they start, so changing time zones can't move a week onto
/// another day (an exact midnight in New York is still Sunday evening in California).
/// Nonisolated (a plain value), so a dictionary of days can be built off the main actor
/// (Swift 6 makes that an error otherwise).
nonisolated struct DayKey: Hashable, Comparable, Codable, CustomStringConvertible {
    let year: Int
    let month: Int
    let day: Int

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// The (Gregorian) day `date` falls on in `calendar`'s time zone. Only the time zone
    /// is taken from `calendar`.
    init(_ date: Date, in calendar: Calendar) {
        let parts = Calendar.weekDates(in: calendar.timeZone).dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year ?? 1, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    /// Midnight at the start of this day in `calendar`'s time zone.
    func date(in calendar: Calendar) -> Date {
        Calendar.weekDates(in: calendar.timeZone).date(from: DateComponents(year: year, month: month, day: day)) ?? .distantPast
    }

    /// How many days from this day to `other`: 1 to the next day, negative to an earlier one.
    func days(to other: DayKey) -> Int {
        let calendar = Calendar.weekDates(in: TimeZone(identifier: "UTC")!)
        return calendar.dateComponents([.day], from: date(in: calendar), to: other.date(in: calendar)).day ?? 0
    }

    /// The day `days` later (or earlier), by the calendar, not by 24-hour steps.
    func adding(days: Int) -> DayKey {
        let calendar = Calendar.weekDates(in: TimeZone(identifier: "UTC")!)
        let moved = calendar.date(byAdding: .day, value: days, to: date(in: calendar)) ?? date(in: calendar)
        return DayKey(moved, in: calendar)
    }

    static func < (lhs: DayKey, rhs: DayKey) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    var description: String { String(format: "%04d-%02d-%02d", year, month, day) }

    /// A day saved as "yyyy-MM-dd" (`description`); nil for anything else.
    init?(saved text: String) {
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, (1...12).contains(parts[1]), (1...31).contains(parts[2]) else { return nil }
        self.init(year: parts[0], month: parts[1], day: parts[2])
    }

    init(from decoder: Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Expected yyyy-MM-dd, got \(text)"))
        }
        self.init(year: parts[0], month: parts[1], day: parts[2])
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}

extension CodingUserInfoKey {
    /// The calendar a decoder uses to turn a saved week's old `startDate` into its day.
    static let weekCalendar = CodingUserInfoKey(rawValue: "weekCalendar")!
    /// The weeks' first weekday when the file was read (`Week.sunday` or `Week.monday`).
    static let firstWeekday = CodingUserInfoKey(rawValue: "firstWeekday")!
}

/// A date Smart Add found in the words ("Cardiologist Dec 10", "pay electric bill dec 29th"),
/// offered on the task's line, "📅 Thu, Dec 10? Set Date ✕", until it's set or dismissed. It
/// was a question in the note under the field, gone with the next task added: all four testers
/// of the conflicts study (2026-11-25) typed their lines one after another and lost every date
/// but the last. What Set Date does was decided when it was found (`ChecklistStore.setOfferedDate`).
struct OfferedDate: Codable, Equatable {
    var day: DayKey
    /// Every Month or Every Year, from the words or a bill's (`TypedDate.repeatIn`).
    var repeats: DateRepeat?
    /// The name without the date, which Set Date gives it while it still has `typedTitle`.
    var title: String
    /// The name as added, with the date's words.
    var typedTitle: String
    /// "by", "due", a deadline or a bill: it carries over until then (else a date weeks off is
    /// when to do it: One-Time, in its date's week).
    var isDeadline: Bool
    /// The words said a mode ("weekly", "today"), which a date weeks off doesn't change.
    var wordsSayMode: Bool
}

struct Week: Codable, Identifiable, Equatable {
    var id = UUID()
    /// The day the week starts on. This, not a moment in time, identifies the week.
    var startDay: DayKey
    var categories: [Category] = []
    /// Carry-over and repeating tasks (by their source's ID) the user deleted from this
    /// week, so syncing with the week before doesn't bring them back.
    var dismissedCarryOvers: [UUID]? = nil
    /// Repeating tasks (by title) the user deleted from this week, so syncing with the
    /// week before doesn't bring them back. Only for copies that don't know their source
    /// (older files); others are recorded in `dismissedCarryOvers`.
    var dismissedRepeating: [String]? = nil
    /// Categories (by name) the user deleted from this future week while the week before
    /// still has them, so syncing doesn't add them back.
    var dismissedCategories: [String]? = nil
    /// False for a saved future week until, as the current week, it has had its last
    /// full sync with the week before (see `ChecklistStore.syncWithPreviousWeek`).
    /// Nil only in files from before this existed; loading fills it in.
    var didFinalSync: Bool? = nil
    /// Categories whose tasks the user reordered in this week; syncing with the week
    /// before then leaves their order alone.
    var userOrderedCategories: [String]? = nil
    /// Names given here to untouched copies (`hasOwnTitle`) that left with their source (checked
    /// off, deleted, another mode), by their line (its first task's ID, `TaskLines`): if the
    /// task comes again (unchecked), its copy comes back with that name
    /// (`ChecklistStore.syncTasks`; the 1.2 logic test's 7, a mis-tap).
    var ownNames: [String: String]? = nil
    /// Repeating tasks skipped for this week (`ChecklistStore.skipThisWeek`): out of their
    /// cards here, kept so the week after is built and synced from this one as if they were
    /// in them (`withSkippedTasks`), and their lines go on (`TaskLines`).
    var skippedTasks: [SkippedTask]? = nil
    /// Dates of repeats that came and went while the app wasn't opened, noticed in this week
    /// (`ChecklistStore.placeNextDates`): Last Week lists them, "missed Jan 11", with Bring. The
    /// user's pick (b), the switcher study of 2026-12-12: Dana's Jan 11 invoice never appeared,
    /// and Last Week said "Nothing left behind"; Theo's shifts on Dec 23, 26 and 29 went
    /// without a word.
    var missedDates: [MissedDates]? = nil
    /// Dates of repeats skipped in this week (`ChecklistStore.skipDate`): each leaves a faint
    /// line in its card where the task was, "Skipped Fri, Dec 18 · Bring Back".
    var skippedDates: [SkippedDate]? = nil

    /// A repeat's dates missed while the app wasn't opened: the card it's in, the task as it
    /// would have come on the first of them, and every date missed.
    struct MissedDates: Codable, Equatable {
        var categoryName: String
        var task: ChecklistTask
        var dates: [DayKey]
    }

    /// A date of a repeat skipped here: the card, the task (its date moved on to `next`,
    /// wherever that put it; for a next one shown ahead, its line's latest task, which keeps the
    /// date in `skipsDates`), the date skipped, the card's task IDs at the skip (the task's
    /// among them), for its place, and the week the task was moved out of (nil for one shown
    /// ahead, which wasn't there to move).
    struct SkippedDate: Codable, Equatable {
        var categoryID: UUID
        var taskID: UUID
        var title: String
        var date: DayKey
        var next: DayKey?
        var order: [UUID]
        var movedFrom: DayKey?

        /// Where it goes back among `tasks`, as a skipped week's task does (`SkippedTask.place`).
        func place(among tasks: [ChecklistTask]) -> Int {
            if let k = order.firstIndex(of: taskID) {
                for id in order[..<k].reversed() { if let at = tasks.firstIndex(where: { $0.id == id }) { return at + 1 } }
                for id in order[(k + 1)...] { if let at = tasks.firstIndex(where: { $0.id == id }) { return at } }
            }
            return 0
        }
    }

    /// A repeating task skipped for its week: its card there (a card keeps its ID through a
    /// rename), its place in it, the card's tasks as they were then (`order`, their IDs, the
    /// task's own among them; none in files from before 2026-12-12), and the task as it was.
    struct SkippedTask: Codable, Equatable {
        var categoryID: UUID
        var index: Int
        var task: ChecklistTask
        var order: [UUID]? = nil

        /// Where it goes back among `tasks`: right after the nearest task that was above it at
        /// the skip and is still here, else right before the nearest that was below it, else
        /// at its place then. (By its place alone, a task added on top since, or a second
        /// skip, put it a place off: Marco's Prep, the logic test of 2026-12-12.)
        func place(among tasks: [ChecklistTask]) -> Int {
            if let order, let k = order.firstIndex(of: task.id) {
                for id in order[..<k].reversed() { if let at = tasks.firstIndex(where: { $0.id == id }) { return at + 1 } }
                for id in order[(k + 1)...] { if let at = tasks.firstIndex(where: { $0.id == id }) { return at } }
            }
            return min(max(index, 0), tasks.count)
        }
    }

    /// This week with its skipped tasks back in their cards, where they were: what the week
    /// after is built and synced from. The last skipped goes back first, so one skipped before
    /// it finds it there.
    var withSkippedTasks: Week {
        guard let skipped = skippedTasks, !skipped.isEmpty else { return self }
        var week = self
        for item in skipped.reversed() {
            guard let ci = week.categories.firstIndex(where: { $0.id == item.categoryID }),
                  !week.categories[ci].tasks.contains(where: { $0.id == item.task.id }) else { continue }
            week.categories[ci].tasks.insert(item.task, at: item.place(among: week.categories[ci].tasks))
        }
        return week
    }

    init(id: UUID = UUID(), startDay: DayKey, categories: [Category] = []) {
        self.id = id
        self.startDay = startDay
        self.categories = categories
    }

    /// A week starting on the day `startDate` falls on in the current time zone.
    init(id: UUID = UUID(), startDate: Date, categories: [Category] = []) {
        self.init(id: id, startDay: DayKey(startDate, in: .weekDates()), categories: categories)
    }

    /// Midnight at the start of the week, in the current time zone.
    var startDate: Date { startDay.date(in: .weekDates()) }

    /// Records that the user deleted the copy of `sourceID` from this week.
    mutating func dismissCarryOver(_ sourceID: UUID) {
        guard !(dismissedCarryOvers ?? []).contains(sourceID) else { return }
        dismissedCarryOvers = (dismissedCarryOvers ?? []) + [sourceID]
    }

    /// "Week of Oct 5" in the user's language and region ("Week of 5 Oct" in the UK), with
    /// the year when it isn't this year. (A numeric "10/5/26" reads as 10 May outside the US.)
    var displayTitle: String { displayTitle() }

    /// Shown in the Gregorian calendar, like every date (`Locale.gregorian`), in the phone's
    /// language; the year is shown when it isn't this year's.
    func displayTitle(now: Date = Date(), locale: Locale = .current, calendar: Calendar = .weekDates()) -> String {
        var style = Date.FormatStyle(locale: locale, calendar: calendar).month(.abbreviated).day()
        if calendar.component(.year, from: now) != calendar.component(.year, from: startDate) { style = style.year() }
        return "Week of \(startDate.formatted(style))"
    }

    private enum CodingKeys: String, CodingKey {
        case id, startDay, startDate, categories, dismissedCarryOvers, dismissedRepeating, dismissedCategories, didFinalSync
        case userOrderedCategories, ownNames, skippedTasks, missedDates, skippedDates
    }

    /// Weeks saved before `startDay` existed only have `startDate`, a moment; their day
    /// is worked out in the decoder's calendar (the current time zone) on first load.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        if let day = try container.decodeIfPresent(DayKey.self, forKey: .startDay) {
            startDay = day
        } else {
            let calendar = decoder.userInfo[.weekCalendar] as? Calendar ?? .weekDates()
            startDay = DayKey(try container.decode(Date.self, forKey: .startDate), in: calendar)
        }
        categories = try container.decode([Category].self, forKey: .categories)
        dismissedCarryOvers = try container.decodeIfPresent([UUID].self, forKey: .dismissedCarryOvers)
        dismissedRepeating = try container.decodeIfPresent([String].self, forKey: .dismissedRepeating)
        dismissedCategories = try container.decodeIfPresent([String].self, forKey: .dismissedCategories)
        didFinalSync = try container.decodeIfPresent(Bool.self, forKey: .didFinalSync)
        userOrderedCategories = try? container.decodeIfPresent([String].self, forKey: .userOrderedCategories)
        ownNames = try? container.decodeIfPresent([String: String].self, forKey: .ownNames)
        skippedTasks = try? container.decodeIfPresent([SkippedTask].self, forKey: .skippedTasks)
        missedDates = (try? container.decodeIfPresent([MissedDates].self, forKey: .missedDates)) ?? nil
        skippedDates = (try? container.decodeIfPresent([SkippedDate].self, forKey: .skippedDates)) ?? nil
    }

    /// Also writes `startDate`, so an older build of the app can still open the file.
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(startDay, forKey: .startDay)
        try container.encode(startDate, forKey: .startDate)
        try container.encode(categories, forKey: .categories)
        try container.encodeIfPresent(dismissedCarryOvers, forKey: .dismissedCarryOvers)
        try container.encodeIfPresent(dismissedRepeating, forKey: .dismissedRepeating)
        try container.encodeIfPresent(dismissedCategories, forKey: .dismissedCategories)
        try container.encodeIfPresent(didFinalSync, forKey: .didFinalSync)
        try container.encodeIfPresent(userOrderedCategories, forKey: .userOrderedCategories)
        try container.encodeIfPresent(ownNames, forKey: .ownNames)
        try container.encodeIfPresent(skippedTasks, forKey: .skippedTasks)
        try container.encodeIfPresent(missedDates, forKey: .missedDates)
        try container.encodeIfPresent(skippedDates, forKey: .skippedDates)
    }

    // Whether a week is past, current or future depends on today, so the store answers
    // it (`isPastWeek(_:)` etc.), using a clock tests can control.

    /// Calendar weekday numbers for the supported week start days.
    static let sunday = 1
    static let monday = 2

    /// Start (midnight) of the week containing `date`. `firstWeekday` is 1 for
    /// Sunday or 2 for Monday; the store passes the user's setting. Worked out in the
    /// Gregorian calendar, in `calendar`'s time zone.
    static func startOfWeek(containing date: Date, firstWeekday: Int = monday, calendar: Calendar = .weekDates()) -> Date {
        var calendar = Calendar.weekDates(in: calendar.timeZone)
        calendar.firstWeekday = firstWeekday  // must be set, or US locales default to Sunday
        var components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        components.weekday = firstWeekday
        return calendar.date(from: components) ?? date
    }
}

/// What the Weeks calendar shows of one week (`ChecklistStore.calendarDates`; the user's
/// design, 2026-12-10): the days holding a task's date, each circled in purple (a day task's
/// day isn't: "omit tasks just on a day with no date"), and the cards those tasks are in, for
/// the chips under the picked week.
nonisolated struct CalendarWeekDates: Equatable {
    /// A card with tasks dated in the week: its name, and each task's date, soonest first
    /// (two tasks on one day are that day twice).
    struct Card: Equatable, Identifiable {
        let name: String
        let dates: [DayKey]
        var id: String { name }
    }

    var days: Set<DayKey> = []
    /// Every card with a task dated in the week, as `cards(on:)` orders them.
    var cards: [Card] = []

    /// The cards with a task dated on a day `shown` takes (a month's row of a week across two
    /// months takes its own days), each with only those dates: by the soonest, then by name,
    /// so they read like the week.
    func cards(on shown: (DayKey) -> Bool) -> [Card] {
        cards.compactMap { card in
            let dates = card.dates.filter(shown)
            return dates.isEmpty ? nil : Card(name: card.name, dates: dates)
        }
        .sorted { a, b in
            a.dates[0] != b.dates[0] ? a.dates[0] < b.dates[0]
                : a.name.localizedStandardCompare(b.name) == .orderedAscending
        }
    }
}

// MARK: - Saved Category Template

struct CategoryTemplate: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var symbol: String
}

// MARK: - Default Categories

extension CategoryTemplate {
    static let starters: [CategoryTemplate] = [
        CategoryTemplate(name: "Errands", symbol: "cart"),
        CategoryTemplate(name: "Work", symbol: "briefcase"),
        CategoryTemplate(name: "Fitness", symbol: "figure.run"),
        CategoryTemplate(name: "Study", symbol: "book"),
        CategoryTemplate(name: "Appointments", symbol: "calendar.badge.clock"),
    ]
}

// MARK: - Appearance

enum AppearanceMode: String, Codable, CaseIterable {
    case system
    case light
    case dark
    /// Spring, summer, fall or winter colors by today's date (`Season`), light or dark as
    /// the phone is set.
    case seasonal
    case retro

    var label: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        case .seasonal: "Seasonal"
        case .retro: "Retro"
        }
    }

    var symbol: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max"
        case .dark: "moon"
        case .seasonal: Season.current.symbol
        case .retro: "terminal"
        }
    }
}

// MARK: - Retro Color

enum RetroColor: String, Codable, CaseIterable {
    case green
    case amber
    case blue
    case white
    case red
    case purple

    var label: String {
        switch self {
        case .green: "Green"
        case .amber: "Amber"
        case .blue: "Blue"
        case .white: "White"
        case .red: "Red"
        case .purple: "Purple"
        }
    }
}

/// Settings from a newer version may name a theme or retro color this one doesn't have:
/// they read as the default instead of making the whole settings file unreadable (which
/// would stop the app at "Planner Unavailable").
extension AppearanceMode {
    init(from decoder: Decoder) throws {
        self = AppearanceMode(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .system
    }
}

extension RetroColor {
    init(from decoder: Decoder) throws {
        self = RetroColor(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .green
    }
}


/// A task's time of day (minutes after midnight, `ChecklistTask.timeOfDay`) as the phone writes
/// times ("3:40 PM", "15:40"), and its alert's words (1.3 step 5).
enum TaskTime {
    static func text(_ minutes: Int, calendar: Calendar = .current) -> String {
        let date = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
        // In the calendar's zone, as the moment was made: in the phone's, an 8 PM alert set in
        // Chicago said "9:00 PM" once the phone was in New York (the logic test of 2026-12-13).
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.timeZone = calendar.timeZone
        return date.formatted(style)
    }

    /// A day's words ("Fri, Dec 18", "Friday") in `calendar`'s zone, where its `DayKey` is
    /// midnight: in another zone west of it, they named the day before.
    static func dayWords(_ day: DayKey, _ style: Date.FormatStyle, calendar: Calendar) -> String {
        var style = style
        style.timeZone = calendar.timeZone
        return day.date(in: calendar).formatted(style)
    }

    static func minutes(of date: Date, calendar: Calendar = .current) -> Int {
        calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
    }

    /// The alert choices, in minutes before the time (0 at the time).
    static let alertChoices = [0, 5, 15, 30, 60]
    /// 1 Day Before and 1 Week Before, for a task with a day or a date.
    static let dayBefore = 24 * 60
    static let weekBefore = 7 * 24 * 60

    /// A time alert's words under the task's name: "7:00 PM, in Family" at the time, else
    /// "In 15 minutes, at 7:00 PM, in Family" or "In 1 hour, …".
    static func alertBody(time: Int, before: Int, category: String, calendar: Calendar = .current) -> String {
        let at = text(time, calendar: calendar)
        switch before {
        case ...0: return "\(at), in \(category)"
        case 60: return "In 1 hour, at \(at), in \(category)"
        case dayBefore: return "Tomorrow at \(at), in \(category)"
        case weekBefore: return "In 1 week, at \(at), in \(category)"
        case ..<60: return "In \(before) minutes, at \(at), in \(category)"
        default: return "In \(span(before)), at \(at), in \(category)"
        }
    }

    /// A lead in words: "45 min", "1 hr 30 min", "2 hr", "1 day 6 hr" (a lead turned on the
    /// Reminder page's wheel, the user, 2026-12-13).
    static func span(_ minutes: Int) -> String {
        let days = minutes / 1440, hours = minutes % 1440 / 60, mins = minutes % 60
        var parts: [String] = []
        if days > 0 { parts.append(days == 1 ? "1 day" : "\(days) days") }
        if hours > 0 { parts.append("\(hours) hr") }
        if mins > 0 || parts.isEmpty { parts.append("\(mins) min") }
        return parts.joined(separator: " ")
    }

    /// A Custom… alert's words under the task's name: "Your reminder, in Errands".
    static func customBody(category: String) -> String { "Your reminder, in \(category)" }

    /// A Custom… alert's date and time: "Sat, Mar 7, 6:00 PM".
    static func text(_ moment: AlertMoment, calendar: Calendar = .current) -> String {
        let day = dayWords(moment.day, .dateTime.weekday(.abbreviated).month(.abbreviated).day().locale(.gregorian), calendar: calendar)
        return "\(day), \(text(moment.minute, calendar: calendar))"
    }

    static func alertWords(_ before: Int?, at moment: AlertMoment? = nil) -> String {
        if let moment { return text(moment) }
        switch before {
        case nil: return "No alert"
        case 0: return "At the time"
        case 60: return "1 hour before"
        case dayBefore: return "1 day before"
        case weekBefore: return "1 week before"
        case let minutes?: return "\(span(minutes)) before"
        }
    }
}
