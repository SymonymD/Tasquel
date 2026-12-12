import SwiftUI

// MARK: - Calendar Sheet

/// What the week selector's calendar button opens. With calendar events on, an Events |
/// Weeks toggle that opens on the viewed week's events (Weeks picks another week; a swipe
/// left or right on the events goes to the next or previous week); otherwise just the
/// week picker ("Go to Week").
struct CalendarSheet<Events: View>: View {
    let firstWeekday: Int
    let today: Date
    let theme: AppearanceMode
    let rc: RetroColor
    let showsEvents: Bool
    /// The viewed week, whose events show.
    let eventsWeek: DayKey?
    let onSelectWeek: (Date) -> Void
    /// The house on Weeks, on another week: the cards go back to this week, then the sheet
    /// closes (`closeOnThisWeek`).
    let onBackToThisWeek: () -> Void
    /// +1 for the next week, -1 for the previous, and the swipe's speed (points per second),
    /// so the cards behind slide on at it.
    /// Returns whether the week changed (not while the cards' last slide still runs).
    let onSwipeWeek: (Int, CGFloat) -> Bool
    /// A week's events.
    @ViewBuilder let events: (DayKey) -> Events

    enum Side: Hashable { case events, weeks }

    /// The marked days of the week starting on a day (`ChecklistStore.calendarMarks`).
    let marks: (DayKey) -> [DayKey: CalendarMark]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var side: Side
    @State private var weekStart: Date
    /// How far a sideways swipe on the events has moved them: with the finger, like the
    /// cards' pages, the week beside them coming in from that side.
    @State private var swipeOffset: CGFloat = 0
    /// The week in the middle. It stays put while a swipe's slide runs, then takes the week
    /// that slid in, so nothing jumps; otherwise it follows `eventsWeek`.
    @State private var shownWeek: DayKey?
    /// `eventsWeek` as it is now, for the end of a slide. (The slide's completion holds a
    /// copy of this view from when it started, with the week as it was then.)
    @State private var latestEventsWeek: DayKey?
    @State private var pageWidth: CGFloat = 0
    /// A swipe's slide to the next or previous week is running.
    @State private var isPaging = false
    /// The touch on the events is a sideways swipe: their buttons let go of it, so it
    /// can't open Calendar.
    @State private var isSwiping = false
    /// A finger is on the events. Resets itself if iOS cancels the drag (which doesn't
    /// call onEnded), so the events can't be left disabled or moved over.
    @GestureState private var isDragging = false

    init(selectedDate: Date, firstWeekday: Int, today: Date, theme: AppearanceMode, rc: RetroColor,
         showsEvents: Bool, eventsWeek: DayKey?, onSelectWeek: @escaping (Date) -> Void,
         onBackToThisWeek: @escaping () -> Void = {},
         onSwipeWeek: @escaping (Int, CGFloat) -> Bool,
         marks: @escaping (DayKey) -> [DayKey: CalendarMark] = { _ in [:] },
         @ViewBuilder events: @escaping (DayKey) -> Events) {
        self.marks = marks
        self.firstWeekday = firstWeekday
        self.today = today
        self.theme = theme
        self.rc = rc
        self.showsEvents = showsEvents
        self.eventsWeek = eventsWeek
        self.onSelectWeek = onSelectWeek
        self.onBackToThisWeek = onBackToThisWeek
        self.onSwipeWeek = onSwipeWeek
        self.events = events
        _shownWeek = State(initialValue: eventsWeek)
        _latestEventsWeek = State(initialValue: eventsWeek)
        // Weeks first, events or not (the user, 2026-12-08: "default to showing Weeks").
        _side = State(initialValue: .weeks)
        _weekStart = State(initialValue: Week.startOfWeek(containing: selectedDate, firstWeekday: firstWeekday))
    }

    private var isPickingWeek: Bool { side == .weeks || !showsEvents }

    /// The week today is in.
    private var thisWeekStart: Date { Week.startOfWeek(containing: today, firstWeekday: firstWeekday) }

    /// This Week shows only on another week, as a visible way back (the Tasquel mark on the
    /// main screen does the same, but doesn't say so).
    private var isOnThisWeek: Bool {
        eventsWeek.map { $0 == DayKey(thisWeekStart, in: .weekDates()) } ?? true
    }

    /// ✕ on Weeks, a house on another week: back to this week, and closed (the user, 2026-12-09:
    /// "the 'x' should, i think, return the user to the current week"; so Weeks has no This Week
    /// of its own). On another week the cards go back to this week first, and ContentView closes
    /// the sheet once they're there (`onBackToThisWeek`; the user, 2026-12-09: "return to week
    /// first, then collapse the calendar"): both at once, the week change held the main thread as
    /// the sheet started down (189 ms in the simulator against ✕'s 109), and on the phone the
    /// sheet "disappears rather abruptly instead of the usual slide-down motion".
    private func closeOnThisWeek() {
        if isOnThisWeek { dismiss() } else { onBackToThisWeek() }
    }

    /// Back to this week, on Events: the cards and events come back and the sheet stays.
    private func goToThisWeek() {
        guard !isPaging else { return }
        onSelectWeek(thisWeekStart)
    }

    var body: some View {
        NavigationStack {
            Group {
                if isPickingWeek {
                    // A week tapped is the week behind at once, so closing the sheet any way
                    // (Go, a swipe down, a tap above it) is on it (the user, 2026-12-09); ✕
                    // goes back to the week it opened on.
                    WeekPickerCalendar(weekStart: $weekStart, firstWeekday: firstWeekday, today: today, theme: theme, rc: rc,
                                       marks: marks, onPick: { onSelectWeek($0) })
                        // A sideways swipe pages the week, as on Events: the cards go there and
                        // the highlight follows (the user, 2026-12-09). Its rows let go of a touch
                        // that turns sideways, so it can't pick the week under the finger.
                        .disabled(isSwiping && isDragging)
                        .simultaneousGesture(pickerSwipe)
                        .onChange(of: isDragging) { _, dragging in
                            if !dragging { isSwiping = false }
                        }
                        .accessibilityAction(named: "Next week") { swipeWeek(by: 1) }
                        .accessibilityAction(named: "Previous week") { swipeWeek(by: -1) }
                } else {
                    ScrollView {
                        ZStack(alignment: .top) {
                            if let week = shownWeek {
                                eventsPage(week)
                                    .offset(x: swipeOffset)
                                // The week beside it, on the side the finger is pulling from.
                                if swipeOffset < 0 {
                                    eventsPage(week.adding(days: 7))
                                        .offset(x: swipeOffset + pageWidth)
                                } else if swipeOffset > 0 {
                                    eventsPage(week.adding(days: -7))
                                        .offset(x: swipeOffset - pageWidth)
                                }
                            }
                        }
                        .disabled(isSwiping && isDragging)
                    }
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { pageWidth = $0 }
                    .simultaneousGesture(weekSwipe)
                    // A drag iOS cancelled puts the events back; not one that went on to slide
                    // to another week (that slide ends in place by itself).
                    .onChange(of: isDragging) { _, dragging in
                        guard !dragging, !isPaging else { return }
                        isSwiping = false
                        withAnimation(.snappy(duration: 0.25)) { swipeOffset = 0 }
                    }
                    .accessibilityAction(named: "Next week") { swipeWeek(by: 1) }
                    .accessibilityAction(named: "Previous week") { swipeWeek(by: -1) }
                }
            }
            .fontDesign(Theme.isRetro(theme) ? .monospaced : nil)
            // The look's own background, as Last Week's (Dark's was grey glass, the review's A6).
            .background { if Theme.hasOwnBackground(theme) { Theme.background(theme).ignoresSafeArea() } }
            .modifier(CalendarSheetTitle(showsEvents: showsEvents, theme: theme, rc: rc))
            .toolbar {
                if showsEvents {
                    ToolbarItem(placement: .principal) {
                        ThemedSegments(options: [Side.events, .weeks], selection: $side,
                                       title: { $0 == .events ? "Events" : "Weeks" }, theme: theme, rc: rc)
                            .fixedSize()
                    }
                }
                // On Events only: on Weeks ✕ goes back to this week.
                if !isOnThisWeek && !isPickingWeek {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(action: goToThisWeek) {
                            // Retro's words, without the glass (beside ✕ and Go, the glass and the
                            // proportional words crowded out Events | Weeks).
                            if Theme.isRetro(theme) {
                                Text("This Week").font(.system(.subheadline, design: .monospaced).bold())
                            } else {
                                Text("This Week")
                            }
                        }
                        .accessibilityLabel("This Week")
                        .accessibilityHint("Goes back to the week you're in")
                    }
                    .sharedBackgroundVisibility(Theme.isRetro(theme) ? .hidden : .automatic)
                }
                // The ✓ that closes every sheet (the review's B1: "Done" here); on Weeks, ✕ and Go
                // at the top right (the user, 2026-12-09; at the bottom before, Cancel and Go).
                if isPickingWeek {
                    if Theme.isRetro(theme) {
                        // [X] [GO] as one item, no glass: Retro's words are wide, and Events | Weeks
                        // went missing on an SE beside two items and the space between them.
                        ToolbarItem(placement: .topBarTrailing) {
                            HStack(spacing: 14) {
                                Button(action: closeOnThisWeek) { Text(Theme.retroButton(isOnThisWeek ? "X" : "Home")) }
                                    .accessibilityLabel(isOnThisWeek ? "Close" : "Back to This Week")
                                    .accessibilityHint(isOnThisWeek ? "" : "Closes the calendar on this week")
                                Button { dismiss() } label: { Text(Theme.retroButton("Go")) }
                                    .accessibilityLabel("Go")
                            }
                            .font(.system(.subheadline, design: .monospaced).bold())
                        }
                        .sharedBackgroundVisibility(.hidden)
                    } else {
                        // ✕ on this week; on another a house, the bar's green one (the user,
                        // 2026-12-09: "replace the 'x' with a home icon when user is not in current week").
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(action: closeOnThisWeek) {
                                if isOnThisWeek {
                                    Image(systemName: "xmark")
                                } else {
                                    Image(systemName: "house.fill").foregroundStyle(Theme.expirySet(theme, rc: rc))
                                }
                            }
                            .accessibilityLabel(isOnThisWeek ? "Close" : "Back to This Week")
                            .accessibilityHint(isOnThisWeek ? "" : "Closes the calendar on this week")
                        }
                        ToolbarSpacer(.fixed, placement: .topBarTrailing)
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Go") { dismiss() }
                                .buttonStyle(.glassProminent)
                        }
                    }
                } else {
                    SheetDoneItem(theme: theme, rc: rc) { dismiss() }
                }
            }
        }
        .tint(Theme.isRetro(theme) || Theme.isSeasonal(theme) ? Theme.accent(theme, rc: rc) : nil)
        // The events and the week picker follow the viewed week, also while the other side
        // shows (returning after a while, or midnight, can change it then).
        .onChange(of: eventsWeek) { _, week in
            latestEventsWeek = week
            if !isPaging { shownWeek = week }
            if let week { weekStart = week.date(in: .weekDates()) }
        }
    }

    /// Left for the next week, right for the previous, as on the main screen. Only a drag
    /// that's clearly sideways counts; a vertical one scrolls the events.
    private var weekSwipe: some Gesture {
        DragGesture(minimumDistance: 12)
            .updating($isDragging) { _, dragging, _ in dragging = true }
            .onChanged { value in
                guard !isPaging else { return }
                let dx = value.translation.width, dy = value.translation.height
                if !isSwiping {
                    guard abs(dx) > 16, abs(dx) > abs(dy) * 1.5 else { return }
                    isSwiping = true
                }
                if !reduceMotion { swipeOffset = dx }
            }
            .onEnded { value in
                defer { isSwiping = false }
                guard isSwiping, !isPaging else { return }
                let dx = value.predictedEndTranslation.width
                let weeks = dx < -80 ? 1 : dx > 80 ? -1 : 0
                guard weeks != 0 else {
                    withAnimation(.snappy(duration: 0.25)) { swipeOffset = 0 }
                    return
                }
                page(by: weeks, velocity: value.velocity.width)
            }
    }

    /// Weeks' sideways swipe: the next or previous week (left for next, as the cards), the
    /// cards sliding behind and the highlight following (`eventsWeek`). The months stay put.
    private var pickerSwipe: some Gesture {
        DragGesture(minimumDistance: 12)
            .updating($isDragging) { _, dragging, _ in dragging = true }
            .onChanged { value in
                guard !isSwiping else { return }
                let dx = value.translation.width, dy = value.translation.height
                if abs(dx) > 16, abs(dx) > abs(dy) * 1.5 { isSwiping = true }
            }
            .onEnded { value in
                defer { isSwiping = false }
                guard isSwiping else { return }
                let dx = value.predictedEndTranslation.width
                let weeks = dx < -80 ? 1 : dx > 80 ? -1 : 0
                if weeks != 0 { _ = onSwipeWeek(weeks, value.velocity.width) }
            }
    }

    /// The events slide on to the next or previous week as the cards behind do (`WeekSlide`,
    /// carrying on at the finger's speed); then that week takes the middle.
    private func page(by weeks: Int, velocity: CGFloat) {
        // Refused (the cards' last slide still runs): the events go back, as the cards stay.
        guard onSwipeWeek(weeks, velocity) else {
            withAnimation(.snappy(duration: 0.25)) { swipeOffset = 0 }
            return
        }
        guard !reduceMotion, pageWidth > 0 else { return }  // `shownWeek` follows `eventsWeek`
        isPaging = true
        let target = weeks > 0 ? -pageWidth : pageWidth
        withAnimation(WeekSlide.animation(remaining: target - swipeOffset, velocity: velocity), completionCriteria: .removed) {
            swipeOffset = target
        } completion: {
            var settle = Transaction()
            settle.disablesAnimations = true
            withTransaction(settle) {
                shownWeek = latestEventsWeek ?? shownWeek?.adding(days: 7 * weeks)
                swipeOffset = 0
            }
            isPaging = false
        }
    }

    /// A week's events, as wide as the sheet. (Not a width measured from the sheet: one
    /// measured while it slid in was too narrow, and the sheet then kept to it.)
    private func eventsPage(_ week: DayKey) -> some View {
        events(week)
            .padding()
            .frame(maxWidth: .infinity, alignment: .top)
    }

    /// Next or previous week without a swipe (VoiceOver).
    private func swipeWeek(by weeks: Int) {
        DispatchQueue.main.async { _ = onSwipeWeek(weeks, 0) }
    }
}

/// The sheet's title: "Go to Week" (Retro's "> GO_TO_WEEK_"); with events the Events |
/// Weeks switch takes its place, and "Calendar" is VoiceOver's.
private struct CalendarSheetTitle: ViewModifier {
    let showsEvents: Bool
    let theme: AppearanceMode
    let rc: RetroColor

    func body(content: Content) -> some View {
        if showsEvents {
            content.navigationTitle("Calendar").navigationBarTitleDisplayMode(.inline)
        } else {
            content.sheetTitle("Go to Week", theme: theme, rc: rc)
        }
    }
}

// MARK: - Week Picker

/// Months to pick a week from. Tapping any day picks its whole week, which is highlighted.
/// Each month shows only its own days, so a week across two months is a row in each, its
/// days in that month, both highlighted and either one picking it (the user, 2026-12-09:
/// "in december, cut the january 1, 2, 3 dates, then in january cut december's 28th-31st";
/// January 1st's ring shows once). The list starts at the picked week's month, so it opens
/// there with the next month below, and goes two years ahead; Earlier, at the top, adds the
/// month before. (Scrolling to a month in the middle of the list landed it under the sheet's
/// toolbar, or past it.)
struct WeekPickerCalendar: View {
    @Binding var weekStart: Date
    let firstWeekday: Int
    let today: Date
    let theme: AppearanceMode
    let rc: RetroColor
    /// The marked days of the week starting on a day: a ring around a task's date (purple)
    /// and around a day with a day task (green).
    var marks: (DayKey) -> [DayKey: CalendarMark] = { _ in [:] }
    /// A week tapped: the cards behind go there at once.
    let onPick: (Date) -> Void

    /// The first day of each month shown. Set when the picker opens (and by Earlier), so
    /// picking a week in another month doesn't shift the list under the finger.
    @State private var months: [Date]
    /// The week last tapped: a week picked any other way (a swipe) brings its month into view.
    @State private var tappedWeek: Date?
    /// The months' height, last measured: when the sheet changes height the picked week is
    /// centered again (`keepPickedWeekCentered`).
    @State private var shownHeight: CGFloat?

    init(weekStart: Binding<Date>, firstWeekday: Int, today: Date, theme: AppearanceMode, rc: RetroColor,
         marks: @escaping (DayKey) -> [DayKey: CalendarMark] = { _ in [:] },
         onPick: @escaping (Date) -> Void) {
        _weekStart = weekStart
        self.marks = marks
        self.firstWeekday = firstWeekday
        self.today = today
        self.theme = theme
        self.rc = rc
        self.onPick = onPick
        let calendar = Self.calendar(firstWeekday)
        // The month the picked week starts in, its row scrolled into view as the calendar opens. (From
        // 2026-12-04 it opened on the month the week ended in, as the first month's last row sat
        // under the half-height sheet's Cancel / Go bar, which went to the top on 2026-12-09.)
        let month = calendar.dateInterval(of: .month, for: weekStart.wrappedValue)?.start
        _months = State(initialValue: month.map { month in
            (0...24).compactMap { calendar.date(byAdding: .month, value: $0, to: month) }
        } ?? [])
    }

    private static func calendar(_ firstWeekday: Int) -> Calendar {
        var calendar = Calendar.weekDates()
        calendar.firstWeekday = firstWeekday
        calendar.locale = .current
        return calendar
    }

    private var calendar: Calendar { Self.calendar(firstWeekday) }
    private var accent: Color { Theme.accent(theme, rc: rc) }

    var body: some View {
        ScrollViewReader { proxy in
            months(proxy)
        }
    }

    private func months(_ proxy: ScrollViewProxy) -> some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 28) {
                Button(action: addEarlierMonth) {
                    Label("Earlier", systemImage: "chevron.up")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(accent)
                .accessibilityLabel("Show earlier month")
                ForEach(months, id: \.self) { month in
                    monthView(month)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
        }
        .task {
            // Once laid out: a week across two months is its first month's last row. The least
            // scroll that shows it, so the month's name and Earlier stay in view where they can
            // (centered, they went under the sheet's top bar).
            await Task.yield()
            proxy.scrollTo(Self.rowID(weekStart, in: calendar), anchor: nil)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
            keepPickedWeekCentered(height, proxy)
        }
        .onChange(of: weekStart) { _, start in
            if let tappedWeek, calendar.isDate(tappedWeek, inSameDayAs: start) { return }
            showMonth(of: start, proxy)
        }
    }

    /// The sheet went up or down: the picked week's row is centered again, in the month it starts
    /// in (the user, 2026-12-09: pulled down from the top with November and December showing,
    /// only November was left, the picked week in December gone below). Not as it opens (`task`).
    private func keepPickedWeekCentered(_ height: CGFloat, _ proxy: ScrollViewProxy) {
        defer { shownHeight = height }
        guard let shownHeight, abs(height - shownHeight) > 1 else { return }
        proxy.scrollTo(Self.rowID(weekStart, in: calendar), anchor: .center)
    }

    /// The week's highlighted row, in the month it starts in, scrolled the least that shows it
    /// (none if it shows already); an earlier month is added first, as Earlier does.
    private func showMonth(of start: Date, _ proxy: ScrollViewProxy) {
        guard let month = calendar.dateInterval(of: .month, for: start)?.start else { return }
        while let first = months.first, month < first, months.count < 120 { addEarlierMonth() }
        withAnimation(.snappy(duration: 0.3)) { proxy.scrollTo(Self.rowID(start, in: calendar), anchor: nil) }
    }

    /// A week's row in the month it starts in (a week across two months has one in each).
    private struct RowID: Hashable {
        let month: Date
        let start: Date
    }

    private static func rowID(_ start: Date, in calendar: Calendar) -> RowID {
        RowID(month: calendar.dateInterval(of: .month, for: start)?.start ?? start, start: start)
    }

    private func monthView(_ month: Date) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(month.formatted(.dateTime.month(.wide).year().locale(.gregorian)))
                .font(.headline)
                .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                .padding(.horizontal, 6)
                .padding(.bottom, 4)
                .accessibilityAddTraits(.isHeader)
            weekdayHeader
            ForEach(weekStarts(in: month), id: \.self) { start in
                weekRow(start, month: month)
            }
        }
    }

    /// "M T W …", starting on the user's week start day.
    private func addEarlierMonth() {
        guard let first = months.first, let earlier = calendar.date(byAdding: .month, value: -1, to: first) else { return }
        months.insert(earlier, at: 0)
    }

    private var weekdayHeader: some View {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { index in
                Text(symbols[(first + index) % 7])
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }

    /// The starts of the weeks that have a day in the month.
    private func weekStarts(in month: Date) -> [Date] {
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

    /// One button for the whole week, showing its days in this month: another month's are left
    /// blank (they're that month's), and the highlight covers this month's alone. A week across
    /// two months is highlighted in both (the user, 2026-12-09).
    private func weekRow(_ start: Date, month: Date) -> some View {
        let isPicked = calendar.isDate(start, inSameDayAs: weekStart)
        let shape = RoundedRectangle(cornerRadius: Theme.isRetro(theme) ? 2 : 12)
        let weekMarks = marks(DayKey(start, in: calendar))
        let days = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
        let inMonth = days.map { calendar.isDate($0, equalTo: month, toGranularity: .month) }
        // This month's days are together, at the row's start or its end.
        let firstInMonth = inMonth.firstIndex(of: true) ?? 0
        let daysInMonth = inMonth.filter { $0 }.count
        return Button {
            tappedWeek = start
            weekStart = start
            onPick(start)
        } label: {
            HStack(spacing: 0) {
                ForEach(days.indices, id: \.self) { index in
                    // Another month's day keeps its place, unseen, so the columns line up.
                    if inMonth[index] {
                        dayCell(days[index], mark: weekMarks[DayKey(days[index], in: calendar)])
                    } else {
                        dayCell(days[index], mark: nil).hidden()
                    }
                }
            }
            .padding(.vertical, 2)
            .background(alignment: .leading) {
                if isPicked {
                    GeometryReader { row in
                        let column = row.size.width / CGFloat(max(days.count, 1))
                        ZStack {
                            shape.fill(accent.opacity(0.18))
                            shape.stroke(accent, lineWidth: 1.5)
                        }
                        .frame(width: column * CGFloat(daysInMonth))
                        .offset(x: column * CGFloat(firstInMonth))
                    }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Week of \(start.formatted(.dateTime.month(.wide).day().year().locale(.gregorian)))")
        .accessibilityAddTraits(isPicked ? .isSelected : [])
        .id(RowID(month: month, start: start))
    }

    private func dayCell(_ day: Date, mark: CalendarMark?) -> some View {
        let isToday = calendar.isDate(day, inSameDayAs: today)
        return Text(day.formatted(.dateTime.day().locale(.gregorian)))
            .font(isToday ? .body.weight(.bold) : .body)
            .monospacedDigit()
            .foregroundStyle(isToday ? accent : Theme.textPrimary(theme, rc: rc))
            .frame(maxWidth: .infinity, minHeight: 40)
            .overlay {
                if isToday { Circle().stroke(accent, lineWidth: 1.5).frame(width: 34, height: 34) }
                // A task's date, or a day task's day, inside today's ring on today.
                if let mark {
                    Circle().stroke(markColor(mark), lineWidth: 2).frame(width: isToday ? 28 : 34, height: isToday ? 28 : 34)
                }
            }
    }

    /// Purple for a task's date, green for a day task's day (Retro: bright and faint).
    private func markColor(_ mark: CalendarMark) -> Color {
        if Theme.isRetro(theme) { return mark == .date ? Theme.textPrimary(theme, rc: rc) : Theme.textTertiary(theme, rc: rc) }
        return mark == .date ? Color(.systemPurple) : Theme.dotComplete(theme, rc: rc)
    }
}
