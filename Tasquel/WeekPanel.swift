import SwiftUI

// MARK: - Week Panel

/// The week's drop-down (1.2 step 5, redone with the user, 2026-11-22): tapping the day
/// strip drops it down from under the pills, over the cards, like a card opening. One group
/// at a time (`WeekGroup`), picked at its top: Dates (the default: tasks dated this week, still
/// to do, soonest first), Goals (not met yet), One-Time and Carry Over (still to do). The
/// first version was a sheet from the bottom listing every task by day, with In Cards on each
/// day; the user: "way too much", a sheet rising from the bottom for the pills at the top
/// "feels off", and a task checked off there "disappeared and.. I have no idea which one".
/// So a task checked here stays listed, checked, until it closes (`kept`), each row names its
/// card, a line says what checking and tapping do, and a tap on a task shows it in its card
/// (`onShow`: the drop-down goes up, the card opens, the row is lit). A past week's are view
/// only. A tap outside it, or on the strip again, puts it away (ContentView `weekPanelLayer`).
/// Search is in it too (1.3 step 7, `WeekPanelSearch.swift`): the magnifying glass turns the
/// groups' row into a search field, and the results take the list's place until its ✕.
struct WeekPanel: View {
    let store: ChecklistStore
    let week: Week
    /// How tall its list may be before it scrolls.
    let maxListHeight: CGFloat
    /// The header's magnifying glass (`ContentView.searchFromHeader`): above zero it opens
    /// searching, and a new one while it's down starts searching.
    var searchRequest = 0
    /// Whether it's searching, for the header's magnifying glass.
    var isSearchingOut: Binding<Bool>? = nil
    /// Shows a task in its card.
    let onShow: (WeekOverview.Item) -> Void
    let onClose: () -> Void
    /// Opens last week's review (`LastWeekSheet`), nil where there's none to open: anywhere
    /// but the current week, or with no last week to say anything about.
    let onLastWeek: (() -> Void)?
    /// Pages the screen to the next (1) or previous (-1) week with this still down, as the
    /// calendar sheet's events do (`ContentView.changeWeek`); false when refused.
    let onSwipeWeek: (Int, CGFloat) -> Bool

    /// Opens on Dates each time (the user's default), and keeps the group picked from week to
    /// week.
    @State private var group: WeekGroup = .dates
    /// Checked off here while it's open: still listed, checked.
    @State private var kept: Set<UUID> = []
    /// The week on the page while it slides to another (`week` may change before it's done);
    /// nil: `week`.
    @State private var shownStart: DayKey?
    @State private var swipeOffset: CGFloat = 0
    @State private var isSwiping = false
    @State private var isPaging = false
    @GestureState private var isDragging = false
    @State private var pageWidth: CGFloat = 0
    /// Searching, in the groups' row and the list's place (`WeekPanelSearch.swift`); gone with
    /// the drop-down, so it opens on the groups each time.
    @State private var isSearching = false
    @State private var words = ""
    @State private var keyboardTop: CGFloat?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Review Last Week's words: 80% of the subheadline's 15pt (the user, 2026-12-12: "make it
    /// 20% smaller"), growing with the text size as it does.
    @ScaledMetric(relativeTo: .subheadline) private var reviewSize: CGFloat = 12

    private var theme: AppearanceMode { store.appearanceMode }
    private var rc: RetroColor { store.retroColor }
    private var retro: Bool { Theme.isRetro(theme) }

    var body: some View {
        let start = shownStart ?? week.startDay
        VStack(alignment: .leading, spacing: 0) {
            Group {
                if isSearching {
                    WeekPanelSearchField(words: $words, theme: theme, rc: rc, onClose: endSearch)
                        .transition(.opacity)
                } else {
                    slicer
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 12)
            if isSearching {
                WeekPanelSearchResults(store: store, words: words, maxListHeight: maxListHeight,
                                       keyboardTop: keyboardTop, onShow: onShow)
            } else {
                weekPages(start)
                lastWeekLine
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { GridCardBackground(theme: theme, rc: rc, isExpanded: true) }
        .contentShape(Rectangle())
        .simultaneousGesture(weekSwipe)
        .modifier(KeyboardTopReader(top: $keyboardTop))
        // A drag iOS cancelled puts the page back; not one that went on to slide to another
        // week (that slide ends in place by itself).
        .onChange(of: isDragging) { _, dragging in
            guard !dragging, !isPaging else { return }
            isSwiping = false
            withAnimation(.snappy(duration: 0.25)) { swipeOffset = 0 }
        }
        .onChange(of: week.startDay) { _, newStart in
            if !isPaging, shownStart != nil, shownStart == newStart { shownStart = nil }
        }
        // Opened from the header's magnifying glass: searching from the start, or once asked.
        .onAppear { if searchRequest > 0 { isSearching = true } }
        .onChange(of: searchRequest) { _, request in
            if request > 0, !isSearching { withAnimation(.snappy(duration: 0.2)) { isSearching = true } }
        }
        .onChange(of: isSearching, initial: true) { _, searching in isSearchingOut?.wrappedValue = searching }
        .fontDesign(retro ? .monospaced : nil)
        .tint(retro || Theme.isSeasonal(theme) ? Theme.accent(theme, rc: rc) : nil)
        .animation(.snappy(duration: 0.25), value: group)
        .accessibilityElement(children: .contain)
        // VoiceOver stays in it, as a sighted person's taps do (the cards and the bar behind it
        // were reachable, and a double-tap there only closed it: the 1.2 review's 14). Escape
        // (two fingers, a Z) and the Close action put it away.
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("Week panel")
        .accessibilityAction(.escape) { onClose() }
        .accessibilityAction(named: "Close") { onClose() }
        .accessibilityAction(named: "Next week") { swipeWeek(by: 1) }
        .accessibilityAction(named: "Previous week") { swipeWeek(by: -1) }
    }

    /// The week's page, and while a finger pulls, the next or previous one beside it.
    private func weekPages(_ start: DayKey) -> some View {
        ZStack(alignment: .top) {
            page(start)
                .offset(x: swipeOffset)
            if swipeOffset < 0 {
                page(start.adding(days: 7))
                    .offset(x: swipeOffset + pageWidth)
            } else if swipeOffset > 0 {
                page(start.adding(days: -7))
                    .offset(x: swipeOffset - pageWidth)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .clipped()
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { pageWidth = $0 }
        .disabled(isSwiping && isDragging)
    }

    /// The week starting `start`: the one on screen, or a neighbor's preview.
    private func page(_ start: DayKey) -> some View {
        WeekPanelPage(store: store, week: start == week.startDay ? week : store.previewWeek(for: start.date(in: store.calendar)),
                      group: group, kept: $kept, maxListHeight: maxListHeight, onShow: onShow)
    }

    // MARK: Swiping

    /// Left for the next week, right for the previous, as on the main screen and in the
    /// calendar sheet (the user, 2026-11-23). Only a drag that's clearly sideways counts; a
    /// vertical one scrolls a long list.
    private var weekSwipe: some Gesture {
        DragGesture(minimumDistance: 12)
            .updating($isDragging) { _, dragging, _ in dragging = true }
            .onChanged { value in
                // Not while searching: the results are every week's.
                guard !isPaging, !isSearching else { return }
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

    /// The page slides on to the next or previous week as the cards behind do (`WeekSlide`,
    /// at the finger's speed); then that week takes the middle.
    private func page(by weeks: Int, velocity: CGFloat) {
        let from = shownStart ?? week.startDay
        guard onSwipeWeek(weeks, velocity) else {
            withAnimation(.snappy(duration: 0.25)) { swipeOffset = 0 }
            return
        }
        guard !reduceMotion, pageWidth > 0 else { return }
        let target = from.adding(days: 7 * weeks)
        shownStart = from
        isPaging = true
        let end = weeks > 0 ? -pageWidth : pageWidth
        withAnimation(WeekSlide.animation(remaining: end - swipeOffset, velocity: velocity), completionCriteria: .removed) {
            swipeOffset = end
        } completion: {
            var settle = Transaction()
            settle.disablesAnimations = true
            withTransaction(settle) {
                shownStart = week.startDay == target ? nil : target
                swipeOffset = 0
            }
            isPaging = false
        }
    }

    /// Next or previous week without a swipe (VoiceOver).
    private func swipeWeek(by weeks: Int) {
        DispatchQueue.main.async { _ = onSwipeWeek(weeks, 0) }
    }

    // MARK: Last Week

    /// Last week's review again, which otherwise opens only by itself, once, on a new week's
    /// first open (the user, 2026-11-23: "a way to access 'last week' outside of what appears
    /// to be a one-time popup"; it replaced Next week and Later here).
    /// Centered, outlined in the tint (blue; Retro's and Seasonal's accent), no arrow (the
    /// user, 2026-11-23). "Review Last Week", 20% smaller than the "Last Week" it was (the
    /// user, 2026-12-12), its tap area still 44pt (`touchTarget`).
    @ViewBuilder
    private var lastWeekLine: some View {
        if let onLastWeek {
            Button(action: onLastWeek) {
                Text(retro ? "[REVIEW_LAST_WEEK]" : "Review Last Week")
                    .font(.system(size: reviewSize, weight: .semibold))
                    .foregroundStyle(.tint)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 32)
                    .background {
                        if retro {
                            RoundedRectangle(cornerRadius: 2).stroke(.tint, lineWidth: 1.2)
                        } else {
                            Capsule().stroke(.tint, lineWidth: 1.2)
                        }
                    }
                    .contentShape(Rectangle())
                    .touchTarget()
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Review Last Week")
            .accessibilityHint("Shows what got done last week, what carried over and what was left behind")
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 12)
            .padding(.bottom, 14)
        }
    }

    // MARK: Groups

    /// The groups, one shown at a time (`GroupSlicer`), and Search at the end of their row,
    /// where the search field's ✕ comes (the user, 2026-12-03: on the left for a while, then
    /// "back over on the right").
    private var slicer: some View {
        HStack(spacing: 8) {
            GroupSlicer(options: WeekGroup.allCases, selection: $group, title: \.title, shortTitle: \.shortTitle,
                        retroTitle: \.retroTitle, theme: theme, rc: rc, identifier: "Week group")
            searchButton
        }
    }

    private var searchButton: some View {
        Button {
            withAnimation(.snappy(duration: 0.2)) { isSearching = true }
        } label: {
            Image(systemName: "magnifyingglass")
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.accent(theme, rc: rc))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Search")
        .accessibilityHint("Finds a task in any week")
    }

    /// ✕: the groups again, the words gone.
    private func endSearch() {
        withAnimation(.snappy(duration: 0.2)) {
            isSearching = false
            words = ""
        }
    }

}

// MARK: - Week Panel Page

/// One week's page in the drop-down (`WeekPanel`): the group's caption, its tasks, and what
/// checking and tapping do. Its own view so the week beside it can slide in with a swipe.
struct WeekPanelPage: View {
    let store: ChecklistStore
    let week: Week
    let group: WeekGroup
    @Binding var kept: Set<UUID>
    let maxListHeight: CGFloat
    let onShow: (WeekOverview.Item) -> Void
    @ScaledMetric(relativeTo: .body) var rowHeight: CGFloat = 44

    private var theme: AppearanceMode { store.appearanceMode }
    private var rc: RetroColor { store.retroColor }
    private var retro: Bool { Theme.isRetro(theme) }
    private var isPast: Bool { store.isPastWeek(week) }
    private var secondary: Color { Theme.textSecondary(theme, rc: rc) }

    var body: some View {
        let skips = group == .skipped ? store.skipped(in: week) : []
        let items = group == .skipped ? [] : store.weekOverview(for: week, keeping: kept).items(group)
        let isEmpty = group == .skipped ? skips.isEmpty : items.isEmpty
        VStack(alignment: .leading, spacing: 0) {
            Text(group == .skipped ? skippedCaption(skips.count) : caption(items.filter { !isDone($0.task) }.count, listed: items.count))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(secondary)
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, isEmpty ? 14 : 4)
                .accessibilityIdentifier("Week group caption")
            if !isEmpty {
                // As tall as its rows, up to `maxListHeight`, then it scrolls.
                CappedHeight(maxHeight: maxListHeight) {
                    ViewThatFits(in: .vertical) {
                        list(items, skips)
                        ScrollView { list(items, skips) }
                            .scrollBounceBehavior(.basedOnSize)
                    }
                }
                Text(group == .skipped ? (isPast ? "Past week, view only." : "Bring Back puts a task back in its card.")
                     : isPast ? "Past week, view only. Go shows a task in its card."
                     : "Checking one off here checks it off in its card. Go shows it there.")
                    .font(.caption)
                    .foregroundStyle(secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 12)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    /// What the group shows, and how many are still to do: "3 due this week". With every one
    /// listed checked off here, "All checked off".
    private func caption(_ count: Int, listed: Int) -> String {
        let week = store.isCurrentWeek(week) ? "this week" : "that week"
        let text: String
        switch group {
        case _ where count == 0 && listed > 0:
            text = "All checked off"
        case .dates:
            text = count == 0 ? "Nothing due \(week)" : "\(count) due \(week), soonest first"
        case .goals:
            text = count == 0 ? "No goals left to meet" : "\(count) \(count == 1 ? "goal" : "goals") not met yet"
        case .oneTime:
            text = count == 0 ? "No One-Time tasks left to do" : "\(count) One-Time \(count == 1 ? "task" : "tasks") to do \(week)"
        case .carryOver:
            // Not "until done": one with a date carries over until then, as its row says.
            text = count == 0 ? "Nothing carrying over" : "\(count) carrying over"
        case .skipped:
            text = skippedCaption(count)
        }
        return retro ? "> \(text)" : text
    }

    /// "2 skipped this week", "Nothing skipped that week".
    private func skippedCaption(_ count: Int) -> String {
        let week = store.isCurrentWeek(week) ? "this week" : "that week"
        let text = count == 0 ? "Nothing skipped \(week)" : "\(count) skipped \(week)"
        return retro ? "> \(text)" : text
    }

    // MARK: Rows

    @ViewBuilder
    private func list(_ items: [WeekOverview.Item], _ skips: [ChecklistStore.SkippedLine]) -> some View {
        if group == .skipped { skippedRows(skips) } else { rows(items) }
    }

    private func rows(_ items: [WeekOverview.Item]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                row(item)
                    .overlay(alignment: .bottom) {
                        if index < items.count - 1 {
                            Rectangle()
                                .fill(Theme.textTertiary(theme, rc: rc).opacity(0.3))
                                .frame(height: 0.5)
                                .padding(.leading, 50)
                                .hiddenFromVoiceOver()
                        }
                    }
            }
        }
    }

    private func isDone(_ task: ChecklistTask) -> Bool {
        task.taskType == .goal ? task.goalWasMet : task.isCompleted
    }

    /// Its checkbox (a goal: its ring), its name and card, and Go: a tap on the name or Go
    /// shows it in its card.
    private func row(_ item: WeekOverview.Item) -> some View {
        let task = item.task
        return HStack(spacing: 10) {
            if task.taskType == .goal {
                goalRing(task)
                    .frame(width: 28)
            } else {
                checkButton(item)
            }
            Button { onShow(item) } label: {
                HStack(spacing: 8) {
                    names(item)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    GoBadge(theme: theme, rc: rc)
                }
                .frame(maxWidth: .infinity, minHeight: rowHeight, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(task.title)
            .accessibilityValue(spokenDetail(item))
            .accessibilityHint("Shows it in \(item.categoryName)")
            .accessibilityIdentifier("Show \(task.title)")
        }
        .padding(.leading, 10)
        .padding(.trailing, 14)
        .padding(.vertical, 2)
    }

    private func skippedRows(_ skips: [ChecklistStore.SkippedLine]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(skips.enumerated()), id: \.element.id) { index, line in
                skippedRow(line)
                    .overlay(alignment: .bottom) {
                        if index < skips.count - 1 {
                            Rectangle()
                                .fill(Theme.textTertiary(theme, rc: rc).opacity(0.3))
                                .frame(height: 0.5)
                                .padding(.leading, 50)
                                .hiddenFromVoiceOver()
                        }
                    }
            }
        }
    }

    /// A skipped task: its name, its card and what was skipped ("skipped Fri, Dec 18", "skipped
    /// this week"), and Bring Back while it can come back (not in a past week, nor once its date
    /// has gone by or the task has changed since).
    private func skippedRow(_ line: ChecklistStore.SkippedLine) -> some View {
        let when = line.date.map { "skipped \(store.dayWords($0))" } ?? "skipped this week"
        return HStack(spacing: 10) {
            Image(systemName: "forward.end")
                .font(.body)
                .foregroundStyle(Theme.accent(theme, rc: rc))
                .frame(width: 28)
                .hiddenFromVoiceOver()
            VStack(alignment: .leading, spacing: 2) {
                Text(line.title)
                    .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 4) {
                    CategoryIcon(symbol: line.symbol)
                        .imageScale(.small)
                    Text("\(line.categoryName) · \(when)")
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(.caption)
                .foregroundStyle(secondary)
            }
            .frame(maxWidth: .infinity, minHeight: rowHeight, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(line.title), \(when)")
            .accessibilityValue(line.categoryName)
            .accessibilityIdentifier("Skipped \(line.title)")
            if line.canBringBack {
                Button {
                    withAnimation(.snappy(duration: 0.25)) { _ = store.bringBack(line) }
                    AccessibilityNotification.Announcement("\(line.title) is back in \(line.categoryName)").post()
                } label: {
                    RowBadge(title: "Bring Back", color: Theme.accent(theme, rc: rc), theme: theme)
                }
                .buttonStyle(.plain)
                .touchHeight()
                .accessibilityLabel("Bring back \(line.title)")
                .accessibilityIdentifier("Bring back \(line.title)")
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, 14)
        .padding(.vertical, 2)
    }

    private func checkButton(_ item: WeekOverview.Item) -> some View {
        let task = item.task
        return Button {
            let checking = !task.isCompleted
            withAnimation(.snappy(duration: 0.2)) {
                store.toggleTask(categoryID: item.categoryID, taskID: item.id)
                if checking { kept.insert(item.id) }
            }
            AccessibilityNotification.Announcement(checking ? "Checked off in \(item.categoryName)" : "Not done").post()
        } label: {
            checkbox(task.isCompleted)
        }
        .buttonStyle(.plain)
        // (A date's next one shown ahead isn't there to check off yet.)
        .disabled(isPast || store.isForeseen(task.id))
        .accessibilityLabel(task.title)
        .accessibilityValue(task.isCompleted ? "Done" : "Not done")
        .accessibilityHint(isPast ? "" : "Checks it off in \(item.categoryName)")
        .accessibilityAddTraits(task.isCompleted ? .isSelected : [])
        .accessibilityIdentifier("Check \(task.title)")
    }

    /// A card's checkbox (`CheckDot`, the review's B3: a ticked circle here, Retro's [X]).
    private func checkbox(_ done: Bool) -> some View {
        CheckDot(isChecked: done, theme: theme, rc: rc, size: 20)
            .lineLimit(1)
            .fixedSize()
            .frame(width: 28)
        .opacity(isPast ? 0.5 : 1)
        .touchTarget()
    }

    private func goalRing(_ task: ChecklistTask) -> some View {
        ZStack {
            Circle().stroke(Theme.textTertiary(theme, rc: rc).opacity(0.4), lineWidth: 3)
            Circle()
                .trim(from: 0, to: task.doneShare)
                .stroke(Theme.dotComplete(theme, rc: rc), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: 20, height: 20)
        .hiddenFromVoiceOver()
    }

    /// The name, and under it its card and what's worth knowing for the group.
    private func names(_ item: WeekOverview.Item) -> some View {
        let task = item.task
        let done = isDone(task)
        return VStack(alignment: .leading, spacing: 2) {
            Text(task.title)
                .foregroundStyle(done ? secondary : Theme.textPrimary(theme, rc: rc))
                .strikethrough(done && !retro, color: secondary)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 4) {
                CategoryIcon(symbol: item.symbol)
                    .imageScale(.small)
                Text(([item.categoryName] + detail(item)).joined(separator: " · "))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(.caption)
            .foregroundStyle(secondary)
        }
    }

    /// After the card's name: "checked off" for one checked here, else a goal's total, its
    /// day ("today", "tomorrow", "Friday", "Tuesday · late", "was Thursday": a day or a date in this week, as
    /// the cards say it, no date), or a later date ("until Fri, Dec 25"), and "every year";
    /// a list's count.
    func detail(_ item: WeekOverview.Item) -> [String] {
        let task = item.task
        if kept.contains(task.id) && task.isCompleted { return ["checked off"] }
        var parts: [String] = []
        if task.taskType == .goal {
            // A Day goal counts days ("2/3 days").
            let unit = task.isDayGoal ? "" : task.goalUnitLabel.map { " \($0)" } ?? ""
            // In the current week, a Day goal says today's ("1/2 today").
            let today = store.isCurrentWeek(week) ? store.currentDay : nil
            parts.append(task.goalTarget == nil ? "no target yet" : "\(task.goalShownFraction(today: today, calendar: store.calendar))\(unit)")
        }
        let first = store.firstWeekday
        if let day = task.dueDay(inWeekStarting: week.startDay, firstWeekday: first) {
            if task.hasRunOut(inWeekStarting: week.startDay, today: store.currentDay) {
                // A One-Time task's date gone by: "was Thursday" (not "ran out", 2026-12-08).
                parts.append("was " + dayText(day))
            } else {
                parts.append(dayText(day))
                if task.isLate(inWeekStarting: week.startDay, firstWeekday: first, today: store.currentDay) { parts.append("late") }
            }
            if let date = task.expiresOn, date != day {
                // A deadline's or a bill's is "due", another date's "on" (A3, the switcher study of
                // 2026-12-12; `isDue`).
                parts.append(task.expiresWithWeek ? "by the week's end" : "\(task.isDue ? "due" : "on") \(dateText(date))")
            }
        } else if let date = task.expiresOn, task.isOverdue(today: store.currentDay) {
            // An unpaid bill whose date has gone by: late, as its card says, not "until" a day
            // gone by (Marcus and Linda, the 2026-12-01 study; its own screens said so already).
            parts += [dateText(date), "late"]
        } else if let date = task.expiresOn {
            parts.append(task.expiresWithWeek ? weekText(date) : "until \(dateText(date))")
        }
        if let repeats = task.repeatWords { parts.append(repeats) }
        if task.taskType == .list, !task.subtasks.isEmpty {
            parts.append("\(task.subtasks.filter(\.isCompleted).count) of \(task.subtasks.count)")
        }
        return parts
    }

    private func spokenDetail(_ item: WeekOverview.Item) -> String {
        ([item.categoryName] + detail(item)).joined(separator: ", ")
    }

    /// A day in this week: "today", "tomorrow", else its name ("Friday").
    private func dayText(_ day: DayKey) -> String {
        let today = store.currentDay
        if day == today { return "today" }
        if day == today.adding(days: 1) { return "tomorrow" }
        return day.date(in: store.calendar).formatted(.dateTime.weekday(.wide).locale(.gregorian))
    }

    /// A whole week's date (its last day): "this week" in this page's week, else "until next
    /// week ends", "until the week of Dec 14 ends" ("until the week's end" read as this one's).
    private func weekText(_ last: DayKey) -> String {
        let start = last.adding(days: -6)
        if start == week.startDay { return "this week" }
        if start == week.startDay.adding(days: 7) { return "until next week ends" }
        return "until the week of " + start.date(in: store.calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian)) + " ends"
    }

    /// A date after this week: "Fri, Dec 25".
    private func dateText(_ date: DayKey) -> String {
        date.date(in: store.calendar).formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().locale(.gregorian))
    }
}

/// "Go" at the end of a drop-down row, where a chevron was (the user, 2026-12-12: "it's not
/// clear that tapping on any of the tasks in the sheet will bring the user to that task"),
/// drawn in the row's own button, so the whole row still goes there and VoiceOver hears the
/// row once.
struct GoBadge: View {
    let theme: AppearanceMode
    let rc: RetroColor

    var body: some View {
        RowBadge(title: "Go", color: Theme.accent(theme, rc: rc), theme: theme)
            .hiddenFromVoiceOver()
    }
}

/// A row's small action, the drop-down's Go and Last Week's Go, Drop and Bring (the user,
/// 2026-12-12: Last Week styled as the drop-down): the words in `color` on a capsule of it at
/// 15%; Retro's bracketed capitals in a square outline.
struct RowBadge: View {
    let title: String
    let color: Color
    let theme: AppearanceMode

    var body: some View {
        Group {
            if Theme.isRetro(theme) {
                Text("[\(title.uppercased())]")
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .overlay { RoundedRectangle(cornerRadius: 2).stroke(color, lineWidth: 1) }
            } else {
                Text(title)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(color.opacity(0.15)))
            }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(color)
        .fixedSize()
    }
}

/// Offers its view at most `maxHeight` and takes the size it asks for (`.frame(maxHeight:)`
/// would take the whole height offered, leaving a short list in a tall box).
struct CappedHeight: Layout {
    let maxHeight: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let view = subviews.first else { return .zero }
        return view.sizeThatFits(ProposedViewSize(width: proposal.width, height: min(proposal.height ?? maxHeight, maxHeight)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading,
                              proposal: ProposedViewSize(width: bounds.width, height: bounds.height))
    }

    func explicitAlignment(of guide: HorizontalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGFloat? { nil }
    func explicitAlignment(of guide: VerticalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGFloat? { nil }
}

// MARK: - Reveal From Top

/// The drop-down's way in and out: its bottom edge comes down from the strip, as an open
/// card's edge reveals its contents (a little past its edges, for its shadow).
private struct RevealFromTop: ViewModifier, Animatable {
    var fraction: CGFloat
    var animatableData: CGFloat {
        get { fraction }
        set { fraction = newValue }
    }

    func body(content: Content) -> some View {
        content.mask(alignment: .top) {
            GeometryReader { proxy in
                let margin: CGFloat = 24
                Rectangle()
                    .frame(width: proxy.size.width + margin * 2, height: (proxy.size.height + margin * 2) * fraction)
                    .offset(x: -margin, y: -margin)
            }
        }
    }
}

extension AnyTransition {
    static var revealFromTop: AnyTransition {
        .modifier(active: RevealFromTop(fraction: 0), identity: RevealFromTop(fraction: 1))
    }
}
