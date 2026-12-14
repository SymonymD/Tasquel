import SwiftUI

/// The calendar's popover in a card's edit mode, and the type and mode popup's Date page: a
/// small month calendar for a task's last day, picked as a date or as a whole week (that
/// week's last day), from `earliest` on. Set saves it; Cancel, or a tap outside, leaves
/// things as they were; Remove (once one is set) takes it away. `title` heads it: "Expires"
/// at the edit mode's calendar, "Until" in the popup. A date (not a week) can repeat Every Month or Every
/// Year (1.2 step 4, `DateRepeat`), picked under the summary: Every Month by the date ("on the
/// 12th") or on its weekday ("on the 2nd Saturday", 2026-12-10), with Hide Until under them.
struct ExpiryPicker: View {
    /// Hide Until in the Repeat menu (the design, 2026-12-10: "for changing it later"; the
    /// task's line asks it first, `ChecklistTask.asksHideUntil`): the task's choice, checked
    /// (the kind's default while none is saved). A pick goes to `onSet` once the date is saved,
    /// which answers it only where it changes something (`TaskRowCard.pickHideUntil`,
    /// `ChecklistTask.calendarPickAnswers`). Nil: not offered (a new task, whose line asks once
    /// it's added; a One-Time task, whose dates each go into their own week).
    struct HideUntil {
        /// The task's `dateRepeatShows`; nil, the kind's default.
        let shows: RepeatShows?
        /// Its line asks now (`asksHideUntil`): a pick here answers it, even the default.
        let isAsked: Bool
        /// The pick, and whether the repeat changed in the same Set (an answer then, whatever
        /// it is: the final review, 2026-12-10).
        let onSet: (_ shows: RepeatShows, _ repeatChanged: Bool) -> Void
    }

    /// One of the Repeat menu's items: a kind, and for Every Month on its weekday, its place.
    private enum RepeatItem: Hashable {
        /// Every Week: every 7 days (`.everyDays` with 7; the user, 2026-12-13: a Repeating task
        /// dated next week came back that week, then never; "add a 'Weekly' option").
        case never, everyWeek, everyTwoWeeks, monthly, weekday(Int), yearly
        /// Every N Days or Every N Months with its number: only for a task that has it (Smart
        /// Add's "every 40 days"; the menu has no way to type one).
        case every(DateRepeat, Int)
    }

    /// The task's time and alert, for the calendar's Reminder (the user, 2026-12-09: tapping a
    /// date under a task, "that's where I was expecting to see a 'Reminder' option"). Reminder
    /// opens the options' Time page in the calendar's place; its Set brings the calendar back as
    /// it was, the day picked still picked, and the calendar's Set saves them all, Cancel none
    /// (saved at once, the calendar's Set stayed grey with the date unchanged: "can't set it").
    struct Reminder {
        let time: Int?
        let alertMinutesBefore: Int?
        let alertAt: AlertMoment?
        /// The task has a weekday of its own (1 Day Before needs a day or a date).
        let hasDay: Bool
        let onSet: (_ time: Int?, _ alertMinutesBefore: Int?, _ alertAt: AlertMoment?) -> Void
        /// Date Reminders is on in Settings; the task's reminders are off; the switch beside
        /// Reminder (`ChecklistTask.remindersOff`; nil, none).
        var datesRemind = false
        var isOff = false
        var onOff: ((Bool) -> Void)? = nil
    }

    let taskTitle: String
    /// The expiration the task has now, if any.
    let current: DayKey?
    let currentIsWeek: Bool
    /// The date's repeat now, if any.
    let currentRepeat: DateRepeat?
    /// Its place in the month for Every Month on its weekday (`dateRepeatWeek`); nil, the date's own.
    let currentRepeatWeek: Int?
    /// The day of the month it repeats on (`dateRepeatDay`), where that isn't its date's: the
    /// 31st's November date is the 30th (`monthlyItemLabel`).
    let currentRepeatDay: Int?
    let hideUntil: HideUntil?
    /// The task is Repeating: a first date starts on Every Week, and Every Week has Hide Until's
    /// Week Of (the user, 2026-12-13).
    let isRepeating: Bool
    /// Whether Repeat is offered (not in a This week only card, which has no later weeks).
    let offersRepeat: Bool
    /// A late bill's date (`TaskOptionsPicker.lateSince`): while it's the one picked, the
    /// summary says it's late and carries over until done, and Repeat isn't shown (its repeat
    /// went on to the next one: "Never" read as switched off).
    let lateSince: DayKey?
    /// A Carry Over task's date is a deadline: past it, it stays, late, until it's done
    /// (`ChecklistTask.staysUntilDone`), so the summary says "Due …", not "then it's left behind".
    let isDeadline: Bool
    /// The first day that can be picked: today, or a later week's first day.
    let earliest: DayKey
    let today: DayKey
    let firstWeekday: Int
    let theme: AppearanceMode
    let rc: RetroColor
    /// `repeatWeek`: Every Month on its weekday's place (1…4, -1 the last), else nil.
    let onSet: (_ lastDay: DayKey, _ wholeWeek: Bool, _ repeats: DateRepeat?, _ repeatWeek: Int?) -> Void
    let onRemove: () -> Void
    let onCancel: () -> Void
    let title: String
    /// Said under the summary for the day picked, if anything (a This week only card that
    /// a later date brings back every week).
    let noteFor: ((DayKey) -> String?)?
    /// A one-time goal's week's last day: a date after it asks first, Repeat Every Week until
    /// then (`onRepeatUntil`, staying in this week) or One-Time in that week (`onSet`, which
    /// moves it there). The user, 2026-11-23: a goal dated Dec 18 went off to that week.
    let asksRepeatAfter: DayKey?
    let onRepeatUntil: ((_ lastDay: DayKey, _ wholeWeek: Bool) -> Void)?
    /// Reminder at the right of the repeat row, where a time can be set (not in a past week).
    let reminder: Reminder?

    @State private var picked: DayKey?
    /// Reminder's Time page shows in the calendar's place.
    @State private var showsReminder = false
    /// The time and alert picked on Reminder's Time page, saved by Set; nil until then.
    @State private var reminderDraft: TimeDraft?

    struct TimeDraft: Equatable {
        var time: Int?
        var alertMinutesBefore: Int?
        var alertAt: AlertMoment?
    }

    /// The time and alert as they'll be saved: the draft, else the task's.
    private var shownTime: TimeDraft? {
        reminderDraft ?? reminder.map { TimeDraft(time: $0.time, alertMinutesBefore: $0.alertMinutesBefore, alertAt: $0.alertAt) }
    }

    /// A time or alert picked that the task hasn't got.
    private var reminderChanged: Bool {
        guard let reminderDraft, let reminder else { return false }
        return reminderDraft != TimeDraft(time: reminder.time, alertMinutesBefore: reminder.alertMinutesBefore, alertAt: reminder.alertAt)
    }

    /// Saves Reminder's time and alert, before the date (a date can move the task to its week).
    private func saveReminder() {
        guard reminderChanged, let reminderDraft, let reminder else { return }
        reminder.onSet(reminderDraft.time, reminderDraft.alertMinutesBefore, reminderDraft.alertAt)
    }
    @State private var wholeWeek: Bool
    @State private var repeats: DateRepeat?
    /// With `.monthlyWeekday`: its place in the month, following the date picked
    /// (`DateRepeat.week(following:to:)`).
    @State private var repeatWeek: Int?
    /// Hide Until picked in the menu; nil until one is.
    @State private var showsPick: RepeatShows?
    @State private var asksRepeat = false
    /// Set asked whether to hide the task until its date's week (`asksHideFirst`).
    @State private var asksHide = false
    /// The first day of the month shown.
    @State private var month: Date

    init(taskTitle: String, current: DayKey?, currentIsWeek: Bool, currentRepeat: DateRepeat? = nil,
         currentRepeatWeek: Int? = nil, currentRepeatDay: Int? = nil, hideUntil: HideUntil? = nil,
         offersRepeat: Bool = true, lateSince: DayKey? = nil, isDeadline: Bool = false, earliest: DayKey, today: DayKey,
         firstWeekday: Int, theme: AppearanceMode, rc: RetroColor,
         onSet: @escaping (_ lastDay: DayKey, _ wholeWeek: Bool, _ repeats: DateRepeat?, _ repeatWeek: Int?) -> Void,
         onRemove: @escaping () -> Void, onCancel: @escaping () -> Void, title: String = "Expires",
         noteFor: ((DayKey) -> String?)? = nil, asksRepeatAfter: DayKey? = nil,
         onRepeatUntil: ((_ lastDay: DayKey, _ wholeWeek: Bool) -> Void)? = nil,
         reminder: Reminder? = nil, isRepeating: Bool = false) {
        self.reminder = reminder
        self.isRepeating = isRepeating
        self.title = title
        self.noteFor = noteFor
        self.asksRepeatAfter = asksRepeatAfter
        self.onRepeatUntil = onRepeatUntil
        self.taskTitle = taskTitle
        self.current = current
        self.currentIsWeek = currentIsWeek
        self.currentRepeat = currentRepeat
        self.currentRepeatWeek = currentRepeatWeek
        self.currentRepeatDay = currentRepeatDay
        self.hideUntil = hideUntil
        self.offersRepeat = offersRepeat
        self.lateSince = lateSince
        self.isDeadline = isDeadline
        self.earliest = earliest
        self.today = today
        self.firstWeekday = firstWeekday
        self.theme = theme
        self.rc = rc
        self.onSet = onSet
        self.onRemove = onRemove
        self.onCancel = onCancel
        _picked = State(initialValue: current)
        _wholeWeek = State(initialValue: current != nil && currentIsWeek)
        // A Repeating task's first date repeats every week on its day, from its week (the user,
        // 2026-12-13: "no other instructions"); Never still makes the date its last week.
        let firstWeekly = current == nil && isRepeating && offersRepeat
        _repeats = State(initialValue: firstWeekly ? .everyDays : current != nil && !currentIsWeek ? currentRepeat : nil)
        _repeatWeek = State(initialValue: firstWeekly ? 7 : current.flatMap { currentIsWeek ? nil : currentRepeat?.week(currentRepeatWeek, for: $0) })
        let calendar = Self.calendar(firstWeekday)
        let shown = (current ?? earliest).date(in: calendar)
        _month = State(initialValue: calendar.dateInterval(of: .month, for: shown)?.start ?? shown)
    }

    private static func calendar(_ firstWeekday: Int) -> Calendar {
        var calendar = Calendar.weekDates()
        calendar.firstWeekday = firstWeekday
        calendar.locale = .current
        return calendar
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private var calendar: Calendar { Self.calendar(firstWeekday) }
    private var accent: Color { Theme.accent(theme, rc: rc) }
    private var design: Font.Design { Theme.isRetro(theme) ? .monospaced : .default }

    var body: some View {
        // The calendar stays laid out under the Time page, hidden, so the popover keeps its size:
        // shrunk for the Time page and grown back, it was moved partly off the screen.
        // (Hidden with a representation of nothing: an open card's `.accessibilityHidden(false)`
        // brought back its buttons, a second Set.)
        ZStack(alignment: .top) {
            if showsReminder {
                calendarPage.hidden().hiddenFromVoiceOver()
            } else {
                calendarPage
            }
            if showsReminder, let reminder {
                // The date picked so far decides 1 Day Before, 1 Week Before and Custom…'s day.
                let date = wholeWeek ? nil : picked
                let shown = shownTime
                TaskTimePage(time: shown?.time, alertMinutesBefore: shown?.alertMinutesBefore, alertAt: shown?.alertAt,
                             hasDay: reminder.hasDay || date != nil, hasDate: date != nil,
                             customDay: date, today: today,
                             theme: theme, rc: rc,
                             onSet: { time, alert, custom in
                                 reminderDraft = TimeDraft(time: time, alertMinutesBefore: alert, alertAt: custom)
                                 showsReminder = false
                             },
                             onCancel: { showsReminder = false })
            }
        }
        // At accessibility sizes a sheet, as the options are (`TaskOptionsPicker`).
        .presentationCompactAdaptation(dynamicTypeSize.isAccessibilitySize ? .sheet : .popover)
        .modifier(RetroPopoverBackground(theme: theme))
        .onChange(of: wholeWeek) { _, week in
            // A week is picked by its last day.
            if week, let picked { self.picked = lastDayOfWeek(containing: picked) }
        }
        .onChange(of: picked) { _, day in
            // Every Month on its weekday stays that as the date changes, on the new date's place
            // (the last only where it's the last too).
            if repeats == .monthlyWeekday, let day { repeatWeek = DateRepeat.week(following: repeatWeek, to: day) }
        }
    }

    /// Compact: above a task in the middle of the screen it has about 400pt. The month scrolls
    /// if even that's too tall (large text); the summary and buttons stay. Squeezed past the
    /// month's name and two of its weeks, the whole page scrolls instead: the month scrolling
    /// alone was squeezed to nothing, a pop-up of its title, summary and buttons with no days
    /// (Marcus, the switcher study of 2026-12-12).
    /// Scrolling, either way, it opens with the picked day's week in view (`showPickedWeek`).
    private var calendarPage: some View {
        ViewThatFits(in: .vertical) {
            calendarPage(month: monthGrid)
            ScrollViewReader { proxy in
                // (Room for the picked day's circle, a little taller than its row, at the ends.)
                calendarPage(month: ScrollView { monthGrid.padding(.vertical, 4) }
                    .frame(minHeight: monthLeast, idealHeight: monthLeast, maxHeight: .infinity)
                    .task { await showPickedWeek(proxy) })
            }
            ScrollViewReader { proxy in
                ScrollView { calendarPage(month: monthGrid) }
                    .task { await showPickedWeek(proxy) }
            }
        }
        .frame(minWidth: 300, maxWidth: 360)
        // Clear of the bottom bar (the switcher study of 2026-12-12).
        .background { TaskPopoverPlacement(bottomClearance: bottomBar).allowsHitTesting(false) }
    }

    private func calendarPage(month: some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            month
            footer
        }
        .padding(14)
    }

    /// The least of the month shown, scrolling: its name, the weekdays' letters and two weeks.
    @ScaledMetric(relativeTo: .body) private var monthLeast: CGFloat = 130
    /// The floating bottom bar's height (0 while the keyboard is up), for `TaskPopoverPlacement`.
    @Environment(\.cardGridBottomBar) private var bottomBar

    /// "Expires" and Date | Week.
    private var header: some View {
        HStack(spacing: 12) {
            Text(Theme.isRetro(theme) ? "> \(title.uppercased())" : title)
                .font(.system(.headline, design: design))
                .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                .accessibilityAddTraits(.isHeader)
                .accessibilityLabel(title == "Expires" ? "\(taskTitle) expires" : title == "Due" ? "\(taskTitle), due" : "\(taskTitle)'s date")
                // "Until", whatever it says ("Due", "On"): UI tests find the calendar by it.
                .accessibilityIdentifier(title == "Expires" ? title : "Until")
            Spacer(minLength: 0)
            ThemedSegments(options: [false, true], selection: $wholeWeek, title: { $0 ? "Week" : "Date" },
                           theme: theme, rc: rc, label: "Pick a")
                .fixedSize()
        }
    }

    private var monthGrid: some View {
        VStack(spacing: 2) {
            monthHeader
            weekdayHeader
            ForEach(weekStarts, id: \.self) { start in
                weekRow(start)
                    // What `showPickedWeek` scrolls to: the week and 6pt above and below it, for
                    // the picked day's circle, a little taller than its row at Accessibility L
                    // (scrolled to the week itself, the circle was cut flat at its foot).
                    .background { Color.clear.id(DayKey(start, in: calendar)).padding(.vertical, -6) }
            }
        }
    }

    /// The picked day's week (else the first day that can be picked's), scrolled the least that
    /// shows it, once laid out: at Accessibility L, a sheet then, the month scrolled and a Dec 28
    /// date's week opened below the fold (the study of 2026-12-13, in Retro).
    private func showPickedWeek(_ proxy: ScrollViewProxy) async {
        await Task.yield()
        let day = picked ?? earliest
        let start = Week.startOfWeek(containing: day.date(in: calendar), firstWeekday: firstWeekday)
        proxy.scrollTo(DayKey(start, in: calendar), anchor: nil)
    }

    /// What's picked, and Remove (once one is set), Cancel and Set.
    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(summary)
                .font(.system(.subheadline, design: design).weight(.semibold))
                .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                // A weekday repeat's summary stays on one line, shrinking where it must (an SE,
                // Retro, larger text): a second line pushed the month into scrolling, its last
                // week, where a last Saturday is picked, cut off (the Task 6 review).
                .lineLimit(summaryIsOneLine ? 1 : nil)
                .minimumScaleFactor(summaryIsOneLine ? 0.5 : 1)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(Self.summary(picked: picked, wholeWeek: wholeWeek, repeats: repeats, repeatWeek: repeatWeek,
                                                 lateSince: lateSince, isDeadline: isDeadline, calendar: calendar, spoken: true))
            if showsRepeat || reminder != nil { repeatAndReminderRow }
            // (No note for a repeat: the summary says it, and one more line pushed the month
            // into scrolling, its last week cut off.)
            if let picked, repeats == nil, let note = noteFor?(picked) {
                Text(note)
                    .font(.system(.footnote, design: design))
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    .fixedSize(horizontal: false, vertical: true)
            }
            // At accessibility sizes Set takes the whole width under ✕ Date and Cancel, which go
            // under each other too where they don't fit side by side (at Accessibility L, in one
            // row "✕ Date" broke into "Dat/e": Linda, the switcher study of 2026-12-12). One Set
            // whatever the layout, for its dialog.
            let stacks = dynamicTypeSize.isAccessibilitySize
            (stacks ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(spacing: 16))) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 16) {
                        removeButton
                        Spacer(minLength: 0)
                        // Cancel in words, Set filled (the review's B2: Cancel was blue here and black on
                        // the time page, Set grey here and black there).
                        CancelButton(theme: theme, rc: rc, action: onCancel)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        removeButton
                        CancelButton(theme: theme, rc: rc, action: onCancel)
                    }
                }
                PrimaryButton(title: "Set", theme: theme, rc: rc, fills: stacks, isEnabled: canSet) {
                    guard let picked, dateChanged else {
                        // Only the reminder or Hide Until changed: saved, and closed as Cancel closes.
                        saveReminder()
                        onCancel()
                        saveHideUntil()
                        return
                    }
                    if asksBeforeSetting { asksRepeat = true } else if asksHideFirst { asksHide = true } else {
                        saveReminder()
                        onSet(picked, wholeWeek, wholeWeek ? nil : repeats, weekToSave)
                        // After the date and its repeat: the choice is the repeat's.
                        saveHideUntil()
                    }
                }
                .confirmationDialog(repeatAskTitle, isPresented: $asksRepeat, titleVisibility: .visible) {
                    if let picked {
                        Button("Repeat Every Week Until \(shortDate(picked))") {
                            saveReminder()
                            onRepeatUntil?(picked, wholeWeek)
                        }
                        Button("Keep One-Time, in That Week") {
                            saveReminder()
                            onSet(picked, wholeWeek, nil, nil)
                        }
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("Repeating, it stays here and comes back each week, from zero, until then. One-Time, it moves to the week of its date.")
                }
                // On a view of its own: two dialogs on one view, one of them never showed.
                .background {
                    Color.clear
                        .confirmationDialog(hideAskTitle, isPresented: $asksHide, titleVisibility: .visible) {
                            Button("Hide Until \(showsLabel(.weekOf))") { setAnswering(.weekOf) }
                            Button("Don't Hide") { setAnswering(.always) }
                            Button("Cancel", role: .cancel) {}
                        } message: {
                            Text("Hidden, it shows up that week, then every week on its day. Not hidden, it's here every week from now.")
                        }
                }
            }
            .font(.system(.body, design: design))
            .foregroundStyle(accent)
        }
    }

    /// Clear Date, once a date is set: "Remove" alone read as removing the task, and "✕ Date"
    /// as another way to close the pop-up (the user, 2026-12-13).
    @ViewBuilder
    private var removeButton: some View {
        if current != nil {
            Button(role: .destructive, action: onRemove) {
                Text("Clear Date")
            }
            .foregroundStyle(Theme.destructive(theme))
            .accessibilityLabel("Remove date")
        }
    }

    /// A one-time goal dated after its week, with no Every Month or Every Year: Set asks first.
    private var asksBeforeSetting: Bool {
        guard let picked, let after = asksRepeatAfter, onRepeatUntil != nil else { return false }
        return picked > after && (wholeWeek || repeats == nil)
    }

    /// Set asks first whether to hide the task until its date's week (the user, 2026-12-13:
    /// "when I hit 'set' there was no pop up to hide"): a Repeating task's Every Week date in a
    /// later week, Week Of not already picked or turned down in the Repeat menu.
    private var asksHideFirst: Bool {
        isEveryWeek && hideChoices.contains(.weekOf) && RepeatShows.kept(showsPick, for: repeats, week: repeatWeek) == nil
    }

    private var hideAskTitle: String {
        picked.map { "Hide until the week of \(shortDate(weekStart(of: $0)))?" } ?? ""
    }

    /// Set, with the dialog's answer as Hide Until.
    private func setAnswering(_ shows: RepeatShows) {
        guard let picked else { return }
        saveReminder()
        onSet(picked, wholeWeek, wholeWeek ? nil : repeats, weekToSave)
        hideUntil?.onSet(shows, repeatChanged)
    }

    private var repeatAskTitle: String {
        picked.map { "\(shortDate($0)) is after this week" } ?? ""
    }

    /// "Dec 18", in the Gregorian calendar like every date shown.
    private func shortDate(_ day: DayKey) -> String {
        day.date(in: calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
    }

    /// A date picked that isn't what's already set, or a reminder or Hide Until changed.
    private var canSet: Bool { dateChanged || reminderChanged || hideUntilChanged }

    /// Something is picked, and it isn't what's already set.
    private var dateChanged: Bool {
        let currentWeek = current.flatMap { currentIsWeek ? nil : currentRepeat?.week(currentRepeatWeek, for: $0) }
        return picked != nil && !(picked == current && wholeWeek == currentIsWeek && (wholeWeek ? nil : repeats) == currentRepeat
                                  && (wholeWeek ? nil : weekToSave) == currentWeek)
    }

    /// Every Month on its weekday's place as it will be saved; nil for the other kinds.
    private var weekToSave: Int? { repeats?.hasNumber == true && !wholeWeek ? repeatWeek : nil }

    /// Hide Until's choices for the repeat picked: none for a week, Never or Every 2 Weeks, or
    /// where it isn't offered (`hideUntil` nil).
    private var hideChoices: [RepeatShows] {
        guard hideUntil != nil, !wholeWeek, let repeats else { return [] }
        // Every Week: a Repeating task's, dated after this week (in this week both are the same).
        if isEveryWeek { return isRepeating && datesWeekIsLater ? RepeatShows.choices(for: repeats, week: repeatWeek) : [] }
        return RepeatShows.choices(for: repeats, week: repeatWeek)
    }

    private var isEveryWeek: Bool { repeats == .everyDays && repeatWeek == 7 }

    /// The day picked is after this week (today's).
    private var datesWeekIsLater: Bool {
        guard let picked else { return false }
        return weekStart(of: picked) > weekStart(of: today)
    }

    private func weekStart(of day: DayKey) -> DayKey {
        DayKey(Week.startOfWeek(containing: day.date(in: calendar), firstWeekday: firstWeekday), in: calendar)
    }

    /// A Hide Until choice's words: Week Of names the week, "Week of Dec 14".
    private func showsLabel(_ shows: RepeatShows) -> String {
        guard shows == .weekOf, let picked else { return shows.label }
        return "Week of " + weekStart(of: picked).date(in: calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
    }

    /// The choice checked in the menu: the one picked here, else the task's, else the kind's
    /// default (what none saved reads as).
    private var shownShows: RepeatShows? {
        guard let repeats, !hideChoices.isEmpty else { return nil }
        return RepeatShows.kept(showsPick, for: repeats, week: repeatWeek)
            ?? RepeatShows.kept(hideUntil?.shows, for: repeats, week: repeatWeek)
            ?? RepeatShows.defaultChoice(for: repeats, week: repeatWeek)
    }

    /// The choice picked here, for the repeat to be saved; nil when none was, or it isn't offered.
    private var hideUntilPick: RepeatShows? {
        guard !hideChoices.isEmpty else { return nil }
        return RepeatShows.kept(showsPick, for: repeats, week: repeatWeek)
    }

    /// A choice picked that isn't the task's (its saved one, else the kind's default), or one that
    /// answers its line's question.
    private var hideUntilChanged: Bool {
        guard let pick = hideUntilPick, let hideUntil, let repeats else { return false }
        return hideUntil.isAsked || pick != (RepeatShows.kept(hideUntil.shows, for: repeats, week: repeatWeek)
                                              ?? RepeatShows.defaultChoice(for: repeats, week: repeatWeek))
    }

    private func saveHideUntil() {
        if let pick = hideUntilPick { hideUntil?.onSet(pick, repeatChanged) }
    }

    /// The repeat picked isn't the one the task has: a Hide Until picked with it answers.
    private var repeatChanged: Bool { (wholeWeek ? nil : repeats) != currentRepeat }

    /// Repeat is offered for a date (not a week, nor a late bill's date: its repeat went on to
    /// the next one, and "Never" read as switched off).
    private var showsRepeat: Bool {
        offersRepeat && !wholeWeek && !(lateSince != nil && picked == lateSince)
    }

    /// The repeat menu at the left by its icon, and Reminder at the right (the user,
    /// 2026-12-09: "remove the word 'repeat' and move the dropdown to the left side next to the
    /// repeat icon, then on the right side have a 'Reminder' button"). One line: above a task in
    /// the middle of the screen the popover has about 400pt.
    /// Reminder goes under the repeat where the two don't fit side by side (at Accessibility L it
    /// was cut off, "🔔 F": Linda, the switcher study of 2026-12-12).
    private var repeatAndReminderRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 4) {
                repeatPart
                Spacer(minLength: 8)
                if let reminder { reminderButton(reminder); remindersSwitch(reminder) }
            }
            VStack(alignment: .leading, spacing: 8) {
                repeatPart
                if let reminder { HStack(spacing: 8) { reminderButton(reminder); remindersSwitch(reminder) } }
            }
        }
    }

    @ViewBuilder
    private var repeatPart: some View {
        if showsRepeat {
            HStack(spacing: 4) {
                // Repeating's arrows, as Weekly's on the options (one icon for repeating, the review's B11).
                Image(systemName: TaskMode.repeating.symbol)
                    .font(.system(.subheadline, design: design))
                    .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                    .hiddenFromVoiceOver()
                repeatMenu
            }
        }
    }

    /// The repeats for the date picked, as Google Calendar offers them (the design, 2026-12-09):
    /// Never, Every 2 Weeks, "Every Month (on the 12th)", "Every Month (on the 2nd Saturday)",
    /// "Every Month (on the last Saturday)" where the date is also its month's last Saturday,
    /// Every Year; then Hide Until for a repeat that has it. Closed, short words ("Every 2nd
    /// Sat"), so Reminder stays beside it on an SE; its label is the same whatever's checked
    /// under Hide Until.
    private var repeatMenu: some View {
        let retro = Theme.isRetro(theme)
        let closed = repeats.map { $0.closedLabel(on: picked, week: repeatWeek) } ?? "Never"
        return Menu {
            Picker("Repeat", selection: repeatItem) {
                ForEach(repeatItems, id: \.self) { item in Text(itemLabel(item)).tag(item) }
            }
            .pickerStyle(.inline)
            if !hideChoices.isEmpty {
                Section("Hide Until") {
                    Picker("Hide Until", selection: Binding(get: { shownShows ?? .weekBefore }, set: { showsPick = $0 })) {
                        ForEach(hideChoices, id: \.self) { Text(showsLabel($0)).tag($0) }
                    }
                    .pickerStyle(.inline)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(retro ? closed.uppercased() : closed)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(.footnote, design: design).weight(.semibold))
            }
            // Retro's monospaced capitals a size under Reminder's: at the body size "EVERY 2ND SAT"
            // left Reminder "REMIND…" on a 17 Pro, and at Reminder's own size on an SE.
            .font(retro ? .system(.footnote, design: .monospaced) : .system(.body, design: design))
            .foregroundStyle(accent)
            .lineLimit(1)
            // One line: "Every Month" wrapped in two.
            .fixedSize()
            .contentShape(Rectangle())
            .touchHeight()
        }
        .tint(accent)
        .accessibilityLabel("Repeat")
        .accessibilityValue(repeats.map { $0.words(on: picked, week: repeatWeek) } ?? "Never")
        .accessibilityIdentifier("Repeat")
    }

    /// The menu's items for the date picked: Every Month on its weekday's place, and the last as
    /// well where the date is also its month's last of its weekday. With no date yet, the plain
    /// kinds.
    private var repeatItems: [RepeatItem] {
        var items: [RepeatItem] = [.never, .everyWeek, .everyTwoWeeks, .monthly]
        if let picked {
            let own = DateRepeat.weekOfMonth(picked)
            items.append(.weekday(own))
            let utc = Calendar.weekDates(in: TimeZone(identifier: "UTC")!)
            if own != -1, DateRepeat.isLastOfItsWeekday(picked, calendar: utc) { items.append(.weekday(-1)) }
        }
        // (The one checked is always there, even a place saved that the date doesn't have.)
        if case .weekday = selectedItem, !items.contains(selectedItem) { items.append(selectedItem) }
        // The task's own Every N Days or Months, while it has one.
        if let currentRepeat, let n = currentRepeat.number(currentRepeatWeek), currentRepeat == .everyDays || currentRepeat == .everyMonths,
           !Self.isEveryWeek(currentRepeat, n) {
            items.append(.every(currentRepeat, n))
        }
        if case .every = selectedItem, !items.contains(selectedItem) { items.append(selectedItem) }
        return items + [.yearly]
    }

    /// Every 7 days is the menu's Every Week.
    private static func isEveryWeek(_ kind: DateRepeat?, _ n: Int?) -> Bool { kind == .everyDays && n == 7 }

    /// Every Month (by the date)'s item for the date picked: on the day the task repeats on while
    /// that's its own date and it repeats by its day (a rent for the 31st, dated Nov 30 in
    /// November, is "on the 31st": it said "on the 30th", the final review, 2026-12-10); else
    /// the date picked's own day, as Set saves it.
    static func monthlyItemLabel(picked: DayKey, current: DayKey?, currentRepeat: DateRepeat?, currentRepeatDay: Int?) -> String {
        let day = picked == current && currentRepeat == .monthly ? currentRepeatDay : nil
        return DateRepeat.monthly.menuLabel(on: picked, week: nil, day: day)
    }

    private func itemLabel(_ item: RepeatItem) -> String {
        switch item {
        case .never: "Never"
        case .everyWeek: "Every Week"
        case .everyTwoWeeks: DateRepeat.everyTwoWeeks.label
        case .monthly: picked.map { Self.monthlyItemLabel(picked: $0, current: current, currentRepeat: currentRepeat,
                                                          currentRepeatDay: currentRepeatDay) } ?? DateRepeat.monthly.label
        case .weekday(let week): picked.map { DateRepeat.monthlyWeekday.menuLabel(on: $0, week: week) } ?? DateRepeat.monthlyWeekday.label
        case .yearly: DateRepeat.yearly.label
        case .every(let kind, let n): kind.closedLabel(on: picked, week: n)
        }
    }

    /// The item checked: the kind picked and, on its weekday, its place.
    private var selectedItem: RepeatItem {
        switch repeats {
        case nil: .never
        case .everyTwoWeeks: .everyTwoWeeks
        case .monthly: .monthly
        case .monthlyWeekday: .weekday(repeatWeek ?? picked.map(DateRepeat.weekOfMonth) ?? 1)
        case .yearly: .yearly
        case .everyDays: Self.isEveryWeek(.everyDays, repeatWeek) ? .everyWeek : .every(.everyDays, repeatWeek ?? 0)
        case .everyMonths: .every(.everyMonths, repeatWeek ?? 0)
        }
    }

    /// The menu's selection as the kind and, on its weekday, the place.
    private var repeatItem: Binding<RepeatItem> {
        Binding { selectedItem } set: { item in
            switch item {
            case .never: repeats = nil; repeatWeek = nil
            case .everyWeek: repeats = .everyDays; repeatWeek = 7
            case .everyTwoWeeks: repeats = .everyTwoWeeks; repeatWeek = nil
            case .monthly: repeats = .monthly; repeatWeek = nil
            case .weekday(let week): repeats = .monthlyWeekday; repeatWeek = week
            case .yearly: repeats = .yearly; repeatWeek = nil
            case .every(let kind, let n): repeats = kind; repeatWeek = n
            }
        }
    }

    /// Something will notify: the task's own alert, or a date reminder for the date picked.
    private func anyReminder(_ reminder: Reminder) -> Bool {
        let now = shownTime
        return (now?.time != nil && (now?.alertMinutesBefore != nil || now?.alertAt != nil)) || (reminder.datesRemind && picked != nil)
    }

    /// On or off for the task's reminders, beside Reminder while it has one (JB, 2026-12-13).
    @ViewBuilder
    private func remindersSwitch(_ reminder: Reminder) -> some View {
        if let onOff = reminder.onOff, anyReminder(reminder) {
            Toggle("Reminders", isOn: Binding(get: { !reminder.isOff }, set: { onOff(!$0) }))
                .labelsHidden()
                .tint(Theme.expirySet(theme, rc: rc))
                // Its own width, a size smaller: unsized it took the row's room, and Time went under it.
                .fixedSize()
                .scaleEffect(0.8)
                .frame(width: 42)
                .accessibilityLabel("Reminders for this task")
        }
    }

    /// "Reminder", or the task's time ("9:00 AM", a bell with an alert), outlined like the
    /// options' Time; green while something will notify (JB, 2026-12-13: it looked inactive).
    private func reminderButton(_ reminder: Reminder) -> some View {
        let retro = Theme.isRetro(theme)
        let now = shownTime
        let isSet = now?.time != nil || (anyReminder(reminder) && !reminder.isOff)
        let hasAlert = anyReminder(reminder) && !reminder.isOff
        let color = hasAlert ? Theme.expirySet(theme, rc: rc) : isSet ? accent : Theme.textSecondary(theme, rc: rc)
        let shown = now?.time.map { TaskTime.text($0) } ?? (retro ? "REMINDER" : "Reminder")
        return Button { showsReminder = true } label: {
            HStack(spacing: 4) {
                Image(systemName: isSet && !hasAlert ? "clock" : hasAlert ? "bell.fill" : "bell")
                Text(shown)
                    .foregroundStyle(isSet ? Theme.textPrimary(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
            }
            .font(retro ? .system(.subheadline, design: .monospaced).bold() : .subheadline.weight(.semibold))
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background {
                let shape = RoundedRectangle(cornerRadius: retro ? 2 : 7)
                shape.fill(isSet ? color.opacity(0.18) : Color.clear)
                shape.stroke(isSet ? color : Theme.textTertiary(theme, rc: rc).opacity(0.4), lineWidth: isSet ? 1.5 : 1)
            }
            .contentShape(Rectangle())
            .touchTarget()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Reminder")
        .accessibilityValue(now?.time.map { "\(TaskTime.text($0)), \(TaskTime.alertWords(now?.alertMinutesBefore, at: now?.alertAt))" } ?? "None")
        .accessibilityHint("Sets a time and an alert for the task")
        .accessibilityIdentifier("Date Reminder")
    }

    // MARK: Month

    private var monthHeader: some View {
        let first = calendar.dateInterval(of: .month, for: earliest.date(in: calendar))?.start ?? month
        let last = calendar.date(byAdding: .month, value: 24, to: first) ?? month
        return HStack {
            Button { moveMonth(-1) } label: {
                Image(systemName: "chevron.left").touchTarget()
            }
            .disabled(month <= first)
            .accessibilityLabel("Previous month")
            Spacer()
            Text(month.formatted(.dateTime.month(.wide).year().locale(.gregorian)))
                .font(.system(.subheadline, design: design).weight(.semibold))
                .foregroundStyle(Theme.textPrimary(theme, rc: rc))
            Spacer()
            Button { moveMonth(1) } label: {
                Image(systemName: "chevron.right").touchTarget()
            }
            .disabled(month >= last)
            .accessibilityLabel("Next month")
        }
        .buttonStyle(.plain)
        .foregroundStyle(accent)
    }

    private func moveMonth(_ by: Int) {
        if let moved = calendar.date(byAdding: .month, value: by, to: month) { month = moved }
    }

    /// "M T W …", starting on the user's week start day.
    private var weekdayHeader: some View {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { index in
                Text(symbols[(first + index) % 7])
                    .font(.system(.caption2, design: design).weight(.semibold))
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }

    /// The first days of the weeks with a day in the month shown.
    private var weekStarts: [Date] {
        guard let interval = calendar.dateInterval(of: .month, for: month) else { return [] }
        var start = Week.startOfWeek(containing: interval.start, firstWeekday: firstWeekday)
        var starts: [Date] = []
        while start < interval.end {
            starts.append(start)
            guard let next = calendar.date(byAdding: .day, value: 7, to: start) else { break }
            start = next
        }
        return starts
    }

    private func lastDayOfWeek(containing day: DayKey) -> DayKey {
        let start = Week.startOfWeek(containing: day.date(in: calendar), firstWeekday: firstWeekday)
        return DayKey(start, in: calendar).adding(days: 6)
    }

    // MARK: Weeks and days

    /// A week: one button for the whole week (Week), or a button for each day (Date).
    @ViewBuilder
    private func weekRow(_ start: Date) -> some View {
        let days = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
        let lastDay = DayKey(start, in: calendar).adding(days: 6)
        if wholeWeek {
            let isPicked = picked == lastDay
            let shape = RoundedRectangle(cornerRadius: Theme.isRetro(theme) ? 2 : 10)
            Button { picked = lastDay } label: {
                HStack(spacing: 0) {
                    ForEach(days, id: \.self) { dayLabel($0, isPicked: false) }
                }
                .background {
                    if isPicked {
                        shape.fill(accent.opacity(0.18))
                        shape.stroke(accent, lineWidth: 1.5)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(lastDay < earliest)
            .accessibilityLabel("Week of \(start.formatted(.dateTime.month(.wide).day().locale(.gregorian)))")
            .accessibilityAddTraits(isPicked ? .isSelected : [])
        } else {
            HStack(spacing: 0) {
                ForEach(days, id: \.self) { day in
                    let key = DayKey(day, in: calendar)
                    Button { picked = key } label: { dayLabel(day, isPicked: picked == key) }
                        .buttonStyle(.plain)
                        .disabled(key < earliest)
                        .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).month(.wide).day().locale(.gregorian)))
                        .accessibilityAddTraits(picked == key ? .isSelected : [])
                }
            }
        }
    }

    private func dayLabel(_ day: Date, isPicked: Bool) -> some View {
        let key = DayKey(day, in: calendar)
        let isInMonth = calendar.isDate(day, equalTo: month, toGranularity: .month)
        let isToday = key == today
        let color: Color = isPicked ? Theme.onAccent(theme)
            : key < earliest ? Theme.textTertiary(theme, rc: rc).opacity(0.5)
            : isToday ? accent
            : isInMonth ? Theme.textPrimary(theme, rc: rc) : Theme.textTertiary(theme, rc: rc)
        return Text(day.formatted(.dateTime.day().locale(.gregorian)))
            .font(.system(.body, design: design).weight(isToday || isPicked ? .bold : .regular))
            .monospacedDigit()
            .foregroundStyle(color)
            // Two digits stay on one line, a little smaller only where their column is too
            // narrow for them (from Accessibility XL "28" broke into "2" over "8"), with 2pt each
            // side, so they don't run into the next day's and the circle holds them.
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 2)
            .frame(maxWidth: .infinity, minHeight: 32)
            // Grows with the text: a fixed 30pt circle left "28" running past both its edges at
            // Accessibility L (the study of 2026-12-13).
            .background {
                if isPicked { PickedDayCircle(side: pickedCircle).fill(accent) }
            }
            .contentShape(Rectangle())
    }

    /// The picked day's circle at this text size: 30pt at the default size, as it always was,
    /// growing as the digits do (`PickedDayCircle` keeps it inside its column).
    @ScaledMetric(relativeTo: .body) private var pickedCircle: CGFloat = 30

    /// "Until Thu, Dec 25, then it's left behind" (it stays until the week ends, "was Thu", then
    /// Last Week lists it), for a week "Until Sun, Dec 28 (week of Dec 22)"; a deadline's
    /// "Due Thu, Dec 25, stays until it's done";
    /// repeating, "Thu, Dec 25, then every year" (in the week of each date, as One-Time; the
    /// options' mode shows it).
    private var summary: String {
        Self.summary(picked: picked, wholeWeek: wholeWeek, repeats: repeats, repeatWeek: repeatWeek, lateSince: lateSince,
                     isDeadline: isDeadline, calendar: calendar)
    }

    /// A weekday repeat's summary, "Sat, Dec 12, then every 2nd Saturday": one line.
    private var summaryIsOneLine: Bool {
        picked != nil && !wholeWeek && picked != lateSince && repeats == .monthlyWeekday
    }

    /// The summary for `picked`; a late bill's own date (`lateSince`), `TaskOptionsPicker.lateHint`.
    /// On its weekday: "Sat, Dec 12, then every 2nd Saturday", and `spoken`, for VoiceOver,
    /// "Sat, Dec 12, then every month on the second Saturday".
    static func summary(picked: DayKey?, wholeWeek: Bool, repeats: DateRepeat?, repeatWeek: Int? = nil, lateSince: DayKey?,
                        isDeadline: Bool = false, calendar: Calendar, spoken: Bool = false) -> String {
        guard let picked else { return wholeWeek ? "Pick the task's last week" : "Pick the task's last day" }
        if !wholeWeek, picked == lateSince { return TaskOptionsPicker.lateHint(since: picked) }
        let last = picked.date(in: calendar).formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().locale(.gregorian))
        if !wholeWeek, let repeats {
            let words = spoken ? repeats.words(on: picked, week: repeatWeek) : repeats.summaryWords(on: picked, week: repeatWeek)
            return "\(last), then \(words)"
        }
        let start = picked.adding(days: -6).date(in: calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
        let when = wholeWeek ? "\(last) (week of \(start))" : last
        return isDeadline ? "Due \(when), stays until it's done" : "On \(when), then it's left behind"
    }
}

/// The picked day's circle, round the middle of its day's place: `side` (30pt at the default
/// text size, growing with it) but never wider than the day's column, so it holds its digits and
/// stays clear of the days beside it (47pt in a 47pt column at Accessibility L). A little taller
/// than its row there: the scrolling month has room above and below it (`calendarPage`).
private struct PickedDayCircle: Shape {
    var side: CGFloat

    func path(in rect: CGRect) -> Path {
        let side = min(side, rect.width)
        return Path(ellipseIn: CGRect(x: rect.midX - side / 2, y: rect.midY - side / 2, width: side, height: side))
    }
}
