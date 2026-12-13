import SwiftUI
import UIKit

/// A swipe left on a task's line, or a list item's, shows a trash button at its end, as Mail
/// and Reminders do (the user, 2026-11-24: in a long card the card's edit button was a scroll
/// away; testers in four studies had swiped a row to delete it, and changed the week).
///
/// - The line stays where it is: the trash grows in from its right end, over the line's icons,
///   to a fifth of the window's width at most, and 96pt (sliding the line pushed its checkbox
///   and name off the screen, the user, 2026-11-24).
/// - It never deletes by itself: past halfway (or a flick left) it stays showing until it's
///   tapped (the usual "Deleted … · Undo"), swiped back to the right, the line is tapped, or
///   another line opens (`openSwipeRowID`, one at a time). No full swipe to delete (the user:
///   "the thing I really hate about swipe to delete: swiping all the way across the screen
///   deleting the thing").
/// - A line takes only the swipe that opens or closes its trash: left while it's hidden,
///   right while it's showing. From the finger's touch the week swipe leaves those drags
///   (`ChecklistStore.swipeRowTouch`, read as the week swipe decides its direction); any
///   other sideways swipe on a line is the week's (right to the week before; left, with the
///   trash showing, to the week after, the trash closing as the week goes; the user,
///   2026-11-25). The week swipes both ways from a card's header, its gaps, closed cards and
///   the bar.
/// - UIKit, like the cards' hold (`CardHoldRecognizer`): a pan that begins only for a
///   sideways drag, so up and down drags are the scroll view's from the start, and a touch
///   tracker that never takes the touch. The first version, a SwiftUI drag from the touch on
///   every line, made scrolling an open card take a few tries, and once a drag was cancelled
///   its leftover state handed the next swipes to the week (the user, on the phone).
/// - A hold of 0.4s before moving is a card's drag, not a swipe.
/// - A swipe that goes on past half the line is the week's from there, as Mail's full swipe
///   (the user, 2026-12-08: "a longer swipe that opens the trash button and swipes to the next
///   week"; a prototype to try): a tick, the trash closes, the page follows the finger
///   (`\.rowWeekSwipe`, ContentView's `rowWeekSwiped`), and let go it goes on to the week,
///   unless the finger came back.
struct SwipeToDelete: ViewModifier {
    let id: UUID
    /// The task's or item's name, for VoiceOver ("Delete Milk").
    let name: String
    let isEnabled: Bool
    let store: ChecklistStore
    let theme: AppearanceMode
    let onDelete: () -> Void
    /// The week's other cards, for Move on a swipe right (1.3 step 3, the user's design,
    /// 2026-12-02: the trash's mirror at the line's start). Tasks only; without them a swipe
    /// right is the week's, as before.
    var moveTargets: [TaskOptionsPicker.MoveTarget] = []
    var onMove: ((UUID) -> Void)? = nil
    /// Set while Move shows, so the line can hide what it covers (its checkbox).
    var moveShowing: Binding<Bool>? = nil
    /// Set while the trash shows, so the line can fade the icons it covers: a fifth of a
    /// 6.3" phone's width left a sliver of a list's chevron beside it (the review's A5).
    var trashShowing: Binding<Bool>? = nil
    /// How much of the line's start Move takes the place of (the hidden checkbox and its gap):
    /// the rest of Move's width pushes the line to the right.
    var moveCovers: CGFloat = 0
    /// A list's Uncheck All, beside Move on a swipe right, the same size (1.3 step 4, the
    /// user's design, 2026-12-03: in the options popup it was one thing too many). Lists only,
    /// with or without Move; dimmed while nothing is checked (`canUncheckAll`), so it's always
    /// where it's looked for (the user found it only on the one list with a check).
    var onUncheckAll: (() -> Void)? = nil
    var canUncheckAll = false
    /// The trash's width where it isn't a fifth of the window's: a list item's is a 44pt tap
    /// (`itemTrashWidth`; the user, 2026-12-06: a task's 80pt was too much on an item's short
    /// line, "at the very least I think we could halve the width of it").
    var trashWidth: CGFloat? = nil
    static let itemTrashWidth: CGFloat = 44
    /// A repeating task's Skip, beside the trash and its size, the trash smaller for it (the
    /// user, 2026-12-08: "a second button next to the trash icon that only appears for
    /// repeating tasks"): out of this week only, back the week after (`skipThisWeek`).
    var onSkip: (() -> Void)? = nil
    /// What Skip skips, to VoiceOver: "This Week", or a date that repeats, "Fri, Dec 18".
    var skipWhat = "This Week"
    /// What the trash does, to VoiceOver ("Delete Milk"): a saved category's is "Remove", as
    /// its confirmation says (the user, 2026-12-12: a saved category swipes as a task does).
    var deleteWord = "Delete"
    /// In a List row (a saved category), the buttons reach into the row's margins above and
    /// below, so the trash is about as tall as a task's line rather than a thin pill at the
    /// name's height; the row keeps its height.
    var reachesRowMargins = false
    @ScaledMetric(relativeTo: .body) private var rowMarginReach: CGFloat = 7
    /// How many buttons a swipe left shows: the trash, and a repeating task's Skip before it.
    private var endCount: Int { onSkip != nil ? 2 : 1 }
    private var canMove: Bool { onMove != nil && !moveTargets.isEmpty }
    /// How many buttons a swipe right shows: Move, then a list's Uncheck All.
    private var startCount: Int { (canMove ? 1 : 0) + (onUncheckAll != nil ? 1 : 0) }
    private var hasStart: Bool { startCount > 0 }
    /// Between Move and Uncheck All.
    static let startGap: CGFloat = 4

    /// How much shows: the trash at the end (positive), or Move at the start (negative).
    @State private var reveal: CGFloat = 0
    @State private var startReveal: CGFloat = 0
    /// Its full width: a fifth of the window's, at most 96pt, or `trashWidth` (set as a swipe begins; on an
    /// iPad a fifth of the window covered half a name in a half-width lane: the 1.2 review's 19).
    @State private var fullWidth: CGFloat = 80
    @State private var touch = SwipeTouch()
    /// The long swipe: where the finger was when the week took it over, and which way it goes
    /// (1 the week after, from the trash's side; -1 the week before, from Move's). Else nil.
    @State private var handedToWeek: (from: CGFloat, weeks: Int)?
    /// The line's width, for where the week takes over.
    @State private var lineWidth: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.rowWeekSwipe) private var rowWeekSwipe

    /// How far past its full width the trash stretches, then springs back from: a swipe on to
    /// the end stretches it, and one let go short of it shoots past and settles (the user,
    /// 2026-11-28: its opening was "too linear"; "a bounce-back, expanding an additional 15%").
    static let stretch: CGFloat = 1.15
    /// How far the finger goes before the week takes over: half the line, 170pt at least, and
    /// past nearly all of the trash's stretch (or Move's). A quick flick to show the trash goes
    /// 144–160pt in about 0.18s (XCUITest's `swipeLeft` on a 338pt line, measured 2026-12-08):
    /// at 45% one went on to the week now and then. At 60% it came with the thumb nearly off
    /// the user's Pro Max, and a further twelfth of the width before it changed the week, which
    /// a thumb at the edge couldn't give: "it only nudges the next week into place".
    static let handOverPast: CGFloat = 16
    static let handOverShare: CGFloat = 0.5
    static let handOverLeast: CGFloat = 170
    /// How far back toward its start the finger can come, once the week has it, and still go on
    /// to the week when let go.
    static let handBackSlack: CGFloat = 24

    func body(content: Content) -> some View {
        content
            // Move takes the checkbox's place and pushes the name to the right, rather than
            // covering it (the user, 2026-12-02); the line narrows, so its icons stay in the
            // card. (The trash covers the icons: sliding the line pushed its checkbox and name
            // off the screen.)
            .modifier(StartSqueeze(amount: reveal < 0 ? max(0, -reveal - moveCovers) : 0))
            .overlay {
                if reveal != 0 {
                    ZStack(alignment: reveal > 0 ? .trailing : .leading) {
                        // A tap on the line closes it rather than checking or renaming.
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture { close() }
                            .accessibilityHidden(true)
                        if reveal > 0 {
                            endButtons(width: reveal)
                        } else {
                            startButtons(width: -reveal)
                        }
                    }
                    .padding(.vertical, reachesRowMargins ? -rowMarginReach : 0)
                }
            }
            // VoiceOver can't swipe a line: Delete, Move and Uncheck All are actions on it (the
            // 1.2 review's 17).
            .accessibilityActions {
                if isEnabled { Button(deleteWord) { onDelete() } }
                if isEnabled, let onSkip { Button("Skip \(skipWhat)") { onSkip() } }
                if isEnabled, canMove {
                    ForEach(moveTargets) { card in Button("Move to \(card.name)") { onMove?(card.id) } }
                }
                if isEnabled, canUncheckAll, let onUncheckAll { Button("Uncheck All") { onUncheckAll() } }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { lineWidth = $0 }
            .gesture(RowTouchTracker(touch: touch, isEnabled: isEnabled) { touching in
                store.swipeRowTouch = !touching ? .none : side
            })
            .gesture(RowSwipePan(touch: touch, isEnabled: isEnabled, side: side,
                                 began: began, changed: changed, ended: ended, cancelled: cancelled))
            .onChange(of: store.openSwipeRowID) { _, open in
                if open != id, reveal != 0 { withAnimation(.snappy(duration: 0.2)) { reveal = 0 } }
            }
            .onChange(of: reveal < 0) { _, showing in moveShowing?.wrappedValue = showing }
            .onChange(of: reveal > 0) { _, showing in
                withAnimation(.snappy(duration: 0.15)) { trashShowing?.wrappedValue = showing }
            }
            .onChange(of: isEnabled) { _, enabled in
                if !enabled, reveal != 0 { reveal = 0 }
            }
    }

    /// Which swipes are the line's (`SwipeRowTouch`).
    private var side: SwipeRowTouch {
        reveal > 0 ? .open : reveal < 0 ? .moveOpen : hasStart ? .closedMovable : .closed
    }

    /// What a swipe left shows, sharing its width: a repeating task's Skip, then the trash.
    private func endButtons(width: CGFloat) -> some View {
        let count = CGFloat(endCount)
        let each = max(0, (width - Self.startGap * (count - 1)) / count)
        return HStack(spacing: Self.startGap) {
            if onSkip != nil { skipButton(width: each) }
            // An outline glyph in the fill's own words color, as Move's and Uncheck All's (the
            // review's A10: a filled glyph fixed white, so Retro had white on red beside black
            // on phosphor).
            Button(action: delete) {
                face("trash", word: deleteWord, width: each)
                    .foregroundStyle(Theme.onDestructive(theme))
                    .background(Theme.destructive(theme), in: RoundedRectangle(cornerRadius: Theme.isRetro(theme) ? 2 : 8))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(deleteWord) \(name)")
        }
    }

    /// A swipe button's face: its glyph with its word under it where the word fits the button's
    /// width (A6, the switcher studies of 2026-12-07 and 2026-12-12: Linda asked for words,
    /// and Jordan never found Uncheck All), else the glyph alone. VoiceOver has their labels.
    private func face(_ symbol: String, word: String, width: CGFloat) -> some View {
        let retro = Theme.isRetro(theme)
        return ViewThatFits(in: .horizontal) {
            VStack(spacing: 2) {
                Image(systemName: symbol).font(.body.weight(.semibold))
                Text(retro ? word.uppercased() : word)
                    .font(.system(.caption2, design: retro ? .monospaced : .default).weight(.semibold))
                    .lineLimit(1)
            }
            .padding(.horizontal, 3)
            Image(systemName: symbol).font(.body.weight(.semibold))
        }
        .frame(width: width)
        .frame(maxHeight: .infinity)
    }

    /// Skip, the trash's size, in the accent: this week only (`store.skipThisWeek`), with Undo.
    private func skipButton(width: CGFloat) -> some View {
        Button(action: skip) {
            face("forward.end", word: "Skip", width: width)
                .foregroundStyle(Theme.onAccent(theme))
                .background(Theme.accent(theme, rc: store.retroColor), in: RoundedRectangle(cornerRadius: Theme.isRetro(theme) ? 2 : 8))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(skipWhat == "This Week" ? "Skip \(name) This Week" : "Skip \(name) on \(skipWhat)")
        .accessibilityIdentifier(skipWhat == "This Week" ? "Skip This Week" : "Skip Date")
        .accessibilityInputLabels(["Skip", "Skip \(skipWhat)", "Skip \(name)"])
        .accessibilityHint(skipWhat == "This Week" ? "Back next week. Undo is offered." : "On to its next date. Undo is offered.")
    }

    private func skip() {
        if store.openSwipeRowID == id { store.openSwipeRowID = nil }
        onSkip?()
        reveal = 0
    }

    /// What a swipe right shows, sharing its width: Move, then a list's Uncheck All, 4pt apart.
    private func startButtons(width: CGFloat) -> some View {
        let count = CGFloat(startCount)
        let each = max(0, (width - Self.startGap * (count - 1)) / count)
        return HStack(spacing: Self.startGap) {
            if canMove { moveButton(width: each) }
            if onUncheckAll != nil { uncheckAllButton(width: each) }
        }
    }

    /// Move, the trash's size and bounce, in the accent: a tap lists the week's other cards.
    private func moveButton(width: CGFloat) -> some View {
        Menu {
            Section(Theme.isRetro(theme) ? "MOVE_TO" : "Move to") {
                ForEach(moveTargets) { card in Button(card.name) { move(to: card.id) } }
            }
        } label: {
            // Two cards and the arrows between them (see `TaskOptionsPicker.moveMenu`).
            face("rectangle.2.swap", word: "Move", width: width)
                .foregroundStyle(Theme.onAccent(theme))
                .background(Theme.accent(theme, rc: store.retroColor), in: RoundedRectangle(cornerRadius: Theme.isRetro(theme) ? 2 : 8))
        }
        // Plain, as the trash's button: a menu's own style drew a glass halo around it.
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .accessibilityLabel("Move \(name)")
    }

    /// Uncheck All, Move's size and color: the list and its items unchecked, with Undo
    /// (`store.uncheckAll`). A list with an empty circle for each item.
    private func uncheckAllButton(width: CGFloat) -> some View {
        Button(action: uncheckAll) {
            face("checklist.unchecked", word: "Uncheck", width: width)
                .foregroundStyle(Theme.onAccent(theme))
                .background(Theme.accent(theme, rc: store.retroColor), in: RoundedRectangle(cornerRadius: Theme.isRetro(theme) ? 2 : 8))
                .opacity(canUncheckAll ? 1 : 0.35)
        }
        .buttonStyle(.plain)
        .disabled(!canUncheckAll)
        // Named for its list, as "Delete Groceries" and "Move Groceries" are.
        .accessibilityLabel("Uncheck All in \(name)")
        .accessibilityIdentifier("Uncheck All")
        .accessibilityInputLabels(["Uncheck All", "Uncheck All in \(name)"])
        .accessibilityHint(canUncheckAll ? "Unchecks every item. Undo is offered." : "Nothing is checked.")
    }

    private func uncheckAll() {
        if store.openSwipeRowID == id { store.openSwipeRowID = nil }
        withAnimation(.snappy(duration: 0.2)) { reveal = 0 }
        onUncheckAll?()
    }

    private func move(to target: UUID) {
        if store.openSwipeRowID == id { store.openSwipeRowID = nil }
        reveal = 0
        onMove?(target)
    }

    private func began(_ windowWidth: CGFloat) {
        fullWidth = trashWidth ?? min(max(60, (windowWidth > 0 ? windowWidth : 400) / 5), 96)
        startReveal = reveal
        handedToWeek = nil
        store.openSwipeRowID = id
    }

    /// A side's full width: the trash's, or the start's: Move three fifths of it (at least a
    /// 44pt tap; as wide, it covered too much of the line, the user, 2026-12-02), and a list's
    /// Uncheck All as much again beside it.
    private func width(_ sign: CGFloat) -> CGFloat {
        // The trash alone is its full width; with Skip, each is Move's size.
        guard sign < 0 else { return endCount == 1 ? fullWidth : max(44, fullWidth * 0.6) * 2 + Self.startGap }
        let count = CGFloat(max(startCount, 1))
        return max(44, fullWidth * 0.6) * count + Self.startGap * (count - 1)
    }

    private func changed(_ dx: CGFloat) {
        // The week has it: the page follows the finger from where it took over.
        if let handed = handedToWeek { return rowWeekSwipe(.changed(dx - handed.from, weeks: handed.weeks)) }
        // The trash's way is positive, Move's negative; from either, only back to closed.
        var pulled = startReveal - dx
        if startReveal > 0 || !hasStart { pulled = max(pulled, 0) }
        if startReveal < 0 { pulled = min(pulled, 0) }
        let size = abs(pulled), sign: CGFloat = pulled < 0 ? -1 : 1
        let full = width(sign)
        let room = full * (Self.stretch - 1)
        // Opened from closed and gone on past half the line: the week's from here, with a tick.
        // The buttons close as the week goes, as a swipe left with the trash showing does.
        if startReveal == 0, rowWeekSwipe != noRowWeekSwipe,
           size > max(full + room * 2 + Self.handOverPast, lineWidth * Self.handOverShare, Self.handOverLeast) {
            let weeks = sign > 0 ? 1 : -1
            handedToWeek = (dx, weeks)
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            if store.openSwipeRowID == id { store.openSwipeRowID = nil }
            withAnimation(.snappy(duration: 0.2)) { reveal = 0 }
            return rowWeekSwipe(.changed(0, weeks: weeks))
        }
        guard size > full, !reduceMotion else { return reveal = sign * min(size, full) }
        // Past its width it stretches, ever more slowly, to 15% more at most.
        reveal = sign * (full + room * (1 - exp(-(size - full) / room)))
    }

    /// Cancelled (by iOS, or the line no longer swipes): a week following the finger goes back.
    private func cancelled() {
        guard handedToWeek == nil else {
            handedToWeek = nil
            return rowWeekSwipe(.ended(weeks: nil, velocity: 0))
        }
        ended(0, 0)
    }

    private func ended(_ dx: CGFloat, _ velocity: CGFloat) {
        #if DEBUG
        // How far and fast a line's swipes go, for where the long swipe arms (`-frameProbe`).
        FrameProbe.mark(String(format: "row-swipe-end dx=%.0f v=%.0f t=%.2f line=%.0f week=%@", dx, velocity,
                               touch.downAt.map { Date.now.timeIntervalSince($0) } ?? -1, lineWidth,
                               handedToWeek == nil ? "no" : "yes"))
        #endif
        if let handed = handedToWeek {
            handedToWeek = nil
            // On to the week, unless the finger came back (or flicked back) toward its start.
            let back = (dx - handed.from) * CGFloat(handed.weeks)
            let goesOn = back < Self.handBackSlack && velocity * CGFloat(handed.weeks) < 300
            return rowWeekSwipe(.ended(weeks: goesOn ? handed.weeks : nil, velocity: velocity))
        }
        // The side this swipe was on: the one it started open on, else the one it pulled out.
        let trashSide = startReveal != 0 ? startReveal > 0 : reveal != 0 ? reveal > 0 : velocity < 0
        if trashSide {
            if velocity < -300 || (velocity <= 300 && reveal > width(1) / 2) { open(1) } else { close() }
        } else {
            if hasStart, velocity > 300 || (velocity >= -300 && reveal < -width(-1) / 2) { open(-1) } else { close() }
        }
    }

    /// Out to its width with a bounce (`sign`: 1 the trash, -1 Move): short of the stretch it
    /// shoots out to it first; from a stretch it springs back. Reduce Motion: straight to its width.
    private func open(_ sign: CGFloat) {
        let full = width(sign)
        guard !reduceMotion else { return withAnimation(.easeOut(duration: 0.2)) { reveal = sign * full } }
        let settle = Animation.spring(duration: 0.35, bounce: 0.45)
        if abs(reveal) < full * Self.stretch - 1 {
            withAnimation(.easeOut(duration: 0.12)) { reveal = sign * full * Self.stretch } completion: {
                guard reveal * sign > 0 else { return }
                withAnimation(settle) { reveal = sign * full }
            }
        } else {
            withAnimation(settle) { reveal = sign * full }
        }
    }

    private func close() {
        withAnimation(.snappy(duration: 0.2)) { reveal = 0 }
        if store.openSwipeRowID == id { store.openSwipeRowID = nil }
    }

    private func delete() {
        if store.openSwipeRowID == id { store.openSwipeRowID = nil }
        onDelete()
        reveal = 0
    }
}

/// How far Move (and a list's Uncheck All) pushes the line's start in: padding, and frame by
/// frame as it opens and closes, the line's `\.swipeSqueeze`, so its name keeps its lines until
/// the line is back to its width (`KeepsLinesWhileSqueezed`; going by `reveal` alone, a closing
/// line's name was free while the line was still narrow).
private struct StartSqueeze: ViewModifier, Animatable {
    var amount: CGFloat

    var animatableData: CGFloat {
        get { amount }
        set { amount = newValue }
    }

    func body(content: Content) -> some View {
        content
            .padding(.leading, amount)
            .environment(\.swipeSqueeze, amount)
    }
}

extension EnvironmentValues {
    /// How far a swipe right pushes in the start of the line holding a view (`StartSqueeze`).
    @Entry var swipeSqueeze: CGFloat = 0
}

/// A name that keeps the lines it had while a swipe right squeezes its line, ending in "…"
/// where they no longer hold it, so the row keeps its height (2026-12-03: beside Move and Uncheck
/// All, a list's "Groceries" broke mid-word, "Groceri / es", in Retro on an SE; a one-line limit
/// then shrank a two-line name's row to one). Otherwise all the lines it needs.
struct KeepsLinesWhileSqueezed: ViewModifier {
    @Environment(\.swipeSqueeze) private var squeeze
    /// The name's height with its line at its width.
    @State private var height: CGFloat?

    func body(content: Content) -> some View {
        let atWidth = squeeze == 0
        let held = atWidth ? nil : height
        content
            .fixedSize(horizontal: false, vertical: held == nil)
            .frame(height: held, alignment: .top)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { new in
                if atWidth { height = new }
            }
    }
}

/// A line's swipe gone on past half the line, which the week follows (the long swipe): the
/// finger's distance from where the week took over (negative: left) and the way it goes (1 the
/// week after); let go, the week to go to (nil: back) and the finger's speed. ContentView moves
/// the pages by it (`rowWeekSwiped`).
enum RowWeekSwipe {
    case changed(CGFloat, weeks: Int)
    case ended(weeks: Int?, velocity: CGFloat)
}

/// The environment's default: no week to hand a swipe to, so a line keeps it.
let noRowWeekSwipe = EnvironmentAction<RowWeekSwipe>()

extension EnvironmentValues {
    /// Where a line hands a long swipe (`SwipeToDelete`): the week's pages.
    @Entry var rowWeekSwipe = noRowWeekSwipe
}

/// A finger on a swipe-to-delete line, for the week swipe: none; on a closed line (a swipe left
/// there is the line's, right the week's), or a closed task's with Move (both are the line's);
/// on one with its trash showing (right is the line's, left the week's), or its Move showing
/// (left is the line's, right the week's).
enum SwipeRowTouch { case none, closed, closedMovable, open, moveOpen }

/// When the finger touched the line, shared by its tracker and its pan (a hold first is a
/// card's drag).
final class SwipeTouch {
    var downAt: Date?
}

/// Says a finger is on the line, from its touch to its lift (or a cancel), without ever
/// taking the touch: it never begins, so taps, holds and scrolling go on as before.
private struct RowTouchTracker: UIGestureRecognizerRepresentable {
    let touch: SwipeTouch
    let isEnabled: Bool
    let onTouch: (Bool) -> Void

    func makeUIGestureRecognizer(context: Context) -> TouchTrackingRecognizer {
        let recognizer = TouchTrackingRecognizer()
        recognizer.cancelsTouchesInView = false
        recognizer.delaysTouchesBegan = false
        recognizer.delaysTouchesEnded = false
        recognizer.delegate = context.coordinator
        recognizer.isEnabled = isEnabled
        return recognizer
    }

    func updateUIGestureRecognizer(_ recognizer: TouchTrackingRecognizer, context: Context) {
        recognizer.touch = touch
        recognizer.onTouch = onTouch
        recognizer.isEnabled = isEnabled
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }
}

final class TouchTrackingRecognizer: UIGestureRecognizer {
    var touch: SwipeTouch?
    var onTouch: ((Bool) -> Void)?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesBegan(touches, with: event)
        touch?.downAt = .now
        onTouch?(true)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesEnded(touches, with: event)
        onTouch?(false)
        state = .failed
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesCancelled(touches, with: event)
        onTouch?(false)
        state = .failed
    }

    override func reset() {
        super.reset()
        touch?.downAt = nil
    }
}

/// The line's sideways pan: it begins only when the drag is clearly sideways (and wasn't
/// held first), so a vertical drag is the scroll view's at once; and only the way that opens
/// or closes the trash (left while hidden, right while showing), so the other is the week's.
private struct RowSwipePan: UIGestureRecognizerRepresentable {
    let touch: SwipeTouch
    let isEnabled: Bool
    let side: SwipeRowTouch
    let began: (CGFloat) -> Void
    let changed: (CGFloat) -> Void
    let ended: (CGFloat, CGFloat) -> Void
    let cancelled: () -> Void

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        pan.isEnabled = isEnabled
        return pan
    }

    func updateUIGestureRecognizer(_ recognizer: UIPanGestureRecognizer, context: Context) {
        context.coordinator.touch = touch
        context.coordinator.side = side
        recognizer.isEnabled = isEnabled
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        let dx = recognizer.translation(in: recognizer.view).x
        switch recognizer.state {
        case .began: began(recognizer.view?.window?.bounds.width ?? 0)
        case .changed: changed(dx)
        case .ended: ended(dx, recognizer.velocity(in: recognizer.view).x)
        case .cancelled, .failed: cancelled()
        default: break
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator(touch: touch, side: side) }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var touch: SwipeTouch
        var side: SwipeRowTouch
        init(touch: SwipeTouch, side: SwipeRowTouch) { self.touch = touch; self.side = side }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return false }
            if let down = touch.downAt, Date.now.timeIntervalSince(down) > 0.4 { return false }
            let velocity = pan.velocity(in: pan.view)
            let moved = pan.translation(in: pan.view)
            let dx = max(abs(velocity.x), abs(moved.x)), dy = max(abs(velocity.y), abs(moved.y))
            guard dx > dy * 1.3 else { return false }
            // Only the ways that open or close the trash or Move; the other is the week's.
            let rightward = moved.x != 0 ? moved.x > 0 : velocity.x > 0
            return switch side {
            case .closedMovable: true
            case .open: rightward
            case .moveOpen, .closed, .none: !rightward
            }
        }
    }
}
