import SwiftUI

// MARK: - Task Options Button

/// A task's type and mode icons side by side, in their colors. Opens `TaskOptionsPicker`.
struct TaskOptionsLabel: View {
    let type: TaskType
    let mode: TaskMode
    let theme: AppearanceMode
    let rc: RetroColor
    /// Larger beside the Add Task field while it has the keyboard (`typingScale`).
    var scale: CGFloat = 1

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: type.symbol)
                .foregroundStyle(Theme.taskType(type, theme, rc: rc))
            Image(systemName: mode.symbol)
                .foregroundStyle(Theme.taskMode(mode, theme, rc: rc))
        }
        // Stops growing at the largest text sizes, like the row's other icons.
        .font(.expandedCardControl(.subheadline, scale: scale))
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(Theme.textTertiary(theme, rc: rc).opacity(0.2), in: Capsule())
    }
}

// MARK: - Task Options Picker

/// Two columns: what the task is (type) and what happens to it after this week (mode).
/// Each tap applies right away. For a new task, `onAdd` shows an Add Task button;
/// otherwise `onDone` shows Done, which closes the picker.
struct TaskOptionsPicker: View {
    let type: TaskType
    let mode: TaskMode
    let theme: AppearanceMode
    let rc: RetroColor
    /// Leaving a goal that has a target or progress asks first, since it clears them.
    var confirmsLeavingGoal = false
    let onSelectType: (TaskType) -> Void
    let onSelectMode: (TaskMode) -> Void
    var onAdd: (() -> Void)? = nil
    var onDone: (() -> Void)? = nil
    /// The task's card is for this week only: a mode that comes back next week turns that off.
    var isThisWeekOnlyCategory = false
    /// The day it's for (1 Sunday … 7 Saturday, nil any day); `onSelectDay` shows the Day row.
    var day: Int? = nil
    var onSelectDay: ((Int?) -> Void)? = nil
    /// The weekday weeks start on, for the row's order.
    var firstWeekday = 2
    /// The task's date (its last day, `expiresOn`; `dateIsWeek` when a whole week was
    /// picked); `onSelectDate` shows the Date row, whose calendar (`ExpiryPicker`, on a page
    /// of its own) starts at `earliestDate`. Nil from `onSelectDate`: no date.
    var date: DayKey? = nil
    var dateIsWeek = false
    /// The date's Every Month / Every Year (1.2 step 4).
    var dateRepeat: DateRepeat? = nil
    /// Every Month on its weekday's place (`ChecklistTask.dateRepeatWeek`).
    var dateRepeatWeek: Int? = nil
    /// The day of the month it repeats on (`ChecklistTask.dateRepeatDay`), for the calendar's
    /// Every Month item (`ExpiryPicker.monthlyItemLabel`).
    var dateRepeatDay: Int? = nil
    /// Hide Until in the calendar's Repeat menu (`ExpiryPicker.HideUntil`); nil, not offered.
    var hideUntil: ExpiryPicker.HideUntil? = nil
    /// An unpaid bill's date gone by (`ChecklistTask.isOverdue`): it carries over, late, until
    /// it's done, and the hint and calendar say so (`lateHint`), not "until…" or "left behind".
    var lateSince: DayKey? = nil
    var earliestDate: DayKey? = nil
    var today: DayKey? = nil
    var taskTitle = ""
    /// The first day of the task's week, for what a date after it means.
    var weekStart: DayKey? = nil
    /// The date, whether it's a whole week, its repeat, and Every Month on its weekday's place.
    var onSelectDate: ((DayKey?, Bool, DateRepeat?, Int?) -> Void)? = nil
    /// A one-time goal dated after its week: Repeat Every Week until then, picked in the
    /// calendar's ask (`ExpiryPicker.asksRepeatAfter`). Nil: no ask.
    var onRepeatUntil: ((DayKey, Bool) -> Void)? = nil
    /// The task's time of day and alert (`ChecklistTask.timeOfDay`, 1.3 step 5);
    /// `onSelectTime` shows the Time button on the Day row's title line, which opens a page
    /// of its own, as the calendar does, so the options grow no taller.
    var time: Int? = nil
    var alertMinutesBefore: Int? = nil
    /// Custom…: an alert at a date and time of its own (`ChecklistTask.alertAt`).
    var alertAt: AlertMoment? = nil
    var onSelectTime: ((Int?, Int?, AlertMoment?) -> Void)? = nil
    /// The week's other cards, for Move beside Done (1.3 step 3); `onMove` shows it.
    var moveTargets: [MoveTarget] = []
    var onMove: ((UUID) -> Void)? = nil
    /// Opened from the day, date or time beside the name: those only, without the type, the
    /// mode and Move (the user, 2026-12-02).
    var whenOnly = false

    struct MoveTarget: Identifiable, Equatable {
        let id: UUID
        let name: String
    }

    /// Opened from the date's mark next to the task's name: the calendar first, and Set,
    /// Cancel or Remove close it all (`onDateDone`) rather than going back to the options.
    var startsOnDate = false
    var onDateDone: (() -> Void)? = nil
    /// In a past week: only the modes, with this as the hint ("Carry Over or Repeating brings
    /// it into this week"; `ChecklistStore.bringIntoCurrentWeek`).
    var pastWeekNote: String? = nil

    @State private var pendingType: TaskType?
    /// The mode before Repeat Weekly was turned on here, for turning it off again.
    @State private var modeBeforeWeekly: TaskMode?
    @State private var isPickingDate = false
    @State private var isPickingTime = false
    @State private var leftStartingDate = false

    private var picksDate: Bool { isPickingDate || (startsOnDate && !leftStartingDate) }

    /// A one-time goal's week's last day: a later date asks Repeat or One-Time first (not in
    /// a This week only card, which has no later weeks to repeat in).
    private var asksRepeatAfter: DayKey? {
        guard onRepeatUntil != nil, type == .goal, mode == .oneTime, !isThisWeekOnlyCategory, let weekStart else { return nil }
        return weekStart.adding(days: 6)
    }

    private func finishDate() {
        if let onDateDone { onDateDone() } else {
            isPickingDate = false
            leftStartingDate = true
        }
    }
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if isPickingTime, let onSelectTime {
                TaskTimePage(time: time, alertMinutesBefore: alertMinutesBefore, alertAt: alertAt,
                             hasDay: day != nil || (date != nil && !dateIsWeek), hasDate: date != nil && !dateIsWeek,
                             customDefault: Self.customAlertDefault(date: dateIsWeek ? nil : date, today: today),
                             theme: theme, rc: rc,
                             onSet: { minutes, alert, custom in
                                 onSelectTime(minutes, alert, custom)
                                 isPickingTime = false
                             },
                             onCancel: { isPickingTime = false })
            } else if picksDate, let onSelectDate, let earliestDate, let today {
                // The date's calendar, in place of the options until Set or Cancel.
                ExpiryPicker(
                    taskTitle: taskTitle.isEmpty ? "New task" : taskTitle, current: date, currentIsWeek: dateIsWeek,
                    currentRepeat: dateRepeat, currentRepeatWeek: dateRepeatWeek, currentRepeatDay: dateRepeatDay,
                    // Not for a One-Time task: each of its dates goes into its own week.
                    hideUntil: mode == .oneTime ? nil : hideUntil,
                    offersRepeat: !isThisWeekOnlyCategory, lateSince: lateSince,
                    isDeadline: mode == .carryOver && !isThisWeekOnlyCategory,
                    earliest: earliestDate, today: today, firstWeekday: firstWeekday, theme: theme, rc: rc,
                    onSet: { day, week, repeats, repeatWeek in
                        onSelectDate(day, week, repeats, repeatWeek)
                        finishDate()
                    },
                    onRemove: {
                        onSelectDate(nil, false, nil, nil)
                        finishDate()
                    },
                    onCancel: finishDate,
                    title: "Until",
                    noteFor: {
                        Self.thisWeekOnlyNote(for: $0, weekStart: weekStart, isThisWeekOnly: isThisWeekOnlyCategory)
                            ?? Self.datesWeekNote(for: $0, weekStart: weekStart, mode: mode)
                    },
                    asksRepeatAfter: asksRepeatAfter,
                    onRepeatUntil: { day, week in
                        onRepeatUntil?(day, week)
                        finishDate()
                    },
                    reminder: onSelectTime.map { set in
                        ExpiryPicker.Reminder(time: time, alertMinutesBefore: alertMinutesBefore, alertAt: alertAt,
                                              hasDay: day != nil, onSet: set)
                    }
                )
            } else {
                // Scrolls when it's taller than the screen (accessibility text sizes).
                ViewThatFits(in: .vertical) {
                    content
                    ScrollView { content }
                }
                .padding(16)
            }
        }
        .frame(minWidth: 300)
        // A keyboard that's up (typing a new task) mustn't push the options out of the
        // popover: in landscape on iPad it pushed the first rows off the top.
        .ignoresSafeArea(.keyboard)
        // At accessibility sizes a sheet, the screen's width: above a task a popover was
        // narrower still, its calendar's day numbers broken over two lines and "Re-/peat" (Linda,
        // the 2026-12-01 study, at Accessibility L).
        .presentationCompactAdaptation(dynamicTypeSize.isAccessibilitySize ? .sheet : .popover)
        .modifier(RetroPopoverBackground(theme: theme))
        .confirmationDialog("Change to \(pendingType?.label ?? "")?", isPresented: Binding(
            get: { pendingType != nil },
            set: { if !$0 { pendingType = nil } }
        ), titleVisibility: .visible) {
            Button("Change Type", role: .destructive) {
                if let pendingType { onSelectType(pendingType) }
                pendingType = nil
            }
        } message: {
            Text("This clears the goal target and progress.")
        }
    }

    /// Two columns side by side; one above the other at accessibility text sizes.
    private var content: some View {
        VStack(alignment: .leading, spacing: 14) {
            let columns = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
            if !whenOnly { columns {
                if pastWeekNote == nil {
                    column("Type") {
                        ForEach(TaskType.allCases, id: \.self) { option in
                            optionButton(option.label, symbol: option.symbol,
                                         color: Theme.taskType(option, theme, rc: rc),
                                         isSelected: option == type) {
                                selectType(option)
                            }
                        }
                    }
                }
                column(pastWeekNote == nil ? "After This Week" : "After That Week") {
                    ForEach(TaskMode.ordered, id: \.self) { option in
                        optionButton(option.label, symbol: option.symbol,
                                     color: Theme.taskMode(option, theme, rc: rc),
                                     isSelected: option == mode) {
                            onSelectMode(option)
                        }
                    }
                }
            } }
            if let onSelectDay { dayRow(onSelectDay) }
            Text(hint).foregroundStyle(Theme.textSecondary(theme, rc: rc))
            .font(Theme.isRetro(theme) ? .system(.footnote, design: .monospaced) : .footnote)
            // A weekday repeat's hint on one line, shrinking where it must (with the keyboard
            // up, a second line pushed Add Task out of the popover).
            .lineLimit(hintIsOneLine ? 1 : nil)
            .minimumScaleFactor(hintIsOneLine ? 0.5 : 1)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(spokenHint)
            if let action = onAdd ?? onDone {
                HStack(spacing: 8) {
                    if let onMove, !moveTargets.isEmpty, !whenOnly { moveMenu(onMove) }
                    doneButton(action)
                }
            }
        }
    }

    /// The hint is a weekday repeat's date, "Sat, Dec 26, then every last Saturday": one line.
    var hintIsOneLine: Bool {
        pastWeekNote == nil && onSelectDate != nil && date != nil && date != lateSince
            && !dateIsWeek && dateRepeat == .monthlyWeekday
    }

    /// The hint for VoiceOver: a weekday repeat's in full, "Sat, Dec 26, then every month on
    /// the last Saturday"; else as shown.
    var spokenHint: String {
        guard hintIsOneLine, let date, let dateRepeat else { return hint }
        return "\(Self.dateText(date)), then \(dateRepeat.words(on: date, week: dateRepeatWeek))"
    }

    /// What the mode does. In a "This week only" card, a mode that comes back next week
    /// says the card will too, in one line like the others: with the keyboard up, even one
    /// more line pushed Add Task out of the popover.
    var hint: String {
        if let pastWeekNote { return pastWeekNote }
        // One line, like the others: with the keyboard up, a second pushed Add Task out.
        if let date, onSelectDate != nil {
            // A late bill: it stays until it's done (its repeat went on to the next one).
            if date == lateSince { return Self.lateHint(since: date) }
            let until = Self.dateText(date)
            // Every Month / Every Year: One-Time, in the week of each date.
            if let dateRepeat, !dateIsWeek { return "\(until), then \(dateRepeat.summaryWords(on: date, week: dateRepeatWeek))" }
            let afterThisWeek = weekStart.map { date > $0.adding(days: 6) } ?? false
            let cardComesBack = isThisWeekOnlyCategory && mode != .oneTime ? ", and this card comes back" : ""
            return switch mode {
            // A deadline: past it, it stays, late, until it's done (`staysUntilDone`).
            case .carryOver: isThisWeekOnlyCategory ? "Carries over until \(until)\(cardComesBack)"
                : "Due \(until) · carries over until it's done"
            case .repeating: "Comes back \(every) until \(until)\(cardComesBack)"
            // After this week: it goes into its date's week (`ChecklistStore.setTaskDate`), but
            // a This week only card isn't there, so it carries over until then instead.
            case .oneTime: !afterThisWeek ? "Until \(until), then it's left behind"
                : isThisWeekOnlyCategory ? "Carries over until \(until), and this card comes back"
                : "Moves to the week of \(until)"
            }
        }
        guard isThisWeekOnlyCategory else { return modeHint }
        return switch mode {
        case .carryOver: "Carries over, and this card comes back next week"
        case .repeating: "Comes back \(every), and so does this card"
        case .oneTime: mode.hint
        }
    }

    /// The mode's hint for this type. A repeating list keeps its checks (d4016f8) and a goal
    /// starts from zero, so "unchecked" is only a checkbox's: a tester's grocery list came
    /// back with milk and bread still checked under that line (2026-11-14).
    private var modeHint: String {
        guard mode == .repeating else { return mode.hint }
        return switch type {
        case .checkbox: "Comes back \(every), unchecked"
        case .goal: "Comes back \(every), from zero"
        case .list: "Comes back \(every), checks kept"
        }
    }

    /// How often a repeating task comes back: "every Tuesday" with a day, else "every week".
    private var every: String { day.map { "every \(Weekday.name($0, short: false))" } ?? "every week" }

    /// In a This week only card, a date after this week makes the task carry over until
    /// then, which brings the card back every week: the calendar says so before Set.
    static func thisWeekOnlyNote(for day: DayKey, weekStart: DayKey?, isThisWeekOnly: Bool) -> String? {
        guard isThisWeekOnly, let weekStart, day > weekStart.adding(days: 6) else { return nil }
        return "It carries over until then, so this card will come back every week."
    }

    /// A one-time task dated after its week moves into its date's week: the calendar says so
    /// before Set (2026-11-15).
    static func datesWeekNote(for day: DayKey, weekStart: DayKey?, mode: TaskMode) -> String? {
        guard mode == .oneTime, let weekStart, day > weekStart.adding(days: 6) else { return nil }
        return "As a One-Time task, it moves to that week."
    }


    /// A one-time or carry-over task's day and date are one choice: with a date, no day is
    /// picked, and picking a day (or Any) takes the date away. A repeating task's day and
    /// date go together (every Monday, until its date).
    private var dateIsTheDay: Bool { date != nil && mode != .repeating && onSelectDate != nil }

    /// A late bill's: "Late since Tue, Dec 15 · carries over until it's done". Its options said
    /// "Carries over until Tue, Dec 15", its calendar "…then it's left behind · Repeat: Never":
    /// "I thought my monthly bill had been switched off" (Riley; Marcus and Sam too, the release
    /// study, 2026-11-26).
    static func lateHint(since day: DayKey) -> String {
        "Late since \(dateText(day)) · carries over until it's done"
    }

    /// "Thu, Dec 3".
    private static func dateText(_ day: DayKey) -> String {
        day.date(in: Calendar.weekDates()).formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().locale(.gregorian))
    }

    /// Any, then the days in the week's order, one letter each (two rows at accessibility
    /// sizes), and with `onSelectDate` a calendar: the task's date (its last day), which the
    /// hint then says. VoiceOver hears each day's full name. The calendar is in this row,
    /// not a row of its own: with the keyboard up, a taller popover pushed Add Task out.
    private func dayRow(_ select: @escaping (Int?) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            // Repeat Weekly on the title's line, so the row grows no taller (with the keyboard
            // up, a taller popover pushed Add Task out).
            // Where the chips don't fit beside the title, they go under it (at Accessibility L
            // they were cut, "7:3…" and "Wee…": the switcher study 2026-12-07).
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    columnTitle(dayTitle)
                    Spacer(minLength: 0)
                    dayChips
                }
                VStack(alignment: .leading, spacing: 6) {
                    columnTitle(dayTitle)
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) { dayChips }
                        VStack(alignment: .leading, spacing: 6) { dayChips }
                    }
                }
            }
            let count = (dynamicTypeSize.isAccessibilitySize ? 4 : 8) + (onSelectDate != nil && !dynamicTypeSize.isAccessibilitySize ? 1 : 0)
            let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: count)
            LazyVGrid(columns: columns, spacing: 4) {
                dayButton(Theme.isRetro(theme) ? "ANY" : "Any", label: "Any day", isSelected: day == nil && !dateIsTheDay) {
                    pickDay(nil, select)
                }
                ForEach(Weekday.ordered(firstWeekday: firstWeekday), id: \.self) { weekday in
                    dayButton(Weekday.letter(weekday), label: Weekday.name(weekday, short: false),
                              isSelected: day == weekday && !dateIsTheDay) { pickDay(weekday, select) }
                }
                if onSelectDate != nil {
                    dayButton("", icon: date == nil ? "calendar" : "calendar.badge.checkmark",
                              label: date.map { day in
                                  "Date: \((dateIsWeek ? "week until " : "") + Self.dateText(day))\(dateRepeat.map { ", \($0.words(on: day, week: dateRepeatWeek))" } ?? "")"
                              } ?? "Add a date",
                              isSelected: date != nil) { isPickingDate = true }
                        .accessibilityHint("Opens a calendar for the task's last day")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The time and Repeat chips on the Day row's title line.
    @ViewBuilder
    private var dayChips: some View {
        if onSelectTime != nil { timeButton }
        if offersWeekly { weeklyToggle }
    }

    /// A day picked (not a one-time or carry-over task's date, which is its day): Repeat
    /// Weekly shows (the user, 2026-11-22: tapping a day "would then reveal a 'repeat weekly'
    /// toggle"). It's the Repeating mode by its day's name, so the two always agree: on picks
    /// Repeating above, off puts back the mode it had (else the card's default). A month or a
    /// year needs a date, so Every Month and Every Year are the date's (`ExpiryPicker`).
    /// Every 2 Weeks too (the dates study, 2026-11-23: all four testers asked): that's the date's
    /// repeat, its next day's date repeating every 2 weeks, so it shows for such a date as well.
    private var offersWeekly: Bool { (day != nil && !dateIsTheDay || isEveryTwoWeeks) && pastWeekNote == nil }

    /// The date repeats every 2 weeks.
    private var isEveryTwoWeeks: Bool { dateRepeat == .everyTwoWeeks && date != nil && !dateIsWeek }

    /// The weekday it repeats on: the day picked, else the date's.
    private var repeatWeekday: Int? {
        let calendar = Calendar.weekDates()
        return day ?? date.map { calendar.component(.weekday, from: $0.date(in: calendar)) }
    }

    /// The mode it goes back to off Repeating: the one it had, else the card's default.
    private var modeOffWeekly: TaskMode { modeBeforeWeekly ?? (isThisWeekOnlyCategory ? .oneTime : .carryOver) }

    /// The day's next date: in the task's week, or the week after once it has gone by.
    private func nextDate(on weekday: Int) -> DayKey? {
        guard let start = weekStart ?? today else { return nil }
        let date = start.adding(days: Weekday.offset(weekday, firstWeekday: firstWeekday))
        return today.map { date < $0 ? date.adding(days: 7) : date } ?? date
    }

    private func repeatEveryWeek() {
        if isEveryTwoWeeks {
            let weekday = repeatWeekday
            onSelectDate?(nil, false, nil, nil)
            if let weekday { onSelectDay?(weekday) }
        }
        if mode != .repeating {
            modeBeforeWeekly = mode
            onSelectMode(.repeating)
        }
    }

    private func repeatEveryTwoWeeks() {
        guard let weekday = repeatWeekday, let next = nextDate(on: weekday) else { return }
        if mode == .repeating {
            onSelectMode(modeOffWeekly)
            modeBeforeWeekly = nil
        }
        onSelectDate?(next, false, .everyTwoWeeks, nil)
    }

    private func stopRepeating() {
        if isEveryTwoWeeks {
            // Back to a day task: the date goes, the day stays.
            let weekday = repeatWeekday
            onSelectDate?(nil, false, nil, nil)
            if let weekday { onSelectDay?(weekday) }
        } else if mode == .repeating {
            onSelectMode(modeOffWeekly)
            modeBeforeWeekly = nil
        }
    }

    /// A small toggle in the options' look: tinted and outlined in Repeating's color when on.
    /// One of the repeat menu's choices, checked when it's the one.
    @ViewBuilder
    private func repeatChoice(_ title: String, isChosen: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            if isChosen { Label(title, systemImage: "checkmark") } else { Text(title) }
        }
    }

    /// The repeat arrows and "Weekly" (the user, 2026-11-22: "Repeat" beside the icon said it
    /// twice, and it was too narrow), a menu since 2026-11-23: Every Week (the Repeating mode),
    /// Every 2 Weeks (the date's repeat) or Off; "2 Weeks" when that's on. VoiceOver hears
    /// "Repeat" and which.
    /// Done, or Add Task for a new task: the one main action (`PrimaryButton`, the whole width).
    private func doneButton(_ action: @escaping () -> Void) -> some View {
        PrimaryButton(title: onAdd != nil ? "Add Task" : "Done", theme: theme, rc: rc, fills: true, action: action)
    }

    /// Move: the week's other cards (1.3 step 3; Marcus's dealbreaker, and four other testers
    /// looked for it). Beside Done, so the options grow no taller.
    private func moveMenu(_ move: @escaping (UUID) -> Void) -> some View {
        Menu {
            Section(Theme.isRetro(theme) ? "MOVE_TO" : "Move to") {
                ForEach(moveTargets) { card in Button(card.name) { move(card.id) } }
            }
        } label: {
            // Done's font and the bordered style's own height, so the two stand level (its own
            // padding and 34pt minimum made it a size taller, the user, 2026-12-02).
            // Two cards and the arrows between them (the user's idea, 2026-12-02): a turning arrow
            // read as Repeat, and a folder as saving it somewhere. Not two squares alone: that's
            // the Duplicate mark. Filled in the accent, as the swipe's Move.
            // Retro: [MOVE] outlined, as [DONE] beside it (a filled capsule there, the review's C1).
            if Theme.isRetro(theme) {
                Label("[MOVE]", systemImage: "rectangle.2.swap")
                    .labelStyle(.titleOnly)
                    .font(.system(.headline, design: .monospaced))
                    .foregroundStyle(Theme.accent(theme, rc: rc))
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .overlay { RoundedRectangle(cornerRadius: 2).stroke(Theme.accent(theme, rc: rc), lineWidth: 1.5) }
                    .contentShape(Rectangle())
            } else {
                Label("Move", systemImage: "rectangle.2.swap")
                    .font(.headline)
                    .foregroundStyle(Theme.onAccent(theme))
            }
        }
        .menuStyle(.button)
        .modifier(MoveMenuStyle(theme: theme, rc: rc))
        .accessibilityLabel("Move to another card")
    }

    /// "Time", or the task's ("3:40 PM", a bell with an alert): opens `TaskTimePage`.
    private var timeButton: some View {
        let retro = Theme.isRetro(theme)
        let color = time == nil ? Theme.textSecondary(theme, rc: rc) : Theme.accent(theme, rc: rc)
        let shown = time.map { TaskTime.text($0) } ?? (retro ? "TIME" : "Time")
        return Button { isPickingTime = true } label: {
            HStack(spacing: 4) {
                Image(systemName: "clock")
                Text(shown)
                    .foregroundStyle(time == nil ? Theme.textSecondary(theme, rc: rc) : Theme.textPrimary(theme, rc: rc))
                if alertMinutesBefore != nil || alertAt != nil, time != nil { Image(systemName: "bell.fill") }
            }
            // Weekly's size and tap area beside it (the review's B5: caption text with no 44pt area).
            .font(retro ? .system(.subheadline, design: .monospaced).bold() : .subheadline.weight(.semibold))
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background {
                let shape = RoundedRectangle(cornerRadius: retro ? 2 : 7)
                shape.fill(time == nil ? Color.clear : color.opacity(0.18))
                shape.stroke(time == nil ? Theme.textTertiary(theme, rc: rc).opacity(0.4) : color, lineWidth: time == nil ? 1 : 1.5)
            }
            .contentShape(Rectangle())
            .touchTarget()
        }
        .buttonStyle(.plain)
        .accessibilityLabel(time.map { "Time: \(TaskTime.text($0)), \(TaskTime.alertWords(alertMinutesBefore, at: alertAt))" } ?? "Add a time")
    }

    /// Custom…'s first day: the day before the task's date while that's still to come, else
    /// tomorrow.
    static func customAlertDefault(date: DayKey?, today: DayKey?) -> DayKey? {
        guard let today else { return nil }
        if let date, date.adding(days: -1) > today { return date.adding(days: -1) }
        return today.adding(days: 1)
    }

    private var weeklyToggle: some View {
        let isOn = mode == .repeating || isEveryTwoWeeks
        let retro = Theme.isRetro(theme)
        let color = Theme.taskMode(.repeating, theme, rc: rc)
        let shape = RoundedRectangle(cornerRadius: retro ? 2 : 7)
        let dayName = repeatWeekday.map { Weekday.name($0, short: false) } ?? ""
        let shown = isEveryTwoWeeks ? (retro ? "2_WEEKS" : "2 Weeks") : (retro ? "WEEKLY" : "Weekly")
        return Menu {
            repeatChoice("Every Week", isChosen: mode == .repeating, action: repeatEveryWeek)
            if onSelectDate != nil, !isThisWeekOnlyCategory {
                repeatChoice("Every 2 Weeks", isChosen: isEveryTwoWeeks, action: repeatEveryTwoWeeks)
            }
            repeatChoice("Off", isChosen: !isOn, action: stopRepeating)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: TaskMode.repeating.symbol)
                    .foregroundStyle(isOn ? color : Theme.textSecondary(theme, rc: rc))
                Text(shown)
                    .foregroundStyle(isOn ? Theme.textPrimary(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
            }
            .font(retro ? .system(.subheadline, design: .monospaced).bold() : .subheadline.weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 14)
            .padding(.vertical, 5)
            .background {
                shape.fill(isOn ? color.opacity(0.18) : Color.clear)
                shape.stroke(isOn ? color : Theme.textTertiary(theme, rc: rc).opacity(0.4), lineWidth: isOn ? 1.5 : 1)
            }
            .contentShape(Rectangle())
            .touchTarget()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Repeat")
        .accessibilityValue(isEveryTwoWeeks ? "Every 2 weeks" : mode == .repeating ? "Every week" : "Off")
        .accessibilityHint("Brings it back every \(dayName), or every other \(dayName)")
    }

    /// A day picked; for a one-time or carry-over task with a date, the date goes.
    private func pickDay(_ day: Int?, _ select: (Int?) -> Void) {
        let clearsDate = dateIsTheDay
        select(day)
        if clearsDate { onSelectDate?(nil, false, nil, nil) }
    }

    private func dayButton(_ text: String, icon: String? = nil, label: String, isSelected: Bool,
                           action: @escaping () -> Void) -> some View {
        let accent = Theme.accent(theme, rc: rc)
        let shape = RoundedRectangle(cornerRadius: Theme.isRetro(theme) ? 2 : 8)
        return Button(action: action) {
            Group {
                if let icon {
                    Image(systemName: icon)
                } else {
                    Text(text)
                }
            }
                .font(Theme.isRetro(theme) ? .system(.subheadline, design: .monospaced) : .subheadline)
                .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background {
                    shape.fill(isSelected ? accent.opacity(0.18) : Color.clear)
                    shape.stroke(isSelected ? accent : Theme.textTertiary(theme, rc: rc).opacity(0.4), lineWidth: isSelected ? 1.5 : 1)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func selectType(_ option: TaskType) {
        guard option != type else { return }
        if confirmsLeavingGoal && type == .goal {
            pendingType = option
        } else {
            onSelectType(option)
        }
    }

    private func column<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            columnTitle(title)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// "Day", and in a later week which one ("Day · Next Week", "Day · Week of Dec 14"): after
    /// "Added to next week" the screen stays there, and a W picked next went into next week
    /// (the days study, 2026-11-22).
    private var dayTitle: String {
        guard let weekStart, let today, weekStart > today else { return "Day" }
        if weekStart <= today.adding(days: 7) { return "Day · Next Week" }
        let shown = weekStart.date(in: Calendar(identifier: .gregorian))
            .formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
        return "Day · Week of \(shown)"
    }

    private func columnTitle(_ title: String) -> some View {
        Text(Theme.isRetro(theme) ? "[\(title.uppercased())]" : title.uppercased())
            .font(Theme.isRetro(theme) ? .system(.caption, design: .monospaced).bold() : .caption.bold())
            .foregroundStyle(Theme.textSecondary(theme, rc: rc))
            .accessibilityAddTraits(.isHeader)
    }

    private func optionButton(_ label: String, symbol: String, color: Color, isSelected: Bool,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            OptionButtonLabel(title: label, symbol: symbol, color: color, isHighlighted: isSelected,
                              theme: theme, rc: rc, alignment: .leading)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        // Checkbox's checkmark icon would make it read "selected" when it isn't.
        .accessibilityRemoveTraits(isSelected ? [] : .isSelected)
    }
}

/// Move's menu button: filled in the accent beside Done; Retro's plain, its words outlined.
private struct MoveMenuStyle: ViewModifier {
    let theme: AppearanceMode
    let rc: RetroColor

    func body(content: Content) -> some View {
        if Theme.isRetro(theme) {
            content.buttonStyle(.plain)
        } else {
            content.buttonStyle(.borderedProminent).tint(Theme.accent(theme, rc: rc))
        }
    }
}

// MARK: - Option Button Label

/// The look of the picker's option buttons: a colored icon and label in a rounded box,
/// tinted and outlined in the color when highlighted. Also used for the goal editor's
/// Delete and Save Goal so they match.
struct OptionButtonLabel: View {
    let title: String
    let symbol: String
    let color: Color
    let isHighlighted: Bool
    let theme: AppearanceMode
    let rc: RetroColor
    var alignment: HorizontalAlignment = .center
    var isEnabled = true
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// The icon's column grows with the text: a fixed 22pt let the symbols spill over their
    /// rows' borders at the largest sizes (the 2026-11-15 review).
    @ScaledMetric(relativeTo: .body) private var iconWidth: CGFloat = 22

    var body: some View {
        HStack(spacing: 8) {
            if alignment == .center { Spacer(minLength: 0) }
            Image(systemName: symbol)
                .foregroundStyle(isEnabled ? color : Theme.textTertiary(theme, rc: rc))
                .frame(width: iconWidth)
            Text(title)
                .foregroundStyle(isEnabled ? Theme.textPrimary(theme, rc: rc) : Theme.textTertiary(theme, rc: rc))
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
        .font(Theme.isRetro(theme) ? .system(.subheadline, design: .monospaced) : .subheadline)
        .padding(.horizontal, 10)
        .frame(minHeight: 44)
        .background {
            let shape = RoundedRectangle(cornerRadius: Theme.isRetro(theme) ? 2 : 10)
            let highlighted = isHighlighted && isEnabled
            shape.fill(highlighted ? color.opacity(0.18) : Color.clear)
            shape.stroke(highlighted ? color : Theme.textTertiary(theme, rc: rc).opacity(0.4), lineWidth: highlighted ? 1.5 : 1)
        }
        .contentShape(Rectangle())
    }
}


/// A task's time of day and its alert, in place of its options (as the calendar is) until Set or
/// Cancel (1.3 step 5). A new time alerts at the time; "No alert" is a choice.
struct TaskTimePage: View {
    let time: Int?
    let alertMinutesBefore: Int?
    /// Custom…'s date and time (`ChecklistTask.alertAt`).
    var alertAt: AlertMoment? = nil
    /// The task has a day or a date: 1 Day Before is offered; a date (not a week's): 1 Week
    /// Before too (the user, 2026-12-08).
    var hasDay = false
    var hasDate = false
    /// Custom…'s first day (`TaskOptionsPicker.customAlertDefault`).
    var customDefault: DayKey? = nil
    let theme: AppearanceMode
    let rc: RetroColor
    let onSet: (Int?, Int?, AlertMoment?) -> Void
    let onCancel: () -> Void
    @State private var picked = Date()
    @State private var alert: Int? = 0
    @State private var customDate = Date()
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The Alert menu's tag for Custom….
    private static let custom = -1
    /// Days are Gregorian, in the phone's zone, as the store's (`Calendar.weekDates`).
    private static let calendar = Calendar.weekDates()

    private var design: Font.Design { Theme.isRetro(theme) ? .monospaced : .default }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // The date page's title (`ExpiryPicker.header`): semibold, in the text color.
            Text(Theme.isRetro(theme) ? "> TIME" : "Time")
                .font(.system(.headline, design: design))
                .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                .accessibilityAddTraits(.isHeader)
            // The wheel's own width is 320pt, wider than the popup on a 6.3" phone: it pushed the
            // page past the popup's edges ("ime", the review's A1). Kept to the page's width, its
            // columns centered.
            DatePicker("Time", selection: $picked, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .frame(width: Self.wheelWidth, height: 150)
                .clipped()
                .frame(maxWidth: .infinity)
            // Under its title at accessibility sizes: beside it, "At the time" broke over three
            // lines.
            let stacks = dynamicTypeSize.isAccessibilitySize
            (stacks ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout())) {
                Text("Alert")
                    .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                if !stacks { Spacer(minLength: 8) }
                Picker("Alert", selection: $alert) {
                    Text("None").tag(Int?.none)
                    ForEach(TaskTime.alertChoices, id: \.self) { Text(TaskTime.alertWords($0)).tag(Int?($0)) }
                    // A day or a week before its day or date (1.3, the user, 2026-12-08), and a
                    // date and time of its own; any of them in place of Settings' reminder.
                    if hasDay || alert == TaskTime.dayBefore {
                        Text(TaskTime.alertWords(TaskTime.dayBefore)).tag(Int?(TaskTime.dayBefore))
                    }
                    if hasDate || alert == TaskTime.weekBefore {
                        Text(TaskTime.alertWords(TaskTime.weekBefore)).tag(Int?(TaskTime.weekBefore))
                    }
                    Text("Custom…").tag(Int?(Self.custom))
                }
                .pickerStyle(.menu)
            }
            .font(.system(.body, design: design))
            if alert == Self.custom {
                // Compact: a date and a time that open their own pickers, so the page grows by
                // one line.
                DatePicker("On", selection: $customDate, displayedComponents: [.date, .hourAndMinute])
                    .datePickerStyle(.compact)
                    .font(.system(.body, design: design))
                    .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                    .environment(\.calendar, Self.calendar)
                    .accessibilityLabel("Alert on")
            }
            Text(summary)
                .font(.system(.caption, design: design))
                .foregroundStyle(Theme.textSecondary(theme, rc: rc))
            // One row where it fits; else Set the whole width over the others, else each on a
            // line ("Ti/m/e" and "Can…" at Accessibility L, "[CANCE…" in Retro at the default
            // size: the switcher study 2026-12-07).
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) {
                    removeButton
                    Spacer(minLength: 0)
                    CancelButton(theme: theme, rc: rc, action: onCancel)
                    setButton(fills: false)
                }
                VStack(spacing: 8) {
                    setButton(fills: true)
                    HStack(spacing: 16) {
                        removeButton
                        Spacer(minLength: 0)
                        CancelButton(theme: theme, rc: rc, action: onCancel)
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    setButton(fills: true)
                    CancelButton(theme: theme, rc: rc, action: onCancel)
                    removeButton
                }
            }
        }
        .padding(14)
        .frame(width: Self.wheelWidth + 28)
        .tint(Theme.accent(theme, rc: rc))
        .onAppear {
            let minutes = time ?? 9 * 60
            picked = Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
            alert = time == nil ? 0 : alertAt != nil ? Self.custom : alertMinutesBefore
            let calendar = Self.calendar
            if let alertAt {
                customDate = calendar.date(bySettingHour: alertAt.minute / 60, minute: alertAt.minute % 60, second: 0,
                                           of: alertAt.day.date(in: calendar)) ?? Date()
            } else if let customDefault {
                customDate = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0,
                                           of: customDefault.date(in: calendar)) ?? Date()
            }
        }
    }

    /// The page's width less its padding: the options' least (300).
    static let wheelWidth: CGFloat = 272

    @ViewBuilder
    private var removeButton: some View {
        if time != nil {
            Button(role: .destructive) { onSet(nil, nil, nil) } label: { Label("Time", systemImage: "xmark") }
                .font(.system(.body, design: design))
                .foregroundStyle(Theme.destructive(theme))
                .lineLimit(1)
                .frame(minHeight: 44)
                .accessibilityLabel("Remove time")
        }
    }

    private func setButton(fills: Bool) -> some View {
        PrimaryButton(title: "Set", theme: theme, rc: rc, fills: fills) {
            onSet(TaskTime.minutes(of: picked), alert == Self.custom ? nil : alert, alert == Self.custom ? customMoment : nil)
        }
    }

    private var customMoment: AlertMoment {
        AlertMoment(day: DayKey(customDate, in: Self.calendar), minute: TaskTime.minutes(of: customDate, calendar: Self.calendar))
    }

    /// "Alert at 3:10 PM", "Alert the day before at 3:10 PM", "Alert Sat, Mar 7, 6:00 PM", "No alert".
    private var summary: String {
        guard let alert else { return "No alert" }
        let time = TaskTime.text(TaskTime.minutes(of: picked))
        switch alert {
        case Self.custom: return "Alert \(TaskTime.text(customMoment, calendar: Self.calendar))"
        case TaskTime.dayBefore: return "Alert the day before at \(time)"
        case TaskTime.weekBefore: return "Alert a week before at \(time)"
        default:
            let at = TaskTime.minutes(of: picked) - alert
            return "Alert at \(TaskTime.text((at + 1440) % 1440))"
        }
    }
}
