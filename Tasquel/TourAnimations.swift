import SwiftUI

// Animations for the extra Welcome Tour pages (Settings ▸ Show Welcome Tour): features
// added after the first-launch onboarding. Built from the same `Illustration` parts,
// each a 6-second loop with a still frame for Reduce Motion.

// MARK: - Smart Add Animation
//
// "gym 3x per week" is typed in the card's Add Task field; the bar over the keyboard under the
// card lights as the words are read (its type and mode button showing a goal that repeats, ✨
// Smart Add growing to its words), ✨ Smart Add is tapped, and the words become a repeating goal
// of 3, with the "Added … · Undo" note under it. Since 1.3 Smart Add is on that bar; until then
// the sparkles were a button beside the field, in the card.

struct SmartAddAnimation: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            content(.finished)
        } else {
            KeyframeAnimator(initialValue: Values(), repeating: true) { values in
                content(values)
            } keyframes: { _ in
                Self.timeline
            }
        }
    }

    struct Values {
        var opacity = 0.0
        var typed = 0.0      // how much of the words is typed, 0...1
        var lit = 0.0        // the bar's buttons lit, the words read
        var tap = 0.0        // the tap on the bar's ✨ Smart Add
        var added = 0.0      // the new goal row
        var note = 0.0       // "Added … · Undo"

        static let finished = Values(opacity: 1, typed: 0, lit: 0, tap: 1, added: 1, note: 1)
    }

    static let words = "gym 3x per week"

    @KeyframesBuilder<Values>
    static var timeline: some Keyframes<Values> {
        KeyframeTrack(\.opacity) {
            LinearKeyframe(1, duration: 0.3)
            LinearKeyframe(1, duration: 5.2)
            LinearKeyframe(0, duration: 0.4)
            LinearKeyframe(0, duration: 0.1)
        }
        KeyframeTrack(\.typed) {
            LinearKeyframe(0, duration: 0.4)
            LinearKeyframe(1, duration: 1.4)
            LinearKeyframe(1, duration: 0.7)
            LinearKeyframe(0, duration: 0.05)
            LinearKeyframe(0, duration: 3.45)
        }
        // Lit once "3x" is read, out as the field clears for the next task.
        KeyframeTrack(\.lit) {
            LinearKeyframe(0, duration: 1.4)
            SpringKeyframe(1, duration: 0.3, spring: .bouncy)
            LinearKeyframe(1, duration: 0.85)
            LinearKeyframe(0, duration: 0.2)
            LinearKeyframe(0, duration: 3.25)
        }
        KeyframeTrack(\.tap) {
            LinearKeyframe(0, duration: 2.1)
            LinearKeyframe(1, duration: 0.45)
            LinearKeyframe(1, duration: 3.45)
        }
        KeyframeTrack(\.added) {
            LinearKeyframe(0, duration: 2.5)
            SpringKeyframe(1, duration: 0.4, spring: .bouncy)
            LinearKeyframe(1, duration: 3.1)
        }
        KeyframeTrack(\.note) {
            LinearKeyframe(0, duration: 2.8)
            LinearKeyframe(1, duration: 0.3)
            LinearKeyframe(1, duration: 2.9)
        }
    }

    func content(_ v: Values) -> some View {
        let shown = String(Self.words.prefix(Int((Double(Self.words.count) * v.typed).rounded())))
        return VStack(spacing: 6) {
            // Behind an `AnyView`: nested in full, the drawing's type was 24 deep
            // (`smartAddDrawingDepth`, budget 20).
            AnyView(card(v, shown: shown))
            SmartAddBarDrawing(lit: v.lit, tap: v.tap)
        }
        .frame(width: 240, height: 160)
        .opacity(v.opacity)
        .accessibilityHidden(true)
    }

    /// The card: its Add Task field at the top, the goal Smart Add made and its note.
    private func card(_ v: Values, shown: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Illustration.label("FITNESS")
            // The add-task row, at the card's top: the words being typed.
            HStack(spacing: 6) {
                Image(systemName: "plus.circle").font(.system(size: 9)).foregroundStyle(.secondary)
                HStack(spacing: 1) {
                    // Empty, the field shows its placeholder, as in the app.
                    if shown.isEmpty {
                        Text(verbatim: "Add Task").font(.system(size: 8.5)).foregroundStyle(.tertiary)
                    } else {
                        Text(verbatim: shown).font(.system(size: 8.5))
                        RoundedRectangle(cornerRadius: 0.5).fill(.tint).frame(width: 1, height: 9)
                            .opacity(v.typed < 1 ? 1 : 0.4)
                    }
                }
                .padding(.horizontal, 5)
                .frame(maxWidth: .infinity, minHeight: 15, alignment: .leading)
                .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
            }
            .frame(height: 16)
            // The goal Smart Add made under the field, and its note under it (their room opens
            // together, as in the app; Add Task is at the card's top since 1.3).
            VStack(alignment: .leading, spacing: 0) {
                row {
                    IllustrationCheck(check: 0, progress: 0)
                    Text(verbatim: "Gym").font(.system(size: 8.5, weight: .semibold))
                    Text(verbatim: "0/3").font(.system(size: 7.5, weight: .semibold).monospacedDigit()).foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                    Illustration.icon("target").foregroundStyle(.secondary)
                    Illustration.icon("repeat").foregroundStyle(Illustration.doneColor)
                }
                .opacity(v.added)
                .scaleEffect(0.9 + 0.1 * v.added, anchor: .leading)
                .frame(height: 16 * v.added, alignment: .top)
                HStack(spacing: 4) {
                    Image(systemName: "sparkles").foregroundStyle(.tint)
                    Text(verbatim: "Added Gym · repeating goal of 3").foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                    Text(verbatim: "Undo").fontWeight(.semibold).foregroundStyle(.tint)
                }
                .font(.system(size: 7))
                .opacity(v.note)
                .frame(height: 10 * v.added, alignment: .top)
                .padding(.top, 5 * v.added)
            }
            .clipped()
            row {
                IllustrationCheck(check: 1)
                Illustration.bar(width: 58, check: 1)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(width: 196, alignment: .leading)
        .background(Illustration.cardBackground())
    }

    private func row<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 8) { content() }.frame(height: 16)
    }
}

/// The bar over the keyboard as the Smart Add drawing shows it, with the keys' first row
/// under it: the type and mode button in the middle (a goal that repeats once the words are
/// read, lit), ✨ Smart Add right of it (the sparkle alone until lit, then its words), Done at
/// the right. A view of its own, so the drawing's type stays shallow (`smartAddDrawingDepth`).
struct SmartAddBarDrawing: View {
    var lit: Double
    var tap: Double

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                Spacer(minLength: 0)
                typeAndMode
                smartAdd
                Text(verbatim: "Done").font(.system(size: 8, weight: .semibold)).foregroundStyle(.tint)
                    .padding(.leading, 2)
            }
            .padding(.horizontal, 8)
            .frame(height: 22)
            keys
        }
        .padding(.top, 2)
        .frame(width: 228, height: 36, alignment: .top)
        .background(Color.primary.opacity(0.07),
                    in: UnevenRoundedRectangle(topLeadingRadius: 10, topTrailingRadius: 10, style: .continuous))
        .clipped()
    }

    private var typeAndMode: some View {
        HStack(spacing: 4) {
            Image(systemName: lit > 0.5 ? "target" : "checkmark.circle")
            Image(systemName: lit > 0.5 ? "repeat" : "arrow.uturn.forward")
            Image(systemName: "chevron.down").font(.system(size: 5.5, weight: .bold))
        }
        .font(.system(size: 7.5, weight: .semibold))
        .foregroundStyle(lit > 0.5 ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
        .padding(.horizontal, 10).frame(height: 15)
        .background(.tint.opacity(0.22 * lit), in: Capsule())
        .overlay(Capsule().stroke(lit > 0.5 ? AnyShapeStyle(.tint) : AnyShapeStyle(Color.primary.opacity(0.15)), lineWidth: 1))
    }

    private var smartAdd: some View {
        HStack(spacing: 3) {
            Image(systemName: "sparkles").font(.system(size: 7.5, weight: .bold))
            Text(verbatim: "Smart Add").font(.system(size: 7.5, weight: .semibold))
                .fixedSize()
                .frame(width: 44 * lit, alignment: .leading)
                .opacity(lit)
                .clipped()
        }
        .foregroundStyle(.tint)
        .padding(.horizontal, 6).frame(height: 15)
        .background(.tint.opacity(0.22 * lit), in: Capsule())
        .overlay(Capsule().stroke(.tint.opacity(lit), lineWidth: 1))
        .overlay { Illustration.ripple(tap) }
    }

    /// The keys' first row, cut off by the drawing's edge.
    private var keys: some View {
        HStack(spacing: 3) {
            ForEach(0..<10, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 2).fill(TourCardStyle()).frame(width: 17, height: 12)
            }
        }
    }
}

// MARK: - Tidy Up Animation
//
// A task is deleted and taken back with Undo; then the card is pulled down and let go,
// and it closes.

struct TidyUpAnimation: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            content(.finished)
        } else {
            KeyframeAnimator(initialValue: Values(), repeating: true) { values in
                content(values)
            } keyframes: { _ in
                Self.timeline
            }
        }
    }

    struct Values {
        var opacity = 0.0
        var trashTap = 0.0
        var deleted = 0.0    // the middle task gone
        var toast = 0.0      // "Deleted · Undo"
        var undoTap = 0.0
        var pull = 0.0       // pulled down past the top
        var closed = 0.0

        static let finished = Values(opacity: 1, trashTap: 1, deleted: 0, toast: 0, undoTap: 1, pull: 0, closed: 1)
    }

    @KeyframesBuilder<Values>
    static var timeline: some Keyframes<Values> {
        KeyframeTrack(\.opacity) {
            LinearKeyframe(1, duration: 0.3)
            LinearKeyframe(1, duration: 5.2)
            LinearKeyframe(0, duration: 0.4)
            LinearKeyframe(0, duration: 0.1)
        }
        KeyframeTrack(\.trashTap) {
            LinearKeyframe(0, duration: 0.6)
            LinearKeyframe(1, duration: 0.4)
            LinearKeyframe(1, duration: 5.0)
        }
        KeyframeTrack(\.deleted) {
            LinearKeyframe(0, duration: 0.85)
            CubicKeyframe(1, duration: 0.3)
            LinearKeyframe(1, duration: 1.1)
            SpringKeyframe(0, duration: 0.35, spring: .bouncy)
            LinearKeyframe(0, duration: 3.4)
        }
        KeyframeTrack(\.toast) {
            LinearKeyframe(0, duration: 1.1)
            CubicKeyframe(1, duration: 0.3)
            LinearKeyframe(1, duration: 0.9)
            CubicKeyframe(0, duration: 0.3)
            LinearKeyframe(0, duration: 3.4)
        }
        KeyframeTrack(\.undoTap) {
            LinearKeyframe(0, duration: 1.8)
            LinearKeyframe(1, duration: 0.45)
            LinearKeyframe(1, duration: 3.75)
        }
        KeyframeTrack(\.pull) {
            LinearKeyframe(0, duration: 2.9)
            CubicKeyframe(1, duration: 0.8)
            LinearKeyframe(1, duration: 0.25)
            SpringKeyframe(0, duration: 0.4, spring: .snappy)
            LinearKeyframe(0, duration: 1.65)
        }
        KeyframeTrack(\.closed) {
            LinearKeyframe(0, duration: 3.95)
            SpringKeyframe(1, duration: 0.5, spring: .smooth)
            LinearKeyframe(1, duration: 1.55)
        }
    }

    func content(_ v: Values) -> some View {
        let open = 1 - v.closed
        return ZStack(alignment: .top) {
            // What letting go will do, in the gap the pull opens.
            Label("Release to close all", systemImage: "arrow.down.right.and.arrow.up.left")
                .font(.system(size: 7.5, weight: .semibold))
                .foregroundStyle(.tint)
                .opacity(v.pull)
                .padding(.top, 4)

            HStack(alignment: .top, spacing: 8 * v.closed) {
            VStack(alignment: .leading, spacing: 7 * open) {
                HStack {
                    Illustration.label("ERRANDS")
                    Spacer(minLength: 0)
                    IllustrationCheck(check: 0, faint: true, size: 11)
                }
                VStack(alignment: .leading, spacing: 7) {
                    taskRow(width: 62, check: 1)
                    taskRow(width: 48, check: 0)
                        .overlay(alignment: .trailing) { Illustration.ripple(v.trashTap).offset(x: 10) }
                        .opacity(1 - v.deleted)
                        .frame(height: 16 * (1 - v.deleted), alignment: .top)
                        .clipped()
                    taskRow(width: 54, check: 0)
                }
                .opacity(open)
                .frame(height: (16 * 3 + 14 - 16 * v.deleted) * open, alignment: .top)
                .clipped()
            }
            .padding(12)
            .frame(width: 196 - 84 * v.closed, alignment: .leading)
            .background(Illustration.cardBackground())
                // The grid's other closed card, beside it once everything has closed.
                HStack {
                    Illustration.label("WORK")
                    Spacer(minLength: 0)
                    IllustrationCheck(check: 0, faint: true, size: 11)
                }
                .padding(12)
                .frame(width: 104 * v.closed, alignment: .leading)
                .background(Illustration.cardBackground())
                .opacity(v.closed)
            }
            .offset(y: 22 + 26 * v.pull)

            // "Deleted · Undo", above the bottom bar.
            HStack(spacing: 6) {
                Image(systemName: "trash").foregroundStyle(.secondary)
                Text(verbatim: "Deleted “Milk”").foregroundStyle(.primary)
                Spacer(minLength: 0)
                Text(verbatim: "Undo").fontWeight(.semibold).foregroundStyle(.tint)
                    .overlay { Illustration.ripple(v.undoTap) }
            }
            .font(.system(size: 7.5))
            .padding(.horizontal, 10).padding(.vertical, 6)
            .frame(width: 170)
            .background(Capsule().fill(Color(.tertiarySystemBackground)).shadow(color: .black.opacity(0.15), radius: 4, y: 1))
            .opacity(v.toast)
            .offset(y: 130 + 10 * (1 - v.toast))
        }
        .frame(width: 240, height: 160, alignment: .top)
        .opacity(v.opacity)
        .accessibilityHidden(true)
    }

    private func taskRow(width: CGFloat, check: Double) -> some View {
        HStack(spacing: 8) {
            IllustrationCheck(check: check)
            Illustration.bar(width: width, check: check)
            Spacer(minLength: 0)
            Illustration.icon("trash").foregroundStyle(.red.opacity(0.8))
        }
        .frame(height: 16)
    }
}

// MARK: - Goal Steps Animation
//
// A goal of 100 push-ups with a step of 20 (over 5 days): + is tapped (40 → 60 → 80), − takes one
// back, then + twice reaches 100 and the goal checks itself off.

struct GoalStepsAnimation: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            content(.finished)
        } else {
            KeyframeAnimator(initialValue: Values(), repeating: true) { values in
                content(values)
            } keyframes: { _ in
                Self.timeline
            }
        }
    }

    struct Values {
        var opacity = 0.0
        var progress = 0.4   // of the target, 0...1
        var plusTap = 0.0
        var minusTap = 0.0
        var check = 0.0
        var glow = 0.0

        static let finished = Values(opacity: 1, progress: 1, plusTap: 1, minusTap: 1, check: 1, glow: 0.4)
    }

    @KeyframesBuilder<Values>
    static var timeline: some Keyframes<Values> {
        KeyframeTrack(\.opacity) {
            LinearKeyframe(1, duration: 0.3)
            LinearKeyframe(1, duration: 5.2)
            LinearKeyframe(0, duration: 0.4)
            LinearKeyframe(0, duration: 0.1)
        }
        // + at 0.6 and 1.4, − at 2.2, + at 3.0 and 3.7.
        KeyframeTrack(\.plusTap) {
            LinearKeyframe(0, duration: 0.6)
            LinearKeyframe(1, duration: 0.4)
            LinearKeyframe(0, duration: 0.01)
            LinearKeyframe(0, duration: 0.39)
            LinearKeyframe(1, duration: 0.4)
            LinearKeyframe(1, duration: 1.2)
            LinearKeyframe(0, duration: 0.01)
            LinearKeyframe(1, duration: 0.39)
            LinearKeyframe(0, duration: 0.01)
            LinearKeyframe(0, duration: 0.3)
            LinearKeyframe(1, duration: 0.39)
            LinearKeyframe(1, duration: 1.9)
        }
        KeyframeTrack(\.minusTap) {
            LinearKeyframe(0, duration: 2.2)
            LinearKeyframe(1, duration: 0.4)
            LinearKeyframe(1, duration: 3.4)
        }
        KeyframeTrack(\.progress) {
            LinearKeyframe(0.4, duration: 0.7)
            SpringKeyframe(0.6, duration: 0.3, spring: .snappy)
            LinearKeyframe(0.6, duration: 0.5)
            SpringKeyframe(0.8, duration: 0.3, spring: .snappy)
            LinearKeyframe(0.8, duration: 0.5)
            SpringKeyframe(0.6, duration: 0.3, spring: .snappy)
            LinearKeyframe(0.6, duration: 0.5)
            SpringKeyframe(0.8, duration: 0.3, spring: .snappy)
            LinearKeyframe(0.8, duration: 0.4)
            SpringKeyframe(1.0, duration: 0.3, spring: .snappy)
            LinearKeyframe(1.0, duration: 1.9)
        }
        KeyframeTrack(\.check) {
            LinearKeyframe(0, duration: 4.1)
            SpringKeyframe(1, duration: 0.35, spring: .bouncy)
            LinearKeyframe(1, duration: 1.55)
        }
        KeyframeTrack(\.glow) {
            LinearKeyframe(0, duration: 4.2)
            CubicKeyframe(1, duration: 0.3)
            CubicKeyframe(0.4, duration: 0.5)
            LinearKeyframe(0.4, duration: 1.0)
        }
    }

    func content(_ v: Values) -> some View {
        let amount = Int((v.progress * 100 / 20).rounded()) * 20
        return ZStack {
            Circle()
                .fill(Illustration.doneColor.opacity(0.2))
                .frame(width: 170, height: 170)
                .blur(radius: 18)
                .opacity(v.glow)

            VStack(alignment: .leading, spacing: 8) {
                Illustration.label("FITNESS")
                HStack(spacing: 8) {
                    IllustrationCheck(check: v.check, progress: v.progress)
                    Text(verbatim: "Push-ups").font(.system(size: 8.5, weight: .semibold))
                    Spacer(minLength: 0)
                    Illustration.icon("target").foregroundStyle(.secondary)
                }
                .frame(height: 16)
                // The goal's sliders, the bar and the amount; the steps centered under the bar.
                HStack(spacing: 6) {
                    Image(systemName: "slider.horizontal.3").font(.system(size: 7, weight: .medium)).foregroundStyle(.secondary)
                    VStack(spacing: 5) {
                        Illustration.goalBar(width: Self.barWidth, progress: v.progress, met: v.check > 0.5)
                        HStack(spacing: 3) {
                            Illustration.stepPill("−", filled: false).overlay { Illustration.ripple(v.minusTap) }
                            // Still there at the target: a goal can be beaten.
                            Illustration.stepPill("+20", filled: true).overlay { Illustration.ripple(v.plusTap) }
                        }
                    }
                    .alignmentGuide(VerticalAlignment.center) { $0[.top] + 3 }
                    Text(verbatim: "\(amount)/100").font(.system(size: 7.5, weight: .bold).monospacedDigit())
                    Text(verbatim: "push-ups").font(.system(size: 7)).foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .fixedSize()
                .padding(.leading, 23)
                HStack(spacing: 4) {
                    Text(verbatim: "Step").foregroundStyle(.secondary)
                    Text(verbatim: "20").padding(.horizontal, 4).padding(.vertical, 1)
                        .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 3))
                    Text(verbatim: "set with").foregroundStyle(.secondary)
                    Image(systemName: "slider.horizontal.3").foregroundStyle(.secondary)
                }
                .font(.system(size: 7))
                .padding(.leading, 23)
            }
            .padding(12)
            .frame(width: 196, alignment: .leading)
            .background(Illustration.cardBackground())
        }
        .frame(width: 240, height: 160)
        .opacity(v.opacity)
        .accessibilityHidden(true)
    }

    private static let barWidth: CGFloat = 62
}

#Preview("Smart Add") {
    SmartAddAnimation()
}

#Preview("Tidy up") {
    TidyUpAnimation()
}

#Preview("Goal steps") {
    GoalStepsAnimation()
}

// MARK: - Dates Animation
//
// Help ▸ Dates' graphic (2026-12-06): a task's options give it a day, "Fri" showing after its
// name; another gets a date from a small month, "Dec 25"; a third shows its time, and its bell
// jingles.

struct DatesAnimation: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            content(.finished)
        } else {
            KeyframeAnimator(initialValue: Values(), repeating: true) { values in
                content(values)
            } keyframes: { _ in
                Self.timeline
            }
        }
    }

    struct Values {
        var opacity = 0.0
        var tapDayOptions = 0.0
        var dayMenu = 0.0
        var tapDay = 0.0
        var dayPick = 0.0
        var dayMark = 0.0
        var tapDateOptions = 0.0
        var monthMenu = 0.0
        var tapDate = 0.0
        var datePick = 0.0
        var dateMark = 0.0
        var timeMark = 0.0
        var bell = 0.0

        static let finished = Values(opacity: 1, dayMark: 1, dateMark: 1, timeMark: 1)
    }

    // One loop is 7 seconds. Every track sums to the same length so they stay aligned.
    @KeyframesBuilder<Values>
    static var timeline: some Keyframes<Values> {
        KeyframeTrack(\.opacity) {
            LinearKeyframe(1, duration: 0.3)
            LinearKeyframe(1, duration: 6.2)
            LinearKeyframe(0, duration: 0.4)
            LinearKeyframe(0, duration: 0.1)
        }
        // The first task's options: its day row, Friday picked, "Fri" after its name.
        KeyframeTrack(\.tapDayOptions) {
            LinearKeyframe(0, duration: 0.6)
            LinearKeyframe(1, duration: 0.4)
            LinearKeyframe(0, duration: 0.01)
            LinearKeyframe(0, duration: 5.99)
        }
        KeyframeTrack(\.dayMenu) {
            LinearKeyframe(0, duration: 0.8)
            SpringKeyframe(1, duration: 0.3, spring: .snappy)
            LinearKeyframe(1, duration: 0.9)
            CubicKeyframe(0, duration: 0.2)
            LinearKeyframe(0, duration: 4.8)
        }
        KeyframeTrack(\.tapDay) {
            LinearKeyframe(0, duration: 1.2)
            LinearKeyframe(1, duration: 0.4)
            LinearKeyframe(0, duration: 0.01)
            LinearKeyframe(0, duration: 5.39)
        }
        KeyframeTrack(\.dayPick) {
            LinearKeyframe(0, duration: 1.3)
            SpringKeyframe(1, duration: 0.25, spring: .bouncy)
            LinearKeyframe(1, duration: 5.45)
        }
        KeyframeTrack(\.dayMark) {
            LinearKeyframe(0, duration: 2.15)
            SpringKeyframe(1, duration: 0.35, spring: .bouncy)
            LinearKeyframe(1, duration: 4.5)
        }
        // The second task's calendar: a day of the month picked, "Dec 25" after its name.
        KeyframeTrack(\.tapDateOptions) {
            LinearKeyframe(0, duration: 2.8)
            LinearKeyframe(1, duration: 0.4)
            LinearKeyframe(0, duration: 0.01)
            LinearKeyframe(0, duration: 3.79)
        }
        KeyframeTrack(\.monthMenu) {
            LinearKeyframe(0, duration: 3.0)
            SpringKeyframe(1, duration: 0.3, spring: .snappy)
            LinearKeyframe(1, duration: 0.9)
            CubicKeyframe(0, duration: 0.2)
            LinearKeyframe(0, duration: 2.6)
        }
        KeyframeTrack(\.tapDate) {
            LinearKeyframe(0, duration: 3.5)
            LinearKeyframe(1, duration: 0.4)
            LinearKeyframe(0, duration: 0.01)
            LinearKeyframe(0, duration: 3.09)
        }
        KeyframeTrack(\.datePick) {
            LinearKeyframe(0, duration: 3.6)
            SpringKeyframe(1, duration: 0.25, spring: .bouncy)
            LinearKeyframe(1, duration: 3.15)
        }
        KeyframeTrack(\.dateMark) {
            LinearKeyframe(0, duration: 4.35)
            SpringKeyframe(1, duration: 0.35, spring: .bouncy)
            LinearKeyframe(1, duration: 2.3)
        }
        // The third task's time shows, and its bell jingles.
        KeyframeTrack(\.timeMark) {
            LinearKeyframe(0, duration: 4.9)
            SpringKeyframe(1, duration: 0.35, spring: .bouncy)
            LinearKeyframe(1, duration: 1.75)
        }
        KeyframeTrack(\.bell) {
            LinearKeyframe(0, duration: 5.4)
            LinearKeyframe(16, duration: 0.08)
            LinearKeyframe(-14, duration: 0.08)
            LinearKeyframe(11, duration: 0.08)
            LinearKeyframe(-8, duration: 0.08)
            LinearKeyframe(4, duration: 0.08)
            LinearKeyframe(0, duration: 0.08)
            LinearKeyframe(0, duration: 1.12)
        }
    }

    // The card is 196 wide, centered; its rows' middles are at y 64.5, 89.5 and 114.5, and
    // their icons at x 202.
    private func content(_ v: Values) -> some View {
        ZStack {
            card(v).position(x: 120, y: 80)
            Illustration.ripple(v.tapDayOptions).position(x: 202, y: 64.5)
            dayMenu(v).position(x: 152, y: 88).opacity(v.dayMenu).scaleEffect(0.85 + 0.15 * v.dayMenu)
            Illustration.ripple(v.tapDay).position(x: 167, y: 88)
            Illustration.ripple(v.tapDateOptions).position(x: 202, y: 89.5)
            monthMenu(v).position(x: 168, y: 127).opacity(v.monthMenu).scaleEffect(0.85 + 0.15 * v.monthMenu)
            Illustration.ripple(v.tapDate).position(x: 178, y: 134)
        }
        .frame(width: 240, height: 160)
        .opacity(v.opacity)
        .accessibilityHidden(true)
    }

    private func card(_ v: Values) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Illustration.label("ERRANDS")
            row(icon: "1.circle") {
                Illustration.bar(width: 50)
                mark("calendar", "Fri").shown(v.dayMark)
            }
            row(icon: "calendar") {
                Illustration.bar(width: 44)
                mark("calendar", "Dec 25").shown(v.dateMark)
            }
            row(icon: "arrow.uturn.forward") {
                Illustration.bar(width: 58)
                HStack(spacing: 2) {
                    Image(systemName: "bell.fill")
                        .font(.system(size: 7, weight: .bold))
                        .foregroundStyle(.tint)
                        .rotationEffect(.degrees(v.bell), anchor: .top)
                    Text(verbatim: "7 PM").font(.system(size: 7.5, weight: .bold)).foregroundStyle(.secondary)
                }
                .fixedSize()
                .shown(v.timeMark)
            }
        }
        .padding(12)
        .frame(width: 196, alignment: .leading)
        .background(Illustration.cardBackground())
    }

    private func row<Content: View>(icon: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 8) {
            IllustrationCheck(check: 0)
            HStack(spacing: 5) { content() }
            Spacer(minLength: 0)
            Illustration.icon(icon).foregroundStyle(.secondary)
        }
        .frame(height: 16)
    }

    /// A day or date after a task's name, green as in the app.
    private func mark(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 2) {
            Image(systemName: symbol).font(.system(size: 7, weight: .bold))
            Text(verbatim: text).font(.system(size: 7.5, weight: .bold))
        }
        .foregroundStyle(Illustration.doneColor)
        .fixedSize()
    }

    /// The options' Day row: a letter a day, Friday picked.
    private func dayMenu(_ v: Values) -> some View {
        HStack(spacing: 3) {
            ForEach(0..<7, id: \.self) { index in
                dayLetter(index, picked: index == 4 ? v.dayPick : 0)
            }
        }
        .padding(5)
        .background(popoverBackground)
    }

    private func dayLetter(_ index: Int, picked: Double) -> some View {
        Text(verbatim: ["M", "T", "W", "T", "F", "S", "S"][index])
            .font(.system(size: 7, weight: .bold))
            .foregroundStyle(picked > 0.5 ? AnyShapeStyle(TourOnAccentStyle()) : AnyShapeStyle(.secondary))
            .frame(width: 12, height: 12)
            .background { Circle().fill(.tint).scaleEffect(picked) }
    }

    /// The date calendar, shrunk to a month of small squares, one picked.
    private func monthMenu(_ v: Values) -> some View {
        VStack(spacing: 3) {
            ForEach(0..<5, id: \.self) { week in
                HStack(spacing: 3) {
                    ForEach(0..<7, id: \.self) { day in
                        monthDay(picked: week == 3 && day == 4 ? v.datePick : 0)
                    }
                }
            }
        }
        .padding(6)
        .background(popoverBackground)
    }

    private func monthDay(picked: Double) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 1.5).fill(Color.primary.opacity(0.14))
            RoundedRectangle(cornerRadius: 1.5).fill(.tint).opacity(picked)
        }
        .frame(width: 7, height: 7)
        .scaleEffect(1 + 0.35 * picked)
    }

    private var popoverBackground: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(TourCardStyle())
            .shadow(color: .black.opacity(0.2), radius: 5, y: 2)
    }
}

private extension View {
    /// A mark growing in after a task's name as `progress` goes from 0 to 1.
    func shown(_ progress: Double) -> some View {
        scaleEffect(0.6 + 0.4 * progress, anchor: .leading).opacity(min(1, max(0, progress)))
    }
}

#Preview("Dates") {
    DatesAnimation()
}
