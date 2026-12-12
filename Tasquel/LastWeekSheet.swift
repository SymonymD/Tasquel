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
    private var rowFill: Color? { Theme.hasOwnBackground(theme) ? Theme.cardFill(theme) : nil }

    var body: some View {
        NavigationStack {
            Group {
                if let rollUp = store.weekRollUp() {
                    List { sections(rollUp) }
                        .retroList(theme)
                        .contentMargins(.bottom, 24, for: .scrollContent)
                        .scrollContentBackground(Theme.hasOwnBackground(theme) ? .hidden : .automatic)
                        .background(Theme.hasOwnBackground(theme) ? Theme.background(theme) : Color.clear)
                        .animation(.snappy(duration: 0.25), value: rollUp)
                        .animation(.snappy(duration: 0.25), value: group)
                        .onAppear { if group == nil { group = .opening(rollUp) } }
                } else {
                    Text("Nothing from last week")
                        .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Theme.hasOwnBackground(theme) ? Theme.background(theme) : Color.clear)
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
    }

    // MARK: Sections

    /// The summary, the slicer, and one group: Done (goals met named), Carried Over (Drop) or
    /// Left Behind (Bring). All three at once had "the same cognitive overload as the week
    /// sheet had" (the user, 2026-11-23), so it's sliced as the drop-down is (`GroupSlicer`).
    @ViewBuilder
    private func sections(_ rollUp: WeekRollUp) -> some View {
        let from = rollUp.weekStart.date(in: store.calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
        let shown = group ?? RollUpGroup.opening(rollUp)
        Section {
            Text(Self.summary(rollUp))
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                .listRowBackground(rowFill)
        } header: {
            // After a break, every week since the app was last opened (`WeekRollUp.coversWeeks`).
            // Not "Last Week" again under the sheet's title (the review's B7).
            heading(rollUp.coversWeeks || rollUp.isSinceBreak ? (retro ? "SINCE (\(from.uppercased()))" : "Since the Week of \(from)")
                    : retro ? "WEEK_OF (\(from.uppercased()))" : "Week of \(from)")
        }
        Section {
            GroupSlicer(options: RollUpGroup.allCases, selection: Binding(get: { shown }, set: { group = $0 }),
                        title: \.title, shortTitle: \.shortTitle, retroTitle: \.retroTitle, theme: theme, rc: rc,
                        identifier: "Last week group")
                // Retro's outlines in from the row's rounded edge, which clipped the first one.
                .padding(retro ? 8 : 0)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
        }
        switch shown {
        case .done: doneSection(rollUp)
        case .goals: goalsSection(rollUp)
        case .carriedOver: carriedOverSection(rollUp)
        case .leftBehind: leftBehindSection(rollUp)
        }
    }

    /// Done's words when nothing was checked off: Goals has more to say when the summary has a
    /// goal partway, or a limit partly kept or over (its groups, so the two can't disagree).
    static func doneEmptyText(_ rollUp: WeekRollUp) -> String {
        rollUp.goalsPartway.isEmpty && rollUp.limitsPartway.isEmpty && rollUp.limitsOver.isEmpty
            ? "Nothing checked off last week" : "Nothing checked off; Goals has how far each one got"
    }

    private func doneSection(_ rollUp: WeekRollUp) -> some View {
        cardSections(rollUp.done, empty: Self.doneEmptyText(rollUp), footer: nil) { item in
            HStack(spacing: 12) {
                checkbox.accessibilityHidden(true)
                names(item, detail: inWeek(item, rollUp, item.task.taskType == .goal ? (item.task.isLimitGoal ? "kept under" : "goal met") : nil))
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// Every goal, with how far it got: "met · 5 of 5 days", "2 of 5 days", "16.5 of 25 km".
    private func goalsSection(_ rollUp: WeekRollUp) -> some View {
        cardSections(rollUp.goals, empty: "No goals last week", footer: "How far each goal got last week.") { item in
            HStack(spacing: 12) {
                goalRing(item.task).accessibilityHidden(true)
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

    private func goalRing(_ task: ChecklistTask) -> some View {
        ZStack {
            Circle().stroke(Theme.textTertiary(theme, rc: rc), lineWidth: 2.5)
            Circle().trim(from: 0, to: task.doneShare)
                .stroke(task.goalIsComplete ? Theme.dotComplete(theme, rc: rc) : Theme.accent(theme, rc: rc),
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: 20, height: 20)
        .frame(width: 22)
    }

    private func carriedOverSection(_ rollUp: WeekRollUp) -> some View {
        cardSections(rollUp.carriedOver, empty: "Nothing carried over",
                     footer: "Unfinished last week, so they're in this week too.") { item in
            HStack(spacing: 12) {
                Image(systemName: TaskMode.carryOver.symbol)
                    .foregroundStyle(Theme.taskMode(.carryOver, theme, rc: rc))
                    .frame(width: 22)
                    .accessibilityHidden(true)
                nameAndButtons {
                names(item, detail: nil)
                HStack(spacing: 12) {
                if let onShow {
                    Button { onShow(item) } label: {
                        Text(retro ? "[GO]" : "Go").font(.subheadline.weight(.semibold)).touchHeight()
                    }
                    // Its own tint: without one it showed no capsule beside Drop's.
                    .rowActionStyle(theme, color: Theme.accent(theme, rc: rc))
                    .accessibilityLabel("Go to \(item.task.title)")
                    .accessibilityHint("Shows it in \(item.categoryName)")
                }
                Button(role: .destructive) { dropping = item } label: {
                    Text(retro ? "[DROP]" : "Drop").font(.subheadline.weight(.semibold)).touchHeight()
                }
                .rowActionStyle(theme, color: Theme.destructive(theme))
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
    }

    private func leftBehindSection(_ rollUp: WeekRollUp) -> some View {
        cardSections(rollUp.leftBehind, empty: "Nothing left behind",
                     footer: "Not done last week, and not in this one: One-Time tasks, and tasks whose date went by. Bring one to this week, carrying over until it's done.") { item in
            let ranOut = rollUp.ranOut.contains(item.id)
            HStack(spacing: 12) {
                Image(systemName: ranOut ? "calendar.badge.exclamationmark" : TaskMode.oneTime.symbol)
                    .foregroundStyle(ranOut ? Theme.textSecondary(theme, rc: rc) : Theme.taskMode(.oneTime, theme, rc: rc))
                    .frame(width: 22)
                    .accessibilityHidden(true)
                nameAndButtons {
                names(item, detail: inWeek(item, rollUp, ranOut ? ranOutText(item, backOn: rollUp.backOn[item.id]) : nil))
                Button { bring(item, from: item.weekStart ?? rollUp.weekStart) } label: {
                    Text(retro ? "[BRING]" : "Bring").font(.subheadline.weight(.semibold)).touchHeight()
                }
                .rowActionStyle(theme, color: Theme.accent(theme, rc: rc))
                .accessibilityLabel("Bring \(item.task.title) to this week")
                .accessibilityHint("It carries over until it's done")
                }
            }
        }
    }

    /// A group's tasks by card, each card a section under its icon and name, in the screen's
    /// order (the user, 2026-11-23: "a category pivot"); the group's note under the last.
    @ViewBuilder
    private func cardSections<Row: View>(_ items: [WeekOverview.Item], empty: String, footer: String?,
                                         @ViewBuilder row: @escaping (WeekOverview.Item) -> Row) -> some View {
        if items.isEmpty {
            Section {
                emptyRow(empty)
            } footer: {
                if let footer { Text(footer) }
            }
        } else {
            let cards = byCard(items)
            ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                Section {
                    ForEach(card.items) { item in
                        row(item).listRowBackground(rowFill)
                    }
                } header: {
                    HStack(spacing: 6) {
                        CategoryIcon(symbol: card.symbol)
                            .imageScale(.small)
                            .accessibilityHidden(true)
                        Text(retro ? "[\(card.name.uppercased())]" : card.name)
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    .textCase(nil)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                } footer: {
                    if index == cards.count - 1, let footer { Text(footer) }
                }
            }
        }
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

    private func emptyRow(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(Theme.textSecondary(theme, rc: rc))
            .listRowBackground(rowFill)
    }

    private func heading(_ text: String) -> some View {
        Text(retro ? "[\(text)]" : text)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.textSecondary(theme, rc: rc))
            .textCase(nil)
            .accessibilityAddTraits(.isHeader)
    }

    /// A card's checked dot (`CheckDot`, the review's B3: a ticked circle here).
    private var checkbox: some View {
        CheckDot(isChecked: true, theme: theme, rc: rc)
            .lineLimit(1)
            .fixedSize()
            .frame(minWidth: 22)
    }

    /// The name, and under it `detail`, if any (its card is the section's heading).
    private func names(_ item: WeekOverview.Item, detail: String?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(item.task.title)
                .foregroundStyle(Theme.textPrimary(theme, rc: rc))
            if let detail {
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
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
    /// 2026-12-08, the user's word for a date gone by).
    private func ranOutText(_ item: WeekOverview.Item, backOn: DayKey?) -> String {
        func shown(_ day: DayKey) -> String {
            day.date(in: store.calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
        }
        let ran = item.task.expiresOn.map { "was \(shown($0))" } ?? "date gone by"
        return backOn.map { "\(ran) · back \(shown($0))" } ?? ran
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
