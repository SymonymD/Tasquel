import SwiftUI

// MARK: - Last Week Sheet

/// Last week's roll-up (1.2 step 5, `WeekRollUp`), opened by itself on the first open in a new
/// week (ContentView `openRollUpIfNewWeek`: once a week, and only with something to say):
/// what got done (goals met named), what carried over into this week (each can be dropped)
/// and what was left behind (each can be brought to this week). Its own sheet since the week's
/// tasks moved to the day strip's drop-down (`WeekPanel`, 2026-11-22).
struct LastWeekSheet: View {
    let store: ChecklistStore
    /// Shows a carried-over task in its card (Go): the sheet closes, the card opens, the row
    /// is lit, as from the week's drop-down (the user, 2026-11-23).
    var onShow: ((WeekOverview.Item) -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// A row's name and its buttons: side by side, or at accessibility sizes the buttons under
    /// the name, which beside Go and Drop broke a word a few letters a line ("pre- / scrip- /
    /// tion", Linda, the 2026-12-01 study).
    private var nameAndButtons: AnyLayout {
        dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))
    }
    /// A carried-over task whose Drop is asking first (the user, 2026-11-23).
    @State private var dropping: WeekOverview.Item?
    /// The group shown: set as it opens (`RollUpGroup.opening`), so bringing or dropping the
    /// last of one doesn't switch it under the finger.
    @State private var group: RollUpGroup?

    private var theme: AppearanceMode { store.appearanceMode }
    private var rc: RetroColor { store.retroColor }
    private var retro: Bool { Theme.isRetro(theme) }
    private var secondary: Color { Theme.textSecondary(theme, rc: rc) }
    @ScaledMetric(relativeTo: .body) private var rowHeight: CGFloat = 44

    /// Styled as the week's drop-down (`WeekPanel`; the user, 2026-12-12: "The styling of the
    /// 'Last Week' sheet should match what we've got now for the 'week of' sheet"): one panel in
    /// the card's fill, its captions and hint lines, plain rows with thin lines between, and its
    /// badges for Go, Drop and Bring (`RowBadge`); a grouped list until then, boxed rows, the
    /// system's bordered buttons.
    var body: some View {
        NavigationStack {
            Group {
                if let rollUp = store.weekRollUp() {
                    ScrollView {
                        content(rollUp)
                            .padding(.bottom, 24)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .animation(.snappy(duration: 0.25), value: rollUp)
                    .animation(.snappy(duration: 0.25), value: group)
                    .onAppear { if group == nil { group = .opening(rollUp) } }
                } else {
                    Text("Nothing from last week")
                        .foregroundStyle(secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .sheetTitle("Last Week", theme: theme, rc: rc)
            .toolbar {
                // "Close" to VoiceOver: "Done" is also a group's name (Rosa, the goals study).
                SheetDoneItem(theme: theme, rc: rc, label: "Close") { dismiss() }
            }
        }
        .fontDesign(retro ? .monospaced : nil)
        .tint(retro || Theme.isSeasonal(theme) ? Theme.accent(theme, rc: rc) : nil)
        // The drop-down's own fill and corners (a sheet's grouped gray is lighter in dark mode,
        // and its corners rounder: the user, on the phone, 2026-12-12).
        .presentationBackground(Theme.cardFillOnScreen(theme, dark: colorScheme == .dark))
        .presentationCornerRadius(Theme.cardCornerRadius(theme))
        // The drop-down's outline where its look has one, Retro's and Seasonal's (the user,
        // 2026-12-12: "Retro mode 'last week' missing border").
        .overlay {
            if Theme.cardBorderWidth(theme) > 0 {
                RoundedRectangle(cornerRadius: Theme.cardCornerRadius(theme))
                    .strokeBorder(Theme.cardBorder(theme, rc: rc), lineWidth: Theme.cardBorderWidth(theme))
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }
        }
    }

    // MARK: Sections

    /// The week and its summary, the slicer, and one group: Done (goals met named), Goals,
    /// Carried Over (Go, Drop) or Left Behind (Bring). All at once had "the same cognitive
    /// overload as the week sheet had" (the user, 2026-11-23), so it's sliced as the drop-down
    /// is (`GroupSlicer`).
    @ViewBuilder
    private func content(_ rollUp: WeekRollUp) -> some View {
        let from = rollUp.weekStart.date(in: store.calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
        let shown = group ?? RollUpGroup.opening(rollUp)
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                // After a break, every week since the app was last opened (`WeekRollUp.coversWeeks`).
                // Not "Last Week" again under the sheet's title (the review's B7).
                caption(rollUp.coversWeeks || rollUp.isSinceBreak ? (retro ? "SINCE (\(from.uppercased()))" : "Since the Week of \(from)")
                        : retro ? "WEEK_OF (\(from.uppercased()))" : "Week of \(from)")
                    .accessibilityAddTraits(.isHeader)
                Text(Self.summary(rollUp))
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            GroupSlicer(options: RollUpGroup.allCases, selection: Binding(get: { shown }, set: { group = $0 }),
                        title: \.title, shortTitle: \.shortTitle, retroTitle: \.retroTitle, theme: theme, rc: rc,
                        identifier: "Last week group")
                .padding(.horizontal, 12)
                .padding(.top, 14)
            switch shown {
            case .done: doneSection(rollUp)
            case .goals: goalsSection(rollUp)
            case .carriedOver: carriedOverSection(rollUp)
            case .leftBehind: leftBehindSection(rollUp)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Done's words when nothing was checked off: Goals has more to say when the summary has a
    /// goal partway, or a limit partly kept or over (its groups, so the two can't disagree).
    static func doneEmptyText(_ rollUp: WeekRollUp) -> String {
        rollUp.goalsPartway.isEmpty && rollUp.limitsPartway.isEmpty && rollUp.limitsOver.isEmpty
            ? "Nothing checked off last week" : "Nothing checked off; Goals has how far each one got"
    }

    private func doneSection(_ rollUp: WeekRollUp) -> some View {
        groupList(rollUp.done, caption: "Done last week", empty: Self.doneEmptyText(rollUp), hint: nil) { item in
            HStack(spacing: 10) {
                CheckDot(isChecked: true, theme: theme, rc: rc, size: 20)
                    .lineLimit(1)
                    .fixedSize()
                    .frame(width: 28)
                    .accessibilityHidden(true)
                names(item, detail: inWeek(item, rollUp, item.task.taskType == .goal ? (item.task.isLimitGoal ? "kept under" : "goal met") : nil))
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// Every goal, with how far it got: "met · 5 of 5 days", "2 of 5 days", "16.5 of 25 km".
    private func goalsSection(_ rollUp: WeekRollUp) -> some View {
        groupList(rollUp.goals, caption: "How far each goal got last week", empty: "No goals last week", hint: nil) { item in
            HStack(spacing: 10) {
                goalRing(item.task)
                    .frame(width: 28)
                    .accessibilityHidden(true)
                names(item, detail: inWeek(item, rollUp, Self.howFar(item.task)))
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// A goal's result: "met · 5 of 5 days", "2 of 5 days", "16.5 of 25 km", "45m of 2h 15m";
    /// a limit's, "kept under · 2h 30m of 4h max" or "over · 5h of 4h max". "Over" only when it
    /// went over (a day, or the week); a Day limit short of its days without that was "kept under
    /// on 2 of 5 days", or with nothing logged at all "nothing logged": a week of nothing was
    /// "over · 0 of 5 days" (Nadia, the conflicts study, 2026-11-25).
    static func howFar(_ task: ChecklistTask) -> String {
        let kind = task.goalKind
        let unit = task.goalUnitLabel.map { " \($0)" } ?? ""
        let max = task.isLimitGoal ? " max" : ""
        let amount = task.isDayGoal
            ? "\(task.goalDaysMet) of \(task.goalDaysNeeded) \(task.goalDaysNeeded == 1 ? "day" : "days")"
            : "\(kind.format(task.goalProgress ?? 0)) of \(kind.format(task.goalTarget ?? 0))\(unit)\(max)"
        if task.isLimitGoal {
            if task.goalIsKept { return "kept under · \(amount)" }
            if task.goalWentOver { return "over · \(amount)" }
            return (task.goalProgress ?? 0) > 0 ? "kept under on \(amount)" : "nothing logged · \(amount)"
        }
        return task.goalIsComplete ? "met · \(amount)" : amount
    }

    /// The drop-down's ring: how far it got, in the met green.
    private func goalRing(_ task: ChecklistTask) -> some View {
        ZStack {
            Circle().stroke(Theme.textTertiary(theme, rc: rc).opacity(0.4), lineWidth: 3)
            Circle().trim(from: 0, to: task.doneShare)
                .stroke(Theme.dotComplete(theme, rc: rc), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: 20, height: 20)
    }

    /// Unfinished last week, and apart from them, still to come: carried along to a date after
    /// last week (A4, the switcher study of 2026-12-12: Linda, Jordan and Dana read "Unfinished"
    /// as behind on a date that hadn't come).
    @ViewBuilder
    private func carriedOverSection(_ rollUp: WeekRollUp) -> some View {
        // Still ahead of today, not only of this week's start (the 2026-12-16 review: opened on
        // a Wednesday, Monday's and Tuesday's dates, already late, were "still to come").
        let from = max(rollUp.throughWeek.adding(days: 7), store.currentDay)
        let toCome = rollUp.carriedOver.filter { item in
            item.task.isPastDue != true && item.task.expiresOn.map { $0 >= from } == true
        }
        let unfinished = rollUp.carriedOver.filter { item in !toCome.contains { $0.id == item.id } }
        let hint = onShow == nil ? "Drop takes one out of this week." : "Go shows one in its card. Drop takes it out of this week."
        if !unfinished.isEmpty || toCome.isEmpty {
            groupList(unfinished, caption: "Unfinished last week, so they're in this week too", empty: "Nothing carried over",
                      hint: toCome.isEmpty ? hint : nil) { carriedRow($0) }
        }
        if !toCome.isEmpty {
            groupList(toCome, caption: "Still to come: carried along until their dates", empty: "", hint: hint) { carriedRow($0) }
        }
    }

    private func carriedRow(_ item: WeekOverview.Item) -> some View {
            HStack(spacing: 10) {
                Image(systemName: TaskMode.carryOver.symbol)
                    .foregroundStyle(Theme.taskMode(.carryOver, theme, rc: rc))
                    .frame(width: 28)
                    .accessibilityHidden(true)
                nameAndButtons {
                names(item, detail: nil)
                HStack(spacing: 8) {
                if let onShow {
                    Button { onShow(item) } label: {
                        RowBadge(title: "Go", color: Theme.accent(theme, rc: rc), theme: theme).touchHeight()
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Go to \(item.task.title)")
                    .accessibilityHint("Shows it in \(item.categoryName)")
                }
                Button(role: .destructive) { dropping = item } label: {
                    RowBadge(title: "Drop", color: Theme.destructive(theme), theme: theme).touchHeight()
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Drop \(item.task.title)")
                .accessibilityHint("Asks, then deletes it from this week")
                // On the button, so the question points at it (iOS 26 shows it as a popover).
                .confirmationDialog("Drop “\(item.task.title)” from this week?",
                                    isPresented: Binding(get: { dropping?.id == item.id }, set: { if !$0 { dropping = nil } }),
                                    titleVisibility: .visible) {
                    Button("Drop", role: .destructive) {
                        withAnimation(.snappy(duration: 0.2)) { store.deleteTask(categoryID: item.categoryID, taskID: item.id) }
                        dropping = nil
                    }
                    Button("Cancel", role: .cancel) { dropping = nil }
                } message: {
                    Text("It's taken out of this week and stops carrying over. Last week keeps it.")
                }
                }
                }
            }
    }

    private func leftBehindSection(_ rollUp: WeekRollUp) -> some View {
        groupList(rollUp.leftBehind, caption: "Not done last week, and not in this one", empty: "Nothing left behind",
                  hint: "One-Time tasks, and tasks whose date went by. Bring one to this week, carrying over until it's done.") { item in
            let ranOut = rollUp.ranOut.contains(item.id)
            HStack(spacing: 10) {
                Image(systemName: ranOut ? "calendar.badge.exclamationmark" : TaskMode.oneTime.symbol)
                    .foregroundStyle(ranOut ? secondary : Theme.taskMode(.oneTime, theme, rc: rc))
                    .frame(width: 28)
                    .accessibilityHidden(true)
                nameAndButtons {
                names(item, detail: inWeek(item, rollUp, ranOut ? ranOutText(item, backOn: rollUp.backOn[item.id], missed: rollUp.missed[item.id]) : nil))
                Button {
                    if rollUp.notedMissed.contains(item.id) { bringMissed(item) } else { bring(item, from: item.weekStart ?? rollUp.weekStart) }
                } label: {
                    RowBadge(title: "Bring", color: Theme.accent(theme, rc: rc), theme: theme).touchHeight()
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Bring \(item.task.title) to this week")
                .accessibilityHint("It carries over until it's done")
                }
            }
        }
    }

    /// A group as the drop-down shows one: a caption saying what's listed (or that nothing
    /// is), its tasks by card, each card's under its icon and name in the screen's order (the
    /// user, 2026-11-23: "a category pivot"), and a hint line under them.
    @ViewBuilder
    private func groupList<Row: View>(_ items: [WeekOverview.Item], caption text: String, empty: String, hint: String?,
                                      @ViewBuilder row: @escaping (WeekOverview.Item) -> Row) -> some View {
        caption(items.isEmpty ? empty : text)
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, items.isEmpty ? 14 : 0)
        if !items.isEmpty {
            ForEach(byCard(items)) { card in
                HStack(spacing: 6) {
                    CategoryIcon(symbol: card.symbol)
                        .imageScale(.small)
                    Text(retro ? "[\(card.name.uppercased())]" : card.name)
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(secondary)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 2)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                ForEach(Array(card.items.enumerated()), id: \.element.id) { index, item in
                    row(item)
                        .frame(maxWidth: .infinity, minHeight: rowHeight, alignment: .leading)
                        .padding(.leading, 10)
                        .padding(.trailing, 14)
                        .padding(.vertical, 2)
                        .overlay(alignment: .bottom) {
                            if index < card.items.count - 1 {
                                Rectangle()
                                    .fill(Theme.textTertiary(theme, rc: rc).opacity(0.3))
                                    .frame(height: 0.5)
                                    .padding(.leading, 50)
                                    .hiddenFromVoiceOver()
                            }
                        }
                }
            }
            if let hint {
                Text(hint)
                    .font(.caption)
                    .foregroundStyle(secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
            }
        }
    }

    /// The drop-down's caption: "Week of Nov 30", "Nothing carried over"; Retro's "> …".
    private func caption(_ text: String) -> some View {
        Text(retro ? "> \(text)" : text)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// Consecutive items of one card together (they come in the cards' order).
    private func byCard(_ items: [WeekOverview.Item]) -> [CardItems] { Self.byCard(items) }

    /// Rows under their card, by the card's name: a card's ID changes every week, so after a
    /// break the same card from two weeks was two sections, two "Orders" (Priya, the switcher
    /// study 2026-12-07). Cards in the order they first come.
    static func byCard(_ items: [WeekOverview.Item]) -> [CardItems] {
        var cards: [CardItems] = []
        for item in items {
            if let at = cards.firstIndex(where: { $0.name.caseInsensitiveCompare(item.categoryName) == .orderedSame }) {
                cards[at].items.append(item)
            } else {
                cards.append(CardItems(id: item.categoryID, name: item.categoryName, symbol: item.symbol, items: [item]))
            }
        }
        return cards
    }

    struct CardItems: Identifiable {
        let id: UUID
        let name: String
        let symbol: String
        var items: [WeekOverview.Item]
    }

    /// The name, and under it `detail`, if any (its card is the heading above).
    private func names(_ item: WeekOverview.Item, detail: String?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(item.task.title)
                .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                .fixedSize(horizontal: false, vertical: true)
            if let detail {
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// "5 done, 2 goals met · 1 carried over · 2 left behind".
    /// What got done first: goals met and partway, the days hit, limits kept and gone over,
    /// then tasks done (none of them left out, but "0 done" never leads: after a week of effort
    /// on goals it read as failure to five testers, the goals studies, 2026-11-23 and 24).
    /// Limits are counted as limits: one over was "1 goal partway", its days "days hit" (the
    /// 2026-11-26 review).
    static func summary(_ rollUp: WeekRollUp) -> String {
        var parts: [String] = []
        let met = rollUp.goalsMet.count, partway = rollUp.goalsPartway.count
        let kept = rollUp.limitsKept.count, over = rollUp.limitsOver.count
        if met > 0 { parts.append("\(met) \(met == 1 ? "goal" : "goals") met") }
        if partway > 0 { parts.append("\(partway) \(partway == 1 ? "goal" : "goals") partway") }
        let dayGoals = rollUp.goals.map(\.task).filter { $0.isDayGoal && !$0.isLimitGoal }
        if !dayGoals.isEmpty {
            let hit = dayGoals.map(\.goalDaysMet).reduce(0, +), needed = dayGoals.map(\.goalDaysNeeded).reduce(0, +)
            parts.append("\(hit) of \(needed) days hit")
        }
        if kept > 0 { parts.append("\(kept) \(kept == 1 ? "limit" : "limits") kept") }
        let partly = rollUp.limitsPartway.map(\.task)
        if !partly.isEmpty {
            let keptDays = partly.map(\.goalDaysMet).reduce(0, +), needed = partly.map(\.goalDaysNeeded).reduce(0, +)
            parts.append("\(partly.count) \(partly.count == 1 ? "limit" : "limits") kept on \(keptDays) of \(needed) days")
        }
        if over > 0 { parts.append("\(over) \(over == 1 ? "limit" : "limits") over") }
        let tasksDone = rollUp.done.count - met - kept
        if tasksDone > 0 || parts.isEmpty { parts.append("\(tasksDone) done") }
        if !rollUp.carriedOver.isEmpty { parts.append("\(rollUp.carriedOver.count) carried over") }
        if !rollUp.leftBehind.isEmpty { parts.append("\(rollUp.leftBehind.count) left behind") }
        return parts.joined(separator: " · ")
    }

    /// `detail`, and when Last Week covers more than one week, the item's: "2 of 3 · week of
    /// Dec 21" (a goal is there once a week).
    private func inWeek(_ item: WeekOverview.Item, _ rollUp: WeekRollUp, _ detail: String?) -> String? {
        guard rollUp.coversWeeks, let start = item.weekStart else { return detail }
        let week = "week of " + start.date(in: store.calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
        return detail.map { "\($0) · \(week)" } ?? week
    }

    /// "was Dec 2", and for one that repeats by its date, "back Jan 15" ("ran out" until
    /// 2026-12-08, the user's word for a date gone by). A repeat's dates missed (a late one
    /// that gave way to its next, or dates gone by while the app wasn't opened): "missed Dec
    /// 23, Dec 26 · next Jan 1" (the user's pick (b), the switcher study of 2026-12-12).
    private func ranOutText(_ item: WeekOverview.Item, backOn: DayKey?, missed: [DayKey]?) -> String {
        func shown(_ day: DayKey) -> String {
            day.date(in: store.calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
        }
        if let missed, !missed.isEmpty {
            let days = missed.count > 4
                ? missed.prefix(3).map(shown).joined(separator: ", ") + " and \(missed.count - 3) more"
                : missed.map(shown).joined(separator: ", ")
            return backOn.map { "missed \(days) · next \(shown($0))" } ?? "missed \(days)"
        }
        let ran = item.task.expiresOn.map { "was \(shown($0))" } ?? "date gone by"
        return backOn.map { "\(ran) · back \(shown($0))" } ?? ran
    }

    /// Bring on dates missed while the app wasn't opened: the task into this week, carrying
    /// over (`bringMissed`).
    private func bringMissed(_ item: WeekOverview.Item) {
        withAnimation(.snappy(duration: 0.2)) {
            _ = store.bringMissed(taskID: item.id)
            store.addedElsewhere = nil
        }
        AccessibilityNotification.Announcement("\(item.task.title) is in this week, carrying over").post()
    }

    /// Brings a task left behind into this week, carrying over (`bringIntoCurrentWeek`, as the
    /// past week's mode popup does), one whose date ran out without it. The sheet shows it
    /// moving to Carried Over, so the screen's own pop-up for it isn't needed.
    private func bring(_ item: WeekOverview.Item, from start: DayKey) {
        withAnimation(.snappy(duration: 0.2)) {
            _ = store.bringIntoCurrentWeek(categoryID: item.categoryID, taskID: item.id, fromWeekStarting: start, mode: .carryOver)
            store.addedElsewhere = nil
        }
        AccessibilityNotification.Announcement("\(item.task.title) is in this week, carrying over").post()
    }
}

/// Last week's groups, one shown at a time (`LastWeekSheet`).
enum RollUpGroup: String, CaseIterable, Identifiable {
    case done
    case goals
    case carriedOver
    case leftBehind

    var id: String { rawValue }

    var title: String {
        switch self {
        case .done: "Done"
        case .goals: "Goals"
        case .carriedOver: "Carried Over"
        case .leftBehind: "Left Behind"
        }
    }

    /// Where the titles don't all fit side by side (`GroupSlicer`).
    var shortTitle: String {
        switch self {
        case .carriedOver: "Carried"
        case .leftBehind: "Left"
        default: title
        }
    }

    var retroTitle: String {
        switch self {
        case .done: "DONE"
        case .goals: "GOALS"
        case .carriedOver: "CARRIED"
        case .leftBehind: "LEFT"
        }
    }

    /// The group it opens on: what may still need doing first, Left Behind (Bring), then
    /// Carried Over (Drop), then Goals when one wasn't met, else Done.
    static func opening(_ rollUp: WeekRollUp) -> RollUpGroup {
        if !rollUp.leftBehind.isEmpty { return .leftBehind }
        if !rollUp.carriedOver.isEmpty { return .carriedOver }
        return rollUp.goals.contains { !$0.task.goalWasMet } ? .goals : .done
    }
}
