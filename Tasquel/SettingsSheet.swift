import SwiftUI

// MARK: - App Info

/// Links and version shown in Settings, kept in one place.
enum AppInfo {
    static let privacyPolicyURL = URL(string: "https://jbfentner.com/tasquel/privacy")!
    static let supportURL = URL(string: "https://jbfentner.com/tasquel/support")!
    /// Tasquel on the App Store (id confirmed by the user, 2026-12-01): Share Tasquel's link,
    /// and Rate Tasquel's, which opens straight to writing a review (1.3 step 8).
    static let appStoreURL = URL(string: "https://apps.apple.com/us/app/tasquel/id6822969878")!
    static let writeReviewURL = URL(string: "https://apps.apple.com/app/id6822969878?action=write-review")!

    /// "1.0 (1)" style values from the app's Info.plist.
    static func version(from info: [String: Any]? = Bundle.main.infoDictionary) -> String {
        info?["CFBundleShortVersionString"] as? String ?? "—"
    }

    static func build(from info: [String: Any]? = Bundle.main.infoDictionary) -> String {
        info?["CFBundleVersion"] as? String ?? "—"
    }
}

// MARK: - Settings Sheet

struct SettingsSheet: View {
    let store: ChecklistStore
    let calendar: CalendarService
    /// The device's appearance, used while the app follows it (System).
    var systemColorScheme: ColorScheme? = nil
    @Environment(\.dismiss) private var dismiss
    @State private var showHelp = false
    @State private var showWhatsNew = false
    /// Notifications are off for Tasquel in iOS Settings (Reminders says so).
    @State private var notificationsDenied = false
    @Environment(\.scenePhase) private var scenePhase
    @State private var showTour = false
    @AppStorage(AppIconSwitcher.matchesThemeKey) private var iconMatchesTheme = true

    private var theme: AppearanceMode { store.appearanceMode }
    private var rc: RetroColor { store.retroColor }
    private var retro: Bool { Theme.isRetro(theme) }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                Group {
                    if retro {
                        retroSettings
                    } else {
                        standardSettings
                    }
                }
                // A growing Feature Ideas comment stays above the keyboard, its newest line
                // (and the caret) included: in the list's middle, which is clear of the keyboard
                // on every iOS (at the bottom, iOS 27 put its last lines under the keyboard,
                // as its list's bottom is behind it; 1.3 step 1).
                .onChange(of: FeatureIdeasDraft.shared.comment) {
                    proxy.scrollTo(FeatureIdeasSurvey.commentID, anchor: .center)
                }
            }
            .sheetTitle("Settings", theme: theme, rc: rc)
            .toolbar {
                // A plain glass circle rather than the blue confirm button (user's choice).
                SheetDoneItem(theme: theme, rc: rc) { dismiss() }
            }
            .sheet(isPresented: $showHelp) { HelpSheet(store: store) }
            .sheet(isPresented: $showWhatsNew) { WhatsNewSheet(store: store) }
            .sheet(isPresented: $showTour) {
                // Sheets don't inherit the app's appearance.
                OnboardingSheet(store: store, calendar: calendar, isReplay: true)
                    .preferredColorScheme(store.colorScheme)
            }
            .task {
                calendar.refreshAuthorization()
                await calendar.loadCalendars()
            }
        }
        .retroToggles(theme, rc: rc)
        // Always a scheme, never nil: an open sheet keeps its earlier Dark or Light when
        // the preference goes back to nil, so choosing System here didn't show.
        .preferredColorScheme(store.colorScheme ?? systemColorScheme)
    }

    // MARK: - Standard (System/Light/Dark) Settings

    /// The rows' fill, for the light or dark in use.
    private var rowBackground: Color? {
        Theme.hasOwnBackground(theme) && !Theme.isRetro(theme)
            ? Theme.cardFill(theme, scheme: store.colorScheme ?? systemColorScheme) : nil
    }

    private var standardSettings: some View {
        List {
            Section {
                appearanceRows
                appIconToggle
            } header: {
                Text("Appearance")
            } footer: {
                if AppIconSwitcher.isSupported {
                    Text("Uses the retro home-screen icon with the Retro theme. iOS confirms each icon change.")
                }
            }
            .listRowBackground(rowBackground)
            Section("Week") {
                weekStartRow
            }
            .listRowBackground(rowBackground)
            Section {
                reminderRows
            } header: {
                Text("Reminders")
            } footer: {
                Text(remindersFooter)
            }
            .listRowBackground(rowBackground)
            Section {
                NavigationLink {
                    SavedCategoriesView(store: store)
                } label: {
                    Label("Saved Categories", systemImage: "square.stack")
                }
                sortPicker
            } header: {
                Text("Categories")
            } footer: {
                Text("Manual: hold and drag cards to move them. Sorted cards rearrange only when you open the app, change week, or close every card, never while you're using them.")
            }
            .listRowBackground(rowBackground)
            // Its own section: in Categories, beside the sort menu, this switch made Help, What's
            // New and the tour crash as they opened from here on the 11-inch iPad held upright
            // (a UIKit focus assertion, `parentEnvironment != nil`; found Nov 28).
            Section {
                checkedItemsToggle
            } footer: {
                Text(Self.checkedItemsFooter)
            }
            .listRowBackground(rowBackground)
            // Hidden entirely while calendar integration is turned off.
            if FeatureAccess.isCalendarUnlocked {
                Section {
                    CalendarSettingsRows(store: store, calendar: calendar)
                } header: {
                    Text("Calendar")
                } footer: {
                    Text("Shows the week's events from the calendar button in the bottom bar. Events stay on your device and are never changed.")
                }
                .listRowBackground(rowBackground)
            }
            Section {
                Button { showHelp = true } label: {
                    Label("How to Use Tasquel", systemImage: "questionmark.circle")
                }
                Button { showWhatsNew = true } label: {
                    Label("What's New in \(WhatsNew.version)", systemImage: "gift")
                }
                Button { showTour = true } label: {
                    Label("Show Welcome Tour", systemImage: "sparkles")
                }
            } header: {
                Text("Help")
            }
            .listRowBackground(rowBackground)
            Section {
                FeatureIdeasSurvey(store: store)
            } header: {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Feature Ideas")
                    Text(Self.featureIdeasDescription)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .textCase(nil)
                }
            } footer: {
                Text("Optional and anonymous: only your picks, your comment and the app version are sent.")
            }
            .listRowBackground(rowBackground)
            Section("Support") {
                Link(destination: AppInfo.writeReviewURL) {
                    Label("Rate Tasquel", systemImage: "star")
                }
                ShareLink(item: AppInfo.appStoreURL) {
                    Label("Share Tasquel", systemImage: "square.and.arrow.up")
                }
                Link(destination: AppInfo.supportURL) {
                    Label("Support", systemImage: "lifepreserver")
                }
                Link(destination: AppInfo.privacyPolicyURL) {
                    Label("Privacy Policy", systemImage: "hand.raised")
                }
            }
            .listRowBackground(rowBackground)
            Section("About") {
                LabeledContent("Version", value: AppInfo.version())
                LabeledContent("Build", value: AppInfo.build())
            }
            .listRowBackground(rowBackground)
        }
        .scrollContentBackground(Theme.hasOwnBackground(theme) ? .hidden : .automatic)
        .background(Theme.hasOwnBackground(theme) ? Theme.background(theme) : Color.clear)
        // The season's color for the rows' icons and links, as for its switches.
        .tint(Theme.isSeasonal(theme) ? Theme.accent(theme, rc: rc) : nil)
        // Seasonal only (its rows' fill differs between light and dark): the list is built
        // again when light or dark changes, as nothing less redrew its rows, which kept their
        // light fill under light words (the 2026-11-15 review). It goes back to the top then;
        // in every other look it keeps its place.
        .id(Theme.isSeasonal(theme) ? store.colorScheme ?? systemColorScheme : nil)
    }

    // MARK: - Retro Settings

    private var retroSettings: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                retroSection("APPEARANCE") {
                    appearanceRows
                    appIconToggle
                }
                retroSection("TERMINAL_COLOR") {
                    retroColorPalette
                }
                retroSection("WEEK") {
                    weekStartRow
                }
                retroSection("REMINDERS") {
                    reminderRows
                    Text(remindersFooter)
                        .font(Theme.captionFont(theme))
                        .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                }
                retroSection("CATEGORIES") {
                    NavigationLink {
                        SavedCategoriesView(store: store)
                    } label: {
                        retroLinkLabel("> Saved Categories")
                    }
                    .buttonStyle(.plain)
                    sortPicker
                    checkedItemsToggle
                    Text(Self.checkedItemsFooter)
                        .font(Theme.captionFont(theme))
                        .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                }
                if FeatureAccess.isCalendarUnlocked {
                    retroSection("CALENDAR") {
                        CalendarSettingsRows(store: store, calendar: calendar)
                    }
                }
                retroSection("HELP") {
                    Button { showHelp = true } label: {
                        retroLinkLabel("> How to Use Tasquel")
                    }
                    .buttonStyle(.plain)
                    Button { showWhatsNew = true } label: {
                        retroLinkLabel("> What's New in \(WhatsNew.version)")
                    }
                    .buttonStyle(.plain)
                    Button { showTour = true } label: {
                        retroLinkLabel("> Show Welcome Tour")
                    }
                    .buttonStyle(.plain)
                }
                retroSection("FEATURE_IDEAS") {
                    Text(Self.featureIdeasDescription)
                        .font(Theme.captionFont(theme))
                        .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    FeatureIdeasSurvey(store: store)
                    Text("anonymous // sends picks, comment, app version")
                        .font(Theme.captionFont(theme))
                        .foregroundStyle(Theme.textTertiary(theme, rc: rc))
                }
                retroSection("SUPPORT") {
                    retroLink("> Rate Tasquel", to: AppInfo.writeReviewURL)
                    ShareLink(item: AppInfo.appStoreURL) { retroLinkLabel("> Share Tasquel") }
                        .buttonStyle(.plain)
                    retroLink("> Support", to: AppInfo.supportURL)
                    retroLink("> Privacy Policy", to: AppInfo.privacyPolicyURL)
                }
                retroSection("ABOUT") {
                    HStack {
                        Text("Version").font(Theme.bodyFont(theme)).foregroundStyle(Theme.textSecondary(theme, rc: rc))
                        Spacer()
                        Text(AppInfo.version()).font(Theme.bodyFont(theme)).foregroundStyle(Theme.textPrimary(theme, rc: rc))
                    }
                    HStack {
                        Text("Build").font(Theme.bodyFont(theme)).foregroundStyle(Theme.textSecondary(theme, rc: rc))
                        Spacer()
                        Text(AppInfo.build()).font(Theme.bodyFont(theme)).foregroundStyle(Theme.textPrimary(theme, rc: rc))
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background(theme))
        .foregroundStyle(Theme.textPrimary(theme, rc: rc))
    }

    /// Opens in Safari.
    private func retroLink(_ title: String, to url: URL) -> some View {
        Link(destination: url) { retroLinkLabel(title) }
            .buttonStyle(.plain)  // no gray fill (iOS 26's default)
    }

    /// A retro link's text, a full 44pt tall and tappable across the row.
    private func retroLinkLabel(_ title: String) -> some View {
        Text(title)
            .font(Theme.bodyFont(theme))
            .foregroundStyle(Theme.accent(theme, rc: rc))
            .accessibilityLabel(Theme.plainRetroLabel(title))
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
    }

    @ViewBuilder
    private func retroSection(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("[\(title)]")
                .font(.system(.caption, design: .monospaced).bold())
                .foregroundStyle(Theme.textTertiary(theme, rc: rc))
                .accessibilityLabel(Theme.plainRetroLabel(title))
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 6) {
                content()
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 2)
                    .fill(Theme.cardFill(theme))
                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(Theme.cardBorder(theme, rc: rc), lineWidth: 1))
            )
        }
    }

    // MARK: - Shared Rows

    @ViewBuilder
    private var appearanceRows: some View {
        ForEach(AppearanceMode.allCases, id: \.self) { mode in
            Button {
                store.setAppearance(mode)
                AppIconSwitcher.update(for: mode, matchingTheme: iconMatchesTheme)
            } label: {
                HStack {
                    if retro {
                        Text("> \(mode.label.uppercased())")
                            .accessibilityLabel(mode.label)
                            .font(Theme.bodyFont(theme))
                            .foregroundStyle(store.appearanceMode == mode ? Theme.accent(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
                    } else {
                        // Color.primary, not .primary: that takes the button's blue tint.
                        // The icon in the accent like every Settings row's (the review's B9: black).
                        Label {
                            Text(mode.label).foregroundStyle(Color.primary)
                        } icon: {
                            Image(systemName: mode.symbol).foregroundStyle(Theme.accent(theme, rc: rc))
                        }
                        if mode == .seasonal {
                            // Which season it is now ("Fall"). Color.secondary: `.secondary` took
                            // the button's blue tint.
                            Text(Season.current.label).foregroundStyle(Color.secondary)
                        }
                    }
                    Spacer()
                    if store.appearanceMode == mode {
                        if retro {
                            Text("[*]")
                                .font(.system(.subheadline, design: .monospaced).bold())
                                .foregroundStyle(Theme.accent(theme, rc: rc))
                        } else {
                            Image(systemName: "checkmark").foregroundStyle(Theme.isSeasonal(theme) ? Theme.accent(theme, rc: rc) : .blue)
                        }
                    }
                }
                .padding(.vertical, 6)
                .frame(minHeight: retro ? 44 : nil)
                .contentShape(Rectangle())
            }
            // Retro's layout isn't a List: there the default button style gave each a gray fill.
            .modifier(PlainButtonInRetro(isRetro: retro))
            // In words, not "> RETRO, [*]"; the chosen one is selected in every theme.
            .accessibilityLabel(mode == .seasonal ? "Seasonal, now \(Season.current.label)" : mode.label)
            .accessibilityAddTraits(store.appearanceMode == mode ? .isSelected : [])
        }
    }

    /// Settings ▸ Reminders: Time Alerts (a task's alert notifies, 1.3), Expiration Reminders
    /// and, while those are on, when they come (Remind, At; the user's "Edit date expiration
    /// notification in settings"). With notifications off for Tasquel, Open Settings follows,
    /// as for calendars. Whether they're off is checked again whenever the app comes back
    /// (after the permission prompt, or iOS Settings): checked once, the footer missed a
    /// "Don't Allow" (the 2026-11-15 review).
    @ViewBuilder
    private var reminderRows: some View {
        reminderToggle("Time Alerts", systemImage: "bell", isOn: store.alertsAtTaskTimes) { store.setAlertsAtTaskTimes($0) }
            .task { notificationsDenied = await TaskNotifications.shared.isDenied() }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                Task { notificationsDenied = await TaskNotifications.shared.isDenied() }
            }
        reminderToggle("Expiration Reminders", systemImage: "bell.badge", isOn: store.remindsBeforeExpiry) { store.setRemindsBeforeExpiry($0) }
        if store.remindsBeforeExpiry {
            settingsMenu("Remind", systemImage: "calendar.badge.clock",
                         selection: Binding(get: { store.expiryReminderDaysBefore },
                                            set: { store.setExpiryReminder(daysBefore: $0, time: store.expiryReminderTime) }),
                         options: (0...3).map { ($0, Self.daysBeforeWords($0)) })
            settingsMenu("At", systemImage: "clock",
                         selection: Binding(get: { store.expiryReminderTime },
                                            set: { store.setExpiryReminder(daysBefore: store.expiryReminderDaysBefore, time: $0) }),
                         options: reminderTimes.map { ($0, TaskTime.text($0)) })
        }
        if notificationsDenied && (store.remindsBeforeExpiry || store.alertsAtTaskTimes) {
            Button(retro ? "> Open Settings" : "Open Settings") {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .accessibilityLabel("Open Settings")
            .accessibilityHint("Turns on notifications for Tasquel")
            .font(retro ? Theme.bodyFont(theme) : .body)
            .modifier(PlainButtonInRetro(isRetro: retro))
        }
    }

    /// A reminder switch; turned on, it asks for notifications the first time.
    private func reminderToggle(_ title: String, systemImage: String, isOn: Bool, set: @escaping (Bool) -> Void) -> some View {
        Toggle(isOn: Binding(get: { isOn }, set: { on in
            set(on)
            if on { TaskNotifications.shared.requestPermissionIfNeeded() }
        })) {
            if retro {
                Text("> \(title)").font(Theme.bodyFont(theme)).accessibilityLabel(title)
            } else {
                Label(title, systemImage: systemImage)
            }
        }
        .tint(retro || Theme.isSeasonal(theme) ? Theme.accent(theme, rc: rc) : nil)
    }

    private static func daysBeforeWords(_ days: Int) -> String {
        switch days {
        case 0: "On the Day"
        case 1: "1 Day Before"
        default: "\(days) Days Before"
        }
    }

    /// The reminders' times, on the hour from 6 AM to 9 PM, and the one saved if it's another.
    private var reminderTimes: [Int] {
        let hours = (6...21).map { $0 * 60 }
        return hours.contains(store.expiryReminderTime) ? hours : (hours + [store.expiryReminderTime]).sorted()
    }

    /// A menu of choices on a row: a menu picker in a List; in Retro, its label beside the
    /// choice in the bright color with up/down arrows, as Sort Cards.
    @ViewBuilder
    private func settingsMenu<Value: Hashable>(_ title: String, systemImage: String, selection: Binding<Value>,
                                               options: [(Value, String)]) -> some View {
        let picker = Picker(selection: selection) {
            ForEach(options, id: \.0) { option in Text(option.1).tag(option.0) }
        } label: {
            Label(title, systemImage: systemImage)
        }
        if retro {
            let chosen = options.first { $0.0 == selection.wrappedValue }?.1 ?? ""
            HStack {
                Text("> \(title)").font(Theme.bodyFont(theme))
                    .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                    .accessibilityHidden(true)  // the menu says it
                Spacer()
                Menu { picker } label: {
                    HStack(spacing: 4) {
                        Text(chosen.uppercased())
                        Image(systemName: "chevron.up.chevron.down").font(.caption2.bold())
                    }
                    .font(.system(.subheadline, design: .monospaced).bold())
                    .foregroundStyle(Theme.accent(theme, rc: rc))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .accessibilityLabel(title)
                .accessibilityValue(chosen)
            }
            .frame(minHeight: 44)
        } else {
            picker
                .pickerStyle(.menu)
                .tint(Theme.isSeasonal(theme) ? Theme.accent(theme, rc: rc) : nil)
        }
    }

    private var remindersFooter: String {
        let days = switch store.expiryReminderDaysBefore {
        case 0: "on the day of"
        case 1: "the day before"
        default: "\(store.expiryReminderDaysBefore) days before"
        }
        let what = "Time Alerts: a notification at a task's time, or the minutes before it its alert says, on its day or date, or every day until it's done; Mark Done on it checks the task off. Expiration Reminders: a notification at \(TaskTime.text(store.expiryReminderTime)) \(days) a task's date (set with the calendar in its options, or in a card's edit mode): its last day, or for a bill that repeats every month, the day it's due."
        return notificationsDenied && (store.remindsBeforeExpiry || store.alertsAtTaskTimes)
            ? what + " Notifications are off for Tasquel: turn them on in the Settings app." : what
    }

    /// Whether the home-screen icon turns retro with the Retro theme.
    @ViewBuilder
    private var appIconToggle: some View {
        if AppIconSwitcher.isSupported {
            Toggle(isOn: $iconMatchesTheme) {
                if retro {
                    Text("> Match App Icon to Theme").font(Theme.bodyFont(theme)).accessibilityLabel("Match App Icon to Theme")
                } else {
                    Label("Match App Icon to Theme", systemImage: "app.badge")
                }
            }
            .tint(retro || Theme.isSeasonal(theme) ? Theme.accent(theme, rc: rc) : nil)
            .onChange(of: iconMatchesTheme) { _, matching in
                AppIconSwitcher.update(for: store.appearanceMode, matchingTheme: matching)
            }
        }
    }

    private var retroColorPalette: some View {
        HStack(spacing: 10) {
            ForEach(RetroColor.allCases, id: \.self) { color in
                Button {
                    store.setRetroColor(color)
                } label: {
                    VStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Theme.retroBright(color))
                            .frame(width: 36, height: 36)
                            .overlay(
                                RoundedRectangle(cornerRadius: 2)
                                    .stroke(store.retroColor == color ? .white : .clear, lineWidth: 2)
                            )
                        Text(color.label.prefix(3).uppercased())
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundStyle(store.retroColor == color ? Theme.retroBright(color) : Theme.textTertiary(theme, rc: rc))
                    }
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(color.label)
                .accessibilityAddTraits(store.retroColor == color ? .isSelected : [])
            }
        }
    }

    /// What the Feature Ideas survey is for, under its heading.
    private static let featureIdeasDescription = "Ideas being considered. They aren't in Tasquel yet. Check the ones you'd use to help decide what comes next."

    /// Manual (hold and drag) or by when each category was last edited.
    @ViewBuilder
    private var sortPicker: some View {
        if retro {
            // Outside a List a menu picker shows no label: it goes beside it.
            HStack {
                Text("> Sort Cards").font(Theme.bodyFont(theme)).accessibilityLabel("Sort Cards")
                    .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                    .accessibilityHidden(true)  // the menu says it
                Spacer()
                retroSortMenu
            }
            .frame(minHeight: 44)
        } else {
            sortMenu
        }
    }

    private var sortMenu: some View {
        Picker(selection: Binding(get: { store.categorySort }, set: { store.setCategorySort($0) })) {
            ForEach(CategorySortOrder.allCases, id: \.self) { order in
                Text(retro ? order.label.uppercased() : order.label).tag(order)
            }
        } label: {
            Label("Sort Cards", systemImage: "arrow.up.arrow.down")
        }
        .pickerStyle(.menu)
        .tint(retro || Theme.isSeasonal(theme) ? Theme.accent(theme, rc: rc) : nil)
    }

    /// Retro's: the chosen order in green with up/down arrows, no gray capsule (a menu
    /// picker's look); the same choices open from it.
    private var retroSortMenu: some View {
        Menu {
            Picker("Sort Cards", selection: Binding(get: { store.categorySort }, set: { store.setCategorySort($0) })) {
                ForEach(CategorySortOrder.allCases, id: \.self) { order in
                    Text(order.label).tag(order)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(store.categorySort.label.uppercased())
                Image(systemName: "chevron.up.chevron.down").font(.caption2.bold())
            }
            .font(.system(.subheadline, design: .monospaced).bold())
            .foregroundStyle(Theme.accent(theme, rc: rc))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .accessibilityLabel("Sort Cards")
        .accessibilityValue(store.categorySort.label)
    }

    /// A list's checked items (and a task's checked sub-tasks) after the unchecked ones.
    private var checkedItemsToggle: some View {
        Toggle(isOn: Binding(get: { store.sortsCheckedItems }, set: { store.setSortsCheckedItems($0) })) {
            if retro {
                Text("> Sort Checked Items").font(Theme.bodyFont(theme)).accessibilityLabel("Sort Checked Items")
            } else {
                Label("Sort Checked Items", systemImage: "checklist.checked")
            }
        }
        .tint(retro || Theme.isSeasonal(theme) ? Theme.accent(theme, rc: rc) : nil)
    }

    private static let checkedItemsFooter = "Checked items in lists and sub-tasks move below the rest."

    /// Sunday or Monday. Changing it moves saved weeks by a day so tasks stay with their week.
    private var weekStartRow: some View {
        HStack {
            if retro {
                Text("> Week Starts On").font(Theme.bodyFont(theme)).accessibilityLabel("Week Starts On")
            } else {
                Label("Week Starts On", systemImage: "calendar.day.timeline.left")
            }
            Spacer()
            if retro {
                // Not the segmented control, whose gray doesn't suit Retro: the chosen day
                // outlined in green.
                HStack(spacing: 6) {
                    retroWeekStartOption("SUN", sunday: true)
                    retroWeekStartOption("MON", sunday: false)
                }
            } else {
                Picker("Week Starts On", selection: Binding(
                    get: { store.weekStartsOnSunday },
                    set: { store.setWeekStartsOnSunday($0) }
                )) {
                    Text("Sunday").tag(true)
                    Text("Monday").tag(false)
                }
                .pickerStyle(.segmented)
                .fixedSize()
                .labelsHidden()
            }
        }
    }

    private func retroWeekStartOption(_ title: String, sunday: Bool) -> some View {
        let isChosen = store.weekStartsOnSunday == sunday
        return Button { store.setWeekStartsOnSunday(sunday) } label: {
            Text(title)
                .font(.system(.subheadline, design: .monospaced).bold())
                .foregroundStyle(isChosen ? Theme.accent(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
                .padding(.horizontal, 10)
                .frame(minHeight: 32)
                .overlay {
                    if isChosen { RoundedRectangle(cornerRadius: 2).stroke(Theme.accent(theme, rc: rc), lineWidth: 1.5) }
                }
                .contentShape(Rectangle())
                .touchTarget()
        }
        .buttonStyle(.plain)
        .accessibilityLabel(sunday ? "Sunday" : "Monday")
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

/// A plain button (or link) in Retro, whose Settings aren't a List (iOS 26's default style
/// gave its buttons a gray fill); the standard List keeps its rows' look.
struct PlainButtonInRetro: ViewModifier {
    let isRetro: Bool

    func body(content: Content) -> some View {
        if isRetro { content.buttonStyle(.plain) } else { content }
    }
}
