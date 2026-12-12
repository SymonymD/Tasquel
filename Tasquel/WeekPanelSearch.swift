import SwiftUI
import UIKit

// MARK: - Search in the drop-down

/// Search across weeks (1.3 step 7; 5 of 6 testers asked for it, the 2026-12-01 study), in the
/// week's drop-down itself (the user, 2026-12-03: a sheet of its own showed its ✓ screen for a
/// moment as it opened, and its ✕ left that screen behind to close). The magnifying glass at
/// the end of the groups' row turns the row into a search field with ✕ after it
/// (`WeekPanelSearchField`), and the results take the place of the group's list
/// (`WeekPanelSearchResults`); ✕ puts the groups back. The words find tasks by name or by a
/// list item or sub-task (`ChecklistStore.search`), each task once, at this week's copy if it
/// has one. A row says its card and week; a tap shows the task there, as the drop-down's rows
/// do (`ContentView.showInCard`).

/// The search field and its ✕, in the groups' row's place, as tall as the groups' picker.
struct WeekPanelSearchField: View {
    @Binding var words: String
    let theme: AppearanceMode
    let rc: RetroColor
    let onClose: () -> Void
    /// What the empty field says, and what its ✕ does to VoiceOver (Help's search has its own).
    var placeholder = "Tasks and list items"
    var closeHint = "Shows the groups again"
    @FocusState private var isFocused: Bool
    @ScaledMetric(relativeTo: .body) private var height: CGFloat = 44

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    .hiddenFromVoiceOver()
                TextField(placeholder, text: $words)
                    .focused($isFocused)
                    .submitLabel(.search)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .onSubmit { isFocused = false }
                    .accessibilityLabel("Search")
                    .accessibilityIdentifier("Search field")
            }
            .frame(minHeight: height - 10)
            .cardField(theme, rc: rc)
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.accent(theme, rc: rc))
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close Search")
            .accessibilityHint(closeHint)
        }
        // The keyboard comes with it.
        .onAppear { isFocused = true }
    }
}

/// What the words find, under a caption, in the group's list's place: as tall as its rows up
/// to `maxListHeight`, then it scrolls, and with the keyboard up no lower than its top
/// (`keyboardTop`, in the window's coordinates).
struct WeekPanelSearchResults: View {
    let store: ChecklistStore
    let words: String
    let maxListHeight: CGFloat
    let keyboardTop: CGFloat?
    let onShow: (WeekOverview.Item) -> Void
    @State private var listTop: CGFloat = 0
    @ScaledMetric(relativeTo: .body) private var rowHeight: CGFloat = 44

    private var theme: AppearanceMode { store.appearanceMode }
    private var rc: RetroColor { store.retroColor }
    private var retro: Bool { Theme.isRetro(theme) }
    private var secondary: Color { Theme.textSecondary(theme, rc: rc) }

    var body: some View {
        let typed = words.trimmingCharacters(in: .whitespacesAndNewlines)
        let results = store.search(typed)
        VStack(alignment: .leading, spacing: 0) {
            Text(caption(typed, count: results.count))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, results.isEmpty ? 14 : 4)
                .accessibilityIdentifier("Search caption")
            if !results.isEmpty {
                CappedHeight(maxHeight: listHeight) {
                    ViewThatFits(in: .vertical) {
                        rows(results)
                        ScrollView { rows(results) }
                            .scrollBounceBehavior(.basedOnSize)
                            .scrollDismissesKeyboard(.immediately)
                    }
                }
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { listTop = $0 }
                .padding(.bottom, keyboardTop == nil ? 0 : 8)
                // Under the keyboard while it's up; there once it's down.
                if keyboardTop == nil {
                    Text("Tap one to see it in its card.")
                        .font(.caption)
                        .foregroundStyle(secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 16)
                        .padding(.top, 6)
                        .padding(.bottom, 12)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    /// Down to 8pt above the keyboard while it's up, at least two rows.
    private var listHeight: CGFloat {
        guard let keyboardTop, listTop > 0 else { return maxListHeight }
        return min(maxListHeight, max(rowHeight * 2, keyboardTop - listTop - 8))
    }

    /// What to type, how many were found, or that nothing was.
    private func caption(_ typed: String, count: Int) -> String {
        let text = typed.isEmpty ? "Find a task in any week by its name, or by an item in a list."
            : count == 0 ? "Nothing matches “\(typed)”"
            : "\(count) found"
        return retro ? "> \(text)" : text
    }

    private func rows(_ results: [SearchResult]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(results.enumerated()), id: \.element.id) { index, result in
                row(result)
                    .overlay(alignment: .bottom) {
                        if index < results.count - 1 {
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

    /// As the drop-down's rows: its checkbox's look (only a look: the task may be in another
    /// week), its name, its card, its week and the item that matched, and a chevron.
    private func row(_ result: SearchResult) -> some View {
        let task = result.item.task
        let done = isDone(task)
        return Button { onShow(result.item) } label: {
            HStack(spacing: 10) {
                // A card's checkbox (`CheckDot`, the review's B3).
                CheckDot(isChecked: done, theme: theme, rc: rc, size: 20)
                    .lineLimit(1)
                    .fixedSize()
                    .frame(width: 28)
                .hiddenFromVoiceOver()
                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title)
                        .foregroundStyle(done ? secondary : Theme.textPrimary(theme, rc: rc))
                        .strikethrough(done && !retro, color: secondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 4) {
                        CategoryIcon(symbol: result.item.symbol)
                            .imageScale(.small)
                        Text(details(result).joined(separator: " · "))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .font(.caption)
                    .foregroundStyle(secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textTertiary(theme, rc: rc))
                    .hiddenFromVoiceOver()
            }
            .frame(maxWidth: .infinity, minHeight: rowHeight, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.leading, 10)
        .padding(.trailing, 14)
        .padding(.vertical, 2)
        .accessibilityLabel(task.title)
        .accessibilityValue((details(result) + [done ? "done" : "not done"]).joined(separator: ", "))
        .accessibilityHint("Shows it in \(result.item.categoryName)")
        .accessibilityIdentifier("Search result \(task.title)")
    }

    /// "Errands", "Next week", "has Oat milk".
    private func details(_ result: SearchResult) -> [String] {
        [result.item.categoryName, weekWords(result.item.weekStart)] + (result.matchedItem.map { ["has \($0)"] } ?? [])
    }

    /// This week, Next week, Last week, else "Week of Mar 9".
    private func weekWords(_ start: DayKey?) -> String {
        guard let start else { return "" }
        let current = store.weekStartDay(containing: store.currentDate)
        switch current.days(to: start) {
        case 0: return "This week"
        case 7: return "Next week"
        case -7: return "Last week"
        default: return Week(startDay: start).displayTitle(now: store.currentDate)
        }
    }
}

/// The keyboard's top in the window while it's up, nil while it's down, for the drop-down's
/// search results (`WeekPanelSearchResults`); a hardware keyboard's short bar counts too.
struct KeyboardTopReader: ViewModifier {
    @Binding var top: CGFloat?

    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { note in
                top = Self.endFrame(note)?.minY
            }
            // While it's up (the suggestions bar coming or going).
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { note in
                if top != nil, let end = Self.endFrame(note) { top = end.minY }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in top = nil }
    }

    private static func endFrame(_ note: Notification) -> CGRect? {
        note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect
    }
}
