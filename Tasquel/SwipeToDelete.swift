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

    /// How much of the trash shows.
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
            .overlay {
                if reveal > 0 {
                    ZStack(alignment: .trailing) {
                        // A tap on the line closes it rather than checking or renaming.
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture { close() }
                            .accessibilityHidden(true)
                        Button(action: delete) {
                            Image(systemName: "trash.fill")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(width: reveal)
                                .frame(maxHeight: .infinity)
                                .background(Theme.destructive(theme), in: RoundedRectangle(cornerRadius: Theme.isRetro(theme) ? 2 : 8))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Delete \(name)")
                    }
                }
            }
            // VoiceOver can't swipe a line: Delete is an action on it (the 1.2 review's 17).
            .accessibilityActions {
                if isEnabled { Button("Delete") { onDelete() } }
            }
            .gesture(RowTouchTracker(touch: touch, isEnabled: isEnabled) { touching in
                store.swipeRowTouch = !touching ? .none : reveal > 0 ? .open : .closed
            })
            .gesture(RowSwipePan(touch: touch, isEnabled: isEnabled, isOpen: reveal > 0,
                                 began: began, changed: changed, ended: ended))
            .onChange(of: store.openSwipeRowID) { _, open in
                if open != id, reveal != 0 { withAnimation(.snappy(duration: 0.2)) { reveal = 0 } }
            }
            .onChange(of: isEnabled) { _, enabled in
                if !enabled, reveal != 0 { reveal = 0 }
            }
    }

    private func began(_ windowWidth: CGFloat) {
        fullWidth = min(max(60, (windowWidth > 0 ? windowWidth : 400) / 5), 96)
        startReveal = reveal
        store.openSwipeRowID = id
    }

    private func changed(_ dx: CGFloat) {
        let pulled = max(startReveal - dx, 0)
        guard pulled > fullWidth, !reduceMotion else { return reveal = min(pulled, fullWidth) }
        // Past its width it stretches, ever more slowly, to 15% more at most.
        let room = fullWidth * (Self.stretch - 1)
        reveal = fullWidth + room * (1 - exp(-(pulled - fullWidth) / room))
    }

    private func ended(_ dx: CGFloat, _ velocity: CGFloat) {
        if velocity < -300 || (velocity <= 300 && reveal > fullWidth / 2) {
            open()
        } else {
            close()
        }
    }

    /// Out to its width with a bounce: short of the stretch it shoots out to it first; from a
    /// stretch it springs back. Reduce Motion: straight to its width.
    private func open() {
        guard !reduceMotion else { return withAnimation(.easeOut(duration: 0.2)) { reveal = fullWidth } }
        let settle = Animation.spring(duration: 0.35, bounce: 0.45)
        if reveal < fullWidth * Self.stretch - 1 {
            withAnimation(.easeOut(duration: 0.12)) { reveal = fullWidth * Self.stretch } completion: {
                guard reveal > 0 else { return }
                withAnimation(settle) { reveal = fullWidth }
            }
        } else {
            withAnimation(settle) { reveal = fullWidth }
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

/// A finger on a swipe-to-delete line, for the week swipe: none, on a closed line (a swipe
/// left there is the line's, right the week's), or on one with its trash showing (right is
/// the line's, left the week's).
enum SwipeRowTouch { case none, closed, open }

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
    let isOpen: Bool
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
        context.coordinator.isOpen = isOpen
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

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator(touch: touch, isOpen: isOpen) }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var touch: SwipeTouch
        var isOpen: Bool
        init(touch: SwipeTouch, isOpen: Bool) { self.touch = touch; self.isOpen = isOpen }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return false }
            if let down = touch.downAt, Date.now.timeIntervalSince(down) > 0.4 { return false }
            let velocity = pan.velocity(in: pan.view)
            let moved = pan.translation(in: pan.view)
            let dx = max(abs(velocity.x), abs(moved.x)), dy = max(abs(velocity.y), abs(moved.y))
            guard dx > dy * 1.3 else { return false }
            // Only the way that opens or closes the trash; the other is the week's.
            let rightward = moved.x != 0 ? moved.x > 0 : velocity.x > 0
            return rightward == isOpen
        }
    }
}
