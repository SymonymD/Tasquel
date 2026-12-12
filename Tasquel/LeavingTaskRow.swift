import SwiftUI

/// A task that just left the week on screen for another (`ChecklistStore.leaving`), in its old
/// place in its card: its checkbox and name, faded, and under them "Moving to the week of Dec
/// 14", which counts down, 3, 2, 1, once the pop-up saying where it went has gone, and then it
/// goes (the user, 2026-12-08: the screen followed the task to its week, and "where the fuck
/// did it go!?"). A task added just now has Undo on that line, taking it back from where it
/// went. Nothing else on it takes a tap.
struct LeavingTaskRow: View {
    let leaving: ChecklistStore.LeavingTask
    let store: ChecklistStore

    @State private var count: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var theme: AppearanceMode { store.appearanceMode }
    private var rc: RetroColor { store.retroColor }
    private var retro: Bool { Theme.isRetro(theme) }

    /// "Moving to the week of Dec 14 · 3".
    private var movingText: String {
        let words = "Moving to \(store.weekPhrase(leaving.target))"
        return count.map { "\(words) · \($0)" } ?? words
    }

    var body: some View {
        if leaving.isMovedNote { movedNote } else { leavingRow }
    }

    /// Hide Until's: "Moved to the week of Dec 28" in the slid-away row's place for 3 seconds,
    /// then gone (`ChecklistStore.noteMoved`). VoiceOver already heard where it went.
    private var movedNote: some View {
        let words = "Moved to \(store.weekPhrase(leaving.target))"
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "calendar.badge.clock")
                .foregroundStyle(Theme.accent(theme, rc: rc))
                .hiddenFromVoiceOver()
            Text(retro ? words.uppercased() : words)
                .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel("\(leaving.task.title), moved to \(store.weekPhrase(leaving.target))")
                .accessibilityIdentifier("Moved \(leaving.task.title)")
        }
        .font(.expandedCard(.subheadline, design: retro ? .monospaced : .default))
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: expandedCardControl(36))
        .task {
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.3)) { store.endLeaving(leaving.id) }
        }
    }

    private var leavingRow: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 10 * expandedCardScale) {
                Group {
                    if retro {
                        Text("[ ]")
                            .font(.expandedCard(.subheadline, weight: .bold, design: .monospaced))
                    } else {
                        Circle()
                            .stroke(Theme.textSecondary(theme, rc: rc), lineWidth: 1.5)
                            .frame(width: expandedCardControl(18), height: expandedCardControl(18))
                    }
                }
                .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                Text(leaving.task.title)
                    .font(.expandedCard(.body, design: retro ? .monospaced : .default))
                    .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .opacity(0.45)
            .hiddenFromVoiceOver()
            movingLine
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .task(id: leaving.countsDown) {
            guard leaving.countsDown else { return }
            for second in [3, 2, 1] {
                withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) { count = second }
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
            }
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.3)) { store.endLeaving(leaving.id) }
        }
    }

    private var movingLine: some View {
        // At accessibility sizes the Undo goes under the words, as the add note's does.
        let stacks = dynamicTypeSize.isAccessibilitySize
        let layout = stacks ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "calendar.badge.clock")
                    .foregroundStyle(Theme.accent(theme, rc: rc))
                    .hiddenFromVoiceOver()
                Text(retro ? movingText.uppercased() : movingText)
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    .contentTransition(reduceMotion ? .identity : .numericText(countsDown: true))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel("\(leaving.task.title), moving to \(store.weekPhrase(leaving.target))")
                    .accessibilityIdentifier("Leaving \(leaving.task.title)")
            }
            if !stacks { Spacer(minLength: 4) }
            if leaving.canUndo {
                Button(retro ? "[UNDO]" : "Undo") {
                    withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) { store.undoLeaving(leaving.id) }
                    AccessibilityNotification.Announcement("\(leaving.task.title) taken back").post()
                }
                .buttonStyle(.plain)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.accent(theme, rc: rc))
                .fixedSize()
                .touchTarget()
                .accessibilityLabel("Undo adding \(leaving.task.title)")
            }
        }
        .font(.expandedCard(.caption1, design: retro ? .monospaced : .default))
        .padding(.leading, 24 * expandedCardScale)
    }
}
