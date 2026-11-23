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
            .navigationTitle(retro ? "> LAST_WEEK" : "Last Week")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { SheetDoneButton { dismiss() } }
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
            Text(summary(rollUp))
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                .listRowBackground(rowFill)
        } header: {
            heading(retro ? "LAST_WEEK (\(from.uppercased()))" : "Last Week · Week of \(from)")
        }
        Section {
            GroupSlicer(options: RollUpGroup.allCases, selection: Binding(get: { shown }, set: { group = $0 }),
                        title: \.title, retroTitle: \.retroTitle, theme: theme, rc: rc, identifier: "Last week group")
                // Retro's outlines in from the row's rounded edge, which clipped the first one.
                .padding(retro ? 8 : 0)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
        }
        switch shown {
        case .done: doneSection(rollUp)
        case .carriedOver: carriedOverSection(rollUp)
        case .leftBehind: leftBehindSection(rollUp)
        }
    }

    private func doneSection(_ rollUp: WeekRollUp) -> some View {
        cardSections(rollUp.done, empty: "Nothing checked off last week", footer: nil) { item in
            HStack(spacing: 12) {
                checkbox.accessibilityHidden(true)
                names(item, detail: item.task.taskType == .goal ? "goal met" : nil)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func carriedOverSection(_ rollUp: WeekRollUp) -> some View {
        cardSections(rollUp.carriedOver, empty: "Nothing carried over",
                     footer: "Unfinished last week, so they're in this week too.") { item in
            HStack(spacing: 12) {
                Image(systemName: TaskMode.carryOver.symbol)
                    .foregroundStyle(Theme.taskMode(.carryOver, theme, rc: rc))
                    .frame(width: 22)
                    .accessibilityHidden(true)
                names(item, detail: nil)
                if let onShow {
                    Button { onShow(item) } label: {
                        Text(retro ? "[GO]" : "Go").font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    // Its own tint: without one it showed no capsule beside Drop's.
                    .tint(Theme.accent(theme, rc: rc))
                    .accessibilityLabel("Go to \(item.task.title)")
                    .accessibilityHint("Shows it in \(item.categoryName)")
                }
                Button(role: .destructive) { dropping = item } label: {
                    Text(retro ? "[DROP]" : "Drop").font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .tint(Theme.destructive(theme))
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

    private func leftBehindSection(_ rollUp: WeekRollUp) -> some View {
        cardSections(rollUp.leftBehind, empty: "Nothing left behind",
                     footer: "Not done last week, and not in this one: One-Time tasks, and tasks whose date ran out. Bring one to this week, carrying over until it's done.") { item in
            let ranOut = rollUp.ranOut.contains(item.id)
            HStack(spacing: 12) {
                Image(systemName: ranOut ? "calendar.badge.exclamationmark" : TaskMode.oneTime.symbol)
                    .foregroundStyle(ranOut ? Theme.textSecondary(theme, rc: rc) : Theme.taskMode(.oneTime, theme, rc: rc))
                    .frame(width: 22)
                    .accessibilityHidden(true)
                names(item, detail: ranOut ? ranOutText(item, backOn: rollUp.backOn[item.id]) : nil)
                Button { bring(item, from: rollUp.weekStart, droppingDate: ranOut) } label: {
                    Text(retro ? "[BRING]" : "Bring").font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Bring \(item.task.title) to this week")
                .accessibilityHint("It carries over until it's done")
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
    private func byCard(_ items: [WeekOverview.Item]) -> [CardItems] {
        var cards: [CardItems] = []
        for item in items {
            if let last = cards.indices.last, cards[last].id == item.categoryID {
                cards[last].items.append(item)
            } else {
                cards.append(CardItems(id: item.categoryID, name: item.categoryName, symbol: item.symbol, items: [item]))
            }
        }
        return cards
    }

    private struct CardItems: Identifiable {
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

    private var checkbox: some View {
        Group {
            if retro {
                Text("[X]")
                    .foregroundStyle(Theme.accent(theme, rc: rc))
                    .lineLimit(1)
                    .fixedSize()
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.dotComplete(theme, rc: rc))
            }
        }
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
    private func summary(_ rollUp: WeekRollUp) -> String {
        var parts = ["\(rollUp.done.count) done"]
        if !rollUp.goalsMet.isEmpty { parts[0] += ", \(rollUp.goalsMet.count) \(rollUp.goalsMet.count == 1 ? "goal" : "goals") met" }
        if !rollUp.carriedOver.isEmpty { parts.append("\(rollUp.carriedOver.count) carried over") }
        if !rollUp.leftBehind.isEmpty { parts.append("\(rollUp.leftBehind.count) left behind") }
        return parts.joined(separator: " · ")
    }

    /// "ran out Dec 2", and for one that repeats by its date, "back Jan 15".
    private func ranOutText(_ item: WeekOverview.Item, backOn: DayKey?) -> String {
        func shown(_ day: DayKey) -> String {
            day.date(in: store.calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
        }
        let ran = item.task.expiresOn.map { "ran out \(shown($0))" } ?? "ran out"
        return backOn.map { "\(ran) · back \(shown($0))" } ?? ran
    }

    /// Brings a task left behind into this week, carrying over (`bringIntoCurrentWeek`, as the
    /// past week's mode popup does), one whose date ran out without it. The sheet shows it
    /// moving to Carried Over, so the screen's own pop-up for it isn't needed.
    private func bring(_ item: WeekOverview.Item, from start: DayKey, droppingDate: Bool) {
        withAnimation(.snappy(duration: 0.2)) {
            _ = store.bringIntoCurrentWeek(categoryID: item.categoryID, taskID: item.id, fromWeekStarting: start, mode: .carryOver,
                                           droppingDate: droppingDate)
            store.addedElsewhere = nil
        }
        AccessibilityNotification.Announcement("\(item.task.title) is in this week, carrying over").post()
    }
}

/// Last week's groups, one shown at a time (`LastWeekSheet`).
enum RollUpGroup: String, CaseIterable, Identifiable {
    case done
    case carriedOver
    case leftBehind

    var id: String { rawValue }

    var title: String {
        switch self {
        case .done: "Done"
        case .carriedOver: "Carried Over"
        case .leftBehind: "Left Behind"
        }
    }

    var retroTitle: String {
        switch self {
        case .done: "DONE"
        case .carriedOver: "CARRIED"
        case .leftBehind: "LEFT"
        }
    }

    /// The group it opens on: what may still need doing first, Left Behind (Bring), then
    /// Carried Over (Drop), else Done.
    static func opening(_ rollUp: WeekRollUp) -> RollUpGroup {
        !rollUp.leftBehind.isEmpty ? .leftBehind : !rollUp.carriedOver.isEmpty ? .carriedOver : .done
    }
}
