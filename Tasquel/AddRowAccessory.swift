import SwiftUI
import UIKit

// MARK: - The New Task Field's Bar and Options Panel

/// What the new task field shows at the screen's bottom while it's in use (JB, 2026-12-15):
/// the bar, flush on the keyboard, with the type and mode button in its middle and Done at
/// its right, and the options panel in the keyboard's place when that button opens it. Set
/// by the field that has them (`AddTaskRowCard`, `owner` its row) and drawn by ContentView's
/// `AddRowAccessoryLayer`, above everything but the sheets: the system's keyboard toolbar
/// floated its own glass capsule and round button above the keys, and a sheet for the panel
/// was measured and laid out a second time as it came up (the stutter JB saw).
struct AddRowAccessoryContent {
    let owner: String
    var bar: AnyView
    var panel: AnyView?
    /// The most the panel may take, the bar under it; past that its options scroll.
    var panelMaxHeight: CGFloat
    var theme: AppearanceMode
    var rc: RetroColor
}

/// How the keyboard last moved (its notification's duration), so the panel coming up as it
/// goes down moves with it.
enum KeyboardMotion {
    static var duration: Double = 0.25
    /// The keyboard's top in the window while it's up, nil while it's down (the room above the
    /// new task field's bar, `AddTaskRowCard.keepPreviewInView`).
    static var top: CGFloat?

    static func note(_ notification: Notification) {
        if let seconds = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double, seconds > 0 {
            duration = seconds
        }
        if notification.name == UIResponder.keyboardWillHideNotification {
            top = nil
        } else if let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect {
            top = frame.minY
        }
    }

    /// The keyboard's own move is a spring that comes to rest without overshooting in its
    /// duration (its curve 7, which UIKit doesn't name); a fade under Reduce Motion.
    static func animation(reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.2 * DebugUIState.motionScale) : .spring(duration: duration * DebugUIState.motionScale, bounce: 0)
    }
}

/// The bar and panel's surface: the keyboard's own gray, measured under its keys in iOS 26.3's
/// simulator (#DADDE2 light, #1E1E20 dark), so the bar, the panel and the keys read as one
/// piece: the keys' rounded top corners show this through them, and the lighter #E2E4E8 it
/// was first left a seam there (JB's review, 2026-12-15). Made once, so it
/// compares equal from one redraw to the next (see Seasonal theme in CLAUDE.md).
enum AccessorySurface {
    static let fill = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 30 / 255, green: 30 / 255, blue: 32 / 255, alpha: 1)
            : UIColor(red: 218 / 255, green: 221 / 255, blue: 226 / 255, alpha: 1)
    })
    /// The panel's card inside it: lighter on light, darker on dark (JB's prototype).
    static let panel = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.11, green: 0.11, blue: 0.13, alpha: 1)
            : UIColor(red: 0.98, green: 0.98, blue: 0.99, alpha: 1)
    })
    static let cornerRadius: CGFloat = 26
}

/// Draws the new task field's bar and options panel (`ChecklistStore.addRowAccessory`). The
/// bar keeps to the keyboard's top, riding it up and down as the system moves the keyboard's
/// safe area; the panel stays where the keyboard was, ignoring it, so it comes up from behind
/// the keys as they go down. A view of its own, so only it redraws as they change.
struct AddRowAccessoryLayer: View {
    let store: ChecklistStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var barHeight: CGFloat = 52

    var body: some View {
        ZStack(alignment: .bottom) {
            if let content = store.addRowAccessory {
                if let panel = content.panel {
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        panelCard(panel, content: content)
                            .padding(.bottom, barHeight)
                    }
                    // Where the keyboard was, whatever it does.
                    .ignoresSafeArea(.keyboard)
                    // Up from the screen's bottom as one piece, the options with their card.
                    // Moved by layout, not `.move` (an offset as it's drawn): the options are in
                    // a ScrollView, whose contents an offset left in their final place, over the
                    // cards behind, while the card's background came up under them (JB, on the
                    // phone, 2026-12-15; `-slowMotion` frames showed it).
                    .transition(reduceMotion ? .opacity : .slideUpByLayout(store.addRowAccessoryPanelHeight > 0
                        ? store.addRowAccessoryPanelHeight + barHeight : content.panelMaxHeight))
                }
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    barStrip(content)
                }
                .transition(.opacity)
            }
        }
        // A tap on the bar or panel isn't a tap outside the field: typing goes on (ContentView's
        // `endTyping`, just after).
        .simultaneousGesture(TapGesture().onEnded { TextInputHit.keepTyping() })
    }

    private func barStrip(_ content: AddRowAccessoryContent) -> some View {
        let retro = Theme.isRetro(content.theme)
        return content.bar
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                barHeight = height
                store.addRowAccessoryBarHeight = height
            }
            // One surface with the keys: it reaches down behind the keyboard (and under the
            // home indicator), so the keyboard's rounded top shows it, not the cards.
            .background(alignment: .top) {
                if retro {
                    Theme.background(content.theme)
                        .overlay(alignment: .top) {
                            Rectangle().fill(Theme.accent(content.theme, rc: content.rc)).frame(height: 1)
                        }
                        .ignoresSafeArea()
                } else {
                    UnevenRoundedRectangle(topLeadingRadius: content.panel == nil ? AccessorySurface.cornerRadius : 0,
                                           topTrailingRadius: content.panel == nil ? AccessorySurface.cornerRadius : 0,
                                           style: .continuous)
                        .fill(AccessorySurface.fill)
                        .ignoresSafeArea()
                }
            }
    }

    private func panelCard(_ panel: AnyView, content: AddRowAccessoryContent) -> some View {
        let retro = Theme.isRetro(content.theme)
        // As tall as the options laid out whole, up to the most it may take; there they scroll,
        // Add Task staying at their bottom (`TaskOptionsPicker`'s `ViewThatFits`). No measuring
        // first (the sheet's `fitOptionsPanel` laid them out twice as it came up).
        return CappedHeight(maxHeight: max(200, content.panelMaxHeight - barHeight)) {
            panel.frame(maxWidth: .infinity)
        }
            // Nothing of the options outside their card.
            .clipShape(RoundedRectangle(cornerRadius: retro ? 2 : 22, style: .continuous))
            .background {
                if retro {
                    RoundedRectangle(cornerRadius: 2)
                        .stroke(Theme.cardBorder(content.theme, rc: content.rc), lineWidth: 1)
                } else {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(AccessorySurface.panel)
                        .overlay {
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
                        }
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 8)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { store.addRowAccessoryPanelHeight = $0 }
            .onDisappear { store.addRowAccessoryPanelHeight = 0 }
            // The surface under the panel, down to the bar (which draws its own under itself).
            .background(alignment: .top) {
                if retro {
                    Theme.background(content.theme)
                        .overlay(alignment: .top) {
                            Rectangle().fill(Theme.accent(content.theme, rc: content.rc)).frame(height: 1)
                        }
                        .padding(.bottom, -barHeight)
                } else {
                    UnevenRoundedRectangle(topLeadingRadius: AccessorySurface.cornerRadius,
                                           topTrailingRadius: AccessorySurface.cornerRadius, style: .continuous)
                        .fill(AccessorySurface.fill)
                        .padding(.bottom, -barHeight)
                }
            }
    }
}

/// Moves its view `distance` down by layout (padding), so every view in it, UIKit-backed ones
/// such as a ScrollView's contents included, is laid out there frame by frame as it animates.
private struct SlideByLayout: ViewModifier, Animatable {
    var distance: CGFloat
    var animatableData: CGFloat {
        get { distance }
        set { distance = newValue }
    }

    func body(content: Content) -> some View {
        content.padding(.top, distance).padding(.bottom, -distance)
    }
}

extension AnyTransition {
    /// In from `distance` below and back down there, by layout (`SlideByLayout`).
    static func slideUpByLayout(_ distance: CGFloat) -> AnyTransition {
        .modifier(active: SlideByLayout(distance: distance), identity: SlideByLayout(distance: 0))
    }
}

// MARK: - The bar

/// The new task field's bar (JB, 2026-12-15 8:50 PM): the type and mode button in the middle,
/// ✨ Smart Add right of it, Done (Cancel while the options are up) at the right edge, the left
/// side empty. Smart Add is the sparkle alone until the rules read something in the words; then
/// it lights and grows to "✨ Smart Add" (where its words fit, else the lit sparkle), with a
/// bouncy spring, nudging the type and mode button left, and shrinks back the same way. One
/// rule places them (`AddRowBarLayout`): Smart Add as far from the button as from Done, the
/// button centered while both gaps are at least `gap`, else moved left. Under Reduce Motion it
/// eases, no bounce. `-slowMotion` slows it too.
struct AddRowBar: View {
    let options: AnyView
    let done: AnyView
    /// The rules read something in the words typed.
    let lit: Bool
    /// The Smart Add button, with its words or the sparkle alone; nil where there's no Smart
    /// Add (no Apple Intelligence and no rules flag: the bar's own rule, `parser.isAvailable`).
    let smartAdd: ((_ words: Bool) -> AnyView)?

    static let gap: CGFloat = 10

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var width: CGFloat = 0
    @State private var optionsWidth: CGFloat = 0
    @State private var doneWidth: CGFloat = 0
    @State private var wordsWidth: CGFloat = 0
    @State private var sparkleWidth: CGFloat = 0
    /// Smart Add's width and words as shown: set in their own animation, so only the bar's
    /// layout and Smart Add move with the spring, and the type and mode button's icons change
    /// at once (in the spring with the rest, the mode's old icon was left behind outside the
    /// moving button, frames at `-slowMotion 10`, 2026-12-15).
    @State private var shownWidth: CGFloat = 0
    @State private var shownWords = false

    /// Lit, with room for its words between the button and Done (an SE at the largest text
    /// sizes, Retro's "[SMART_ADD]": the sparkle alone, lit).
    private var showsWords: Bool {
        lit && width - doneWidth + 8 - optionsWidth - wordsWidth - 2 * Self.gap >= 0
    }

    var body: some View {
        AddRowBarLayout(gap: Self.gap, smartAddWidth: shownWidth, centeredGap: lit || shownWords ? Self.gap : 2) {
            options.onGeometryChange(for: CGFloat.self) { $0.size.width } action: { optionsWidth = $0 }
            done.onGeometryChange(for: CGFloat.self) { $0.size.width } action: { doneWidth = $0 }
            if let smartAdd {
                smartAdd(shownWords)
                    // Its width with its words and without, measured on copies no one sees or
                    // reaches; the bar gives it one or the other, so its size moves smoothly.
                    .background {
                        ZStack {
                            smartAdd(true)
                                .fixedSize()
                                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { wordsWidth = $0 }
                            smartAdd(false)
                                .fixedSize()
                                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { sparkleWidth = $0 }
                        }
                        .hidden()
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                    }
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .onChange(of: showsWords ? wordsWidth : sparkleWidth, initial: true) { old, new in
            guard old > 0, shownWidth > 0 else {
                // Measured for the first time: as it is, no move.
                shownWidth = new
                shownWords = showsWords
                return
            }
            withAnimation(Self.motion(reduceMotion: reduceMotion)) {
                shownWidth = new
                shownWords = showsWords
            }
        }
    }

    /// A spring with a little overshoot, so the button is nudged and settles; an ease under
    /// Reduce Motion.
    static func motion(reduceMotion: Bool) -> Animation {
        reduceMotion
            ? .easeInOut(duration: 0.2 * DebugUIState.motionScale)
            : .spring(duration: 0.45 * DebugUIState.motionScale, bounce: 0.35)
    }
}

/// Places the bar's views: the type and mode button (first), Done (second) at the right edge,
/// and Smart Add (third, where there is one) as far from the button as from Done. The button is
/// centered while those gaps are at least `gap`, else moved left until they are (never past
/// the left edge).
struct AddRowBarLayout: Layout {
    var gap: CGFloat
    /// Smart Add's width, with its words or without (0 until measured: its own).
    var smartAddWidth: CGFloat = 0
    /// Done's word starts this far inside its button (its padding): the gaps are measured to
    /// the word, as they're seen.
    var doneInset: CGFloat = 8
    /// The least gap either side of Smart Add that keeps the type and mode button centered:
    /// `gap` while Smart Add is lit, its outline showing; less for the sparkle alone, whose own
    /// padding keeps it apart (on an SE, Cancel, wider than Done, pushed the button 12pt left
    /// of the middle with the sparkle unlit, 2026-12-16; JB, 2026-12-15: "type/mode still
    /// centered" while it's inactive). Nil: `gap`.
    var centeredGap: CGFloat? = nil

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let width = proposal.width ?? sizes.reduce(0) { $0 + $1.width } + gap * CGFloat(max(0, sizes.count - 1)) * 2
        return CGSize(width: width, height: sizes.map(\.height).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count >= 2 else { return }
        let options = subviews[0].sizeThatFits(.unspecified)
        let done = subviews[1].sizeThatFits(.unspecified)
        let doneX = bounds.maxX - done.width
        let doneWord = doneX + doneInset
        var optionsX = bounds.midX - options.width / 2
        if subviews.count > 2 {
            var smartAdd = subviews[2].sizeThatFits(.unspecified)
            if smartAddWidth > 0 { smartAdd.width = smartAddWidth }
            var space = doneWord - (optionsX + options.width) - smartAdd.width
            let least = centeredGap ?? gap
            if space < 2 * least {
                optionsX = max(bounds.minX, doneWord - 2 * least - smartAdd.width - options.width)
                space = max(0, doneWord - (optionsX + options.width) - smartAdd.width)
            }
            subviews[2].place(at: CGPoint(x: optionsX + options.width + space / 2, y: bounds.midY),
                              anchor: .leading, proposal: ProposedViewSize(smartAdd))
        }
        subviews[0].place(at: CGPoint(x: optionsX, y: bounds.midY), anchor: .leading, proposal: ProposedViewSize(options))
        subviews[1].place(at: CGPoint(x: doneX, y: bounds.midY), anchor: .leading, proposal: ProposedViewSize(done))
    }

    // Each view's own guides only (see Performance in CLAUDE.md).
    func explicitAlignment(of guide: HorizontalAlignment, in bounds: CGRect, proposal: ProposedViewSize,
                           subviews: Subviews, cache: inout ()) -> CGFloat? { nil }
    func explicitAlignment(of guide: VerticalAlignment, in bounds: CGRect, proposal: ProposedViewSize,
                           subviews: Subviews, cache: inout ()) -> CGFloat? { nil }
}
