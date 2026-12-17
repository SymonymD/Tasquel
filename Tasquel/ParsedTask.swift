import Foundation

// MARK: - Parsed Task

/// A task worked out from plain words ("Run 3 times every week", "Groceries: milk, eggs").
/// Plain Swift with no AI framework in it: a parser fills it in, and the store adds it.
/// Only `AppleIntelligenceTaskParser` knows about Apple Intelligence, so another platform
/// (or no parser at all) can replace it without touching anything else.
extension ParsedTask {
    /// A link is something to get to sometime, not this week's chore (the user, 2026-11-19:
    /// "they're things they might want to save for... whenever"): a task with one, or a list
    /// of them, carries over until it's checked, as a new list does, unless a mode was picked
    /// or the words gave one besides One-Time. Not in a This week only card, which has no
    /// next week. (`placeParsedTask` applies it; Smart Add first too, so its note says so.)
    mutating func carryLinksOver(inThisWeekOnlyCard: Bool) {
        guard link != nil || itemLinks.contains(where: { $0 != nil }), mode == .oneTime, !keepsMode, !inThisWeekOnlyCard else { return }
        mode = .carryOver
    }

    /// A task about ending a service's subscription or trial ("Cancel Netflix trial by Jan
    /// 5th") gets its cancel or manage page as its link (`CancelLink`; the user, 2026-12-06),
    /// read from `words` (Smart Add's, as typed) or its name. Not when one was typed, nor for
    /// a list or a goal. Before `carryLinksOver`: something to cancel stays until it's done.
    mutating func takeCancelPage(from words: String? = nil) {
        guard link == nil, itemLinks.isEmpty, type == .checkbox, let page = CancelLink.page(for: words ?? title) else { return }
        link = page
    }
    /// A date written in the words (`TypedDate`, "january 9", "12/22", "Thanksgiving") is the
    /// task's at once, as Set Date gave it (the user, 2026-12-10: "drop the 'set date' button
    /// and just.. set the date for the user; it already appears to know the date"). The name
    /// is already without it (a holiday keeps its name); a deadline or a bill ("by", "due",
    /// `isDeadline`) keeps a One-Time task here, carrying over until then, unless a mode was
    /// picked; a task One-Time by the words goes into its date's week (`placeParsedTask`).
    /// A days task as it will be (`ChecklistTask.isDaysTask`): Smart Add opens no goal settings.
    var isDaysTask: Bool {
        type == .goal && goalPeriod == .day && goalLimit != true && goalTarget == 1 && goalKind != .time
            && goalUnit.trimmingCharacters(in: .whitespaces).isEmpty
    }

    mutating func takeTypedDate(_ found: TypedDate, in text: String, pickedMode: Bool) {
        lastDay = found.day
        lastDayIsWeek = false
        dateRepeat = found.repeats
        dateRepeatWeek = nil
        dateRepeatDay = nil
        if found.isDeadline(in: text), mode == .oneTime, !pickedMode { mode = .carryOver }
    }
}

struct ParsedTask: Equatable {
    var title: String
    var type: TaskType = .checkbox
    var mode: TaskMode = .oneTime
    /// A goal's target: minutes for time goals. Nil leaves the goal for the user to set.
    var goalTarget: Double?
    var goalKind: GoalUnitKind = .quantity
    /// A custom goal's unit ("pages").
    var goalUnit = ""
    /// The goal's step, when the words give one ("gym 3 times 45 min" steps by 45).
    var goalStep: Double?
    /// A Day goal's days (`ChecklistTask.goalDays`): "meditate 10 min daily" is 10 minutes
    /// a day on 7 days, "Mon, Wed, Fri" 3.
    var goalDays: Int?
    /// Day for an amount or a count per day, or days named (`goalDays`); nil, the week's.
    var goalPeriod: GoalPeriod?
    /// A Day goal's planned days ("Mon, Wed, Fri", weekdays): `ChecklistTask.goalWeekdays`.
    var goalWeekdays: [Int]?
    /// A goal to stay under ("no more than 4 hours", "calories under 2,300 a day").
    var goalLimit: Bool?
    /// A list's items.
    var items: [String] = []
    /// The one weekday the words name ("on Friday", "every Monday"), 1 Sunday … 7 Saturday.
    var day: Int?
    /// The week `day` is in when the words said it from today ("tomorrow", "this weekend"),
    /// not from the week on screen: typed while next week was showing, "tomorrow" went to
    /// next week's Thursday (the dates study, 2026-11-23). Nil: the week it's added in.
    var dayWeek: DayKey?
    /// The week of a date the words give that's before the week on screen: the task goes
    /// there ("Order gifts by Dec 15" typed on January's page went into January with no date:
    /// the 1.2 logic test's 8). Nil: the week it's added in.
    var dateWeek: DayKey?
    /// A time of day the words gave, or the add row's Time (minutes after midnight, 1.3 step
    /// 5): the task's, with `alertMinutesBefore`'s alert (at the time unless one was picked;
    /// nil, none).
    var timeOfDay: Int?
    var alertMinutesBefore: Int? = 0
    /// Custom…: an alert at a date and time of its own, in place of `alertMinutesBefore`'s.
    var alertAt: AlertMoment?
    /// The new task's reminders switched off on Reminder's page (`ChecklistTask.remindersOff`).
    var remindersOff = false
    /// A date picked in the type and mode popup: the task's last day (`expiresOn`), a whole
    /// week's with `lastDayIsWeek`.
    var lastDay: DayKey?
    var lastDayIsWeek = false
    /// `lastDay` came from a day (a day is a date off Repeating): the task's `dateIsDay`.
    var dateIsDay = false
    /// Every Month or Every Year for `lastDay` (the calendar's Repeat, or Smart Add's
    /// "monthly", "every year", a birthday): the task is One-Time in the week of each date.
    var dateRepeat: DateRepeat?
    /// With Every Month on its weekday, which of it in the month (1…4, -1 the last): the
    /// task's `dateRepeatWeek`. Nil: `lastDay`'s own place.
    var dateRepeatWeek: Int?
    /// Hide Until picked in the add row's calendar (its menu, or Set's question): the task's
    /// `dateRepeatShows`, placed as the answer places a task (`hideUntilWeek(of:)`).
    var dateRepeatShows: RepeatShows?
    /// The day of the month the date repeats on (the task's `dateRepeatDay`): 31 for "last
    /// week of the month", so a 30-day month's end is followed by the 31st. Nil: `lastDay`'s own.
    var dateRepeatDay: Int?
    /// The mode was picked in the type and mode popup: the date's rule doesn't change it (a
    /// One-Time picked after the date stays One-Time, with its warning).
    var keepsMode = false
    /// A link taken out of the typed words (`TaskLink.split`), before anything reads them.
    var link: URL?
    /// A list's items' links, by place in `items` (several links pasted at once make a list,
    /// an item a link; the user, 2026-11-19). Empty, or as long as `items`.
    var itemLinks: [URL?] = []
}

/// Turns typed words into a task. Nil when the words can't be worked out, in which case
/// the text is added as a plain task.
protocol TaskTextParser {
    var isAvailable: Bool { get }
    /// Called when the user starts typing, so the first parse is quicker.
    func prepare()
    func parse(_ text: String) async throws -> ParsedTask?
}

/// Thrown by a parser that leaves the words alone: with no real word and no digit in
/// them ("asldkjlkd") there's nothing to read, so they're added as typed.
enum TaskTextParserError: Error {
    case noRealWords
}

extension ChecklistStore {
    /// Adds a parsed task, with its goal or list items, to a category of the viewed week
    /// in one save. With `weekStart`, only while that week is still the one viewed (the
    /// user may have moved on while the parser worked). Returns its ID.
    @discardableResult
    func addParsedTask(_ parsed: ParsedTask, categoryID: UUID, weekStart: DayKey? = nil) -> UUID? {
        placeParsedTask(parsed, categoryID: categoryID, weekStart: weekStart)?.id
    }

    /// As `addParsedTask`, saying which week the task went into. A day that has already gone
    /// by this week means next week's ("Call dentist Thursday" typed on a Friday, or Thursday
    /// picked for it): a Repeating task or a goal goes into next week's card of that name, on
    /// that day (the user's rule, 2026-11-14, after four of six new users saw tasks "late" the
    /// moment they added them); any other takes the day's next date (a day is a date, 2026-12-13),
    /// so Carry Over stays here until it and One-Time goes into its date's week (JB, 2026-12-15).
    /// A card that doesn't come back next week (This week only) keeps it here.
    /// `anchor`: the task added from the line before, pasted with it, which this one follows.
    func placeParsedTask(_ parsed: ParsedTask, categoryID: UUID, weekStart: DayKey? = nil,
                         after anchor: UUID? = nil) -> (id: UUID, weekStart: DayKey)? {
        var parsed = parsed
        parsed.takeCancelPage()
        parsed.carryLinksOver(inThisWeekOnlyCard: selectedWeek?.categories.first { $0.id == categoryID }?.isThisWeekOnly == true)
        let placed = placingParsedTask(parsed, categoryID: categoryID, weekStart: weekStart, after: anchor)
        guard let placed else { return nil }
        // Gone into another week: the card keeps it a moment, first among the unpinned tasks
        // where a new one goes, saying where it's going (`leaving`).
        if let week = selectedWeek, placed.weekStart != week.startDay,
           let task = weeks.first(where: { $0.startDay == placed.weekStart })?.categories.flatMap(\.tasks).first(where: { $0.id == placed.id }) {
            let pinned = week.categories.first { $0.id == categoryID }?.orderedTasks(firstWeekday: firstWeekday).last { $0.isPinned }
            noteLeaving(task, from: categoryID, to: placed.weekStart, after: pinned?.id, canUndo: true)
        }
        // A link alone names the task for its site until the page's own name is found; so do
        // a list's items.
        if let link = parsed.link {
            lookUpPageName(taskID: placed.id, link: link, title: parsed.title.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        if parsed.itemLinks.contains(where: { $0 != nil }),
           let task = weeks.first(where: { $0.startDay == placed.weekStart })?.categories.flatMap(\.tasks).first(where: { $0.id == placed.id }) {
            for item in task.subtasks {
                if let link = item.link { lookUpPageName(taskID: placed.id, itemID: item.id, link: link, title: item.title) }
            }
        }
        return placed
    }

    private func placingParsedTask(_ parsed: ParsedTask, categoryID: UUID, weekStart: DayKey?,
                                   after anchor: UUID?) -> (id: UUID, weekStart: DayKey)? {
        // A day is a date off Repeating (`setTaskDay`): "invoice acme friday" is that Friday, in
        // the week its words or the add row gave, or the next once it's gone by. Goals keep days.
        var parsed = parsed
        if parsed.lastDay == nil, let day = parsed.day, (1...7).contains(day), parsed.mode != .repeating,
           parsed.type != .goal, parsed.dateRepeat == nil, let shown = selectedWeek?.startDay {
            let saidWeek = parsed.dayWeek  // "tomorrow" on a Sunday: next week's, as said
            let date = dayDate(day, inWeekStarting: parsed.dayWeek ?? shown)
            parsed.lastDay = date
            parsed.lastDayIsWeek = false
            parsed.dayWeek = nil
            // "tomorrow" typed while next week shows: this week's, the screen going back with it.
            if weekOfDate(date) < shown { parsed.dateWeek = weekOfDate(date) }
            parsed.dateIsDay = true
            // A day gone by, typed with no mode picked, stays here like a picked one, carrying over
            // until next week's date (JB's pick 4a, the logic test of 2026-12-16: "send acme
            // invoice monday" typed on a Wednesday went to next week with the pop-up, Monday picked
            // in the options stayed). A typed day alone reads One-Time; not in a Just this week card.
            let thisWeekOnly = selectedWeek?.categories.first { $0.id == categoryID }?.isThisWeekOnly == true
            if parsed.mode == .oneTime, !parsed.keepsMode, !thisWeekOnly, saidWeek == nil,
               weekOfDate(date) > shown {
                parsed.mode = .carryOver
            }
        }
        let title = parsed.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, weekStart == nil || selectedWeek?.startDay == weekStart else { return nil }
        var task = ChecklistTask(title: title, mode: parsed.mode, taskType: parsed.type)
        task.link = parsed.link
        task.dayOfWeek = parsed.day.flatMap { (1...7).contains($0) ? $0 : nil }
        // No time on a goal (a days task aside: `ChecklistTask.takesTime`), whatever was typed
        // or picked: "run 15 miles a week at 9am" is the goal alone (JB, 2026-12-15).
        let time = ChecklistTask.takesTime(type: parsed.type, isDaysTask: parsed.isDaysTask) ? parsed.timeOfDay : nil
        task.timeOfDay = time
        task.alertMinutesBefore = time == nil || parsed.alertAt != nil ? nil : parsed.alertMinutesBefore
        task.alertAt = time == nil ? nil : parsed.alertAt
        task.remindersOff = parsed.remindersOff ? true : nil
        // A date before the week on screen: the task goes into its date's week, so its rules
        // are that week's.
        let earlierWeek = parsed.dateWeek.flatMap { week in selectedWeek.map { week < $0.startDay } == true ? week : nil }
        let start = earlierWeek ?? selectedWeek?.startDay
        // A one-time task dated after this week goes into the week of its date (as
        // `setTaskDate`), unless that week has no card of this one's name.
        var datesWeek: DayKey?
        if let lastDay = parsed.lastDay {
            task.expiresOn = lastDay
            task.expirySetOn = currentDay
            task.dateIsDay = parsed.dateIsDay ? true : nil
            task.expiresWithWeek = parsed.lastDayIsWeek
            // A date that repeats: the same rules, and the next one once it's gone by
            // (`setTaskDate`, `placeNextDates`).
            if let repeats = parsed.dateRepeat, !parsed.lastDayIsWeek {
                task.dateRepeat = repeats
                task.dateRepeatDay = parsed.dateRepeatDay.flatMap { (1...31).contains($0) ? $0 : nil } ?? lastDay.day
                task.dateRepeatWeek = repeats.week(parsed.dateRepeatWeek, for: lastDay)
                // Every N Days or Months with no number: no repeat to go by.
                if (repeats == .everyDays || repeats == .everyMonths) && task.dateRepeatWeek == nil {
                    task.dateRepeat = nil
                    task.dateRepeatDay = nil
                }
            }
            // Every Week on a Repeating task: every week on its date's weekday, from this week,
            // or from its date's week if Week Of was picked (the user, 2026-12-13).
            if task.mode == .repeating && task.dateRepeat == .everyDays && task.dateRepeatWeek == 7 {
                task.dayOfWeek = calendar.component(.weekday, from: lastDay.date(in: calendar))
            }
            // Hide Until picked in the options or the calendar: as answered on the task (Week Of
            // on a date that doesn't repeat too).
            if let shows = parsed.dateRepeatShows,
               RepeatShows.choices(forDate: task.dateRepeat, week: task.dateRepeatWeek).contains(shows) {
                task.dateRepeatShows = shows
            }
            let hiddenUntil = task.dateRepeatShows == nil ? nil
                : hideUntilWeek(of: task).flatMap { week in start.flatMap { week > $0 ? week : nil } }
            // A goal with a deadline after this week, One-Time only by its words, works toward it
            // from now: Carry Over until its date, its total kept week to week (JB's pick 5a, the
            // logic test of 2026-12-16: "Save $500 by dec 15" went into December's week).
            if task.mode == .oneTime, task.taskType == .goal, !parsed.keepsMode, let start,
               lastDay > start.adding(days: 6),
               selectedWeek?.categories.first(where: { $0.id == categoryID })?.isThisWeekOnly != true {
                task.mode = .carryOver
            }
            if task.mode == .oneTime, let start, lastDay > start.adding(days: 6) {
                let week = weekOfDate(lastDay)
                datesWeek = week
                task.dayOfWeek = ChecklistTask.dateWeekday(lastDay, wholeWeek: parsed.lastDayIsWeek, weekStart: week, calendar: calendar)
            } else if let hiddenUntil {
                datesWeek = hiddenUntil
                if task.mode != .repeating {
                    task.dayOfWeek = ChecklistTask.dateWeekday(lastDay, wholeWeek: parsed.lastDayIsWeek, weekStart: hiddenUntil, calendar: calendar)
                }
            } else if let start {
                // A date's rules, here for every way a task is added with one (the add row,
                // Smart Add): a date inside the week is its day (as `setTaskDate`).
                if !parsed.keepsMode { task.mode = ChecklistTask.dateMode(task.mode, lastDay: lastDay, weekStart: start) }
                if let weekday = ChecklistTask.dateWeekday(lastDay, wholeWeek: parsed.lastDayIsWeek, weekStart: start, calendar: calendar) {
                    task.dayOfWeek = weekday
                } else if task.mode != .repeating {
                    // A later week's date is its day: no day this week (a day and a date are
                    // one choice, except a repeating task's day "until" its date).
                    task.dayOfWeek = nil
                }
            }
        }
        switch parsed.type {
        case .goal:
            // The unit is kept even without an amount, ready for the target to be typed.
            task.goalUnitKind = parsed.goalKind
            task.goalUnit = parsed.goalKind == .custom && !parsed.goalUnit.isEmpty ? parsed.goalUnit : nil
            // Time in whole minutes, as every time goal (a model's 10.5 min too).
            let whole = { (value: Double) in parsed.goalKind == .time ? max(1, value.rounded()) : value }
            if let target = parsed.goalTarget.map(whole), target.isFinite, target > 0 {
                task.goalTarget = min(target, GoalUnitKind.maxValue)
                if let step = parsed.goalStep.map(whole), step.isFinite, step > 0 {
                    task.goalStep = min(step, GoalUnitKind.maxValue)
                }
                // A day's amount on its days: dots ("8 glasses a day" is 8 on 7 days).
                task.goalLimit = parsed.goalLimit == true ? true : nil
                if parsed.goalPeriod == .day {
                    task.goalPeriod = .day
                    task.goalDays = parsed.goalDays.flatMap { (1...7).contains($0) ? $0 : nil }
                    task.goalWeekdays = parsed.goalWeekdays
                    // Set up partway through this week: the days before don't count.
                    task.goalOpenWeekdays = selectedWeek.flatMap(openWeekdaysInCurrentWeek)
                }
            }
        case .list:
            task.subtasks = parsed.items.enumerated()
                .map { SubTask(title: $1.trimmingCharacters(in: .whitespacesAndNewlines),
                               link: parsed.itemLinks.indices.contains($0) ? parsed.itemLinks[$0] : nil) }
                .filter { !$0.title.isEmpty }
        case .checkbox:
            break
        }
        if let datesWeek, let name = selectedWeek?.categories.first(where: { $0.id == categoryID })?.name {
            if let id = addTask(task, toWeekStarting: datesWeek, categoryNamed: name, onTop: true) { return (id, datesWeek) }
            // No such card there (This week only): it carries over until its date instead, which
            // turns a Just this week card off (`keepCategory`), so the card comes back for it and
            // its date still repeats (the user's pick 10a, the 1.3 logic test of 2026-12-10: a
            // monthly line typed there lost its repeat). Its line asks Hide Until, as a carry-over
            // task's does.
            task.mode = .carryOver
            task.dayOfWeek = nil
        } else if let earlierWeek, let name = selectedWeek?.categories.first(where: { $0.id == categoryID })?.name,
                  let id = addTask(task, toWeekStarting: earlierWeek, categoryNamed: name, onTop: true) {
            return (id, earlierWeek)
        } else if let dayWeek = parsed.dayWeek, task.dayOfWeek != nil, let week = selectedWeek, dayWeek != week.startDay,
                  let name = week.categories.first(where: { $0.id == categoryID })?.name,
                  let id = addTask(task, toWeekStarting: dayWeek, categoryNamed: name, onTop: true) {
            return (id, dayWeek)
        } else if let weekday = task.dayOfWeek, dayHasGoneBy(weekday), let week = selectedWeek,
                  let name = week.categories.first(where: { $0.id == categoryID })?.name,
                  let id = addTask(task, toWeekStarting: week.startDay.adding(days: 7), categoryNamed: name, onTop: true) {
            return (id, week.startDay.adding(days: 7))
        }
        guard let id = addTask(task, categoryID: categoryID, after: anchor), let start = selectedWeek?.startDay else { return nil }
        return (id, start)
    }
}

// MARK: - Text Hints

/// Plain rules for schedule phrases people type ("3x per week", "3 days a week", "weekly",
/// "every Monday", "Mon, Wed, Fri", "on weekends", "tomorrow", "until it's done",
/// "sometime"). Smart Add checks them after the model and they win when they match, since a
/// small model can miss them. They only catch clear phrases; anything else is left exactly
/// as typed. No AI framework, so they work anywhere.
enum TaskTextHints {
    /// Whether the words date a task by a weekday alone, "due friday", "by fri", with no month
    /// or written date: its date is a day's (`dateIsDay`, the user's pick 7a, the logic test of
    /// 2026-12-14: "paper due friday" kept its date when made Repeating, "paper friday" didn't).
    static func datesByWeekday(_ text: String, weekday: Int) -> Bool {
        let names = ["sun(day)?", "mon(day)?", "tue(s|sday)?", "wed(s|nesday)?", "thu(r|rs|rsday)?", "fri(day)?", "sat(urday)?"]
        guard (1...7).contains(weekday) else { return false }
        let lower = text.lowercased()
        let months = #"\b(jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*\.?\s*\d|\d{1,2}/\d{1,2}|\d(st|nd|rd|th)\b"#
        guard lower.range(of: months, options: .regularExpression) == nil,
              lower.range(of: #"\b(from|after)\b"#, options: .regularExpression) == nil else { return false }
        return lower.range(of: "\\b\(names[weekday - 1])\\b", options: .regularExpression) != nil
    }

    /// Corrects a parsed task from the words it came from. When a rule matched, the title
    /// loses the schedule and count; otherwise it's left as it was.
    static func refine(_ parsed: ParsedTask, from text: String) -> ParsedTask {
        var task = parsed
        let lower = text.lowercased()
        // Amounts are found without numbers that name things ("Exam 3", "chapter 4 notes").
        // A most to stay under, before a number ("no more than 4 hours", "under 2,300",
        // "max 2300"): the goal is a limit, and the words come out before the amount is read
        // (Amara's and Jamal's limits were a 4h target and checkboxes, 2026-11-24).
        let isLimit = lower.range(of: limitWords + #"\s+\$?\d"#, options: .regularExpression) != nil
        // A time of day isn't an amount either ("at 7 AM", `withoutTimesOfDay`).
        let amounts = withoutTimesOfDay(withoutLabelNumbers(isLimit ? lower.replacingOccurrences(of: limitWords + #"(?=\s+\$?\d)"#, with: " ", options: .regularExpression) : lower))
        // "Call Mom on Friday", "Gym every Monday": the task is for that day.
        if task.day == nil { task.day = weekdayNamed(lower) }
        var matched = true
        // A day's amount or a session's, read by the rules below.
        var amountByRule = false
        if let mode = scheduleMode(lower) ?? scheduleMode(withoutAmount(lower)) {
            task.mode = mode
        } else {
            matched = false
        }
        // A "Name: a, b" list wins over counts ("Daily habits: water, walk" is a list).
        let list = colonList(text)
        // "Meditate 10 min daily", "7 pull-ups a day": a Day goal, the day's amount on its
        // days (dots), even if the parser found the week's total (the user, 2026-11-23: dots
        // for "a day", switched to the week's 49 in the editor if wanted).
        if list == nil, task.type != .list, let daily = dailyAmount(amounts) {
            task.type = .goal
            task.goalTarget = daily.perDay
            task.goalKind = daily.kind
            task.goalUnit = daily.unit
            task.goalStep = nil
            task.goalDays = daily.days
            task.goalPeriod = .day
            // "10 min a day" is a schedule too.
            if !matched { task.mode = .repeating }
            task.title = title(task.title, without: daily.phrase, unit: daily.unit)
            matched = true
            amountByRule = true
        } else if list == nil, task.type != .list, let sessions = sessionAmount(amounts) {
            // "Gym 3 times 45 min": 135 minutes, 45 at a time, over 3 days. Repeating only if
            // the words say how often ("3 times a week"), which the schedule rules read.
            task.type = .goal
            task.goalTarget = sessions.value
            task.goalKind = sessions.kind
            task.goalUnit = sessions.unit
            task.goalStep = sessions.perSession
            // A Week goal: the sessions on any days (two in one day too).
            task.goalDays = nil
            task.goalPeriod = nil
            // The amount first: "three 45-minute sessions" is a count once it's gone.
            task.title = title(title(task.title, without: sessions.amountPhrase, unit: sessions.unit),
                               without: sessions.countPhrase, unit: sessions.unit)
            matched = true
            amountByRule = true
        }
        // "3x per week": a Week goal of 3, unless the parser already found an amount. Days
        // ("daily", "Mon, Wed, Fri", "3 days a week", "twice a day") make a Day goal, whatever
        // the parser found ("meditate daily" was its 7 for the week).
        let count = list == nil ? goalCount(amounts) : nil
        let days = list == nil && !amountByRule ? dayCount(amounts) : nil
        // The amount is the rules' own: the words' unit below doesn't replace it.
        let rulesAmount = amountByRule || count != nil
        // A count of 1 a day from day words alone, not when the words have a number the
        // rules couldn't read: "Log protein 150g every day" was a goal of 1 a day (Jamal and
        // Lena, the goals study, 2026-11-24).
        let strayNumber = days?.perDay == 1
            && amounts.replacingOccurrences(of: daysAWeek, with: " ", options: [.regularExpression, .caseInsensitive]).contains(where: \.isNumber)
        if let days, task.type != .list, !strayNumber {
            task.type = .goal
            task.goalTarget = Double(days.perDay)
            task.goalKind = .quantity
            task.goalUnit = ""
            task.goalStep = nil
            task.goalDays = days.days
            task.goalPeriod = .day
            matched = true
        } else if list == nil, let count, task.type != .list,
           task.type != .goal || task.goalTarget == nil {
            task.type = .goal
            task.goalTarget = Double(count)
            task.goalKind = .quantity
            task.goalUnit = ""
            matched = true
        }
        // One day a week is the week's amount on that day ("Transfer $150 every Friday"), not a
        // Day goal on 1 day ("0/1 days", the goals study, 2026-11-23).
        if task.goalPeriod == .day, task.goalDays == 1 {
            task.goalPeriod = nil
            task.goalDays = nil
        }
        if matched { task.title = cleanTitle(task.title, fallback: text) }
        // "Read 90 pages", "Practice piano 2 hours", "Jog 3hrs": a goal of that amount, in its
        // unit. The words win over the model's amount (on a phone it made "jog 3hrs this week"
        // a goal of 3; the user, 2026-11-23), not over the rules' own above.
        if list == nil, task.type != .list, !rulesAmount, let amount = unitAmount(amounts) {
            task.type = .goal
            task.goalTarget = amount.value
            task.goalKind = amount.kind
            task.goalUnit = amount.unit
            task.goalStep = nil
            task.goalDays = nil
            // "Run 20 km a week": the week's total, every week; "6 hours this week" is this
            // week's. Either way the words go with the amount ("Run a week" was its name,
            // 2026-11-22). A comma between too: "Run 20 miles, this week" was "Run , this week"
            // (the 1.3 logic test).
            let week = #"(\s*,?\s+((a|per|each|every|this)\s+(week|wk)\b|weekly\b))?"#
            if !matched, let at = amounts.range(of: amount.phrase),
               amounts[at.upperBound...].range(of: #"^\s*,?\s+((a|per|each|every)\s+(week|wk)\b|weekly\b)"#, options: .regularExpression) != nil {
                task.mode = .repeating
            }
            let phrase = (amount.kind == .time ? #"(\bfor\s+)?"# : "") + NSRegularExpression.escapedPattern(for: amount.phrase) + week
            task.title = title(task.title, without: phrase, unit: amount.unit)
        }
        // The days the words name, for a Day goal ("Mon, Wed, Fri", weekdays): its plan
        // (Sofia's podcast was any 3 days, 2026-11-24).
        if task.type == .goal, task.goalPeriod == .day, let planned = namedWeekdays(amounts) {
            task.goalWeekdays = planned
            task.goalDays = planned.count
        }
        if task.type == .goal, task.goalTarget != nil, isLimit {
            task.goalLimit = true
            // Its words leave the name ("Admin no more than" was one).
            let named = task.title.replacingOccurrences(of: limitWords, with: " ", options: [.regularExpression, .caseInsensitive])
            task.title = cleanTitle(named, fallback: task.title)
        }
        // An amount on one weekday, every week ("Twenty pushups every Monday", "run 3 miles
        // every saturday"): that day's goal, a Day goal of the amount on that day alone, its
        // dot there (JB, 2026-12-16: a weekly goal with Monday for its day went to next week
        // and would read late on Tuesday: "maybe that should be a day dot?"). Repeating; no day
        // of its own, so it stays in this week.
        // Not money ("Transfer $150 to savings every Friday" is the week's amount, put by on
        // its day: `DayGoalTests.smartAddStudyFixes`).
        if task.type == .goal, let target = task.goalTarget, target > 0, task.goalPeriod != .day, task.goalLimit != true,
           let day = task.day, !lower.contains("$"), task.goalUnit.lowercased() != "dollars", namedWeekdays(amounts) == nil,
           lower.range(of: #"\b(?:every|each)\s+(?:sun|mon|tue|wed|thu|fri|sat)[a-z]*s?\b|\b(?:sun|mon|tues|wednes|thurs|fri|satur)days\b"#,
                       options: .regularExpression) != nil {
            task.goalPeriod = .day
            task.goalDays = 1
            task.goalWeekdays = [day]
            task.goalStep = nil
            task.mode = .repeating
            task.day = nil
        }
        // "Groceries: milk, eggs, bread": a list, unless the parser already found its items.
        if task.type != .goal || task.goalTarget == nil, task.items.isEmpty, let list {
            task.type = .list
            task.title = matched ? cleanTitle(list.title, fallback: list.title) : list.title
            task.items = list.items
        }
        // "Dog list", "Grocery list", "Packing list for Maine": a list's name is a list, by
        // the rules too, its name as typed (JB, 2026-12-15: "'List' still not qualifying as a
        // list": Return read the name, `namesAList`, but the rules kept a checkbox, so the
        // Smart Add card said only "Dog list · carry over" and the options showed Checkbox).
        if task.type == .checkbox, task.items.isEmpty, namesAList(text) || namesAList(task.title) {
            task.type = .list
        }
        // A bill is never a goal, by the rules either ("Pay $150 electric bill" isn't $150 to
        // reach; `dropInvented` for the model's): the name as typed. Nor a price or a length
        // of time (`isPriceOrTimeSpan`).
        if task.type == .goal, TypedDate.isBill(lower) {
            task = notAGoal(task, title: cleanTitle(text, fallback: text))
        } else if task.type == .goal, isPriceOrTimeSpan(task, lower) {
            task = notAGoal(task, title: cleanTitle(text, fallback: text))
            task.mode = modeWithoutPrice(task, lower)
        }
        // "Remind me to call the plumber": the reminding is the app's job (a tester's task
        // kept the words, 2026-11-14). Whether or not a rule matched.
        let withoutAsk = task.title.replacingOccurrences(of: #"^\s*(please\s+)?remind\s+me\s+to\s+"#, with: "",
                                                          options: [.regularExpression, .caseInsensitive])
        if !withoutAsk.isEmpty, withoutAsk != task.title {
            task.title = withoutAsk.prefix(1).uppercased() + withoutAsk.dropFirst()
        }
        return task
    }

    /// "Today" or "tonight" is today's weekday, "tomorrow" (or "tmrw") tomorrow's, "the day
    /// after tomorrow" the day after's, "this weekend" Saturday's (Sunday's on a Sunday):
    /// Smart Add gives the task that day (it said nothing before, 2026-11-14; the dates study
    /// added the rest, 2026-11-23), in that date's week (`ParsedTask.dayWeek`): Sunday's
    /// "tomorrow" goes into next week, and "tomorrow" typed while next week shows, into this.
    static func relativeDate(_ text: String, today: DayKey, calendar: Calendar) -> DayKey? {
        let lower = text.lowercased()
        if lower.contains(#/\bday\s+after\s+(?:tomorrow|tmrw)\b/#) { return today.adding(days: 2) }
        if lower.contains(#/\b(?:tomorrow|tmrw|tmrow|tmr)\b/#) { return today.adding(days: 1) }
        if lower.contains(#/\b(?:today|tonight|tonite)\b/#) { return today }
        if lower.contains(#/\b(?:this|the)\s+(?:weekend|wknd)\b/#) {
            let weekday = calendar.component(.weekday, from: today.date(in: calendar))
            return weekday == 1 ? today : today.adding(days: 7 - weekday)
        }
        return nil
    }

    /// Whether the words hold a day or a date Smart Add reads: a weekday ("pay crew fri"), a
    /// day from today ("tomorrow", "this weekend"), a date from this week ("next Friday", "due
    /// Thursday", "in two weeks") or a written one ("Dentist 12/9", "by the 20th", a holiday).
    /// Return then runs Smart Add: three of four testers pressed it expecting the date to be
    /// read (the dates study, 2026-11-23).
    static func holdsDayOrDate(_ text: String, today: DayKey, earliest: DayKey, firstWeekday: Int, calendar: Calendar) -> Bool {
        weekdayNamed(text.lowercased()) != nil
            // Several days too ("Gym Mon Wed Fri" stayed as typed on Return while ✨ made a
            // Mon/Wed/Fri goal: Marcus, the switcher study 2026-12-07).
            || namedWeekdays(text.lowercased()) != nil
            || relativeDate(text, today: today, calendar: calendar) != nil
            || RelativeDate.find(in: text, today: today, firstWeekday: firstWeekday, calendar: calendar) != nil
            || TypedDate.find(in: text, earliest: earliest, today: today, calendar: calendar) != nil
            // A day of the month with "every month" ("pay rent first of every month"), which
            // Smart Add's bill rule reads (Ruth, the logic test of 2026-12-12: Return made it a
            // plain checkbox where ✨ made a bill).
            || TypedDate.withRepeat(nil, in: text, earliest: earliest, today: today) != nil
    }

    /// Whether Return reads one typed line with Smart Add: a day or a date in it
    /// (`holdsDayOrDate`), how many days a week (`holdsDaysAWeek`), a time of day ("Call Mom 7pm", "at 3"; 1.3, the user's time on
    /// a task), or a list's name ("Grocery list", `namesAList`; the user, 2026-12-12: Return
    /// made a checkbox where ✨ made a list). The caller fixes typos first
    /// (`AppleIntelligenceTaskParser.correctingTypos`, which this platform-neutral file doesn't
    /// call).
    static func readsOnReturn(_ text: String, today: DayKey, firstWeekday: Int, calendar: Calendar) -> Bool {
        holdsDayOrDate(text, today: today, earliest: today, firstWeekday: firstWeekday, calendar: calendar)
            || holdsDaysAWeek(text) || holdsTimeOfDay(text) || namesAList(text)
    }

    /// The weekday of `relativeDate` (1 Sunday … 7 Saturday).
    static func relativeDay(_ text: String, today: DayKey, calendar: Calendar) -> Int? {
        relativeDate(text, today: today, calendar: calendar).map { calendar.component(.weekday, from: $0.date(in: calendar)) }
    }

    /// The words without their amount, so a schedule just before it still reads as ending
    /// the words ("gym mon, wed, fri 1 hour" → "gym mon, wed, fri").
    private static func withoutAmount(_ text: String) -> String {
        guard let amount = unitAmount(text), let at = text.range(of: amount.phrase) else { return text }
        return text.replacingCharacters(in: at, with: " ")
    }

    /// The title without an amount (a pattern), and what's left cleaned up. "Do 50 pushups"
    /// is better titled "Pushups" than "Do".
    private static func title(_ title: String, without phrase: String, unit: String) -> String {
        // An "of" after the amount goes with it ("Drink 48oz of water every day" was "Drink of
        // water", JB, 2026-12-17; "Drink 8 glasses of water a day" is "Drink water").
        let stripped = title.replacingOccurrences(of: "(?:" + phrase + #")(?:\s+of\b)?"#, with: " ", options: [.regularExpression, .caseInsensitive])
        // Nothing but the amount: it's named for what's counted ("49 pull-ups a week" is
        // "Pull-ups"; it kept all the words, the goals study, 2026-11-23).
        if !unit.isEmpty, stripped.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters)).isEmpty {
            return unit.prefix(1).uppercased() + unit.dropFirst()
        }
        var cleaned = cleanTitle(stripped, fallback: title)
        // A name that would end on "to", "for", "of"… keeps what's counted ("Apply to 10 jobs a
        // week" was "Apply to", the goals study, 2026-11-24).
        if !unit.isEmpty, let last = cleaned.split(separator: " ").last?.lowercased(),
           ["to", "for", "on", "of", "with", "about", "from", "at"].contains(last) {
            cleaned += " \(unit)"
        }
        let filler: Set<String> = ["do", "make", "get", "go", "have", "complete", "finish", "hit"]
        guard !unit.isEmpty, filler.contains(cleaned.lowercased()) else { return cleaned }
        return unit.prefix(1).uppercased() + unit.dropFirst()
    }

    /// An amount for each day of a schedule, as the week's total: "meditate 10 min daily" is
    /// 70 minutes, "read 20 pages on weekdays" 100 pages, "drink 8 glasses of water a day"
    /// 56 glasses. `phrase` is a pattern for the amount (and "a day") in the title. Not
    /// with a count ("take 2 pills twice a day" is left to the count).
    static func dailyAmount(_ text: String) -> (value: Double, kind: GoalUnitKind, unit: String, phrase: String, perDay: Double, days: Int)? {
        guard let amount = unitAmount(text), weeklyCount(text) == nil, dailyCount(text) == nil,
              let at = text.range(of: amount.phrase) else { return nil }
        // "For 30 minutes" goes with its amount ("Read for 30 minutes daily" is "Read").
        var phrase = (amount.kind == .time ? #"(\bfor\s+)?"# : "") + NSRegularExpression.escapedPattern(for: amount.phrase)
        // The days around the amount: "Gym Mon, Wed, Fri 1 hour" too.
        var days = daysPerWeek(text.replacingCharacters(in: at, with: " "))
        // "10 min a day", "8 glasses of water a day", "8 hours a night": "a day" right after
        // the amount (and what it's of), not "run 5 km in a day".
        let gap = amount.phrase.hasSuffix(" of") ? #"([a-z'’-]+\s+)?"# : ""
        if text[at.upperBound...].range(of: #"^\s+"# + gap + #"(a|per)\s+(day|night)\b"#, options: .regularExpression) != nil {
            days = days ?? 7
            phrase += #"|\b(a|per)\s+(day|night)\b"#
        }
        guard let days else { return nil }
        return (min(amount.value * Double(days), GoalUnitKind.maxValue), amount.kind, amount.unit, phrase, amount.value, days)
    }

    /// An amount for each of a few sessions, as the week's total: "gym 3 times 45 min" is
    /// 135 minutes, 45 a session, over 3 days (like "gym Mon, Wed, Fri 45 min"). Also "3x a
    /// week for 45 minutes", "45 min twice a week", "3 sessions of 45 min", "three 45-minute
    /// workouts", "run 3 times 5 km". Two to seven sessions, one a day; not a count per day
    /// ("take 2 pills twice a day" is left to the count). `amountPhrase` and `countPhrase`
    /// are patterns for the amount and the count in the title.
    static func sessionAmount(_ text: String) -> (value: Double, kind: GoalUnitKind, unit: String, amountPhrase: String,
                                                  countPhrase: String, perSession: Double, count: Int)? {
        guard let amount = unitAmount(text), dailyCount(text) == nil else { return nil }
        let amountPhrase = (amount.kind == .time ? #"(\b(for|of)\s+)?"# : "") + NSRegularExpression.escapedPattern(for: amount.phrase)
        guard let at = text.range(of: amountPhrase, options: .regularExpression) else { return nil }
        // Counted without the amount, so "3 45-minute sessions" reads as 3 sessions.
        let rest = text.replacingCharacters(in: at, with: " ")
        let words = ["two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7]
        let count: Int
        if let match = rest.firstMatch(of: #/\b([2-7]|two|three|four|five|six|seven)\s*(?:x|times|sessions?|workouts?|classes)(?![a-z])/#) {
            guard let number = Int(match.1) ?? words[String(match.1)] else { return nil }
            count = number
        } else if rest.contains(#/\btwice\b/#) {
            count = 2
        } else {
            return nil
        }
        let often = #"(\s*(a|an|per|each|every|/)\s*(week|wk)\b|\s+weekly\b)?"#
        let counted = #"\b([2-7]|two|three|four|five|six|seven)\s*(x|times|sessions?|workouts?|classes)(?![a-z])"# + often + #"(\s+of\b)?|\btwice\b"# + often
        let value = min(amount.value * Double(count), GoalUnitKind.maxValue)
        return (value, amount.kind, amount.unit, amountPhrase, counted, amount.value, count)
    }

    /// An amount with its unit: "90 pages" (a goal of 90 pages), "10,000 steps", "2.5 km",
    /// "2 hours", "1 hour 30 minutes", "1h 30m", "45 min" or "45-minute" (a time goal, in whole
    /// minutes, as every time goal: "1.5 min" is 2). Not dates or times ("at 3 today", "in 2 days").
    static func unitAmount(_ text: String) -> (value: Double, kind: GoalUnitKind, unit: String, phrase: String)? {
        for match in text.matches(of: #/\b(\d+(?:[.,]\d+)?)\s*-?\s*(hours|hour|hrs|hr|h|minutes|minute|mins|min)\b/#) {
            // When, not how long: "call back in 2 hours", "leave in 10 min".
            let before = text[..<match.range.lowerBound]
            guard before.range(of: #"\b(in|at|by|before|after|until|till|from|within)\s*$"#, options: .regularExpression) == nil,
                  let number = Double(match.1.replacingOccurrences(of: ",", with: ".")), number > 0 else { continue }
            var minutes = match.2.hasPrefix("h") ? number * 60 : number
            var end = match.range.upperBound
            // The minutes after the hours are the same amount: "1 hour 30 minutes", "1h 30m"
            // (the app's own way of writing it), "1 hr and 15 min". Only the hours were read.
            if match.2.hasPrefix("h"),
               let more = text[end...].firstMatch(of: #/^\s*(?:and\s+)?(\d{1,2})\s*(?:minutes|minute|mins|min|m)\b/#),
               let extra = Double(more.1) {
                minutes += extra
                end = more.range.upperBound
            }
            minutes = minutes.rounded()
            guard minutes >= 1 else { continue }
            return (min(minutes, GoalUnitKind.maxValue), .time, "", String(text[match.range.lowerBound..<end]))
        }
        // Money: "$150", "$3,000", "$12.50" (the rules read no amount in them, 2026-11-22).
        if let match = text.firstMatch(of: #/\$\s?(\d{1,3}(?:,\d{3})+|\d{1,7}(?:\.\d{1,2})?)\b/#),
           let number = Double(match.1.replacingOccurrences(of: ",", with: "")), number > 0 {
            return (min(number, GoalUnitKind.maxValue), .custom, "dollars", String(match.0))
        }
        let skip = Set(["am", "pm", "times", "time", "today", "tomorrow", "tonight", "day", "days",
                        "week", "weeks", "month", "months", "year", "years", "oclock", "and", "or", "to"])
            // A day's name is never what's counted ("lot 7 tues" was a goal of 7 "tues", 2026-11-23).
            .union(["mon", "tue", "tues", "wed", "weds", "thu", "thur", "thurs", "fri", "sat", "sun",
                    "mondays", "tuesdays", "wednesdays", "thursdays", "fridays", "saturdays", "sundays"])
        // Units, short ones too (Jamal's "150 g" and "150g" weren't read, 2026-11-24).
        let units: Set<String> = ["km", "kg", "lb", "lbs", "mi", "k", "ml", "oz", "g", "mg", "l", "cl", "cal", "kcal"]
        if let match = text.firstMatch(of: #/(?:^|\s)(\d{1,3}(?:,\d{3})+|\d{1,6}(?:[.,]\d{1,2})?)(g|mg|kg|ml|cl|l|km|mi|lbs?|oz|k?cal)\b/#) {
            let digits = match.1.contains(#/,\d{3}/#) ? match.1.replacingOccurrences(of: ",", with: "")
                : match.1.replacingOccurrences(of: ",", with: ".")
            if let number = Double(digits), number > 0 {
                let unit = match.2 == "l" ? "L" : String(match.2)
                return (min(number, GoalUnitKind.maxValue), .custom, unit, String(match.0).trimmingCharacters(in: .whitespaces))
            }
        }
        // A number with thousands commas ("10,000") or a decimal ("2.5", "2,5"): both were
        // missed, as only plain digits were read.
        for match in text.matches(of: #/(?:^|\s)(?:(at|on|in|by|before|after|until|from)\s+)?(\d{1,3}(?:,\d{3})+|\d{1,6}(?:[.,]\d{1,2})?)\s+([a-z][a-z'’-]*)/#) {
            let digits = match.2.contains(#/,\d{3}/#) ? match.2.replacingOccurrences(of: ",", with: "")
                : match.2.replacingOccurrences(of: ",", with: ".")
            guard match.1 == nil, let number = Double(digits), number > 0 else { continue }
            // Not a size ("4 x 6 photos").
            let before = text[..<match.range.lowerBound].trimmingCharacters(in: .whitespaces)
            guard !before.hasSuffix("x"), !before.hasSuffix("×") else { continue }
            var unit = String(match.3)
            var end = match.range.upperBound
            guard !skip.contains(unit.replacingOccurrences(of: "'", with: "")), !notCounted.contains(unit),
                  unit.count > 1 || units.contains(unit) else { continue }
            // "2 new songs", "3 long runs": what's counted is the word after (Marcus's songs
            // were a checkbox, 2026-11-22).
            if describing.contains(unit), let next = text[end...].firstMatch(of: #/^\s+([a-z][a-z'’-]{2,})/#),
               !notCounted.contains(String(next.1)) {
                unit += " \(next.1)"
                end = next.range.upperBound
            } else if !units.contains(unit), !(unit.count > 2 && unit.hasSuffix("s")), number != 1,
                      let next = text[end...].firstMatch(of: #/^\s+([a-z][a-z'’-]{1,}s)\b/#),
                      !notCounted.contains(String(next.1)), !skip.contains(String(next.1)) {
                // A word naming what kind, then the plural counted: "3 coffee chats", "5
                // LinkedIn messages" (Lena's weren't read, 2026-11-24).
                unit += " \(next.1)"
                end = next.range.upperBound
            }
            // Something counted: a plural ("90 pages"), one of something ("1 chapter"), or a
            // unit ("5 km"); not a label ("Room 101 cleanup").
            guard unit.count > 2 && unit.hasSuffix("s") || number == 1 || units.contains(unit) else { continue }
            // "8 glasses of water": the title keeps "water" ("Drink water").
            let after = text[end...]
            let phrase = after.hasPrefix(" of ") ? "\(match.2) \(unit) of" : "\(match.2) \(unit)"
            return (min(number, GoalUnitKind.maxValue), .custom, unit == "l" ? "L" : unit, phrase)
        }
        // What's counted first, then the number and how often: "Push-ups 50 a day", "Billable
        // hours 25 this week", "No-spend days: 3 this week" (testers, 2026-11-22). Not without
        // how often: "pushups 100" is left to the model.
        if let match = text.firstMatch(of: #/\b([a-z][a-z'’-]*[a-z]s)\s*[:,]?\s+(\d{1,3}(?:,\d{3})+|\d{1,6}(?:[.,]\d{1,2})?)(?=\s+(?:(?:a|an|per|each|every|this)\s+(?:day|night|week|wk)\b|daily\b|nightly\b|weekly\b))/#) {
            let unit = String(match.1)
            let digits = match.2.contains(#/,\d{3}/#) ? match.2.replacingOccurrences(of: ",", with: "")
                : match.2.replacingOccurrences(of: ",", with: ".")
            if !notCounted.contains(unit), unit != "times", let number = Double(digits), number > 0 {
                if ["hours", "hrs"].contains(unit) {
                    return (min((number * 60).rounded(), GoalUnitKind.maxValue), .time, "", String(match.2))
                }
                if ["minutes", "mins"].contains(unit) {
                    return (min(number.rounded(), GoalUnitKind.maxValue), .time, "", String(match.2))
                }
                return (min(number, GoalUnitKind.maxValue), .custom, unit, String(match.2))
            }
        }
        return nil
    }

    /// Words ending in s that are never what's counted ("3 this week" isn't 3 "this").
    private static let notCounted: Set<String> = ["this", "his", "hers", "its", "was", "has", "is", "as", "us", "yes",
                                                  "plus", "less", "minus", "unless", "thus", "always", "across",
                                                  "perhaps", "besides", "towards", "afterwards", "sometimes", "does"]

    /// Words that describe what's counted, between the number and it ("2 new songs").
    private static let describing: Set<String> = ["new", "more", "extra", "long", "short", "big", "small", "easy",
                                                  "hard", "full", "fresh", "different", "old", "good", "quick", "slow"]

    /// A goal that's a price or a length of time, not an amount to reach (the phrasing test,
    /// 2026-12-06): a unit of weeks, months or years ("ps plus 12 mo runs out", "push dog food
    /// back 2 wks"), or dollars beside a deal's words ("nyt $1/wk deal ends jan 5", "patreon -
    /// drop to the $3 tier"). "Save $150 for the trip" is still a goal.
    private static func isPriceOrTimeSpan(_ task: ParsedTask, _ lower: String) -> Bool {
        let unit = task.goalUnit.lowercased().trimmingCharacters(in: .whitespaces)
        // Its first word: "12 mo runs out" was a unit of "mo runs".
        if timeSpanUnits.contains(unit.split(separator: " ").first.map(String.init) ?? "") { return true }
        guard unit == "dollars" || lower.contains("$") else { return false }
        // Money to put by is a goal whatever it's for ("Save $500 for the deal on a couch").
        if lower.range(of: #"\b(save|saving|raise|earn|set\s+aside|put\s+(aside|away))\b"#, options: .regularExpression) != nil { return false }
        return lower.range(of: #"\b(deals?|tiers?|plans?|promo|price|prices|renews?|renewal|charges?|charged|fees?|rate|discount|subscriptions?|memberships?|trials?)\b"#,
                           options: .regularExpression) != nil
    }

    /// The mode of a price or a length of time that isn't a goal: One-Time, as the price's own
    /// "/wk" or "a year" isn't how often ("nyt $1/wk deal" was Repeating), unless the rest of
    /// the words say how often ("pay $20 weekly fee to the gym" stays weekly).
    private static func modeWithoutPrice(_ task: ParsedTask, _ lower: String) -> TaskMode {
        let rest = lower.replacing(#/\$?\d[\d,.]*\s*(\/|per|an?|each)?\s*(wks?|weeks?|mos?|months?|yrs?|years?)\b/#, with: " ")
        return hasScheduleCue(rest) ? task.mode : .oneTime
    }

    private static let timeSpanUnits: Set<String> = [
        "wk", "wks", "week", "weeks", "mo", "mos", "month", "months", "yr", "yrs", "year", "years",
    ]

    /// `task` as a plain task named `title`: everything of a goal cleared, the rest kept.
    private static func notAGoal(_ task: ParsedTask, title: String) -> ParsedTask {
        var task = task
        task.type = .checkbox
        task.title = title
        task.goalTarget = nil
        task.goalKind = .quantity
        task.goalUnit = ""
        task.goalStep = nil
        task.goalDays = nil
        task.goalPeriod = nil
        task.goalWeekdays = nil
        task.goalLimit = nil
        return task
    }

    /// Takes out what a model made up: a goal amount when the words hold no number at all,
    /// in digits or words, and no frequency ("Rhythm" isn't a 10-minute goal; it's a plain
    /// task), a mode when nothing in the words gives one (gibberish came back repeating),
    /// and list items that aren't in the words besides the title ("Bugs" came back as a
    /// list with the item "Bugs"). A list stays a list even with no items left ("Groceries"
    /// is a list to fill in).
    static func dropInvented(_ parsed: ParsedTask, from text: String) -> ParsedTask {
        var task = parsed
        let lower = text.lowercased()
        // A name with none of the words typed is made up: the words go to the model as
        // "Note: …", and it named "Don list" "Note" (the user, 2026-12-12). The name is the
        // words as typed, for `refine` to take a schedule it reads out of.
        if !sharesAWord(task.title, with: text) {
            let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
            task.title = words.prefix(1).uppercased() + words.dropFirst()
        } else {
            task.title = onlyTypedWords(task.title, from: text)
        }
        // A time of day is never an amount: the model made "return U-Haul by Sunday 6pm" a goal
        // of 6, kept as a goal by its deadline (the 1.3 logic test).
        let amounts = withoutTimesOfDay(lower)
        if task.type == .goal, !hasAmount(amounts), goalCount(amounts) == nil {
            // Its number was a time of day, or the model took what it counted out of the name:
            // the name is the words as typed, as `goalByWhen` gave it before times were left out
            // here ("Team dinner 6pm Thursday" came back a goal of 6 "dinner" named "Team").
            let unit = loose(task.goalUnit.lowercased()).trimmingCharacters(in: .whitespaces)
            if hasAmount(lower) || goalCount(lower) != nil
                || (!unit.isEmpty && loose(lower).contains(unit) && !loose(task.title.lowercased()).contains(unit)) {
                task.title = text.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            task.goalTarget = nil
            task.goalStep = nil
            task.goalDays = nil
            task.type = .checkbox
        }
        // A bill is paid, not counted up to: a task with its date (`TypedDate.isBill`), never
        // a goal. The model made "Pay rent 310 copeland" a goal of 310, the street's number (the
        // user, on the phone, 2026-11-28). The name keeps every word.
        if task.type == .goal, TypedDate.isBill(lower) {
            task = notAGoal(task, title: text.trimmingCharacters(in: .whitespacesAndNewlines))
        } else if task.type == .goal, isPriceOrTimeSpan(task, lower) {
            task = notAGoal(task, title: text.trimmingCharacters(in: .whitespacesAndNewlines))
            task.mode = modeWithoutPrice(task, lower)
        }
        // "Exam 3", "chapter 4", "week 2": a number that names the thing, not an amount to
        // reach (the model made "Exam 3" a goal of 3 named "Exam", and "exam 1" and "exam 2"
        // two "Exam"s; 2026-11-14). Only when the rules find no amount in the words ("3x",
        // "20 pages", "10 min daily" still make goals); the name keeps the number.
        if task.type == .goal, hasLabelNumber(lower), case let rest = withoutLabelNumbers(lower),
           !hasAmount(rest), goalCount(rest) == nil {
            task.goalTarget = nil
            task.goalStep = nil
            task.goalDays = nil
            task.type = .checkbox
            task.title = text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        // Days aren't a list: "Podcast episode mon, wed, fri" came back from the model on the
        // user's phone as a list of "wed" and "fri" (2026-11-24). As typed, for `refine` to read
        // the days. A time among them is the task's time, read apart ("gym mon wed fri 6am" as a
        // list of "wed", "fri" and "6am" lost Monday: the 1.3 logic test of 2026-12-10).
        let isDay = { (item: String) in
            item.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
                .range(of: "^" + weekday + "$", options: [.regularExpression, .caseInsensitive]) != nil
        }
        let isTime = { (item: String) in
            let word = item.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            return word == "at" || word == "@" || word.range(of: "^(?:" + timeOfDay + ")$", options: [.regularExpression, .caseInsensitive]) != nil
        }
        // A day and a time in one item are both ("tue", "thu 6am" for "intervals tue thu 6am"
        // stayed a list: Priya, the logic test of 2026-12-12).
        let isDayAndTime = { (item: String) in
            let parts = item.split(whereSeparator: \.isWhitespace).map(String.init)
            return parts.count >= 2 && parts.contains(where: isDay) && parts.allSatisfy { isDay($0) || isTime($0) }
        }
        if task.type == .list, task.items.contains(where: { isDay($0) || isDayAndTime($0) }),
           task.items.allSatisfy({ isDay($0) || isTime($0) || isDayAndTime($0) }) {
            task.type = .checkbox
            task.items = []
            task.title = text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        // Two times of day or more stay in the name (`timeOfDayFound` takes none): a model's list
        // of them, or a name without one of them, is the words as typed, for `refine` to read the
        // rest ("Pills 8 AM and 8 PM every day": the switcher study of 2026-12-12).
        let times = timesOfDay(in: text)
        if times.count >= 2 {
            if task.type == .list, !task.items.isEmpty, task.items.allSatisfy(isTime) {
                task.type = .checkbox
                task.items = []
            }
            if times.contains(where: { task.title.range(of: $0, options: .caseInsensitive) == nil }) {
                task.title = text.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        // `refine` runs after, so a schedule it reads still wins.
        if task.mode != .oneTime, !hasScheduleCue(lower) {
            task.mode = .oneTime
        }
        // A model's list from words in parts ("Go to the zoo and harass penguins"), named by
        // the first part: each item is the whole part it's from, as written (it gave
        // "harass"), and the name is the first part as written (it gave "Go to zoo"). The
        // user, 2026-11-15: things to do at the zoo, like "buy a panda shirt", are its list.
        let parts = clauses(text)
        var namedByFirstPart = false
        if task.type == .list, !text.contains(":"), parts.count >= 2 {
            let first = parts[0]
            let titleWords = Set(loose(task.title.lowercased()).split(separator: " ").map(String.init))
            let firstWords = Set(loose(first.lowercased()).split(separator: " ").map(String.init))
            // Not when the first part is the name and the first item ("payroll 1st and 15th" as
            // "Payroll" of "1st" and "15th": named "Payroll 1st", "1st" went as in the name and
            // "and" with it: Marco, the logic test of 2026-12-12).
            let firstItem = firstWords.subtracting(titleWords)
            let namesAnItem = !firstItem.isEmpty && task.items.contains {
                Set(loose($0.lowercased()).split(separator: " ").map(String.init)) == firstItem
            }
            if !titleWords.isEmpty, titleWords.isSubset(of: firstWords), !namesAnItem {
                namedByFirstPart = true
                task.title = first.prefix(1).uppercased() + first.dropFirst()
                var seen = Set<String>()
                task.items = task.items.compactMap { item in
                    let wanted = loose(item.lowercased()).trimmingCharacters(in: .whitespaces)
                    guard !wanted.isEmpty else { return nil }
                    let whole = parts.dropFirst().first { loose($0.lowercased()).contains(wanted) } ?? item
                    return seen.insert(whole.lowercased()).inserted ? whole : nil
                }
            }
        }
        // The words the items can come from: all but the title.
        var words = loose(lower)
        let title = loose(task.title.lowercased()).trimmingCharacters(in: .whitespaces)
        if !title.isEmpty, let at = words.range(of: title) { words.replaceSubrange(at, with: " ") }
        // Items besides its own name: a list named "Bugs" holding "Bugs" stays a list, empty.
        let hadItems = task.type == .list
            && task.items.contains { loose($0.lowercased()).trimmingCharacters(in: .whitespaces) != title }
        task.items = task.items.filter { item in
            let wanted = loose(item.lowercased()).trimmingCharacters(in: .whitespaces)
            guard wanted != title else { return false }
            // "eggs" for "egg" and the other way round.
            let singular = wanted.replacingOccurrences(of: #"(es|s)$"#, with: "", options: .regularExpression)
            return !wanted.isEmpty && (words.contains(wanted) || (singular.count > 2 && words.contains(singular)))
        }
        // One item, with no colon and no list word, is the task's own words split up: the
        // model made "Go to the zoo and harass penguins" "Go to zoo", a list of "harass"
        // (2026-11-15). A checkbox, named as typed. (Not `soundsLikeAList`: its plural,
        // meant for names like "Bugs", took "penguins" ending the words for a list's name.)
        if task.type == .list, task.items.count == 1, !namedByFirstPart, !text.contains(":"), !mentionsAList(lower) {
            let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
            task.type = .checkbox
            task.items = []
            task.title = words.prefix(1).uppercased() + words.dropFirst()
        }
        // A list with nothing named in it stays one only when it sounds like a collection
        // ("Bugs", "Groceries", "Packing list", "v1.2", "Trip: …"); the model made "Test's
        // birthday" an empty list.
        if task.type == .list, task.items.isEmpty, !text.contains(":"), !soundsLikeAList(lower) {
            task.type = .checkbox
        }
        // Every item the model named dropped (none was in the words): its list was made up, and
        // a plural name ("client invoices", once "1st and 3rd monday" was read out as its dates)
        // kept an empty list (Amara, the logic test of 2026-12-13). Only a list word keeps one.
        if task.type == .list, hadItems, task.items.isEmpty, !text.contains(":"), !mentionsAList(lower) {
            task.type = .checkbox
        }
        return task
    }

    /// The words in parts, at commas, "and", "&", "then" or "also": "Go to the zoo and harass
    /// penguins" is "Go to the zoo", "harass penguins".
    static func clauses(_ text: String) -> [String] {
        // "Go to the zoo to harass penguins": a trip, then what to do there, at the "to"
        // after the place (the user, 2026-11-15). Only after go, head, stop by and the like:
        // "Remember to call Mom" is one thing.
        var text = text
        let trip = #"^\s*(?:go|head|run|drive|walk|swing|stop|pop|get)\s+(?:over\s+)?(?:to|by)\s+\S.*?(\s+to\s+)\S"#
        if let regex = try? NSRegularExpression(pattern: trip, options: .caseInsensitive),
           let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let purpose = Range(match.range(at: 1), in: text) {
            text.replaceSubrange(purpose, with: "\u{1F}")
        }
        return text.replacingOccurrences(of: #"\s*,\s*(?:(?:and|then)\s+)?|\s+(?:and|&|then|also)\s+"#, with: "\u{1F}",
                                         options: [.regularExpression, .caseInsensitive])
            .split(separator: "\u{1F}")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// Whether two texts have a word in common, capitals and accents aside.
    /// The name without words that weren't typed: the model copied its own example, "Dinner
    /// on Friday" became "Dinner with Sam" (the user, on the phone, 2026-12-13). A word counts
    /// as typed by its letters and digits, capitals and accents aside; a name with none left
    /// is the words as typed.
    static func onlyTypedWords(_ name: String, from text: String) -> String {
        let key = { (word: Substring) in loose(String(word).lowercased()).filter { $0.isLetter || $0.isNumber } }
        let typed = Set(text.split(whereSeparator: \.isWhitespace).map(key))
        let kept = name.split(whereSeparator: \.isWhitespace).filter { word in
            let k = key(word)
            return k.isEmpty || typed.contains(k)
        }
        guard kept.contains(where: { !key($0).isEmpty }) else {
            let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return words.prefix(1).uppercased() + words.dropFirst()
        }
        guard kept.count < name.split(whereSeparator: \.isWhitespace).count else { return name }
        // Its first letter a capital, as the model's name had.
        let joined = kept.joined(separator: " ")
        return joined.prefix(1).uppercased() + joined.dropFirst()
    }

    private static func sharesAWord(_ one: String, with other: String) -> Bool {
        let words = { (text: String) in
            Set(loose(text.lowercased()).split { !$0.isLetter && !$0.isNumber }.map(String.init))
        }
        return !words(one).isDisjoint(with: words(other))
    }

    /// Words naming a list: "list" or "checklist" after a word of their own, ending them or
    /// before "for …" ("Don list", "Packing checklist", "Packing list for Maine"; not "Make a
    /// list of gifts", "Update the list", "Blacklist" or "list" alone). Return reads them
    /// (`readsOnReturn`; the user, 2026-12-12) and the rules make them a list (`refine`; JB,
    /// 2026-12-15: "'List' still not qualifying as a list").
    static func namesAList(_ text: String) -> Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).range(
            of: #"(?<![\w'’-])(?!(?:a|an|the|my|our|your|his|her|their|this|that|its|one|another)\s)[\w'’-]+\s+(?:check)?list(?:\s+for\s+\S.*)?[.!]?$"#,
            options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// A list with no items for words holding a date is a checkbox, unless a list word or a
    /// colon says list ("Packing list friday" stays one): the date's words leave the name
    /// before the model reads it, so the name's plural alone made one (`soundsLikeAList`).
    static func noEmptyListForADate(_ task: ParsedTask, typed: String) -> ParsedTask {
        guard task.type == .list, task.items.isEmpty, !typed.contains(":"), !mentionsAList(typed.lowercased()) else { return task }
        var task = task
        task.type = .checkbox
        return task
    }

    /// A list word: "list", "groceries", "packing", "supplies"…
    private static func mentionsAList(_ text: String) -> Bool {
        text.contains(#/\b(list|lists|groceries|grocery|shopping|packing|pack|to-?dos?|items|supplies|ingredients|checklist)\b/#)
    }

    /// A list's name: list words ("list", "groceries", "packing"), a plural ("Bugs",
    /// "Errands"), or a version ("v1.2", a release's list).
    private static func soundsLikeAList(_ text: String) -> Bool {
        if mentionsAList(text) { return true }
        let last = text.split(whereSeparator: \.isWhitespace).last.map(String.init)?
            .trimmingCharacters(in: CharacterSet.punctuationCharacters.subtracting(CharacterSet(charactersIn: "."))) ?? ""
        if last.range(of: #"^v?\d+(\.\d+)+$"#, options: .regularExpression) != nil { return true }
        let word = last.trimmingCharacters(in: .punctuationCharacters)
        return word.count > 3 && word.hasSuffix("s") && !word.hasSuffix("ss") && !word.hasSuffix("'s")
            && !word.hasSuffix("’s") && !word.hasSuffix("us") && !word.hasSuffix("is")
    }

    /// Numbers naming things: right after a word like exam, chapter or week ("Exam 3",
    /// "ch. 4", "Room 204", "episode #2"). Such a number isn't an amount to reach.
    /// Not after "a", "per" or "each" ("3x a week 45 min": "week" is the schedule), and
    /// not before a unit ("week 45 min", "day 3x").
    private static let labelNumber = #"(?<!(?:\ba|\ban|per|each|every|this|next|last|/)\s)\b(exam|test|quiz|midterm|final|chapter|ch|unit|week|wk|part|pt|lesson|module|lab|assignment|homework|hw|problem|round|level|room|rm|episode|ep|season|step|phase|day|session|class|section|sec|volume|vol|book|draft|version|grade|period|block|game|match|apartment|apt|suite|floor|gate|bus|route|flight|ticket|order|invoice|item|no|number)\.?\s*#?\s*\d+\b(?!\s*(?:x\b|times\b|min|mins\b|minutes?\b|hours?\b|hrs?\b|h\b|secs?\b|seconds?\b|%|pages?\b|miles?\b|mi\b|km\b|k\b|reps?\b|sets?\b|laps?\b|glass|cups?\b))"#

    static func hasLabelNumber(_ text: String) -> Bool {
        text.range(of: labelNumber, options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// The words without numbers that name things, for finding amounts ("chapter 4 notes"
    /// has none; "day 3 run 5 miles" has 5 miles).
    static func withoutLabelNumbers(_ text: String) -> String {
        text.replacingOccurrences(of: labelNumber, with: " ", options: [.regularExpression, .caseInsensitive])
    }

    /// A time of day: "10am", "3:30pm", "7 AM", "7 a.m.", "at 4", "at 7:30", "@ 6", "7p", a
    /// 24-hour clock's "friday 21:00" (13–23, or a leading zero, right after a day: the
    /// 2026-12-16 review, "Call mom friday 21:00"; not "10:30" alone, a morning or a night, nor
    /// a time, a verse or a score, "Luke 15:11", "score 14:12", "Plank 01:30") or "07:15"
    /// (06–09 with its zero, ending the words: "Train 07:15"), and
    /// a range with am or pm at either end: "7p-7a", "9-5pm", "7:30a-3:30p" (Tom's shifts, the
    /// 2026-12-01 study: "Shift Wed 7p-7a" got no day). Not "at 24 hour…" or "at 5 km": a unit
    /// after it is an amount's; not "3-5" alone, which may be pages or chapters.
    private static let timeOfDay = #"(?:\b\d{1,2}(?::\d{2})?\s*(?:am|pm|a\.m\.|p\.m\.|a|p)\s*[-–—]\s*\d{1,2}(?::\d{2})?\s*(?:am|pm|a\.m\.|p\.m\.|a|p)?|\b\d{1,2}(?::\d{2})?\s*[-–—]\s*\d{1,2}(?::\d{2})?\s*(?:am|pm|a\.m\.|p\.m\.|a|p)|(?:\bat|@)\s*\d{1,2}(?::\d{2})?(?:\s*(?:am|pm|a\.m\.|p\.m\.))?|\b\d{1,2}(?::\d{2})?\s*(?:am|pm|a\.m\.|p\.m\.)|\b\d{1,2}(?::\d{2})?[ap]|(?<=(?:mon|tue|tues|wed|thu|thur|thurs|fri|sat|sun|day|tomorrow|tonight|tmrw|tmr)\s)(?:0\d|1[3-9]|2[0-3]):[0-5]\d(?![:\-–—]?\d)|\b0[6-9]:[0-5]\d(?=\s*$))(?![a-z0-9])(?!\s*(?:x\b|times\b|min|mins\b|minutes?\b|hours?\b|hrs?\b|h\b|secs?\b|seconds?\b|%|pages?\b|miles?\b|mi\b|km\b|k\b|reps?\b|sets?\b|laps?\b|glass|cups?\b))"#

    /// Where words that end the text may still have a time after them ("Call mom Sunday",
    /// "Dentist Thursday 3 PM", "Stretch daily at 6:30am"): only the words go from the name,
    /// the time stays, as there's no time field (Marcus, Sam and Jordan, the release study,
    /// 2026-11-26: "Staff meeting Friday 3:30pm" kept its day).
    private static let endOrTime = #"(?=(?:\s+"# + timeOfDay + #")?\s*$)"#

    /// The time of day in the words, in minutes after midnight, with its words: "at 3:40 PM",
    /// "9am", "7p-7a" (its start). An hour with no am or pm is the morning's from 7 to 11, else
    /// the afternoon's ("at 4" is 4 PM). Two times or more are none: a task has one time, and
    /// the name keeps them as typed ("Pills 8 AM and 8 PM every day" was "Pills and 8 PM" at 8
    /// AM: Linda, the switcher study of 2026-12-12; two times on one task is on the roadmap).
    static func timeOfDayFound(_ text: String) -> (minutes: Int, phrase: String)? {
        let times = timesOfDay(in: text)
        guard times.count == 1, let phrase = times.first else { return nil }
        guard let clock = phrase.firstMatch(of: #/(\d{1,2})(?::(\d{2}))?\s*(a\.m\.|p\.m\.|am|pm|a|p)?/#.ignoresCase()),
              var hour = Int(clock.1) else { return nil }
        let minute = clock.2.flatMap { Int($0) } ?? 0
        guard hour <= 23, minute < 60 else { return nil }
        if let meridiem = clock.3?.lowercased() {
            let pm = meridiem.hasPrefix("p")
            hour = hour == 12 ? (pm ? 12 : 0) : (pm && hour < 12 ? hour + 12 : hour)
        } else if (1...6).contains(hour), !clock.1.hasPrefix("0") {
            // "at 5" is 5 PM; "05:30" written with its zero is a 24-hour clock's 5:30 AM.
            hour += 12
        }
        return (hour * 60 + minute, phrase)
    }

    /// The name without a time's words, and an "at" or "@" just before them.
    static func title(_ title: String, withoutTime phrase: String) -> String {
        let escaped = NSRegularExpression.escapedPattern(for: phrase)
        return title.replacingOccurrences(of: #"(?i)\s*(?:\b(?:at|@)\s*)?"# + escaped, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: ",-–")))
    }

    /// Each time of day in the words, as typed ("8 AM", "8 PM"; a range, "7p-7a", is one).
    static func timesOfDay(in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: timeOfDay, options: [.caseInsensitive]) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap {
            Range($0.range, in: text).map { String(text[$0]) }
        }
    }

    /// Whether the words hold a time of day ("9am", "at 10:30", "7p-7a").
    static func holdsTimeOfDay(_ text: String) -> Bool {
        text.range(of: timeOfDay, options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// Words that say how often or over what period: "a day", "per week", "each", "every",
    /// "this week", "daily", "weekly", "3x", "twice". An amount with them is a goal.
    static func saysHowOften(_ text: String) -> Bool {
        text.range(of: #"\b(?:a|an|per|each|every|this)\s+(?:day|night|morning|evening|week|wk|month|weekday|weekend)\b|\b(?:daily|nightly|weekly|monthly|twice|thrice)\b|\b\d+\s*x\b|\b\d+\s+times\b|\bevery\b"#,
                   options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// A deadline's word before a day or a date: "by Saturday", "due Friday", "until the 20th",
    /// "before Dec 5", "by tmrw".
    static func saysDeadline(_ text: String) -> Bool {
        let when = #"(?:the\s+|this\s+|next\s+)?(?:\d|sun|mon|tue|wed|thu|fri|sat|today|tonight|tomorrow|tmrw|tmr|jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec|end\b)"#
        return text.range(of: #"\b(?:by|due|until|till|til|before)\s+"# + when, options: [.regularExpression, .caseInsensitive]) != nil
            || text.range(of: #"\bdeadline\b"#, options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// A goal's amount, by when the words set it (the user, 2026-12-01: "Diaz 40 cupcakes
    /// Saturday 9am" is an order to deliver, not a goal of 40 with a step of 6). How often keeps
    /// a goal that repeats ("a day", "every Monday", "3x per week"). Otherwise:
    /// - no day, date or time: with a verb first and an amount of effort, a goal that carries
    ///   over until it's met ("Read 90 pages", "Practice piano 2 hours", `ActionWords`; "Buy 3
    ///   lemons" is a name: bought in one go); with neither, and no
    ///   "until done", a plain task, the amount staying in its name ("Chen 2 pies"; JB,
    ///   2026-12-14: "there are no verbs in 'Chen 2 pies'");
    /// - a deadline ("by Saturday", "due Friday"): a one-time goal until then ("Read 90 pages
    ///   by Saturday"); a date in a later week carries it over until then (`dateMode`), so it
    ///   doesn't wait in that week;
    /// - any other day, date or time: a one-time checkbox, the amount and the time staying in
    ///   its name ("Read 90 pages Saturday", "Diaz 40 cupcakes 9am"). A date read apart from the
    ///   words ("next Thursday", "Feb 20") keeps its own mode: "next Thursday" carries over until
    ///   then, staying in this week (the user, 2026-11-23).
    /// `words`: what the name is made from (the words without a date found apart from them).
    /// `setsWhen`: the words hold a day, a date or a time; `datedApart`: a date was read apart
    /// from them. A type or mode picked wins (the caller).
    static func goalByWhen(_ parsed: ParsedTask, text: String, words: String, setsWhen: Bool, datedApart: Bool) -> ParsedTask {
        guard parsed.type == .goal, parsed.mode != .repeating, !saysHowOften(text) else { return parsed }
        var task = parsed
        if setsWhen, saysDeadline(text) {
            task.mode = .oneTime
            return task
        }
        if !setsWhen {
            // A verb first and an amount of effort: something to do that much of ("Read 90
            // pages"), not things done in one go ("Buy 3 lemons").
            if ActionWords.isAmountToDo(words, kind: task.goalKind, unit: task.goalUnit) {
                return task
            }
            // "Until done", "until it's done": counting until it's met is its time frame.
            if text.range(of: #"\b(?:until|till|til)\s+(?:it'?s\s+|it\s+is\s+)?(?:done|finished|complete|met)\b"#,
                          options: [.regularExpression, .caseInsensitive]) != nil { return task }
        } else if !datedApart {
            task.mode = .oneTime
        }
        task.type = .checkbox
        task.goalTarget = nil
        task.goalStep = nil
        task.goalDays = nil
        task.goalPeriod = nil
        task.goalWeekdays = nil
        task.goalLimit = nil
        task.goalUnit = ""
        task.title = cleanTitle(words, fallback: words)
        return task
    }

    /// The words without times of day, for finding amounts: "Meditate every day at 7 AM" was
    /// 7 a week, the 7 a count (Dev, the release study, 2026-11-26).
    static func withoutTimesOfDay(_ text: String) -> String {
        text.replacingOccurrences(of: timeOfDay, with: " ", options: [.regularExpression, .caseInsensitive])
    }

    /// Whether the words say a mode besides a date's repeat: with a date that repeats, "monthly"
    /// and "every month" are the date's, not a mode's (`TypedDate.repeats`). "Car payment on the
    /// 20th monthly" was One-Time and "every month" Carry Over (Rosa, the conflicts study,
    /// 2026-11-25).
    static func saysMode(_ text: String, dateRepeats: Bool) -> Bool {
        saysMode(dateRepeats ? (TypedDate.withoutRepeatWords(text) ?? "") : text)
    }

    /// Whether the words say which mode ("weekly", "until done", "today", "on Friday", "again"):
    /// with none, a new task takes the add row's default, Carry Over (1.2 step 5).
    static func saysMode(_ text: String) -> Bool {
        let lower = text.lowercased()
        // ("This week" is this week's: One-Time, as the words leave it.)
        return hasScheduleCue(lower) || scheduleMode(withoutAmount(lower)) != nil || weekdayNamed(lower) != nil
            || lower.contains(#/\bthis\s+(week|weekend)\b/#)
    }

    /// Something in the words that gives a mode: a phrase the rules read ("weekly", "Mon,
    /// Wed, Fri", "tomorrow", "sometime"), or a word like "again" or "habit" that the
    /// model can go by.
    private static func hasScheduleCue(_ text: String) -> Bool {
        scheduleMode(text) != nil || dailyAmount(text) != nil
            // ("Monthly" with no date keeps a model's weekly Repeating: shown every week beats
            // gone after this one. With a date, Set Date gives it Every Month, 1.2 step 4.)
            || text.contains(#/\b(again|regularly|routines?|habits?|ongoing|keep|keeps|keeping|monthly)\b/#)
            || text.contains(#/\bevery\s+([2-6]|two|three|four|five|six|other)\s+days\b/#)
    }

    /// Digits, or an amount in words: "fifteen minutes", "a dozen", "half an hour", "a mile".
    /// Not an ordinal, "1st" or "15th": that's a day of the month (the model made "pay rent
    /// 1st of every month" a goal of 1, the user, 2026-11-15).
    private static func hasAmount(_ text: String) -> Bool {
        let text = text.replacing(#/\b\d{1,2}(st|nd|rd|th)\b/#, with: "")
        if text.contains(where: \.isNumber) { return true }
        let numberWords = #/\b(once|twice|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|seventeen|eighteen|nineteen|twenty|thirty|forty|fifty|sixty|seventy|eighty|ninety|hundred|thousand|dozen|couple|few|several|half|quarter)\b/#
        let oneUnit = #/\b(a|an)\s+(minute|hour|mile|kilometer|km|page|chapter|lap|set|rep|glass|cup|day)\b/#
        return text.contains(numberWords) || text.contains(oneUnit)
    }

    /// Lowercased text with accents and curly quotes folded, for loose matching.
    static func loose(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "‘", with: "'")
    }

    // MARK: Patterns

    private static let days = "day|morning|night|evening|weekday|weekend|monday|tuesday|wednesday|thursday|friday|saturday|sunday|mon|tue|tues|wed|thu|thur|thurs|fri|sat|sun"
    /// `days` without plain "day", for "on …s": "on Mondays", "on weekends", not "on days off".
    private static let namedDays = "morning|night|evening|weekday|weekend|monday|tuesday|wednesday|thursday|friday|saturday|sunday|mon|tue|tues|wed|thu|thur|thurs|fri|sat|sun"
    private static let counts = #"(\d{1,3}\s*(x|times)|twice|once|(one|two|three|four|five|six|seven|eight|nine|ten)\s+times)"#
    private static let frequency = #"\s*(a|an|per|each|every|/)\s*(week|wk|day)\b"#

    /// A weekday's name, full or short, one or many ("Monday", "Mondays", "Mon"); not a
    /// possessive ("Monday's meeting").
    private static let weekday = #"(?:(?:monday|tuesday|wednesday|thursday|friday|saturday|sunday)s?|mon|tue|tues|wed|thu|thur|thurs|fri|sat|sun)(?![a-z'’])"#
    /// One weekday, in full ("on Friday"; not "on Fridays" or "on Fri").
    private static let oneWeekday = #"(?:monday|tuesday|wednesday|thursday|friday|saturday|sunday)(?![a-z'’])"#
    /// Two or more weekdays: "Mondays and Thursdays", "Mon, Wed, Fri", "Tue/Thu".
    /// Spaces alone too ("Gym Mon Wed Fri" wasn't read, 2026-11-14).
    private static let weekdayList = weekday + #"(?:(?:\s*,\s*(?:(?:and|&)\s+)?|\s+and\s+|\s*&\s*|\s*/\s*|\s+)"# + weekday + ")+"
    /// A list of days after "on", "every" or "each", or ending the words, maybe with a time
    /// after it, as a single day may (`endOrTime`; "gym mon wed fri 6am" was One-Time on Friday
    /// alone, "Gym mon", the 1.3 logic test of 2026-12-10).
    private static let weekdayListPatterns = [
        #"\b(?:on|every|each)\s+"# + weekdayList,
        #"\b"# + weekdayList + endOrTime,
    ]
    /// Words that make an amount the most: "no more than 4 hours", "under 2,300", "max 2300".
    static let limitWords = #"\b(?:no\s+more\s+than|not\s+more\s+than|at\s+most|max(?:imum)?|under|less\s+than|fewer\s+than|below|up\s+to)\b"#

    /// The days the words name, the calendar's weekdays: a list ("Mon, Wed, Fri", "Mondays
    /// and Thursdays"), weekdays (Mon–Fri) or weekends. Nil for none, or one day.
    static func namedWeekdays(_ text: String) -> [Int]? {
        let numbers = ["sun": 1, "mon": 2, "tue": 3, "wed": 4, "thu": 5, "fri": 6, "sat": 7]
        if let list = weekdayListPatterns.lazy.compactMap({ text.range(of: $0, options: [.regularExpression, .caseInsensitive]) })
            .first.map({ String(text[$0]).lowercased() }),
           let names = try? NSRegularExpression(pattern: #"\b"# + weekday) {
            let days = Set(names.matches(in: list, range: NSRange(list.startIndex..., in: list))
                .compactMap { Range($0.range, in: list).flatMap { numbers[String(list[$0].prefix(3))] } })
            if days.count >= 2 { return days.sorted() }
        }
        if matchesAny(text, [weekdayWords]) { return [2, 3, 4, 5, 6] }
        if matchesAny(text, [weekends]) { return [1, 7] }
        return nil
    }

    /// "3 days a week", "5 days per week", "3 days/week".
    private static let daysAWeek = #"\b([1-7]|one|two|three|four|five|six|seven)\s+days?(?:\s+(?:a|per|each|every)\s+|\s*/\s*)(?:week|wk)\b"#
    /// "On weekends", "every weekend", or "weekends" ending the words or before a time ("hike
    /// weekends at 9am", JB's weeknights, 2026-12-16).
    private static let weekends = #"\b(?:on\s+weekends\b|(?:every|each)\s+weekend\b|weekends"# + endOrTime + ")"
    /// Monday to Friday: "weekdays", "every weekday", "weeknights", "on weeknights", "every week
    /// night", "week days", "weeknightly" (JB, 2026-12-16: "study for cfp every week night at
    /// 9pm" was a Repeating checkbox, where "every day at 9pm" is a days task). A weeknight alone
    /// isn't one ("Weeknight dinner ideas").
    private static let weekdayWords = #"\b(?:(?:every|each)\s+week[\s-]?(?:day|night)s?|(?:on\s+)?week[\s-]?(?:days|nights)|weeknightly)\b"#
    /// "Morning and night", "every morning and evening": twice a day (Walt's pills were a
    /// one-time checkbox, 2026-11-22).
    private static let twiceDaily = #"\b(?:(?:every|each)\s+)?morning\s+and\s+(?:night|evening|bedtime)\b"#
    /// "Every day", "each morning": a day of the week, every week.
    private static let daily = #"\b(daily|nightly|each day|every day|(every|each) (night|morning|evening))\b"#

    private static let repeatingPatterns = [
        twiceDaily,
        #"\b(every|each|per)\s+(week|wk)\b"#,
        #"\bweekly\b"#,
        #"\b"# + counts + frequency,
        #"\d\s*x?\s*/\s*(week|wk)\b"#,
        daysAWeek,
        // Not "every other Tuesday": that's every second week.
        "\\b(every|each)\\s+(\(days))s?\\b",
        "\\bon\\s+(\(namedDays))s\\b",
        #"\b(daily|nightly|each day|every day|weekdays)\b"#,
        weekdayWords,
        weekends,
    ] + weekdayListPatterns

    /// "Until it's done", anywhere in the words.
    private static let untilDone = #"\b(until|till|til)\s+(it'?s\s+|it\s+is\s+)?(done|finished|sorted|complete|completed|fixed)\b"#
    /// "No rush", "sometime", "when I get a chance": no set week, so it stays until done.
    private static let noSetTime = #"\b(no\s+rush|sometime|someday|whenever|eventually|when(ever)?\s+i\s+(can|get\s+a\s+chance))\b"#
    private static let carryOverPatterns = [untilDone, noSetTime]

    private static let oneTimePatterns = [
        #"\b(this|just this)\s+week\s+only\b"#,
        #"\bjust\s+this\s+week\b"#,
    ]

    /// The one weekday the words name, as the calendar numbers them (1 Sunday … 7 Saturday):
    /// a day in full anywhere ("Friday team lunch", "on Mondays"), a short one after on,
    /// every, each, this, by, due or for ("every Sat") or ending the words ("pay crew fri").
    /// Nil for none, or for several ("Mon, Wed, Fri", "Tue and Thu" are a goal instead).
    static func weekdayNamed(_ text: String) -> Int? {
        let full = ["sunday": 1, "monday": 2, "tuesday": 3, "wednesday": 4, "thursday": 5, "friday": 6, "saturday": 7]
        let short = ["sun": 1, "mon": 2, "tue": 3, "tues": 3, "wed": 4, "thu": 5, "thur": 5, "thurs": 5, "fri": 6, "sat": 7]
        // Two or more days name none, short ones too ("every Tue and Thu" was a goal of 2 on
        // Tuesday, 2026-11-23).
        if matchesAny(text, [weekdayList]) { return nil }
        var found: Set<Int> = []
        if let pattern = try? NSRegularExpression(pattern: #"\b(sunday|monday|tuesday|wednesday|thursday|friday|saturday)s?\b"#) {
            for match in pattern.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                if let range = Range(match.range(at: 1), in: text), let day = full[String(text[range])] { found.insert(day) }
            }
        }
        // A short one after on, every, each, this, by, due, until, till or before; after "for"
        // (not "sun" or "sat", often other words then: "Study for SAT"); or ending the words,
        // a part of the day or a time after it ("pay crew fri", "leaf cleanup sat 8am", "call
        // supplier mon am"; three testers' days were missed, 2026-11-23).
        let shortPatterns = [
            #"\b(?:on|every|each|this|by|due|until|till|before)\s+(sun|mon|tues|tue|wed|thurs|thur|thu|fri|sat)\b"#,
            #"\bfor\s+(mon|tues|tue|wed|thurs|thur|thu|fri)\b"#,
            #"(?<!\bother\s)(?<!\b2nd\s)(?<!\bsecond\s)(?:(?<!\bfor\s)(?<!\bthe\s)\b(sun|sat)|\b(mon|tues|tue|wed|thurs|thur|thu|fri))\.?"# + dayTail + #"\s*$"#,
            // Just before a time, words after it or not ("Maya birthday cake Sat 10am pickup"
            // kept 10 AM with no day, so it would alert every day: Priya, 2026-12-07).
            #"(?<!\bother\s)(?<!\b2nd\s)(?<!\bsecond\s)(?:(?<!\bfor\s)(?<!\bthe\s)\b(sun|sat)|\b(mon|tues|tue|wed|thurs|thur|thu|fri))\.?(?=\s+"# + timeOfDay + ")",
        ]
        for source in shortPatterns {
            guard let pattern = try? NSRegularExpression(pattern: source) else { continue }
            for match in pattern.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                // (The ending pattern has two groups: sun or sat, and the rest.)
                let group = (1..<match.numberOfRanges).first { match.range(at: $0).location != NSNotFound }
                if let group, let range = Range(match.range(at: group), in: text), let day = short[String(text[range])] { found.insert(day) }
            }
        }
        return found.count == 1 ? found.first : nil
    }

    /// A day of this week: "today", "tonight", "tomorrow", "this weekend", "this Friday",
    /// "on Friday" (but "on Fridays" repeats). Weaker than the other rules: "run daily
    /// starting tomorrow" repeats.
    /// A day's name, short ("Thu", "thurs", "sat").
    private static let shortWeekday = #"(?:sun|mon|tues|tue|wed|thurs|thur|thu|fri|sat)"#
    /// A part of the day after a day's name, which goes with it ("Sunday night", "every Monday
    /// night": the name kept "night", 2026-11-23).
    private static let partOfDay = #"(?:\s+(?:night|morning|evening|afternoon))?"#
    /// After a day's name ending the words: a part of the day, or a time ("sat 8am", "mon
    /// am", "Friday at 2"), for finding the day; the name keeps the time, not the day (`endOrTime`).
    private static let dayTail = #"(?:\s+(?:night|morning|evening|afternoon|am|pm)|\s+"# + timeOfDay + ")?"
    /// A short day's name ending the words: "sat" and "sun" not after "for" or "the" ("Study
    /// for SAT", "in the sun").
    private static let shortEndingDay = #"(?:(?<!\bfor\s)(?<!\bthe\s)\b(?:sun|sat)|\b(?:mon|tues|tue|wed|thurs|thur|thu|fri))\.?"#
    /// A day alone at the end of the words (or a short one: "pay crew fri"), maybe with a part
    /// of the day; not after "other", "to", "2nd" or "second" (every second week).
    private static let bareEndingDay = #"(?<!\bother\s)(?<!\bto\s)(?<!\b2nd\s)(?<!\bsecond\s)(?:\b"# + oneWeekday + "|" + shortEndingDay + ")" + partOfDay + endOrTime
    /// Today, tomorrow and their short forms, and the day after tomorrow.
    private static let nearDay = #"(?:(?:the\s+)?day\s+after\s+(?:tomorrow|tmrw)|today|tonight|tonite|tomorrow|tmrw|tmrow|tmr)"#

    /// A day just before a time, wherever it is ("cake Sat 10am pickup", "Dentist Thursday 3pm
    /// for Ava"): the day, and it leaves the name, the time going to the task's time.
    private static let dayBeforeTime = #"(?<!\bother\s)(?<!\bto\s)(?<!\b2nd\s)(?<!\bsecond\s)(?:\b"# + oneWeekday + "|" + shortEndingDay + ")" + #"(?=\s+"# + timeOfDay + ")"

    private static let oneTimeDayPatterns = [
        #"\b"# + nearDay + #"\b"#,
        dayBeforeTime,
        #"\b(?:this|the)\s+(?:weekend|wknd)\b"#,
        #"\bthis\s+"# + oneWeekday,
        #"\bon\s+"# + oneWeekday,
        // A day ending the words: "Call mom Sunday", "Grade essays by Thursday". Not "every
        // other Tuesday" (every second week) or "move the meeting to Friday".
        bareEndingDay,
    ]

    /// The mode the words give, if a rule reads one. "This week only" wins, then a
    /// repeating schedule, then carry-over, then a day of this week.
    private static func scheduleMode(_ text: String) -> TaskMode? {
        if matchesAny(text, oneTimePatterns) { return .oneTime }
        if matchesAny(text, repeatingPatterns) { return .repeating }
        if matchesAny(text, carryOverPatterns) { return .carryOver }
        if matchesAny(text, oneTimeDayPatterns) { return .oneTime }
        return nil
    }

    /// How many times a week, as a goal: a weekly count ("3x per week"), a daily one
    /// ("twice a day" is 14), days a week ("3 days a week"), a daily habit ("meditate
    /// daily" is 7, so it's ticked off each day, not once a week), a list of days ("Mon,
    /// Wed, Fri" is 3), weekdays (5) or weekends (2). Nil when the words give no count.
    static func goalCount(_ text: String) -> Int? {
        let weekly = weeklyCount(text)
        if let weekly, weekly.hasFrequency { return weekly.count }
        if let perDay = dailyCount(text) { return perDay * 7 }
        if let days = daysAWeekCount(text) { return days }
        if matchesAny(text, [daily]) {
            return (weekly?.count ?? 1) * 7  // "stretch daily 2x" is 14
        }
        if let weekly { return weekly.count }  // a bare "3x" ending the text
        if let days = weekdayListCount(text) { return days }
        if matchesAny(text, [weekdayWords]) { return 5 }
        if matchesAny(text, [weekends]) { return 2 }
        return nil
    }

    /// A count per day, as a Day goal (`perDay` on `days` days): "twice a day" (2 on 7),
    /// "daily" (1 on 7; "stretch daily 2x" 2), "3 days a week" (1 on 3), "Mon, Wed, Fri"
    /// (1 on 3), weekdays (1 on 5), weekends (1 on 2). Not "3x a week", which is the week's 3
    /// (any days, two in one day too). The same order as `goalCount`.
    static func dayCount(_ text: String) -> (perDay: Int, days: Int)? {
        let weekly = weeklyCount(text)
        if let weekly, weekly.hasFrequency { return nil }
        if let perDay = dailyCount(text) { return (perDay, 7) }
        if let days = daysAWeekCount(text) { return (1, days) }
        if matchesAny(text, [daily]) { return (weekly?.count ?? 1, 7) }
        if weekly != nil { return nil }
        if let days = weekdayListCount(text) { return (1, days) }
        if matchesAny(text, [weekdayWords]) { return (1, 5) }
        if matchesAny(text, [weekends]) { return (1, 2) }
        return nil
    }

    /// How many days a week the words name: "3 days a week", a list of days, daily (7),
    /// weekdays (5), weekends (2) or one day ("every Monday", "on Mondays"). Nil otherwise.
    static func daysPerWeek(_ text: String) -> Int? {
        if let days = daysAWeekCount(text) ?? weekdayListCount(text) { return days }
        if matchesAny(text, [daily]) { return 7 }
        if matchesAny(text, [weekdayWords]) { return 5 }
        if matchesAny(text, [weekends]) { return 2 }
        if matchesAny(text, [#"\b(?:every|each)\s+"# + weekday, #"\bon\s+(?:monday|tuesday|wednesday|thursday|friday|saturday|sunday)s\b"#]) { return 1 }
        return nil
    }

    /// Whether the words say how many days a week, as Smart Add's days tasks read them: "3 days
    /// a week", daily, every day, each night, weekdays, weekends (a list of days, or one, is
    /// `holdsDayOrDate`'s). Return reads them then (the user, 2026-12-13: Theo's "Gym 3 days a
    /// week" by Return was a checkbox done after one tick, where ✨ made a days task). "Daily"
    /// and "nightly" only where they say how often, not before a thing they describe ("Buy
    /// daily planner", "Daily standup notes"), as "everyday" is split (`everydaySplit`).
    static func holdsDaysAWeek(_ text: String) -> Bool {
        let lower = text.lowercased()
        return daysAWeekCount(lower) != nil
            || lower.contains(#/\b(weekdays|every weekday|each weekday)\b/#)
            || matchesAny(lower, [weekends, daysAsHowOften])
    }

    private static let daysAsHowOften = #"\b(?:each day|every day|(?:every|each) (?:night|morning|evening))\b|\b(?:daily|nightly)\b(?=\s*(?:$|[,.;:!?)\-–—@]|\d|(?:at|from|for|until|till|by|before|after|in|on|around|starting|this|next|and|then|to|with|morning|mornings|evening|evenings|night|nights|afternoon|afternoons|am|pm)\b))"#

    /// "3 days a week" is 3.
    private static func daysAWeekCount(_ text: String) -> Int? {
        guard let range = text.range(of: daysAWeek, options: [.regularExpression, .caseInsensitive]),
              let number = text[range].split(separator: " ").first else { return nil }
        let words = ["one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7]
        return Int(number) ?? words[String(number).lowercased()]
    }

    /// "Mondays and Thursdays" is 2, "Mon, Wed, Fri" 3.
    private static func weekdayListCount(_ text: String) -> Int? {
        let list = weekdayListPatterns.lazy
            .compactMap { text.range(of: $0, options: [.regularExpression, .caseInsensitive]) }
            .first.map { String(text[$0]).lowercased() }
        guard let list, let names = try? NSRegularExpression(pattern: #"\b"# + weekday) else { return nil }
        let found = names.matches(in: list, range: NSRange(list.startIndex..., in: list))
            .compactMap { Range($0.range, in: list).map { list[$0].prefix(3) } }
        let count = Set(found).count
        return count >= 2 ? count : nil
    }

    /// "Twice a day", "3x a day", "3 times per day", "twice daily", "2x nightly".
    private static func dailyCount(_ text: String) -> Int? {
        let words = ["once": 1, "twice": 2, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5]
        if matchesAny(text, [twiceDaily]) { return 2 }
        guard let match = text.firstMatch(of: #/\b(\d{1,2}|once|twice|one|two|three|four|five)\s*(x|times)?\s*((a|per|each|every|/)\s*day|daily|nightly)\b/#)
        else { return nil }
        let word = String(match.1)
        guard match.2 != nil || word == "once" || word == "twice" else { return nil }
        let count = Int(word) ?? words[word] ?? 0
        return count > 0 ? count : nil
    }

    /// How many times a week: "3x per week", "3 times a week", "twice a week", "3x/week"
    /// (`hasFrequency`), or a bare "3x"/"3 times" ending the text. Not sizes like "4 x 6".
    private static func weeklyCount(_ text: String) -> (count: Int, hasFrequency: Bool)? {
        let words = ["once": 1, "twice": 2, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5,
                     "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10]
        // "Twice this week" counts too, for this week only (no repeating rule reads "this").
        guard let match = text.firstMatch(of: #/\b(\d{1,3}|once|twice|one|two|three|four|five|six|seven|eight|nine|ten)\s*(x|times)?(\s*(a|an|per|each|every|this|/)\s*(week|wk)\b|\s+weekly\b|\s*$)/#)
        else { return nil }
        let word = String(match.1)
        let hasMultiplier = match.2 != nil   // "x" or "times"
        // "a week", "per week", "/week", "weekly"
        let hasFrequency = !match.3.trimmingCharacters(in: .whitespaces).isEmpty
        // Digits and number words need "x"/"times"; once and twice don't.
        guard hasMultiplier || word == "once" || word == "twice" else { return nil }
        // Without "a week", only "3x"/"3 times" ending the text counts ("run 3x"), not a
        // bare "once" or "twice" ("measure twice, cut once").
        if !hasFrequency && (!hasMultiplier || word == "once" || word == "twice") { return nil }
        let count = Int(word) ?? words[word] ?? 0
        return count > 0 ? (count, hasFrequency) : nil
    }

    private static func matchesAny(_ text: String, _ patterns: [String]) -> Bool {
        patterns.contains { text.range(of: $0, options: [.regularExpression, .caseInsensitive]) != nil }
    }

    /// Without the schedule and count ("run 3x per week" → "Run"), starting with a capital.
    static func cleanTitle(_ title: String, fallback: String) -> String {
        var result = title
        // Counts with their frequency first ("three times a week" leaves no "three").
        // Words that start a name ("Weekly report", "Daily standup") stay; they're only
        // removed at the end. So are days of this week and "sometime" ("Friday team lunch"
        // keeps its name).
        let removals = [
            // Monday to Friday first: "every week" would leave "night" of "every week night".
            #"\b(?:every|each)\s+week[\s-]?(?:day|night)s?(?:\s+(?:night|evening|morning|afternoon)s?)?\b"#,
            #"\bon\s+week[\s-]?(?:days|nights)\b"#,
            #"\b(?:week[\s-]?(?:days|nights)|weeknightly)"# + endOrTime,
            twiceDaily,
            #"\b"# + counts + #"(\s*(a|an|per|each|every|this|/)\s*(week|wk|day)|\s+(daily|nightly|weekly))"#,
            daysAWeek,
            #"\b\d{1,3}\s*(x|times)\s*$"#,
            #"\b(every|each|per)\s+(week|wk)\b"#,
            #"\d\s*x?\s*/\s*(week|wk)\b"#,
        ] + weekdayListPatterns + [
            "\\b(every|each)\\s+(\(days))s?(?:\\s+(?:night|morning|evening|afternoon)s?)?\\b",
            "\\bon\\s+(\(namedDays))s\\b",
            #"\b(weekly|daily|nightly|each day|every day)"# + endOrTime,
            #"\b(on\s+)?weekdays"# + endOrTime,
            #"\bweekends"# + endOrTime,
            #"\b(no\s+rush|sometime|someday|eventually|when(ever)?\s+i\s+(can|get\s+a\s+chance)|whenever)\s*$"#,
            // A day ending the words, bare too ("Call mom Sunday", "Grade essays by Thursday"),
            // or before a time ("Dentist Thursday 3 PM" is "Dentist 3 PM"): only at the end, so
            // "Friday team lunch" keeps its name (testers, 2026-11-14).
            #"\b((by|before|until|till|til|for|due)\s+)?("# + nearDay + partOfDay + #"|(?:this|the)\s+(?:weekend|wknd)|(this|on)\s+(?:"# + oneWeekday + "|" + shortWeekday + ")" + partOfDay + "|" + bareEndingDay + ")" + endOrTime,
            // And one just before a time, wherever it is.
            #"\b((by|before|until|till|til|for|due|on)\s+)?"# + dayBeforeTime,
            untilDone,
        ] + oneTimePatterns
        for pattern in removals {
            result = result.replacingOccurrences(of: pattern, with: " ", options: [.regularExpression, .caseInsensitive])
        }
        // Only spaces and stray separators are trimmed, so "C#" or "Q&A" keep their marks.
        // Brackets left empty go ("Close my exercise ring ( )", the goals study, 2026-11-24).
        result = result
            .replacingOccurrences(of: #"[\(\[]\s*[\)\]]"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: " ,;:-–—"))
        if result.isEmpty {
            result = fallback.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return result.prefix(1).uppercased() + result.dropFirst()
    }

    /// A name, a colon, then two or more items split by commas: "Groceries: milk, eggs".
    /// Not a time ("Dentist 10:30, bring forms"), and not "and" lists ("Read: Pride and Prejudice").
    private static func colonList(_ text: String) -> (title: String, items: [String])? {
        guard let colon = text.firstIndex(of: ":") else { return nil }
        let before = text[..<colon].last, after = text[text.index(after: colon)...].first
        if before?.isNumber == true, after?.isNumber == true { return nil }
        let title = text[..<colon].trimmingCharacters(in: .whitespaces)
        let items = text[text.index(after: colon)...]
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !title.isEmpty, items.count >= 2 else { return nil }
        return (title.prefix(1).uppercased() + title.dropFirst(), items)
    }
}
