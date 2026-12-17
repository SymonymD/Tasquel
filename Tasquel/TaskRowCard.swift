import SwiftUI
import OSLog
import UniformTypeIdentifiers
import UIKit

// MARK: - Expanded Card Sizing

/// Everything inside an expanded card is drawn 15% larger than its base size.
let expandedCardScale: CGFloat = 1.15

/// What's being typed in is drawn this much larger again while its field has the keyboard,
/// the same step a card takes as it opens (the user, 2026-12-04: "make things easier to
/// see/read when the user's focus is on them").
let typingStep: CGFloat = 1.15

/// `typingStep` while `typing`; 1 at accessibility text sizes, where its row would crowd or
/// overflow the card.
func typingScale(_ typing: Bool) -> CGFloat {
    typing && !TextSizeSetting.shared.size.isAccessibilitySize ? typingStep : 1
}

/// The user's text size (Settings ▸ Display & Brightness ▸ Text Size), for the
/// expanded-card sizes below. The root view keeps it current; views that read it while
/// drawing redraw when it changes.
@Observable
final class TextSizeSetting {
    static let shared = TextSizeSetting()
    var size: DynamicTypeSize = .large

    fileprivate var traits: UITraitCollection {
        UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size))
    }
}

extension Font {
    /// A text style enlarged for expanded cards (and by `scale`); follows the user's text size.
    static func expandedCard(_ style: UIFont.TextStyle, weight: Font.Weight = .regular, design: Font.Design = .default,
                             scale: CGFloat = 1) -> Font {
        let size = UIFont.preferredFont(forTextStyle: style, compatibleWith: TextSizeSetting.shared.traits).pointSize
        return .system(size: size * expandedCardScale * scale, weight: weight, design: design)
    }

    /// A point size (at the default text size) enlarged for expanded cards; grows and
    /// shrinks with the user's text size like body text.
    static func expandedCard(size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default,
                             scale: CGFloat = 1) -> Font {
        .system(size: expandedCardScaled(size) * scale, weight: weight, design: design)
    }

    /// Like `expandedCard`, but stops growing at 1.6× its default size, as the controls'
    /// frames do (`expandedCardControl`): for row icons and the type/mode button, so they
    /// don't crowd out the name at the largest text sizes. (These fonts read the app's
    /// text size, so a `.dynamicTypeSize` cap around them has no effect.)
    static func expandedCardControl(_ style: UIFont.TextStyle, scale: CGFloat = 1) -> Font {
        let standard = UIFont.preferredFont(forTextStyle: style, compatibleWith: UITraitCollection(preferredContentSizeCategory: .large)).pointSize
        return .system(size: standard * min(textSizeRatio(style), 1.6) * expandedCardScale * scale)
    }

    /// How much larger `style` is at the user's text size than at the default (Large).
    static func textSizeRatio(_ style: UIFont.TextStyle) -> CGFloat {
        let standard = UIFont.preferredFont(forTextStyle: style, compatibleWith: UITraitCollection(preferredContentSizeCategory: .large)).pointSize
        let size = UIFont.preferredFont(forTextStyle: style, compatibleWith: TextSizeSetting.shared.traits).pointSize
        return size / standard
    }

    static func expandedCardControl(size: CGFloat) -> Font {
        .system(size: min(expandedCardScaled(size), size * expandedCardScale * 1.6))
    }
}

/// A length enlarged for expanded cards that follows the user's text size, like body text.
func expandedCardScaled(_ length: CGFloat) -> CGFloat {
    UIFontMetrics(forTextStyle: .body).scaledValue(for: length * expandedCardScale, compatibleWith: TextSizeSetting.shared.traits)
}

/// Like `expandedCardScaled`, but stops growing at 1.6× so controls (checkboxes, icon
/// buttons) don't crowd out the text at the largest sizes.
func expandedCardControl(_ length: CGFloat) -> CGFloat {
    min(expandedCardScaled(length), length * expandedCardScale * 1.6)
}

/// Draws a task's name with its day label (the text marked `Pulses`) faded by `strength`:
/// worked out from the clock each frame, the label pulses on its day without the name being laid out
/// again. Everything else is drawn as it is.
struct DayPulseRenderer: TextRenderer, Animatable {
    /// Marks the day label's text; `isOn` on the task's day.
    struct Pulses: TextAttribute {
        let isOn: Bool
    }
    /// Marks a time's alert bell, which rocks from its top while `jingle` runs (1.3 step 5).
    struct Jingles: TextAttribute {}

    var strength: Double
    /// 0 to 1, over and over while an alert's moment has come: the first 40% a shake that
    /// dies away, the rest still.
    var jingle: Double = 0
    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(strength, jingle) }
        set { strength = newValue.first; jingle = newValue.second }
    }

    /// The pulse at `date`: 0 to 1 and back, easing at each end, 1.1 seconds each way.
    static func strength(at date: Date, from start: Date?) -> Double {
        guard let start else { return 0 }
        return (1 - cos(.pi * date.timeIntervalSince(start) / 1.1)) / 2
    }

    /// The jingle at `date`: 0 to 1 every 2.5 seconds.
    static func jingle(at date: Date, from start: Date?) -> Double {
        guard let start else { return 0 }
        return date.timeIntervalSince(start).truncatingRemainder(dividingBy: 2.5) / 2.5
    }

    private var bellAngle: Double {
        guard jingle > 0, jingle < 0.4 else { return 0 }
        let part = jingle / 0.4
        return sin(part * 3 * 2 * .pi) * 16 * (1 - part)
    }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        for line in layout {
            for run in line {
                if run[Jingles.self] != nil, bellAngle != 0 {
                    let box = run.typographicBounds.rect
                    var rocking = context
                    rocking.translateBy(x: box.midX, y: box.minY)
                    rocking.rotate(by: .degrees(bellAngle))
                    rocking.translateBy(x: -box.midX, y: -box.minY)
                    rocking.draw(run)
                } else if run[Pulses.self]?.isOn == true {
                    var faded = context
                    faded.opacity = 1 - 0.65 * strength
                    faded.draw(run)
                } else {
                    context.draw(run)
                }
            }
        }
    }
}

extension Text {
    /// "⧉ Duplicate" after a task's or item's name whose name another one in its card (or
    /// list) has; Retro "[DUP]". Caption-sized, in orange that keeps 4:1, never struck through.
    /// Its word is a link (`duplicateLink`): a tap on it offers Keep Both or Delete This One
    /// (the user's ask, 2026-11-18). A link, in the name's own text, so it wraps with the name
    /// as before; the rest of the name still renames. The row shows links in the mark's orange
    /// (`tint`) and answers `duplicateLink` (`openURL`).
    static func duplicateMark(_ theme: AppearanceMode) -> Text {
        let retro = Theme.isRetro(theme)
        var word = AttributedString(retro ? "[DUP]" : "Duplicate")
        word.link = duplicateLink
        let mark = retro ? Text(word) : Text("\(Image(systemName: "square.on.square"))\u{00A0}\(Text(word))")
        return mark
            .font(.expandedCard(.caption1, design: retro ? .monospaced : .default))
            .foregroundStyle(Theme.duplicate(theme))
    }

    /// The Duplicate mark's link: not opened, the row answers it with Keep Both or Delete.
    static let duplicateLink = URL(string: "tasquel-duplicate:mark")!

    /// How wide the mark is (it doesn't break), for a row deciding where its icons go.
    static func duplicateMarkWidth(retro: Bool) -> CGFloat {
        let size = UIFont.preferredFont(forTextStyle: .caption1, compatibleWith: TextSizeSetting.shared.traits).pointSize * expandedCardScale
        let font = retro ? UIFont.monospacedSystemFont(ofSize: size, weight: .regular) : UIFont.systemFont(ofSize: size)
        let word = ((retro ? "[DUP]" : "Duplicate") as NSString).size(withAttributes: [.font: font]).width
        return (word + (retro ? 0 : size * 1.6)).rounded(.up) + 2  // and the icon
    }
}

extension View {
    /// Hides a decorative view from VoiceOver, even inside an open card. (An open card is
    /// marked `.accessibilityHidden(false)`, which brings back children hidden with
    /// `.accessibilityHidden(true)`; a representation of nothing stays hidden.)
    func hiddenFromVoiceOver() -> some View {
        accessibilityRepresentation { EmptyView() }
    }

    /// Makes a small control tappable across at least 44×44 points (or the given size)
    /// around its center, without changing its layout. Apply it inside a button's label.
    /// A touch is an area, so a tap target next to one should be in front of it (`zIndex`):
    /// the nearest one in front takes a tap between them, even inside the other.
    func touchTarget(width: CGFloat = 44, height: CGFloat = 44) -> some View {
        background {
            Color.clear
                .frame(width: width, height: height)
                .contentShape(Rectangle())
        }
    }

    /// A tap area at least `height` tall, as wide as the view, without moving anything: for a
    /// button drawn smaller (the 1.2 review's 12: Set Date 25pt, Last Week's Go, Drop and Bring
    /// 31pt). `alignment` .top reaches down only.
    func touchHeight(_ height: CGFloat = 44, alignment: Alignment = .center) -> some View {
        background(alignment: alignment) {
            Color.clear
                .frame(height: height)
                .contentShape(Rectangle())
        }
    }

    func expandedCardFont(_ style: UIFont.TextStyle, weight: Font.Weight = .regular, design: Font.Design = .default,
                          scale: CGFloat = 1) -> some View {
        font(.expandedCard(style, weight: weight, design: design, scale: scale))
    }
}

// MARK: - Task Row (Card)

struct TaskRowCard: View {
    let task: ChecklistTask
    let categoryID: UUID
    let store: ChecklistStore
    let isEditing: Bool
    var isPastWeek: Bool = false
    /// Another task in its card has the same name: its name is marked Duplicate.
    var isDuplicate = false
    /// Moving the task by its handle (edit mode): how far the finger has gone up or down the
    /// screen from where it touched the handle and where it is now (window coordinates), and
    /// the handle let go. The card lifts, moves and drops the row (`TaskReorder`).
    var onHandleDrag: ((_ translation: CGFloat, _ fingerY: CGFloat) -> Void)? = nil
    var onHandleRelease: (() -> Void)? = nil

    private var theme: AppearanceMode { store.appearanceMode }
    private var rc: RetroColor { store.retroColor }

    @State private var isEditingTitle = false
    @State private var editedTitle = ""
    /// The name the rename started with: ended with it unchanged, nothing is renamed, so a
    /// link's page name that came meanwhile stays (the 1.2 review's 9).
    @State private var titleAtRenameStart = ""
    @FocusState private var isTitleFocused: Bool
    /// The link's line under the rename field: its address as edited, nil when there's none
    /// (the task has no link, or the line's ✕ took it away). `TaskLink.edited` reads both.
    @State private var editedLink: String?
    @FocusState private var isLinkFocused: Bool
    /// The link button's Edit Link: the rename opens with the keyboard on the link's line.
    @State private var focusesLinkFirst = false
    @State private var newSubtaskTitle = ""
    @FocusState private var isSubtaskFieldFocused: Bool
    /// An item or sub-task just added with the same name as another of this task's: a note
    /// above the field says so for a few seconds, with Undo.
    @State private var duplicateNote: DuplicateItemNote?
    /// The edit mode's calendar's popover (the card's edit mode), for the task's expiration.
    @State private var showExpiry = false
    /// The options (or the date's calendar), opened from the marks after the name.
    @State private var showMarkOptions = false
    /// Hide Until answered (its line, or the date's calendar), saved in `onChange` once the row
    /// has slid away (`answerHideUntil`).
    @State private var hideUntilAnswer: RepeatShows?
    /// The row sliding off toward the trailing edge, fading, before Hide Until moves its task to
    /// a later week (`answerHideUntil`).
    @State private var isSlidingAway = false
    @Environment(\.freezesTaskOrder) private var freezesTaskOrder
    @Environment(\.hidesAddNote) private var hidesAddNote
    /// The calendar, pin, trash and handle are in the row: from the card's edit mode starting
    /// until they've gathered back onto the handle after it ends (`rowIcons`).
    @State private var showsEditIcons = false
    /// When the day label's pulse started, while it's the task's day (nil: still).
    @State private var pulseStart: Date?
    /// When the alert bell's shake started (`DayPulseRenderer.jingle`), while `isAlertDue`.
    @State private var jingleStart: Date?
    /// Counts the moments the row's time passes while it shows, so it turns orange then.
    @State private var timePassedTick = 0
    /// A swipe right's Move is showing, over the checkbox, which hides (`SwipeToDelete`).
    @State private var isMoveShowing = false
    /// The swipe's trash shows over the row's icons: they fade (`SwipeToDelete.trashShowing`).
    @State private var isTrashShowing = false
    /// Which of them (clock 0 … handle 3) are out in their places; the others are stacked on
    /// the handle, hidden.
    @State private var spreadEditIcons: Set<Int> = []
    @State private var goalKindSelection: GoalUnitKind = .quantity
    @State private var goalTargetInput = GoalAmountInput()
    @State private var goalUnitText = ""
    /// The goal editor's Step; empty means automatic.
    @State private var goalStepInput = GoalAmountInput()
    /// The goal editor's Per: Week or Day (`goalPeriod`), where a 5 | 7 Days toggle was
    /// until 2026-11-23 (the user: "lose the 5/7 toggle and just use 7 to make space for
    /// it"). Switching changes the Target by the days (7 a day is 49 a week). A typed Step
    /// never changes the Target (the goals study, 2026-11-22).
    @State private var goalPeriodSelection: GoalPeriod = .week
    /// A Day goal's days (`goalDays`, nil saved as 7), 1…7.
    @State private var goalDaysSelection = 7
    /// A Day goal's planned days (`goalWeekdays`), or nil for any days.
    @State private var goalWeekdaysSelection: [Int]?
    /// Reach or Stay Under (`goalLimit`).
    @State private var goalLimitSelection = false
    /// Its time of day (`timeOfDay`, minutes), nil for none, and its alert: minutes before,
    /// nil for none, or `goalAlertCustom` for the Custom… moment it has (`alertAt`), kept.
    @State private var goalTimeSelection: Int?
    @State private var goalAlertSelection: Int?
    /// The time's wheel, open under the Time row.
    @State private var goalTimeWheelOpen = false
    /// The last Week ↔ Day switch: switched back with the Target as it made it, the Target
    /// typed before comes back (1h 30m a week is 13m a day, and 13m × 7 would be 1h 31m).
    @State private var lastPeriodSwitch: (from: GoalPeriod, before: GoalAmountInput, after: GoalAmountInput, days: Int)?
    @State private var isEditingGoal = false
    /// An exact amount being typed for the goal (`amountEntry`, in the steps' place).
    @State private var isTypingAmount = false
    /// A Day goal's day picked by a tap on its dot (1 Sunday … 7 Saturday): +, − and a typed
    /// amount count for it. Nil: today.
    @State private var pickedDay: Int?
    /// "This week hasn't started yet" under a Day goal's dots, for a few seconds after a tap
    /// on +, a dot or the typed amount's + in a week to come (`showsWeekNotStartedIfDayGoal`).
    @State private var showsWeekNotStarted = false
    @State private var weekNotStartedShownAt = Date.distantPast
    /// The goal row's room and its parts' own widths, for where its amount goes
    /// (`goalAmountPlacement`).
    @State private var goalRowWidths = GoalRowWidths()
    private struct GoalRowWidths: Equatable {
        var room: CGFloat = 0, sliders: CGFloat = 0, steps: CGFloat = 0, beside: CGFloat = 0, stacked: CGFloat = 0
    }
    private enum AmountPlacement { case beside, stacked, under }
    @State private var amountInput = GoalAmountInput()
    @FocusState private var focusedGoalField: GoalFocus?
    @State private var showOptions = false
    /// The Duplicate mark was tapped: Keep Both or Delete This One.
    @State private var showsDuplicateOptions = false
    /// A past week's mode picked where this week's card has a task of its name in another
    /// mode (`ChecklistStore.namesakeInCurrentWeek`): Keep Both, or make that one this mode.
    @State private var namesakeAsk: NamesakeAsk?
    struct NamesakeAsk: Identifiable {
        let id = UUID()
        let mode: TaskMode, week: DayKey, title: String, theirMode: TaskMode, cardName: String
    }
    /// A finger is on the reorder handle.
    @GestureState private var isHoldingHandle = false
    /// The row's width, its checkbox's (or goal ring's) and its icons', for `stacksIcons`.
    @State private var rowWidth: CGFloat = 0
    @State private var leadingWidth: CGFloat = 0
    @State private var iconsWidth: CGFloat = 0
    /// The day and date marks' width: they sit beside the whole name, not in its last line.
    @State private var markWidth: CGFloat = 0
    /// The goal editor's width and its unit menu's, for `unitNameFitsBesideTarget`.
    @State private var goalFormWidth: CGFloat = 0
    @State private var unitMenuWidth: CGFloat = 0

    /// A custom unit's name fits on the Target row: the label, the unit menu, the number
    /// and the name's least width, 8pt apart. Fixed widths only, so typing a longer name
    /// never moves the field (and its keyboard) to another row.
    private var unitNameFitsBesideTarget: Bool {
        if dynamicTypeSize.isAccessibilitySize || goalFormWidth == 0 { return true }
        let needed = 64 * expandedCardScale + 8 + unitMenuWidth + 8 + 90 * expandedCardScale + 8 + 64 * expandedCardScale
        return needed <= goalFormWidth
    }
    /// Smart Add just added this task: lit like a drop target for a moment.
    private var isHighlighted: Bool { store.highlightedTaskIDs.contains(task.id) }
    /// The add-sub-task (or a list's add-item) field is open.
    @State private var isAddingSubtask = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isCardOpen) private var isCardOpen
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.cardGridScroll) private var gridScroll
    @Environment(\.keyboardIsUp) private var keyboardIsUp
    /// The bottom bar's height over the grid (0 with the keyboard up), for `goalEditorEnd`.
    @Environment(\.cardGridBottomBar) private var gridBottomBar
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.cardWeekStart) private var weekStart
    /// A list with its items folded away. Past weeks show everything: they're view only,
    /// and a folded list there couldn't be opened to see what was in it.
    private var isFolded: Bool { task.isFolded && !isPastWeek }

    /// Its items (or sub-tasks) as shown: with Sort Checked Items on, the checked ones after
    /// the rest, the latest check first. A check moves its item at once, in the check's own
    /// animation (the user, 2026-12-06: it waited a second, "that should be nearly
    /// instantaneous").
    private var shownSubtasks: [SubTask] {
        SubTask.shown(task.subtasks, checkedLast: store.sortsCheckedItems)
    }

    /// The goal text fields, for moving the keyboard between them.
    nonisolated private enum GoalField: Hashable { case target, step, unitName, amount }
    nonisolated private enum GoalFieldPart: Hashable { case number, hours, minutes }
    nonisolated private struct GoalFocus: Hashable {
        let field: GoalField
        let part: GoalFieldPart
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // The name, and its icons beside it or on their own line under it (`stacksIcons`).
            // One layout that switches, so the icons stay the same views either way: rebuilt
            // under the name as edit mode started, they skipped their transitions and just
            // appeared.
            nameAndIconsLayout {
                // The checkbox on the name's first line, not halfway down a name that wraps (the
                // user, the review's A4, 2026-12-04: "Align first row of text with checkbox").
                HStack(alignment: .firstLineCenter, spacing: 10) {
                    // Completion indicator
                    Group {
                        if task.taskType == .goal {
                            goalIndicator
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel("\(task.title) progress")
                                .accessibilityValue(TaskAccessibility.goalValue(task))
                                .accessibilityActions { moveActions }
                        } else {
                            Button {
                                guard !isPastWeek else {
                                    viewOnlyTapped()
                                    return
                                }
                                withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                                    store.toggleTask(categoryID: categoryID, taskID: task.id)
                                }
                            } label: {
                                Group {
                                    if Theme.isRetro(theme) {
                                        Text(task.isCompleted ? "[x]" : "[ ]")
                                            .font(.expandedCard(.subheadline, weight: .bold, design: .monospaced))
                                            .foregroundStyle(task.isCompleted ? Theme.dotComplete(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
                                    } else {
                                        // A plain circle, a date or not: a ring filling as its days went by
                                        // read as a goal's progress (the user, 2026-11-23); the date's
                                        // mark says how far off it is.
                                        Circle()
                                            .fill(task.isCompleted ? Theme.dotComplete(theme, rc: rc) : Color.clear)
                                            .overlay(Circle().stroke(task.isCompleted ? Theme.dotComplete(theme, rc: rc) : Theme.textSecondary(theme, rc: rc), lineWidth: 1.5))
                                            .frame(width: expandedCardControl(18), height: expandedCardControl(18))
                                    }
                                }
                                .modifier(PastWeekDimming(isPastWeek: isPastWeek, theme: theme, isHidden: isMoveShowing))
                                .touchTarget()
                            }
                            .buttonStyle(CheckboxButtonStyle())
                            // A date's next one shown ahead isn't there to check off yet: its name, and
                            // when it comes, as a tap says ("Complete …, View only" before, the 1.2
                            // review's 15).
                            .accessibilityLabel(isForeseen ? task.title : TaskAccessibility.checkboxLabel(task.title, isCompleted: task.isCompleted))
                            .accessibilityHint(isPastWeek && !isForeseen ? "View only" : "")
                            .accessibilityValue(isForeseen ? task.expiresOn.map { "Not here yet, for \(Self.spokenDay($0, calendar: store.calendar))" } ?? "Not here yet"
                                                : expiryDescription)
                            .accessibilityAddTraits(task.isCompleted ? .isSelected : [])
                            .accessibilityActions { moveActions }
                        }
                    }
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { leadingWidth = $0 }

                    // Title
                    if isEditingTitle {
                        // Wraps like the name it replaces, so every part of a long name can be
                        // reached (on one line the start scrolled out of view). Return saves.
                        TextField("Task name", text: $editedTitle, axis: .vertical)
                            .lineLimit(1...8)
                            .fixedSize(horizontal: false, vertical: true)
                            .alignmentGuide(.firstLineCenter) { $0[.firstTextBaseline] - firstLineRise }
                            // (A wrapping field is a text view: it doesn't take its name from the title.)
                            .accessibilityIdentifier("Task name")
                            .accessibilityLabel("Task name")
                            // Growing a line can take it under the keyboard: it scrolls back.
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { _ in keepRenameFieldInView() }
                            // Larger while it has the keyboard (`typingScale`).
                            .font(.expandedCard(size: 16, design: Theme.isRetro(theme) ? .monospaced : .default,
                                                scale: typingScale(isTitleFocused)))
                            .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: isTitleFocused)
                            .cardField(theme, rc: rc, outset: true)
                            .focused($isTitleFocused)
                            // The keyboard opens with the field, so one tap is enough (the link's
                            // line has it instead from the link button's Edit Link).
                            .onAppear {
                                if focusesLinkFirst { isLinkFocused = true } else { isTitleFocused = true }
                                focusesLinkFirst = false
                            }
                            // Escape (a hardware keyboard) puts the old name and link back.
                            .onReceive(NotificationCenter.default.publisher(for: EscapeKey.pressed)) { _ in
                                if isTitleFocused || isLinkFocused { isEditingTitle = false }
                            }
                            // Rotating, or another keyboard, can leave it under the keyboard.
                            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidChangeFrameNotification)) { _ in
                                keepRenameFieldInView()
                            }
                            .onSubmit { commitTitle(returnPressed: true) }
                            .onChange(of: editedTitle) { old, text in
                                if let name = RenameField.submitted(text, was: old) { editedTitle = name; commitTitle(returnPressed: true) }
                            }
                            // Closing the keyboard (Done, or scrolling) also saves the name.
                            .onChange(of: isTitleFocused) { _, _ in renameFocusChanged() }
                            .id(renameFieldID)
                    } else {
                        // One tap renames. The whole width up to the icons is the target, not just
                        // the letters; the day and date marks and the link after the name are their
                        // own buttons.
                        // The day or date mark beside the name, or under it (`stacksMark`).
                        let nameAndMark = stacksMark ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
                            : AnyLayout(HStackLayout(alignment: .lastTextBaseline, spacing: 8))
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            nameAndMark {
                                // Its own tap, on a stack of its own in front of the mark under it: a
                                // touch is an area, and the mark's 44pt area took taps on the name's
                                // lower half (2026-11-20, `touchTarget`). On the stack, not the text,
                                // so the Duplicate word's link inside comes first. zIndex last, or the
                                // layout ignores it.
                                VStack(alignment: .leading, spacing: 0) {
                                    (titleText + linkSpotText)
                                        .font(Theme.isRetro(theme) ? .expandedCard(size: 16, design: .monospaced) : .expandedCard(size: 16))
                                        // All the lines it needs: beside the icons, a row could otherwise get
                                        // one line's height and cut the title off ("Plan Mom's birt…"). While
                                        // a swipe right squeezes the line, the lines it had, ending in "…".
                                        .modifier(KeepsLinesWhileSqueezed())
                                        // The name stays the label (Voice Control's "tap Groceries"); a folded
                                        // list's count is the value, so VoiceOver hears both.
                                        .accessibilityLabel(task.title)
                                        .accessibilityValue(titleValue)
                                        .modifier(RenamableName(isRenamable: !isPastWeek, hint: "Renames the task", rename: startEditingTitle))
                                        .modifier(DuplicateOptions(isShown: $showsDuplicateOptions, isMarked: showsDuplicate, theme: theme,
                                                                   title: "Another task in this card is named “\(task.title)”",
                                                                   keepBoth: { store.keepDuplicates(categoryID: categoryID, taskID: task.id) },
                                                                   delete: { store.deleteTask(categoryID: categoryID, taskID: task.id) }))
                                }
                                .contentShape(Rectangle())
                                .onTapGesture { startEditingTitle() }
                                // The link's button on its place in the name (`linkSpotText`).
                                .overlayPreferenceValue(Text.LayoutKey.self) { layouts in
                                    GeometryReader { proxy in
                                        if let spot = Self.linkSpot(in: layouts, proxy) {
                                            linkButton.position(x: spot.midX, y: spot.midY)
                                        }
                                    }
                                }
                                .zIndex(1)
                                if let markText { markButton(markText) }
                            }
                            // Fades only the day's letters on its day (`DayPulseRenderer`).
                            .onChange(of: isDueToday, initial: true) { _, due in pulseDay(due) }
                            .onChange(of: isAlertDue, initial: true) { _, due in jingleBell(due) }
                            // Its moment coming while the row shows: the bell starts then.
                            .task(id: alertMoment) {
                                guard let alertMoment, alertMoment > store.currentDate else { return }
                                try? await Task.sleep(for: .seconds(alertMoment.timeIntervalSince(store.currentDate)))
                                jingleBell(!task.isCompleted)
                            }
                            // Its time passing while the row shows: the time turns orange then.
                            .task(id: timeMoment) {
                                guard let timeMoment, timeMoment > store.currentDate else { return }
                                try? await Task.sleep(for: .seconds(timeMoment.timeIntervalSince(store.currentDate)))
                                timePassedTick += 1
                            }
                            .zIndex(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                        .onTapGesture { startEditingTitle() }
                        .alignmentGuide(.firstLineCenter) { $0[.firstTextBaseline] - firstLineRise }
                    }

                    if isEditingTitle { Spacer(minLength: 0) }
                }

                if !isPastWeek {
                    // While the name is renamed, ✓ in the icons' place, which stay laid out (hidden)
                    // so the name's field doesn't change width under the typing.
                    rowIcons
                        .opacity(isEditingTitle || isTrashShowing ? 0 : 1)
                        .allowsHitTesting(!isEditingTitle)
                        .accessibilityHidden(isEditingTitle)
                        .overlay(alignment: .trailing) {
                            if isEditingTitle { RenameSaveButton(theme: theme, rc: rc) { commitTitle() } }
                        }
                } else if isForeseen { foreseenIcons } else { pastWeekIcons }
            }
            .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: stacksIcons)
            .modifier(swipeActions)

            // The link's line, under the whole row and lined up with the name: beside the
            // icons it had a third of the card, a few letters of an address.
            if isEditingTitle && editedLink != nil {
                linkLine
                    .padding(.leading, leadingWidth + 10)
                    .id(linkLineID)
            }

            // Ending a subscription Tasquel has no page for: its cancel page's link, if wanted.
            if showsCancelLinkOffer {
                cancelLinkOfferLine
                    .padding(.leading, leadingWidth + 10)
                    .transition(.opacity)
            }

            if task.taskType == .goal {
                goalProgressSection
            } else if !isFolded {
                // Checkbox: sub-tasks. List: its items, unless folded away.
                let duplicates = task.duplicateSubtaskIDs
                // Checked ones last (Settings ▸ Sort Checked Items), after a moment.
                ForEach(shownSubtasks) { subtask in
                    SubTaskRowCard(
                        subtask: subtask,
                        categoryID: categoryID,
                        taskID: task.id,
                        store: store,
                        isEditing: isEditing,
                        isPastWeek: isPastWeek,
                        isListItem: task.taskType == .list,
                        isDuplicate: duplicates.contains(subtask.id)
                    )
                }
                if let note = duplicateNote, !isPastWeek, !isEditing {
                    duplicateItemMessage(note)
                        .opacity(note.isFaded ? 0 : 1)
                        .disabled(note.isFaded)
                        .transition(.opacity)
                }
                // Adding is off while the card is in edit mode. A list's row is a + until it's
                // tapped, like Add task; a sub-task's appears from the task's own +.
                if !isPastWeek && !isEditing && (task.taskType == .list || isAddingSubtask) {
                    HStack(spacing: 12) {
                        subtaskPlus
                        if isAddingSubtask {
                            // Multi-line for the same reason as Add task: Return keeps the keyboard.
                            TextField(subtaskPlaceholder, text: $newSubtaskTitle, axis: .vertical)
                                .lineLimit(1...4)
                                .accessibilityLabel(task.taskType == .list ? "Add item" : "Add sub-task")
                                // An item's size (`SubTaskRowCard`), larger while it has the
                                // keyboard (`typingScale`): from the caption size, it only grew
                                // to an item's (the user, 2026-12-05).
                                .font(.expandedCard(size: 14, design: Theme.isRetro(theme) ? .monospaced : .default,
                                                    scale: typingScale(isSubtaskFieldFocused)))
                                .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: isSubtaskFieldFocused)
                                .cardField(theme, rc: rc, outset: true)
                                // Its fill (drawn 8pt past the text) ends at the type/mode
                                // button's right edge, above.
                                .padding(.trailing, 8)
                                // A list's field opens from its + (a sub-task's whole row does).
                                .transition(reduceMotion ? .identity : .revealFromLeading)
                                .focused($isSubtaskFieldFocused)
                                .submitLabel(.next)
                                .id(subtaskFieldID)
                                .onChange(of: newSubtaskTitle) { old, text in submitTypedSubtask(text, pasted: TypedLines.pastesLines(from: old, to: text)) }
                                // An empty field closes when the keyboard does.
                                .onChange(of: isSubtaskFieldFocused) { _, focused in
                                    guard !focused else { return }
                                    // However the keyboard went away, what was typed is added;
                                    // an empty field then closes.
                                    addSubtask(keepTyping: false)
                                    withAnimation(reduceMotion ? nil : .easeIn(duration: 0.2)) { isAddingSubtask = false }
                                }
                        } else {
                            // Holds the open row's height, so opening it moves nothing below,
                            // with the field's words where they'll be ("Add Item").
                            Text(" ")
                                .font(.expandedCard(size: 14))
                                .cardField(theme, rc: rc, outset: true)
                                .frame(maxWidth: .infinity)
                                .hidden()
                                .overlay(alignment: .leading) {
                                    PlusRowLabel(text: subtaskPlaceholder,
                                                 font: .expandedCard(size: 14, design: Theme.isRetro(theme) ? .monospaced : .default),
                                                 theme: theme, rc: rc, action: openSubtaskField)
                                }
                        }
                    }
                    .padding(.leading, 24 * expandedCardScale)
                    .padding(.vertical, 2)
                    .transition(task.taskType == .list || reduceMotion ? .identity : .revealFromLeading)
                }
            }
        }
        // The full row, whichever way its icons go (the name fills what they leave).
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { rowWidth = $0 }
        // The card keeps its order while this task's options or calendar are open.
        .onChange(of: showOptions || showMarkOptions || showExpiry) { _, open in freezesTaskOrder(open) }
        // Gone with its options open (a date moved it to another week): the card's order is
        // let go, as closing them would.
        .onDisappear { if showOptions || showMarkOptions || showExpiry { freezesTaskOrder(false) } }
        .task(id: store.taskAwaitingFirstInput) {
            // Debug `-uiState editingTask`, as the row appears: here, not in an `onAppear` of its
            // own, which nested the row's type a level past its budget (`ViewTypeDepthTests`).
            applyDebugRename()
            guard store.taskAwaitingFirstInput == task.id else { return }
            store.taskAwaitingFirstInput = nil
            // Its card was closed meanwhile (Smart Add was still working): the field is
            // hidden, so the keyboard stays down.
            guard isCardOpen else { return }
            if task.taskType == .goal {
                focusedGoalField = GoalFocus(field: .target, part: goalKindSelection == .time ? .hours : .number)
            } else {
                openSubtaskField()
            }
        }
        // The keyboard's Done saves what was typed (`saveTypedOnDone`); Hide Until answered, and
        // its slide (`answerHideUntil`); the goal's open settings closed by a tap outside the row.
        // One modifier for all, a type boundary: the row's type gains no level
        // (`ViewTypeDepthTests`, whose budget it's at).
        .modifier(HideUntilSlide(doneRequests: store.keyboardDoneRequests, onDone: saveTypedOnDone,
                                 answer: $hideUntilAnswer, isSlidingAway: isSlidingAway, slides: !reduceMotion,
                                 sign: layoutDirection == .rightToLeft ? -1 : 1, onAnswer: settleHideUntil,
                                 store: store, taskID: task.id,
                                 goalEditorOpen: isEditingGoal, closeGoalEditor: { closeGoalEditing() }))
        // A goal field with the keyboard up: the editor's end (the Step's hint and Save Goal)
        // above the keyboard too, not only the field (a tester typed a Step blind, 2026-11-22).
        .onChange(of: focusedGoalField) { _, focused in
            if focused != nil { keepGoalEditorInView(after: 0.4) }
        }
        // Goal picked in the options: its Set row comes out from under the bottom bar.
        .onChange(of: showOptions) { _, open in
            if !open, task.taskType == .goal, task.goalTarget == nil { keepGoalEditorInView(after: 0.1) }
        }
        // Edit mode removes the add-sub-task (or add-item) field before it loses focus, so
        // its save-on-close never runs: what was typed is added now.
        .onChange(of: isEditing) { _, editing in
            guard editing else { return }
            addSubtask(keepTyping: false)
            isAddingSubtask = false
            // The card's edit button closes the task's own editing too: the goal editor as its
            // Cancel does, keeping what's saved, and an amount being typed, not added (the user,
            // 2026-12-10: a goal editor Smart Add opened stayed open in edit mode).
            if isEditingGoal { closeGoalEditing() }
            if isTypingAmount { closeAmount() }
        }
        // A field in a closed card never keeps the keyboard (its + may finish opening it
        // after the card closed).
        .onChange(of: isSubtaskFieldFocused) { _, focused in
            if focused && !isCardOpen { isSubtaskFieldFocused = false }
        }
        // The Duplicate note goes after 4 seconds (with VoiceOver it stays until the next
        // add, so Undo can be reached). While the field has the keyboard it fades but keeps
        // its place until the keyboard goes, so the field doesn't move up under the typing.
        .task(id: duplicateNote?.token) {
            guard duplicateNote != nil, !voiceOverEnabled else { return }
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            withAnimation(.snappy(duration: 0.25)) {
                if isSubtaskFieldFocused { duplicateNote?.isFaded = true } else { duplicateNote = nil }
            }
        }
        .onChange(of: isSubtaskFieldFocused) { _, focused in
            guard !focused, duplicateNote?.isFaded == true else { return }
            withAnimation(.snappy(duration: 0.25)) { duplicateNote = nil }
        }
        // Its item was deleted or renamed: the note goes too.
        .onChange(of: duplicateNoteIsStale) { _, stale in
            if stale { withAnimation(.snappy(duration: 0.25)) { duplicateNote = nil } }
        }
        .background {
            if isHighlighted {
                RoundedRectangle(cornerRadius: 8).fill(Theme.accent(theme, rc: rc).opacity(0.12)).padding(-4)
            }
        }
        // Tapped in the week's drop-down (`WeekPanel`): once its card has opened, the row
        // scrolls into view and is lit, so it's clear which task it was.
        .modifier(RevealedFromWeekPanel(store: store, taskID: task.id, isRevealed: store.revealTaskIDs.contains(task.id),
                                        scrolls: store.revealTaskIDs.first == task.id,
                                        gridScroll: gridScroll, reduceMotion: reduceMotion))
        // Smart Add's highlight fades after a moment. If the row goes meanwhile (Undo), it's
        // cleared at once.
        .task(id: isHighlighted) {
            guard isHighlighted else { return }
            try? await Task.sleep(for: .seconds(0.7))
            guard isHighlighted else { return }
            if Task.isCancelled {
                store.highlightedTaskIDs.remove(task.id)
            } else {
                _ = withAnimation(.easeOut(duration: 0.3)) { store.highlightedTaskIDs.remove(task.id) }
            }
        }
        // A light tap for ticking off; a success for reaching a goal.
        .sensoryFeedback(trigger: task.isCompleted) { _, done in done && task.taskType != .goal ? .impact(weight: .light) : nil }
        .sensoryFeedback(.success, trigger: task.goalIsComplete) { wasDone, done in !wasDone && done }
    }

    /// In edit mode, VoiceOver's way to reorder (the drag handle is for touch): on the
    /// task's own checkbox or goal ring, not its sub-tasks, and only the moves there are.
    @ViewBuilder
    private var moveActions: some View {
        if isEditing && !isPastWeek,
           let tasks = store.selectedWeek?.categories.first(where: { $0.id == categoryID })?.reorderGroup(for: task.id),
           let index = tasks.firstIndex(where: { $0.id == task.id }) {
            if index > 0 {
                Button("Move Up") { withAnimation { store.moveTask(categoryID: categoryID, taskID: task.id, by: -1) } }
            }
            if index < tasks.count - 1 {
                Button("Move Down") { withAnimation { store.moveTask(categoryID: categoryID, taskID: task.id, by: 1) } }
            }
        }
    }

    /// No confirmation: the delete can be undone from the message that follows.
    private func deleteTask() {
        withAnimation(.snappy(duration: 0.2)) {
            store.deleteTask(categoryID: categoryID, taskID: task.id)
        }
    }

    /// Row icons are 10% larger than the other expanded-card elements.
    private let rowIconSize: CGFloat = 16 * 1.1

    /// In a past week only the type and mode, where another mode brings the task into this
    /// week (`ChecklistStore.bringIntoCurrentWeek`; the user, 2026-11-16).
    private var pastWeekIcons: some View {
        HStack(spacing: 0) {
            taskOptionsButton
        }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { iconsWidth = $0 }
            // The ask's dialog, only while it's asking: on every past week's row, dialogs'
            // preferences (merged up the whole screen on every update) slowed week swipes.
            .background {
                if namesakeAsk != nil {
                    Color.clear
                        .confirmationDialog(namesakeAsk.map { "“\($0.title)” is already in \($0.cardName) this week" } ?? "",
                                            isPresented: Binding(get: { namesakeAsk != nil }, set: { if !$0 { namesakeAsk = nil } }),
                                            titleVisibility: .visible, presenting: namesakeAsk) { ask in
                            Button("Keep Both") {
                                store.bringIntoCurrentWeek(categoryID: categoryID, taskID: task.id, fromWeekStarting: ask.week,
                                                           mode: ask.mode, keepingBoth: true)
                            }
                            Button("Make That One \(ask.mode.label)") {
                                store.giveNamesakeMode(categoryID: categoryID, taskID: task.id, fromWeekStarting: ask.week, mode: ask.mode)
                            }
                            Button("Cancel", role: .cancel) {}
                        } message: { ask in
                            Text("There it's \(ask.theirMode.label). Bring this one too, or make that one \(ask.mode.label)?")
                        }
                }
            }
    }

    /// A date's next one shown ahead (`isForeseen`) keeps its type and mode button, so its row
    /// looks as it will once it's here (the user, 2026-12-11: "the type/mode button is
    /// missing"); a tap says it isn't here yet, as its checkbox does.
    private var foreseenIcons: some View {
        Button { viewOnlyTapped() } label: {
            TaskOptionsLabel(type: task.taskType, mode: task.mode, theme: theme, rc: rc)
                .frame(minHeight: expandedCardControl(36))
                .contentShape(Rectangle())
                .touchTarget()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Task options: \(task.taskType.label), \(task.mode.label)\(task.repeatWords.map { ", \($0)" } ?? "")")
        .accessibilityHint("Not here yet")
        .accessibilityRemoveTraits(.isSelected)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { iconsWidth = $0 }
    }

    /// The task's type and mode icons; tap to change either.
    private var taskOptionsButton: some View {
        Button { Self.afterEndingTyping { showOptions = true } } label: {
            TaskOptionsLabel(type: task.taskType, mode: task.mode, theme: theme, rc: rc)
                .frame(minHeight: expandedCardControl(36))
                .contentShape(Rectangle())
                .touchTarget()
        }
        .buttonStyle(.plain)
        // With a date that repeats, that too: "One-Time, every month" (Marcus heard only
        // "One-Time" for his rent; the days study, 2026-11-22).
        .accessibilityLabel("Task options: \(task.taskType.label), \(task.mode.label)\(task.repeatWords.map { ", \($0)" } ?? "")")
        .accessibilityRemoveTraits(.isSelected)  // the checkbox type's checkmark icon isn't a state
        .popover(isPresented: $showOptions) {
            taskOptionsPicker(onDone: { showOptions = false })
        }
    }

    /// A swipe left shows Delete (2026-11-24): not in a past week, the card's edit mode (its
    /// trash is there) or while the name or goal is being edited. A swipe right shows Move (1.3
    /// step 3, the user's design, 2026-12-02), and a list's Uncheck All beside it (step 4, the
    /// user, 2026-12-03). (Its own property: in the row's chain the compiler gave up.)
    private var swipeActions: SwipeToDelete {
        let onUncheckAll: (() -> Void)? = task.taskType == .list ? { uncheckAll() } : nil
        return SwipeToDelete(id: task.id, name: task.title,
                      isEnabled: !isPastWeek && !isEditing && !isEditingTitle && !isEditingGoal && !isTypingAmount,
                      store: store, theme: theme, onDelete: deleteTask,
                      moveTargets: moveTargets, onMove: moveTo, moveShowing: $isMoveShowing, trashShowing: $isTrashShowing,
                      // The checkbox: the name then keeps its 10pt gap after Move, as after the
                      // checkbox (the user, 2026-12-02: "a little more space").
                      moveCovers: expandedCardControl(18),
                      onUncheckAll: onUncheckAll, canUncheckAll: task.hasCheckedItems,
                      // A repeating task's Skip, beside the trash (the user, 2026-12-08), or one
                      // whose date repeats, skipping its date (the switcher study of 2026-12-12).
                      onSkip: ChecklistStore.canSkip(task) ? { skipThisWeek() } : nil,
                      skipWhat: skipWhat)
    }

    /// What its Skip skips: "This Week", or its date ("Fri, Dec 18").
    private var skipWhat: String {
        task.skipsByDate ? task.expiresOn.map { store.dayWords($0) } ?? "This Week" : "This Week"
    }

    /// Skip, beside the trash on a repeating task's swipe: the task stays while "Skipping this
    /// week" counts down under it, with Undo and Confirm (`ChecklistStore.beginSkip`,
    /// `SkipCountdownRow`), then it's gone this week, back the next. With VoiceOver it waits for
    /// Undo or Confirm.
    private func skipThisWeek() {
        let voiceOver = UIAccessibility.isVoiceOverRunning
        withAnimation(.snappy(duration: 0.2)) {
            store.beginSkip(categoryID: categoryID, taskID: task.id, countsDown: !voiceOver)
        }
        let what = task.skipsByDate ? task.expiresOn.map { "on \(store.dayWords($0))" } ?? "this week" : "this week"
        AccessibilityNotification.Announcement(voiceOver
            ? "Skipping \(task.title) \(what). Confirm or Undo, under it."
            : "Skipping \(task.title) \(what) in \(Int(store.skipCountdown)) seconds. Undo is under it.").post()
    }

    /// A list's Uncheck All, from a swipe right beside Move (1.3 step 4, `SwipeToDelete`).
    private func uncheckAll() {
        withAnimation(.snappy(duration: 0.25)) { store.uncheckAll(categoryID: categoryID, taskID: task.id) }
    }

    /// The task's type, mode, day and date: from its options button, or from the mark after
    /// its name (`startsOnDate` for a date's calendar, which then closes it all).
    /// The week's other cards, for Move (1.3 step 3).
    private var moveTargets: [TaskOptionsPicker.MoveTarget] {
        (store.selectedWeek?.categories ?? []).filter { $0.id != categoryID }.map { TaskOptionsPicker.MoveTarget(id: $0.id, name: $0.name) }
    }

    /// Moves the task to another card of its week (`ChecklistStore.moveTask`).
    private func moveTo(_ target: UUID) {
        withAnimation(.snappy(duration: 0.25)) {
            store.moveTask(categoryID: categoryID, taskID: task.id, toCategoryID: target)
        }
    }

    private func taskOptionsPicker(startsOnDate: Bool = false, whenOnly: Bool = false, onDone: @escaping () -> Void) -> TaskOptionsPicker {
        if isPastWeek, let week = weekStart ?? store.selectedWeek?.startDay {
            // The modes only: Repeating, or Carry Over for a task that isn't done, brings it
            // into this week once the popup has closed, and the screen goes there.
            return TaskOptionsPicker(
                type: task.taskType, mode: task.mode, theme: theme, rc: rc,
                onSelectType: { _ in },
                onSelectMode: { mode in
                    onDone()
                    let categoryID = categoryID, taskID = task.id
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        // A task of its name in this week's card, in another mode: ask first.
                        if let other = store.namesakeInCurrentWeek(categoryID: categoryID, taskID: taskID, fromWeekStarting: week, mode: mode) {
                            namesakeAsk = NamesakeAsk(mode: mode, week: week, title: other.title, theirMode: other.mode, cardName: other.cardName)
                        } else {
                            store.bringIntoCurrentWeek(categoryID: categoryID, taskID: taskID, fromWeekStarting: week, mode: mode)
                        }
                    }
                },
                onDone: onDone,
                // (A list comes with its checks, `resetRecurringTask`.)
                pastWeekNote: task.isCompleted ? "Repeating brings it into this week, \(task.taskType == .list ? "checks kept" : "unchecked")"
                                               : "Carry Over or Repeating brings it into this week"
            )
        }
        return TaskOptionsPicker(
                type: task.taskType, mode: task.mode, theme: theme, rc: rc,
                confirmsLeavingGoal: task.goalTarget != nil || task.goalProgress != nil,
                onSelectType: { type in
                    withAnimation(.snappy(duration: 0.2)) {
                        store.updateTaskType(categoryID: categoryID, taskID: task.id, type: type)
                    }
                },
                onSelectMode: { store.updateTaskMode(categoryID: categoryID, taskID: task.id, mode: $0) },
                onDone: onDone,
                isThisWeekOnlyCategory: store.selectedWeek?.categories.first { $0.id == categoryID }?.isThisWeekOnly == true,
                day: task.dayOfWeek,
                dayIsADate: task.taskType != .goal && task.dateRepeat == nil,
                dateIsADay: task.dateIsDay == true,
                onSelectDay: { day in
                    withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) {
                        store.setTaskDay(categoryID: categoryID, taskID: task.id, day: day)
                    }
                },
                // An every-day goal's plan is all seven days, so a tap takes one out (JB,
                // 2026-12-17: Friday tapped on "Drink 48oz of water every day" did nothing,
                // having set the task's day, which a Day goal doesn't use).
                planDays: task.isDayGoal ? (task.goalWeekdays ?? ((task.goalDays ?? 7) >= 7 ? Array(1...7) : nil)) : nil,
                // The Day row changes a Day goal's planned days, saved at once as the goal
                // settings' Pick Days, the day count following (Any takes the plan away).
                onSelectPlanDays: { days in
                    withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) {
                        store.setGoalStep(categoryID: categoryID, taskID: task.id, step: task.goalStep,
                                          days: task.goalWeekdays?.count ?? task.goalDays, period: .day,
                                          weekdays: days, limit: task.goalLimit == true)
                    }
                },
                isDayGoal: task.isDayGoal,
                firstWeekday: store.firstWeekday,
                date: task.expiresOn, dateIsWeek: task.expiresWithWeek, dateRepeat: task.dateRepeat,
                dateRepeatWeek: task.dateRepeatWeek, dateRepeatDay: task.dateRepeatDay,
                hideUntil: hideUntilInCalendar(closing: onDone),
                lateSince: task.isOverdue(today: store.currentDay) ? task.expiresOn : nil,
                earliestDate: store.earliestDate(for: task), today: store.currentDay, taskTitle: task.title,
                weekStart: store.selectedWeek?.startDay,
                onSelectDate: { day, week, repeats, repeatWeek in
                    // The first date asks whether Tasquel may remind (never at launch).
                    if day != nil && store.remindsBeforeExpiry { TaskNotifications.shared.requestPermissionIfNeeded() }
                    withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                        // The place the menu shows (a last Saturday stays the last: nil would be
                        // the date's own place, the 4th on the 22nd–28th).
                        store.setTaskDate(categoryID: categoryID, taskID: task.id, lastDay: day, wholeWeek: week, repeats: repeats,
                                          repeatWeek: repeatWeek)
                    }
                },
                onRepeatUntil: { day, week in repeatWeeklyUntil(day, wholeWeek: week) },
                time: task.usedTime,
                alertMinutesBefore: task.alertMinutesBefore,
                alertAt: task.alertAt,
                onSelectTime: setTime,
                datesRemind: store.remindsBeforeExpiry,
                remindersOff: task.remindersOff == true,
                onRemindersOff: { store.setRemindersOff(categoryID: categoryID, taskID: task.id, off: $0) },
                isDaysTask: task.isDaysTask,
                moveTargets: moveTargets,
                onMove: { target in
                    onDone()
                    // Once the options have closed, as a past week's mode does.
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { moveTo(target) }
                },
                whenOnly: whenOnly,
                startsOnDate: startsOnDate,
                onDateDone: startsOnDate ? onDone : nil
            )
    }

    /// Any typing ends first, so a name being edited in another row saves and the keyboard
    /// closes (it stayed up, that row's field still editable, under a popover opened from
    /// here; the user, 2026-11-14), and so does what's typed in Add task, as whenever the
    /// keyboard closes. Then `open` runs once the keyboard is down: a popover opened as the
    /// keyboard went was cancelled, and on iPad one opened with it up went off the screen.
    static func afterEndingTyping(_ open: @escaping () -> Void) {
        if UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { open() }
        } else {
            open()
        }
    }

    /// The day and date marks after the name: a button that opens what they show, the date's
    /// calendar or the options with the Day row (the user kept tapping them, 2026-11-14).
    /// Plain in a past week and in the card's edit mode.
    @ViewBuilder
    private func markButton(_ mark: Text) -> some View {
        let font: Font = Theme.isRetro(theme) ? .expandedCard(size: 16, design: .monospaced) : .expandedCard(size: 16)
        // On one line beside the name; under it, it wraps where it can (before a "·") rather
        // than run off the card. Its one-line width is measured either way (`stacksMark`).
        // The pulse and the jingle are worked out from the clock each frame, never animated
        // state: a `repeatForever` animation also plays any layout change made in its update,
        // over and over, and a mark that moved under the name as its time was set swung there
        // and back diagonally until the app was opened again (the user, 2026-12-09).
        let shown = TimelineView(.animation(paused: pulseStart == nil && jingleStart == nil)) { context in
            mark
                .font(font)
                .textRenderer(DayPulseRenderer(strength: DayPulseRenderer.strength(at: context.date, from: pulseStart),
                                               jingle: DayPulseRenderer.jingle(at: context.date, from: jingleStart)))
        }
        .fixedSize(horizontal: !stacksMark, vertical: true)
            .background(alignment: .topLeading) {
                mark.font(font)
                    .fixedSize()
                    .hidden()
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { markWidth = $0 }
            }
        // Not a button since 2026-12-13 (JB: "just the one type/mode popup triggered by tapping
        // the type/mode button, and disable the other 2"): what it says is read with the name.
        shown.accessibilityHidden(true)
    }

    /// The day and date marks, if any (see `dayMark`, `dateMark`).
    private var markText: Text? {
        // Not in the card's edit mode: the name has the row (its calendar shows a date there),
        // where the marks pushed the edit icons onto a line of their own (2026-11-15).
        guard !showsEditIcons else { return nil }
        if let days = daysTaskMark {
            // "Tue, Thu · 4:30 PM" (the user's words, 2026-12-10).
            guard let time = timeMark else { return days }
            return Text("\(days)\u{00A0}·\u{00A0}\(time)")
        }
        let when: Text? = switch (dayMark, dateMark) {
        // A date in this week on its own day says the day once ("📅 Fri", `dateMark`).
        case let (day?, date?): dateIsItsDay ? date : Text("\(day)  \(date)")
        case let (day?, nil): day
        case let (nil, date?): date
        case (nil, nil): nil
        }
        guard let time = timeMark else { return when }
        return when.map { Text("\($0)  \(time)") } ?? time
    }

    /// A days task's days after its name, "Tue, Thu" (`ChecklistTask.daysTaskWords`), with the
    /// calendar a repeating day's mark has. Not with a day or a date of its own, whose marks say it.
    private var daysTaskMark: Text? {
        guard task.isDaysTask, task.dayOfWeek == nil, task.expiresOn == nil else { return nil }
        let retro = Theme.isRetro(theme)
        let words = task.daysTaskWords(firstWeekday: store.firstWeekday)
        let label = Text(verbatim: retro ? "[\(words.uppercased())]" : words)
        return Text("\(Text(Image(systemName: "calendar")))\u{00A0}\(label)")
            .font(.expandedCard(.caption1, design: retro ? .monospaced : .default))
            .foregroundStyle(Theme.textSecondary(theme, rc: rc))
    }

    /// A days task's mark as VoiceOver hears it, "Tuesday, Thursday, 4:30 PM": the button's
    /// label is what it does, "Change day of …", which said nothing of the days.
    private var daysTaskSaid: String? {
        guard task.isDaysTask, task.dayOfWeek == nil, task.expiresOn == nil else { return nil }
        let days = task.daysTaskWords(firstWeekday: store.firstWeekday, short: false)
        return task.timeOfDay.map { "\(days), \(TaskTime.text($0))" } ?? days
    }

    /// "3:40 PM" after the day or date, with a bell when it alerts (1.3 step 5).
    private var timeMark: Text? {
        guard let minutes = task.usedTime else { return nil }
        let retro = Theme.isRetro(theme)
        // A fifth smaller than the time (the user, 2026-12-02), and marked to jingle.
        let icon = Text(Image(systemName: "bell.fill")).font(.expandedCard(.caption1, scale: 0.8))
            .customAttribute(DayPulseRenderer.Jingles())
        let time = Text(verbatim: TaskTime.text(minutes))
        let mark = task.hasOwnAlert && task.remindersOff != true ? Text("\(time)\u{00A0}\(icon)") : time
        // The day's and date's size (`dayMark`): the marks' own 16pt was a size larger. Once
        // its time has passed, unfinished, the time and its bell are the late orange.
        return mark
            .font(.expandedCard(.caption1, design: retro ? .monospaced : .default))
            .foregroundStyle(isTimePast ? Theme.late(theme) : Theme.textSecondary(theme, rc: rc))
    }

    /// When the task's time comes on the day it's for (`ChecklistStore.timeMoment`): with no
    /// day or date, today's. None in a past week.
    private var timeMoment: Date? {
        guard let weekStart, !isPastWeek else { return nil }
        return store.timeMoment(of: task, inWeekStarting: weekStart)
    }

    /// Its time has passed and it isn't done (the user, 2026-12-08: "change the time and the
    /// bell to orange"): no "late" word, which is a day's, so a row never says it twice.
    private var isTimePast: Bool {
        _ = timePassedTick
        return timeMoment.map { $0 <= store.currentDate } ?? false
    }

    /// The row's icons: add sub-task (checkbox tasks) or fold (lists), type and mode, and in
    /// the card's edit mode the calendar (instead of type and mode), pin, delete and the
    /// reorder handle.
    private var rowIcons: some View {
        HStack(spacing: 0) {
            if task.taskType == .checkbox && !showsEditIcons { addSubtaskButton.transition(outsideEditIconTransition) }
            if task.taskType == .list { foldButton }
            // In the card's edit mode the calendar (the task's expiration) takes the type and
            // mode's place; those change outside it.
            if !showsEditIcons { taskOptionsButton.transition(outsideEditIconTransition) }
            if showsEditIcons {
                HStack(spacing: 0) {
                    editIcon(0, expiryButton)
                    editIcon(1, pinButton)
                    editIcon(2, deleteButton)
                    editIcon(3, reorderHandle)
                }
                // Added stacked and hidden: they run out to their places.
                .onAppear { runOutEditIcons() }
                .onDisappear { spreadEditIcons = [] }
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { iconsWidth = $0 }
        .onChange(of: isEditing, initial: true) { _, editing in
            if editing {
                // Back into edit mode while they were gathering: out they go again.
                if showsEditIcons { runOutEditIcons() } else { showsEditIcons = true }
            } else if showsEditIcons {
                // They gather back onto the handle and go; then type and mode grow back.
                withAnimation(iconsGather) { spreadEditIcons = [] } completion: {
                    if !isEditing { showsEditIcons = false }
                }
            }
        }
    }

    /// As the card's edit mode starts, type and mode (and a checkbox's +) shrink away first;
    /// meanwhile the calendar, pin, trash and handle are added stacked on the handle and hidden,
    /// and once type and mode are gone they run out to their places (`iconRunOut`). Leaving
    /// edit mode they gather back onto the handle and fade (`iconsGather`), and only then go,
    /// with type and mode growing back. Reduce Motion: they fade. (Moved by state, not by a
    /// transition: an offset transition here only faded, the icons appearing in their places.)
    private static let iconSwapOut = 0.14

    /// Once type and mode are gone, each on a quick spring with two bounces (0.5: 0.25 was
    /// too little, 0.4 bounced once, 0.55 on shorter periods was jittery), so it runs past its place and settles back, as if they ran in and skidded to a stop (the
    /// user's words): the calendar first, the one with the farthest to go, then the pin and the
    /// trash 0.04s apart, each a little quicker, and the handle last. (All together on one
    /// curve looked mechanical; a 0.25s ease-out was too even; a curve with nearly all its
    /// movement in the first 50ms looked like no animation.)
    private func iconRunOut(_ index: Int) -> Animation {
        guard !reduceMotion else { return .easeInOut(duration: 0.2) }
        // A bouncier spring settles later, so the periods are shorter: each still settles when
        // it did at bounce 0.4 with 0.27…0.2s (about 0.64 × period ÷ (1 − bounce)).
        let periods = [0.23, 0.21, 0.19, 0.17]
        return .spring(duration: periods[index], bounce: 0.5).delay(Self.iconSwapOut + 0.02 + Double(index) * 0.04)
    }

    private func runOutEditIcons() {
        for index in 0..<4 {
            withAnimation(iconRunOut(index)) { _ = spreadEditIcons.insert(index) }
        }
    }

    /// The `index`th edit icon (clock 0 … handle 3): stacked on the handle and hidden until
    /// it has run out to its place.
    private func editIcon(_ index: Int, _ icon: some View) -> some View {
        icon
            .offset(x: stackedOffset(index))
            .opacity(spreadEditIcons.contains(index) ? 1 : 0)
    }

    private var iconsGather: Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .easeIn(duration: Self.iconSwapOut)
    }

    private var outsideEditIconTransition: AnyTransition {
        guard !reduceMotion else { return .opacity.animation(.easeInOut(duration: 0.2)) }
        let shrunk = AnyTransition.scale(scale: 0.01).combined(with: .opacity)
        return .asymmetric(insertion: shrunk.animation(.easeOut(duration: 0.2)),
                           removal: shrunk.animation(.easeIn(duration: Self.iconSwapOut)))
    }

    /// How far the `index`th edit icon (clock 0 … handle 3) is from its place while they're
    /// stacked on the handle.
    private func stackedOffset(_ index: Int) -> CGFloat {
        guard !spreadEditIcons.contains(index), !reduceMotion else { return 0 }
        return CGFloat(3 - index) * expandedCardControl(36) * (layoutDirection == .rightToLeft ? -1 : 1)
    }

    /// Where beside the icons the name's widest word wouldn't fit (and at accessibility text
    /// sizes) they get their own line under it, at its trailing end, which keeps the name the
    /// whole width: beside them it had a column too narrow for one word ("Gr / oc / eri / es").
    private var nameAndIconsLayout: AnyLayout {
        // Beside the name, on its first line, as the checkbox is.
        stacksIcons ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 6)) : AnyLayout(HStackLayout(alignment: .firstLineCenter, spacing: 10))
    }

    /// How far above the name's first baseline its first line's middle is: half a capital's
    /// height (`firstLineCenter`).
    private var firstLineRise: CGFloat { expandedCardScaled(16) * 0.36 }

    /// The link's place in the name: a blank of its button's size after the last word, so
    /// the button follows the name like a word and the name has the line's whole width (the
    /// review's A4, 2026-12-04: beside the name it held a column of its own, and "Banana
    /// bread recipe" broke after "Banana"). The button goes on it (`linkSpot(in:_:)`).
    /// Nothing without a link, and not in the card's edit mode, where the name gives its room
    /// to the edit icons.
    private var linkSpotText: Text {
        guard task.link != nil, !showsEditIcons else { return Text(verbatim: "") }
        let size = expandedCardControl(Self.linkDiameter)
        let blank = Text(Image(size: CGSize(width: size, height: size)) { _ in })
            .customAttribute(LinkSpot())
            // Its middle on the line's middle.
            .baselineOffset(-(size / 2 - firstLineRise))
        // Non-breaking spaces: it wraps with the last word, never onto a line alone.
        return Text(verbatim: "\u{00A0}\u{00A0}") + blank
    }

    /// Where the link's blank (`linkSpotText`) was laid out, in `proxy`'s space.
    static func linkSpot(in layouts: [Text.LayoutKey.AnchoredLayout], _ proxy: GeometryProxy) -> CGRect? {
        for anchored in layouts {
            let origin = proxy[anchored.origin]
            for line in anchored.layout {
                for run in line where run[LinkSpot.self] != nil {
                    return run.typographicBounds.rect.offsetBy(dx: origin.x, dy: origin.y)
                }
            }
        }
        return nil
    }

    /// The row's icons get their own line under the name (`rowIcons`) where beside it they'd
    /// leave it too little room: at accessibility text sizes, and wherever the name's widest
    /// word wouldn't fit beside them, so a name never breaks mid-word. (In the card's edit
    /// mode a list has five icons, with the pin: "Grocerie / s" at the default size; at XXXL
    /// with four it had a 48pt column, "Gro / ceri / es".) The widths it compares don't
    /// depend on where the icons go, so it can't flip back and forth.
    private var stacksIcons: Bool {
        if dynamicTypeSize.isAccessibilitySize { return true }
        guard rowWidth > 0, iconsWidth > 0 else { return false }
        let widest = max(TaskRowCard.widestWord(of: titleWords, retro: Theme.isRetro(theme)),
                         showsDuplicate ? Text.duplicateMarkWidth(retro: Theme.isRetro(theme)) : 0)
        return nameRoom(iconsBeside: true) - linkRoom < widest
    }

    /// The width the name has: beside the icons, or the whole row when they're under it.
    private func nameRoom(iconsBeside: Bool) -> CGFloat {
        rowWidth - leadingWidth - 10 - (iconsBeside ? 10 + iconsWidth : 0)  // the row's gaps
    }

    /// The day or date mark goes on a line of its own under the name unless the whole name
    /// and the mark fit on one line, and always at accessibility sizes. Beside a name that
    /// wraps, it took its width from every line: at the largest size "Plan Mom's birthday"
    /// read "Pl / an / M / o / m's", and on an SE a long name beside "Sun · late" ran to
    /// seven lines (the 2026-11-15 review). So the mark never squeezes the name, and the
    /// icons' rule (`stacksIcons`) needn't count it.
    private var stacksMark: Bool {
        guard markText != nil else { return false }
        if dynamicTypeSize.isAccessibilitySize { return true }
        guard rowWidth > 0 else { return false }
        let retro = Theme.isRetro(theme)
        // The name's line also holds "⧉ Duplicate" and the pin (`titleText`).
        let line = TaskRowCard.lineWidth(of: titleWords.joined(separator: " "), retro: retro)
            + (showsDuplicate ? 6 + Text.duplicateMarkWidth(retro: retro) : 0)
            + (showsPinMark ? 6 + (retro ? TaskRowCard.lineWidth(of: "[PIN]", retro: true) : 14) : 0)
        return line + 8 + markWidth > nameRoom(iconsBeside: !stacksIcons && iconsWidth > 0) - linkRoom
    }

    /// The name's pieces that can't break: its words, and a folded list's count ("2 of 5").
    private var titleWords: [String] {
        var words = task.title.split(whereSeparator: { $0.isWhitespace && $0 != "\u{00A0}" }).map(String.init)
        if isFolded, !task.subtasks.isEmpty {
            words.append("\(task.subtasks.filter(\.isCompleted).count)\u{00A0}of\u{00A0}\(task.subtasks.count)")
        }
        return words
    }

    /// How wide the widest of `words` is in a task name's font, plus a little for rounding.
    static func widestWord(of words: [String], retro: Bool) -> CGFloat {
        let widest = words.map { lineWidth(of: $0, retro: retro) }.max() ?? 0
        return widest.rounded(.up) + 2
    }

    /// How wide `text` is on one line in a task name's font.
    static func lineWidth(of text: String, retro: Bool) -> CGFloat {
        let size = expandedCardScaled(16)
        let font = retro ? UIFont.monospacedSystemFont(ofSize: size, weight: .regular) : UIFont.systemFont(ofSize: size)
        return (text as NSString).size(withAttributes: [.font: font]).width
    }

    /// The task's name; done tasks are struck through, like done sub-tasks. A folded list
    /// adds how many of its items are checked ("Groceries  2 of 5"), in the same text, so
    /// the count wraps with the name instead of taking width from it.
    private var titleText: Text {
        var text = Text(task.title)
            .foregroundStyle(task.isCompleted ? Theme.textSecondary(theme, rc: rc) : Theme.textPrimary(theme, rc: rc))
            .strikethrough(task.isCompleted && !Theme.isRetro(theme), color: Theme.textSecondary(theme, rc: rc))
        if isFolded, !task.subtasks.isEmpty {
            // Non-breaking spaces: "2 of 5" wraps as one piece.
            let count = Text("\(task.subtasks.filter(\.isCompleted).count)\u{00A0}of\u{00A0}\(task.subtasks.count)")
                .font(.expandedCard(.caption1, design: Theme.isRetro(theme) ? .monospaced : .default))
                .monospacedDigit()
                .foregroundStyle(Theme.textSecondary(theme, rc: rc))
            text = Text("\(text)  \(count)")
        }
        if showsDuplicate { text = Text("\(text)  \(Text.duplicateMark(theme))") }
        if showsPinMark {
            // A pinned task says so outside edit mode too; it only sat at the top, which
            // two testers took for nothing having happened (2026-11-14).
            let pin = Theme.isRetro(theme) ? Text(verbatim: "[PIN]") : Text(Image(systemName: "pin.fill"))
            text = Text("\(text)  \(pin.font(.expandedCard(.caption1, design: Theme.isRetro(theme) ? .monospaced : .default)).foregroundStyle(Theme.pinned(theme, rc: rc)))")
        }
        return text
    }

    /// Edit mode's own pin button shows it there.
    private var showsPinMark: Bool { task.isPinned && !showsEditIcons }

    /// Today is its day (only in the current week): its label says Today. Its day, or its
    /// date in this week (`dueDay`).
    private var isTaskDay: Bool {
        guard let weekStart, !isPastWeek else { return false }
        return task.dueDay(inWeekStarting: weekStart, firstWeekday: store.firstWeekday) == store.currentDay
    }

    /// Today is its day and it isn't done: the label is green and pulses.
    private var isDueToday: Bool { isTaskDay && !task.isCompleted }

    /// Today's moment of the task's alert (its time less the alert's minutes), on a day it
    /// alerts, the notification's rule (`store.alertMoment`, `ChecklistTask.alertsOn`): its
    /// day or date, or with neither every day until done. Nil without an alert, or not today.
    private var alertMoment: Date? {
        guard let weekStart, !isPastWeek else { return nil }
        return store.alertMoment(of: task, on: store.currentDay, inWeekStarting: weekStart)
    }

    /// The alert's moment has come and the task isn't done: its bell jingles.
    private var isAlertDue: Bool {
        guard let alertMoment, !task.isCompleted else { return false }
        return store.currentDate >= alertMoment
    }

    /// While the alert is due the bell gives a short shake every 2.5 seconds, swinging from its
    /// top, until the task is done (the user, 2026-12-02: "jingle … to draw the user's
    /// attention"). Not with Reduce Motion, UI tests or demo data, as the day's pulse.
    private func jingleBell(_ due: Bool) {
        jingleStart = due && !reduceMotion && Self.movesWithThisData ? jingleStart ?? Date() : nil
    }

    /// The day's pulse and the bell's jingle run, which they don't with throwaway data (UI tests
    /// wait for an animation that never ends), unless Debug `-allowPulse` asks.
    private static var movesWithThisData: Bool {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-allowPulse") { return true }
        #endif
        return !ChecklistStore.launchesWithThrowawayData
    }

    /// On its day the day label pulses, gently and slowly, until it's done or the day is
    /// over (the user asked, 2026-11-12). Reduce Motion: it doesn't; nor in UI tests and demo
    /// data, where an animation that never ends keeps XCUITest waiting for the app to settle.
    private func pulseDay(_ due: Bool) {
        pulseStart = due && !reduceMotion && Self.movesWithThisData ? pulseStart ?? Date() : nil
    }

    /// Its day's gone by and it isn't done (only in the current week).
    private var isLate: Bool {
        guard let weekStart, !isPastWeek else { return false }
        return task.isLate(inWeekStarting: weekStart, firstWeekday: store.firstWeekday, today: store.currentDay)
    }

    /// "Thu" after the name, for a task with a day; on its day "Today", green and pulsing
    /// until it's done (the user's choice, 2026-11-12); "Tue · late" in orange once that day
    /// has gone by unfinished. Caption-sized, never struck through.
    private var dayMark: Text? {
        guard let day = task.dayOfWeek else { return nil }
        let retro = Theme.isRetro(theme)
        let name = isTaskDay ? "Today" : Weekday.name(day)
        let shown = retro ? name.uppercased() : name
        let color = isLate ? Theme.late(theme) : isDueToday ? Theme.expirySetText(theme, rc: rc) : Theme.textSecondary(theme, rc: rc)
        let label = Text(verbatim: isLate ? (retro ? "[\(shown) LATE]" : "\(shown)\u{00A0}·\u{00A0}late") : (retro ? "[\(shown)]" : shown))
        // A calendar for a repeating task's day, a timer for this week's or until done (as
        // closed cards' marks); none with a date, whose calendar follows.
        let icon = task.expiresOn != nil ? nil : Text(Image(systemName: task.mode == .repeating ? "calendar" : "timer"))
        return (icon.map { Text("\($0)\u{00A0}\(label)") } ?? label)
            .font(.expandedCard(.caption1, weight: isDueToday ? .semibold : .regular, design: retro ? .monospaced : .default))
            .foregroundStyle(color)
            .customAttribute(DayPulseRenderer.Pulses(isOn: isDueToday))
    }

    /// Its date is in the week this page shows (not a whole week's date).
    private var dateIsThisWeek: Bool {
        guard let lastDay = task.expiresOn, !task.expiresWithWeek, let weekStart else { return false }
        return lastDay >= weekStart && lastDay <= weekStart.adding(days: 6)
    }

    /// Its date is in the week after the one this page shows: "Next Tue" (the user, 2026-12-11:
    /// "jump rope every other tuesday" said "Dec 15 · in 4 days"; as Smart Add reads "next
    /// Tuesday", the next week's).
    private var dateIsNextWeek: Bool {
        guard let lastDay = task.expiresOn, !task.expiresWithWeek, let weekStart else { return false }
        return lastDay >= weekStart.adding(days: 7) && lastDay <= weekStart.adding(days: 13)
    }

    /// Its day of the week is its date's (a date picked in the week gives it that day): the
    /// marks say it once.
    private var dateIsItsDay: Bool {
        guard dateIsThisWeek, let weekStart else { return false }
        return task.day(inWeekStarting: weekStart, firstWeekday: store.firstWeekday) == task.expiresOn
    }

    /// A whole week's date (its last day), from this page's week: "This week", "Next week",
    /// "Week of Dec 14".
    private func weekName(of last: DayKey) -> String? {
        guard let weekStart else { return nil }
        let start = last.adding(days: -6)
        if start == weekStart { return "This week" }
        if start == weekStart.adding(days: 7) { return "Next week" }
        return "Week of " + start.date(in: store.calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
    }

    /// Its date has gone by this week, unfinished (`ChecklistTask.hasRunOut`).
    private var hasRunOut: Bool {
        guard let weekStart, !isPastWeek else { return false }
        return task.hasRunOut(inWeekStarting: weekStart, today: store.currentDay)
    }

    /// A task with a date (its last day): a small calendar after its name, green until it's
    /// done (the user asked, 2026-11-14), "was Thu" in the late orange once a One-Time task's
    /// has gone by unfinished (it stays until the week ends, 2026-11-23; "ran out" until
    /// 2026-12-08), "Dec 15 · late" for a deadline or a bill gone by; a later week's says how far off it
    /// is. VoiceOver says how long.
    private var dateMark: Text? {
        guard let lastDay = task.expiresOn else { return nil }
        // The date itself too ("Nov 28"): an icon alone left new users unsure what the date
        // was, or that there was one (four of six testers, 2026-11-14). In its own week, the
        // day's name instead ("Fri", "Today"): a day and a date are one there, and the week
        // says which (the user, 2026-11-22: no date needed in the current week).
        // A whole week's date says its week, "Next week": "Dec 13" read as a Sunday date nobody
        // typed (two testers, 2026-11-23).
        // Next week's, its day and date, "Fri, Dec 25" (A2, the switcher study of 2026-12-12:
        // "Next Fri" read as this coming Friday to Linda, Rosa, Jordan and Marcus; "Next Tue"
        // from the user, 2026-12-11, until then).
        let weekday = Weekday.name(store.calendar.component(.weekday, from: lastDay.date(in: store.calendar)))
        let date = task.expiresWithWeek ? (weekName(of: lastDay) ?? "")
            : dateIsThisWeek ? (lastDay == store.currentDay ? "Today" : weekday)
            : dateIsNextWeek ? store.dayWords(lastDay)
            : lastDay.date(in: store.calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
        // A date that repeats no longer says how often after it (the user, 2026-12-11: "Jan 2 ·
        // in 3 weeks", not "· every 1st Sat" too; it was "Dec 1 · monthly" from 1.2 step 4): the
        // options' and calendar's hints say it, and VoiceOver's options label.
        // A later week's date says roughly how far off it is ("Dec 29 · in 2 weeks"), as the
        // checkbox's ring did (the user, 2026-11-23); in its own week and the week before, its
        // day says it.
        let away = !task.expiresWithWeek && !dateIsThisWeek && !dateIsNextWeek && !task.isCompleted
            ? task.timeLeft(from: store.currentDay) : nil
        // Each part keeps together, and a long mark can break before a "·" ("Dec 22 · in 3
        // weeks · every 2 weeks" pushed the options button off the card, at the default text
        // size too: Dana and Walt, the conflicts study, 2026-11-25).
        let together = { (part: String) in part.replacingOccurrences(of: " ", with: "\u{00A0}") }
        let repeated = away.map { "\(together(date)) ·\u{00A0}\(together($0))" } ?? together(date)
        // An unpaid bill carried on: "Dec 15 · late" (`isPastDue`).
        let isOverdue = task.isOverdue(today: store.currentDay) && !isPastWeek
        // A One-Time task's date gone by: "was Thu" (the user, 2026-12-08: not "ran out").
        let shown = hasRunOut ? "was\u{00A0}\(repeated)" : isOverdue ? "\(repeated) ·\u{00A0}late" : repeated
        let retro = Theme.isRetro(theme)
        return Text("\(Image(systemName: "calendar"))\u{00A0}\(retro ? shown.uppercased() : shown)")
            .font(.expandedCard(.caption1, weight: .semibold, design: retro ? .monospaced : .default))
            .foregroundStyle(hasRunOut || isOverdue ? Theme.late(theme)
                             : task.isCompleted ? Theme.textSecondary(theme, rc: rc) : Theme.expirySetText(theme, rc: rc))
            // Today, it pulses like a day's "Today".
            .customAttribute(DayPulseRenderer.Pulses(isOn: dateIsThisWeek && lastDay == store.currentDay && !task.isCompleted))
    }

    /// Past weeks are view only: nothing there can be fixed, so nothing is marked.
    private var showsDuplicate: Bool { isDuplicate && !isPastWeek }

    /// A date's next one, shown ahead in a later week (`ChecklistStore.withNextDates`).
    private var isForeseen: Bool { store.isForeseen(task.id) }

    /// A checkbox tapped where nothing can change: a past week's ("Past weeks are view only"),
    /// or a date's next one shown ahead. Its checkboxes looked live and said nothing (Walt, Dana
    /// and Nadia, the conflicts study, 2026-11-25).
    private func viewOnlyTapped() {
        if isForeseen, let date = task.expiresOn {
            let shown = store.dayWords(date)
            // With Skip for that date, saying which comes instead (the switcher study of
            // 2026-12-12, pick (a)); not in a past week.
            let next = task.nextRepeatDate(after: date).map { store.dayWords($0) }
            let skips = !(store.selectedWeek.map(store.isPastWeek) ?? true)
            store.stayedNote = ChecklistStore.StayedNote(
                title: "Not here yet",
                detail: "“\(task.title)” for \(shown) comes once the one before it has gone by. Until then it's shown here, to see what's coming."
                    + (skips ? next.map { " Skip it, and the next is \($0)." } ?? "" : ""),
                skip: skips ? (task.id, "Skip \(shown)") : nil)
        } else {
            store.stayedNote = ChecklistStore.StayedNote(
                title: "Past weeks are view only",
                detail: task.isCompleted ? "“\(task.title)” was checked off that week."
                    : "Check off “\(task.title)” in this week. To bring it here, tap its mode button.")
        }
    }

    /// Add Cancel Link (`ChecklistTask.offersCancelLink`), after any date offered, one offer at a
    /// time; not in past weeks, the card's edit mode or a rename.
    private var showsCancelLinkOffer: Bool {
        task.offersCancelLink && !isPastWeek && !isForeseen && !showsEditIcons && !isEditingTitle
    }

    /// Hide Until answered (from ContentView's pop-up, `HideUntilSlide`'s `onAsked`, or the
    /// date's calendar). One that moves the task to a later week (`hideUntilMoves`) slides its row
    /// away first, toward the trailing edge, fading, with a wind-up: a little back toward the
    /// leading edge, then off (`hideUntilSlide`; the user, 2026-12-10: "a quick 'moving'
    /// animation", then "too linear, give it a bounce-out"; no countdown, as the user chose it),
    /// and then the store moves it (`settleHideUntil`), the rows under it closing up. The row
    /// slides itself, while it's still there: a removal transition on the card's rows (the row
    /// marked in the update before the store took the task away) only faded in place in the
    /// simulator's video (2026-12-10). With Reduce Motion it only fades (`HideUntilSlide`).
    /// Show Always, or a choice that leaves it here, is saved at once and only the line goes.
    private func answerHideUntil(_ shows: RepeatShows) {
        guard hideUntilMoves(shows) else {
            hideUntilAnswer = shows
            return
        }
        // Smart Add's note under it goes with it, its place kept until the row's closes.
        hidesAddNote((task.id, true))
        withAnimation(reduceMotion ? .easeIn(duration: 0.3) : Self.hideUntilSlide) {
            isSlidingAway = true
        } completion: {
            // Saved in `onChange`, during SwiftUI's own update (CLAUDE.md: never the store
            // from a block run later inside an animation).
            hideUntilAnswer = shows
        }
    }

    /// Hide Until's slide: an ease-in that first goes back (a cubic curve with its first control
    /// point under zero, CSS's "easeInBack"): about a tenth of the row's width toward the leading
    /// edge, then off past the trailing one, the fade coming with the forward part.
    static let hideUntilSlide = Animation.timingCurve(0.36, 0, 0.66, -0.56, duration: 0.45)

    /// Whether `shows` sends the task to another week, as `ChecklistStore.setHideUntil` works it
    /// out (`hideUntilWeek`: the week its date now comes back in, this week at the earliest; not
    /// checked off, since a task done stays where it's done), and its card isn't Just this week
    /// (no card of its name in another week). Read before the store moves it, so the row slides
    /// only when it goes.
    private func hideUntilMoves(_ shows: RepeatShows) -> Bool {
        guard let week = store.selectedWeek,
              let card = week.categories.first(where: { $0.id == categoryID }), !card.isThisWeekOnly,
              var now = card.tasks.first(where: { $0.id == task.id }) else { return false }
        now.dateRepeatShows = shows
        return store.hideUntilWeek(of: now).map { $0 != week.startDay } ?? false
    }

    /// The answer saved (`store.setHideUntil`), the task going to its later week if it does, its
    /// row (already slid away) leaving and the rows under it closing up; the task arriving on
    /// another week's page is plain. VoiceOver hears where it went ("cut hair moved to the week
    /// of Dec 21"; its focus was on a pill now gone: the final review, 2026-12-10), the spoken
    /// form of the moved pop-up's words, with no pop-up. One that stays after all (the week
    /// there lost its card) slides back. With Reduce Motion the rows close up, and one that
    /// stays comes back, without animation (CLAUDE.md: Reduce Motion turns off the moves).
    private func settleHideUntil(_ shows: RepeatShows) {
        let id = task.id, title = task.title
        let moved = withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
            store.setHideUntil(categoryID: categoryID, taskID: id, shows)
        }
        if moved {
            if let week = store.weeks.first(where: { $0.categories.contains { $0.tasks.contains { $0.id == id } } }) {
                AccessibilityNotification.Announcement("\(title) moved to \(store.weekPhrase(week.startDay))").post()
            }
        } else if isSlidingAway {
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) { isSlidingAway = false }
            hidesAddNote((id, false))
        }
    }

    /// Hide Until in the date's calendar (`ExpiryPicker.HideUntil`), for a task that isn't
    /// One-Time: a pick there is answered once Set has saved the date (`pickHideUntil`), and
    /// `close` then closes the popover the calendar is in, so the row can slide away.
    private func hideUntilInCalendar(closing close: @escaping () -> Void) -> ExpiryPicker.HideUntil? {
        guard task.mode != .oneTime else { return nil }
        return ExpiryPicker.HideUntil(shows: task.dateRepeatShows) { pick, repeatChanged in
            if pickHideUntil(pick, repeatChanged: repeatChanged) { close() }
        }
    }

    /// A choice picked in the calendar's menu, read against the task as Set left it: answered
    /// where it changes the choice in effect, answers its line's question, or came with a new
    /// repeat in the same Set (`ChecklistTask.calendarPickAnswers`). Returns whether it was answered.
    private func pickHideUntil(_ shows: RepeatShows, repeatChanged: Bool) -> Bool {
        guard let now = store.selectedWeek?.categories.first(where: { $0.id == categoryID })?.tasks.first(where: { $0.id == task.id }),
              now.calendarPickAnswers(shows, repeatChanged: repeatChanged) else { return false }
        answerHideUntil(shows)
        return true
    }

    /// "🔗 [Add Cancel Link]  ✕", for a task about ending a subscription or trial of a service
    /// Tasquel has no page for ("Cancel gym membership"; 1.3, the user, 2026-12-06). Add Cancel
    /// Link opens the rename with its link's line, empty and taking the keyboard, to paste the
    /// page into; ✕ stops offering it (`store.skipCancelLink`).
    private var cancelLinkOfferLine: some View {
        let retro = Theme.isRetro(theme)
        return HStack(spacing: 8) {
            Image(systemName: "link")
                .foregroundStyle(Theme.link(theme))
                .hiddenFromVoiceOver()
            Button {
                startEditingTitle(focusingLink: true, addingLink: true)
            } label: {
                Text(retro ? "[ADD_CANCEL_LINK]" : "Add Cancel Link")
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.accent(theme, rc: rc))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background {
                        if !retro { Capsule().fill(Theme.accent(theme, rc: rc).opacity(0.15)) }
                    }
                    .fixedSize()
                    .contentShape(Rectangle())
                    .touchHeight()
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Add cancel link")
            .accessibilityHint("Paste the link to the page where you cancel it")
            Button {
                withAnimation(.snappy(duration: 0.2)) { store.skipCancelLink(categoryID: categoryID, taskID: task.id) }
            } label: {
                Image(systemName: "xmark")
                    .font(.expandedCard(.caption1, weight: .semibold))
                    .foregroundStyle(Theme.textTertiary(theme, rc: rc))
                    .touchTarget()
            }
            .buttonStyle(.plain)
            .accessibilityLabel("No cancel link")
            .accessibilityHint("Stops offering a cancel link")
            Spacer(minLength: 0)
        }
        .font(.expandedCard(.caption1, design: retro ? .monospaced : .default))
    }


    /// "Monday, December 15".
    private static func spokenDay(_ day: DayKey, calendar: Calendar) -> String {
        day.date(in: calendar).formatted(.dateTime.weekday(.wide).month(.wide).day().locale(.gregorian))
    }

    /// What VoiceOver hears after the name: a folded list's count, and "duplicate".
    private var titleValue: String {
        // A One-Time task's day gone by "was" it, as its mark says; "late" was a deadline's word
        // (the switcher study 2026-12-07).
        let day = task.dayOfWeek.map {
            isTaskDay ? "today" : hasRunOut ? "was " + Weekday.name($0, short: false)
                : Weekday.name($0, short: false) + (isLate ? ", late" : "")
        } ?? ""
        // The date and time beside the name, read with it now that they're no button (2026-12-13):
        // a days task's days and time; else its time (and alert), and a goal's date, which has no
        // checkbox to say it (a checkbox's date is its checkbox's value). The time wasn't read at
        // all (JB, 2026-12-14).
        let when: String
        if let said = daysTaskSaid {
            when = task.dayOfWeek == nil ? said : ""
        } else {
            let date = task.taskType == .goal ? task.expiresOn.map { Self.spokenDay($0, calendar: store.calendar) } : nil
            let time = task.usedTime.map { TaskTime.text($0) + (task.hasOwnAlert && task.remindersOff != true ? ", alert" : "") }
            when = [date, time].compactMap { $0 }.joined(separator: ", ")
        }
        return [day, when, isTimePast ? "time passed" : "", task.repeatWords.map { "date repeats \($0)" } ?? "", foldedCountDescription,
                showsDuplicate ? "duplicate" : "", showsPinMark ? "pinned" : ""]
            .filter { !$0.isEmpty }.joined(separator: ", ")
    }

    /// A folded list's count in words ("2 of 5 items checked"); empty otherwise.
    private var foldedCountDescription: String {
        guard isFolded, !task.subtasks.isEmpty else { return "" }
        let total = task.subtasks.count
        return "\(task.subtasks.filter(\.isCompleted).count) of \(total) \(total == 1 ? "item" : "items") checked"
    }

    /// A list's chevron, just before its type and mode: pointing down while the items show,
    /// forward while they're folded away (`chevron.forward` turns with the reading direction).
    private var foldButton: some View {
        Button(action: toggleFold) {
            rowIcon(task.isListFolded ? "chevron.forward" : "chevron.down", color: Theme.textSecondary(theme, rc: rc))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(task.isListFolded ? "Expand list" : "Collapse list")
        .accessibilityValue(task.title)
        .accessibilityIdentifier("Fold \(task.title)")
    }

    /// Folding takes the Add Item field with the items: what was typed is added first (as
    /// when the card's edit mode starts), and an item being renamed saves as its row goes.
    private func toggleFold() {
        let folding = !task.isListFolded
        if folding {
            addSubtask(keepTyping: false)
            isAddingSubtask = false
        }
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) {
            store.setListFolded(categoryID: categoryID, taskID: task.id, folded: folding)
        }
    }

    /// The task's link button (`LinkOpenButton`: a tap opens it, a hold has its menu), right
    /// after the name, on its first line (the user, 2026-11-20: among the row's icons, and an
    /// item's at the card's edge under them, it didn't read as the name's). Past weeks too: a
    /// link still opens there (view only isn't closed). Not in the card's edit mode, where the
    /// name gives its room to the edit icons, as the marks do.
    @ViewBuilder
    private var linkButton: some View {
        if let link = task.link {
            LinkOpenButton(link: link, name: task.title, canEdit: !isPastWeek,
                           onEdit: { startEditingTitle(focusingLink: true) }, onRemove: { setLink(nil) }) {
                LinkBadge(link: link, theme: theme, diameter: Self.linkDiameter)
                    .contentShape(Rectangle())
                    .touchTarget()
            }
        }
    }

    /// The link's ring beside the name (`LinkBadge`), at the default text size.
    static let linkDiameter: CGFloat = 24

    /// What the link's ring and its gap take from the name's line (`stacksIcons`, `stacksMark`).
    private var linkRoom: CGFloat {
        task.link != nil && !showsEditIcons ? 8 + expandedCardControl(Self.linkDiameter) : 0
    }

    private func setLink(_ link: URL?) {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
            store.setTaskLink(categoryID: categoryID, taskID: task.id, link: link)
        }
    }

    /// The task's link under its rename field (`LinkLineField`).
    private var linkLine: some View {
        LinkLineField(address: $editedLink, isFocused: $isLinkFocused, nameFocused: $isTitleFocused, theme: theme, rc: rc,
                      placeholder: task.offersCancelLink ? "Paste the Cancel Page's Link" : "Link",
                      onSubmit: { commitTitle() }, onFocusChange: renameFocusChanged)
    }

    private var addSubtaskButton: some View {
        Button(action: startAddingSubtask) {
            rowIcon("plus", color: Theme.textSecondary(theme, rc: rc))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add sub-task to \(task.title)")
    }

    private func startAddingSubtask() {
        openSubtaskField()
    }

    /// The sub-task (or item) field opens from the left, then takes the keyboard. (As with
    /// Add task's: bringing the keyboard up during the opening froze it.)
    private func openSubtaskField() {
        TextInputHit.keepTyping()  // a field typed in hands over, the keyboard staying up
        guard !reduceMotion else {
            isAddingSubtask = true
            DispatchQueue.main.async { isSubtaskFieldFocused = true }
            return
        }
        withAnimation(.easeOut(duration: 0.2)) {
            isAddingSubtask = true
        } completion: {
            // Not if the card closed meanwhile: a hidden field never takes the keyboard.
            if isCardOpen { isSubtaskFieldFocused = true }
        }
    }

    /// A list's add-item +: larger until it's tapped, like Add task's (and then it puts the
    /// keyboard back on the field). Beside a sub-task's field, just a small +.
    @ViewBuilder
    private var subtaskPlus: some View {
        let icon = Image(systemName: Theme.isRetro(theme) ? "greaterthan" : "plus.circle")
            .font(.expandedCard(.caption1))
        if task.taskType == .list {
            PlusOpener(icon: icon, isOpen: isAddingSubtask, scale: 1.45, theme: theme, rc: rc,
                       label: "Add item to \(task.title)", hint: "Opens a field to type a new item",
                       action: openSubtaskField)
        } else {
            icon
                .foregroundStyle(Theme.textTertiary(theme, rc: rc))
                .hiddenFromVoiceOver()
        }
    }

    /// In edit mode: touch and drag to move the task within its card. It lifts at the
    /// touch and follows the finger (the card moves it; see `TaskReorder`). Not the system's
    /// drag and drop: its task lifted only after a hold, showed only a small copy under the
    /// finger, and a sideways wobble meanwhile swiped the week.
    private var reorderHandle: some View {
        rowIcon("line.3.horizontal", color: Theme.textTertiary(theme, rc: rc))
            .gesture(
                // On the screen: the handle's own space moves with the lifted row, and the
                // task list's with the grid as it scrolls (the card adds that in).
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .updating($isHoldingHandle) { _, holding, _ in holding = true }
                    .onChanged { onHandleDrag?($0.translation.height, $0.location.y) }
                    // Where the finger let go, which the last change may not have reached.
                    .onEnded {
                        onHandleDrag?($0.translation.height, $0.location.y)
                        onHandleRelease?()
                    }
            )
            // Cancelled (the system took the touch): the task still lands where it is.
            .onChange(of: isHoldingHandle) { _, holding in
                if !holding { onHandleRelease?() }
            }
            .hiddenFromVoiceOver()  // VoiceOver uses Move Up / Move Down on the task
    }

    /// In the card's edit mode: the task's date (its expiration). A calendar (a clock until
    /// 2026-11-23, the user: "a generic calendar icon"), gray without one, green with a check
    /// with one, as the options' Day row has it; it opens a small calendar to pick a date or a
    /// week, or to remove it.
    private var expiryButton: some View {
        let hasExpiry = task.expiresOn != nil
        return Button { Self.afterEndingTyping { showExpiry = true } } label: {
            rowIcon(hasExpiry ? "calendar.badge.checkmark" : "calendar",
                    color: hasExpiry ? Theme.expirySet(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(hasExpiry ? "Change expiration of \(task.title)" : "Set expiration for \(task.title)")
        .accessibilityValue(expiryDescription)
        .accessibilityIdentifier("Expiration \(task.title)")
        .popover(isPresented: $showExpiry) {
            ExpiryPicker(
                taskTitle: task.title, current: task.expiresOn, currentIsWeek: task.expiresWithWeek,
                currentRepeat: task.dateRepeat, currentRepeatWeek: task.dateRepeatWeek,
                currentRepeatDay: task.dateRepeatDay,
                hideUntil: hideUntilInCalendar(closing: {}),
                offersRepeat: store.selectedWeek?.categories.first { $0.id == categoryID }?.isThisWeekOnly != true,
                lateSince: task.isOverdue(today: store.currentDay) ? task.expiresOn : nil,
                isDeadline: task.staysUntilDone,
                earliest: store.earliestDate(for: task), today: store.currentDay,
                firstWeekday: store.weekStartsOnSunday ? 1 : 2, theme: theme, rc: rc,
                onSet: { day, week, repeats, repeatWeek in
                    showExpiry = false
                    // The first expiration asks whether Tasquel may remind (never at launch).
                    if store.remindsBeforeExpiry { TaskNotifications.shared.requestPermissionIfNeeded() }
                    withAnimation(.snappy(duration: 0.2)) {
                        store.setTaskDate(categoryID: categoryID, taskID: task.id, lastDay: day, wholeWeek: week, repeats: repeats,
                                          repeatWeek: repeatWeek)
                    }
                },
                onRemove: {
                    showExpiry = false
                    withAnimation(.snappy(duration: 0.2)) {
                        store.setTaskDate(categoryID: categoryID, taskID: task.id, lastDay: nil)
                    }
                },
                onCancel: { showExpiry = false },
                noteFor: { day in
                    TaskOptionsPicker.thisWeekOnlyNote(
                        for: day, weekStart: store.selectedWeek?.startDay,
                        isThisWeekOnly: store.selectedWeek?.categories.first { $0.id == categoryID }?.isThisWeekOnly == true)
                        ?? TaskOptionsPicker.datesWeekNote(for: day, weekStart: store.selectedWeek?.startDay, mode: task.mode)
                },
                asksRepeatAfter: repeatAskAfter,
                onRepeatUntil: { day, week in
                    showExpiry = false
                    repeatWeeklyUntil(day, wholeWeek: week)
                },
                // Reminder, as from the date's mark (the user, 2026-12-09).
                reminder: ExpiryPicker.Reminder(time: task.usedTime, alertMinutesBefore: task.alertMinutesBefore,
                                                alertAt: task.alertAt, hasDay: task.dayOfWeek != nil,
                                                onSet: setTime, datesRemind: store.remindsBeforeExpiry,
                                                isOff: task.remindersOff == true,
                                                onOff: { store.setRemindersOff(categoryID: categoryID, taskID: task.id, off: $0) }),
                isRepeating: task.mode == .repeating
            )
        }
    }

    /// The task's time and alert, from the options' Time page or the calendar's Reminder. The
    /// first alert asks whether Tasquel may notify (never at launch).
    private func setTime(_ time: Int?, _ alert: Int?, _ custom: AlertMoment?) {
        store.setTaskTime(categoryID: categoryID, taskID: task.id, time: time, alertMinutesBefore: alert, alertAt: custom)
        if time != nil, alert != nil || custom != nil, store.alertsAtTaskTimes { TaskNotifications.shared.requestPermissionIfNeeded() }
    }

    /// A one-time goal's week's last day: a date after it asks Repeat Every Week until then, or
    /// One-Time in that week (`ExpiryPicker.asksRepeatAfter`; the user, 2026-11-23). Nil for
    /// other tasks (a one-time checkbox dated later is when to do it), past weeks and This
    /// week only cards.
    private var repeatAskAfter: DayKey? {
        guard task.taskType == .goal, task.mode == .oneTime, !isPastWeek,
              store.selectedWeek?.categories.first(where: { $0.id == categoryID })?.isThisWeekOnly != true,
              let start = store.selectedWeek?.startDay else { return nil }
        return start.adding(days: 6)
    }

    /// Repeat Every Week until `day`: Repeating, then the date, so it stays in this week and
    /// comes back each week (from zero) until then.
    private func repeatWeeklyUntil(_ day: DayKey, wholeWeek: Bool) {
        if store.remindsBeforeExpiry { TaskNotifications.shared.requestPermissionIfNeeded() }
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
            store.updateTaskMode(categoryID: categoryID, taskID: task.id, mode: .repeating)
            store.setTaskDate(categoryID: categoryID, taskID: task.id, lastDay: day, wholeWeek: wholeWeek)
        }
        AccessibilityNotification.Announcement("\(task.title) repeats every week until \(day.date(in: Calendar.weekDates()).formatted(.dateTime.month(.wide).day().locale(.gregorian)))").post()
    }

    /// A late bill's date to VoiceOver: "late, due Friday, January 1" (it said "ran out on…";
    /// Sam, the release study, 2026-11-26).
    static func lateDescription(due: DayKey) -> String {
        "late, due " + due.date(in: Calendar.weekDates()).formatted(.dateTime.weekday(.wide).month(.wide).day().locale(.gregorian))
    }

    /// "due today", "due tomorrow", "due in 3 days, on Thursday, December 25", "was Thursday,
    /// December 3" once it's gone by; empty without an expiration. ("expires" until A3, the
    /// switcher study of 2026-12-12.)
    private var expiryDescription: String {
        guard let end = task.expiresOn else { return "" }
        if task.isOverdue(today: store.currentDay) { return Self.lateDescription(due: end) }
        if task.expiresWithWeek, let week = weekName(of: end) { return "until \(week.prefix(1).lowercased() + week.dropFirst()) ends" }
        let days = store.currentDay.days(to: end)
        let date = end.date(in: Calendar.weekDates()).formatted(.dateTime.weekday(.wide).month(.wide).day().locale(.gregorian))
        switch days {
        // (A past week's date gone by said "expires today", the dates study, 2026-11-23.)
        case ..<0: return "was \(date)"
        case 0: return "due today"
        case 1: return "due tomorrow"
        default: return "due in \(days) days, on \(date)"
        }
    }

    /// In the card's edit mode: pins the task to the top of the card, or unpins it. With two
    /// pinned, the other tasks' pins are dimmed.
    private var pinButton: some View {
        let canPin = task.isPinned
            || (store.selectedWeek?.categories.first { $0.id == categoryID }?.pinnedTaskCount ?? 0) < Category.maxPinnedTasks
        return Button {
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) {
                store.setTaskPinned(categoryID: categoryID, taskID: task.id, pinned: !task.isPinned)
            }
        } label: {
            rowIcon(task.isPinned ? "pin.fill" : "pin",
                    color: task.isPinned ? Theme.pinned(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
                .opacity(canPin ? 1 : 0.35)
        }
        .buttonStyle(.plain)
        .disabled(!canPin)
        .accessibilityLabel(task.isPinned ? "Unpin \(task.title)" : "Pin \(task.title) to the top")
        .accessibilityHint(canPin ? "" : "Two tasks are pinned. Unpin one to pin this one.")
        .accessibilityIdentifier("Pin \(task.title)")
    }

    private var deleteButton: some View {
        Button(action: deleteTask) {
            rowIcon("trash", color: Theme.destructive(theme))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Delete \(task.title)")
    }

    private func rowIcon(_ systemName: String, color: Color) -> some View {
        Image(systemName: systemName)
            .font(.expandedCardControl(size: rowIconSize))
            .foregroundStyle(color)
            .frame(width: expandedCardControl(36), height: expandedCardControl(36))
            .contentShape(Rectangle())
            .touchTarget()
    }

    @ViewBuilder
    private var goalIndicator: some View {
        if Theme.isRetro(theme) {
            if task.goalIsComplete {
                Text("[OK]")
                    .font(.expandedCard(.caption1, weight: .bold, design: .monospaced))
                    .foregroundStyle(Theme.dotComplete(theme, rc: rc))
            } else if let target = task.goalTarget, target > 0 {
                Text("[\(task.goalFraction)]")
                    .font(.expandedCard(.caption1, weight: .bold, design: .monospaced))
                    .foregroundStyle(Theme.accent(theme, rc: rc))
            } else {
                Text("[??]")
                    .font(.expandedCard(.caption1, weight: .bold, design: .monospaced))
                    .foregroundStyle(Theme.completionPartial(theme))
            }
        } else {
            if task.goalIsComplete {
                Circle()
                    .fill(Theme.dotComplete(theme, rc: rc))
                    .overlay(
                        Image(systemName: "checkmark")
                            .font(.expandedCard(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    )
                    .frame(width: expandedCardControl(18), height: expandedCardControl(18))
            } else if let target = task.goalTarget, target > 0 {
                // A Week limit's ring is how much of its most is used, orange once over.
                let share = task.isLimitGoal && !task.isDayGoal ? min((task.goalProgress ?? 0) / target, 1) : task.doneShare
                ZStack {
                    Circle().stroke(Theme.textTertiary(theme, rc: rc), lineWidth: 2.5)
                    Circle()
                        .trim(from: 0, to: share)
                        .stroke(goalTint, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                .frame(width: expandedCardControl(18), height: expandedCardControl(18))
            } else {
                Image(systemName: "target")
                    .font(.expandedCard(size: 12)).foregroundStyle(Theme.completionPartial(theme))
            }
        }
    }

    /// The goal's button, the bar and the amount on one line, and the − and + steps centered under
    /// the bar. At accessibility text sizes the amount goes under the bar, whole.
    private var goalProgressSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let target = task.goalTarget, target > 0 {
                let placement = goalAmountPlacement
                let stacksAmount = placement == .under
                HStack(alignment: .goalBar, spacing: 10) {
                    if !isPastWeek {
                        editGoalButton(target: target)
                            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { goalRowWidths.sliders = $0 }
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        if task.isDayGoal {
                            goalDots(target: target)
                                .alignmentGuide(.goalBar) { $0[VerticalAlignment.center] }
                            if let today = goalTodayLine(target: target) {
                                Text(today)
                                    .font(.expandedCard(.caption1, design: Theme.isRetro(theme) ? .monospaced : .default))
                                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            if showsWeekNotStarted {
                                // Centered under the dots, as the steps under it (the user, 2026-11-28).
                                Text("This week hasn't started yet")
                                    .font(.expandedCard(.caption1, design: Theme.isRetro(theme) ? .monospaced : .default))
                                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                                    .multilineTextAlignment(.center)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .frame(maxWidth: .infinity)
                                    .transition(.opacity)
                            }
                        } else {
                            ProgressView(value: min((task.goalProgress ?? 0) / target, 1.0))
                                .progressViewStyle(GoalBarStyle(
                                    tint: goalTint,
                                    track: Theme.textTertiary(theme, rc: rc).opacity(0.3),
                                    isRetro: Theme.isRetro(theme)
                                ))
                                .alignmentGuide(.goalBar) { $0[VerticalAlignment.center] }
                        }
                        // At accessibility sizes its unit goes under it, and the number shrinks to
                        // fit: "0m / 4h max" and "0/300 pages" ran off the card there, and a goal
                        // with a unit took its editor (and Save Goal) off the screen with it.
                        if stacksAmount { goalAmount(stacked: dynamicTypeSize.isAccessibilitySize) }
                        // A days task has its dots only: a tap ticks a day.
                        if !isPastWeek && !isEditingGoal && !task.isDaysTask {
                            GoalStepsPart(row: self)
                                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width in
                                    if !isTypingAmount { goalRowWidths.steps = width }
                                }
                                .frame(maxWidth: .infinity)
                        }
                    }
                    if !stacksAmount { goalAmount(stacked: placement == .stacked) }
                }
                .padding(.leading, 24 * expandedCardScale)

                if isEditingGoal && !isPastWeek {
                    GoalEditorPart(row: self)
                }
            } else if !isPastWeek {
                SetGoalPart(row: self)
            }
            // The room it's given, for `goalAmountPlacement`: an empty line takes the width the
            // stack is offered, whatever its other rows ask. Measured on the stack, the room was
            // the rows' own width once they overflowed, so the amount stayed beside the dots and
            // the row kept overflowing ("0/5 day", "Delete Ta" at XXXL: Walt, the conflicts
            // study, 2026-11-25).
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: 0)
                .padding(.top, -8)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { goalRowWidths.room = $0 - 24 * expandedCardScale }
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 2)
    }

    /// Where the amount ("150/3,000 dollars", "1/7 days") goes: beside the bar, its unit under
    /// its number, or under the bar, whichever first fits beside the steps (or the dots) at
    /// their own widths. "dollars" ran off the card once the small + widened the steps, and
    /// at XXXL text "1/7 days" off the screen (Rosa and Walt, the goals study, 2026-11-23): the
    /// amount only went under at accessibility sizes.
    private var goalAmountPlacement: AmountPlacement {
        if dynamicTypeSize.isAccessibilitySize { return .under }
        let widths = goalRowWidths
        guard widths.room > 0, widths.beside > 0 else { return .beside }
        let sliders = isPastWeek ? 0 : widths.sliders + 10
        // The dots at their own size, and a little between them.
        let bar = task.isDayGoal ? 7 * (expandedCardControl(20) + 2) : 48
        let column = max(bar, isPastWeek || isEditingGoal ? 0 : widths.steps)
        let left = widths.room - sliders - column - 10
        if left >= widths.beside { return .beside }
        if left >= widths.stacked { return .stacked }
        return .under
    }

    /// A Day goal's week, as dots in the week's order (the user, 2026-11-23): filled where the
    /// day's amount was reached, a partial ring for some, today outlined. A tap on a day gone
    /// by in the current week picks it: the line under the dots says that day's amount, and
    /// +, − and a typed amount count for it (Ken's 11,300 steps on Wednesday, the goals study,
    /// 2026-11-24); a tap on it again, or on today, goes back to today. (Until 2026-11-24 a tap
    /// showed a dialog with Mark Done, Type an Amount and Clear; the user: "a little
    /// obnoxious", the steps already do those.) Days before the goal was set up that week, or
    /// off its plan, are faint; later days and other weeks only show.
    /// The weekday a Day goal's + and − count for: the day picked from its dots, or today, in
    /// the current week; nil in any other week.
    private var goalCountedWeekday: Int? {
        let start = weekStart ?? store.selectedWeek?.startDay ?? store.currentDay
        let today = store.currentDay
        guard start <= today, today < start.adding(days: 7) else { return nil }
        return pickedDay ?? store.calendar.component(.weekday, from: today.date(in: store.calendar))
    }

    /// A Day goal in a week that hasn't started counts nothing yet (`ChecklistStore.logGoal`):
    /// a tap on +, a dot or the typed amount's + says so under its dots for a few seconds. The
    /// user tapped + in next week, where the screen had gone with a new task, and nothing
    /// happened (on the phone, 2026-11-28). Returns whether it did.
    private func showsWeekNotStartedIfDayGoal() -> Bool {
        let start = weekStart ?? store.selectedWeek?.startDay ?? store.currentDay
        guard task.isDayGoal, start > store.currentDay else { return false }
        let shownAt = Date()
        weekNotStartedShownAt = shownAt
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) { showsWeekNotStarted = true }
        AccessibilityNotification.Announcement("This week hasn't started yet").post()
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            guard weekNotStartedShownAt == shownAt else { return }
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.3)) { showsWeekNotStarted = false }
        }
        return true
    }

    private func goalDots(target: Double) -> some View {
        let calendar = store.calendar
        let start = weekStart ?? store.selectedWeek?.startDay ?? store.currentDay
        let today = store.currentDay
        let isCurrent = start <= today && today < start.adding(days: 7)
        return HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { offset in
                let day = start.adding(days: offset)
                let weekday = calendar.component(.weekday, from: day.date(in: calendar))
                // A faint day before it was set up takes no tap (`takesAmount`).
                let canTap = isCurrent && !isPastWeek && day <= today && task.takesAmount(onWeekday: weekday)
                let isToday = isCurrent && day == today
                // Before it was set up that week, or not one of its planned days, and nothing on it.
                let isBefore = (!task.goalCounts(weekday: weekday) || !task.goalPlans(weekday: weekday)) && task.goalProgress(onWeekday: weekday) == 0
                goalDot(weekday: weekday, target: target, isToday: isToday, isLater: isCurrent && day > today,
                        isPicked: pickedDay == weekday)
                    .opacity(isBefore && pickedDay != weekday ? 0.4 : 1)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    // 44pt to tap, reaching down over the day's line under the dots (the 1.2
                    // review's 12; not up, where the name is, nor in other weeks, where the steps
                    // are right under them).
                    .background(alignment: .top) {
                        if canTap { Color.clear.frame(height: 44).contentShape(Rectangle()) }
                    }
                    .onTapGesture {
                        guard canTap else { _ = showsWeekNotStartedIfDayGoal(); return }
                        // A days task's day is ticked, or unticked, by its dot alone.
                        if task.isDaysTask {
                            withAnimation(reduceMotion ? nil : .snappy(duration: 0.15)) {
                                store.toggleGoalDay(categoryID: categoryID, taskID: task.id, weekday: weekday)
                            }
                            return
                        }
                        withAnimation(.snappy(duration: 0.15)) { pickedDay = isToday || pickedDay == weekday ? nil : weekday }
                    }
                    .accessibilityElement()
                    .accessibilityLabel(Weekday.name(weekday, short: false))
                    .accessibilityValue(Self.goalDotValue(task, weekday: weekday, isToday: isToday, isLater: day > today))
                    .accessibilityAddTraits(canTap ? .isButton : [])
                    .accessibilityAddTraits(!task.isDaysTask && (pickedDay == weekday || (pickedDay == nil && isToday)) ? .isSelected : [])
                    .accessibilityHint(!canTap ? "" : task.isDaysTask ? "Checks the day off, or back on"
                                       : isToday ? "" : "Picks the day: plus and minus count for it")
            }
        }
        .frame(minHeight: expandedCardControl(22))
        // A days task's day ticked: a light tap, as a checkbox's (the week done: `goalIsComplete`'s success).
        .sensoryFeedback(trigger: task.goalDaysMet) { old, new in task.isDaysTask && new > old ? .impact(weight: .light) : nil }
    }

    /// A Day goal's day in words under its dots in the current week, today's or the one picked
    /// (`pickedDay`): "Today: 5 of 8 glasses", "Today: 35m, done", "Monday: nothing yet"
    /// (Walt: "my chart shows me five tally marks and '20 + 15'. This shows me little blue
    /// rings"; Dev: is today done?).
    private func goalTodayLine(target: Double) -> String? {
        let calendar = store.calendar
        let start = weekStart ?? store.selectedWeek?.startDay ?? store.currentDay
        let today = store.currentDay
        guard task.isDayGoal, !task.isDaysTask, start <= today, today < start.adding(days: 7) else { return nil }
        let weekday = pickedDay ?? calendar.component(.weekday, from: today.date(in: calendar))
        let name = pickedDay.map { Weekday.name($0, short: false) } ?? "Today"
        let kind = task.goalKind
        let unit = task.goalUnitLabel.map { " \($0)" } ?? ""
        let logged = task.goalProgress(onWeekday: weekday)
        if task.isLimitGoal {
            // "2,150 of 2,300 cal max · 150 left", "2,600 cal · 300 over" (Jamal: "remaining").
            if logged > target + 1e-9 { return "\(name): \(kind.format(logged))\(unit) · \(kind.format(logged - target)) over" }
            return "\(name): \(kind.format(logged)) of \(kind.format(target))\(unit) max · \(kind.format(target - logged)) left"
        }
        // Not one of its planned days: said, not asked for (Sofia's podcast on a Tuesday).
        if logged == 0, !task.goalPlans(weekday: weekday), let planned = task.goalWeekdays {
            return "\(name) isn't one of its days (\(Self.dayList(planned, firstWeekday: store.firstWeekday)))"
        }
        if pickedDay != nil, logged == 0 { return "\(name): nothing yet" }
        if task.goalIsMet(onWeekday: weekday) { return "\(name): \(kind.format(logged))\(unit), done" }
        return "\(name): \(kind.format(logged)) of \(kind.format(target))\(unit)"
    }

    /// "Mon, Wed, Fri", "Mon–Fri", "Sat, Sun", in the week's order.
    static func dayList(_ weekdays: [Int], firstWeekday: Int) -> String {
        Weekday.list(weekdays, firstWeekday: firstWeekday)
    }

    /// The goal's color: done green once met, the accent on the way; a limit's orange once over.
    private var goalTint: Color {
        if task.isLimitGoal { return task.goalIsOver ? Theme.late(theme) : Theme.accent(theme, rc: rc) }
        return task.goalIsComplete ? Theme.dotComplete(theme, rc: rc) : Theme.accent(theme, rc: rc)
    }

    private func goalDot(weekday: Int, target: Double, isToday: Bool, isLater: Bool, isPicked: Bool = false) -> some View {
        // A limit's day gone over is orange.
        let accent = task.goalIsOver(onWeekday: weekday) ? Theme.late(theme)
            : task.goalIsComplete ? Theme.dotComplete(theme, rc: rc) : Theme.accent(theme, rc: rc)
        let share = min(task.goalProgress(onWeekday: weekday) / target, 1)
        // A limit's day still going (today) is a ring of how much of its most is used; only a
        // day over and kept under fills (the user, 2026-11-24: 500 of 2,300 calories filled it).
        let isMet = task.goalIsMet(onWeekday: weekday) && !(task.isLimitGoal && (isToday || isLater))
        let size = expandedCardControl(20)
        let retro = Theme.isRetro(theme)
        let shape = retro ? AnyShape(Rectangle()) : AnyShape(Circle())
        let letter = String(Weekday.name(weekday, short: true).prefix(1))
        // The day + and − count for: today, or the one picked (`pickedDay`).
        let isCounted = isPicked || (isToday && pickedDay == nil)
        // A days task's own days are outlined in the accent (the user, 2026-12-10: "those days'
        // borders should be highlighted, with a tap filling them in").
        let isItsDay = task.isDaysTask && task.goalWeekdays?.isEmpty == false && task.goalPlans(weekday: weekday)
        return ZStack {
            shape.stroke(isPicked || isItsDay ? Theme.accent(theme, rc: rc) : isToday ? Theme.textPrimary(theme, rc: rc) : Theme.textTertiary(theme, rc: rc).opacity(0.6),
                         lineWidth: isCounted || isItsDay ? 2 : 1)
            if isMet || task.goalIsOver(onWeekday: weekday) {
                shape.fill(accent)
            } else if share > 0, !retro {
                Circle().trim(from: 0, to: share)
                    .stroke(accent, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            } else if share > 0 {
                Rectangle().fill(accent.opacity(0.35))
            }
            Text(letter)
                .font(.expandedCardControl(size: 10).weight(isCounted ? .bold : .semibold))
                // On the accent, its own words' color (`onAccent`: white on Seasonal's pale accents
                // at night was 1.8:1, the 1.2 review's 11).
                .foregroundStyle(isMet || task.goalIsOver(onWeekday: weekday)
                                 ? (retro ? Color.black : !task.goalIsOver(onWeekday: weekday) && !task.goalIsComplete ? Theme.onAccent(theme) : Color.white)
                                 : Theme.textSecondary(theme, rc: rc))
        }
        .frame(width: size, height: size)
        .opacity(isLater ? 0.55 : 1)
    }

    /// A dot's value to VoiceOver: "done", "5 of 7", "not done", with "today". A limit's says
    /// what its dot and the Today line show: today "750 of 2,300 max, 1,550 left", a day over
    /// "over by 1,450", a day gone by kept under "kept under, 1,800 of 2,300 max" or "nothing
    /// logged", a later day "not yet". It said "today, done" under the most and never "over"
    /// (the 2026-11-26 review: `goalIsMet` is a limit kept, the day not over yet).
    static func goalDotValue(_ task: ChecklistTask, weekday: Int, isToday: Bool, isLater: Bool) -> String {
        let kind = task.goalKind
        let target = task.goalTarget ?? 0
        let logged = task.goalProgress(onWeekday: weekday)
        let state: String
        if task.isLimitGoal {
            let ofMost = "\(kind.format(logged)) of \(kind.format(target)) max"
            state = task.goalIsOver(onWeekday: weekday) ? "\(kind.format(logged)), over by \(kind.format(logged - target))"
                : isToday ? "\(ofMost), \(kind.format(target - logged)) left"
                : isLater ? "not yet"
                : logged > 0 ? "kept under, \(ofMost)" : "nothing logged"
        } else {
            state = task.goalIsMet(onWeekday: weekday) ? "done"
                : logged > 0 ? "\(kind.format(logged)) of \(kind.format(target))" : "not done"
        }
        return isToday ? "today, \(state)" : state
    }

    /// "2/3 bags", "45m / 2h". The number is never broken: where it and its unit don't fit
    /// beside the bar and its steps, the unit goes under it ("3,500/20,0" over "00" was a
    /// tester's novel, 2026-11-22).
    /// A tap on it types an exact amount to add, as the small + beside the steps does
    /// (`amountEntry`; the count stays text to VoiceOver, which has that button).
    private func goalAmount(stacked: Bool) -> some View {
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 2)) : AnyLayout(HStackLayout(spacing: 10))
        return layout {
            goalAmountNumber
            goalAmountUnit
        }
        // Its own widths, beside and stacked, for `goalAmountPlacement`.
        .background(alignment: .topTrailing) {
            ZStack {
                HStack(spacing: 10) { goalAmountNumber; goalAmountUnit }
                    .fixedSize()
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { goalRowWidths.beside = $0 }
                VStack(alignment: .trailing, spacing: 2) { goalAmountNumber; goalAmountUnit }
                    .fixedSize()
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { goalRowWidths.stacked = $0 }
            }
            .hidden()
            .hiddenFromVoiceOver()
        }
        // A finger's height to tap, without changing the layout.
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .padding(.vertical, -10)
        .onTapGesture { openAmount() }
    }

    /// An exact amount to add to the goal, typed (the goals study, 2026-11-22: all six testers
    /// tried to log an exact amount, and each found the same workaround, changing the Step,
    /// tapping, changing it back). The small + beside the steps (the user's design,
    /// 2026-11-23), or a tap on the count, turns the steps into this, in their place: ✕ where
    /// − was, the field and its unit where +N was, ✓ where the small + was. ✓ adds it (as the
    /// keyboard's Done does), ✕ closes it. At accessibility text sizes the fields take a line
    /// of their own, ✕ and ✓ under them (`goalSteps`): in one row ✓ was off the screen, and the
    /// minutes field too narrow for "30" (the 2026-11-26 review).
    @ViewBuilder
    private var amountEntry: some View {
        cancelAmountButton
        amountFields
        addAmountButton
    }

    private var cancelAmountButton: some View {
        Button(action: closeAmount) {
            stepTapArea(stepCircle("xmark", filled: false), toward: [.leading])
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Cancel amount")
    }

    private var amountFields: some View {
        let kind = task.goalKind
        return HStack(spacing: 6) {
            if let day = pickedDay {
                Text(Weekday.name(day, short: true))
                    .font(goalFieldFont)
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    .accessibilityLabel("For \(Weekday.name(day, short: false))")
            }
            goalAmountFields($amountInput, kind: kind, field: .amount, placeholder: "Amount", numberWidth: 70)
            if kind != .time, let unit = task.goalUnitLabel {
                Text(unit)
                    .font(goalFieldFont)
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .transition(reduceMotion ? .opacity : .scale(scale: 0.5, anchor: .trailing).combined(with: .opacity))
    }

    private var addAmountButton: some View {
        let canAdd = amountInput.positiveValue(for: task.goalKind) != nil
        return Button(action: addTypedAmount) {
            stepTapArea(stepCircle("checkmark", filled: true), toward: [.trailing])
        }
        .buttonStyle(.plain)
        .opacity(canAdd ? 1 : 0.4)
        .disabled(!canAdd)
        .accessibilityLabel("Add amount")
    }

    /// The small round buttons beside the steps: + (type an amount), and while typing, ✕ and ✓.
    /// As tall as +N (the user, 2026-11-23: a 28pt circle stood taller than it), as wide as
    /// they're tall. Square in Retro, like its boxes.
    private func stepCircle(_ symbol: String, filled: Bool) -> some View {
        let accent = Theme.accent(theme, rc: rc)
        let shape = Theme.isRetro(theme) ? AnyShape(Rectangle()) : AnyShape(Circle())
        let size = stepPillHeight
        // Behind an AnyView, as the goal's other parts are: their types nested so deep that
        // working one out overflowed a phone's 1 MB main-thread stack as a card with a goal
        // opened (a simulator's is 8 MB): 2026-11-27, and 2026-12-01 on Xcode 27.2's build.
        return AnyView(Image(systemName: symbol)
            .font(.expandedCard(.caption2, weight: .bold))
            .foregroundStyle(filled ? Theme.onAccent(theme) : accent)
            .frame(width: size, height: size)
            .background { if filled { shape.fill(accent) } }
            .overlay { if !filled { shape.stroke(accent.opacity(0.6), lineWidth: 1) } })
    }

    private func openAmount() {
        guard !isPastWeek, !isEditingGoal else { return }
        guard !showsWeekNotStartedIfDayGoal() else { return }
        TextInputHit.keepTyping()  // a field typed in hands over, the keyboard staying up
        amountInput = GoalAmountInput()
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) { isTypingAmount = true }
        // Hours first for a goal that steps by an hour or more ("2" meant hours; Amara and
        // Hannah, the goals studies, 2026-11-23 and 24).
        let hours = task.goalKind == .time && task.goalStepOrAutomatic >= 60
        focusedGoalField = GoalFocus(field: .amount, part: task.goalKind == .time ? (hours ? .hours : .minutes) : .number)
    }

    private func closeAmount() {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) { isTypingAmount = false }
        amountInput = GoalAmountInput()
        if focusedGoalField?.field == .amount { focusedGoalField = nil }
    }

    /// Adds what's typed to the goal's progress (at most `GoalUnitKind.maxValue`), and closes.
    private func addTypedAmount() {
        guard let amount = amountInput.positiveValue(for: task.goalKind) else { return closeAmount() }
        let wasComplete = task.goalIsComplete
        withAnimation(.snappy(duration: 0.2)) {
            store.logGoal(categoryID: categoryID, taskID: task.id, amount: amount, onWeekday: pickedDay)
        }
        closeAmount()
        if !wasComplete, task.goalIsComplete {
            AccessibilityNotification.Announcement("\(task.title): goal reached").post()
        }
    }

    private var goalAmountNumber: some View {
        let shrinks = dynamicTypeSize.isAccessibilitySize
        return Text(task.goalFraction)
            .font(Theme.isRetro(theme) ? .expandedCard(.caption1, weight: .bold, design: .monospaced) : .expandedCard(.caption1, weight: .bold).monospacedDigit())
            .foregroundStyle(task.goalIsOver ? Theme.late(theme) : task.goalIsComplete ? Theme.dotComplete(theme, rc: rc) : Theme.textPrimary(theme, rc: rc))
            // Never broken; at accessibility sizes, under the bar, it shrinks to fit instead, as
            // far as it takes for six-digit amounts on an SE (at half, "125,000/999,999" lost
            // its last digits to "…": the code review).
            .lineLimit(1)
            .minimumScaleFactor(shrinks ? 0.3 : 1)
            .fixedSize(horizontal: !shrinks, vertical: true)
    }

    @ViewBuilder
    private var goalAmountUnit: some View {
        // A Day goal counts days ("2/3 days"); its unit is in the editor's A Day and on +.
        if !task.isDayGoal, let unit = task.goalUnitLabel {
            Text(unit)
                .font(.expandedCard(.caption1, design: Theme.isRetro(theme) ? .monospaced : .default))
                .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                .fixedSize()
        }
    }

    /// The sliders left of the bar: open the goal's editor (Target and Step), or close it
    /// without saving while it's open. Not a pencil: that's Saved Categories' edit button,
    /// and the card's is a pencil on a square.
    private func editGoalButton(target: Double) -> some View {
        Button {
            if isEditingGoal { closeGoalEditing() } else { startEditingGoal(target: target) }
        } label: {
            Image(systemName: "slider.horizontal.3")
                .font(.expandedCard(.subheadline, weight: .medium))
                .foregroundStyle(isEditingGoal ? Theme.accent(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
                .touchTarget()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Edit goal")
        .accessibilityAddTraits(isEditingGoal ? .isSelected : [])
    }

    // MARK: Goal Forms

    /// Shown until a goal has a target: unit and target on one line, wrapping
    /// onto two lines only when they don't fit.
    fileprivate var setGoalForm: some View {
        VStack(alignment: .leading, spacing: 4) {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                goalUnitMenu
                goalAmountFields($goalTargetInput, kind: goalKindSelection, field: .target, placeholder: "Target")
                if goalKindSelection == .custom { unitNameField }
                Spacer(minLength: 0)
                setGoalButton
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    goalUnitMenu
                    if goalKindSelection == .custom { unitNameField }
                }
                HStack(spacing: 8) {
                    goalAmountFields($goalTargetInput, kind: goalKindSelection, field: .target, placeholder: "Target")
                    Spacer(minLength: 0)
                    setGoalButton
                }
            }
        }
        goalHint(goalTargetInput.problem(for: goalKindSelection))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .top) { goalEditorEnd }
        .padding(.leading, 24 * expandedCardScale)
        // Starts on the goal's own unit (Smart Add may know it's time or pages without an
        // amount), unless something's typed already.
        .onAppear {
            guard goalTargetInput.isEmpty else { return }
            goalKindSelection = task.goalKind
            goalUnitText = task.goalUnit ?? ""
        }
    }

    /// Why an amount can't be used, under its field (see `GoalAmountInput.problem`).
    @ViewBuilder
    private func goalHint(_ problem: String?) -> some View {
        if let problem {
            Text(problem)
                .font(.expandedCard(.caption1, design: Theme.isRetro(theme) ? .monospaced : .default))
                .foregroundStyle(Theme.destructive(theme))
        }
    }

    /// (Behind an AnyView: see `GoalStepsPart`.)
    private var setGoalButton: AnyView { AnyView(setGoalButtonContent) }

    private var setGoalButtonContent: some View {
        Button(action: setGoal) { actionPill("Set") }
            .buttonStyle(.plain)
            .disabled(goalTargetInput.positiveValue(for: goalKindSelection) == nil)
    }

    fileprivate var editGoalForm: some View {
        VStack(alignment: .leading, spacing: 8) {
            labeledGoalRow(goalPeriodSelection == .day ? "A Day" : "Target") {
                goalUnitMenu
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { unitMenuWidth = $0 }
                // What's typed is kept: a Step never changes it, and it never clears a Step.
                goalAmountFields($goalTargetInput, kind: goalKindSelection, field: .target, placeholder: "Target")
                if goalKindSelection == .custom && unitNameFitsBesideTarget { unitNameField }
            }
            goalHint(goalTargetInput.problem(for: goalKindSelection))
            // Where it doesn't fit beside the target, the unit's name has a row of its own:
            // on a 402pt iPhone the Target row ran ~20pt past the card, cutting off the name
            // and Save Goal (2026-11-14).
            if goalKindSelection == .custom && !unitNameFitsBesideTarget {
                labeledGoalRow("Unit") { unitNameField }
            }
            // Week or Day, where 5 | 7 Days was: the target for the week, made up on any day,
            // or a day's amount, a dot a day.
            labeledGoalRow(goalCountsUntilDone ? "Counts" : "Per") {
                if goalCountsUntilDone {
                    Text("Until Done")
                        .font(goalFieldFont)
                        .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                        .accessibilityLabel("Counts until it's done, carrying over each week")
                } else {
                ThemedSegments(options: GoalPeriod.allCases, selection: Binding<GoalPeriod>(
                    get: { goalPeriodSelection },
                    set: { switchGoalPeriod(to: $0) }), title: \.label, theme: theme, rc: rc, label: "Per")
                .fixedSize()
                .labelsHidden()
                .accessibilityLabel("Per")
                .accessibilityHint("Week counts toward the week's target on any day. Day needs the amount on each of its days, shown as dots.")
                }
            }
            // Kept clear of the Target's box: a segmented control took a tap just below a field
            // (meant for it; its tap area reaches 6pt past the box).
            .padding(.top, 6)
            if goalCountsUntilDone {
                goalLinkHint("It carries over until it's done. Repeating counts it week by week, or a day at a time.")
            }
            if goalPeriodSelection == .day && !goalCountsUntilDone {
                labeledGoalRow("Days") { goalDaysMenu }
                if goalWeekdaysSelection != nil {
                    labeledGoalRow("") { goalWeekdayToggles }
                }
            }
            // When: a time of day and its alert, saved with the rest (the user, 2026-12-12: "study
            // for CFP every day at 4pm" is a day-dot goal alerting at 4, and "they'd also need to
            // edit the time within the goal settings"; the mark's popup and the options' Time
            // page set it too). Only for a days task since JB, 2026-12-15: no goal takes a time
            // (`ChecklistTask.takesTime`).
            if goalEditorTakesTime {
            labeledGoalRow("Time") { goalTimeControls }
            // In the settings, not a pop-up: the tap putting a pop-up's wheel away reached the
            // screen too, and closed the settings with the time just picked (`closeGoalEditors`).
            if goalTimeWheelOpen, let minutes = goalTimeSelection {
                DatePicker("Time", selection: Binding<Date>(
                    get: { Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date() },
                    set: { goalTimeSelection = TaskTime.minutes(of: $0) }),
                           displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .frame(width: TaskTimePage.wheelWidth, height: 150)
                    .clipped()
                    .frame(maxWidth: .infinity)
                    // Under its neighbors: the wheel is 320 by 216 points, squeezed into this frame,
                    // and `clipped` stops only its drawing. Its touches still reach 33 points up over
                    // the Time row, and a tap on the time to put the wheel away turned the hour.
                    .zIndex(-1)
            }
            if goalTimeSelection != nil {
                labeledGoalRow("Alert") { goalAlertMenu }
            }
            }
            // Reach the target, or stay under it (Amara's admin cap, Jamal's calories, the
            // goals study, 2026-11-24).
            labeledGoalRow("Aim") {
                ThemedSegments(options: [false, true], selection: $goalLimitSelection,
                               title: { $0 ? "Stay Under" : "Reach" }, theme: theme, rc: rc, label: "Aim")
                .fixedSize()
                .labelsHidden()
                .accessibilityLabel("Aim")
                .accessibilityHint("Stay Under makes the target the most: going over isn't done, and a week or a day kept under is met.")
            }
            // What + and − add or take away; empty (Auto) is a day's share of a Week goal's
            // target, or a Day goal's whole day.
            labeledGoalRow("Step") {
                goalAmountFields($goalStepInput, kind: goalKindSelection, field: .step, placeholder: "Auto")
            }
            goalHint(goalStepInput.problem(for: goalKindSelection))
            if let hint = goalStepHint { goalLinkHint(hint) }
            // Saving would make the goal met at once: said before, not found struck through
            // after ("Done, 8 of 7" when a tester set a step of 1, 2026-11-14).
            if let metBySaving = goalMetBySaving {
                Text(metBySaving)
                    .font(.expandedCard(.caption1, design: Theme.isRetro(theme) ? .monospaced : .default))
                    .foregroundStyle(Theme.late(theme))
            }
            ViewThatFits(in: .horizontal) {
                editGoalButtons(stacked: false)
                editGoalButtons(stacked: true)
            }
            .background(alignment: .top) { goalEditorEnd }
        }
        .font(.expandedCard(.body, design: Theme.isRetro(theme) ? .monospaced : .default))
        // The room it's given, not its rows': with only a maximum, an overflowing Target row
        // (the name beside it before the first measure) was measured at its own width, so the
        // name "fit" and stayed off the card. Opening a goal that already had a custom unit
        // did it every time (four testers, 2026-11-22).
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { goalFormWidth = $0 }
        .padding(.leading, 24 * expandedCardScale)
        .onAppear { keepGoalEditorInView(after: 0.05) }
        // And again once the keyboard has gone and the bar is back: Smart Add opens it with
        // the add field's keyboard going down, and its scroll as it opened went by the
        // keyboard, leaving Save Goal under the bar (a tap on Cancel hit the bar, 2026-12-05).
        // (The note's scroll did it after, while the note sat under the settings, before 1.3.)
        .onChange(of: keyboardIsUp) { _, up in
            // Once it's down: this hears it start going, and a scroll meanwhile is undone.
            if !up { keepGoalEditorInView(after: 0.5) }
        }
    }

    /// "Already 8 of 7: saving marks it done", when the target as edited is one the progress
    /// already meets but the saved target isn't.
    private var goalMetBySaving: String? {
        guard let progress = task.goalProgress, progress > 0, !task.goalIsComplete,
              (task.goalUnitKind ?? .quantity) == goalKindSelection,
              let target = goalTargetInput.positiveValue(for: goalKindSelection) else { return nil }
        guard !goalLimitSelection else { return nil }
        var saved = task
        saved.goalTarget = target
        saved.goalLimit = nil
        saved.goalPeriod = goalPeriodSelection == .day ? .day : nil
        saved.goalDays = goalPeriodSelection == .day ? goalDaysSelection : nil
        guard saved.goalIsComplete else { return nil }
        if saved.isDayGoal { return "Already \(saved.goalDaysMet) of \(saved.goalDaysNeeded) days: saving marks it done" }
        return "Already \(goalKindSelection.format(progress)) of \(goalKindSelection.format(target)): saving marks it done"
    }

    /// The Custom… alert's tag in the goal editor's Alert menu: the task's own `alertAt`, kept.
    private static let goalAlertCustom = -1

    /// The goal's time: the time, opening its wheel under the row, and ✕; or Add Time (9:00 AM,
    /// alerting at the time, as the options' Time page starts), its wheel open.
    /// The goal takes a time (`ChecklistTask.takesTime`): a days task only.
    private var goalEditorTakesTime: Bool { task.isDaysTask }

    private var goalTimeControls: some View {
        HStack(spacing: 12) {
            if let minutes = goalTimeSelection {
                Button {
                    goalTimeWheelOpen.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Text(TaskTime.text(minutes))
                        Image(systemName: goalTimeWheelOpen ? "chevron.up" : "chevron.down").font(.expandedCard(.caption2))
                    }
                    .lineLimit(1)
                    .fixedSize()
                    .font(goalFieldFont)
                    .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                    .touchHeight()
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Time")
                .accessibilityValue(TaskTime.text(minutes))
                .accessibilityHint(goalTimeWheelOpen ? "Puts its wheel away" : "Shows a wheel to change it")
                Button {
                    goalTimeSelection = nil
                    goalAlertSelection = nil
                    goalTimeWheelOpen = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.expandedCard(.body))
                        .foregroundStyle(Theme.textTertiary(theme, rc: rc))
                        .touchTarget()
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove time")
            } else {
                Button {
                    goalTimeSelection = 9 * 60
                    goalAlertSelection = 0
                    goalTimeWheelOpen = true
                } label: {
                    Text(Theme.isRetro(theme) ? "[ADD TIME]" : "Add Time")
                        .font(goalFieldFont)
                        .foregroundStyle(Theme.accent(theme, rc: rc))
                        .touchHeight()
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add time")
            }
        }
    }

    /// The goal's alert: none, at its time or minutes before; a day or a week before where its
    /// day or date has one, as the Time page offers; a Custom… moment it already has, kept.
    private var goalAlertMenu: some View {
        Menu {
            Picker("Alert", selection: $goalAlertSelection) {
                Text("None").tag(Int?.none)
                ForEach(TaskTime.alertChoices, id: \.self) { Text(TaskTime.alertWords($0)).tag(Int?($0)) }
                if task.dayOfWeek != nil || goalAlertSelection == TaskTime.dayBefore {
                    Text(TaskTime.alertWords(TaskTime.dayBefore)).tag(Int?(TaskTime.dayBefore))
                }
                if (task.expiresOn != nil && !task.expiresWithWeek) || goalAlertSelection == TaskTime.weekBefore {
                    Text(TaskTime.alertWords(TaskTime.weekBefore)).tag(Int?(TaskTime.weekBefore))
                }
                if let custom = task.alertAt {
                    Text(TaskTime.alertWords(nil, at: custom)).tag(Int?(Self.goalAlertCustom))
                }
                // A lead turned on the Reminder page's wheel ("1 hr 30 min before").
                if let lead = goalAlertSelection, lead >= 0, !TaskTime.alertChoices.contains(lead),
                   lead != TaskTime.dayBefore, lead != TaskTime.weekBefore {
                    Text(TaskTime.alertWords(lead)).tag(Int?(lead))
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(goalAlertWords)
                Image(systemName: "chevron.up.chevron.down").font(.expandedCard(.caption2))
            }
            .lineLimit(1)
            .fixedSize()
            .font(goalFieldFont)
        }
        .accessibilityLabel("Alert")
        .accessibilityValue(goalAlertWords)
    }

    /// "At the time", "15 minutes before", "None", or the Custom… moment.
    private var goalAlertWords: String {
        guard let alert = goalAlertSelection else { return "None" }
        return alert == Self.goalAlertCustom ? TaskTime.alertWords(nil, at: task.alertAt) : TaskTime.alertWords(alert)
    }

    /// How Target, Step and Days go together, under the fields.
    private func goalLinkHint(_ text: String) -> some View {
        Text(text)
            .font(.expandedCard(.caption1, design: Theme.isRetro(theme) ? .monospaced : .default))
            .foregroundStyle(Theme.textTertiary(theme, rc: rc))
    }

    /// A Day goal's days, 1…7, as a menu beside Week | Day ("3 days").
    private var goalDaysMenu: some View {
        Menu {
            Picker("Days", selection: Binding<Int>(get: { goalWeekdaysSelection == nil ? goalDaysSelection : 0 },
                                                   set: { goalWeekdaysSelection = nil; changeGoalDays(to: $0) })) {
                ForEach((1...7).reversed(), id: \.self) { days in
                    Text(days == 7 ? "Every Day" : "\(days) \(days == 1 ? "Day" : "Days") a Week").tag(days)
                }
            }
            // Named days (Sofia's Mon, Wed, Fri; Amara's and Lena's weekdays, the goals study,
            // 2026-11-24): the days themselves, picked under the menu.
            Divider()
            Button("Weekdays") { pickWeekdays([2, 3, 4, 5, 6]) }
            Button("Weekends") { pickWeekdays([1, 7]) }
            Button("Pick Days…") { pickWeekdays(goalWeekdaysSelection ?? [2, 4, 6]) }
        } label: {
            HStack(spacing: 4) {
                Text(goalDaysTitle)
                Image(systemName: "chevron.up.chevron.down").font(.expandedCard(.caption2))
            }
            .lineLimit(1)
            .fixedSize()
            .font(goalFieldFont)
        }
        .accessibilityLabel("Days")
        .accessibilityValue(goalWeekdaysSelection.map { Self.dayList($0, firstWeekday: store.firstWeekday) }
                            ?? (goalDaysSelection == 7 ? "every day" : "\(goalDaysSelection) days a week"))
    }

    /// "Every Day", "3 Days a Week", "Mon, Wed, Fri", "Mon–Fri".
    private var goalDaysTitle: String {
        if let planned = goalWeekdaysSelection { return Self.dayList(planned, firstWeekday: store.firstWeekday) }
        return goalDaysSelection == 7 ? "Every Day" : "\(goalDaysSelection) \(goalDaysSelection == 1 ? "Day" : "Days") a Week"
    }

    private func pickWeekdays(_ days: [Int]) {
        goalWeekdaysSelection = Array(Set(days)).sorted()
        changeGoalDays(to: days.count)
    }

    /// The week's days as letters to tap, for a Day goal's planned days. Each circle is at most
    /// its size and shrinks to share the room: at their size after the label's column, the
    /// seven ran past the card's edge, the last cut off (Marcus, the switcher study 2026-12-07).
    private var goalWeekdayToggles: some View {
        let order = (0..<7).map { (store.firstWeekday - 1 + $0) % 7 + 1 }
        let size = expandedCardControl(28)
        return HStack(spacing: 6) {
            ForEach(order, id: \.self) { day in
                let on = goalWeekdaysSelection?.contains(day) == true
                Button {
                    var days = Set(goalWeekdaysSelection ?? [])
                    if on { days.remove(day) } else { days.insert(day) }
                    // At least one day.
                    if !days.isEmpty { pickWeekdays(Array(days)) }
                } label: {
                    Text(String(Weekday.name(day, short: true).prefix(1)))
                        .font(.expandedCardControl(size: 12).weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(on ? Theme.onAccent(theme) : Theme.textSecondary(theme, rc: rc))
                        .frame(maxWidth: size, maxHeight: size)
                        .aspectRatio(1, contentMode: .fit)
                        .background { if on { Circle().fill(Theme.accent(theme, rc: rc)) } }
                        .overlay { if !on { Circle().stroke(Theme.textTertiary(theme, rc: rc), lineWidth: 1) } }
                        .touchTarget()
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Weekday.name(day, short: false))
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    /// A carry-over goal counts until it's done, a total across weeks (the novel's 20,000 words
    /// by Dec 31, the trip fund's $3,000 by June): its editor says "Counts: Until Done", not
    /// Week | Day and "Target ÷ 7 days", which read as a week's target (Hannah and Rosa, the
    /// goals study, 2026-11-23). It's saved as a Week goal.
    private var goalCountsUntilDone: Bool { task.syncMode == .carryOver }

    /// A Day goal's days picked. While its day's amount is the one a switch from Week made
    /// (untouched since), it's the week's total shared over the days, so it follows them: 25h
    /// on 5 days is 5h a day (it stayed 25 ÷ 7, 3h 35m, and back to Week made it 17h 55m; the
    /// goals study, 2026-11-23).
    private func changeGoalDays(to days: Int) {
        goalDaysSelection = days
        guard goalPeriodSelection == .day, let last = lastPeriodSwitch, last.from == .week, goalTargetInput == last.after,
              let week = last.before.positiveValue(for: goalKindSelection) else { return }
        goalTargetInput = GoalAmountInput(ChecklistTask.target(week, from: .week, to: .day, days: days, kind: goalKindSelection),
                                          kind: goalKindSelection)
        lastPeriodSwitch = (last.from, last.before, goalTargetInput, days)
    }

    /// Week ↔ Day: the Target typed changes by the days (7 a day on 7 days is 49 for the
    /// week, and back), so the goal is the same, counted another way.
    private func switchGoalPeriod(to period: GoalPeriod) {
        guard period != goalPeriodSelection else { return }
        let old = goalPeriodSelection
        goalPeriodSelection = period
        if let last = lastPeriodSwitch, last.from == period, goalTargetInput == last.after, last.days == goalDaysSelection {
            goalTargetInput = last.before
            lastPeriodSwitch = nil
        } else if let target = goalTargetInput.positiveValue(for: goalKindSelection) {
            let before = goalTargetInput
            goalTargetInput = GoalAmountInput(ChecklistTask.target(target, from: old, to: period, days: goalDaysSelection,
                                                                   kind: goalKindSelection), kind: goalKindSelection)
            lastPeriodSwitch = (old, before, goalTargetInput, goalDaysSelection)
        }
    }

    /// What + does, under Step: "Target ÷ 7 days = 10m a step", "Target ÷ Step = 4 steps",
    /// "One step does a day", "3 steps do a day".
    private var goalStepHint: String? {
        guard let target = goalTargetInput.positiveValue(for: goalKindSelection) else { return nil }
        let isDay = goalPeriodSelection == .day
        if let step = goalStepInput.positiveValue(for: goalKindSelection) {
            // The user's own Target and Step: how many taps of + reach it.
            let exact = target / step, taps = max(1, Int((exact - 1e-9).rounded(.up)))
            let stepWord = taps == 1 ? "step" : "steps"
            if isDay { return taps == 1 ? "One step does a day" : "\(taps) steps do a day" }
            return abs(exact - exact.rounded()) < 1e-9 ? "Target ÷ Step = \(taps) \(stepWord)" : "\(taps) \(stepWord) reach the Target"
        }
        guard goalStepInput.isEmpty else { return nil }
        if goalCountsUntilDone {
            let step = ChecklistTask.automaticStep(forTarget: target, kind: goalKindSelection)
            return "\(goalKindSelection.format(step)) a step, until it's done"
        }
        if isDay {
            // As `goalStepOrAutomatic`: a few things 1 at a time, a limit by a quarter.
            if goalKindSelection != .time, target <= 14 { return "1 a step" }
            if goalLimitSelection {
                let step = ChecklistTask.friendlyStep(atLeast: target / 4 - 1e-9, isTime: goalKindSelection == .time)
                return "A quarter of the most: \(goalKindSelection.format(step)) a step"
            }
            return "One step does a day: \(goalKindSelection.format(target))"
        }
        // What Auto means: a day's share of the target, rounded up to an easy step, and said
        // so ("Target ÷ 7 days = 3h" for 15h read as wrong arithmetic: Walt, Amara, Jamal).
        let step = ChecklistTask.automaticStep(forTarget: target, kind: goalKindSelection)
        if goalKindSelection != .time, target <= 14 { return "1 a step" }
        let exact = abs(target / 7 - step) < 1e-9
        return exact ? "Target ÷ 7 days = \(goalKindSelection.format(step)) a step"
            : "Target ÷ 7 days, rounded up: \(goalKindSelection.format(step)) a step"
    }

    /// Delete Task, Cancel and Save Goal: in a row, or one above another, each the editor's
    /// width, when a row doesn't fit (at the largest text sizes Delete Task and Cancel ran off
    /// the card's edge: the 1.2 review's 16).
    private func editGoalButtons(stacked: Bool) -> some View {
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 12))
        let width: CGFloat? = stacked ? .infinity : nil
        // (Behind an AnyView: see `stepPill`.)
        return AnyView(layout {
                // Deleting removes the whole task, so it's small and kept apart from Save.
                Button(role: .destructive, action: deleteTask) {
                    Text("Delete Task")
                        .font(.expandedCard(.caption1, design: Theme.isRetro(theme) ? .monospaced : .default))
                        .foregroundStyle(Theme.destructive(theme))
                        .fixedSize(horizontal: false, vertical: true)
                        .touchTarget()
                }
                .buttonStyle(.plain)
                .frame(maxWidth: width, alignment: .leading)
                .accessibilityLabel("Delete task")
                if !stacked { Spacer(minLength: 0) }
                // Cancel in the accent's words and Save Goal filled, as every popup's main button
                // (the review's B2: an outlined green ✓ Save Goal).
                Button(action: closeGoalEditing) {
                    Text(Theme.isRetro(theme) ? "[CANCEL]" : "Cancel")
                        .foregroundStyle(Theme.accent(theme, rc: rc))
                        .fixedSize(horizontal: false, vertical: true)
                        .touchHeight()
                }
                .buttonStyle(.plain)
                // Retro's [CANCEL] at the row's small size, so the three still fit on one row.
                .font(Theme.isRetro(theme) ? .expandedCard(.caption1, design: .monospaced) : .expandedCard(.subheadline))
                .frame(maxWidth: width, alignment: .leading)
                .accessibilityLabel("Cancel editing goal")
                PrimaryButton(title: "Save Goal", theme: theme, rc: rc, fills: stacked, compact: true,
                              isEnabled: canSaveEditedGoal, action: saveEditedGoal)
                .frame(maxWidth: width)
            }
            .frame(maxWidth: width, alignment: .trailing))
            // Not grouped for VoiceOver: at the largest text size, grouped, a touch on a button
            // found the row instead, so the three couldn't be found by touch (2026-11-27).
    }

    /// Quantity, Time, or Custom. Switching carries a typed amount across (hours ↔ number).
    /// (Behind an AnyView: see `GoalStepsPart`.)
    private var goalUnitMenu: AnyView { AnyView(goalUnitMenuContent) }

    private var goalUnitMenuContent: some View {
        Menu {
            Picker("Unit", selection: Binding(
                get: { goalKindSelection },
                set: { newKind in
                    goalTargetInput = goalTargetInput.converted(from: goalKindSelection, to: newKind)
                    goalStepInput = goalStepInput.converted(from: goalKindSelection, to: newKind)
                    goalKindSelection = newKind
                }
            )) {
                ForEach(GoalUnitKind.allCases, id: \.self) { kind in
                    Text(kind.label).tag(kind)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(goalKindSelection.label)
                Image(systemName: "chevron.up.chevron.down").font(.expandedCard(.caption2))
            }
            .lineLimit(1)
            .fixedSize()
            .font(goalFieldFont)
            .foregroundStyle(Theme.textPrimary(theme, rc: rc))
            .padding(.horizontal, 10).padding(.vertical, 6)
            // Retro: a square outline, not a rounded grey capsule (the review's C1).
            .background {
                if Theme.isRetro(theme) {
                    RoundedRectangle(cornerRadius: 2).stroke(Theme.textSecondary(theme, rc: rc), lineWidth: 1)
                } else {
                    Capsule().fill(Theme.textTertiary(theme, rc: rc).opacity(0.3))
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Goal unit: \(goalKindSelection.label)")
    }

    /// (Behind an AnyView: see `GoalStepsPart`.)
    private var unitNameField: AnyView { AnyView(unitNameFieldContent) }

    private var unitNameFieldContent: some View {
        TextField("Unit", text: $goalUnitText)
            .font(goalFieldFont)
            .foregroundStyle(Theme.textPrimary(theme, rc: rc))
            .cardField(theme, rc: rc)
            .frame(minWidth: 64 * expandedCardScale)
            .focused($focusedGoalField, equals: GoalFocus(field: .unitName, part: .number))
            .onSubmit { submitGoalField(.unitName) }
            .accessibilityLabel("Unit name, for example pages")
    }

    /// A number field, or hours and minutes fields for time goals.
    @ViewBuilder
    /// (Behind an AnyView, its own type: see `GoalStepsPart`.)
    private func goalAmountFields(_ input: Binding<GoalAmountInput>, kind: GoalUnitKind, field: GoalField, placeholder: String,
                                  numberWidth: CGFloat = 90) -> AnyView {
        AnyView(goalAmountFieldsContent(input, kind: kind, field: field, placeholder: placeholder, numberWidth: numberWidth))
    }

    @ViewBuilder
    private func goalAmountFieldsContent(_ input: Binding<GoalAmountInput>, kind: GoalUnitKind, field: GoalField, placeholder: String,
                                         numberWidth: CGFloat) -> some View {
        if kind == .time {
            HStack(spacing: 4) {
                goalNumberField("0", text: input.hours, focus: GoalFocus(field: field, part: .hours), keyboard: .numberPad, width: 44)
                    .accessibilityLabel("\(placeholder) hours")
                Text("h").font(goalFieldFont).foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    .fixedSize()
                goalNumberField("0", text: input.minutes, focus: GoalFocus(field: field, part: .minutes), keyboard: .numberPad, width: 44)
                    .accessibilityLabel("\(placeholder) minutes")
                Text("m").font(goalFieldFont).foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    .fixedSize()
            }
        } else {
            goalNumberField(placeholder, text: input.number, focus: GoalFocus(field: field, part: .number), keyboard: .decimalPad, width: numberWidth)
        }
    }

    /// (Behind an AnyView: see `GoalStepsPart`.)
    private func goalNumberField(_ placeholder: String, text: Binding<String>, focus: GoalFocus, keyboard: UIKeyboardType, width: CGFloat) -> AnyView {
        AnyView(goalNumberFieldContent(placeholder, text: text, focus: focus, keyboard: keyboard, width: width))
    }

    private func goalNumberFieldContent(_ placeholder: String, text: Binding<String>, focus: GoalFocus, keyboard: UIKeyboardType, width: CGFloat) -> some View {
        // The box, then what a tap and a focus do: two types, neither too deep (`GoalStepsPart`).
        AnyView(TextField(placeholder, text: text)
            .font(goalFieldFont)
            .foregroundStyle(Theme.textPrimary(theme, rc: rc))
            .keyboardType(keyboard)
            .cardField(theme, rc: rc)
            .frame(width: width * expandedCardScale * goalFieldGrowth))
            .focused($focusedGoalField, equals: focus)
            // iPad and hardware keyboards have Return (the iPhone's number pad doesn't).
            .onSubmit { submitGoalField(focus.field) }
            // A tap just outside the small box still lands in it.
            .padding(.vertical, 6)
            .contentShape(Rectangle())
            .onTapGesture {
                TextInputHit.keepTyping()  // the tap's for this box, not the end of typing
                focusedGoalField = focus
            }
            .padding(.vertical, -6)
            // The current amount is selected, so typing replaces it.
            .onChange(of: focusedGoalField) { _, new in
                guard new == focus else { return }
                DispatchQueue.main.async {
                    UIApplication.shared.sendAction(#selector(UIResponder.selectAll(_:)), to: nil, from: nil, for: nil)
                }
            }
    }

    /// A label column beside the fields; at accessibility text sizes the label goes above
    /// them and the fields stack, so the editor never grows wider than the screen.
    @ViewBuilder
    private func labeledGoalRow(_ label: String, @ViewBuilder content: () -> some View) -> some View {
        let title = Text(label)
            .font(.expandedCard(.caption1, design: Theme.isRetro(theme) ? .monospaced : .default))
            .foregroundStyle(Theme.textSecondary(theme, rc: rc))
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 6) {
                title
                VStack(alignment: .leading, spacing: 6) { AnyView(content()) }
            }
        } else {
            HStack(spacing: 8) {
                title.frame(width: 64 * expandedCardScale, alignment: .leading)
                // (Behind an AnyView: see `stepPill`.)
                AnyView(content())
            }
        }
    }

    /// Set, 15% larger than caption text so it isn't missed beside the keyboard's Done.
    private func actionPill(_ title: String) -> some View {
        Text(title)
            .font(.expandedCard(.caption1, weight: .bold, scale: 1.15))
            // Never wraps ("+15 / m" in retro's wider monospaced font); the words beside it shrink instead.
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 14).padding(.vertical, 7)
            .background(Theme.accent(theme, rc: rc), in: Capsule())
            // Retro's accent is a bright phosphor color: dark text stays readable on it.
            .foregroundStyle(Theme.onAccent(theme))
    }

    /// How much wider the goal's number fields are than at the default text size: as their
    /// font grows, at accessibility sizes (where the editor's rows stack), up to twice. At
    /// AccessibilityXXXL the minutes field showed "0" of "30" (the 2026-11-26 review).
    private var goalFieldGrowth: CGFloat {
        guard dynamicTypeSize.isAccessibilitySize else { return 1 }
        return min(max(Font.textSizeRatio(.subheadline), 1), 2)
    }

    private var goalFieldFont: Font {
        Theme.isRetro(theme) ? .expandedCard(.subheadline, design: .monospaced) : .expandedCard(.subheadline)
    }

    private var subtaskPlaceholder: String {
        switch (task.taskType == .list, Theme.isRetro(theme)) {
        case (true, true): "add_item>"
        case (true, false): "Add Item"
        case (false, true): "sub_task>"
        case (false, false): "Add Sub-task"
        }
    }

    /// Return (a line break) adds the sub-task or item and keeps the keyboard for the next;
    /// Return in an empty field closes it. Pasted lines each become one.
    private func submitTypedSubtask(_ text: String, pasted: Bool = false) {
        guard var typed = TypedLines(text) else { return }
        // Pasted lines, the last too (the regression review of 2026-12-16: "Jam" stayed).
        if pasted { typed = typed.restAsALine }
        // Every finished line at once (pasted lines too): the field's change isn't reported
        // again for each line it's left with. One change to the field's text.
        let kept = typed.lines.filter { !addSubtask($0) }
        newSubtaskTitle = typed.leftover(keeping: kept)
        if typed.lines.isEmpty && typed.rest.isEmpty { isSubtaskFieldFocused = false }
        // The field moves down as items go in above it; keep it in view, as Add Task does
        // (100 pasted lines left it 3,000pt below the screen, the 2026-11-15 review).
        if !typed.lines.isEmpty, let gridScroll {
            DispatchQueue.main.async {
                guard isSubtaskFieldFocused else { return }
                withAnimation(.snappy(duration: 0.25)) { gridScroll.scrollTo(subtaskFieldID) }
            }
        }
    }

    private var subtaskFieldID: String { "add-item-\(task.id)" }

    /// `typed`: a line already taken out of the field (Return), instead of the field's text.
    /// Returns whether it was added. Refused (the week changed before the words landed:
    /// another iPad window, say), the words stay in the field.
    @discardableResult
    private func addSubtask(_ typed: String? = nil, keepTyping: Bool = true) -> Bool {
        let words = (typed ?? newSubtaskTitle).trimmingCharacters(in: .whitespaces)
        guard !words.isEmpty else { return false }
        // A pasted link goes on the item, as on a task: the words name it, or with none its
        // site does until the page's name is found (a Spotify Tracks list, 2026-11-19).
        let linked = TaskLink.split(words)
        let title = linked.map { $0.words.isEmpty ? TaskLink.name(for: $0.link) : $0.words } ?? words
        var added = false
        withAnimation(.snappy(duration: 0.2)) {
            added = store.addSubtask(categoryID: categoryID, taskID: task.id, title: title, link: linked?.link)
            // Its name is already one of this task's: a note says so, with Undo.
            let saved = store.viewedTask(categoryID, task.id)
            if added, let new = saved?.subtasks.last, saved?.duplicateSubtaskIDs.contains(new.id) == true {
                duplicateNote = DuplicateItemNote(subtaskID: new.id, title: new.title)
            } else if added {
                duplicateNote = nil
            }
        }
        guard added else { return false }
        if let note = duplicateNote, note.subtaskID == store.viewedTask(categoryID, task.id)?.subtasks.last?.id {
            AccessibilityNotification.Announcement("\(note.title) is already in \(task.title). Undo is above.").post()
        }
        if typed == nil { newSubtaskTitle = "" }
        if keepTyping { isSubtaskFieldFocused = true }
        return true
    }

    private var duplicateNoteIsStale: Bool {
        guard let note = duplicateNote else { return false }
        return !task.duplicateSubtaskIDs.contains(note.subtaskID)
    }

    struct DuplicateItemNote: Equatable {
        let subtaskID: UUID
        let title: String
        /// Its time is up while the field has the keyboard: invisible but in its place, so the
        /// field being typed in doesn't move up.
        var isFaded = false
        let token = UUID()
    }

    /// "⧉ “Milk” is already in Groceries   Undo", above the Add Item field.
    private func duplicateItemMessage(_ note: DuplicateItemNote) -> some View {
        // At accessibility sizes the Undo goes under the words, as Smart Add's note does.
        let stacks = dynamicTypeSize.isAccessibilitySize
        let layout = stacks ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "square.on.square").foregroundStyle(Theme.duplicate(theme))
                Text("“\(note.title)” is already in \(task.title)")
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    .lineLimit(stacks ? nil : 2)
                    // Both lines: beside the Undo it was laid out one line tall ("is already i…").
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !stacks { Spacer(minLength: 4) }
            Button("Undo") {
                TextInputHit.keepTyping()  // the next item is typed straight after
                withAnimation(.snappy(duration: 0.2)) {
                    store.deleteSubtask(categoryID: categoryID, taskID: task.id, subtaskID: note.subtaskID, undoable: false)
                    duplicateNote = nil
                }
            }
            .buttonStyle(.plain)
            .fontWeight(.semibold)
            .foregroundStyle(Theme.accent(theme, rc: rc))
            .fixedSize()
            .touchTarget()
            .accessibilityLabel("Undo adding \(note.title)")
        }
        .font(.expandedCard(.caption1, design: Theme.isRetro(theme) ? .monospaced : .default))
        .padding(.leading, 24 * expandedCardScale)
    }

    private var renameFieldID: String { "rename-\(task.id)" }
    private var linkLineID: String { "rename-link-\(task.id)" }

    private var goalEditorEndID: String { "goal-editor-\(task.id)" }

    /// The goal editor's buttons (or the Set row), and the bottom bar's height under them:
    /// scrolled to, they come clear of the bar, or of the keyboard, and only as far as that
    /// takes. An editor opened low on the screen had Save Goal half under the bar, and a new
    /// goal's Target field wholly under it (a tester's tap hit the bar, 2026-11-22).
    private var goalEditorEnd: some View {
        GeometryReader { geometry in
            Color.clear
                .frame(height: geometry.size.height + gridBottomBar + 8)
                .id(goalEditorEndID)
        }
        .accessibilityHidden(true)
    }

    private func keepGoalEditorInView(after delay: Double) {
        guard let gridScroll else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard isEditingGoal || isTypingAmount || (task.taskType == .goal && task.goalTarget == nil) else { return }
            withAnimation(.snappy(duration: 0.25)) { gridScroll.scrollTo(goalEditorEndID) }
        }
    }

    /// A rename field that wraps onto another line while it has the keyboard is scrolled
    /// back into view, clear of the keyboard and its Done button, as Add task is after an
    /// add: iOS keeps only the caret in view, and the field grew down under the keyboard.
    private func keepRenameFieldInView() {
        guard isTitleFocused || isLinkFocused, let gridScroll else { return }
        DispatchQueue.main.async {
            // With the link's line under it, the line too: its ✕ was under the keyboard's Done.
            withAnimation(.snappy(duration: 0.2)) { gridScroll.scrollTo(editedLink != nil ? linkLineID : renameFieldID) }
        }
    }

    private func startEditingTitle() { startEditingTitle(focusingLink: false) }

    /// `-uiState editingTask` (Debug only, `DebugUIState`): the first task of its card renamed,
    /// once a launch, in the week on screen.
    private func applyDebugRename() {
        #if DEBUG
        if case .taskOptionsFor = DebugUIState.state, DebugUIState.opensAddedTask,
           store.selectedWeek?.categories.first(where: { $0.id == categoryID })?.tasks.first(where: { !$0.isPinned })?.id == task.id {
            DebugUIState.opensAddedTask = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { showOptions = true }
            return
        }
        let opensOptions = DebugUIState.state == .taskOptions || DebugUIState.state == .taskReminder
        guard DebugUIState.state == .editingTask || opensOptions, !DebugUIState.didApply,
              let card = store.selectedWeek?.categories.first(where: { $0.id == categoryID }),
              card.name == DebugUIState.cardName, card.tasks.first(where: { !$0.isPinned && $0.taskType == .checkbox })?.id ?? card.tasks.first?.id == task.id else { return }
        DebugUIState.didApply = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { if opensOptions { showOptions = true } else { startEditingTitle() } }
        #endif
    }

    /// The rename: the name, and its link's line under it when it has one, or, adding a cancel
    /// link (`cancelLinkOfferLine`), an empty one.
    private func startEditingTitle(focusingLink: Bool, addingLink: Bool = false) {
        guard !isPastWeek else { return }
        TextInputHit.keepTyping()  // a field typed in hands over, the keyboard staying up
        editedTitle = task.title
        titleAtRenameStart = task.title
        editedLink = task.link.map(TaskLink.shown) ?? (addingLink ? "" : nil)
        focusesLinkFirst = focusingLink && editedLink != nil
        if isEditingTitle, focusesLinkFirst {
            isLinkFocused = true
            focusesLinkFirst = false
        }
        isEditingTitle = true
    }

    /// The name and its link's line are one rename: it ends once neither has the keyboard.
    /// Going from one to the other doesn't end it; with the line there, that's checked a
    /// moment later, as the keyboard can be between them for an update.
    private func renameFocusChanged() {
        guard isEditingTitle, !isTitleFocused, !isLinkFocused else { return }
        guard editedLink != nil else { return commitTitle() }
        DispatchQueue.main.async {
            if isEditingTitle && !isTitleFocused && !isLinkFocused { commitTitle() }
        }
    }

    /// Saves the typed name and its link (`TaskLink.edited`: a link pasted into the name is
    /// the link now). Return (or Tab) in a name that was emptied deletes the task, with the
    /// usual Undo message; ending any other way (the keyboard's Done, a tap elsewhere) keeps
    /// the name it had.
    private func commitTitle(returnPressed: Bool = false) {
        guard isEditingTitle else { return }
        let edited = TaskLink.edited(name: editedTitle, linkLine: editedLink, had: task.link)
        isEditingTitle = false
        if edited.title.isEmpty && returnPressed {
            withAnimation(.snappy(duration: 0.2)) { store.deleteTask(categoryID: categoryID, taskID: task.id) }
            return
        }
        if !edited.title.isEmpty, edited.title != titleAtRenameStart {
            store.renameTask(categoryID: categoryID, taskID: task.id, newTitle: edited.title)
        }
        if edited.link != task.link {
            setLink(edited.link)  // a new link: the store looks up its page's name
        } else if TaskLink.split(editedTitle) != nil, let link = edited.link {
            // The same link pasted in again, alone: a way to ask for the page's name, for a
            // task named for its site before the lookup was there.
            store.lookUpPageName(taskID: task.id, link: link, title: edited.title)
        }
    }

    // MARK: Goal Actions

    private func setGoal() {
        guard let target = goalTargetInput.positiveValue(for: goalKindSelection) else { return }
        store.setGoalTarget(categoryID: categoryID, taskID: task.id, target: target, kind: goalKindSelection, unit: goalUnitText)
        goalTargetInput = GoalAmountInput()
        goalUnitText = ""
        focusedGoalField = nil
    }

    private func startEditingGoal(target: Double) {
        let kind = task.goalKind
        goalKindSelection = kind
        goalTargetInput = GoalAmountInput(target, kind: kind)
        goalUnitText = task.goalUnit ?? ""
        goalStepInput = task.goalStep.map { GoalAmountInput($0, kind: kind) } ?? GoalAmountInput()
        goalPeriodSelection = task.isDayGoal ? .day : .week
        goalDaysSelection = task.isDayGoal ? (task.goalWeekdays?.count ?? task.goalDays ?? 7) : 7
        goalWeekdaysSelection = task.isDayGoal ? task.goalWeekdays : nil
        goalLimitSelection = task.isLimitGoal
        goalTimeSelection = task.timeOfDay
        goalAlertSelection = task.timeOfDay == nil ? nil : task.alertAt != nil ? Self.goalAlertCustom : task.alertMinutesBefore
        goalTimeWheelOpen = false
        lastPeriodSwitch = nil
        // A carry-over Day goal (its mode changed since) is a total now: its week's.
        if goalCountsUntilDone, task.isDayGoal {
            goalPeriodSelection = .week
            goalTargetInput = GoalAmountInput(ChecklistTask.target(target, from: .day, to: .week, days: goalDaysSelection, kind: kind),
                                              kind: kind)
        }
        closeAmount()
        isEditingGoal = true
    }

    private func closeGoalEditing() {
        isEditingGoal = false
        goalTargetInput = GoalAmountInput()
        goalStepInput = GoalAmountInput()
        goalPeriodSelection = .week
        goalDaysSelection = 7
        goalWeekdaysSelection = nil
        goalLimitSelection = false
        goalTimeSelection = nil
        goalAlertSelection = nil
        goalTimeWheelOpen = false
        goalUnitText = ""
        focusedGoalField = nil
    }

    private var canSaveEditedGoal: Bool {
        goalTargetInput.positiveValue(for: goalKindSelection) != nil
            && (goalStepInput.isEmpty || goalStepInput.positiveValue(for: goalKindSelection) != nil)
    }

    private func saveEditedGoal() {
        guard let target = goalTargetInput.positiveValue(for: goalKindSelection) else { return }
        let oldKind = task.goalKind
        let wasMet = task.goalIsComplete
        store.setGoalTarget(categoryID: categoryID, taskID: task.id, target: target, kind: goalKindSelection, unit: goalUnitText)
        // A switch to or from Time carries the progress over like the target's amount
        // (2 → 2h), so 2 of 3 doesn't become 2 minutes. A goal that was met stays met: the
        // carried amounts are rounded (70 min is 1.17 hours, its step 0.17 × 7 days 1.19).
        if let progress = task.goalProgress, (oldKind == .time) != (goalKindSelection == .time),
           case var carried = GoalUnitKind.converted(progress, from: oldKind, to: goalKindSelection) {
            if wasMet, !task.isDayGoal, let oldTarget = task.goalTarget, progress >= oldTarget - 1e-9 { carried = max(carried, target) }
            let days = task.goalDayProgress?.map { GoalUnitKind.converted($0, from: oldKind, to: goalKindSelection) }
            let offWeek = task.goalOffWeekProgress?.mapValues { GoalUnitKind.converted($0, from: oldKind, to: goalKindSelection) }
            store.updateGoalProgress(categoryID: categoryID, taskID: task.id, progress: carried, days: days, offWeek: offWeek)
        }
        store.setGoalStep(categoryID: categoryID, taskID: task.id, step: goalStepInput.positiveValue(for: goalKindSelection),
                          days: goalPeriodSelection == .day && !goalCountsUntilDone ? goalDaysSelection : nil,
                          period: goalCountsUntilDone ? .week : goalPeriodSelection,
                          weekdays: goalPeriodSelection == .day && !goalCountsUntilDone ? goalWeekdaysSelection : nil,
                          limit: goalLimitSelection)
        // Its time and alert, as the Time page sets them (the first alert asks for notifications).
        let custom = goalAlertSelection == Self.goalAlertCustom ? task.alertAt : nil
        let alert = goalAlertSelection == Self.goalAlertCustom ? nil : goalAlertSelection
        if goalTimeSelection != task.timeOfDay || alert != task.alertMinutesBefore || custom != task.alertAt {
            setTime(goalTimeSelection, alert, custom)
        }
        closeGoalEditing()
    }

    /// One step forward (+) or back (−); never below zero.
    private func addQuickProgress(sign: Double) {
        guard !showsWeekNotStartedIfDayGoal() else { return }
        let wasComplete = task.goalIsComplete
        withAnimation(.snappy(duration: 0.2)) {
            store.logGoal(categoryID: categoryID, taskID: task.id, amount: sign * quickStep, onWeekday: pickedDay)
        }
        // The goal ticks itself off: say so.
        if !wasComplete, task.goalIsComplete {
            AccessibilityNotification.Announcement("\(task.title): goal reached").post()
        }
    }

    /// The most common update, in one tap, and its undo: − takes a step back (also after
    /// the goal is reached, to take back the last tap), dimmed until there's progress; +
    /// stays after the target too, so a goal can be beaten. Both are always there, so
    /// neither moves under a finger: − used to come in with the first tap and push + over,
    /// and at −'s size now (56pt, so a tap meant for it doesn't land on +) a second tap where
    /// + had been would have taken the first back.
    fileprivate var goalSteps: some View {
        // A Day goal's − is for its day (today, or the one picked): dimmed while that day has
        // nothing (`ChecklistTask.logGoal`); a Week goal's, while the week has nothing.
        let hasProgress = task.isDayGoal ? goalCountedWeekday.map { task.goalProgress(onWeekday: $0) > 0 } ?? false
            : (task.goalProgress ?? 0) > 0
        let canAdd = (task.goalProgress ?? 0) < GoalUnitKind.maxValue
        // Each typed-amount layout behind an AnyView: built at once with the steps, the row's
        // type was nested so deep that working it out overflowed the main thread's stack on a
        // phone (1 MB; a simulator's is 8 MB) as a card with a goal opened (2026-11-27).
        return Group {
            if isTypingAmount, dynamicTypeSize.isAccessibilitySize {
                AnyView(VStack(spacing: 8) {
                    amountFields
                    HStack(spacing: Self.goalStepSpacing) {
                        cancelAmountButton
                        addAmountButton
                    }
                })
            } else {
                HStack(spacing: Self.goalStepSpacing) { stepsRow(hasProgress: hasProgress, canAdd: canAdd) }
            }
        }
        // While typing, scrolled clear of the keyboard and the bar (`keepGoalEditorInView`).
        .background(alignment: .top) { if isTypingAmount { goalEditorEnd } }
    }

    /// The steps, or while typing an amount, `amountEntry` in their place.
    @ViewBuilder
    private func stepsRow(hasProgress: Bool, canAdd: Bool) -> some View {
            if isTypingAmount {
                AnyView(amountEntry)
            } else {
                Button { addQuickProgress(sign: -1) } label: {
                    stepTapArea(stepPill("−", filled: false), toward: [.leading])
                }
                .buttonStyle(.plain)
                .opacity(hasProgress ? 1 : 0.35)
                .disabled(!hasProgress)
                .accessibilityLabel(task.goalKind == .time ? "Remove \(Int(quickStep)) minutes" : "Remove \(task.goalKind.format(quickStep))")
                Button { addQuickProgress(sign: 1) } label: {
                    stepTapArea(stepPill("+" + task.goalKind.format(quickStep), filled: true), toward: [])
                }
                .buttonStyle(.plain)
                // Hidden at the maximum but keeping its place.
                .opacity(canAdd ? 1 : 0)
                .disabled(!canAdd)
                .accessibilityHidden(!canAdd)
                .accessibilityLabel(task.goalKind == .time ? "Add \(Int(quickStep)) minutes" : "Add \(task.goalKind.format(quickStep))")
                // An exact amount, typed (`amountEntry`; a hold on + didn't work on a phone, the
                // user, 2026-11-23, who then drew this).
                Button(action: openAmount) {
                    stepTapArea(stepCircle("plus", filled: false), toward: [.trailing])
                }
                .buttonStyle(.plain)
                .opacity(canAdd ? 1 : 0)
                .disabled(!canAdd)
                .accessibilityHidden(!canAdd)
                .accessibilityLabel("Type an amount")
                .transition(reduceMotion ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
            }
    }

    /// The gap between − and +, and each one's least width: − twice its old 28pt, + as wide
    /// or wider for its label ("+999,999").
    private static let goalStepSpacing: CGFloat = 12
    private static let goalStepMinWidth: CGFloat = 56

    /// A step pill's height (`stepPill`): a line of its font and its padding.
    private var stepPillHeight: CGFloat {
        let size = UIFont.preferredFont(forTextStyle: .caption1, compatibleWith: TextSizeSetting.shared.traits).pointSize * expandedCardScale
        let font = Theme.isRetro(theme) ? UIFont.monospacedSystemFont(ofSize: size, weight: .bold) : UIFont.systemFont(ofSize: size, weight: .bold)
        return (font.lineHeight + 10).rounded()
    }

    /// − outlined, + filled, at least `goalStepMinWidth` wide.
    private func stepPill(_ title: String, filled: Bool) -> some View {
        let accent = Theme.accent(theme, rc: rc)
        // Behind an AnyView, as the goal's other parts are: their types nested so deep that
        // working one out overflowed a phone's 1 MB main-thread stack as a card with a goal
        // opened (a simulator's is 8 MB): 2026-11-27, and 2026-12-01 on Xcode 27.2's build.
        return AnyView(Text(title)
            .font(.expandedCard(.caption1, weight: .bold, design: Theme.isRetro(theme) ? .monospaced : .default))
            // Never wraps ("+15 / m" in retro's wider monospaced font). Squeezed, the words
            // shrink rather than run past the capsule: at the largest text sizes the bar's
            // column is narrower than the steps, and the capsule cut "+50" at both ends (a
            // fixed-size pill pushed the typed amount's + off the card instead).
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 8).padding(.vertical, 5)
            .frame(minWidth: Self.goalStepMinWidth, minHeight: stepPillHeight)
            // The accent's own words' color (`onAccent`): dark on Retro's bright phosphor and on
            // Seasonal's pale accents at night (white there was 1.8:1, the 1.2 review's 11).
            .foregroundStyle(filled ? Theme.onAccent(theme) : accent)
            .background(filled ? accent : Color.clear, in: Capsule())
            .overlay { if !filled { Capsule().stroke(accent.opacity(0.6), lineWidth: 1) } })
    }

    /// A step's tap area: 44pt tall, reaching out on its own side(s) and into half the gap,
    /// so neither step's area covers the other (44pt squares around two small pills did).
    /// The pill keeps its size in the layout.
    private func stepTapArea(_ pill: some View, toward edges: Set<HorizontalEdge>) -> some View {
        let vertical: CGFloat = 10, outward: CGFloat = 16, inward = Self.goalStepSpacing / 2
        let leading = edges.contains(.leading) ? outward : inward
        let trailing = edges.contains(.trailing) ? outward : inward
        return AnyView(pill
            .padding(.vertical, vertical).padding(.leading, leading).padding(.trailing, trailing)
            .contentShape(Rectangle())
            .padding(.vertical, -vertical).padding(.leading, -leading).padding(.trailing, -trailing))
    }

    /// One tap's worth of progress: the Step, or a day's share of the target (+10m toward
    /// 70 minutes, +14 toward 100 pages).
    private var quickStep: Double { task.goalStepOrAutomatic }

    /// The keyboard's Done saves a goal amount or sub-task typed in this row but not yet
    /// set or added; number pads have no Return key, so otherwise it would be lost.
    private func saveTypedOnDone() {
        if isSubtaskFieldFocused {
            addSubtask()
            return
        }
        guard let field = focusedGoalField?.field else { return }
        submitGoalField(field)
    }

    /// Saves what's typed in a goal field, as Set, Add or Save Goal would: from the
    /// keyboard's Done button, or Return.
    private func submitGoalField(_ field: GoalField) {
        switch field {
        case .target, .unitName, .step:
            if isEditingGoal { saveEditedGoal() } else { setGoal() }
        case .amount:
            addTypedAmount()
        }
    }
}

// MARK: - Plus Opener

/// A + that opens a field: larger while the field is closed, shrinking to the field's
/// side as it opens. The image is always there (so it scales smoothly, no crossfade); the
/// 44pt button over it only while closed, so that's all VoiceOver hears of it.
private struct PlusOpener<Icon: View>: View {
    let icon: Icon
    let isOpen: Bool
    let scale: CGFloat
    let theme: AppearanceMode
    let rc: RetroColor
    let label: String
    let hint: String
    let action: () -> Void

    var body: some View {
        icon
            .foregroundStyle(isOpen ? Theme.textTertiary(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
            .scaleEffect(isOpen ? 1 : scale, anchor: .leading)
            .hiddenFromVoiceOver()
            .overlay {
                if !isOpen {
                    Button(action: action) {
                        Color.clear
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(label)
                    .accessibilityHint(hint)
                }
            }
    }
}

/// A closed + row's words ("Add Task", "Add Item"): light like the field's placeholder and
/// where it will be, so the field opens around them. A tap on them opens it too; VoiceOver
/// has the + button for that.
/// ✓ beside a name being renamed, which saves it. Return, the keyboard's Done and a tap
/// elsewhere save it too, but nothing on the line said so: a moment of "what do I do now?"
/// after typing (the user, on the phone, 2026-11-28). As a goal's ✓ (`stepCircle`): filled
/// with the accent, square in Retro.
private struct RenameSaveButton: View {
    let theme: AppearanceMode
    let rc: RetroColor
    let action: () -> Void

    var body: some View {
        let retro = Theme.isRetro(theme)
        let shape = retro ? AnyShape(Rectangle()) : AnyShape(Circle())
        Button(action: action) {
            Image(systemName: "checkmark")
                .font(.expandedCard(.caption2, weight: .bold))
                .foregroundStyle(Theme.onAccent(theme))
                .frame(width: expandedCardControl(24), height: expandedCardControl(24))
                .background(shape.fill(Theme.accent(theme, rc: rc)))
                .touchTarget()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Save Name")
        .transition(.opacity.combined(with: .scale(scale: 0.6)))
    }
}

/// A name that one tap renames tells VoiceOver so: a hint, and Rename in its actions
/// (double-tapping already taps it). It stays text: a default action, or the button
/// trait, would make it a button, and the UI tests find names as text.
private struct RenamableName: ViewModifier {
    let isRenamable: Bool
    let hint: String
    let rename: () -> Void

    func body(content: Content) -> some View {
        if isRenamable {
            content
                .accessibilityHint(hint)
                .accessibilityAction(named: "Rename") { rename() }
        } else {
            content
        }
    }
}

private struct PlusRowLabel: View {
    let text: String
    let font: Font
    let theme: AppearanceMode
    let rc: RetroColor
    let action: () -> Void

    var body: some View {
        Text(text)
            .font(font)
            .foregroundStyle(Theme.textTertiary(theme, rc: rc))
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture(perform: action)
            .hiddenFromVoiceOver()
    }
}

// MARK: - Reveal

/// Uncovers a view from its leading edge outward, as the Add task field opens from its +.
/// The mask reaches a little past the view, so a field's fill drawn around its text (see
/// `cardField`) isn't cut off.
private struct RevealFromLeading: ViewModifier, Animatable {
    var fraction: CGFloat
    var animatableData: CGFloat {
        get { fraction }
        set { fraction = newValue }
    }

    func body(content: Content) -> some View {
        content.mask(alignment: .topLeading) {
            GeometryReader { proxy in
                let margin: CGFloat = 24
                Rectangle()
                    .frame(width: (proxy.size.width + margin * 2) * fraction, height: proxy.size.height + margin * 2)
                    .offset(x: -margin, y: -margin)
            }
        }
    }
}

/// A task row tapped in the week's drop-down (`store.revealTaskIDs`), or one of a card's dated
/// tasks from the Weeks calendar's chip: a moment after its card opens, it's lit like a new
/// task, the first of them scrolled into view (the middle of the screen).
private struct RevealedFromWeekPanel: ViewModifier {
    let store: ChecklistStore
    let taskID: UUID
    let isRevealed: Bool
    /// The first of the rows lit: it scrolls into view. (As the task starts: once the first
    /// takes itself off, the next is first.)
    let scrolls: Bool
    let gridScroll: ScrollViewProxy?
    let reduceMotion: Bool

    private var anchorID: String { "task-row-\(taskID)" }

    func body(content: Content) -> some View {
        content
            .background { Color.clear.id(anchorID) }
            .task(id: isRevealed) {
                guard isRevealed else { return }
                try? await Task.sleep(for: .seconds(0.35))
                guard !Task.isCancelled, store.revealTaskIDs.contains(taskID) else { return }
                store.revealTaskIDs.removeAll { $0 == taskID }
                if scrolls, let gridScroll {
                    withAnimation(.snappy(duration: 0.3)) { gridScroll.scrollTo(anchorID, anchor: .center) }
                }
                try? await Task.sleep(for: .seconds(0.3))
                if !reduceMotion { store.highlightedTaskIDs.insert(taskID) }
            }
    }
}

extension AnyTransition {
    static var revealFromLeading: AnyTransition {
        .modifier(active: RevealFromLeading(fraction: 0), identity: RevealFromLeading(fraction: 1))
    }
}

// MARK: - Goal Bar

extension VerticalAlignment {
    private enum GoalBar: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat { context[VerticalAlignment.center] }
    }

    /// A goal's bar: the goal's button and the amount beside it line up with the bar, not with
    /// the bar and the steps under it.
    static let goalBar = VerticalAlignment(GoalBar.self)
}

/// A goal's bar: twice the system bar's height (8pt), with round ends (square in Retro).
/// Still a ProgressView, so VoiceOver reads it as one.
private struct GoalBarStyle: ProgressViewStyle {
    let tint: Color
    let track: Color
    let isRetro: Bool

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: isRetro ? 1 : 4)
        let fraction = min(max(configuration.fractionCompleted ?? 0, 0), 1)
        return shape.fill(track)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    shape.fill(tint).frame(width: proxy.size.width * fraction)
                }
            }
            .frame(height: 8)
    }
}

// MARK: - Rename Fields

/// The rename fields wrap (`axis: .vertical`), so Return types a line break instead of
/// submitting: a line break means Return, and the name is saved without it.
enum RenameField {
    /// The name to save when `text` (the field's text; `old`, what it held just before)
    /// has a line break or a tab, which in a rename field mean Return (Tab on a hardware
    /// keyboard: done too). One typed wherever the cursor was saves the name without it, so
    /// a Return in the middle of a word adds no space. Pasted lines are joined with
    /// spaces. Nil while there's neither.
    static func submitted(_ text: String, was old: String) -> String? {
        let ends = { (character: Character) in character.isNewline || character == "\t" }
        guard text.contains(where: ends) else { return nil }
        if text.count == old.count + 1, let typed = text.firstIndex(where: ends) {
            var without = text
            without.remove(at: typed)
            if without == old { return old }
        }
        return text.split(whereSeparator: ends)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}

/// What an add field (Add task, sub-task, item) holds once it has a line break: the
/// finished lines to add (blank ones dropped) and what's after the last break, still being
/// typed. Nil without a line break.
struct TypedLines: Equatable {
    let lines: [String]
    let rest: String

    init?(_ text: String) {
        // A Tab ends a line as Return does, as in a rename field (the 2026-12-16 review: on an
        // iPad's keyboard it went into the name, "Milk⇥Eggs").
        let ends: (Character) -> Bool = { $0.isNewline || $0 == "\t" }
        guard text.contains(where: ends) else { return nil }
        var pieces = text.split(omittingEmptySubsequences: false, whereSeparator: ends).map(String.init)
        rest = pieces.removeLast()
        lines = pieces.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    private init(lines: [String], rest: String) {
        self.lines = lines
        self.rest = rest
    }

    /// Whether the change from `old` to `new` inserted lines at once (a paste, dictation): the
    /// inserted part (between what the two share at the start and at the end) holds a line
    /// end with words after it, or two line ends. Return inserts one at its end, after an
    /// autocorrection too ("dont" → "don't⏎"); a paste over a longer selection still counts.
    static func pastesLines(from old: String, to new: String) -> Bool {
        let o = Array(old), n = Array(new)
        var start = 0
        while start < o.count, start < n.count, o[start] == n[start] { start += 1 }
        var end = 0
        while end < o.count - start, end < n.count - start, o[o.count - 1 - end] == n[n.count - 1 - end] { end += 1 }
        let inserted = n[start..<(n.count - end)]
        let ends: (Character) -> Bool = { $0.isNewline || $0 == "\t" }
        guard let first = inserted.firstIndex(where: ends) else { return false }
        let after = inserted[(first + 1)...]
        // One line with its break isn't told from typing: UI tests' typing (and a fast hardware
        // keyboard) brings "Dentist Dec 22⏎" in one change, so it's read as Return reads a line
        // (the regression review's note 3, 2026-12-16, left as Return: two of the suite's tests
        // flaked on it the same night).
        // Nor Returns alone ("run 5 miles a week⏎⏎" typed at once, the review's double Return):
        // pasted lines bring words after a line end.
        return after.contains(where: { !$0.isWhitespace })
    }

    /// Pasted text: what's after its last line break is a line too, not left in the field
    /// for Return to read differently from the lines pasted with it.
    var restAsALine: TypedLines {
        rest.trimmingCharacters(in: .whitespaces).isEmpty ? self : TypedLines(lines: lines + [rest], rest: "")
    }

    /// The field's new text: lines that couldn't be added (the week changed under them)
    /// stay, joined with spaces so they aren't tried again at once, before the rest.
    func leftover(keeping kept: [String]) -> String {
        (kept + [rest]).filter { !$0.isEmpty }.joined(separator: " ")
    }
}

// MARK: - Checkboxes

/// A checkbox's button style: no press or disabled dimming of its own, so a past week's
/// checkbox can be disabled (VoiceOver says so) while `PastWeekDimming` sets the look.
private struct CheckboxButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}

/// Past weeks are view only: their checkboxes are dimmed. Not in retro, whose text
/// colors are tuned to keep 4.5:1 and would fall below it.
private struct PastWeekDimming: ViewModifier {
    let isPastWeek: Bool
    let theme: AppearanceMode
    /// Hidden while a swipe's Move covers it, as the trash covers the type and mode (the
    /// user, 2026-12-02). Here, not a modifier of its own, so the row's type nests no deeper.
    var isHidden = false

    func body(content: Content) -> some View {
        content.opacity(isHidden ? 0 : isPastWeek && !Theme.isRetro(theme) ? 0.5 : 1)
    }
}

// MARK: - Accessibility

enum TaskAccessibility {
    /// What tapping a checkbox does: "Complete Eggs" or "Mark Eggs incomplete".
    static func checkboxLabel(_ title: String, isCompleted: Bool) -> String {
        isCompleted ? "Mark \(title) incomplete" : "Complete \(title)"
    }

    /// A goal's progress read aloud: "3 of 5", "3 of 5 pages", "1h of 2h", or that it
    /// has no target yet.
    static func goalValue(_ task: ChecklistTask) -> String {
        guard let target = task.goalTarget, target > 0 else { return "No target yet" }
        let kind = task.goalKind
        let unit = task.goalUnitLabel.map { " \($0)" } ?? ""
        let most = task.isLimitGoal ? " at most" : ""
        var value = "\(kind.format(task.goalProgress ?? 0)) of\(most) \(kind.format(target))\(unit)"
        if task.isDayGoal {
            value = "\(task.goalDaysMet) of \(task.goalDaysNeeded) days,\(most) \(kind.format(target))\(unit) a day"
        }
        if task.goalIsOver { return "Over, \(value)" }
        return task.goalIsComplete ? "Done, \(value)" : value
    }
}

// MARK: - Goal Amount Input

/// Text typed for one goal amount: a number, or hours and minutes for time goals.
struct GoalAmountInput: Equatable {
    var number = ""
    var hours = ""
    var minutes = ""

    init() {}

    /// Prefilled with a saved value (minutes for time goals), without a trailing ".0".
    init(_ value: Double, kind: GoalUnitKind, locale: Locale = .current) {
        let value = value.isFinite ? min(max(value, 0), GoalUnitKind.maxValue) : 0
        if kind == .time {
            let total = Int(value.rounded())
            hours = String(total / 60)
            minutes = String(total % 60)
        } else {
            number = GoalNumber.fieldText(value, locale: locale)
        }
    }

    /// The typed value (minutes for time goals), or nil if it isn't a valid amount or is
    /// over the maximum.
    func value(for kind: GoalUnitKind, locale: Locale = .current) -> Double? {
        let result: Double
        if kind == .time {
            guard !(hours.isEmpty && minutes.isEmpty),
                  let h = hours.isEmpty ? 0 : GoalNumber.parse(hours, locale: locale),
                  let m = minutes.isEmpty ? 0 : GoalNumber.parse(minutes, locale: locale),
                  h >= 0, m >= 0 else { return nil }
            // Whole minutes: hours switched over from a number ("1.17") don't leave 70.2.
            result = (h * 60 + m).rounded()
        } else {
            guard let n = GoalNumber.parse(number, locale: locale), n >= 0 else { return nil }
            result = n
        }
        return result <= GoalUnitKind.maxValue ? result : nil
    }

    /// Nothing typed.
    var isEmpty: Bool { number.isEmpty && hours.isEmpty && minutes.isEmpty }

    /// Why what's typed can't be used, said under the field (Set and Save stay off
    /// otherwise, with no reason given): over the maximum, or zero where an amount has to
    /// be more. Nil when it's fine, or when nothing (or no number) is typed.
    func problem(for kind: GoalUnitKind, allowsZero: Bool = false, locale: Locale = .current) -> String? {
        guard !isEmpty else { return nil }
        let typed: Double
        if kind == .time {
            guard let h = hours.isEmpty ? 0 : GoalNumber.parse(hours, locale: locale),
                  let m = minutes.isEmpty ? 0 : GoalNumber.parse(minutes, locale: locale) else { return nil }
            typed = h * 60 + m
        } else {
            guard let n = GoalNumber.parse(number, locale: locale) else { return nil }
            typed = n
        }
        if typed > GoalUnitKind.maxValue {
            let limit = kind == .time ? Int(GoalUnitKind.maxValue / 60) : Int(GoalUnitKind.maxValue)
            return "Up to " + limit.formatted(.number.locale(locale)) + (kind == .time ? " hours" : "")
        }
        if typed <= 0 && !allowsZero { return "More than 0" }
        return nil
    }

    /// The typed value if it's greater than zero.
    func positiveValue(for kind: GoalUnitKind, locale: Locale = .current) -> Double? {
        value(for: kind, locale: locale).flatMap { $0 > 0 ? $0 : nil }
    }

    /// The same amount after switching units: a number becomes hours, and time becomes hours.
    func converted(from old: GoalUnitKind, to new: GoalUnitKind) -> GoalAmountInput {
        guard (old == .time) != (new == .time) else { return self }
        var result = GoalAmountInput()
        if new == .time {
            result.hours = number
        } else if let minutes = value(for: .time) {
            result.number = GoalNumber.fieldText(minutes / 60)
        }
        return result
    }
}

// MARK: - Sub-Task Row (Card)

struct SubTaskRowCard: View {
    let subtask: SubTask
    let categoryID: UUID
    let taskID: UUID
    let store: ChecklistStore
    let isEditing: Bool
    let isPastWeek: Bool
    /// An item in a list task rather than a sub-task; only changes the wording.
    var isListItem = false
    /// Another of its task's items or sub-tasks has the same name: marked Duplicate.
    var isDuplicate = false

    private var theme: AppearanceMode { store.appearanceMode }
    private var rc: RetroColor { store.retroColor }

    @State private var isEditingTitle = false
    @State private var editedTitle = ""
    /// The name the rename started with: ended with it unchanged, nothing is renamed, so a
    /// link's page name that came meanwhile stays (the 1.2 review's 9).
    @State private var titleAtRenameStart = ""
    @FocusState private var isTitleFocused: Bool
    /// The link's line under the rename field, as a task's (`TaskRowCard.editedLink`).
    @State private var editedLink: String?
    @FocusState private var isLinkFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var focusesLinkFirst = false
    /// The checkbox's width, so the link's line lines up with the name.
    @State private var checkboxWidth: CGFloat = 0
    @Environment(\.cardGridScroll) private var gridScroll
    /// The Duplicate mark was tapped: Keep Both or Delete This One.
    @State private var showsDuplicateOptions = false

    /// Full width, but no taller than a sub-task row, so a tap can't reach the next row's checkbox.
    private static let touchHeight: CGFloat = 32

    /// The rename: the name, and its link's line under it when it has one (as a task's).
    private func startEditing(focusingLink: Bool = false) {
        guard !isPastWeek else { return }
        TextInputHit.keepTyping()  // a field typed in hands over, the keyboard staying up
        editedTitle = subtask.title
        titleAtRenameStart = subtask.title
        editedLink = subtask.link.map(TaskLink.shown)
        focusesLinkFirst = focusingLink && subtask.link != nil
        if isEditingTitle, focusesLinkFirst {
            isLinkFocused = true
            focusesLinkFirst = false
        }
        isEditingTitle = true
    }

    /// The name and its link's line are one rename, ended once neither has the keyboard
    /// (`TaskRowCard.renameFocusChanged`).
    private func renameFocusChanged() {
        guard isEditingTitle, !isTitleFocused, !isLinkFocused else { return }
        guard editedLink != nil else { return commitTitle() }
        DispatchQueue.main.async {
            if isEditingTitle && !isTitleFocused && !isLinkFocused { commitTitle() }
        }
    }

    /// Saves the typed name and its link (`TaskLink.edited`: a link pasted into the name is
    /// the link now); Return (or Tab) in a name that was emptied deletes the item, with the
    /// usual Undo message. Ending any other way keeps the name it had.
    private func commitTitle(returnPressed: Bool = false) {
        guard isEditingTitle else { return }
        let edited = TaskLink.edited(name: editedTitle, linkLine: editedLink, had: subtask.link)
        isEditingTitle = false
        if edited.title.isEmpty && returnPressed {
            withAnimation(.snappy(duration: 0.2)) {
                store.deleteSubtask(categoryID: categoryID, taskID: taskID, subtaskID: subtask.id)
            }
            return
        }
        if !edited.title.isEmpty, edited.title != titleAtRenameStart {
            store.renameSubtask(categoryID: categoryID, taskID: taskID, subtaskID: subtask.id, newTitle: edited.title)
        }
        if edited.link != subtask.link {
            setLink(edited.link)
        } else if TaskLink.split(editedTitle) != nil, let link = edited.link {
            // The same link pasted in again, alone: asks for the page's name (as a task's).
            store.lookUpPageName(taskID: taskID, itemID: subtask.id, link: link, title: edited.title)
        }
    }

    private func setLink(_ link: URL?) {
        withAnimation(.snappy(duration: 0.2)) {
            store.setSubtaskLink(categoryID: categoryID, taskID: taskID, subtaskID: subtask.id, link: link)
        }
    }

    private var renameID: String { "rename-\(subtask.id)" }
    private var linkLineID: String { "rename-link-\(subtask.id)" }

    /// Keeps the rename in view, its link's line too (a field that grows a line, rotating,
    /// another keyboard).
    private func keepRenameInView() {
        guard isTitleFocused || isLinkFocused, let gridScroll else { return }
        DispatchQueue.main.async {
            withAnimation(.snappy(duration: 0.2)) { gridScroll.scrollTo(editedLink != nil ? linkLineID : renameID) }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                // In edit mode the checkbox becomes a delete button on the left, well away
                // from the task's own trash can on the right.
                if isEditing && !isPastWeek {
                    Button {
                        // No confirmation: it can be undone from the message that follows.
                        withAnimation(.snappy(duration: 0.2)) {
                            store.deleteSubtask(categoryID: categoryID, taskID: taskID, subtaskID: subtask.id)
                        }
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .font(.expandedCard(.subheadline))
                            .foregroundStyle(.white, Theme.destructive(theme))
                            .frame(width: expandedCardControl(14), height: expandedCardControl(14))
                            .touchTarget(height: Self.touchHeight)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isListItem ? "Delete item \(subtask.title)" : "Delete sub-task \(subtask.title)")
                } else {
                    checkbox
                        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { checkboxWidth = $0 }
                }

                if !isPastWeek && isEditingTitle {
                    // Wraps, like a task's rename field, so all of a long name can be reached.
                    TextField(isListItem ? "Item" : "Sub-task", text: $editedTitle, axis: .vertical)
                        .lineLimit(1...8)
                        // All its lines, like the name it replaces (one line tall, it showed only
                        // the end of a long name).
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier(isListItem ? "Item" : "Sub-task")
                        .accessibilityLabel(isListItem ? "Item" : "Sub-task")
                        // Growing a line can take it under the keyboard: it scrolls back.
                        .id(renameID)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { _ in keepRenameInView() }
                        // Larger while it has the keyboard (`typingScale`).
                        .font(.expandedCard(size: 14, design: Theme.isRetro(theme) ? .monospaced : .default,
                                            scale: typingScale(isTitleFocused)))
                        .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: isTitleFocused)
                        .cardField(theme, rc: rc, outset: true)
                        .focused($isTitleFocused)
                        .onAppear {
                            if focusesLinkFirst { isLinkFocused = true } else { isTitleFocused = true }
                            focusesLinkFirst = false
                        }
                        // Escape (a hardware keyboard) puts the old name and link back.
                        .onReceive(NotificationCenter.default.publisher(for: EscapeKey.pressed)) { _ in
                            if isTitleFocused || isLinkFocused { isEditingTitle = false }
                        }
                        // Rotating, or another keyboard, can leave it under the keyboard.
                        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidChangeFrameNotification)) { _ in
                            keepRenameInView()
                        }
                        .onSubmit { commitTitle(returnPressed: true) }
                        .onChange(of: editedTitle) { old, text in
                            if let name = RenameField.submitted(text, was: old) { editedTitle = name; commitTitle(returnPressed: true) }
                        }
                        // Closing the keyboard (Done, or scrolling) also saves the name.
                        .onChange(of: isTitleFocused) { _, _ in renameFocusChanged() }
                    // ✓ saves it, as on a task's line.
                    RenameSaveButton(theme: theme, rc: rc) { commitTitle() }
                } else {
                    // One tap renames, like a task's name: the whole width, not just the letters;
                    // the link after the name is its own button.
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        // Its own tap, on a stack of its own in front of the link beside it: a
                        // touch is an area, and the link's took taps on the name's last letters
                        // (as a task's mark). The Duplicate word's link inside still comes first.
                        VStack(alignment: .leading, spacing: 0) {
                            nameText
                                .font(Theme.isRetro(theme) ? .expandedCard(size: 14, design: .monospaced) : .expandedCard(size: 14))
                                // All the lines it needs, like a task's name: under a folded list a long
                                // item was laid out one line tall and cut off ("…passwor…").
                                .fixedSize(horizontal: false, vertical: true)
                                // The name stays the label (Voice Control's "tap Milk"); the mark is the value.
                                .accessibilityLabel(subtask.title)
                                .accessibilityValue(isDuplicate && !isPastWeek ? "duplicate" : "")
                                .modifier(RenamableName(isRenamable: !isPastWeek, hint: isListItem ? "Renames the item" : "Renames the sub-task") {
                                    startEditing()
                                })
                                .modifier(DuplicateOptions(isShown: $showsDuplicateOptions, isMarked: isDuplicate && !isPastWeek, theme: theme,
                                                           title: "Another \(isListItem ? "item in this list" : "sub-task here") is named “\(subtask.title)”",
                                                           keepBoth: { store.keepDuplicateItems(categoryID: categoryID, taskID: taskID, subtaskID: subtask.id) },
                                                           delete: { store.deleteSubtask(categoryID: categoryID, taskID: taskID, subtaskID: subtask.id) }))
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { startEditing() }
                        .zIndex(1)
                        // Its link (a Spotify Tracks list), right after its name, on its first line,
                        // as a task's: a tap opens it, a hold has its menu. Not in the card's edit mode.
                        if let link = subtask.link, !isEditing {
                            LinkOpenButton(link: link, name: subtask.title, canEdit: !isPastWeek,
                                           onEdit: { startEditing(focusingLink: true) }, onRemove: { setLink(nil) }) {
                                LinkBadge(link: link, theme: theme, diameter: 22)
                                    .contentShape(Rectangle())
                                    .touchTarget(height: Self.touchHeight)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture { startEditing() }
                }
            }
            // A swipe left shows Delete, for the item alone (2026-11-24), a 44pt trash (2026-12-06).
            .modifier(SwipeToDelete(id: subtask.id, name: subtask.title, isEnabled: !isPastWeek && !isEditing && !isEditingTitle,
                                    store: store, theme: theme, onDelete: {
                withAnimation(.snappy(duration: 0.2)) {
                    store.deleteSubtask(categoryID: categoryID, taskID: taskID, subtaskID: subtask.id)
                }
            }, trashWidth: SwipeToDelete.itemTrashWidth))
            // The link's line under the rename, lined up with the name.
            if !isPastWeek && isEditingTitle && editedLink != nil {
                LinkLineField(address: $editedLink, isFocused: $isLinkFocused, nameFocused: $isTitleFocused, theme: theme, rc: rc, size: 13,
                              onSubmit: { commitTitle() }, onFocusChange: renameFocusChanged)
                    .padding(.leading, checkboxWidth + 8)
                    .id(linkLineID)
            }
        }
        .padding(.leading, 24 * expandedCardScale)
        .padding(.vertical, 4)
        // Leaving edit mode removes the field before it loses focus: save the name now.
        .onChange(of: isEditing) { _, editing in
            if !editing && isEditingTitle { commitTitle() }
        }
        // So does folding its list away: the row goes, field and all.
        .onDisappear {
            if isEditingTitle { commitTitle() }
        }
    }

    /// The name: done ones are struck through in the secondary color, like done tasks (the
    /// tertiary color was too faint to read); Retro's faint color reads fine. Then the
    /// Duplicate mark, if another item has its name (not in past weeks, which are view only).
    private var nameText: Text {
        let name = Text(subtask.title)
            .foregroundStyle(subtask.isCompleted && Theme.isRetro(theme) ? Theme.textTertiary(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
            .strikethrough(subtask.isCompleted && !Theme.isRetro(theme), color: Theme.textSecondary(theme, rc: rc))
        return isDuplicate && !isPastWeek ? Text("\(name)  \(Text.duplicateMark(theme))") : name
    }

    private var checkbox: some View {
        Button {
            guard !isPastWeek else { return }
            // Sorted checked items move in this animation, at once (`shownSubtasks`).
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                store.toggleSubtask(categoryID: categoryID, taskID: taskID, subtaskID: subtask.id)
            }
        } label: {
            Group {
                if Theme.isRetro(theme) {
                    Text(subtask.isCompleted ? "[x]" : "[ ]")
                        .font(.expandedCard(.caption1, weight: .bold, design: .monospaced))
                        .foregroundStyle(subtask.isCompleted ? Theme.dotComplete(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
                } else {
                    Circle()
                        .fill(subtask.isCompleted ? Theme.dotComplete(theme, rc: rc) : Color.clear)
                        .overlay(Circle().stroke(subtask.isCompleted ? Theme.dotComplete(theme, rc: rc) : Theme.textSecondary(theme, rc: rc), lineWidth: 1.5))
                        .frame(width: expandedCardControl(14), height: expandedCardControl(14))
                }
            }
            .modifier(PastWeekDimming(isPastWeek: isPastWeek, theme: theme))
            .touchTarget(height: Self.touchHeight)
        }
        .buttonStyle(CheckboxButtonStyle())
        .disabled(isPastWeek)
        .sensoryFeedback(.selection, trigger: subtask.isCompleted)
        .accessibilityLabel(TaskAccessibility.checkboxLabel(subtask.title, isCompleted: subtask.isCompleted))
        .accessibilityAddTraits(subtask.isCompleted ? .isSelected : [])
    }
}

// MARK: - Add Task Row (Card)

struct AddTaskRowCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let categoryID: UUID
    let store: ChecklistStore
    /// The card is in its own edit mode. The row shows nothing then (the This week only
    /// switch takes its place) but stays, so a Smart Add still working adds its task when
    /// it's done, and what's typed is added as editing starts. (Removed, it lost both.)
    var isEditing = false
    /// What Smart Add just added, or that a task just added has the name of one already in
    /// the card, said for a few seconds with Undo (`AddNoteView`). Kept by the card's task
    /// list, which shows it under that task.
    @Binding var addNote: AddNote?
    /// The task list shows the note under its task; else (a task that went into another week,
    /// or one the day strip's day hides) it's under this row.
    var noteShowsUnderTask = false

    private var theme: AppearanceMode { store.appearanceMode }
    private var rc: RetroColor { store.retroColor }

    @State private var newTitle = ""
    /// While one pass adds several lines (`submitTyped`): the task the line before made, so
    /// the next goes after it rather than on top. Nil between passes.
    @State private var lineAnchor: UUID?
    /// The card's name, which keys what's picked for its new tasks (`ChecklistStore.newTaskModes`).
    private var cardKey: String {
        (store.selectedWeek?.categories.first { $0.id == categoryID }?.name ?? categoryID.uuidString).lowercased()
    }
    /// The type picked in the picker for the task being typed (in this card's copies in other
    /// weeks too, so a page built again keeps it), back to Checkbox once it's added: kept for
    /// the tasks after it, the field said "Add List" for every new task of a card of lists (the
    /// user, 2026-11-29). The mode goes back too (`chosenMode`).
    private var newType: TaskType {
        get { store.newTaskTypes[cardKey] ?? .checkbox }
        nonmutating set { store.newTaskTypes[cardKey] = newValue }
    }
    /// The mode picked in the picker for the task being typed, kept as `newType` is and back to
    /// the default once it's added (`defaultMode`; nil). JB, 2026-12-14: "it should just say
    /// 'Add Task'": a picked mode kept for the card's next tasks (from 2026-11-29) made the
    /// field "Add Repeating Task" and the next task Repeating unasked.
    private var chosenMode: TaskMode? {
        get { store.newTaskModes[cardKey] }
        nonmutating set { store.newTaskModes[cardKey] = newValue }
    }
    /// The mode the next task gets: the one picked, else Carry Over (`defaultMode`).
    private var newMode: TaskMode { chosenMode ?? defaultMode }
    /// A new task carries over until it's done (1.2 step 5, paired with the roll-up, which
    /// shows what carried over with Drop), except in a Just this week card, where a carry-over
    /// task would turn that off: there it's One-Time.
    private var defaultMode: TaskMode { isThisWeekOnlyCard ? .oneTime : .carryOver }
    /// A day picked in the picker for the task being typed, like its date: for that task only
    /// (kept for the next one, the field said "Add Task for Next Sat" after the task had gone
    /// to next week, the user, 2026-11-15); `didPickDay` once one (or Any) was. Until then
    /// tasks get the day picked in the day strip, if any.
    @State private var newDay: Int?
    @State private var didPickDay = false
    /// The days picked in the Day row for a days task Smart Add read (its M–F, "every week
    /// night"): its plan, for that task only; `didPickPlanDays` once they were (nil: Any).
    @State private var newPlanDays: [Int]?
    @State private var didPickPlanDays = false
    /// A date picked for the task being typed (its last day): for that task only.
    @State private var newDate: DayKey?
    @State private var newDateIsWeek = false
    /// The picked date's Every Month / Every Year, for the task being typed.
    @State private var newDateRepeat: DateRepeat?
    /// Its place in the month, for Every Month on its weekday (`ParsedTask.dateRepeatWeek`).
    @State private var newDateRepeatWeek: Int?
    /// Hide Until picked in the add row's calendar (`ParsedTask.dateRepeatShows`).
    @State private var newDateRepeatShows: RepeatShows?
    /// A time picked in the options for the task being typed, and its alert (at the time
    /// unless picked otherwise; nil, none): for that task only, like its day (1.3).
    @State private var newTime: Int?
    @State private var newAlert: Int? = 0
    @State private var newAlertAt: AlertMoment?
    /// The new task's reminders switched off on Reminder's page (JB, 2026-12-15), for that task only.
    @State private var newRemindersOff = false
    @Environment(\.taskDayFilter) private var dayFilter
    @State private var showOptions = false
    /// The options are about to open on iPad, after the keyboard closes: the field losing
    /// focus meanwhile mustn't add the words (they're what the options are for).
    @State private var isOpeningOptions = false
    /// The options popup took the keyboard (iPad): it goes back to the field once the popup
    /// closes (the field folded away behind its + after a pick: the 1.2 review's 18).
    @State private var returnsKeyboardAfterOptions = false
    /// The panel's Add Task: the task is added as the panel goes, where the panel's going is
    /// handled (`onChange(of: showOptions || optionsPanelUp)`), so nothing there takes the
    /// emptied field for one left idle and closes it, the keyboard not coming back.
    @State private var addsAsPanelGoes = false
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @FocusState private var isFocused: Bool
    /// Working out a task from the typed words (Smart Add).
    @State private var isParsing = false
    @Environment(\.holdsOpenContent) private var holdsOpenContent
    /// The type or mode was chosen in the picker for the task being typed; Smart Add keeps
    /// them. Reset after each add, so a pick for one task doesn't force the next ones.
    @State private var pickedType = false
    @State private var pickedMode = false
    /// Bumped when Smart Add adds a task, for its haptic.
    @State private var smartAddCount = 0
    /// The field is open: + was tapped. Until then only a larger + shows (see `addRow`).
    @State private var isFieldOpen = false
    /// Holds the card's order while the field is in use (`ExpandedCategoryContent.freezeOrder`).
    @Environment(\.freezesTaskOrder) private var freezesTaskOrder
    @Environment(\.scenePhase) private var scenePhase
    /// What Smart Add worked out, waiting to be added (see `finishSmartAdd`).
    @State private var smartAddOutcome: SmartAddOutcome?
    /// What the plain rules read in the words as they're typed (`SmartAddReading`).
    @State private var reading = SmartAddReading.nothing
    /// The Smart Add card's playful line (`SmartAddReading.quips`): picked as a task's words
    /// begin, kept while they're typed, picked again for the next task or once the field is
    /// emptied (JB, 2026-12-15).
    @State private var quipIndex: Int?
    @State private var lastQuipIndex: Int?
    /// The options panel is up from the screen's bottom (an iPhone), the keyboard gone down
    /// meanwhile and the bar with the options button under the panel (JB, 2026-12-14, the
    /// prototype: the keyboard slides down as the panel slides up, so where it went is seen).
    @State private var optionsPanelUp = false
    /// The panel's height, as tall as the options laid out whole (`optionsPanelFit`).
    /// The add row's height, its Smart Add card included (`keepFieldAbovePanel`).
    @State private var rowHeight: CGFloat = 0
    /// A plain task's checkbox, + and type and mode button, side by side (`restReserve`).
    @State private var plainRowPartsWidth: CGFloat = 0
    @Environment(\.colorScheme) private var colorScheme
    #if DEBUG
    private static let keepsSmartAddMessage = ChecklistStore.launchesWithDemoData
    #else
    private static let keepsSmartAddMessage = false
    #endif

    struct AddNote: Equatable {
        let taskID: UUID
        /// The words it was added from.
        let text: String
        /// "Added Gym · repeating goal of 3" (Smart Add), or "“Groceries” is already in this card".
        let message: String
        /// Smart Add's note (sparkles), else a duplicate's (⧉).
        var isSmartAdd = true
        /// The card was This week only before: a repeating or carry-over task turned that
        /// off, and Undo turns it back on.
        var wasThisWeekOnly = false
        /// The week the task went into when it isn't the one viewed: a day that had gone by
        /// this week put it in next week (`ChecklistStore.placeParsedTask`).
        var nextWeek: DayKey? = nil
        /// Undo for a task added; none for one moved to its date's week (nothing to undo to).
        var canUndo = true
        let token = UUID()
    }

    private struct AddNoteTimer: Hashable {
        let token: UUID?
        let isEditing: Bool
    }

    private struct SmartAddOutcome: Equatable {
        let parsed: ParsedTask
        /// The words it was worked out from.
        let text: String
        /// Said after the summary when only the plain rules applied.
        let note: String
        /// The week it was typed in.
        let weekStart: DayKey?
        /// A written-out date in the words, kept out of what was worked out.
        var typedDate: TypedDate? = nil
        /// A date said from this week ("next Thursday", `RelativeDate`), kept out of what was
        /// worked out and given to the task at once.
        var relativeDate: RelativeDate? = nil
        /// A link in the words (`TaskLink`), kept out of what was worked out and given to the
        /// task; `typed` is then the field's text as typed, with it.
        var link: URL? = nil
        var typed: String? = nil
        let token = UUID()
    }
    /// Optional: Smart Add only shows when the parser can run on this device.
    private let parser: TaskTextParser = SmartAddParser.current
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isCardOpen) private var isCardOpen
    @Environment(\.cardGridScroll) private var gridScroll

    private var hasText: Bool { !newTitle.trimmingCharacters(in: .whitespaces).isEmpty }

    /// "Add Task", with the day a new task gets ("Add Task for Thu"); never the type or mode
    /// (JB, 2026-12-14), which the bar's options button shows once words are typed.
    private var addPlaceholder: String {
        if Theme.isRetro(theme) {
            return "new_task"
                + (addDay.map { (store.dayHasGoneBy($0) ? "_next_" : "_") + Weekday.name($0).lowercased() } ?? "")
                + (addWeekWords.map { "_" + $0.lowercased().replacingOccurrences(of: " ", with: "_") } ?? "") + ">"
        }
        // "Add Task", "Add Task for Thu"; "Add Task for Next Thu" once Thursday has gone by this
        // week, since that's where it will go (`placeParsedTask`); "Add Task · Next Week" on
        // another week. Never the type or mode picked (JB, 2026-12-14: "Add Repeating Task"
        // after a repeating task was added; the options button in the bar says those).
        return "Add Task"
            + (addDay.map { " for " + (store.dayHasGoneBy($0) ? "Next " : "") + Weekday.name($0) } ?? "")
            + (addWeekWords.map { " · " + $0 } ?? "")
    }

    /// At accessibility sizes a prompt longer than "Add Task" ("Add Task · Next Week", "Add Task
    /// for Thu") is drawn over the field on two lines, where the field's own would be cut.
    private var wrapsAddPrompt: Bool {
        dynamicTypeSize.isAccessibilitySize && (addDay != nil || addWeekWords != nil)
    }

    /// The week on screen when it isn't this week, "Next Week" or "Week of Dec 14": three of
    /// four testers typed tasks into next week without noticing the screen had gone there, by
    /// a swipe or after "Added to next week" (the dates study, 2026-11-23).
    private var addWeekWords: String? {
        guard let start = store.selectedWeek?.startDay else { return nil }
        let current = store.weekOfDate(store.currentDay)
        guard start > current else { return nil }
        if start == current.adding(days: 7) { return "Next Week" }
        return "Week of " + start.date(in: store.calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
    }

    /// The card is Just this week's: a carry-over or repeating task added there would turn that
    /// off, so a new list there stays One-Time. Elsewhere a new list is Carry Over unless a mode
    /// was picked (the user, 2026-11-16: a list is something to finish, and one
    /// set One-Time by mistake stayed behind in last week).
    private var isThisWeekOnlyCard: Bool {
        store.selectedWeek?.categories.first { $0.id == categoryID }?.isThisWeekOnly == true
    }

    /// The day the next task added gets: one picked in the picker, else the day strip's.
    private var addDay: Int? { didPickDay ? newDay : dayFilter }

    /// A date picked for the task being typed, and what it changes, shown in the picker as
    /// they'll be (`ChecklistTask.dateMode`, `dateWeekday`): a one-time task dated after this
    /// week carries over; a date in this week is its day.
    private func pickDate(_ day: DayKey?, wholeWeek: Bool, repeats: DateRepeat? = nil, week: Int? = nil) {
        newDate = day
        newDateIsWeek = day != nil && wholeWeek
        newDateRepeatShows = nil   // (a pick with this Set comes after it)
        newDateRepeat = day != nil && !wholeWeek ? repeats : nil
        newDateRepeatWeek = newDateRepeat?.hasNumber == true ? week : nil
        guard let day, let weekStart = store.selectedWeek?.startDay else { return }
        if store.remindsBeforeExpiry { TaskNotifications.shared.requestPermissionIfNeeded() }
        // Shown in the picker; adding applies the rule itself (`addParsedTask`), so it isn't
        // a picked mode: Smart Add keeps the mode it works out ("3x per week" repeats).
        // A one-time task stays one: dated after this week it goes into its date's week
        // (`placeParsedTask`); other modes don't change.
        if let weekday = ChecklistTask.dateWeekday(day, wholeWeek: wholeWeek, weekStart: weekStart, calendar: store.calendar) {
            newDay = weekday
            didPickDay = true
        } else if newMode != .repeating {
            // A later week's date is the task's day; none this week (as `setTaskDate`).
            newDay = nil
            didPickDay = false
        }
    }

    /// The placeholder in words, for VoiceOver (also in Retro).
    private var addPlaceholderSpoken: String {
        return "Add task"
            + (addDay.map { " for " + (store.dayHasGoneBy($0) ? "next " : "") + Weekday.name($0, short: false) } ?? "")
            + (addWeekWords.map { ", " + $0.lowercased() } ?? "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // In the card's edit mode it shows nothing but keeps its place: it's at the card's
            // top (1.3), and the rows under it mustn't move as editing starts (a tap meant for
            // a delete button landed on the next row). Hidden from VoiceOver then as well, by
            // `hiddenFromVoiceOver`: the open card's `accessibilityHidden(false)` undoes
            // `accessibilityHidden(true)`.
            let rowAndNote = Group {
                // Under the row, 12pt laid out over what follows (the negative padding gives them
                // back): `keepFieldAbovePanel`'s target. A marker in a background, moved by an
                // alignment guide or padding, was taken as the row itself by `scrollTo`, which
                // put the row's end on the panel's edge (2026-12-15).
                VStack(spacing: 0) {
                    // 8pt above the field, the target where the row and its Smart Add card are
                    // taller than the room above the panel (an SE): the field stays in sight.
                    Color.clear.frame(height: 8).id(panelFieldID).hiddenFromVoiceOver()
                    addRow
                        .id(rowID)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { rowHeight = $0 }
                    Color.clear.frame(height: 12).id(panelEndID).hiddenFromVoiceOver()
                }
                    .padding(.top, -8)
                    .padding(.bottom, -12)
                    // The panel's height is known once it's laid out: the row goes just above it.
                    .onChange(of: store.addRowAccessoryPanelHeight) { _, height in
                        if optionsPanelUp, height > 0 { keepFieldAbovePanel() }
                    }
                    // The keyboard's Done adds a typed task rather than leaving it in the field.
                    .onChange(of: store.keyboardDoneRequests) {
                        if isFocused { addTask(keepTyping: false) }
                    }
                    // Closing the options with nothing typed, and no keyboard, closes the field.
                    .onChange(of: showOptions || optionsPanelUp) { _, shown in
                        guard !shown else { return }
                        if addsAsPanelGoes {
                            addsAsPanelGoes = false
                            addFromOptions()
                        } else if returnsKeyboardAfterOptions {
                            returnsKeyboardAfterOptions = false
                            isFocused = true
                            caretToEnd()
                        } else {
                            closeFieldIfIdle()
                        }
                    }
                // Under the task it's about, in the task list (`noteShowsUnderTask`); here, under
                // the row, only for a task the list doesn't show.
                if let result = addNote, !noteShowsUnderTask {
                    AddNoteView(note: result, categoryID: categoryID, store: store, addNote: $addNote)
                        .transition(.opacity)
                }
            }
            if isEditing {
                rowAndNote.opacity(0).allowsHitTesting(false).hiddenFromVoiceOver()
            } else {
                rowAndNote
            }
        }
        .sensoryFeedback(.success, trigger: smartAddCount)
        .onAppear { applyDebugUIState() }
        // Editing starts: what's typed is added as it is (a sub-task's is too), as when the
        // keyboard goes. A Smart Add still working adds its own task when it's done.
        .onChange(of: isEditing) { _, editing in
            guard editing else { return }
            returnsKeyboardAfterOptions = false
            showOptions = false
            closeOptionsPanel()
            if !isParsing, newTitle.trimmingCharacters(in: .whitespaces).count > 1 {
                addTask(keepTyping: false)
            }
            isFocused = false
            isFieldOpen = false
        }
        .task(id: AddNoteTimer(token: addNote?.token, isEditing: isEditing)) {
            // With VoiceOver it stays (until the next task is added), so Undo can be reached.
            // So it does with demo data, for the App Store screenshot. In the card's edit
            // mode it's hidden: its time starts when editing ends.
            guard addNote != nil, !isEditing, !voiceOverEnabled, !Self.keepsSmartAddMessage else { return }
            // (A date found is offered on the task's own line now, `OfferedDate`: the note
            // asking about it stayed only until the next task was added.)
            // 8 seconds: at 4, Undo was gone before the user saw what Smart Add had made
            // (2026-11-15). One for a task that went into another week starts after the
            // pop-up saying so (6 s, over this note): it left 2 s to reach Undo (the
            // 2026-11-15 review).
            try? await Task.sleep(for: .seconds(addNote?.nextWeek != nil ? 14 : 8))
            guard !Task.isCancelled else { return }
            // It goes, and its place with it, the rows under it sliding up (the user,
            // 2026-12-12: the empty place it left "remains until the screen is scrolled"). From
            // 2026-12-05 it faded and kept its place, so a row couldn't move under a finger (a
            // UI test's tap meant for a goal's dot landed on its −), until the field opened or
            // closed, the next add, a scroll or a trip away.
            withAnimation(.snappy(duration: 0.25)) { addNote = nil }
        }
        // A field in a closed card never keeps the keyboard (the + opening it may finish
        // after the card closed).
        .onChange(of: isFocused) { _, focused in
            if focused && !isCardOpen { isFocused = false }
        }
        .onChange(of: smartAddOutcome) { _, outcome in
            guard let outcome else { return }
            smartAddOutcome = nil
            finishSmartAdd(outcome)
        }
        .onChange(of: handedOver?.token, initial: true) { showHandedOverNote() }
        // While typing, and while a new task's note shows, new tasks stay just under the
        // field and its note (the field is at the card's top); then they move into place.
        .onChange(of: holdsCardOrder) { _, hold in freezesTaskOrder(hold) }
        // Its card keeps it while Smart Add works, even closed: the task is added once done.
        .onChange(of: isParsing) { _, parsing in holdsOpenContent(parsing) }
        .onDisappear { if isParsing { holdsOpenContent(false) } }
        .onChange(of: noteTaskIsGone) { _, gone in
            if gone { withAnimation(.snappy(duration: 0.25)) { addNote = nil } }
        }
        // A trip away ends the note (the user, 2026-12-06: back from a task's cancel page, the
        // note was still there).
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { addNote = nil }
        }
    }

    /// The task Smart Add's note is about was deleted (in the card's edit mode, say, where
    /// the note waits to show again): the note goes with it.
    private var noteTaskIsGone: Bool {
        guard let note = addNote else { return false }
        if let week = note.nextWeek { return !store.hasTask(note.taskID, inWeekStarting: week) }
        return store.viewedTask(categoryID, note.taskID) == nil
    }

    /// The field shows once + is tapped, and stays while there's something in it, Smart Add
    /// is working on it, or its options are open.
    private var showsField: Bool {
        isFieldOpen || !newTitle.trimmingCharacters(in: .whitespaces).isEmpty || isParsing || showOptions || isOpeningOptions || optionsPanelUp
    }

    /// + opens the field quickly from where it is, then gives it the keyboard, so typing can
    /// start within about half a second. The keyboard waits for the field: bringing it up
    /// holds the main thread for a moment, and an opening that overlapped it froze, then
    /// jumped to its end.
    /// `-uiState` (Debug only, `DebugUIState`): this card's field put in the state asked for,
    /// once a launch, in the week on screen.
    private func applyDebugUIState() {
        #if DEBUG
        guard let state = DebugUIState.state, !DebugUIState.didApply,
              let card = store.selectedWeek?.categories.first(where: { $0.id == categoryID }),
              card.name == DebugUIState.cardName else { return }
        let words: String
        switch state {
        case .rest, .editingTask, .taskOptions, .taskReminder: return
        case .focused: words = ""
        case .taskOptionsFor(let typed): words = typed
        case .typing(let typed), .optionsOpen(let typed), .optionsClose(let typed), .optionsToField(let typed),
             .optionsReminder(let typed), .optionsTime(let typed): words = typed
        case .barLight(let typed, _): words = typed
        }
        DebugUIState.didApply = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            openField()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                newTitle = words
                switch state {
                case .optionsOpen, .optionsReminder, .optionsTime:
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { toggleOptions() }
                case .optionsClose:
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                        toggleOptions()
                        // Once it's up (its move takes the slowed time), down again.
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1 + 0.5 * DebugUIState.motionScale) {
                            if optionsPanelUp { toggleOptions() }
                        }
                    }
                case .barLight(let typed, let more):
                    let grow = 0.45 * DebugUIState.motionScale
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        newTitle = typed + more
                        DispatchQueue.main.asyncAfter(deadline: .now() + grow + 1.5) { newTitle = typed }
                    }
                case .taskOptionsFor:
                    // Added by Return, the keyboard put away; the new row opens its popup.
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                        DebugUIState.opensAddedTask = true
                        newTitle = words + "\n"
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { isFocused = false }
                    }
                case .optionsToField:
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                        toggleOptions()
                        // Once it's up, the field "tapped": it takes the keyboard back.
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1 + 0.5 * DebugUIState.motionScale) {
                            if optionsPanelUp { isFocused = true }
                        }
                    }
                default: break
                }
            }
        }
        #endif
    }

    private func openField() {
        TextInputHit.keepTyping()  // a field typed in hands over, the keyboard staying up
        guard !reduceMotion else {
            isFieldOpen = true
            // Next turn of the run loop: the field exists by then.
            DispatchQueue.main.async { isFocused = true }
            return
        }
        withAnimation(.easeOut(duration: 0.2)) {
            isFieldOpen = true
        } completion: {
            // Not if the card closed meanwhile: a hidden field never takes the keyboard.
            if isCardOpen { isFocused = true }
        }
    }

    /// A new list or goal takes the keyboard for its first item or its target: once it has, the
    /// field, empty, goes back to rest (JB, 2026-12-15 9:36 PM: after a list "Sci-fi" added
    /// from the options panel's Add Task, its Add Item had the keyboard and the field kept its
    /// typing look; the keyboard had been the panel's, and the add keeps the field open for the
    /// next task, so nothing closed it).
    private func restOnceHandedOver() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { closeFieldIfIdle() }
    }

    /// Empty, without the keyboard, nothing open or working on it.
    private var fieldIsIdle: Bool {
        !isFocused && !showOptions && !optionsPanelUp && !isOpeningOptions && !isParsing
            && newTitle.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// Back to the + when the field is empty and has let go of the keyboard.
    private func closeFieldIfIdle() {
        guard isFieldOpen, fieldIsIdle else { return }
        withAnimation(reduceMotion ? nil : .easeIn(duration: 0.2)) { isFieldOpen = false }
    }

    private var addRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            fieldBox
            // Kept while Smart Add works (its button dimmed), so a second quick tap lands on it.
            if showsField && hasText { readingUnderField }
        }
        // A plain task's checkbox, + and type and mode button, measured hidden: the field at
        // rest is as wide as a renamed task's field (`restReserve`).
        .background(alignment: .topLeading) {
            HStack(spacing: 0) {
                if Theme.isRetro(theme) {
                    Text("[ ]").font(.expandedCard(.subheadline, weight: .bold, design: .monospaced))
                } else {
                    Color.clear.frame(width: expandedCardControl(18))
                }
                Color.clear.frame(width: expandedCardControl(36))
                TaskOptionsLabel(type: .checkbox, mode: .carryOver, theme: theme, rc: rc)
            }
                .fixedSize()
                .hidden()
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { plainRowPartsWidth = $0 }
                .accessibilityHidden(true)
        }
    }

    /// The field's box, one at rest and while typing (JB, 2026-12-15): the inline edit field's
    /// look (a task's name being renamed: `cardField`'s fill and corners, 8pt of room beside its
    /// words and 4 above and below, its text size), always as tall as that field is while it
    /// has the keyboard, so tapping in doesn't change its height (it halved, 2026-12-14); its
    /// left edge on the task rows' checkboxes below it (only the + was in line with them). At
    /// rest it's as wide as a plain task's renamed field (`restReserve`); while typing it
    /// takes the row's whole width, its right edge in line
    /// with the rows' type and mode buttons, for the words. The words cross-fade inside it.
    /// At rest a tap anywhere on it opens the field; VoiceOver hears it as the "Add task"
    /// button (UI tests tap it, `app.addTaskField`).
    private var fieldBox: some View {
        AddFieldWidth(reserve: showsField ? 0 : restReserve) {
            ZStack(alignment: .leading) {
                if showsField {
                    field
                        // Fades in over the words at rest (it was a wipe from a + beside it). Not
                        // a `matchedGeometryEffect` grow: with one, a goal field's number pad later
                        // left the keyboard's safe area short, and the round Done sat on its 3 key
                        // (GoalUITests.testTimeGoalStepsAndKeyboardDone, 2026-12-14).
                        .transition(.opacity)
                } else {
                    restLabel
                        .transition(.opacity)
                }
            }
            .frame(minHeight: Self.fieldLineHeight(retro: Theme.isRetro(theme)), alignment: .leading)
            .cardFieldBox(theme, rc: rc)
            .overlay {
                if !showsField {
                    Button(action: openField) {
                        Color.clear.contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Add task")
                    .accessibilityHint("Opens a field to type a new task")
                }
            }
        }
    }

    /// One line's height of a task's name being renamed while it has the keyboard (the rows'
    /// 16pt, `typingStep` larger): the field's height at rest and while typing.
    static func fieldLineHeight(retro: Bool) -> CGFloat {
        let size = expandedCardScaled(16) * typingScale(true)
        let font = retro ? UIFont.monospacedSystemFont(ofSize: size, weight: .regular) : UIFont.systemFont(ofSize: size)
        return ceil(font.lineHeight)
    }

    /// How much short of the row's end the field ends at rest, so it's as wide as a plain
    /// task's name being renamed (JB, 2026-12-15: "the same height/width as when tapping into an
    /// existing task field to edit"): that field takes the row less the checkbox, the + and the
    /// type and mode button, and 10pt each after the checkbox, before the spacer that follows
    /// it while renaming, and before the icons, and reaches 8pt past its words at each end;
    /// this one starts at the checkbox's left edge.
    private var restReserve: CGFloat { plainRowPartsWidth > 0 ? plainRowPartsWidth + 14 : 0 }

    /// At rest: a + in the accent and "Add Task" in secondary contrast, at the task rows' size.
    private var restLabel: some View {
        let retro = Theme.isRetro(theme)
        return HStack(alignment: wrapsAddPrompt ? .firstTextBaseline : .center, spacing: 8) {
            Image(systemName: retro ? "greaterthan" : "plus")
                .font(.expandedCard(size: 16, weight: .semibold))
                .foregroundStyle(Theme.accent(theme, rc: rc))
            Text(addPlaceholder)
                .font(.expandedCard(size: 16, design: retro ? .monospaced : .default))
                .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                .lineLimit(wrapsAddPrompt ? 2 : 1)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .accessibilityHidden(true)
    }

    /// The field, the row's whole width while typing (the ✨ and the type and mode buttons
    /// beside it are gone: Smart Add's preview is under it and the options button above the
    /// keyboard, `optionsBarButton`).
    private var field: some View {
        // Multi-line, so Return types a line break instead of ending editing: ending and
        // re-focusing dropped the keyboard and brought it back (the bottom bar flashed
        // between them). The line break adds the task; see `submitTyped`.
        TextField(wrapsAddPrompt ? "" : addPlaceholder, text: $newTitle, axis: .vertical)
            // Two lines at most at accessibility sizes, scrolling inside: four of them were
            // taller than an SE's room above the bar, the caret's line under it (the
            // 2026-12-16 review).
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? (wrapsAddPrompt && newTitle.isEmpty ? 2...2 : 1...2)
                       : (wrapsAddPrompt && newTitle.isEmpty ? 2...4 : 1...4))
            // A prompt that wraps, at accessibility sizes: the field's own was cut to
            // "Add Task ·…" beside the row's buttons (Linda, the 2026-12-01 study).
            .overlay(alignment: .topLeading) {
                if wrapsAddPrompt && newTitle.isEmpty {
                    Text(addPlaceholder)
                        .foregroundStyle(Color(uiColor: .placeholderText))
                        .lineLimit(2)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityIdentifier("Add task")
            .accessibilityLabel(addPlaceholderSpoken)
            // The rows' size, larger while it has the keyboard (`typingScale`), as a task's name
            // being renamed is, and while the options panel is up in the keyboard's place: the
            // typing goes on after it, and with the smaller words the field kept the height of
            // the lines they'd wrapped to, an empty line under them (Retro on an SE, 2026-12-15).
            .font(.expandedCard(size: 16, design: Theme.isRetro(theme) ? .monospaced : .default,
                                scale: typingScale(isFocused || optionsPanelUp)))
            .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: isFocused)
            .frame(maxWidth: .infinity, alignment: .leading)
            // Smart Add working: a spinner at the field's end.
            .overlay(alignment: .trailing) {
                if isParsing {
                    ProgressView()
                        .controlSize(.small)
                        .accessibilityLabel("Working out the task")
                }
            }
            .focused($isFocused)
            .submitLabel(.next)
            // Rotating, or another keyboard, can leave it under the keyboard.
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidChangeFrameNotification)) { _ in
                keepFieldInView()
            }
            // The keys gone under the panel: the row and its card above it, once more.
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification)) { _ in
                if optionsPanelUp { keepFieldAbovePanel() }
            }
            // An iPad window widened with the phone's panel up: the panel goes, the keys back
            // (the 2026-12-16 review: it stayed, stretched across the window); the next time
            // the options open, they're the popover.
            .onChange(of: optionsArePopover) { _, popover in
                if popover, optionsPanelUp { closeOptionsPanel() }
            }
            .onChange(of: newTitle) { old, text in
                reading = read(text)
                pickQuip(for: text)
                // Inserted text holding a line break with words after it, or two breaks: a
                // paste (or dictation), every line of it, the last too, added as typed (the
                // 2026-12-16 review). Not Return, after an autocorrection too: its break ends
                // what it inserted.
                submitTyped(text, pasted: TypedLines.pastesLines(from: old, to: text))
                // Nothing left to set options for: the keys come back.
                if !hasText, optionsPanelUp { closeOptionsPanel() }
            }
            // The word being typed, while the keyboard still holds it as marked text (an inline
            // prediction, or a language that composes): the field's text reaches SwiftUI only
            // once it's committed, so the reading follows the text view itself meanwhile, each
            // key read as it's typed (JB, 2026-12-15: on the phone nothing showed for "every thu"
            // until "thur"; the rules read "thu", and on the simulator the card came at "thu").
            .onReceive(NotificationCenter.default.publisher(for: UITextView.textDidChangeNotification)) { note in
                guard isFocused, let view = note.object as? UITextView, view.isFirstResponder,
                      view.markedTextRange != nil, let typed = Self.typedText(in: view), typed != newTitle else { return }
                reading = read(typed)
                pickQuip(for: typed)
            }
            // The bar at the screen's bottom (`AddRowAccessoryLayer`); from the start too, for a
            // field focused as it appears (a card opened, edit mode ended). Only this row's own
            // change takes it away: the other cards' rows, unfocused, leave it be.
            .onChange(of: accessoryState, initial: true) { handOverAccessory() }
            .onDisappear { withdrawAccessory() }
            .onChange(of: isFocused) { _, focused in
                if focused {
                    parser.prepare()
                    // Back in the field (a tap on it while the panel is up): the panel goes
                    // down as the keyboard comes up, the typing going on (JB, 2026-12-14).
                    if optionsPanelUp {
                        returnsKeyboardAfterOptions = false
                        optionsPanelUp = false
                        // The cards stop keeping clear of the panel now, as the keyboard comes.
                        store.addRowPanelIsUp = false
                        caretToEnd()
                    }
                } else {
                    if !showOptions, !optionsPanelUp, !isOpeningOptions, newTitle.trimmingCharacters(in: .whitespaces).count > 1 {
                        // However the keyboard went away (swiped down, another field
                        // tapped), what was typed is added, like a renamed task's name.
                        // (A single stray letter isn't.)
                        addTask(keepTyping: false)
                    }
                }
                if !focused { closeFieldIfIdle() }
            }
            // On iPad and at accessibility text sizes the options are a popover (a sheet at
            // accessibility sizes) from the field, the keyboard going first. On an iPhone they're
            // a panel in the keyboard's place (`AddRowAccessoryLayer`), the cards usable behind
            // it, so a tap in the field brings the keyboard back.
            .popover(isPresented: $showOptions) {
                optionsPicker(inPanel: false)
                    // As a sheet (an iPhone at accessibility sizes) a way back to typing, as the
                    // panel's bar has, the words and picks kept (the 2026-12-16 review: only
                    // Add Task was there; a swipe down worked, unseen).
                    .safeAreaInset(edge: .top, spacing: 0) {
                        if horizontalSizeClass != .regular { optionsSheetCancel }
                    }
            }
    }

    /// The field's text without the part of its marked text after the caret, which the keyboard
    /// shows but nobody typed (an inline prediction's rest of the word).
    private static func typedText(in view: UITextView) -> String? {
        guard let text = view.text, let marked = view.markedTextRange, let caret = view.selectedTextRange?.end else { return view.text }
        let caretAt = view.offset(from: view.beginningOfDocument, to: caret)
        let markedEnd = view.offset(from: view.beginningOfDocument, to: marked.end)
        let ns = text as NSString
        guard markedEnd > caretAt, markedEnd <= ns.length, caretAt >= 0 else { return text }
        return ns.replacingCharacters(in: NSRange(location: caretAt, length: markedEnd - caretAt), with: "")
    }

    /// Under the field: Smart Add's card whenever the rules read anything, a day alone included
    /// (JB, 2026-12-15: under "Bring garbage out Thursday" a line alone, "Add puts it on Thu",
    /// read as Smart Add not noticing), else a quiet line saying what Return adds.
    @ViewBuilder private var readingUnderField: some View {
        if reading.readsAnything {
            smartAddPreview
                // Under the bar above the keyboard there's room for the box's end: scrolled into
                // view as it comes and as it grows (on an SE, a box stacked at its narrow width
                // ran under the keyboard, 2026-12-14). An anchor 56pt under it, as the bar isn't
                // always counted.
                .background(alignment: .bottom) {
                    Color.clear.frame(height: 1)
                        .alignmentGuide(.bottom) { $0[.top] - 56 }  // laid out 56pt under the box
                        .id(previewEndID)
                }
                .onAppear { keepPreviewInView() }
                .onChange(of: previewText) { keepPreviewInView() }
                .transition(.opacity)
        } else if !newTitle.contains("\n") {
            // Plain words: a quiet line saying what Return adds (JB, 2026-12-14: with nothing
            // under "Bring garbage out" they expected Smart Add's preview). No box and no
            // sparkle, as Smart Add picked nothing.
            Text(plainPreview)
                .font(.expandedCard(.footnote, design: Theme.isRetro(theme) ? .monospaced : .default))
                .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("Plain preview")
                .transition(.opacity)
        }
    }

    /// The card's words: what was read, with its day and time (`SmartAddReading.cardText`).
    private var previewText: String {
        reading.cardText(dayHasGoneBy: store.dayHasGoneBy, calendar: store.calendar)
    }

    /// The card's words breaking only before a "·", as the date marks under a name do, never
    /// after one or inside what follows it ("Bring garbage out · one-time ·" over "on Thu" read
    /// as cut, 2026-12-15): what follows each dot is held together by no-break spaces, and the
    /// name, first, still wraps where it must.
    static func breakingBeforeDots(_ text: String) -> String {
        let parts = text.components(separatedBy: " · ")
        guard parts.count > 1 else { return text }
        let held = parts.dropFirst().map { $0.replacingOccurrences(of: " ", with: "\u{00A0}") }
        return ([parts[0]] + held).joined(separator: " ·\u{00A0}")
    }

    /// A new quip as a task's words begin; none once they're gone (added, or the field
    /// emptied), so the next task gets another.
    private func pickQuip(for text: String) {
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if quipIndex != nil { lastQuipIndex = quipIndex; quipIndex = nil }
        } else if quipIndex == nil {
            quipIndex = SmartAddReading.nextQuip(after: lastQuipIndex)
        }
    }

    /// "Checkbox · carries over until done. Return adds it this way."
    private var plainPreview: String {
        let mode: String = switch shownMode {
        case .carryOver: "carries over until done"
        case .oneTime: "this week only"
        case .repeating: "every week"
        }
        return "\(shownType.label) · \(mode). Return adds it this way."
    }

    /// The preview: what Return will add, read by the plain rules as the words are typed. Its
    /// ✨ Smart Add button is the bar's now (JB, 2026-12-15: "in the bar above the keyboard
    /// where the type/mode button is I think we should add a smart add button"), so the card
    /// only says what will be added.
    private var smartAddPreview: some View {
        let accent = Theme.accent(theme, rc: rc)
        let retro = Theme.isRetro(theme)
        let asTyped = pickedType && newType == .checkbox
        // With the options up, their Add Task adds it (it's Return's with the keyboard).
        let adds = optionsPanelUp ? "Add Task" : "Return"
        // A playful line (JB, 2026-12-15: "To keep it as typed, pick Checkbox" was too wordy);
        // VoiceOver hears what it means.
        let plain = asTyped ? "You picked Checkbox: \(adds) adds it as typed" : "\(adds) adds it this way."
        let quips = SmartAddReading.quips
        let caption = asTyped ? plain : quips[min(quipIndex ?? 0, quips.count - 1)]
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: "sparkles")
                .font(.expandedCard(.subheadline))
                .foregroundStyle(accent)
                .hiddenFromVoiceOver()
            VStack(alignment: .leading, spacing: 2) {
                Text(Self.breakingBeforeDots(previewText))
                    .font(.expandedCard(.subheadline, design: retro ? .monospaced : .default).weight(.semibold))
                    .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                    .fixedSize(horizontal: false, vertical: true)
                Text(caption)
                    .font(.expandedCard(.caption1, design: retro ? .monospaced : .default))
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    .fixedSize(horizontal: false, vertical: true)
            }
            // Said as what it is first, "Smart Add preview: Swim · repeating goal of 3, …", so it
            // isn't heard (or found by a UI test) as a task of that name.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Smart Add preview: \(previewText). \(plain)")
            .accessibilityIdentifier("Smart Add preview")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 9)
        .padding(.horizontal, 10)
        // The preview belongs to the field: a touch on it doesn't end the typing.
        .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in TextInputHit.keepTyping() })
        .background {
            if retro {
                RoundedRectangle(cornerRadius: 2).stroke(accent, lineWidth: 1.5)
            } else {
                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(accent.opacity(0.14))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(accent.opacity(0.4), lineWidth: 1))
            }
        }
    }

    /// Done, in words at the bar's right (JB, 2026-12-15; a round keyboard button floated there).
    /// With the keyboard up it adds what's typed and closes the keyboard, as the screen's own
    /// Done does for other fields. With the options panel up it's Cancel (JB, 2026-12-15: Done
    /// there added the words as typed, beside Add Task): back to typing, the words and picks
    /// kept, as a tap in the field.
    private var barDoneButton: some View {
        let retro = Theme.isRetro(theme)
        let cancels = optionsPanelUp
        return Button(action: barDone) {
            Text(cancels ? (retro ? "[CANCEL]" : "Cancel") : (retro ? "[DONE]" : "Done"))
                .font(retro ? .system(.body, design: .monospaced).weight(.semibold) : .body.weight(.semibold))
                .foregroundStyle(Theme.barText(theme, rc: rc))
                .lineLimit(1)
                .padding(.horizontal, 8)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityLabel(cancels ? "Cancel" : "Done")
        .accessibilityIdentifier(cancels ? "New task options cancel" : "keyboard.chevron.compact.down")
        .accessibilityHint(cancels ? "Back to typing, with what you picked" : "Saves what you typed and closes the keyboard")
    }

    private func barDone() {
        if optionsPanelUp {
            // Back in the field: the panel goes down as the keyboard comes (`isFocused`'s change).
            isFocused = true
        } else {
            store.keyboardDoneRequests += 1
            DispatchQueue.main.async {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
        }
    }

    /// The bar (`AddRowBar`): the type and mode button in its middle, ✨ Smart Add right of it
    /// (where Apple Intelligence is, or the rules flag), Done at its right.
    private var accessoryBar: some View {
        AddRowBar(options: AnyView(optionsBarButton), done: AnyView(barDoneButton),
                  lit: hasText && reading.readsAnything,
                  smartAdd: parser.isAvailable ? { AnyView(barSmartAddButton(words: $0)) } : nil)
    }

    /// Everything the bar and panel at the screen's bottom show, so they're handed over again
    /// when any of it changes.
    private struct AccessoryState: Equatable {
        var isUp: Bool, panelUp: Bool, hasText: Bool, readsAnything: Bool, isParsing: Bool
        var options: OptionsState, textSize: DynamicTypeSize
    }

    private var accessoryState: AccessoryState {
        AccessoryState(isUp: isFocused || optionsPanelUp, panelUp: optionsPanelUp, hasText: hasText,
                       readsAnything: reading.readsAnything, isParsing: isParsing, options: optionsState,
                       textSize: dynamicTypeSize)
    }

    /// Hands the bar, and the options panel while it's up, to the screen's bottom
    /// (`AddRowAccessoryLayer`). The panel comes and goes with the keyboard's own timing, as
    /// the keyboard goes down or comes back up in the same moment.
    private func handOverAccessory() {
        guard isFocused || optionsPanelUp else {
            withdrawAccessory()
            return
        }
        let hadPanel = store.addRowAccessory?.owner == rowID && store.addRowAccessory?.panel != nil
        var picker = optionsPicker(inPanel: true)
        picker.inPanel = true
        let screen = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first?.bounds.height ?? 800
        let content = AddRowAccessoryContent(
            owner: rowID, bar: AnyView(accessoryBar),
            panel: optionsPanelUp ? AnyView(picker.environment(\.dynamicTypeSize, dynamicTypeSize)) : nil,
            panelMaxHeight: screen * 0.72, theme: theme, rc: rc)
        if hadPanel != optionsPanelUp {
            withAnimation(KeyboardMotion.animation(reduceMotion: reduceMotion)) { store.addRowAccessory = content }
        } else {
            store.addRowAccessory = content
        }
        if !store.addRowBarIsUp { store.addRowBarIsUp = true }
        if store.addRowPanelIsUp != optionsPanelUp { store.addRowPanelIsUp = optionsPanelUp }
    }

    /// The bar and panel go, if they're this row's.
    private func withdrawAccessory() {
        guard store.addRowAccessory?.owner == rowID else { return }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) { store.addRowAccessory = nil }
        store.addRowBarIsUp = false
        store.addRowPanelIsUp = false
    }

    // MARK: Smart Add's reading and the options (the new task field, 2026-12-14)

    /// What the plain rules read in the words typed (`SmartAddReading`), worked out as they're
    /// typed: the preview, the options button's light and the options' presets.
    private func read(_ text: String) -> SmartAddReading {
        // Long pasted text, or several lines: nothing to preview.
        guard text.count <= 300 else { return .nothing }
        return SmartAddReading.read(text, today: store.currentDay, firstWeekday: store.firstWeekday, calendar: store.calendar,
                                    defaultMode: defaultMode, inThisWeekOnlyCard: isThisWeekOnlyCard)
    }

    /// Anything picked for the task being typed in the options.
    private var pickedAnything: Bool { pickedType || pickedMode || didPickDay || didPickPlanDays || newDate != nil || newTime != nil }

    /// What the options and their button show: the pick, else what the rules read, else the add
    /// row's own (the type and mode last picked, `newType`, `newMode`).
    private var shownType: TaskType { pickedType || !reading.readsAnything ? newType : reading.task.type }
    private var shownMode: TaskMode { pickedMode || !reading.readsAnything ? newMode : reading.task.mode }
    private var readDate: DayKey? { reading.readsAnything && newDate == nil ? reading.task.lastDay : nil }
    private var shownDate: DayKey? { newDate ?? readDate }
    private var shownDateIsWeek: Bool { newDate != nil ? newDateIsWeek : readDate != nil && reading.task.lastDayIsWeek }
    private var shownDateRepeat: DateRepeat? { newDate != nil ? newDateRepeat : (readDate != nil ? reading.task.dateRepeat : nil) }
    private var shownDateRepeatWeek: Int? { newDate != nil ? newDateRepeatWeek : (readDate != nil ? reading.task.dateRepeatWeek : nil) }
    private var shownDay: Int? {
        if didPickDay || !reading.readsAnything { return addDay }
        if let day = reading.task.day { return day }
        if let date = readDate, let weekStart = store.selectedWeek?.startDay,
           let weekday = ChecklistTask.dateWeekday(date, wholeWeek: reading.task.lastDayIsWeek, weekStart: weekStart, calendar: store.calendar) {
            return weekday
        }
        return addDay
    }
    private var shownTime: Int? { newTime ?? (reading.readsAnything ? reading.task.timeOfDay : nil) }
    private var shownPlanDays: [Int]? {
        Self.panelPlanDays(reading: reading, type: shownType, pickedType: pickedType,
                           pickedDays: didPickPlanDays ? .some(newPlanDays) : .none)
    }

    /// The days the Day row shows for a days task Smart Add read ("every week night" its M–F,
    /// "soccer tue thu" Tue and Thu), changed there like any pick (JB's design, 2026-12-14: the
    /// options "preset with Smart Add's picks"; 2026-12-16: they showed Any). Days picked win
    /// (`.some(nil)`: Any, no plan). Nil: no plan, the Day row picks the task's day.
    static func panelPlanDays(reading: SmartAddReading, type: TaskType, pickedType: Bool, pickedDays: [Int]??) -> [Int]? {
        guard type == .goal, !pickedType, reading.readsAnything, reading.task.goalPeriod == .day else { return nil }
        if let pickedDays { return pickedDays }
        // Every Day goal's row edits its days; an every-day one has all seven (JB, 2026-12-17).
        return reading.task.goalWeekdays ?? ((reading.task.goalDays ?? 7) >= 7 ? Array(1...7) : nil)
    }

    /// The typed task is a Day goal: its options offer no Carry Over and no date (JB, 2026-12-17).
    private var typedIsDayGoal: Bool {
        shownType == .goal && !pickedType && reading.readsAnything && reading.task.goalPeriod == .day
    }

    /// The options' line saying where its presets came from.
    private var smartAddNote: String? {
        guard reading.readsAnything, hasText else { return nil }
        return pickedAnything ? "Smart Add's picks, with your changes" : "Picked by Smart Add from your words"
    }

    /// Everything the options show, so the ones in the keyboard's space are redrawn as it changes.
    private struct OptionsState: Equatable {
        var type: TaskType, mode: TaskMode, day: Int?, date: DayKey?, dateIsWeek: Bool
        var dateRepeat: DateRepeat?, dateRepeatWeek: Int?, shows: RepeatShows?
        var time: Int?, alert: Int?, alertAt: AlertMoment?, remindersOff: Bool, note: String?, title: String
        var theme: AppearanceMode, rc: RetroColor, thisWeekOnly: Bool, planDays: [Int]?
    }

    private var optionsState: OptionsState {
        OptionsState(type: shownType, mode: shownMode, day: shownDay, date: shownDate, dateIsWeek: shownDateIsWeek,
                     dateRepeat: shownDateRepeat, dateRepeatWeek: shownDateRepeatWeek, shows: newDateRepeatShows,
                     time: shownTime, alert: newTime == nil ? (shownTime == nil ? nil : 0) : newAlert, alertAt: newTime == nil ? nil : newAlertAt,
                     remindersOff: newRemindersOff, note: smartAddNote, title: newTitle, theme: theme, rc: rc, thisWeekOnly: isThisWeekOnlyCard,
                     planDays: shownPlanDays)
    }

    /// The options for the task being typed: Type and After This Week, the day row with its
    /// calendar, Reminder and Time, the hint and Add Task, preset with what Smart Add read
    /// wherever nothing was picked.
    private func optionsPicker(inPanel: Bool) -> TaskOptionsPicker {
        TaskOptionsPicker(
            type: shownType, mode: shownMode, theme: theme, rc: rc,
            onSelectType: { type in
                newType = type
                pickedType = true
                // (A new list carries over until it's done, as every new task now does:
                // `defaultMode`.)
            },
            onSelectMode: { chosenMode = $0; pickedMode = true },
            onAdd: newTitle.trimmingCharacters(in: .whitespaces).isEmpty ? nil : {
                // The add decides where the keyboard goes.
                returnsKeyboardAfterOptions = false
                if inPanel {
                    // At once, as the panel goes (JB, 2026-12-15: a second or two passed first).
                    addsAsPanelGoes = true
                    optionsPanelUp = false
                } else {
                    showOptions = false
                    // Once the popup has closed: it hands the keyboard back to this field as
                    // it goes, and a task for another week takes the screen there, which left
                    // that keyboard up with no field to type in (the 2026-11-15 review).
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { addFromOptions() }
                }
            },
            onDone: {
                if inPanel { closeOptionsPanel() } else { showOptions = false }
            },
            isThisWeekOnlyCategory: isThisWeekOnlyCard,
            day: shownDay,
            onSelectDay: { newDay = $0; didPickDay = true },
            planDays: shownPlanDays,
            onSelectPlanDays: shownPlanDays == nil ? nil : { newPlanDays = $0; didPickPlanDays = true },
            isDayGoal: typedIsDayGoal,
            firstWeekday: store.firstWeekday,
            date: shownDate, dateIsWeek: shownDateIsWeek, dateRepeat: shownDateRepeat,
            dateRepeatWeek: shownDateRepeatWeek,
            // Picked here (the menu, or Set's question), it's the new task's; otherwise its
            // line asks once it's added, where its kind asks.
            hideUntil: ExpiryPicker.HideUntil(shows: newDateRepeatShows) { pick, _ in
                newDateRepeatShows = pick
            },
            earliestDate: store.earliestExpiry, today: store.currentDay, taskTitle: newTitle,
            weekStart: store.selectedWeek?.startDay,
            onSelectDate: { pickDate($0, wholeWeek: $1, repeats: $2, week: $3) },
            time: shownTime,
            alertMinutesBefore: optionsState.alert,
            alertAt: optionsState.alertAt,
            onSelectTime: { time, alert, custom in
                newTime = time
                newAlert = time == nil ? 0 : alert
                newAlertAt = time == nil ? nil : custom
            },
            datesRemind: store.remindsBeforeExpiry,
            remindersOff: newRemindersOff,
            onRemindersOff: { newRemindersOff = $0 },
            dayBecomesDate: true,
            // A days task Smart Add read ("soccer tues thurs 4:30pm"), the one goal with a time;
            // a goal picked is counted by the week until its editor says otherwise.
            isDaysTask: shownType == .goal && !pickedType && reading.readsAnything && reading.task.isDaysTask,
            smartAddNote: smartAddNote
        )
    }

    /// Where the options open: in the keyboard's space on an iPhone, the keys coming back as
    /// the button is tapped again; as a popover on iPad and a sheet at accessibility sizes,
    /// the keyboard going first (with it up, the popover opened above the row and partly off
    /// the screen; a sheet's Alert menu handed the keyboard back as it closed, Linda, the
    /// switcher study of 2026-12-07).
    private var optionsSheetCancel: some View {
        let retro = Theme.isRetro(theme)
        return HStack {
            Button { showOptions = false } label: {
                Text(retro ? "[CANCEL]" : "Cancel")
                    .font(retro ? .system(.body, design: .monospaced).weight(.semibold) : .body.weight(.semibold))
                    .foregroundStyle(Theme.barText(theme, rc: rc))
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Cancel")
            .accessibilityHint("Back to typing, with what you picked")
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var optionsArePopover: Bool { horizontalSizeClass == .regular || dynamicTypeSize.isAccessibilitySize }

    private func toggleOptions() {
        guard hasText else { return }
        if optionsPanelUp {
            closeOptionsPanel()
            return
        }
        if optionsArePopover {
            if isFocused {
                isOpeningOptions = true
                returnsKeyboardAfterOptions = true
                isFocused = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    showOptions = true
                    isOpeningOptions = false
                }
            } else {
                showOptions = true
            }
            return
        }
        // An iPhone: the keyboard goes down as the panel comes up in its place, together
        // (`handOverAccessory`).
        isOpeningOptions = true
        returnsKeyboardAfterOptions = true
        optionsPanelUp = true
        isFocused = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { isOpeningOptions = false }
    }

    /// The field stays in sight above the options panel, where a tap on it brings the keyboard
    /// back: on an SE the panel covered it (2026-12-14), and the tap reached the panel.
    private func keepFieldAbovePanel() {
        guard let gridScroll else { return }
        // After the layout that gave the cards their new bottom room (the panel's and bar's
        // heights in the grid's `safeAreaPadding`): the row's end (the field, or Smart Add's
        // card under it) 12pt above the panel, so nothing is cut in half at the panel's top
        // edge (JB's review, 2026-12-15: half a "Groceries" row showed there). As the panel
        // comes up, in the keyboard's time.
        // Where the row and its card don't fit above the panel with 12pt under them and 8pt
        // above (an SE: the field went under the header, 2026-12-15), the field goes 8pt under
        // the cards' top edge instead, the card's end under the panel.
        DispatchQueue.main.async {
            guard optionsPanelUp else { return }
            let fits = store.cardGridVisibleTop <= 0 || rowHeight + 20 <= roomAbovePanel
            withAnimation(reduceMotion ? nil : KeyboardMotion.animation(reduceMotion: false)) {
                if fits {
                    gridScroll.scrollTo(panelEndID, anchor: .bottom)
                } else {
                    gridScroll.scrollTo(panelFieldID, anchor: .top)
                }
            }
        }
    }

    /// The cards' room between the screen's header and the options panel, with it up.
    private var roomAbovePanel: CGFloat {
        let window = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
        let bottom = (window?.bounds.height ?? 0) - (window?.safeAreaInsets.bottom ?? 0)
        let panelTop = bottom - store.addRowAccessoryBarHeight - store.addRowAccessoryPanelHeight
        return panelTop - store.cardGridVisibleTop
    }

    /// Back from the options, typing goes on at the words' end (the field took the keyboard
    /// back with its caret at the start, and " now" went before the words, 2026-12-14).
    private func caretToEnd() {
        DispatchQueue.main.async {
            guard let field = TextInputHit.typingField() as? UITextView else { return }
            let end = field.endOfDocument
            field.selectedTextRange = field.textRange(from: end, to: end)
        }
    }

    /// The panel down, the keyboard back.
    private func closeOptionsPanel() {
        guard optionsPanelUp else { return }
        optionsPanelUp = false
    }

    /// The options' Add Task: what the card under the field says, with the options' picks, at
    /// once (`smartAdd(rulesOnly:)`: the rules' reading, no model to wait for), when the rules
    /// read anything, unless Checkbox was picked; else the words as typed, with the picks. JB,
    /// 2026-12-15: a second or two passed before the task came, and "Take out garbage on
    /// Thursday" with Friday picked was added named so, on Friday.
    private func addFromOptions() {
        let line = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !line.isEmpty, !isParsing else { return }
        if !line.contains("\n"),
           SmartAddReading.returnRunsSmartAdd(read(line), typed: line, pickedType: pickedType ? newType : nil) {
            newTitle = line
            smartAdd(rulesOnly: true)  // the keyboard back after, as Return keeps it
        } else {
            addTask(keepTyping: true)
        }
    }

    /// "Monday, December 15".
    private static func spokenDate(_ day: DayKey) -> String {
        day.date(in: Calendar.weekDates()).formatted(.dateTime.weekday(.wide).month(.wide).day().locale(.gregorian))
    }

    /// ✨ Smart Add right of the type and mode button (JB, 2026-12-15 8:50 PM; at the bar's
    /// left from 7:18 PM, in the card under the field before): the full Smart Add, the model
    /// where there is one, then the rules, the picks made in the options winning. It runs on any
    /// words typed, read by the rules or not ("Smart Add will still work before it's activated
    /// right?"): the sparkle alone, plain, before; lit and with its words once the rules read
    /// anything (`AddRowBar` decides `words`, by the room). Dimmed until something is typed.
    private func barSmartAddButton(words: Bool) -> some View {
        let accent = Theme.barText(theme, rc: rc)
        let retro = Theme.isRetro(theme)
        let lit = hasText && reading.readsAnything
        return Button(action: barSmartAdd) {
            // Its words are always there, laid out after the sparkle; without them they take no
            // room, and the bar gives the button its width (`AddRowBar`), so the capsule grows
            // over the words and shrinks back, the words fading, rather than the capsule
            // jumping to its new size.
            HStack(spacing: 0) {
                Group {
                    if isParsing {
                        ProgressView().controlSize(.mini)
                    } else {
                        Image(systemName: "sparkles")
                    }
                }
                Text(retro ? "[SMART_ADD]" : "Smart Add")
                    .padding(.leading, 3)
                    .fixedSize()
                    .frame(width: words ? nil : 0, alignment: .leading)
                    .opacity(words ? 1 : 0)
            }
            .font(retro ? .system(.subheadline, design: .monospaced).weight(.semibold) : .subheadline.weight(.semibold))
            .foregroundStyle(accent)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 11)
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            .clipped()
            .frame(minHeight: 36)
            .background {
                // Always there, so it grows with the button; seen once lit.
                Group {
                    if retro {
                        RoundedRectangle(cornerRadius: 2).strokeBorder(accent, lineWidth: 1.5)
                    } else {
                        Capsule()
                            .fill(accent.opacity(0.1))
                            .strokeBorder(accent, lineWidth: 1.5)
                    }
                }
                .opacity(lit ? 1 : 0)
            }
            .contentShape(Rectangle())
            .touchHeight()
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .disabled(!hasText || isParsing)
        .opacity(hasText ? 1 : 0.35)
        .accessibilityLabel("Smart Add")
        .accessibilityValue(lit ? "Words read" : "")
        .accessibilityHint(hasText ? "Works out the task's type, schedule, goal or list items from what you typed" : "Type a task first")
    }

    /// The bar's Smart Add: the keyboard back first if the options are up (their panel going
    /// down as it comes), then the full Smart Add, typing going on after it as after Return.
    private func barSmartAdd() {
        TextInputHit.keepTyping()
        if optionsPanelUp { isFocused = true }
        smartAdd()
    }

    /// The type and mode button in the bar above the keyboard: one button, centered, showing
    /// the type and mode the task will get (Smart Add's reading unless picked) and a ▾. Dimmed
    /// and doing nothing until something is typed (the user, 2026-12-09: "should not be able to
    /// enter into type/mode select when task is empty"); lit in the accent, with a sparkle,
    /// once the rules read anything in the words, a day alone included.
    private var optionsBarButton: some View {
        let accent = Theme.barText(theme, rc: rc)
        let active = hasText && (reading.readsAnything || optionsPanelUp)
        let retro = Theme.isRetro(theme)
        return Button {
            TextInputHit.keepTyping()
            toggleOptions()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: shownType.symbol)
                    .foregroundStyle(Theme.taskType(shownType, theme, rc: rc))
                Image(systemName: shownMode.symbol)
                    .foregroundStyle(Theme.taskMode(shownMode, theme, rc: rc))
                if reading.readsAnything && hasText {
                    Image(systemName: "sparkles")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(accent)
                }
                Image(systemName: optionsPanelUp ? "chevron.up" : "chevron.down")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
            }
            .font(.system(size: 16))
            .padding(.horizontal, 16)
            .frame(minWidth: 132, minHeight: 36)
            // One edge (JB, 2026-12-15: a glow ring inside the border looked odd): lit, a blue
            // tint with a single blue line on its edge; else a faint fill and a thin line. No
            // shadow, and nothing of the system's around it now that the bar is the app's own.
            .background {
                if retro {
                    RoundedRectangle(cornerRadius: 2)
                        .strokeBorder(active ? accent : Theme.textSecondary(theme, rc: rc), lineWidth: active ? 1.5 : 1)
                } else {
                    Capsule()
                        .fill(active ? accent.opacity(0.1) : Color.primary.opacity(0.06))
                        .strokeBorder(active ? accent : Color.primary.opacity(0.25), lineWidth: active ? 1.5 : 1)
                }
            }
            .contentShape(Capsule())
            .touchHeight()
        }
        .buttonStyle(.plain)
        // Capped as Smart Add and Done beside it are: at accessibility sizes its sparkle and
        // chevron grew past the capsule.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .disabled(!hasText)
        .opacity(hasText ? 1 : 0.35)
        .accessibilityLabel("New task options: \(shownType.label), \(shownMode.label)\(shownDateRepeat.map { ", \($0.words(on: shownDate, week: shownDateRepeatWeek))" } ?? "")")
        .accessibilityHint(hasText ? (optionsPanelUp ? "Brings the keyboard back" : "") : "Type a task first")
        .accessibilityIdentifier("New task options")
        .accessibilityRemoveTraits(.isSelected)
    }

    /// The model reads the words, then the plain rules correct what it can miss. If the
    /// model can't run or fails, the rules alone decide. Picks made in the type and mode
    /// picker are kept. The task goes into the week it was typed in; if the user moved to
    /// another week meanwhile, nothing is added and the text stays.
    /// `rulesOnly`: the plain rules alone, added at once (the options' Add Task, `addFromOptions`).
    private func smartAdd(rulesOnly: Bool = false) {
        let typed = newTitle.trimmingCharacters(in: .whitespaces)
        guard !typed.isEmpty, !isParsing else { return }
        // A link is the task's, not words to read: its numbers aren't a date or a count.
        let linked = TaskLink.split(typed)
        // Just a link, or several (a list of them): nothing to read; added as Return adds it.
        if let linked, linked.words.isEmpty || TaskLink.split(linked.words) != nil {
            addTask(keepTyping: true)
            return
        }
        // Typos corrected first, so a misspelled day is still read ("on wensday").
        let text = AppleIntelligenceTaskParser.correctingTypos(linked?.words ?? typed)
        let weekStart = store.selectedWeek?.startDay
        // A written-out date ("Exam 12/15") is kept out of what's worked out, so its numbers
        // aren't a goal's; it's offered as the task's date once added (unless one was picked).
        // With the repeat the words say ("Mom's birthday March 14" is every year; "rent on the
        // 1st of every month", 1.2 step 4), the repeat words out of what's worked out.
        // "Next Thursday", "week after next", "last Thursday of December": the task's date at
        // once (`RelativeDate`), not offered, as a day is. Dates from today on, also before a
        // later week on screen: the task then goes into its date's week (`ParsedTask.dateWeek`).
        let relativeDate = newDate == nil
            ? RelativeDate.find(in: text, today: store.currentDay, firstWeekday: store.firstWeekday, calendar: store.calendar)
                .flatMap { $0.day >= store.currentDay ? $0 : nil }
            : nil
        let typedDate = newDate == nil && relativeDate == nil
            ? TypedDate.withRepeat(TypedDate.find(in: text, earliest: store.currentDay, today: store.currentDay, calendar: store.calendar),
                                   in: text, earliest: store.currentDay, today: store.currentDay)
            : nil
        let words = relativeDate?.titleWithoutDate ?? typedDate?.titleWithoutDate ?? text
        if rulesOnly {
            // What the card under the field showed, in this tap.
            finishSmartAdd(SmartAddOutcome(parsed: SmartAddReading.rulesTask(words), text: text, note: "", weekStart: weekStart,
                                           typedDate: typedDate, relativeDate: relativeDate, link: linked?.link, typed: typed),
                           keepTyping: true)
            return
        }
        isParsing = true
        Task {
            var parsed: ParsedTask
            // Said after the summary when only the plain rules applied.
            var rulesOnlyNote = ""
            do {
                if let result = try await parser.parse(words) {
                    parsed = result
                } else {
                    parsed = TaskTextHints.refine(ParsedTask(title: words), from: words)
                    rulesOnlyNote = " · without Apple Intelligence"
                }
            } catch {
                // Apple Intelligence is on but turned these words down (or failed), or they
                // hold no real word for it to read.
                if (error as? TaskTextParserError) != .noRealWords { Self.log.error("Smart Add couldn't parse: \(error)") }
                parsed = TaskTextHints.refine(ParsedTask(title: words), from: words)
                rulesOnlyNote = " · set up from your words"
            }
            // Added from `onChange`, during SwiftUI's own update like a tap, not from this
            // task: changing the store here (inside withAnimation) made SwiftUI first redraw
            // pending views from the week as it was before the change, and a screen redrawn
            // that way missed the change, so the card showed no task under "Added …".
            smartAddOutcome = SmartAddOutcome(parsed: parsed, text: text, note: rulesOnlyNote, weekStart: weekStart,
                                              typedDate: typedDate, relativeDate: relativeDate, link: linked?.link, typed: typed)
        }
    }

    /// Adds what Smart Add worked out (see `smartAdd`). Still parsing until now, so the
    /// words can't also be added as typed meanwhile.
    /// `keepTyping`: added from the options panel, whose field has no keyboard while it's up;
    /// the keyboard comes back for the next task, as after Return.
    private func finishSmartAdd(_ outcome: SmartAddOutcome, keepTyping: Bool = false) {
        var parsed = outcome.parsed
        parsed.link = outcome.link
        // Ending a service's subscription or trial: its cancel page (`CancelLink`), from the
        // words as typed: the model's name may leave the service out, and the typo fixes can
        // take a lowercase brand for a word ("hulu").
        parsed.takeCancelPage(from: outcome.typed)
        // A date read from the words: the model read only the rest, so a plural there
        // ("Dancing lessons" of "Dancing lessons last friday of every month") isn't a list's
        // name (JB, 2026-12-16: it was added as a Carry Over list with nothing in it).
        if !pickedType, outcome.typedDate != nil || outcome.relativeDate != nil {
            parsed = TaskTextHints.noEmptyListForADate(parsed, typed: outcome.text)
        }
        if pickedMode {
            parsed.mode = newMode
            parsed.keepsMode = true
        } else if isThisWeekOnlyCard {
            // In a Just this week card the words don't set the mode, the add row does (One-Time
            // unless one was picked), so the card stays just this week's: "Meditate 10 min
            // daily" made a repeating goal there and turned it off (the 1.2 logic test's 5).
            parsed.mode = newMode
        } else if chosenMode == nil, parsed.mode == .oneTime,
                  !TaskTextHints.saysMode(outcome.text, dateRepeats: outcome.typedDate?.repeats != nil) {
            // Words that don't say a mode: the default, Carry Over, as for a task added with
            // Return (1.2 step 5). Words like "today" or "this week" still make it One-Time.
            parsed.mode = defaultMode
        }
        // A day picked in the picker wins; then the words' ("on Friday", "tomorrow"); then
        // the strip's. ("Tomorrow" needs today, so it's read here; not for a repeating task:
        // "run daily starting tomorrow" is every day.)
        // In that day's own week ("tomorrow" typed while next week shows is this week's).
        if parsed.day == nil, parsed.mode != .repeating,
           let date = TaskTextHints.relativeDate(outcome.text, today: store.currentDay, calendar: store.calendar) {
            parsed.day = store.calendar.component(.weekday, from: date.date(in: store.calendar))
            parsed.dayWeek = store.weekOfDate(date)
        }
        if didPickDay {
            parsed.day = newDay
            parsed.dayWeek = nil
        } else if parsed.day == nil {
            parsed.day = dayFilter
        }
        if let newDate {
            parsed.lastDay = newDate
            parsed.lastDayIsWeek = newDateIsWeek
            parsed.dateRepeat = newDateRepeat
            parsed.dateRepeatWeek = newDateRepeatWeek
            parsed.dateRepeatShows = newDateRepeatShows
        } else if let relative = outcome.relativeDate {
            // Its date, and it carries over until then (the add row's mode), staying in this
            // week with the date beside it, unless a mode was picked or the rest of the words
            // say one (the user, 2026-11-23: "test 2 next thursday" was gone from this week).
            parsed.lastDay = relative.day
            parsed.lastDayIsWeek = relative.isWholeWeek
            parsed.dateRepeat = relative.repeats
            // "The 2nd Thursday of the month" (its place), "the last week of the month" (the 31st).
            parsed.dateRepeatWeek = relative.repeatWeek
            parsed.dateRepeatDay = relative.repeatDay
            if !pickedMode, parsed.mode == .oneTime, !TaskTextHints.saysMode(relative.titleWithoutDate) { parsed.mode = newMode }
        } else if let found = outcome.typedDate {
            // A written date is the task's at once too (`takeTypedDate`; offered on the task's
            // line with Set Date until 2026-12-10).
            parsed.takeTypedDate(found, in: outcome.text, pickedMode: pickedMode)
        }
        // A date read from a weekday alone ("paper due friday") is a day's, as "paper friday" is (pick 7a).
        if newDate == nil, let date = parsed.lastDay, !parsed.lastDayIsWeek, parsed.dateRepeat == nil,
           TaskTextHints.datesByWeekday(outcome.text, weekday: store.calendar.component(.weekday, from: date.date(in: store.calendar))) {
            parsed.dateIsDay = true
        }
        // A date before the week on screen (typed on a later week's page): into its date's week.
        if let date = outcome.relativeDate?.day ?? outcome.typedDate?.day, let start = outcome.weekStart, date < start {
            parsed.dateWeek = store.weekOfDate(date)
        }
        // An amount's goal by when the words set it (`TaskTextHints.goalByWhen`): none, a goal
        // that carries over; a deadline, a one-time goal; another day, date or time, a one-time
        // task with the amount in its name ("Diaz 40 cupcakes Saturday 9am" was a goal of 40
        // with a step of 6: Priya, Linda and Tom, the 2026-12-01 study, and the user). A type
        // picked wins, and a mode picked stays.
        if !pickedType {
            let words = outcome.relativeDate?.titleWithoutDate ?? outcome.typedDate?.titleWithoutDate ?? outcome.text
            let setsWhen = outcome.relativeDate != nil || outcome.typedDate != nil
                || TaskTextHints.holdsDayOrDate(outcome.text, today: store.currentDay, earliest: store.currentDay,
                                                firstWeekday: store.firstWeekday, calendar: store.calendar)
                || TaskTextHints.holdsTimeOfDay(outcome.text)
            parsed = TaskTextHints.goalByWhen(parsed, text: outcome.text, words: words, setsWhen: setsWhen,
                                              datedApart: outcome.relativeDate != nil || outcome.typedDate != nil)
            if pickedMode { parsed.mode = newMode }
        }
        // Days picked in the Day row for the days task Smart Add read: its plan, the day count
        // following (Any: as many days, any of them).
        if didPickPlanDays, !pickedType, parsed.type == .goal, parsed.goalPeriod == .day {
            parsed.goalWeekdays = newPlanDays
            if let days = newPlanDays { parsed.goalDays = days.count }
        }
        if pickedType && parsed.type != newType {
            parsed.type = newType
            parsed.items = []
            parsed.goalTarget = nil
            parsed.goalStep = nil
            parsed.goalDays = nil
            // The parse took its amount or items out of the title, for a type that wasn't
            // picked: "Call 3 clients today" as a checkbox is "Call 3 clients".
            let words = outcome.typedDate?.titleWithoutDate ?? outcome.text
            parsed.title = TaskTextHints.cleanTitle(words, fallback: words)
        }
        // List picked: words in parts are its name and items, whatever the model made
        // ("Go to the zoo and harass penguins" is "Go to the zoo", "harass penguins"), the sure
        // way to a list (2026-11-15: the model made one only sometimes). Not "Name: a, b",
        // which the rules already read.
        if pickedType, newType == .list {
            let words = outcome.typedDate?.titleWithoutDate ?? outcome.text
            let parts = TaskTextHints.clauses(words)
            if parts.count >= 2, !words.contains(":") {
                parsed.type = .list
                parsed.title = parts[0].prefix(1).uppercased() + parts[0].dropFirst()
                parsed.items = Array(parts.dropFirst())
            }
        }
        // A month's weekday stays in the name: "cut hair Saturday" (`RelativeDate.named`).
        if let relative = outcome.relativeDate { parsed.title = relative.named(parsed.title) }
        // A time of day in the words is the task's (1.3 step 5): it leaves the name, and the
        // task alerts at the time.
        if let found = TaskTextHints.timeOfDayFound(outcome.text) {
            parsed.timeOfDay = found.minutes
            let named = TaskTextHints.title(parsed.title, withoutTime: found.phrase)
            if !named.isEmpty { parsed.title = named }
        }
        // A time picked in the options wins, with its alert.
        if let newTime {
            parsed.timeOfDay = newTime
            parsed.alertMinutesBefore = newAlert
            parsed.alertAt = newAlertAt
        }
        parsed.remindersOff = newRemindersOff
        // A new list carries over until it's done, unless a mode was picked or the words gave
        // one besides One-Time (see `isThisWeekOnlyCard`).
        if parsed.type == .list, parsed.mode == .oneTime, !pickedMode, !isThisWeekOnlyCard { parsed.mode = .carryOver }
        // So does a link (`ParsedTask.carryLinksOver`), here so the note says so.
        parsed.carryLinksOver(inThisWeekOnlyCard: isThisWeekOnlyCard)
        // A goal without an amount takes the keyboard for its target; a list without
        // items, for its first item. A goal with one never opens its settings (the user,
        // 2026-12-11: "When smart adding any goal, the goal settings should not open"; from
        // 2026-11-23 they opened, what was read filled in): its sliders button opens them.
        let awaitsTarget = (parsed.type == .goal && parsed.goalTarget == nil) || (parsed.type == .list && parsed.items.isEmpty)
        // A holiday stays in the name ("Thanksgiving groceries"), the words as typed if the
        // name Smart Add made left it out.
        if let found = outcome.typedDate, found.isHoliday, parsed.title.range(of: found.phrase, options: .caseInsensitive) == nil {
            parsed.title = TaskTextHints.cleanTitle(outcome.text, fallback: outcome.text)
        }
        if parsed.title.isEmpty, let found = outcome.typedDate { parsed.title = found.titleWithoutDate }
        let dated = outcome.relativeDate ?? outcome.typedDate.map {
            RelativeDate(day: $0.day, isWholeWeek: false, phrase: $0.phrase, titleWithoutDate: $0.titleWithoutDate, repeats: $0.repeats)
        }
        // Said as placed: `placingParsedTask` can change the mode (a day gone by stays here as
        // Carry Over, a deadline goal too; the 2026-12-16 review: the note said "one-time").
        var summary = Self.describe(parsed, separator: " · ") + (dated.map { " · " + Self.untilText($0) } ?? "") + outcome.note
        // One animation for the spinner going, the new row, the message under it and the
        // row's highlight, so the Add task field moves down once. (The spinner going on its
        // own shrank the row for a frame first.)
        var added: UUID?
        var nextWeek: DayKey?
        var isDuplicate = false
        var placedHasDate = false
        let wasThisWeekOnly = store.selectedWeek?.categories.first { $0.id == categoryID }?.isThisWeekOnly == true
        withAnimation(.snappy(duration: 0.2)) {
            isParsing = false
            let placed = store.placeParsedTask(parsed, categoryID: categoryID, weekStart: outcome.weekStart)
            added = placed?.id
            guard let added else { return }
            let placedTask = placed.flatMap { placed in
                store.weeks.first(where: { $0.startDay == placed.weekStart })?.categories.lazy.flatMap(\.tasks).first { $0.id == placed.id }
            }
            placedHasDate = placedTask.map { $0.expiresOn != nil && $0.remindersOff != true } ?? false
            if let mode = placedTask?.mode, mode != parsed.mode {
                parsed.mode = mode
                summary = Self.describe(parsed, separator: " · ") + (dated.map { " · " + Self.untilText($0) } ?? "") + outcome.note
            }
            // A day that had gone by this week put it in next week (`placeParsedTask`).
            nextWeek = placed.flatMap { $0.weekStart != store.selectedWeek?.startDay ? $0.weekStart : nil }
            // A goal it couldn't find an amount for takes the keyboard for its target.
            if awaitsTarget && nextWeek == nil {
                store.taskAwaitingFirstInput = added
                restOnceHandedOver()
            }
            isDuplicate = nextWeek == nil && isDuplicateInCard(added)
            if let nextWeek {
                // A pop-up says where it went, and the card keeps it a moment, counting down
                // (`store.leaving`); Show takes the screen there, to its note (`handOver`).
                addNote = nil
                // Back to this week: a day said from today ("tomorrow") while a later week showed.
                let isEarlier = outcome.weekStart.map { nextWeek < $0 } ?? false
                let earlierDate = parsed.dateWeek == nil ? nil : (outcome.relativeDate?.day ?? outcome.typedDate?.day)
                handOver(added, to: nextWeek, text: outcome.text, message: Self.handOverMessage(summary, week: nextWeek), isSmartAdd: true,
                         detail: earlierDate.map { "\($0.date(in: store.calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))) is in that week." }
                            ?? (isEarlier ? parsed.day.map { "\(Weekday.name($0, short: false)) is in this week." } ?? ""
                                : Self.handOverDetail(lastDay: parsed.lastDay, day: parsed.day, tomorrow: parsed.day == tomorrowWeekday)))
            } else {
                addNote = AddNote(taskID: added, text: outcome.text,
                                  message: "Added \(summary)" + (isDuplicate ? " · already in this card" : ""),
                                  wasThisWeekOnly: wasThisWeekOnly)
                if isCardOpen && !reduceMotion { store.highlightedTaskIDs = [added] }
            }
            // Anything typed meanwhile stays.
            if newTitle.trimmingCharacters(in: .whitespaces) == outcome.typed ?? outcome.text { newTitle = "" }
        }
        // Smart Add may have finished after the keyboard went (Done while it worked).
        if !keepTyping { closeFieldIfIdle() }
        guard added != nil else { return }
        if nextWeek != nil {
            isFocused = false
        } else if !awaitsTarget {
            if keepTyping { isFocused = true }
            keepFieldInView()
        }
        smartAddCount += 1
        newType = .checkbox
        chosenMode = nil
        pickedType = false
        pickedMode = false
        newDate = nil
        newDateIsWeek = false
        newDateRepeat = nil
        newDateRepeatWeek = nil
        newDateRepeatShows = nil
        newDay = nil
        didPickDay = false
        newPlanDays = nil
        didPickPlanDays = false
        newTime = nil
        newAlert = 0
        newAlertAt = nil
        newRemindersOff = false
        // A date asks too, its Date Reminder on (the 2026-12-16 review: since dates apply at once,
        // a typed date never asked, and its reminders were dropped), as the calendar's Set does.
        if parsed.timeOfDay != nil, parsed.alertMinutesBefore != nil || parsed.alertAt != nil, store.alertsAtTaskTimes,
           ChecklistTask.takesTime(type: parsed.type, isDaysTask: parsed.isDaysTask) {
            TaskNotifications.shared.requestPermissionIfNeeded()
        } else if placedHasDate, store.remindsBeforeExpiry {
            TaskNotifications.shared.requestPermissionIfNeeded()
        }
        let dateQuestion = dated.map { date in
            " Its date is \(Self.spokenDate(date.day))\(date.repeats.map { ", \($0.words(on: date.day, week: date.repeatWeek))" } ?? "")."
        } ?? ""
        let nextWeekSaid = nextWeek.map { week in
            outcome.weekStart.map { week < $0 } == true ? ", in this week" : ", in next week: its day has gone by this week"
        } ?? ""
        AccessibilityNotification.Announcement("Added \(Self.describe(parsed))\(nextWeekSaid)\(isDuplicate ? ", already in this card" : ""). Undo is below.\(dateQuestion)").post()
    }

    /// Tomorrow's weekday: on the week's last day, a task for it goes into next week, and is
    /// said to be for tomorrow, not for a day gone by (the 2026-11-15 review: "Call mom
    /// tomorrow" on a Sunday said Monday "had already gone by").
    private var tomorrowWeekday: Int {
        store.calendar.component(.weekday, from: store.currentDay.adding(days: 1).date(in: store.calendar))
    }

    /// A task that went into another week (its day had gone by, or its date's week): a pop-up
    /// says where, with Show (`ContentView`), while this card keeps it a moment, counting down
    /// (`store.leaving`, the user, 2026-12-08); Show takes the screen there, where that week's
    /// card shows its note with Undo (`handedOver`).
    private func handOver(_ taskID: UUID, to week: DayKey, text: String, message: String, isSmartAdd: Bool, detail: String) {
        guard let name = store.selectedWeek?.categories.first(where: { $0.id == categoryID })?.name else { return }
        store.addedElsewhere = .init(taskID: taskID, categoryName: name, weekStart: week, text: text,
                                     message: message, isSmartAdd: isSmartAdd, detail: detail)
    }

    /// The note under a task gone into another week, in that week's card: what was added and
    /// the week it's in, "Added Clean sink · one-time · Week of Nov 30". Why it went there is
    /// the pop-up's (`handOverDetail`). "· here, as Monday had gone by" read as a puzzle (the
    /// user, on the phone, 2026-11-28).
    static func handOverMessage(_ summary: String, week: DayKey, now: Date = Date(), locale: Locale = .current) -> String {
        "Added \(summary) · \(Week(startDay: week).displayTitle(now: now, locale: locale))"
    }

    /// Why a new task went into another week, for the pop-up as the screen follows it.
    private static func handOverDetail(lastDay: DayKey?, day: Int?, tomorrow: Bool) -> String {
        if lastDay != nil { return "A one-time task goes into the week of its date." }
        if tomorrow { return "Tomorrow is the first day of next week." }
        return day.map { "\(Weekday.name($0, short: false)) had already gone by this week." } ?? ""
    }

    private var holdsCardOrder: Bool {
        // The note's hold is for a note that shows (not hidden by edit mode): held while edit
        // mode hid it, a task dragged there went back to where it was (2026-12-05).
        let noteShows = addNote.map { $0.nextWeek == nil } ?? false
        return isFocused || isParsing || (noteShows && !isEditing)
    }

    /// The note handed over for this card, once its week is the one viewed.
    private var handedOver: ChecklistStore.AddedElsewhere? {
        guard let note = store.addedElsewhere, let week = store.selectedWeek, week.startDay == note.weekStart,
              week.categories.first(where: { $0.id == categoryID })?.name == note.categoryName else { return nil }
        return note
    }

    private func showHandedOverNote() {
        guard let note = handedOver else { return }
        store.addedElsewhere = nil
        withAnimation(.snappy(duration: 0.25)) {
            addNote = AddNote(taskID: note.taskID, text: note.text, message: note.message,
                              isSmartAdd: note.isSmartAdd, nextWeek: note.weekStart, canUndo: note.canUndo)
        }
        if !reduceMotion { store.highlightedTaskIDs = [note.taskID] }
        AccessibilityNotification.Announcement("\(note.message).\(note.canUndo ? " Undo is in the card." : "")").post()
    }

    /// "Run, repeating goal of 3" (VoiceOver), or with " · " for the message above the row.
    private static func describe(_ task: ParsedTask, separator: String = ", ") -> String {
        SmartAddReading.describe(task, separator: separator)
    }

    private static let log = Logger(subsystem: "com.symonym.Tasquel", category: "SmartAdd")

    /// "until Thu, Dec 3", or for a whole week "until the week of Nov 30 ends".
    private static func untilText(_ date: RelativeDate) -> String { SmartAddReading.untilText(date) }

    /// Return in the field (a line break): what's before it is added and the keyboard stays
    /// for the next task, by Smart Add when it holds a day, a date or a time, or names a list
    /// (`TaskTextHints.readsOnReturn`); Return in an empty field
    /// closes the keyboard. Pasted lines each become a task, as typed. While Smart Add is still
    /// working, nothing is added and the words stay.
    private func submitTyped(_ text: String, pasted: Bool = false) {
        guard var typed = TypedLines(text) else { return }
        if pasted { typed = typed.restAsALine }
        // One line with a day or a date in it: Smart Add reads it, as the sparkles would (the
        // user, 2026-11-23, after three of four testers pressed Return expecting it). An amount
        // with a day is a task, not a goal (`TaskTextHints.goalByWhen`). Pasted lines are still
        // added as typed.
        // A time too ("Call Mom 7pm", 1.3): it's the task's, with its alert.
        // Since the new task field (2026-12-14): whenever the rules read anything (a type, a
        // mode, a goal, list items, a repeat, a day, a date or a time; `SmartAddReading`), unless
        // Checkbox was picked: then the words as typed.
        if !pasted, typed.lines.count == 1, typed.rest.isEmpty, !isParsing, let line = typed.lines.first,
           SmartAddReading.returnRunsSmartAdd(read(line), typed: line, pickedType: pickedType ? newType : nil) {
            newTitle = line
            smartAdd()
            return
        }
        // Every finished line at once (pasted lines too). One change to the field's text, so
        // keys typed right after Return aren't lost.
        // A day or date picked is for the next task, and pasted lines are tasks added at once:
        // each gets it.
        let day = newDay, pickedDay = didPickDay, date = newDate, dateIsWeek = newDateIsWeek, dateRepeat = newDateRepeat
        let dateRepeatWeek = newDateRepeatWeek, dateRepeatShows = newDateRepeatShows
        let time = newTime, alert = newAlert, alertAt = newAlertAt, remindersOff = newRemindersOff
        // Each line after the one before it (new tasks go on top): they keep their order.
        defer { lineAnchor = nil }
        let kept = typed.lines.filter { line in
            newDay = day; didPickDay = pickedDay; newDate = date; newDateIsWeek = dateIsWeek; newDateRepeat = dateRepeat
            newDateRepeatWeek = dateRepeatWeek; newDateRepeatShows = dateRepeatShows
            newTime = time; newAlert = alert; newAlertAt = alertAt; newRemindersOff = remindersOff
            return !addTask(line, keepTyping: true)
        }
        newTitle = typed.leftover(keeping: kept)
        if typed.lines.isEmpty && typed.rest.isEmpty { isFocused = false }
    }

    /// Adds exactly what was typed, with the type and mode last picked (Smart Add reads the
    /// words: the sparkles, or Return for a day or a date in them, `submitTyped`). Return keeps the keyboard up for the next task;
    /// a new list or goal takes the keyboard for its first item or target instead.
    /// `typed`: a line already taken out of the field (Return), instead of the field's text.
    /// Returns whether a task was added.
    @discardableResult
    private func addTask(_ typed: String? = nil, keepTyping: Bool) -> Bool {
        let words = (typed ?? newTitle).trimmingCharacters(in: .whitespaces)
        guard !words.isEmpty, !isParsing else { return false }
        // A pasted link is the task's (`TaskLink`): the words around it name it, or with none
        // its address does, else its site ("Spotify") until its page's name is found. Several
        // links at once make a list, an item a link, named by the words (or their site).
        let all = TaskLink.splitAll(words)
        var task: ParsedTask
        let title: String
        if all.links.count >= 2 {
            title = all.words.isEmpty ? TaskLink.listName(all.links) : all.words
            task = ParsedTask(title: title, type: .list, mode: newMode)
            task.items = all.links.map(TaskLink.name(for:))
            task.itemLinks = all.links
        } else {
            let link = all.links.first
            title = link.map { all.words.isEmpty ? TaskLink.name(for: $0) : all.words } ?? words
            task = ParsedTask(title: title, type: newType, mode: newMode)
            task.link = link
        }
        task.day = addDay
        task.lastDay = newDate
        task.lastDayIsWeek = newDateIsWeek
        task.dateRepeat = newDateRepeat
        task.dateRepeatWeek = newDateRepeatWeek
        task.dateRepeatShows = newDateRepeatShows
        task.timeOfDay = newTime
        task.alertMinutesBefore = newAlert
        task.alertAt = newAlertAt
        task.remindersOff = newRemindersOff
        task.keepsMode = pickedMode
        // A date with no mode picked is "by then": the task carries over here until it (the
        // user's pick (a), 2026-12-09). It was One-Time, into its date's week (the far-off
        // dates rule, 2026-11-15), and gone from this one.
        // A new goal takes the keyboard for its target, an empty list for its first item.
        let awaitsInput = task.type == .goal || (task.type == .list && task.items.isEmpty)
        let wasThisWeekOnly = store.selectedWeek?.categories.first { $0.id == categoryID }?.isThisWeekOnly == true
        var added: UUID?
        var nextWeek: DayKey?
        var placedHasDate = false
        withAnimation(.snappy(duration: 0.2)) {
            let placed = store.placeParsedTask(task, categoryID: categoryID, after: lineAnchor)
            added = placed?.id
            // Dated as placed: a day picked, or the day strip's, becomes a date there.
            placedHasDate = placed.flatMap { placed in
                store.weeks.first(where: { $0.startDay == placed.weekStart })?.categories.lazy.flatMap(\.tasks).first { $0.id == placed.id }
            }.map { $0.expiresOn != nil && $0.remindersOff != true } ?? false
            if placed?.weekStart == store.selectedWeek?.startDay { lineAnchor = placed?.id }
            nextWeek = placed.flatMap { $0.weekStart != store.selectedWeek?.startDay ? $0.weekStart : nil }
            if keepTyping && awaitsInput && nextWeek == nil {
                store.taskAwaitingFirstInput = added
                restOnceHandedOver()
            }
            // A task with its name is already in the card: a note says so, with Undo. (Any
            // other note would now sit under this task instead of its own.) One that went
            // into next week says so instead.
            if let added {
                if let nextWeek {
                    // A pop-up says where it went, the card keeping it a moment (`store.leaving`);
                    // Show takes the screen there, to its note (`handOver`).
                    addNote = nil
                    handOver(added, to: nextWeek, text: title, message: Self.handOverMessage(Self.describe(task, separator: " · "), week: nextWeek),
                             isSmartAdd: false,
                             detail: Self.handOverDetail(lastDay: task.lastDay, day: task.day, tomorrow: task.day == tomorrowWeekday))
                } else {
                    addNote = isDuplicateInCard(added)
                        ? AddNote(taskID: added, text: title, message: "“\(title)” is already in this card",
                                  isSmartAdd: false, wasThisWeekOnly: wasThisWeekOnly)
                        : nil
                }
            }
        }
        // Refused (the week changed before the words landed: another iPad window, say):
        // the words stay in the field.
        guard let added else { return false }
        if addNote?.taskID == added {
            AccessibilityNotification.Announcement("\(addNote?.message ?? title). Undo is below.").post()
        }
        if typed == nil { newTitle = "" }
        newType = .checkbox
        chosenMode = nil
        pickedType = false
        pickedMode = false
        newDate = nil
        newDateIsWeek = false
        newDateRepeat = nil
        newDateRepeatWeek = nil
        newDateRepeatShows = nil
        newDay = nil
        didPickDay = false
        newPlanDays = nil
        didPickPlanDays = false
        newTime = nil
        newAlert = 0
        newAlertAt = nil
        newRemindersOff = false
        if task.timeOfDay != nil, task.alertMinutesBefore != nil || task.alertAt != nil, store.alertsAtTaskTimes {
            TaskNotifications.shared.requestPermissionIfNeeded()
        } else if placedHasDate, store.remindsBeforeExpiry {
            TaskNotifications.shared.requestPermissionIfNeeded()
        }
        // Not when it went into another week: the pop-up saying so needs the screen, so the
        // keyboard goes, while this field can still give it up.
        if nextWeek != nil {
            isFocused = false
        } else if keepTyping && !awaitsInput {
            isFocused = true
            keepFieldInView()
        }
        return true
    }

    private var rowID: String { "add-task-\(categoryID)" }
    /// 12pt under the row's end: what stays just above the options panel (`keepFieldAbovePanel`).
    private var panelEndID: String { "add-task-panel-end-\(categoryID)" }
    /// 8pt above the field (`keepFieldAbovePanel`).
    private var panelFieldID: String { "add-task-panel-field-\(categoryID)" }
    private var previewEndID: String { "add-task-preview-end-\(categoryID)" }

    /// The Smart Add preview's end in view, above the keyboard's bar; where the field
    /// and the preview are taller than the room above the bar (an SE at the largest text sizes:
    /// the field being typed in went off the top, 2026-12-15), the field 8pt under the cards' top
    /// edge instead, the preview's end under the bar.
    private func keepPreviewInView() {
        guard let gridScroll else { return }
        DispatchQueue.main.async {
            guard isFocused, !optionsPanelUp else { return }
            let fits = store.cardGridVisibleTop <= 0 || KeyboardMotion.top == nil || rowHeight + 8 <= roomAboveBar
            withAnimation(.snappy(duration: 0.2)) {
                if fits {
                    gridScroll.scrollTo(previewEndID)
                } else {
                    gridScroll.scrollTo(panelFieldID, anchor: .top)
                }
            }
        }
    }

    /// The cards' room between the screen's header and the bar on the keyboard.
    private var roomAboveBar: CGFloat {
        (KeyboardMotion.top ?? 0) - store.addRowAccessoryBarHeight - store.cardGridVisibleTop
    }

    /// Another task in the card has the name of the task just added.
    private func isDuplicateInCard(_ taskID: UUID) -> Bool {
        store.selectedWeek?.categories.first { $0.id == categoryID }?.duplicateTaskIDs.contains(taskID) == true
    }

    /// A task was just added (under the field since 1.3): if it still has the keyboard, the whole row
    /// scrolls into view, as little as it takes, or with a note, down to the note under the
    /// new task (the row is above it). (iOS keeps only the caret in view, which after a tall
    /// task, such as a goal, left the field half under the keyboard.)
    private func keepFieldInView() {
        guard let gridScroll else { return }
        // Once the new row is laid out.
        DispatchQueue.main.async {
            guard isFocused else { return }
            withAnimation(.snappy(duration: 0.25)) {
                gridScroll.scrollTo(addNote != nil ? AddNoteView.id(categoryID) : rowID)
            }
        }
    }
}

/// "✨ Added Gym · repeating goal of 3   Undo": what Smart Add worked out, so a wrong guess is
/// seen and can be taken back (the task is removed; see `undoAdd`). Or "⧉ “Groceries” is
/// already in this card   Undo", for a task added with a name the card already had. Under the
/// task it's about (`ExpandedCategoryContent`), else under the Add task row. Its time up, or
/// the app left, it goes, and its place with it. (It stays with VoiceOver: see
/// `AddTaskRowCard`'s timer.)

struct AddNoteView: View {
    let note: AddTaskRowCard.AddNote
    let categoryID: UUID
    let store: ChecklistStore
    @Binding var addNote: AddTaskRowCard.AddNote?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var theme: AppearanceMode { store.appearanceMode }
    private var rc: RetroColor { store.retroColor }

    /// For scrolling to it, wherever it is (`AddTaskRowCard.keepFieldInView`).
    static func id(_ categoryID: UUID) -> String { "add-note-\(categoryID)" }

    var body: some View {
        line
            .font(.expandedCard(.caption1, design: Theme.isRetro(theme) ? .monospaced : .default))
            .padding(.leading, 24 * expandedCardScale)
            .id(Self.id(categoryID))
    }

    private var line: some View {
        // At accessibility sizes the Undo goes under the words: beside them both broke mid-word
        // ("Adde / d W…", "Und / o": the 1.2 review's 16).
        let stacks = dynamicTypeSize.isAccessibilitySize
        let layout = stacks ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: note.nextWeek != nil ? "calendar" : note.isSmartAdd ? "sparkles" : "square.on.square")
                    .foregroundStyle(note.isSmartAdd || note.nextWeek != nil ? Theme.accent(theme, rc: rc) : Theme.duplicate(theme))
                Text(note.message)
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    .lineLimit(stacks ? nil : 2)
                    // Both lines: beside the Undo it was laid out one line tall ("is already i…").
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !stacks { Spacer(minLength: 4) }
            if note.canUndo {
                Button("Undo") {
                    TextInputHit.keepTyping()  // the next task is typed straight after
                    undoAdd()
                }
                    .buttonStyle(.plain)
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.accent(theme, rc: rc))
                    .fixedSize()
                    .touchTarget()
                    .accessibilityLabel(note.isSmartAdd ? "Undo Smart Add" : "Undo adding \(note.text)")
            }
        }
    }

    /// Takes the task back entirely: no "Deleted … · Undo" of its own, and nothing left
    /// in the field to be added again when the keyboard closes.
    private func undoAdd() {
        withAnimation(.snappy(duration: 0.2)) {
            if let week = note.nextWeek {
                store.removeAddedTask(note.taskID, inWeekStarting: week)
            } else {
                store.deleteTask(categoryID: categoryID, taskID: note.taskID, undoable: false)
            }
            if note.wasThisWeekOnly { store.setCategoryThisWeekOnly(categoryID, true) }
            addNote = nil
        }
    }
}

/// The Duplicate mark's choices (the user's ask, 2026-11-18), for a task's or an item's name:
/// a tap on the mark's link (`Text.duplicateMark`) asks Keep Both (the mark goes away for them,
/// `keepsDuplicate`) or Delete This One (with the usual Undo). VoiceOver has it as an action.
struct DuplicateOptions: ViewModifier {
    @Binding var isShown: Bool
    let isMarked: Bool
    let theme: AppearanceMode
    let title: String
    let keepBoth: () -> Void
    let delete: () -> Void

    /// Only a marked name gets them: on every row, unmarked too, the dialogs' preferences
    /// (merged up the whole screen on every update) made week swipes ~20% more work.
    @ViewBuilder
    func body(content: Content) -> some View {
        if isMarked {
            content
                .tint(Theme.duplicate(theme))
                .environment(\.openURL, OpenURLAction { url in
                    guard url == Text.duplicateLink else { return .systemAction }
                    isShown = true
                    return .handled
                })
                .accessibilityActions {
                    Button("Keep or Delete Duplicate") { isShown = true }
                }
                .confirmationDialog(title, isPresented: $isShown, titleVisibility: .visible) {
                    Button("Keep Both", action: keepBoth)
                    Button("Delete This One", role: .destructive) {
                        withAnimation(.snappy(duration: 0.2)) { delete() }
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("Keep Both takes the Duplicate mark away.")
                }
        } else {
            content
        }
    }
}

/// The goal's parts as views of their own, each drawn with the row's state and code. A view of
/// its own is a type boundary: its type is worked out apart from the row's, so neither grows
/// with the other. Nested in the row, the goal's types grew so deep that working one out
/// overflowed a phone's 1 MB main-thread stack as a card with a goal opened (a simulator has
/// 8 MB, so every test passed): 2026-11-27, and again 2026-12-01. `ViewTypeDepthTests` keeps
/// each part, and the row, under a depth a phone has room for; the small pieces inside them
/// (pills, fields, buttons) are behind an AnyView for the same reason.
private struct GoalStepsPart: View {
    let row: TaskRowCard
    var body: some View { row.goalSteps }
}

private struct GoalEditorPart: View {
    let row: TaskRowCard
    var body: some View { row.editGoalForm }
}

private struct SetGoalPart: View {
    let row: TaskRowCard
    var body: some View { row.setGoalForm }
}

/// Hide Until answered (`TaskRowCard.hideUntilAnswer`, saved by `onAnswer` during SwiftUI's own
/// update) and the row's slide before its task goes to a later week: the whole row, its items
/// and lines too, a row's width toward the trailing edge (`sign`: -1 right to left) as it fades;
/// with Reduce Motion (`slides` false) it only fades. A modifier of its own: a type boundary.
/// It also carries the row's save on the keyboard's Done (`ChecklistStore.keyboardDoneRequests`,
/// `onDone`), which was a modifier of the row's own: folded in here, the row's type stays at
/// the depth `ViewTypeDepthTests` allows a phone. And, while the goal's settings are open
/// (`goalEditorOpen`), the row's frame on the screen in `ChecklistStore.goalEditorRows`, so a
/// tap outside it closes them (`closeGoalEditor`, as Cancel).
private struct HideUntilSlide: ViewModifier {
    let doneRequests: Int
    let onDone: () -> Void
    @Binding var answer: RepeatShows?
    let isSlidingAway: Bool
    let slides: Bool
    let sign: CGFloat
    let onAnswer: (RepeatShows) -> Void
    let store: ChecklistStore
    let taskID: UUID
    let goalEditorOpen: Bool
    let closeGoalEditor: () -> Void
    @State private var token = UUID()

    func body(content: Content) -> some View {
        content
            .onChange(of: doneRequests) { onDone() }
            .onGeometryChange(for: CGRect.self) { [goalEditorOpen] proxy in
                goalEditorOpen ? proxy.frame(in: .global) : .null
            } action: { frame in
                if !frame.isNull {
                    store.goalEditorRows[taskID] = (token, frame, closeGoalEditor)
                } else if store.goalEditorRows[taskID]?.token == token {
                    store.goalEditorRows[taskID] = nil
                }
            }
            .onDisappear {
                if store.goalEditorRows[taskID]?.token == token { store.goalEditorRows[taskID] = nil }
            }
            .onChange(of: answer) { _, shows in
                guard let shows else { return }
                answer = nil
                onAnswer(shows)
            }
            .visualEffect { [isSlidingAway, slides, sign] content, proxy in
                content
                    .offset(x: isSlidingAway && slides ? sign * proxy.size.width : 0)
                    .opacity(isSlidingAway ? 0 : 1)
            }
            .allowsHitTesting(!isSlidingAway)
    }
}

extension TaskRowCard {
    /// The types worked out on their own (the parts' bodies, and the pieces behind an AnyView),
    /// for `ViewTypeDepthTests`.
    static func typeBoundaries(task: ChecklistTask, categoryID: UUID, store: ChecklistStore) -> [(String, Any.Type)] {
        let row = TaskRowCard(task: task, categoryID: categoryID, store: store, isEditing: false)
        return [("GoalStepsPart", type(of: GoalStepsPart(row: row).body)),
                ("GoalEditorPart", type(of: GoalEditorPart(row: row).body)),
                ("SetGoalPart", type(of: SetGoalPart(row: row).body)),
                ("stepsRow", type(of: row.stepsRow(hasProgress: true, canAdd: true))),
                ("goalAmountFields", type(of: row.goalAmountFieldsContent(row.$goalTargetInput, kind: .time, field: .target,
                                                                           placeholder: "", numberWidth: 90))),
                ("unitNameField", type(of: row.unitNameFieldContent)),
                ("setGoalButton", type(of: row.setGoalButtonContent)),
                ("goalNumberField", type(of: row.goalNumberFieldContent("", text: .constant(""), focus: GoalFocus(field: .target, part: .number),
                                                                         keyboard: .numberPad, width: 44))),
                ("goalUnitMenu", type(of: row.goalUnitMenuContent))]
    }
}

/// Marks the blank in a task's name where its link's button goes (`TaskRowCard.linkSpotText`).
struct LinkSpot: TextAttribute {}

extension VerticalAlignment {
    /// The middle of a name's first line: a row's checkbox and icons line up with it, rather
    /// than with the middle of a name that wraps.
    nonisolated private enum FirstLineCenter: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat { context[VerticalAlignment.center] }
    }

    static let firstLineCenter = VerticalAlignment(FirstLineCenter.self)
}


/// Lays its one view out at the leading edge, `reserve` short of the width offered (the new
/// task field at rest, JB, 2026-12-15), or at the width it needs when that's more, as at large
/// text sizes, never cut. Takes the whole width itself, so the row's line is the same.
private struct AddFieldWidth: Layout {
    var reserve: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let view = subviews.first else { return .zero }
        let full = proposal.width ?? view.sizeThatFits(.unspecified).width
        let height = view.sizeThatFits(ProposedViewSize(width: width(in: full, for: view), height: nil)).height
        return CGSize(width: full, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let view = subviews.first else { return }
        let width = width(in: bounds.width, for: view)
        view.place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(width: width, height: bounds.height))
    }

    private func width(in full: CGFloat, for view: LayoutSubview) -> CGFloat {
        guard reserve > 0 else { return full }
        let needed = view.sizeThatFits(.unspecified).width
        return min(full, max(full - reserve, needed))
    }

    func explicitAlignment(of guide: HorizontalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGFloat? { nil }
    func explicitAlignment(of guide: VerticalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGFloat? { nil }
}
