import SwiftUI

// MARK: - Design System

/// Mode-aware theme resolved per-render from the store's appearanceMode.
/// Pass the mode explicitly to each property so SwiftUI re-evaluates when the
/// observable `store.appearanceMode` changes — no stale static var.
enum Theme {
    /// One retro phosphor color at each brightness. Bright, dim, and faint are text
    /// colors and keep at least 4.5:1 contrast on a retro card; glow is only for the
    /// card shadow.
    private struct RetroPalette {
        let bright: Color
        let dim: Color
        let faint: Color
        let glow: Color

        init(_ bright: (Double, Double, Double), _ dim: (Double, Double, Double),
             _ faint: (Double, Double, Double), glow: (Double, Double, Double)) {
            self.bright = Color(red: bright.0, green: bright.1, blue: bright.2)
            self.dim = Color(red: dim.0, green: dim.1, blue: dim.2)
            self.faint = Color(red: faint.0, green: faint.1, blue: faint.2)
            self.glow = Color(red: glow.0, green: glow.1, blue: glow.2)
        }
    }

    private static func retroPalette(_ c: RetroColor) -> RetroPalette {
        switch c {
        case .green:
            RetroPalette((0.2, 1.0, 0.2), (0.15, 0.7, 0.15), (0.11, 0.57, 0.11), glow: (0.1, 0.4, 0.1))
        case .amber:
            RetroPalette((1.0, 0.75, 0.0), (0.72, 0.54, 0.0), (0.63, 0.47, 0.0), glow: (0.4, 0.3, 0.0))
        case .blue:
            RetroPalette((0.3, 0.7, 1.0), (0.25, 0.59, 0.84), (0.22, 0.52, 0.74), glow: (0.1, 0.3, 0.4))
        case .white:
            RetroPalette((0.95, 0.95, 0.95), (0.65, 0.65, 0.65), (0.49, 0.49, 0.49), glow: (0.35, 0.35, 0.35))
        case .red:
            RetroPalette((1.0, 0.43, 0.43), (0.89, 0.38, 0.38), (0.8, 0.34, 0.34), glow: (0.4, 0.1, 0.1))
        case .purple:
            RetroPalette((0.78, 0.48, 1.0), (0.69, 0.43, 0.89), (0.62, 0.38, 0.8), glow: (0.3, 0.15, 0.4))
        }
    }

    /// Retro's red for unfinished and destructive items; readable (4.5:1) on a retro card.
    private static let retroRed = Color(red: 1.0, green: 0.4, blue: 0.35)

    /// Convenience to get the color for a swatch preview
    static func retroBright(_ c: RetroColor) -> Color { retroPalette(c).bright }

    // Helpers
    static func isRetro(_ m: AppearanceMode) -> Bool { m == .retro }

    /// Retro's decorated words as VoiceOver and Voice Control should have them:
    /// "> Saved Categories" → "Saved Categories", "[TERMINAL_COLOR]" → "Terminal Color",
    /// "> RETRO" → "Retro". The prompt, brackets and underscores are only for the look.
    static func plainRetroLabel(_ text: String) -> String {
        var plain = text.trimmingCharacters(in: .whitespaces)
        if plain.hasPrefix(">") { plain.removeFirst() }
        plain = plain.trimmingCharacters(in: CharacterSet(charactersIn: " []_"))
            .replacingOccurrences(of: "_", with: " ")
        if plain == plain.uppercased(), plain.contains(where: \.isLetter) { plain = plain.capitalized }
        return plain
    }
    static func isDark(_ m: AppearanceMode) -> Bool { m == .dark }
    static func isCustomDark(_ m: AppearanceMode) -> Bool { m == .dark || m == .retro }
    static func isSeasonal(_ m: AppearanceMode) -> Bool { m == .seasonal }
    /// Lists and sheets drawn on the theme's own colors, not the system's grouped grays.
    static func hasOwnBackground(_ m: AppearanceMode) -> Bool { isCustomDark(m) || isSeasonal(m) }
    /// Today's season's colors (Seasonal appearance).
    private static var season: SeasonPalette { Season.current.palette }

    // Core backgrounds
    static func background(_ m: AppearanceMode) -> Color {
        switch m {
        case .retro: .black
        // Darker since 2026-12-12 (the user: "it's blue, but it's just a bit too light to be
        // considered dark"): 0, 0, 20 and cards 55, 55, 84.
        case .dark: Color(red: 0, green: 0, blue: 12.0/255)
        case .seasonal: season.bgBottom.color
        case .system, .light: Color(.systemBackground)
        }
    }
    /// The card fill fixed for `scheme` (Seasonal's only differs): a List row's background
    /// kept a dynamic color's light value when the sheet went dark (Settings, 2026-11-15).
    static func cardFill(_ m: AppearanceMode, scheme: ColorScheme?) -> Color {
        guard isSeasonal(m), let scheme else { return cardFill(m) }
        return season.card.color(dark: scheme == .dark)
    }

    static func cardFill(_ m: AppearanceMode) -> Color {
        switch m {
        case .retro: Color(white: 0.06)
        case .dark: Color(red: 40.0/255, green: 40.0/255, blue: 64.0/255)
        case .seasonal: season.card.color
        case .system, .light: Color(.secondarySystemGroupedBackground)
        }
    }
    /// `cardFill` as the screen itself draws it, for a sheet in a card's look (Last Week, as the
    /// week's drop-down): a sheet is drawn "elevated", where the system's grouped color is lighter
    /// in dark mode (#2C2C2E for the screen's #1C1C1E; the user, on the phone, 2026-12-12: "the bg
    /// on the 'last week' sheet still has a lighter background"). Resolved once, so it compares
    /// equal from one redraw to the next.
    static func cardFillOnScreen(_ m: AppearanceMode, dark: Bool) -> Color {
        switch m {
        case .system, .light: dark ? baseLevelCardDark : baseLevelCardLight
        default: cardFill(m)
        }
    }
    private static let baseLevelCardDark = baseLevel(.secondarySystemGroupedBackground, style: .dark)
    private static let baseLevelCardLight = baseLevel(.secondarySystemGroupedBackground, style: .light)
    private static func baseLevel(_ color: UIColor, style: UIUserInterfaceStyle) -> Color {
        Color(color.resolvedColor(with: UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceStyle: style), UITraitCollection(userInterfaceLevel: .base)])))
    }
    /// What tints the header's frost (the week's title and days, ContentView `weekHeader`): in
    /// Seasonal the season's card color, so the header is warm like the cards, not the system's
    /// gray (in dark mode the frost alone was a muddy gray over Fall's browns, the user,
    /// 2026-11-17); otherwise nothing, the plain frost. A plain color, like every Seasonal one.
    static func headerTint(_ m: AppearanceMode) -> Color {
        headerTint(m, palette: season, dark: SeasonalScheme.shared.isDark)
    }

    static func headerTint(_ m: AppearanceMode, palette: SeasonPalette, dark: Bool) -> Color {
        isSeasonal(m) ? palette.card.color(dark: dark).opacity(0.7) : .clear
    }

    static func navCapsule(_ m: AppearanceMode) -> Color {
        switch m {
        case .retro: Color(white: 0.1)
        case .dark: Color(white: 33.0/255, opacity: 0.2)
        case .seasonal: season.capsule.color
        case .system, .light: Color(.systemGray5)
        }
    }

    // Task dot colors — retro uses the phosphor bright color
    static func dotComplete(_ m: AppearanceMode, rc: RetroColor = .green) -> Color {
        isSeasonal(m) ? season.done.color : isRetro(m) ? retroPalette(rc).bright : .green
    }
    static func dotIncomplete(_ m: AppearanceMode) -> Color {
        isSeasonal(m) ? season.missed.color : isRetro(m) ? retroRed : .red
    }

    // Completion icon colors
    static func completionAll(_ m: AppearanceMode, rc: RetroColor = .green) -> Color { dotComplete(m, rc: rc) }
    static func completionPartial(_ m: AppearanceMode) -> Color { isSeasonal(m) ? season.partial.color : isRetro(m) ? .yellow : .orange }
    static func completionNone(_ m: AppearanceMode) -> Color { dotIncomplete(m) }

    /// Orange that keeps 4.5:1 on a card: deeper in light mode (system orange is about 2:1 on
    /// white; #C75E00 came to 3.7–4.2, so it's #B05300, the 2026-11-15 review).
    private static let strongOrange = Color(UIColor {
        $0.userInterfaceStyle == .dark ? .systemOrange : UIColor(red: 0xB0 / 255.0, green: 0x53 / 255.0, blue: 0, alpha: 1)
    })
    /// A pin that's on (a card's or task's in edit mode); the bright color in Retro.
    static func pinned(_ m: AppearanceMode, rc: RetroColor = .green) -> Color {
        isRetro(m) ? retroPalette(rc).bright : strongOrange
    }
    /// A task's day once it has gone by unfinished ("Tue · late"), like the Duplicate mark.
    static func late(_ m: AppearanceMode) -> Color { isRetro(m) ? .yellow : strongOrange }
    /// The Duplicate mark after a task's or item's name (Retro: yellow, like a part-done ring).
    static func duplicate(_ m: AppearanceMode) -> Color { isRetro(m) ? .yellow : strongOrange }
    /// An expiring task's ring (the days gone by) and its clock in a card's edit mode: green,
    /// deeper in light mode so it keeps 4:1 on a card.
    /// The same green as small text (today's date on its pill, "Today", a task's date): in
    /// Seasonal the season's deeper `doneText`, which keeps 4.5:1 where `done` didn't.
    static func expirySetText(_ m: AppearanceMode, rc: RetroColor = .green) -> Color {
        isSeasonal(m) ? season.doneText.color : expirySet(m, rc: rc)
    }

    static func expirySet(_ m: AppearanceMode, rc: RetroColor = .green) -> Color {
        if isSeasonal(m) { return season.done.color }
        return isRetro(m) ? retroPalette(rc).bright
            : Color(UIColor { $0.userInterfaceStyle == .dark ? .systemGreen : UIColor(red: 0.12, green: 0.52, blue: 0.2, alpha: 1) })
    }

    // Accent
    static func accent(_ m: AppearanceMode, rc: RetroColor = .green) -> Color {
        isSeasonal(m) ? season.accent.color : isRetro(m) ? retroPalette(rc).bright : .blue
    }
    /// A link's button (its icon and ring, `LinkBadge`) and the link's other marks: Retro's
    /// purple in every theme and Retro color, so a link reads as one (the user, 2026-11-20).
    /// Its bright shade on dark cards; on light ones its dim shade, 3.4:1 on white (the
    /// bright one is 2.7:1, under the 3:1 a control's outline needs).
    static func link(_ m: AppearanceMode) -> Color {
        switch m {
        case .retro, .dark: linkPurple(dark: true)
        case .seasonal: linkPurple(dark: SeasonalScheme.shared.isDark)
        case .system, .light: linkFollowingScheme
        }
    }
    static func linkPurple(dark: Bool) -> Color { dark ? retroPalette(.purple).bright : retroPalette(.purple).dim }
    /// Made once, so it compares equal from one redraw to the next.
    private static let linkFollowingScheme: Color = {
        let light = UIColor(linkPurple(dark: false)), dark = UIColor(linkPurple(dark: true))
        return Color(UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }()
    /// A past day's date on its day pill (blue since 2026-11-15; today's is green): the
    /// accent, but a deeper blue in light mode (System, Light), where the system blue is about
    /// 4:1 on the frosted header and small bold text needs 4.5:1 (review finding 22). The
    /// pill's outline stays the accent.
    static func pastDayDate(_ m: AppearanceMode, rc: RetroColor = .green) -> Color {
        switch m {
        case .system, .light: Color(UIColor { $0.userInterfaceStyle == .dark ? .systemBlue : pastDayDateLight })
        case .dark, .retro: accent(m, rc: rc)
        case .seasonal: season.pastDay.color
        }
    }
    /// Words in the accent on the new task field's bar (Done, ✨ Smart Add): the system blue was
    /// 2.6:1 on the bar's gray in light mode, 2.1:1 on the lit capsule (the 2026-12-16 review).
    /// In light mode the deeper blue small words already take, in dark mode a lighter blue;
    /// Seasonal its past day's tone, made for words; Retro its bright color.
    static func barText(_ m: AppearanceMode, rc: RetroColor = .green) -> Color {
        switch m {
        case .system, .light: barTextFollowingScheme
        case .dark: Color(barTextDark)
        case .retro: accent(m, rc: rc)
        case .seasonal: season.pastDay.color
        }
    }
    /// #5AA9FF: about 7:1 on the dark keyboard's bar.
    static let barTextDark = UIColor(red: 0x5A / 255.0, green: 0xA9 / 255.0, blue: 1, alpha: 1)
    /// Made once, so it compares equal from one redraw to the next.
    private static let barTextFollowingScheme = Color(UIColor { $0.userInterfaceStyle == .dark ? barTextDark : barTextLight })
    /// #004BB3: the light keyboard's bar is gray, not white (#0060DF measured 4.1:1 on it, and
    /// 3.6:1 on lit Smart Add's tint: the accessibility reviewer's test, 2026-12-17); about 5.5:1
    /// and 5:1 there.
    static let barTextLight = UIColor(red: 0, green: 0x4B / 255.0, blue: 0xB3 / 255.0, alpha: 1)
    /// #0060DF: 5.6:1 on white.
    static let pastDayDateLight = UIColor(red: 0, green: 0x60 / 255.0, blue: 0xDF / 255.0, alpha: 1)
    /// Words and icons on a filled accent (a button, a picked day): dark where the accent is
    /// light (Retro, Seasonal at night), else white.
    static func onAccent(_ m: AppearanceMode) -> Color {
        isSeasonal(m) ? season.onAccent.color : isRetro(m) ? .black : .white
    }
    /// Each task type and mode has its own color; retro keeps its single phosphor color.
    static func taskType(_ type: TaskType, _ m: AppearanceMode, rc: RetroColor = .green) -> Color {
        if isRetro(m) { return retroPalette(rc).bright }
        if isSeasonal(m) {
            switch type {
            case .checkbox: return season.checkbox.color
            case .goal: return season.goal.color
            case .list: return season.list.color
            }
        }
        switch type {
        case .checkbox: return .blue
        case .goal: return .purple
        case .list: return .pink
        }
    }

    static func taskMode(_ mode: TaskMode, _ m: AppearanceMode, rc: RetroColor = .green) -> Color {
        if isRetro(m) { return retroPalette(rc).bright }
        if isSeasonal(m) {
            switch mode {
            case .oneTime: return season.oneTime.color
            case .carryOver: return season.carry.color
            case .repeating: return season.repeating.color
            }
        }
        switch mode {
        case .oneTime: return .gray
        case .carryOver: return .orange
        case .repeating: return .teal
        }
    }

    /// Delete's red: the trash, delete badges, "name taken". Retro's red, the season's (its
    /// unfinished red) in Seasonal, else the system's (the review's B10: one red, the theme's).
    static func destructive(_ m: AppearanceMode) -> Color {
        isSeasonal(m) ? season.missed.color : isRetro(m) ? retroRed : .red
    }

    // Text
    static func textPrimary(_ m: AppearanceMode, rc: RetroColor = .green) -> Color {
        switch m {
        case .retro: retroPalette(rc).bright
        case .dark: .white
        case .seasonal: season.text1.color
        case .system, .light: Color(.label)
        }
    }
    static func textSecondary(_ m: AppearanceMode, rc: RetroColor = .green) -> Color {
        switch m {
        case .retro: retroPalette(rc).dim
        case .dark: .white.opacity(0.6)
        case .seasonal: season.text2.color
        case .system, .light: lightModeSecondary
        }
    }
    static func textTertiary(_ m: AppearanceMode, rc: RetroColor = .green) -> Color {
        switch m {
        case .retro: retroPalette(rc).faint
        case .dark: .white.opacity(0.35)
        case .seasonal: season.text3.color
        case .system, .light: lightModeTertiary
        }
    }
    /// The System and Light looks' second and third text grays: the system's in dark mode,
    /// darker in light mode (the user, 2026-12-12: "Text on light needs more contrast"; the
    /// system's second gray is 3.4:1 on white, under the 4.5:1 text needs, now 6.4:1, and its
    /// third 1.7:1, now 2.7:1). Made once, so they compare equal from one redraw to the next.
    private static let lightModeSecondary = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor.secondaryLabel.resolvedColor(with: traits)
            : UIColor(red: 95.0/255, green: 95.0/255, blue: 100.0/255, alpha: 1)
    })
    private static let lightModeTertiary = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor.tertiaryLabel.resolvedColor(with: traits)
            : UIColor(red: 150.0/255, green: 150.0/255, blue: 156.0/255, alpha: 1)
    })

    // Card
    static func cardCornerRadius(_ m: AppearanceMode) -> CGFloat { isRetro(m) ? 2 : 12 }
    static func cardShadow(_ m: AppearanceMode, rc: RetroColor = .green) -> Color {
        switch m {
        case .retro: retroPalette(rc).glow.opacity(0.3)
        case .dark: .black.opacity(0.3)
        case .seasonal: season.shadowColor
        case .system, .light: .black.opacity(0.08)
        }
    }
    static func cardBorder(_ m: AppearanceMode, rc: RetroColor = .green) -> Color {
        isSeasonal(m) ? season.border.color : isRetro(m) ? retroPalette(rc).dim : .clear
    }
    static func cardBorderWidth(_ m: AppearanceMode) -> CGFloat { isRetro(m) || isSeasonal(m) ? 1 : 0 }

    // Font
    static func bodyFont(_ m: AppearanceMode) -> Font { isRetro(m) ? .system(.subheadline, design: .monospaced) : .subheadline }
    static func captionFont(_ m: AppearanceMode) -> Font { isRetro(m) ? .system(.caption, design: .monospaced) : .caption }
}

// MARK: - Light and Dark Backdrops

/// The Light and Dark themes' backgrounds: a soft shade from top to bottom, like light falling
/// on a sheet of printer paper (the user, 2026-12-12: "More texture for light and dark", then,
/// of a fine grain over it, "Lose the grain on dark and light. going for a printer-paper feel,
/// not concrete"; flat white and flat navy before). Two fixed colors, drawn once.
struct PaperBackdrop: View {
    let dark: Bool

    var body: some View {
        LinearGradient(colors: dark ? Self.darkShade : Self.lightShade, startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private static let lightShade = [Color(red: 0.973, green: 0.973, blue: 0.980), Color(red: 0.918, green: 0.922, blue: 0.937)]
    private static let darkShade = [Color(red: 14.0/255, green: 14.0/255, blue: 40.0/255), Color(red: 0, green: 0, blue: 8.0/255)]
}

// MARK: - Scanline Overlay (Retro)

struct ScanlineOverlay: View {
    var body: some View {
        Canvas { context, size in
            for y in stride(from: 0, to: size.height, by: 3) {
                let rect = CGRect(x: 0, y: y, width: size.width, height: 1)
                context.fill(Path(rect), with: .color(.black.opacity(0.15)))
            }
        }
    }
}

// MARK: - Card Text Fields

extension View {
    /// The look of every text field in a card: a soft fill with slightly rounded corners; in
    /// Retro, square brackets at its ends, like an input box in an old DOS dialog (with the
    /// DOS cursor, `RetroCaret`). With `outset`, the fill reaches beyond the text instead of
    /// padding it, so swapping a name for its field doesn't move the words.
    @ViewBuilder
    func cardField(_ theme: AppearanceMode, rc: RetroColor, outset: Bool = false) -> some View {
        let frame = FieldFrame(theme: theme, rc: rc)
        let field = Group {
            if outset {
                background { frame.padding(.horizontal, -8).padding(.vertical, -4) }
            } else {
                textFieldStyle(.plain)
                    .padding(.horizontal, 8).padding(.vertical, 5)
                    .background { frame }
            }
        }
        if Theme.isRetro(theme) {
            field.tint(Theme.textPrimary(theme, rc: rc))  // the cursor, Retro's color
        } else {
            field
        }
    }
}

extension View {
    /// `cardField(outset: true)`'s look in the layout: the same fill, corners and room around
    /// the words (8 points beside them, 4 above and below), padding them rather than reaching
    /// past them, so its edge is where the view's is: the new task field's box, its left edge
    /// on the task rows' checkboxes (JB, 2026-12-15).
    @ViewBuilder
    func cardFieldBox(_ theme: AppearanceMode, rc: RetroColor) -> some View {
        let box = textFieldStyle(.plain)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background { FieldFrame(theme: theme, rc: rc) }
        if Theme.isRetro(theme) {
            box.tint(Theme.textPrimary(theme, rc: rc))  // the cursor, Retro's color
        } else {
            box
        }
    }
}

/// A card field's frame (`cardField`): a soft fill, or Retro's brackets.
private struct FieldFrame: View {
    let theme: AppearanceMode
    let rc: RetroColor

    var body: some View {
        if Theme.isRetro(theme) {
            DOSFieldBrackets()
                .stroke(Theme.textSecondary(theme, rc: rc), style: StrokeStyle(lineWidth: 1.5, lineCap: .square))
        } else {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Theme.textTertiary(theme, rc: rc).opacity(0.2))
        }
    }
}

/// `[` at a field's leading end and `]` at its trailing end, the full height.
struct DOSFieldBrackets: Shape {
    var serif: CGFloat = 5

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: 0.75, dy: 0.75)  // half the stroke, so it stays inside
        var path = Path()
        path.addLines([CGPoint(x: r.minX + serif, y: r.minY), CGPoint(x: r.minX, y: r.minY),
                       CGPoint(x: r.minX, y: r.maxY), CGPoint(x: r.minX + serif, y: r.maxY)])
        path.addLines([CGPoint(x: r.maxX - serif, y: r.minY), CGPoint(x: r.maxX, y: r.minY),
                       CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.maxX - serif, y: r.maxY)])
        return path
    }
}

// MARK: - Sheet Done Button

/// A sheet's Done button: a checkmark in a plain glass circle, still read as "Done".
/// A text button gets squeezed into a small circle on iOS 26.6 when Button Shapes is on.
/// Every sheet that just closes has it (the consistency review's B1, 2026-12-04: the calendar
/// had "Done", Retro four versions); in Retro the one form, [DONE] in the accent, no glass
/// (`SheetDoneItem` hides the toolbar's).
struct SheetDoneButton: View {
    var theme: AppearanceMode = .system
    var rc: RetroColor = .green
    let action: () -> Void

    var body: some View {
        if Theme.isRetro(theme) {
            Button(action: action) {
                Text("[DONE]")
                    .font(.system(.subheadline, design: .monospaced).bold())
                    .foregroundStyle(Theme.accent(theme, rc: rc))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Done")
        } else {
            Button("Done", systemImage: "checkmark", action: action)
                .labelStyle(.iconOnly)
                .accessibilityRemoveTraits(.isSelected)  // a checkmark icon reads as "selected"
        }
    }
}

/// A sheet's close at its top trailing corner (`SheetDoneButton`): the ✓ in glass, or Retro's
/// [DONE] alone, without the glass behind it.
struct SheetDoneItem: ToolbarContent {
    let theme: AppearanceMode
    let rc: RetroColor
    /// What VoiceOver hears ("Close" where "Done" is also a group's name).
    var label = "Done"
    let action: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            SheetDoneButton(theme: theme, rc: rc, action: action).accessibilityLabel(label)
        }
        .sharedBackgroundVisibility(Theme.isRetro(theme) ? .hidden : .automatic)
    }
}

extension View {
    /// A sheet's title, inline: the system's, semibold; in Retro the prompt, the name in capitals
    /// and the cursor ("> LAST_WEEK_"), monospaced in the bright phosphor, as the main header
    /// is (the review's B6 and C1: Retro's titles were white and proportional, some with the
    /// cursor and some without). VoiceOver hears the plain name.
    /// `retro`: a shorter name for Retro's capitals ("Help" for "How to Use Tasquel").
    func sheetTitle(_ title: String, retro: String? = nil, theme: AppearanceMode, rc: RetroColor) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if Theme.isRetro(theme) {
                    ToolbarItem(placement: .principal) {
                        Text(Theme.retroTitle(retro ?? title))
                            .font(.system(.headline, design: .monospaced).bold())
                            .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .accessibilityLabel(title)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
            }
    }
}

extension Theme {
    /// "Last Week" → "> LAST_WEEK_": Retro's title, as the main header's "> Week of Nov 30_".
    static func retroTitle(_ title: String) -> String {
        "> " + title.uppercased().replacingOccurrences(of: " ", with: "_") + "_"
    }

    /// Retro's words for a button: "Add Task" → "[ADD_TASK]".
    static func retroButton(_ title: String) -> String {
        "[" + title.uppercased().replacingOccurrences(of: " ", with: "_") + "]"
    }

    /// The words on the destructive red (the trash): white, and in Retro black, as on every
    /// filled Retro button (white on Retro's red was under 3:1).
    static func onDestructive(_ m: AppearanceMode) -> Color {
        isSeasonal(m) ? season.onAccent.color : isRetro(m) ? .black : .white
    }
}

// MARK: - Buttons

/// The one main action of a popup or sheet (Done, Add Task, Set, Go, Save Goal, Next,
/// Continue): filled in the accent, its words in `onAccent`; in Retro the words in brackets,
/// outlined in the accent (on the bright accent a fill's words vanished). The review's B2,
/// 2026-12-04: five styles before, from a filled Done to Cancel and Set as plain words.
struct PrimaryButton: View {
    let title: String
    let theme: AppearanceMode
    let rc: RetroColor
    /// Retro's shorter words ("Back" for "Back to This Week").
    var retroTitle: String? = nil
    /// The whole width (the options' Done), or just its words'.
    var fills = false
    /// Retro's smaller words, for a row it shares (the goal editor's: [SAVE_GOAL] in the
    /// headline's size stacked the row).
    var compact = false
    /// 50pt tall, a capsule in the accent: the new task options panel's Add Task, which fills
    /// the panel's width (JB, 2026-12-15: it was narrow, with room under it).
    var tall = false
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        let accent = Theme.accent(theme, rc: rc)
        Group {
            if Theme.isRetro(theme) {
                Button(action: action) {
                    Text(Theme.retroButton(retroTitle ?? title))
                        .font(compact ? .system(.footnote, design: .monospaced).bold() : .system(.headline, design: .monospaced))
                        .foregroundStyle(isEnabled ? accent : Theme.textTertiary(theme, rc: rc))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, fills ? 0 : compact ? 8 : 12)
                        .frame(maxWidth: fills ? .infinity : nil, minHeight: tall ? 50 : compact ? 34 : 44)
                        .touchHeight()
                        .overlay {
                            RoundedRectangle(cornerRadius: 2)
                                .stroke(isEnabled ? accent : Theme.textTertiary(theme, rc: rc), lineWidth: 1.5)
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else if tall {
                Button(action: action) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(isEnabled ? Theme.onAccent(theme) : Theme.textTertiary(theme, rc: rc))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 16)
                        .frame(maxWidth: fills ? .infinity : nil, minHeight: 50)
                        .background(isEnabled ? accent : Theme.textTertiary(theme, rc: rc).opacity(0.3), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            } else {
                Button(action: action) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(isEnabled ? Theme.onAccent(theme) : Theme.textTertiary(theme, rc: rc))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: fills ? .infinity : nil)
                }
                .buttonStyle(.borderedProminent)
                .tint(accent)
            }
        }
        .disabled(!isEnabled)
        .accessibilityLabel(title)
    }
}

/// Cancel beside a `PrimaryButton`: plain words in the accent ([CANCEL] in Retro).
struct CancelButton: View {
    var title = "Cancel"
    let theme: AppearanceMode
    let rc: RetroColor
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(Theme.isRetro(theme) ? Theme.retroButton(title) : title)
                .font(Theme.isRetro(theme) ? .system(.body, design: .monospaced) : .body)
                .foregroundStyle(Theme.accent(theme, rc: rc))
                .lineLimit(1)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

// MARK: - Check Dot

/// Something that can be checked off, the way a card's task is (the review's B3): a ring,
/// filled in the done color once checked, without a tick; Retro's [x] and [ ], bright when
/// checked. The drop-down, search and Last Week drew a ticked circle, Retro an [X].
struct CheckDot: View {
    let isChecked: Bool
    let theme: AppearanceMode
    let rc: RetroColor
    var size: CGFloat = 18
    var retroFont: Font = .system(.subheadline, design: .monospaced).bold()

    var body: some View {
        if Theme.isRetro(theme) {
            Text(isChecked ? "[x]" : "[ ]")
                .font(retroFont)
                .foregroundStyle(isChecked ? Theme.dotComplete(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
        } else {
            let done = Theme.dotComplete(theme, rc: rc)
            Circle()
                .fill(isChecked ? done : Color.clear)
                .overlay(Circle().stroke(isChecked ? done : Theme.textSecondary(theme, rc: rc), lineWidth: 1.5))
                .frame(width: size, height: size)
        }
    }
}


/// In Retro, a popover (the type/mode/day picker, the expiration calendar) on Retro's own
/// black rather than the system's gray glass; other themes keep the glass.
struct RetroPopoverBackground: ViewModifier {
    let theme: AppearanceMode

    func body(content: Content) -> some View {
        if Theme.isRetro(theme) {
            content.presentationBackground(Theme.background(theme))
        } else {
            content
        }
    }
}

/// A task's pop-ups (its options, its date's calendar), from inside them: kept clear of the
/// floating bottom bar (`bottomClearance`, the bar's height from the screen's bottom edge; 0
/// while the keyboard hides it). Over a row low on the screen iOS put the options down to the
/// home indicator, their Move and Done under the bar's Edit: Jordan's Done opened Edit mode
/// (the switcher study of 2026-12-12). SwiftUI's popover has no say in it, so its presentation
/// controller is told (`popoverLayoutMargins`).
struct TaskPopoverPlacement: UIViewRepresentable {
    let bottomClearance: CGFloat
    /// Above or below what it's from, never beside: only a day mark's options (`whenOnly`).
    var aboveOrBelow = false

    func makeUIView(context: Context) -> PlacementView { PlacementView() }

    func updateUIView(_ view: PlacementView, context: Context) {
        view.bottomClearance = bottomClearance
        view.aboveOrBelow = aboveOrBelow
        view.apply()
    }

    final class PlacementView: UIView {
        var bottomClearance: CGFloat = 0
        var aboveOrBelow = false

        override func didMoveToWindow() {
            super.didMoveToWindow()
            apply()
        }

        func apply() {
            guard window != nil, let popover = popoverController else { return }
            // The margins count from the safe area's edges (the bar's height from the screen's),
            // and once set they're taken as they are: the system's 10 on the sides kept, and
            // nothing more at the bottom while the keyboard is up (the bar gone).
            let safeBottom = window?.safeAreaInsets.bottom ?? 0
            let bottom = bottomClearance > 0 ? max(bottomClearance - safeBottom + 8, 0) : 0
            let margins = UIEdgeInsets(top: 0, left: 10, bottom: bottom, right: 10)
            // A day mark's: above or below it, never beside: there iOS squeezed it into the room
            // right of the mark, its calendar and time cut off at the screen's edge (once the
            // options grew a Reminder and Time row, the user's design, 2026-12-13, on a 17 Pro;
            // on an SE before that). Not for the others: held above or below, the add row's
            // options lost the height Custom… needs, Set off the screen.
            let arrows: UIPopoverArrowDirection = aboveOrBelow ? [.up, .down] : .any
            if popover.popoverLayoutMargins != margins || popover.permittedArrowDirections != arrows {
                popover.popoverLayoutMargins = margins
                popover.permittedArrowDirections = arrows
                popover.containerView?.setNeedsLayout()
            }
        }

        /// The popover this view is shown in, if it's one (at accessibility sizes it's a sheet).
        private var popoverController: UIPopoverPresentationController? {
            var responder: UIResponder? = self
            while let next = responder?.next {
                if let controller = next as? UIViewController {
                    let presented = sequence(first: controller, next: \.parent).reduce(controller) { $1 }
                    guard presented.modalPresentationStyle == .popover, presented.presentingViewController != nil else { return nil }
                    return presented.popoverPresentationController
                }
                responder = next
            }
            return nil
        }
    }
}

// MARK: - Segments

/// A two- or three-way switch (Date | Week, Week | Day, Events | Weeks): the system's
/// segmented control; in Retro the words in capitals, the picked one outlined in the accent,
/// with no grey system fill (as `GroupSlicer`; the review's C1).
struct ThemedSegments<Option: Hashable>: View {
    let options: [Option]
    @Binding var selection: Option
    let title: (Option) -> String
    let theme: AppearanceMode
    let rc: RetroColor
    var label = "Show"

    var body: some View {
        if Theme.isRetro(theme) {
            let accent = Theme.accent(theme, rc: rc)
            HStack(spacing: 2) {
                ForEach(options, id: \.self) { option in
                    let isChosen = option == selection
                    Button { selection = option } label: {
                        Text(title(option).uppercased().replacingOccurrences(of: " ", with: "_"))
                            .font(.system(.subheadline, design: .monospaced).bold())
                            .foregroundStyle(isChosen ? accent : Theme.textSecondary(theme, rc: rc))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .padding(.horizontal, 8)
                            .frame(minHeight: 32)
                            .overlay {
                                if isChosen { RoundedRectangle(cornerRadius: 2).stroke(accent, lineWidth: 1.5) }
                            }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(title(option))
                    .accessibilityAddTraits(isChosen ? .isSelected : [])
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(label)
        } else {
            Picker(label, selection: $selection) {
                ForEach(options, id: \.self) { Text(title($0)).tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }
}

// MARK: - Retro Switches

/// Retro's switch: [ON] in the accent or [OFF] dimmed at the row's end, in place of the
/// system's rounded switch (the review's C1). VoiceOver and UI tests still get a switch.
struct RetroToggleStyle: ToggleStyle {
    let theme: AppearanceMode
    let rc: RetroColor

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: 8) {
                configuration.label
                Spacer(minLength: 8)
                Text(configuration.isOn ? "[ON]" : "[OFF]")
                    .font(.system(.body, design: .monospaced).bold())
                    .foregroundStyle(configuration.isOn ? Theme.accent(theme, rc: rc) : Theme.textTertiary(theme, rc: rc))
                    .frame(minWidth: 56, alignment: .trailing)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
        }
    }
}

extension View {
    /// Retro's switches (`RetroToggleStyle`) for everything inside; the system's elsewhere.
    @ViewBuilder
    func retroToggles(_ theme: AppearanceMode, rc: RetroColor) -> some View {
        if Theme.isRetro(theme) {
            toggleStyle(RetroToggleStyle(theme: theme, rc: rc))
        } else {
            self
        }
    }
}

// MARK: - Row Buttons and Lists

/// Retro's small row button (the moved notice's [OK]; Last Week's badges are `RowBadge` now): the bracketed words in the
/// color, a square outline; the system's bordered capsule in other looks (the review's C1).
private struct RetroRowButtonStyle: ButtonStyle {
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .overlay { RoundedRectangle(cornerRadius: 2).stroke(color, lineWidth: 1) }
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

extension View {
    /// A small button in a list row: bordered in `color`, or Retro's outlined words.
    @ViewBuilder
    func rowActionStyle(_ theme: AppearanceMode, color: Color) -> some View {
        if Theme.isRetro(theme) {
            buttonStyle(RetroRowButtonStyle(color: color))
        } else {
            buttonStyle(.bordered).tint(color)
        }
    }

    /// Retro's lists are flat, on black, with no rounded system boxes (the review's C1).
    @ViewBuilder
    func retroList(_ theme: AppearanceMode) -> some View {
        if Theme.isRetro(theme) {
            listStyle(.plain)
        } else {
            self
        }
    }
}
