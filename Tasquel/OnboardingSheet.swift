import SwiftUI

// MARK: - Onboarding Sheet

struct OnboardingSheet: View {
    let store: ChecklistStore
    let calendar: CalendarService
    /// Opened from Settings ▸ Show Welcome Tour: adds pages on features newer than the
    /// first-launch tour, and the buttons say Close and Done.
    var isReplay = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var page: Page = .welcome

    /// Every step is a page: swipe between them, or use Next and Back.
    private enum Page: Int, CaseIterable {
        case welcome, types, modes, categories, calendar
        // Welcome Tour only.
        case smartAdd, tidyUp, goalSteps
    }

    /// The Smart Add page shows only where Smart Add can run (Apple Intelligence), and the
    /// calendar page only while calendar events are offered (`FeatureAccess`).
    private var pages: [Page] {
        let calendar = FeatureAccess.isCalendarUnlocked
        guard isReplay else {
            return [.welcome, .types, .modes, .categories, .calendar].filter { $0 != .calendar || calendar }
        }
        let smartAdd = SmartAddParser.current.isAvailable
        return Page.allCases.filter { ($0 != .smartAdd || smartAdd) && ($0 != .calendar || calendar) }
    }

    private var pageIndex: Int { pages.firstIndex(of: page) ?? 0 }

    private var theme: AppearanceMode { store.appearanceMode }
    private var rc: RetroColor { store.retroColor }
    private var retro: Bool { Theme.isRetro(theme) }

    /// The drawings' colors in this look (`TourLook`; the review's A8). Light, Dark and System
    /// keep the drawings' own green.
    private var tourLook: TourLook { TourLook.of(theme, rc: rc) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TabView(selection: $page) {
                    ForEach(pages, id: \.self) { illustratedPage($0) }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                pageDots.padding(.vertical, 12)
                bottomButton
                    .padding(.horizontal, 32).padding(.bottom, 24)
            }
            .navigationBarTitleDisplayMode(.inline)
            // The look's background, words, accent and font, as What's New and Help (the
            // review's A8: Light with system blue in every look).
            .background { if Theme.hasOwnBackground(theme) { Theme.background(theme).ignoresSafeArea() } }
            .foregroundStyle(Theme.textPrimary(theme, rc: rc))
            .fontDesign(retro ? .monospaced : nil)
            .tint(Theme.accent(theme, rc: rc))
            .environment(\.tourLook, tourLook)
            .toolbar {
                if page != .welcome {
                    ToolbarItem(placement: .topBarLeading) {
                        Button { go(by: -1) } label: {
                            if retro {
                                Text("[BACK]").font(.system(.subheadline, design: .monospaced).bold())
                            } else {
                                Label("Back", systemImage: "chevron.left").labelStyle(.titleAndIcon)
                            }
                        }
                        .accessibilityLabel("Back")
                    }
                    .sharedBackgroundVisibility(retro ? .hidden : .automatic)
                }
                if page != pages.last {
                    // Retro's words in brackets, no glass (the review's C1).
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(action: finishOnboarding) {
                            Text(retro ? (isReplay ? "[CLOSE]" : "[SKIP]") : (isReplay ? "Close" : "Skip"))
                                .font(retro ? .system(.subheadline, design: .monospaced).bold() : nil)
                        }
                        .accessibilityLabel(isReplay ? "Close" : "Skip")
                    }
                    .sharedBackgroundVisibility(retro ? .hidden : .automatic)
                }
            }
        }
    }

    private func go(by offset: Int) {
        let index = pageIndex + offset
        guard pages.indices.contains(index) else { return }
        withAnimation(.snappy(duration: 0.3)) { page = pages[index] }
    }

    private var pageDots: some View {
        HStack(spacing: 8) {
            ForEach(pages, id: \.self) { dot in
                Circle()
                    .fill(dot == page ? Theme.accent(theme, rc: rc) : Theme.textTertiary(theme, rc: rc).opacity(0.5))
                    .frame(width: 8, height: 8)
                    .scaleEffect(dot == page ? 1.2 : 1.0)
                    .animation(.snappy(duration: 0.2), value: page)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Page \(pageIndex + 1) of \(pages.count)")
    }

    /// The main button, filled in the look's accent (`PrimaryButton`; the review's B2).
    private var bottomButton: some View {
        let isLast = page == pages.last
        return PrimaryButton(title: isLast ? (isReplay ? "Done" : "Let's Go!") : "Next", theme: theme, rc: rc, fills: true) {
            if isLast { finishOnboarding() } else { go(by: 1) }
        }
        .controlSize(.large)
    }

    // MARK: Pages

    /// Scrolls only when the page is taller than the screen. At accessibility sizes the drawing
    /// gives way first, so the words end above the page dots and Next: at Accessibility L every
    /// page's words ran on under them and each page had to be scrolled (the study of
    /// 2026-12-13). Scrolling still, at the largest sizes or on a small phone, the scroll bar
    /// shows for a moment, so the words cut off at the dots read as more to scroll.
    private func illustratedPage(_ page: Page) -> some View {
        let drawn = !dynamicTypeSize.isAccessibilitySize
        return ViewThatFits(in: .vertical) {
            pageContent(page, drawn: true)
            pageContent(page, drawn: drawn)
            ScrollView { pageContent(page, drawn: drawn) }
                .scrollIndicatorsFlash(onAppear: true)
        }
        .tag(page)
    }

    /// The words' margins: narrower at accessibility sizes, a line or two less on a long page
    /// (Retro's monospaced words most).
    private var sideMargin: CGFloat { dynamicTypeSize.isAccessibilitySize ? 20 : 32 }

    /// `drawn`: with the page's drawing above its words.
    private func pageContent(_ page: Page, drawn: Bool) -> some View {
        VStack(spacing: drawn ? 24 : 16) {
            if drawn { illustration(for: page) }
            switch page {
            case .welcome:
                Text("Welcome to Tasquel").font(.largeTitle.bold()).multilineTextAlignment(.center)
                VStack(spacing: 12) {
                    Text("Your weekly task planner that keeps you on track.")
                        .font(.headline).multilineTextAlignment(.center)
                    Text("Tasquel organizes your tasks into weekly checklists. For each task, you choose what happens when the week ends: it stays behind, it carries over if it's unfinished, or it comes back every week.")
                        .font(.subheadline).foregroundStyle(Theme.textSecondary(theme, rc: rc)).multilineTextAlignment(.center)
                }
                .padding(.horizontal, sideMargin)
            case .types:
                featureText("Three Kinds of Task",
                            "Check off a checkbox, work toward a goal like 50 push-ups, or fill a list like Groceries. Goals and lists check themselves off when they're done.")
                // Smart Add, only where it can run (Apple Intelligence on).
                if SmartAddParser.current.isAvailable {
                    Text("\(Image(systemName: "sparkles")) \(Text(LocalizedStringKey(Self.smartAddTypesLine)))")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, sideMargin)
                }
            case .modes:
                featureText("You Decide What Happens Next",
                            "When the week ends, One-Time tasks stay behind, Carry Over tasks move on if they're unfinished, and repeating tasks come back unchecked (a list with its checks). New tasks carry over until they're done; tap the icons at the end of a task to choose.")
            case .categories:
                featureText("Organized by Category",
                            "Your tasks live in category cards. Tap a card to open it, and Add Task to add one. Hold and drag a closed card to move it. Tap Edit at the bottom to add or delete categories. Deleted something by mistake? Tap Undo.")
            case .calendar:
                // At accessibility sizes Turn On comes under the title, before the words: after
                // them the page scrolled and it was under Let's Go!, where Linda never saw it (the
                // switcher study of 2026-12-12).
                let buttonFirst = dynamicTypeSize.isAccessibilitySize
                featureText("Your Calendar, Alongside",
                            "Tap the calendar button between the week arrows to see the week's events. Swipe them to change week, and your cards come along; This Week brings you back. You can turn this on now, or later in Settings.",
                            then: buttonFirst ? AnyView(calendarButton) : nil)
                if !buttonFirst { calendarButton }
            case .smartAdd:
                featureText("Smart Add", LocalizedStringKey(Self.smartAddDetail))
            case .tidyUp:
                featureText("Tidy Up",
                            "Deleting doesn't ask first: tap Undo in the message to bring it back. Pull the cards down from the top and let go to close them all.")
            case .goalSteps:
                featureText("Goals, Step by Step",
                            "Tap + to count progress and − to take it back. Each tap adds a day's share of the target (70 minutes goes by 10); set your own with the sliders beside the bar, like 20 for 100 push-ups over 5 days. + keeps counting past the target.")
            }
        }
        // Without the drawing, closer to the top and bottom too: a few points more for words.
        .padding(.vertical, drawn ? 24 : 12)
        .frame(maxHeight: .infinity)
        // One container a page, so a UI test finds the page's own words (the screen's behind the
        // sheet are there too).
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Tour Page")
    }

    @ViewBuilder
    private func illustration(for page: Page) -> some View {
        switch page {
        case .welcome: WeekCarryOverAnimation()
        case .types: TaskTypesAnimation()
        case .modes: TaskModesAnimation()
        case .categories: CategoryCardsAnimation()
        case .calendar: CalendarEventsAnimation()
        case .smartAdd: SmartAddAnimation()
        case .tidyUp: TidyUpAnimation()
        case .goalSteps: GoalStepsAnimation()
        }
    }

    /// Turns on calendar events here, where the reason for asking was just shown, before
    /// iOS asks for access.
    @ViewBuilder
    private var calendarButton: some View {
        if store.calendarEventsEnabled && calendar.isAuthorized {
            Label("Calendar Events On", systemImage: "checkmark.circle.fill")
                .font(.subheadline.bold())
                .foregroundStyle(Theme.dotComplete(theme, rc: rc))
        } else if calendar.authorization == .denied || calendar.authorization == .restricted {
            Text(calendar.authorization == .restricted
                 ? "Calendar access is restricted on this device."
                 : "Tasquel doesn't have access to your calendars. Turn on Full Access for Tasquel in the Settings app.")
                .font(.footnote).foregroundStyle(Theme.textSecondary(theme, rc: rc)).multilineTextAlignment(.center)
                .padding(.horizontal, sideMargin)
        } else {
            Button("Turn On Calendar Events", systemImage: "calendar") {
                Task { await CalendarSettingsRows.turnOn(store: store, calendar: calendar) }
            }
            .buttonStyle(.bordered)
        }
    }

    /// The page's title and words; `then`, a control between them.
    private func featureText(_ title: LocalizedStringKey, _ detail: LocalizedStringKey, then control: AnyView? = nil) -> some View {
        VStack(spacing: 12) {
            Text(title).font(.title.bold()).multilineTextAlignment(.center)
            if let control { control }
            Text(detail).font(.subheadline).foregroundStyle(Theme.textSecondary(theme, rc: rc)).multilineTextAlignment(.center)
        }
        .padding(.horizontal, sideMargin)
    }

    /// Smart Add's words on the types page (where it runs) and its own page. Since 1.3 ✨ Smart
    /// Add is on the bar over the keyboard and Return reads the words too; until then the
    /// sparkles were a button in the card ("tap the sparkles"). `tourSmartAddWordsPointToTheBar`.
    static let smartAddTypesLine = "Or type it in your own words, like “Gym 3x per week”, and press Return or tap ✨ Smart Add on the bar over the keyboard."
    static let smartAddDetail = "Type a task in your own words, like “Gym 3x per week”, and press Return or tap ✨ Smart Add on the bar over the keyboard: it becomes a repeating goal of 3. “Meditate 10 min daily” becomes 70 minutes for the week, 10 a tap. If it guessed wrong, tap Undo in the note under the new task."

    private func finishOnboarding() {
        store.dismissWelcome()
        dismiss()
    }
}

#Preview("Onboarding") {
    // Temporary storage so the preview never reads or writes the app's real data.
    OnboardingSheet(store: ChecklistStore(directory: .temporaryDirectory), calendar: CalendarService(provider: FakeEventProvider()))
}
