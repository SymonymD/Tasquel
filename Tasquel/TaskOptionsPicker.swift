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
    /// A Day goal's planned days (`ChecklistTask.goalWeekdays`, set in its goal settings): with
    /// no day of its own, they're its days, and the Day row shows them (Jordan, the switcher study
    /// of 2026-12-12, saw "Any" for a swim on "Mon, Wed").
    var planDays: [Int]? = nil
    /// With `planDays`, the Day row changes them (the study of 2026-12-13: it showed "Mon, Wed"
    /// and couldn't change them): a weekday tapped goes into the plan or out of it, one always
    /// staying; Any takes the plan away (nil: as many days, any of them). Given the days sorted;
    /// saved as the goal settings save Pick Days (`setGoalStep(…weekdays:)`, whose day count
    /// follows them). Nil: the Day row picks the task's day, as for any task.
    var onSelectPlanDays: (([Int]?) -> Void)? = nil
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
    /// Date Reminders is on in Settings (a dated task gets one), the task's reminders are
    /// switched off, and the switch beside Reminder (`onRemindersOff`; nil, no switch: the add row).
    var datesRemind = false
    var remindersOff = false
    var onRemindersOff: ((Bool) -> Void)? = nil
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
    /// The Time page opened from Reminder: with its Alert (Time's own has none).
    @State private var picksReminder = false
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
    /// The floating bottom bar's height (0 while the keyboard is up), for `TaskPopoverPlacement`.
    @Environment(\.cardGridBottomBar) private var bottomBar

    var body: some View {
        Group {
            if isPickingTime, let onSelectTime {
                TaskTimePage(time: time, alertMinutesBefore: alertMinutesBefore, alertAt: alertAt,
                             hasDay: day != nil || (date != nil && !dateIsWeek), hasDate: date != nil && !dateIsWeek,
                             customDay: customAlertDay, today: today, showsAlert: picksReminder,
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
                    // A deadline is "Due", any other date "On" (A3, the switcher study of
                    // 2026-12-12: "Until" over an appointment's date read wrong to Linda, Rosa and
                    // Theo; it was "Until" for every date).
                    title: mode == .carryOver && !isThisWeekOnlyCategory ? "Due" : "On",
                    noteFor: {
                        Self.thisWeekOnlyNote(for: $0, weekStart: weekStart, isThisWeekOnly: isThisWeekOnlyCategory)
                            ?? Self.datesWeekNote(for: $0, weekStart: weekStart, mode: mode)
                    },
                    asksRepeatAfter: asksRepeatAfter,
                    onRepeatUntil: { day, week in
                        onRepeatUntil?(day, week)
                        finishDate()
                    },
                    // Reminder is the options' own row, one place for it (2026-12-13).
                    reminder: nil,
                    isRepeating: mode == .repeating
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
        // Clear of the bottom bar (the switcher study of 2026-12-12).
        // From a day mark, above or below it, never beside (`aboveOrBelow`).
        .background { TaskPopoverPlacement(bottomClearance: bottomBar, aboveOrBelow: whenOnly).allowsHitTesting(false) }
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
            // No "Day" over the days (the user, 2026-12-13: "Drop the word 'Day'"); a later week
            // still says which ("Next Week": after "Added to next week" a W picked next went into
            // next week, the days study, 2026-11-22), and Repeat Weekly is on that line.
            if weekTitle != nil || offersWeekly {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        if let weekTitle { columnTitle(weekTitle) }
                        Spacer(minLength: 0)
                        if offersWeekly { weeklyToggle }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        if let weekTitle { columnTitle(weekTitle) }
                        if offersWeekly { weeklyToggle }
                    }
                }
            }
            let count = (dynamicTypeSize.isAccessibilitySize ? 4 : 8) + (onSelectDate != nil && !dynamicTypeSize.isAccessibilitySize ? 1 : 0)
            let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: count)
            LazyVGrid(columns: columns, spacing: 4) {
                dayButton(Theme.isRetro(theme) ? "ANY" : "Any", label: "Any day", isSelected: shownDays.isEmpty && !dateIsTheDay) {
                    if editsPlan { onSelectPlanDays?(nil) } else { pickDay(nil, select) }
                }
                .accessibilityHint(editsPlan ? "Takes its days away: as many days, any of them" : "")
                ForEach(Weekday.ordered(firstWeekday: firstWeekday), id: \.self) { weekday in
                    let isOn = shownDays.contains(weekday)
                    dayButton(Weekday.letter(weekday), label: Weekday.name(weekday, short: false),
                              isSelected: isOn) {
                        if editsPlan { togglePlanDay(weekday) } else { pickDay(weekday, select) }
                    }
                    // Said with the plan: which days are in it, and what a tap does.
                    .accessibilityValue(editsPlan ? (isOn ? "One of its days" : "Not one of its days") : "")
                    .accessibilityHint(!editsPlan ? "" : !isOn ? "Adds it to the goal's days"
                                       : shownDays.count > 1 ? "Takes it off the goal's days" : "Its only day: add another before taking it off")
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
            // Reminder at the left and Time at the right, under the days and the calendar (the
            // user, 2026-12-13: Time was on the title's line). Stacked where they don't fit.
            if onSelectTime != nil {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        reminderButton
                        remindersSwitch
                        Spacer(minLength: 0)
                        timeButton
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) { reminderButton; remindersSwitch }
                        timeButton
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The days the Day row shows picked: none with a date that's the day (the calendar is
    /// picked), else the task's day, else a Day goal's planned days; none is Any.
    private var shownDays: [Int] {
        guard !dateIsTheDay else { return [] }
        if editsPlan, let planDays { return planDays }
        return day.map { [$0] } ?? planDays ?? []
    }

    /// The Day row changes a Day goal's planned days (`onSelectPlanDays`), not the task's day:
    /// a goal with days planned whose date isn't its day.
    private var editsPlan: Bool {
        onSelectPlanDays != nil && planDays?.isEmpty == false && !dateIsTheDay && pastWeekNote == nil
    }

    /// A weekday into the plan, or out of it while another day stays (as the goal settings'
    /// day toggles: at least one).
    private func togglePlanDay(_ weekday: Int) {
        guard let onSelectPlanDays, var days = planDays.map(Set.init) else { return }
        if days.contains(weekday) {
            guard days.count > 1 else {
                AccessibilityNotification.Announcement("\(Weekday.name(weekday, short: false)) is its only day").post()
                return
            }
            days.remove(weekday)
        } else {
            days.insert(weekday)
        }
        onSelectPlanDays(days.sorted())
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

    /// "Time", or the task's ("3:40 PM"): opens `TaskTimePage` for the time alone. A fifth wider
    /// than its words (the user, 2026-12-13).
    private var timeButton: some View {
        let retro = Theme.isRetro(theme)
        return Button {
            picksReminder = false
            isPickingTime = true
        } label: {
            whenChip(icon: "clock", words: time.map { TaskTime.text($0) } ?? (retro ? "TIME" : "Time"), isOn: time != nil, widens: true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(time.map { "Time: \(TaskTime.text($0)), \(TaskTime.alertWords(alertMinutesBefore, at: alertAt))" } ?? "Add a time")
    }

    /// Whether the task has a day, a date or a time, which a reminder needs.
    private var hasWhen: Bool { day != nil || date != nil || time != nil }

    /// The task has an alert of its own (a time and one before it, or Custom…'s moment).
    private var hasReminder: Bool { time != nil && (alertMinutesBefore != nil || alertAt != nil) }

    /// Something will notify for the task: its own alert, or a date reminder.
    private var anyReminder: Bool { hasReminder || (datesRemind && date != nil) }

    /// On or off for the task's reminders, beside Reminder while it has one (JB, 2026-12-13:
    /// "an on/off toggle next to it to shut it off").
    @ViewBuilder
    private var remindersSwitch: some View {
        if let onRemindersOff, anyReminder {
            Toggle("Reminders", isOn: Binding(get: { !remindersOff }, set: { onRemindersOff(!$0) }))
                .labelsHidden()
                .tint(Theme.expirySet(theme, rc: rc))
                // Its own width, a size smaller: unsized it took the row's room, and Time went under it.
                .fixedSize()
                .scaleEffect(0.8)
                .frame(width: 42)
                .accessibilityLabel("Reminders for this task")
        }
    }

    /// Reminder, at the row's left (the user, 2026-12-13): the Time page with its Alert, so a time
    /// goes with it; greyed until the task has a day, a date or a time.
    private var reminderButton: some View {
        let retro = Theme.isRetro(theme)
        return Button {
            picksReminder = true
            isPickingTime = true
        } label: {
            whenChip(icon: anyReminder && !remindersOff ? "bell.fill" : "bell", words: retro ? "REMINDER" : "Reminder",
                     isOn: anyReminder && !remindersOff, widens: false, green: true)
        }
        .buttonStyle(.plain)
        .disabled(!hasWhen)
        .opacity(hasWhen ? 1 : 0.45)
        .accessibilityLabel("Reminder")
        .accessibilityValue(remindersOff && anyReminder ? "Off" : hasReminder ? TaskTime.alertWords(alertMinutesBefore, at: alertAt)
                            : anyReminder ? "Date reminder" : "None")
        .accessibilityHint(hasWhen ? "Sets an alert" : "Pick a day, a date or a time first")
    }

    /// Time's and Reminder's face: an icon and words, outlined, tinted while set; Weekly's size
    /// and tap area (the review's B5: caption text with no 44pt area).
    private func whenChip(icon: String, words: String, isOn: Bool, widens: Bool, green: Bool = false) -> some View {
        let retro = Theme.isRetro(theme)
        // Reminder on is green, the app's "set" color (JB, 2026-12-13: it looked inactive).
        let color = isOn ? (green ? Theme.expirySet(theme, rc: rc) : Theme.accent(theme, rc: rc)) : Theme.textSecondary(theme, rc: rc)
        let shape = RoundedRectangle(cornerRadius: retro ? 2 : 7)
        return WiderBy(factor: widens ? 1.2 : 1) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                Text(words)
                    .foregroundStyle(isOn ? Theme.textPrimary(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
            }
            .font(retro ? .system(.subheadline, design: .monospaced).bold() : .subheadline.weight(.semibold))
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 10).padding(.vertical, 5)
        }
        .background {
            shape.fill(isOn ? color.opacity(0.18) : Color.clear)
            shape.stroke(isOn ? color : Theme.textTertiary(theme, rc: rc).opacity(0.4), lineWidth: isOn ? 1.5 : 1)
        }
        .contentShape(Rectangle())
        .touchTarget()
    }

    /// Custom…'s first moment, never after the task's own date and time (Theo, the switcher study
    /// of 2026-12-12: a Dec 20 7 AM shift, on Dec 20, offered Dec 21, 7 AM): the day before at the
    /// task's time while that's still to come; else today an hour before it, while that is; else
    /// the next quarter hour, at most the task's own time while that's to come. `date`: the task's
    /// day (`customAlertDay`), nil for today; `time`, `minute`: minutes after midnight, the task's
    /// and now's.
    static func customAlertDefault(date: DayKey?, time: Int, today: DayKey, minute: Int) -> AlertMoment {
        let day = date ?? today
        func isAhead(_ moment: AlertMoment) -> Bool { moment.day > today || (moment.day == today && moment.minute > minute) }
        let dayBefore = AlertMoment(day: day.adding(days: -1), minute: time)
        if isAhead(dayBefore) { return dayBefore }
        let hourBefore = AlertMoment(day: today, minute: time - 60)
        if time >= 60, isAhead(hourBefore) { return hourBefore }
        let quarter = (minute / 15 + 1) * 15
        let next = quarter < 1440 ? AlertMoment(day: today, minute: quarter) : AlertMoment(day: today.adding(days: 1), minute: quarter - 1440)
        let task = AlertMoment(day: day, minute: time)
        let nextIsAfterTask = next.day > task.day || (next.day == task.day && next.minute > task.minute)
        return isAhead(task) && nextIsAfterTask ? task : next
    }

    /// The task's own day, for Custom…: its date (not a whole week's), else its day in its week.
    private var customAlertDay: DayKey? {
        if let date, !dateIsWeek { return date }
        guard let day, let weekStart else { return nil }
        return weekStart.adding(days: Weekday.offset(day, firstWeekday: firstWeekday))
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

    /// A day picked. For a one-time or carry-over task with a date, the date is its day: a
    /// weekday moves a date that repeats to that day, keeping the repeat (`dateMoved`), through
    /// the calendar's own call; Any, or a date that doesn't repeat, and the date goes.
    private func pickDay(_ day: Int?, _ select: (Int?) -> Void) {
        if dateIsTheDay, !dateIsWeek, let day, let date,
           let moved = Self.dateMoved(date, repeats: dateRepeat, week: dateRepeatWeek, to: day,
                                      firstWeekday: firstWeekday, today: today) {
            onSelectDate?(moved.day, false, dateRepeat, moved.week)
            return
        }
        let clearsDate = dateIsTheDay
        select(day)
        if clearsDate { onSelectDate?(nil, false, nil, nil) }
    }

    /// A weekday picked for a date that repeats (Marcus, the switcher study of 2026-12-12: F
    /// ended "every 2 weeks" without a word): that day in the date's own week, or the next such
    /// day once it has gone by, with the place in the month Every Month on its weekday keeps as
    /// the calendar's does (`DateRepeat.week(following:to:)`; the other kinds keep theirs, a
    /// count for every N). Nil for a date that doesn't repeat.
    static func dateMoved(_ date: DayKey, repeats: DateRepeat?, week: Int?, to weekday: Int, firstWeekday: Int,
                          today: DayKey?) -> (day: DayKey, week: Int?)? {
        guard let repeats, (1...7).contains(weekday) else { return nil }
        let calendar = Calendar.weekDates()
        let dateWeekday = calendar.component(.weekday, from: date.date(in: calendar))
        let weekStart = date.adding(days: -Weekday.offset(dateWeekday, firstWeekday: firstWeekday))
        var day = weekStart.adding(days: Weekday.offset(weekday, firstWeekday: firstWeekday))
        if let today { while day < today { day = day.adding(days: 7) } }
        return (day, repeats == .monthlyWeekday ? DateRepeat.week(following: week, to: day) : week)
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

    /// In a later week, which one ("Next Week", "Week of Dec 14"): after "Added to next week"
    /// the screen stays there, and a W picked next went into next week (the days study,
    /// 2026-11-22). Nil in this week: no "Day" (the user, 2026-12-13).
    private var weekTitle: String? {
        guard let weekStart, let today, weekStart > today else { return nil }
        if weekStart <= today.adding(days: 7) { return "Next Week" }
        let shown = weekStart.date(in: Calendar(identifier: .gregorian))
            .formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
        return "Week of \(shown)"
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
    /// The task's own day (its date, else its day in its week; nil, today) and today, for
    /// Custom…'s first moment (`TaskOptionsPicker.customAlertDefault`).
    var customDay: DayKey? = nil
    var today: DayKey? = nil
    /// Reminder's page: its wheel is when the alert comes, and its Alert how long before the
    /// task's time, each moving the other; the task's time stays (the user, 2026-12-13: a 12 PM
    /// task, 10:30 on the wheel and then 1 Hour Before, "have the picker change to 11am"; the
    /// wheel was the task's time, so 10:30 moved the task). With no time yet its wheel is the
    /// task's time, as Time's. Time's page (false) is the time alone, keeping the alert the task
    /// has, none for a new time.
    var showsAlert = true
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
            Text(Theme.isRetro(theme) ? (showsAlert ? "> REMINDER" : "> TIME") : (showsAlert ? "Reminder" : "Time"))
                .font(.system(.headline, design: design))
                .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                .accessibilityAddTraits(.isHeader)
            // The wheel's own width is 320pt, wider than the popup on a 6.3" phone: it pushed the
            // page past the popup's edges ("ime", the review's A1). Kept to the page's width, its
            // columns centered.
            if showsWheel {
                if showsAlert {
                    Text(wheelIsAlert ? "Alert at" : "Time")
                        .font(.system(.subheadline, design: design))
                        .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                }
                DatePicker(wheelIsAlert ? "Alert at" : "Time", selection: $picked, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .frame(width: Self.wheelWidth, height: 150)
                    .clipped()
                    .frame(maxWidth: .infinity)
            }
            // Under its title at accessibility sizes: beside it, "At the time" broke over three
            // lines.
            let stacks = dynamicTypeSize.isAccessibilitySize
            if showsAlert { (stacks ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout())) {
                Text("Alert")
                    .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                if !stacks { Spacer(minLength: 8) }
                // A lead picked moves the wheel to its moment; only a pick does (moved on every
                // change of the alert, the wheel's own turn was set back to a moment it spun past).
                Picker("Alert", selection: Binding(get: { shownAlert }, set: { alert = $0; moveWheel(to: $0) })) {
                    Text("None").tag(Int?.none)
                    ForEach(TaskTime.alertChoices, id: \.self) { Text(TaskTime.alertWords($0)).tag(Int?($0)) }
                    // A lead turned on the wheel ("1 hr 30 min before").
                    if let lead = shownAlert, lead >= 0, !TaskTime.alertChoices.contains(lead), lead != TaskTime.dayBefore,
                       lead != TaskTime.weekBefore {
                        Text(TaskTime.alertWords(lead)).tag(Int?(lead))
                    }
                    // A day or a week before its day or date (1.3, the user, 2026-12-08), and a
                    // date and time of its own; any of them in place of Settings' reminder.
                    if hasDay || alert == TaskTime.dayBefore {
                        Text(TaskTime.alertWords(TaskTime.dayBefore)).tag(Int?(TaskTime.dayBefore))
                    }
                    if hasDate || alert == TaskTime.weekBefore {
                        Text(TaskTime.alertWords(TaskTime.weekBefore)).tag(Int?(TaskTime.weekBefore))
                    }
                    // Any day: every day by its time, so only times within a day (the user,
                    // 2026-12-13), no moment of its own.
                    if hasDay || hasDate || alert == Self.custom { Text("Custom…").tag(Int?(Self.custom)) }
                }
                .pickerStyle(.menu)
            }
            .font(.system(.body, design: design)) }
            if showsAlert, alert == Self.custom {
                // Compact: a date and a time that open their own pickers, so the page grows by
                // one line.
                DatePicker("On", selection: $customDate, displayedComponents: [.date, .hourAndMinute])
                    .datePickerStyle(.compact)
                    .font(.system(.body, design: design))
                    .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                    .environment(\.calendar, Self.calendar)
                    .accessibilityLabel("Alert on")
            }
            if showsAlert {
                Text(summary)
                    .font(.system(.caption, design: design))
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
            }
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
            // Reminder starts at the time where there's no alert yet; Time keeps what there is,
            // none for a new time.
            let had = time == nil ? nil : alertAt != nil ? Self.custom : alertMinutesBefore
            alert = showsAlert ? had ?? 0 : had
            if showsAlert, let time, let lead = alert, lead >= 0 { picked = Self.wheelDate(time - lead % 1440) }
            customDate = Self.date(of: alertAt ?? customDefault(time: minutes))
        }
        // Picked, Custom… opens on its first moment for the time on the wheel now (unless the task
        // has a moment of its own).
        .onChange(of: alert) { _, new in
            if new == Self.custom, alertAt == nil { customDate = Self.date(of: customDefault(time: taskTime)) }
        }
    }

    /// The alert as shown and saved: on Reminder's page of a task with a time, worked out from
    /// the wheel each time, never stored as it turns (stored, the redraw it made came as the
    /// wheel settled and set it back to a moment it had spun past: 7:30 on the wheel, 7:28 for
    /// the alert). A day or more before keeps the menu's day (1 Day Before at 10:30 for a 12 PM
    /// task is 1 day 1 hr 30 min before); within a day, the last such time before the task's
    /// (10:30 is 1 hr 30 min before; 1 PM the day before).
    private var shownAlert: Int? {
        guard wheelIsAlert, let time, let lead = alert else { return alert }
        let wheel = TaskTime.minutes(of: picked)
        return lead >= TaskTime.dayBefore
            ? Self.daysBefore(lead, time: time) * 1440 + time - wheel
            : ((time - wheel) % 1440 + 1440) % 1440
    }

    /// A lead picked from the menu: the wheel to its moment, on Reminder's page of a task with a
    /// time.
    private func moveWheel(to lead: Int?) {
        guard showsAlert, let time, let lead, lead >= 0 else { return }
        let moment = Self.wheelDate(time - lead % 1440)
        if TaskTime.minutes(of: moment) != TaskTime.minutes(of: picked) { picked = moment }
    }

    /// Reminder's wheel is the alert's time: the task has a time and an alert of minutes before
    /// it. Else it's the task's time (none yet), or hidden (None, Custom…).
    private var wheelIsAlert: Bool { showsAlert && time != nil && (alert ?? -1) >= 0 }

    /// Whether the wheel shows: not on Reminder's page with None or Custom… on a task that has a
    /// time (Custom…'s date and time are under the menu; None has no alert to turn).
    private var showsWheel: Bool { !(showsAlert && time != nil && !wheelIsAlert) }

    /// The task's time as Set leaves it: Time's page, the wheel; Reminder's, the task's own, else
    /// (none yet) the wheel.
    private var taskTime: Int { (showsAlert ? time : nil) ?? TaskTime.minutes(of: picked) }

    /// How many days before the task's day an alert `lead` minutes before `time` comes: 0 the
    /// same day.
    private static func daysBefore(_ lead: Int, time: Int) -> Int {
        let offset = time - lead
        return offset >= 0 ? 0 : (-offset + 1439) / 1440
    }

    /// Today at `minutes` after midnight (any number, wrapped into the day), for the wheel.
    private static func wheelDate(_ minutes: Int) -> Date {
        let m = (minutes % 1440 + 1440) % 1440
        return Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: Date()) ?? Date()
    }

    /// Custom…'s first moment for a task at `time` (`TaskOptionsPicker.customAlertDefault`).
    private func customDefault(time: Int) -> AlertMoment {
        let now = Date()
        return TaskOptionsPicker.customAlertDefault(date: customDay, time: time, today: today ?? DayKey(now, in: Self.calendar),
                                                    minute: TaskTime.minutes(of: now, calendar: Self.calendar))
    }

    private static func date(of moment: AlertMoment) -> Date {
        calendar.date(bySettingHour: moment.minute / 60, minute: moment.minute % 60, second: 0, of: moment.day.date(in: calendar)) ?? Date()
    }

    /// The page's width less its padding: the options' least (300).
    static let wheelWidth: CGFloat = 272

    @ViewBuilder
    private var removeButton: some View {
        if showsAlert {
            // Reminder's: the alert goes, the time stays.
            if time != nil, alertMinutesBefore != nil || alertAt != nil {
                Button(role: .destructive) { onSet(time, nil, nil) } label: { Label("Reminder", systemImage: "xmark") }
                    .font(.system(.body, design: design))
                    .foregroundStyle(Theme.destructive(theme))
                    .lineLimit(1)
                    .frame(minHeight: 44)
                    .accessibilityLabel("Remove reminder")
            }
        } else if time != nil {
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
            // Time's page keeps a Custom… moment as it was.
            let custom = alert == Self.custom ? (showsAlert ? customMoment : alertAt) : nil
            // Reminder's None on a task with no time sets nothing.
            if showsAlert, time == nil, alert == nil { onCancel(); return }
            onSet(taskTime, alert == Self.custom ? nil : shownAlert, custom)
        }
    }

    private var customMoment: AlertMoment {
        AlertMoment(day: DayKey(customDate, in: Self.calendar), minute: TaskTime.minutes(of: customDate, calendar: Self.calendar))
    }

    /// "Alert at 3:10 PM", "Alert the day before at 3:10 PM", "Alert Sat, Mar 7, 6:00 PM", "No alert".
    private var summary: String {
        guard let alert = shownAlert else { return "No alert" }
        if alert == Self.custom { return "Alert \(TaskTime.text(customMoment, calendar: Self.calendar))" }
        let task = taskTime
        let at = ((task - alert) % 1440 + 1440) % 1440
        let shown = TaskTime.text(at)
        let days = Self.daysBefore(alert, time: task)
        guard hasDay || hasDate else {
            // Any day: every day until it's done; today's moment gone by, from tomorrow (the
            // user, 2026-12-13: 12 PM set at 11:33 AM, an hour before, first alerts tomorrow at 11).
            let now = TaskTime.minutes(of: Date(), calendar: Self.calendar)
            return days == 0 && at <= now ? "Alert every day at \(shown), from tomorrow" : "Alert every day at \(shown)"
        }
        switch days {
        case 0: return "Alert at \(shown)"
        case 1: return "Alert the day before at \(shown)"
        case 7: return "Alert a week before at \(shown)"
        default: return "Alert \(days) days before at \(shown)"
        }
    }
}

/// Lays out its content a factor wider than it asks for, centered (Time's chip, a fifth wider,
/// the user, 2026-12-13), within what it's offered.
struct WiderBy: Layout {
    let factor: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let content = subviews.first else { return .zero }
        let size = content.sizeThatFits(ProposedViewSize(width: proposal.width.map { $0 / factor }, height: proposal.height))
        return CGSize(width: size.width * factor, height: size.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center,
                              proposal: ProposedViewSize(width: bounds.width / factor, height: bounds.height))
    }
}
