import Foundation

// MARK: - Smart Add Reading

/// What the plain rules read in the words being typed into Add Task, worked out as they're
/// typed (no model, no wait): the new task field's preview and its options button (JB's
/// redesign, 2026-12-14, the "Prototype" on the design canvas
/// https://claude.ai/artifact/Wh2jcsk6en6gKotgUhy71m).
///
/// - `preview`: the words say more than a name (a type, a mode, a goal, list items, a
///   repeat): a box under the field says what Return will add ("Swim · repeating goal of 3"),
///   with ✨ Smart Add, which runs the full Smart Add (model and rules).
/// - `whenOnly`: only a day, a date or a time: the same card, saying it ("Dentist · one-time
///   · on Thu", `cardText`; a line, "Add puts it on Thu", until JB's 2026-12-15 feedback).
/// - `none`: nothing read; Return adds the words as typed.
///
/// The rules are Smart Add's own, as `finishSmartAdd` applies them after the parser with
/// nothing picked (`AppleIntelligenceTaskParser.parse(_:model:)` with no model, then the
/// dates, the day from today, `goalByWhen` and the time). Return then runs Smart Add when
/// anything is read (`returnRunsSmartAdd`), and the model, where there is one, may make more
/// of the words than the preview said.
struct SmartAddReading: Equatable {
    enum Kind: Equatable {
        case none, whenOnly, preview
    }

    var kind: Kind = .none
    /// The task as the rules make it, nothing picked.
    var task = ParsedTask(title: "")
    /// "Swim · repeating goal of 3", in the style of Smart Add's "Added …" note.
    var summary = ""
    /// The words read from today ("tomorrow") or a date: the day's week, for "Next Thu".
    var dateWeek: DayKey?

    /// The rules read anything, a day alone included: the options button lights up.
    var readsAnything: Bool { kind != .none }

    static let nothing = SmartAddReading()

    /// The Smart Add card's second line, one picked at random for each new task (JB, 2026-12-15:
    /// "Return adds it this way. To keep it as typed, pick Checkbox" was too wordy). Edit freely:
    /// one line each. `String(localized:)` so they can be translated (Spanish is planned) with
    /// a String Catalog. VoiceOver hears "Return adds it this way" in their place.
    static let quips: [String] = [
        // JB's
        String(localized: "Make it so.", comment: "Smart Add card: a playful line"),
        String(localized: "So sayeth Smart Add.", comment: "Smart Add card: a playful line"),
        String(localized: "May the task be with you.", comment: "Smart Add card: a playful line"),
        String(localized: "Tasquelified.", comment: "Smart Add card: a playful line"),
        String(localized: "The power of Tasq compels you.", comment: "Smart Add card: a playful line"),
        String(localized: "By thine will be task.", comment: "Smart Add card: a playful line"),
        // More, for JB to trim
        String(localized: "Consider it tasqued.", comment: "Smart Add card: a playful line"),
        String(localized: "Tasq accepted.", comment: "Smart Add card: a playful line"),
        String(localized: "Your wish is my checkbox.", comment: "Smart Add card: a playful line"),
        String(localized: "Smart Add has spoken.", comment: "Smart Add card: a playful line"),
        String(localized: "The week bends to your will.", comment: "Smart Add card: a playful line"),
        String(localized: "Noted, sorted, scheduled.", comment: "Smart Add card: a playful line"),
        String(localized: "Elementary, my dear Tasquel.", comment: "Smart Add card: a playful line"),
    ]

    /// A quip's index for the next task, never the one just shown twice running.
    static func nextQuip(after last: Int?, count: Int = quips.count) -> Int {
        guard count > 1 else { return 0 }
        var index = Int.random(in: 0..<count)
        if index == last { index = (index + 1 + Int.random(in: 0..<(count - 1))) % count }
        return index
    }

    /// What the rules read in `typed`. `defaultMode` is the add row's (Carry Over, One-Time in
    /// a Just this week card), which words that say no mode take.
    static func read(_ typed: String, today: DayKey, firstWeekday: Int, calendar: Calendar,
                     defaultMode: TaskMode = .carryOver, inThisWeekOnlyCard: Bool = false) -> SmartAddReading {
        let trimmed = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        // Pasted lines are added as typed, each a task.
        guard !trimmed.isEmpty, !trimmed.contains("\n") else { return .nothing }
        let linked = TaskLink.split(trimmed)
        // A link alone, or several: nothing to read (`smartAdd` adds it as typed).
        if let linked, linked.words.isEmpty || TaskLink.split(linked.words) != nil { return .nothing }
        let text = AppleIntelligenceTaskParser.correctingTypos(linked?.words ?? trimmed)
        let relative = RelativeDate.find(in: text, today: today, firstWeekday: firstWeekday, calendar: calendar)
            .flatMap { $0.day >= today ? $0 : nil }
        let found = relative == nil
            ? TypedDate.withRepeat(TypedDate.find(in: text, earliest: today, today: today, calendar: calendar),
                                   in: text, earliest: today, today: today)
            : nil
        let words = relative?.titleWithoutDate ?? found?.titleWithoutDate ?? text
        var parsed = rulesTask(words)
        // The mode the words say, else the add row's default (as `finishSmartAdd`).
        let saysMode = TaskTextHints.saysMode(text, dateRepeats: found?.repeats != nil)
        if inThisWeekOnlyCard {
            parsed.mode = defaultMode
        } else if parsed.mode == .oneTime, !saysMode {
            parsed.mode = defaultMode
        }
        var dateWeek: DayKey?
        if parsed.day == nil, parsed.mode != .repeating,
           let date = TaskTextHints.relativeDate(text, today: today, calendar: calendar) {
            parsed.day = calendar.component(.weekday, from: date.date(in: calendar))
            dateWeek = Self.weekStart(of: date, firstWeekday: firstWeekday, calendar: calendar)
        }
        // A day gone by, its mode only read from the words, stays here, Carry Over until next
        // week's date, as `placingParsedTask` adds it (pick 4a, the logic test of 2026-12-16).
        if parsed.mode == .oneTime, !inThisWeekOnlyCard, dateWeek == nil, relative == nil, found == nil,
           parsed.type != .goal, parsed.dateRepeat == nil, let day = parsed.day, (1...7).contains(day) {
            let start = Self.weekStart(of: today, firstWeekday: firstWeekday, calendar: calendar)
            if start.adding(days: Weekday.offset(day, firstWeekday: firstWeekday)) < today { parsed.mode = .carryOver }
        }
        if let relative {
            parsed.lastDay = relative.day
            parsed.lastDayIsWeek = relative.isWholeWeek
            parsed.dateRepeat = relative.repeats
            parsed.dateRepeatWeek = relative.repeatWeek
            parsed.dateRepeatDay = relative.repeatDay
            if parsed.mode == .oneTime, !TaskTextHints.saysMode(relative.titleWithoutDate) { parsed.mode = defaultMode }
        } else if let found {
            parsed.takeTypedDate(found, in: text, pickedMode: false)
        }
        let setsWhen = relative != nil || found != nil
            || TaskTextHints.holdsDayOrDate(text, today: today, earliest: today, firstWeekday: firstWeekday, calendar: calendar)
            || TaskTextHints.holdsTimeOfDay(text)
        parsed = TaskTextHints.goalByWhen(parsed, text: text, words: words, setsWhen: setsWhen,
                                          datedApart: relative != nil || found != nil)
        if let relative { parsed.title = relative.named(parsed.title) }
        if let time = TaskTextHints.timeOfDayFound(text) {
            // Not on a goal, a days task aside (`ChecklistTask.takesTime`; JB, 2026-12-15): the
            // card promises none, as none is added. The words go from the name all the same.
            if ChecklistTask.takesTime(type: parsed.type, isDaysTask: parsed.isDaysTask) { parsed.timeOfDay = time.minutes }
            let named = TaskTextHints.title(parsed.title, withoutTime: time.phrase)
            if !named.isEmpty { parsed.title = named }
        }
        if parsed.type == .list, parsed.mode == .oneTime, !inThisWeekOnlyCard { parsed.mode = .carryOver }
        if let found, found.isHoliday, parsed.title.range(of: found.phrase, options: .caseInsensitive) == nil {
            parsed.title = TaskTextHints.cleanTitle(text, fallback: text)
        }
        if parsed.title.isEmpty, let found { parsed.title = found.titleWithoutDate }

        // "Daily" describing a thing ("Buy daily planner") isn't how often (the user,
        // 2026-12-13, `holdsDaysAWeek`), though the rules make it a days task: nothing read.
        if parsed.isDaysTask, !TaskTextHints.holdsDaysAWeek(text),
           TaskTextHints.namedWeekdays(text.lowercased()) == nil, parsed.goalWeekdays == nil {
            return .nothing
        }
        // More than a name: a type, a goal, list items, a repeat, or a mode the words say
        // (repeating, or another besides the default when no day, date or time says it).
        let dated = relative != nil || found != nil
        let readsWhen = parsed.day != nil || dated || parsed.timeOfDay != nil
        let saysMore = parsed.type != .checkbox || !parsed.items.isEmpty || parsed.goalTarget != nil
            || parsed.dateRepeat != nil || parsed.mode == .repeating
            || (parsed.mode != defaultMode && !readsWhen && !inThisWeekOnlyCard)
        // Return also reads what it read before this field (`TaskTextHints.readsOnReturn`: how
        // many days a week, a list's name), so nothing it read is lost.
        let readsOnReturn = TaskTextHints.readsOnReturn(text, today: today, firstWeekday: firstWeekday, calendar: calendar)
        let kind: Kind = saysMore ? .preview : (readsWhen || readsOnReturn ? .whenOnly : .none)
        guard kind != .none else { return .nothing }
        let datedAs = relative ?? found.map {
            RelativeDate(day: $0.day, isWholeWeek: false, phrase: $0.phrase, titleWithoutDate: $0.titleWithoutDate, repeats: $0.repeats)
        }
        let summary = describe(parsed, separator: " · ") + (datedAs.map { " · " + untilText($0) } ?? "")
        return SmartAddReading(kind: kind, task: parsed, summary: summary, dateWeek: dateWeek)
    }

    /// The rules' task for `words` (the typed words, typos fixed, a date taken out), as the parser
    /// makes it with no model: what the card shows, and what the options' Add Task adds, at once
    /// (JB, 2026-12-15: it waited a second or two for the model, and "Take out garbage on
    /// Thursday" with Friday picked kept "on Thursday").
    static func rulesTask(_ words: String) -> ParsedTask {
        AppleIntelligenceTaskParser.hasRealWords(words)
            ? AppleIntelligenceTaskParser.keepingTypedWords(AppleIntelligenceTaskParser.fixingTypos(
                TaskTextHints.refine(TaskTextHints.dropInvented(ParsedTask(title: words), from: words), from: words),
                typed: words), typed: words)
            : TaskTextHints.refine(ParsedTask(title: words), from: words)
    }

    /// Return (and the options' Add Task) runs Smart Add when the rules read anything, unless
    /// Checkbox was picked for the task: then the words are added exactly as typed. With List
    /// picked, words in parts ("Go to the zoo and harass penguins") go to Smart Add too, which
    /// makes them its name and items. Replaces the rule where Return ran Smart Add only for a
    /// day, a date, a time, days a week or a list's name (`TaskTextHints.readsOnReturn`, still
    /// part of `read`).
    static func returnRunsSmartAdd(_ reading: SmartAddReading, typed: String, pickedType: TaskType?) -> Bool {
        if pickedType == .checkbox { return false }
        if pickedType == .list, TaskTextHints.clauses(typed).count >= 2, !typed.contains(":") { return true }
        return reading.readsAnything
    }

    /// What the Smart Add card under the field says, whatever was read (JB, 2026-12-15: a day
    /// alone, "Bring garbage out Thursday", had only a line, "Add puts it on Thu", and read as
    /// Smart Add not noticing): the summary, then its day and time where the summary doesn't
    /// say them: "Dentist · one-time · on Thu", "on Next Mon" once Monday has gone by this week
    /// (`placeParsedTask`), "Take garbage out · repeating · every Thu", "Call Mom · carry over
    /// · at 7:00 PM". A date is the summary's already ("until Tue, Dec 22"), and a days task's
    /// days and time ("Soccer practice · repeating · Tue, Thu · 4:30 PM").
    func cardText(dayHasGoneBy: (Int) -> Bool, calendar: Calendar) -> String {
        guard kind != .none else { return "" }
        var parts = [summary]
        if !task.isDaysTask {
            if task.lastDay == nil, let day = task.day {
                if task.mode == .repeating {
                    parts.append("every " + Weekday.name(day))
                } else {
                    let next = dateWeek == nil && dayHasGoneBy(day) ? "Next " : ""
                    parts.append("on " + next + Weekday.name(day))
                }
            }
            if let time = task.timeOfDay { parts.append("at " + TaskTime.text(time, calendar: calendar)) }
        }
        return parts.joined(separator: " · ")
    }

    private static func weekStart(of day: DayKey, firstWeekday: Int, calendar: Calendar) -> DayKey {
        let weekday = calendar.component(.weekday, from: day.date(in: calendar))
        return day.adding(days: -((weekday - firstWeekday + 7) % 7))
    }

    /// "Run, repeating goal of 3" (VoiceOver), or with " · " for the note under the task.
    static func describe(_ task: ParsedTask, separator: String = ", ") -> String {
        let mode = task.mode.label.lowercased()
        switch task.type {
        case .goal where task.isDaysTask:
            // Not worded as a goal (the user, 2026-12-10: "I'm not sure it needs to be a goal"):
            // "Soccer practice · repeating · Tue, Thu · 4:30 PM", as its mark says it.
            let days = task.goalWeekdays.map { Weekday.list($0, firstWeekday: 2) }
                ?? ((task.goalDays ?? 7) >= 7 ? "every day" : "\(task.goalDays ?? 7) days a week")
            let time = task.timeOfDay.map { "\(separator)\(TaskTime.text($0))" } ?? ""
            return "\(task.title)\(separator)\(mode)\(separator)\(days)\(time)"
        case .goal:
            let most = task.goalLimit == true ? "at most " : ""
            var amount = task.goalTarget.map { " of \(most)\(task.goalKind.format($0))\(task.goalUnit.isEmpty ? "" : " \(task.goalUnit)")" } ?? ""
            if task.goalPeriod == .day, task.goalTarget != nil {
                let days = task.goalDays ?? 7
                if let planned = task.goalWeekdays {
                    amount += " a day on \(TaskRowCard.dayList(planned, firstWeekday: 2))"
                } else {
                    amount += days == 7 ? " a day" : " a day on \(days) \(days == 1 ? "day" : "days")"
                }
            }
            return "\(task.title)\(separator)\(mode) goal\(amount)"
        case .list:
            // A list's name alone ("Dog list") has no items yet: "carry over list", not "list
            // of 0" (JB, 2026-12-15).
            let count = task.items.isEmpty ? "" : " of \(task.items.count)"
            return "\(task.title)\(separator)\(mode) list\(count)"
        case .checkbox:
            return "\(task.title)\(separator)\(mode)"
        }
    }

    /// "until Thu, Dec 3", or for a whole week "until the week of Nov 30 ends".
    static func untilText(_ date: RelativeDate) -> String {
        let calendar = Calendar.weekDates()
        if date.isWholeWeek {
            let start = date.day.adding(days: -6).date(in: calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
            return "until the week of \(start) ends"
        }
        let shown = date.day.date(in: calendar).formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().locale(.gregorian))
        // "Tue, Dec 8, every 2 weeks", "Sat, Jan 2, every month on the first Saturday".
        if let repeats = date.repeats { return "\(shown), \(repeats.words(on: date.day, week: date.repeatWeek))" }
        return "until " + shown
    }
}
