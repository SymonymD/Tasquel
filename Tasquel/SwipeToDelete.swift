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
    private var canMove: Bool { onMove != nil && !moveTargets.isEmpty }
    /// How many buttons a swipe right shows: Move, then a list's Uncheck All.
    private var startCount: Int { (canMove ? 1 : 0) + (onUncheckAll != nil ? 1 : 0) }
    private var hasStart: Bool { startCount > 0 }
    /// Between Move and Uncheck All.
    static let startGap: CGFloat = 4

    /// How much shows: the trash at the end (positive), or Move at the start (negative).
    @State private var reveal: CGFloat = 0
    @State private var startReveal: CGFloat = 0
    /// Its full width: a fifth of the window's, at most 96pt (set as a swipe begins; on an
    /// iPad a fifth of the window covered half a name in a half-width lane: the 1.2 review's 19).
    @State private var fullWidth: CGFloat = 80
    @State private var touch = SwipeTouch()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// How far past its full width the trash stretches, then springs back from: a swipe on to
    /// the end stretches it, and one let go short of it shoots past and settles (the user,
    /// 2026-11-28: its opening was "too linear"; "a bounce-back, expanding an additional 15%").
    static let stretch: CGFloat = 1.15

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
                            // An outline glyph in the fill's own words color, as Move's and Uncheck
                            // All's (the review's A10: a filled glyph fixed white, so Retro had
                            // white on red beside black on phosphor).
                            Button(action: delete) {
                                Image(systemName: "trash")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(Theme.onDestructive(theme))
                                    .frame(width: reveal)
                                    .frame(maxHeight: .infinity)
                                    .background(Theme.destructive(theme), in: RoundedRectangle(cornerRadius: Theme.isRetro(theme) ? 2 : 8))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Delete \(name)")
                        } else {
                            startButtons(width: -reveal)
                        }
                    }
                }
            }
            // VoiceOver can't swipe a line: Delete, Move and Uncheck All are actions on it (the
            // 1.2 review's 17).
            .accessibilityActions {
                if isEnabled { Button("Delete") { onDelete() } }
                if isEnabled, canMove {
                    ForEach(moveTargets) { card in Button("Move to \(card.name)") { onMove?(card.id) } }
                }
                if isEnabled, canUncheckAll, let onUncheckAll { Button("Uncheck All") { onUncheckAll() } }
            }
            .gesture(RowTouchTracker(touch: touch, isEnabled: isEnabled) { touching in
                store.swipeRowTouch = !touching ? .none : side
            })
            .gesture(RowSwipePan(touch: touch, isEnabled: isEnabled, side: side,
                                 began: began, changed: changed, ended: ended))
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
            Image(systemName: "rectangle.2.swap")
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.onAccent(theme))
                .frame(width: width)
                .frame(maxHeight: .infinity)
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
            Image(systemName: "checklist.unchecked")
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.onAccent(theme))
                .frame(width: width)
                .frame(maxHeight: .infinity)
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
        fullWidth = min(max(60, (windowWidth > 0 ? windowWidth : 400) / 5), 96)
        startReveal = reveal
        store.openSwipeRowID = id
    }

    /// A side's full width: the trash's, or the start's: Move three fifths of it (at least a
    /// 44pt tap; as wide, it covered too much of the line, the user, 2026-12-02), and a list's
    /// Uncheck All as much again beside it.
    private func width(_ sign: CGFloat) -> CGFloat {
        guard sign < 0 else { return fullWidth }
        let count = CGFloat(max(startCount, 1))
        return max(44, fullWidth * 0.6) * count + Self.startGap * (count - 1)
    }

    private func changed(_ dx: CGFloat) {
        // The trash's way is positive, Move's negative; from either, only back to closed.
        var pulled = startReveal - dx
        if startReveal > 0 || !hasStart { pulled = max(pulled, 0) }
        if startReveal < 0 { pulled = min(pulled, 0) }
        let size = abs(pulled), sign: CGFloat = pulled < 0 ? -1 : 1
        let full = width(sign)
        guard size > full, !reduceMotion else { return reveal = sign * min(size, full) }
        // Past its width it stretches, ever more slowly, to 15% more at most.
        let room = full * (Self.stretch - 1)
        reveal = sign * (full + room * (1 - exp(-(size - full) / room)))
    }

    private func ended(_ dx: CGFloat, _ velocity: CGFloat) {
        // The side this swipe was on: the one it started open on, else the one it pulled out.
        let trashSide = startReveal != 0 ? startReveal > 0 : reveal != 0 ? reveal > 0 : velocity < 0
        if trashSide {
            if velocity < -300 || (velocity <= 300 && reveal > fullWidth / 2) { open(1) } else { close() }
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
        case .cancelled, .failed: ended(0, 0)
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
