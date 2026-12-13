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

/// A repeating task's Skip, under the task while it counts down (`ChecklistStore.pendingSkips`;
/// the user, 2026-12-12: the bottom message's Undo "is not obvious enough and inconveniently
/// placed"): "Skipping this week · 5", 4, 3, 2, 1, then the task goes; Undo keeps it, Confirm
/// skips it now. Undo is the filled one, so it's the one seen. The task above is faded and
/// takes no taps meanwhile. With VoiceOver there's no count: it waits for Undo or Confirm.
struct SkipCountdownRow: View {
    let skip: ChecklistStore.PendingSkip
    let title: String
    let store: ChecklistStore

    @State private var count: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var theme: AppearanceMode { store.appearanceMode }
    private var rc: RetroColor { store.retroColor }
    private var retro: Bool { Theme.isRetro(theme) }

    /// What it skips: "this week", or a date that repeats, "Fri, Dec 18" (`PendingSkip.date`).
    private var what: String { skip.date.map { store.dayWords($0) } ?? "this week" }

    private var words: String {
        let words = "Skipping \(what)"
        let shown = count.map { "\(words) · \($0)" } ?? words
        return retro ? shown.uppercased() : shown
    }

    var body: some View {
        // The buttons beside the words where they fit, else under them.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                label
                Spacer(minLength: 4)
                buttons
            }
            VStack(alignment: .leading, spacing: 6) {
                label
                buttons
            }
        }
        .padding(.leading, 24 * expandedCardScale)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Gone with the task as it bounces away.
        .opacity(skip.isVanishing ? 0 : 1)
        .allowsHitTesting(!skip.isVanishing)
        .accessibilityElement(children: .contain)
        .task(id: skip.token) { await countDown() }
    }

    private var label: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "forward.end")
                .foregroundStyle(Theme.accent(theme, rc: rc))
                .hiddenFromVoiceOver()
            Text(words)
                .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                .contentTransition(reduceMotion ? .identity : .numericText(countsDown: true))
                .fixedSize()
                .accessibilityLabel("\(title), skipping \(what)")
                .accessibilityIdentifier("Skipping \(title)")
        }
        .font(.expandedCard(.subheadline, design: retro ? .monospaced : .default))
    }

    private var buttons: some View {
        HStack(spacing: 10) {
            Button { undo() } label: {
                Text(retro ? "[UNDO]" : "Undo")
                    .foregroundStyle(retro ? Theme.textPrimary(theme, rc: rc) : Theme.onAccent(theme))
                    .padding(.horizontal, retro ? 0 : 14)
                    .padding(.vertical, retro ? 0 : 6)
                    .background {
                        if !retro { Capsule().fill(Theme.accent(theme, rc: rc)) }
                    }
            }
            .accessibilityLabel("Undo skipping \(title)")
            .accessibilityIdentifier("Undo skipping \(title)")
            Button { confirm() } label: {
                Text(retro ? "[CONFIRM]" : "Confirm")
                    .foregroundStyle(retro ? Theme.textSecondary(theme, rc: rc) : Theme.accent(theme, rc: rc))
                    .padding(.horizontal, retro ? 0 : 14)
                    .padding(.vertical, retro ? 0 : 6)
                    .background {
                        if !retro { Capsule().stroke(Theme.accent(theme, rc: rc), lineWidth: 1.5) }
                    }
            }
            .accessibilityLabel("Confirm skipping \(title)")
            .accessibilityIdentifier("Confirm skipping \(title)")
        }
        .buttonStyle(.plain)
        .font(.expandedCard(.subheadline, weight: .semibold, design: retro ? .monospaced : .default))
        .fixedSize()
        .touchHeight()
    }

    /// 5, 4, 3, 2, 1 from when it ends (so a card closed and opened again shows the time left),
    /// then skipped.
    private func countDown() async {
        guard let ends = skip.ends else { return }
        while true {
            let left = ends.timeIntervalSinceNow
            guard left > 0 else { break }
            let shown = Int(left.rounded(.up))
            if count != shown { withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) { count = shown } }
            // Until the number shown drops.
            try? await Task.sleep(for: .seconds(max(0.05, left - Double(shown - 1))))
            guard !Task.isCancelled else { return }
        }
        vanish()
    }

    /// The task bounces away (`SkipVanish`), then it's skipped, the rows under it moving up. With
    /// Reduce Motion it fades.
    private func vanish() {
        let taskID = skip.taskID, token = skip.token, store = store
        guard !reduceMotion else {
            withAnimation(.easeOut(duration: 0.2)) { store.confirmSkip(taskID, token: token) }
            return
        }
        withAnimation(.linear(duration: SkipVanish.duration)) {
            store.beginSkipVanish(taskID, lasting: SkipVanish.duration)
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(SkipVanish.duration))
            withAnimation(.snappy(duration: 0.3)) { store.confirmSkip(taskID, token: token) }
        }
    }

    private func undo() {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) { store.cancelSkip(skip.taskID) }
        AccessibilityNotification.Announcement(skip.date == nil ? "\(title) stays this week" : "\(title) keeps \(what)").post()
    }

    private func confirm() {
        vanish()
        AccessibilityNotification.Announcement("\(title) skipped \(skip.date == nil ? "this week" : what)").post()
    }
}

/// A skipped task going (the user, 2026-12-12: "animate the task's vanishing by shrinking it
/// before it disappears, with a bounce progression"): it swells a little, dips, bounces back,
/// then shrinks away, fading at the last. One linear `progress`, 0 to 1 over `duration`, mapped
/// to the bounce here, so the whole thing is one animation.
struct SkipVanish: ViewModifier, Animatable {
    static let duration = 0.6
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content
            .scaleEffect(Self.scale(progress))
            .opacity(Self.opacity(progress))
    }

    /// Its stages: (start, end, from, to). Up to 106%, down to 84%, back to 92%, then away.
    private static let stages: [(Double, Double, Double, Double)] = [
        (0, 0.18, 1, 1.06), (0.18, 0.38, 1.06, 0.84), (0.38, 0.52, 0.84, 0.92), (0.52, 1, 0.92, 0.02),
    ]

    static func scale(_ progress: Double) -> Double {
        for (start, end, from, to) in stages where progress <= end {
            let t = max(0, min(1, (progress - start) / (end - start)))
            // The last stage speeds up as it goes; the others ease in and out.
            let eased = end == 1 ? t * t : 0.5 - cos(t * .pi) / 2
            return from + (to - from) * eased
        }
        return stages.last?.3 ?? 0
    }

    static func opacity(_ progress: Double) -> Double {
        progress < 0.7 ? 1 : max(0, 1 - (progress - 0.7) / 0.3)
    }
}
