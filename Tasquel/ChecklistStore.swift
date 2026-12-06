import Foundation
import Observation
import OSLog
import SwiftUI

@Observable
final class ChecklistStore {

    var weeks: [Week] = [] { didSet { previewCache.removeAll(); foreseenCache.removeAll(); nextDateHeadsCache = nil } }
    var selectedDate: Date
    /// Starter categories already added to Saved Categories, so removed ones stay removed.
    private var offeredStarterNames: [String]?
    /// Saved categories the user removed. Deleting a card with one of these names doesn't
    /// save it again (otherwise deleting a card keeps its template for re-adding).
    private var removedSavedCategoryNames: [String] = []
    /// Whether settings.json existed at the last load; without it, the week start is
    /// worked out from the saved weeks.
    @ObservationIgnored private var didFindSettingsFile = false
    /// Sub-task checks from before a task was checked (which checks them all), so
    /// unchecking it right away puts them back instead of clearing them. Not saved.
    @ObservationIgnored private var subtaskChecksBeforeCheck: [UUID: [UUID: Bool]] = [:]
    /// A list or goal just created from the add-task row, whose first field (a list's item,
    /// a goal's target) should take the keyboard when it appears. Not saved.
    var taskAwaitingFirstInput: UUID?
    /// A task Smart Add just added, its row lit for a moment so it's seen (not with Reduce
    /// Motion). Not saved.
    var highlightedTaskID: UUID?
    /// A task tapped in the week's drop-down (`WeekPanel`): once its card is open, its row
    /// scrolls into view and is lit (`TaskRowCard`), then this is cleared. Not saved.
    var revealTaskID: UUID?
    /// A time alert's notification tapped (`TaskNotifications.onShow`): ContentView goes to its
    /// day's week, opens the task's card and lights its row (the user, 2026-12-02). Not saved.
    var alertTapped: AlertTap?
    struct AlertTap: Equatable {
        let line: UUID
        let day: DayKey
        var token = UUID()
    }
    /// A task just added to another week than the one viewed (its day had gone by this
    /// week): the screen goes to that week (`ContentView`), and its card there shows the
    /// note, so the task is seen where it went instead of vanishing (2026-11-15). Not saved.
    var addedElsewhere: AddedElsewhere?
    struct AddedElsewhere: Equatable {
        let taskID: UUID
        let categoryName: String
        let weekStart: DayKey
        /// The words it was added from, and the note's message.
        let text: String
        let message: String
        let isSmartAdd: Bool
        /// Added there (Undo takes it away), or moved there (nothing to undo to).
        var canUndo = true
        /// Why it went there, for the pop-up as the screen follows (`ContentView`).
        var detail = ""
        /// The pop-up's title, if not "Added to …" or "Moved to …": "Brought to this week", or
        /// "Already in this week", for a past week's task (`bringIntoCurrentWeek`).
        var title: String? = nil
        let token = UUID()
    }
    /// A past week's task given Carry Over or Repeating that couldn't come into this week (it's
    /// done, or its date has gone by): why, for a pop-up in that week (`ContentView`), so the
    /// popup doesn't just close on nothing (the 2026-11-16 review). Not saved.
    struct StayedNote: Equatable {
        let title: String
        let detail: String
        /// Something moved out of sight: Show goes to it (its week, and the task in its card).
        var show: (weekStart: DayKey, categoryName: String, taskID: UUID)? = nil
        let token = UUID()

        static func == (a: StayedNote, b: StayedNote) -> Bool { a.token == b.token }
    }
    var stayedNote: StayedNote?
    /// The type and mode last picked for new tasks in each card, by its name (lowercased), so
    /// its copies in other weeks keep them too: a task that took the screen to next week left
    /// the next one there back on Carry Over (the days study, 2026-11-22). Not saved.
    var newTaskTypes: [String: TaskType] = [:]
    var newTaskModes: [String: TaskMode] = [:]
    /// A task is being moved by its handle (a card's edit mode): the week isn't swiped
    /// meanwhile. Read only by gestures, so changing it redraws nothing. Not saved.
    @ObservationIgnored var isReorderingTask = false
    /// A finger on a task's or an item's line (`SwipeToDelete`), and whether its trash is
    /// showing: a drag there is the line's when it opens or closes the trash (left while
    /// hidden, right while showing), else the week's (the user, 2026-11-25). Read only by
    /// gestures, so changing it redraws nothing.
    @ObservationIgnored var swipeRowTouch = SwipeRowTouch.none
    /// The line whose Delete is showing: one at a time.
    var openSwipeRowID: UUID?
    /// Finds a link's page name for a task named for its site (`lookUpPageName`). Nil (no
    /// lookups) unless `makeDefault` sets it: unit tests and throwaway data never go online.
    @ObservationIgnored var linkNamer: (any LinkNaming)?
    /// The last page-name lookup, for tests to wait on.
    @ObservationIgnored private(set) var pageNameLookup: Task<Void, Never>?
    /// How category cards are ordered (Settings ▸ Categories).
    var categorySort: CategorySortOrder = .manual
    /// When each category (by name) last had a task added, changed or removed, for the
    /// recently-edited sort. Kept on the device (UserDefaults), not in the task data.
    private(set) var categoryEditTimes: [String: Date] = [:]

    /// The last delete, offered as "Deleted … · Undo" for a few seconds. Not saved.
    struct UndoableDelete: Equatable {
        let description: String
        /// "Deleted", or "Moved" for a task moved to another card (`moveTask`).
        var verb = "Deleted"
        /// The week it was deleted from, so Undo can show it coming back there.
        var week: DayKey? = nil
        let token = UUID()
    }
    private(set) var lastDelete: UndoableDelete?
    /// Everything as it was just before `lastDelete`, which Undo puts back.
    @ObservationIgnored private var weeksBeforeDelete: [Week]?
    @ObservationIgnored private var savedCategoriesBeforeDelete: [CategoryTemplate]?
    /// Set while a delete saves, so that save doesn't end the chance to undo it.
    @ObservationIgnored private var isSavingDelete = false
    /// Counts taps on the keyboard's Done button. Rows with something typed but not yet
    /// added (a task, a goal amount) watch it and save what's typed. Not saved.
    var keyboardDoneRequests = 0
    var savedCategories: [CategoryTemplate] = [] { didSet { previewCache.removeAll() } }
    /// Previewed weeks, so repeated previews (every render while paging) return identical
    /// values instead of new IDs. Cleared whenever the data they're built from changes.
    @ObservationIgnored private var previewCache: [DayKey: Week] = [:]
    /// Saved later weeks as shown, with their dates' next ones (`withNextDates`).
    @ObservationIgnored private var foreseenCache: [DayKey: Week] = [:]
    /// The last preview built for each week (kept when the cache is cleared), whose IDs a
    /// rebuilt preview takes over so its cards and rows keep their identity.
    @ObservationIgnored private var lastPreviews: [DayKey: Week] = [:]
    /// A preview added to `weeks` for an edit that was then refused (a duplicate name,
    /// say), so nothing was saved. Dropped when the user moves to another week.
    @ObservationIgnored private var unsavedPreviewID: UUID?
    private static let log = Logger(subsystem: "com.symonym.Tasquel", category: "Persistence")
    var appearanceMode: AppearanceMode = .system
    var retroColor: RetroColor = .green
    var hasSeenWelcome: Bool = false
    /// Calendar integration: show events in the bottom bar, and which calendars to include
    /// (nil until the first time it's turned on, when a default selection is made).
    var calendarEventsEnabled = false
    /// Settings ▸ Expiration Reminders: a notification before a task's last day.
    var remindsBeforeExpiry = true
    /// Settings ▸ Reminders ▸ Remind: how many days before a task's date its reminder comes
    /// (0 on the day, at most 3), and At: when, in minutes after midnight (1.3, the user's
    /// "Edit date expiration notification in settings"). Defaults: the day before, at 9 AM.
    var expiryReminderDaysBefore = 1
    var expiryReminderTime = ExpiryReminder.defaultTime
    /// Settings ▸ Reminders ▸ Time Alerts: a task's alert notifies (`timeAlerts`). Default on.
    var alertsAtTaskTimes = true
    /// Time alerts snoozed from their notifications (`snoozeAlert`), in settings.json.
    var snoozedAlerts: [SnoozedAlert] = []
    /// Settings ▸ Sort Checked Items (below Categories): a list's checked items (and a task's checked
    /// sub-tasks) shown after the unchecked ones, as Notes does (the user asked, 2026-11-18).
    /// Only how they're shown: `subtasks` keeps its order. Default on.
    var sortsCheckedItems = true
    /// The week whose roll-up last opened by itself (1.2 step 5, `takeRollUpForNewWeek`): it
    /// opens once, on the first open in a new week. Saved in settings.json as "yyyy-MM-dd".
    var lastRollUpWeek: DayKey?
    /// The week the roll-up last opened by itself before this one (`lastRollUpWeek` as it was):
    /// Last Week covers the saved weeks from there (`rollUpWeeks`). Nil: the latest saved week
    /// before this one alone. Saved in settings.json as "yyyy-MM-dd".
    var rollUpSince: DayKey?
    /// Weeks start on Monday unless the user chooses Sunday.
    var weekStartsOnSunday = false
    var selectedCalendarIDs: [String]?
    private(set) var weekLoadError: String?
    private(set) var settingsLoadError: String?

    var persistenceError: String? { weekLoadError ?? settingsLoadError }
    /// Set when saving starts failing (the device is full, say), so the user is told once.
    /// The next successful save, which writes everything, clears it.
    private(set) var saveError: String?
    /// Whether saves are failing, for a lasting notice after the alert is dismissed.
    private(set) var isSaveFailing = false

    /// The viewed week: the saved one, or, for a week that hasn't been saved (a future
    /// week nobody has edited yet), its preview. Editing a preview saves it.
    var selectedWeek: Week? {
        if let wi = storedWeekIndex(startingOn: weekStartDay(containing: selectedDate)) {
            // A saved later week shows its dates' next ones too (`withNextDates`).
            guard isFutureWeek(weeks[wi]) else { return weeks[wi] }
            if let shown = foreseenCache[weeks[wi].startDay], shown.id == weeks[wi].id { return shown }
            let shown = withNextDates(weeks[wi])
            foreseenCache[weeks[wi].startDay] = shown
            return shown
        }
        guard persistenceError == nil else { return nil }
        return previewWeek(for: selectedDate)
    }

    var shouldShowWelcome: Bool {
        !hasSeenWelcome
    }

    var colorScheme: ColorScheme? {
        switch appearanceMode {
        case .system, .seasonal: nil  // Seasonal has light and dark palettes
        case .light: .light
        case .dark, .retro: .dark
        }
    }

    private let fileURL: URL
    private let settingsURL: URL
    private let defaults: UserDefaults
    /// The current moment and calendar (with its time zone). Injectable so tests decide
    /// what "today" is instead of depending on the real date.
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let calendarProvider: () -> Calendar

    /// The calendar for week dates: Gregorian, in the provided calendar's time zone, so
    /// a device set to the Japanese, Buddhist, Hebrew or another calendar still finds
    /// the same weeks.
    var calendar: Calendar { .weekDates(in: calendarProvider().timeZone) }

    /// `directory` and `defaults` are injectable so tests never touch the app's real data;
    /// `appVersion` so they decide which version is launching (What's New).
    init(directory: URL = .documentsDirectory, defaults: UserDefaults = .standard,
         now: @escaping () -> Date = { Date() }, calendar: @escaping () -> Calendar = { .current },
         appVersion: String = AppInfo.version()) {
        fileURL = directory.appending(path: "checklist.json")
        settingsURL = directory.appending(path: "settings.json")
        self.defaults = defaults
        self.now = now
        calendarProvider = calendar
        selectedDate = now()
        if let stored = defaults.dictionary(forKey: Self.editTimesKey) as? [String: Double] {
            categoryEditTimes = stored.mapValues { Date(timeIntervalSince1970: $0) }
        }
        // Read before loading sets it: every launch since 1.0 left it, a new install hasn't.
        let launchedBefore = defaults.object(forKey: "didMigrateStarters_v1") != nil
        updatedFromBefore12 = (defaults.string(forKey: Self.lastLaunchedVersionKey) ?? (launchedBefore ? "1.0" : nil))
            .map { WhatsNew.isVersion($0, olderThan: "1.2") } ?? false
        loadAndPrepare()
        noteLaunchForWhatsNew(appVersion: appVersion, launchedBefore: launchedBefore)
    }

    /// This launch is the first since an update from a version before 1.2, until what that
    /// version showed is kept (`keepWhatBefore12Showed`).
    @ObservationIgnored private var updatedFromBefore12 = false

    /// The version launching, recorded once its data has loaded (`noteLaunchForWhatsNew`): a
    /// launch that couldn't load it hasn't kept what 1.1 showed yet, and recorded, the next
    /// launch took it as done (the code review).
    @ObservationIgnored private var versionToRecord: String?

    /// The first launch after an update from before 1.2, once: what that version showed stays.
    /// - Each card's tasks are saved in the order it showed them, those with a day first in
    ///   the week's order of days (pinned ones first either way, as now), since 1.2 shows them
    ///   as saved (a day moves nothing, the user, 2026-11-22). Left as saved, "Trash out ·
    ///   Today" went from first to third after the update, with no word (the 2026-11-26 review).
    /// - A Week goal with Step on Auto keeps its step, the target ÷ 7 rounded up (or ÷ its Days,
    ///   `ChecklistTask.init(from:)`), as a typed Step where 1.2's easy step differs: "Read 300
    ///   pages" went by +43, then +50 (the code review; the user, 2026-11-28: updaters keep it).
    private func keepWhatBefore12Showed() {
        guard updatedFromBefore12 else { return }
        updatedFromBefore12 = false
        let first = firstWeekday
        var changed = false
        for wi in weeks.indices {
            for ci in weeks[wi].categories.indices {
                for ti in weeks[wi].categories[ci].tasks.indices {
                    let task = weeks[wi].categories[ci].tasks[ti]
                    guard task.taskType == .goal, !task.isDayGoal, task.goalStep == nil,
                          let target = task.goalTarget, target.isFinite, target > 0 else { continue }
                    let shown = max(1, (target / 7 - 1e-9).rounded(.up))
                    guard shown != task.goalStepOrAutomatic else { continue }
                    weeks[wi].categories[ci].tasks[ti].goalStep = shown
                    changed = true
                }
            }
        }
        for wi in weeks.indices {
            for ci in weeks[wi].categories.indices {
                let tasks = weeks[wi].categories[ci].tasks
                let shown = tasks.enumerated().sorted {
                    let a = $0.element.dayOfWeek.map { Weekday.offset($0, firstWeekday: first) } ?? 7
                    let b = $1.element.dayOfWeek.map { Weekday.offset($0, firstWeekday: first) } ?? 7
                    return (a, $0.offset) < (b, $1.offset)
                }.map(\.element)
                guard shown.map(\.id) != tasks.map(\.id) else { continue }
                weeks[wi].categories[ci].tasks = shown
                changed = true
            }
        }
        if changed { save() }
    }

    // MARK: - What's New

    /// The header's "What's New" button shows (`WhatsNew`): for someone who updated from a
    /// version before `WhatsNew.version` (not a new install), until they've opened it from
    /// there `WhatsNew.buttonOpens` times. Settings always has What's New.
    private(set) var showsWhatsNewButton = false

    /// UserDefaults: the version last launched (none before 1.1), the What's New waiting to be
    /// seen from the button, and how many times the button has opened it.
    private static let lastLaunchedVersionKey = "lastLaunchedVersion"
    private static let whatsNewPendingKey = "whatsNewPending"
    private static let whatsNewOpensKey = "whatsNewButtonOpens"

    /// This launch is a version's first (a new install too): no rating ask in it (`shouldAskForRating`).
    @ObservationIgnored private(set) var isFirstLaunchOfVersion = false

    private func noteLaunchForWhatsNew(appVersion: String, launchedBefore: Bool) {
        isFirstLaunchOfVersion = defaults.string(forKey: Self.lastLaunchedVersionKey) != appVersion
        #if DEBUG
        // `-demoWhatsNew`: as if just updated, the button not yet opened.
        if ProcessInfo.processInfo.arguments.contains("-demoWhatsNew") {
            defaults.set(WhatsNew.version, forKey: Self.whatsNewPendingKey)
            defaults.set(0, forKey: Self.whatsNewOpensKey)
            showsWhatsNewButton = true
            return
        }
        #endif
        // Before 1.1 nothing recorded the version: an earlier launch means 1.0.x.
        let previous = defaults.string(forKey: Self.lastLaunchedVersionKey) ?? (launchedBefore ? "1.0" : nil)
        if let previous, WhatsNew.isVersion(previous, olderThan: WhatsNew.version),
           !WhatsNew.isVersion(appVersion, olderThan: WhatsNew.version),
           defaults.string(forKey: Self.whatsNewPendingKey) != WhatsNew.version {
            defaults.set(WhatsNew.version, forKey: Self.whatsNewPendingKey)
            defaults.set(0, forKey: Self.whatsNewOpensKey)
        }
        if settingsLoadError == nil, weekLoadError == nil {
            defaults.set(appVersion, forKey: Self.lastLaunchedVersionKey)
        } else {
            versionToRecord = appVersion
        }
        showsWhatsNewButton = defaults.string(forKey: Self.whatsNewPendingKey) == WhatsNew.version
            && defaults.integer(forKey: Self.whatsNewOpensKey) < WhatsNew.buttonOpens
    }

    /// The header's button opened What's New. True when that was its last time (the button
    /// goes once the sheet closes: `finishWhatsNewFromButton`).
    func whatsNewOpenedFromButton() -> Bool {
        let opens = defaults.integer(forKey: Self.whatsNewOpensKey) + 1
        defaults.set(opens, forKey: Self.whatsNewOpensKey)
        return opens >= WhatsNew.buttonOpens
    }

    /// The sheet the button opened has closed: the button goes if it's been opened enough.
    func finishWhatsNewFromButton() {
        guard defaults.integer(forKey: Self.whatsNewOpensKey) >= WhatsNew.buttonOpens else { return }
        defaults.removeObject(forKey: Self.whatsNewPendingKey)
        showsWhatsNewButton = false
    }

    /// Launched with throwaway data (UI tests, screenshots: `-isolatedData`, `-isolatedDataID`,
    /// `-demoData`; Debug builds only): no notification permission prompt, no reminders.
    static var launchesWithThrowawayData: Bool {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        return arguments.contains("-isolatedData") || arguments.contains("-isolatedDataID") || launchesWithDemoData
        #else
        return false
        #endif
    }

    /// The app's store, or one backed by throwaway storage when UI tests pass
    /// `-isolatedData`, so they never touch the simulator's real data.
    /// `-isolatedDataID <name>` reuses the same throwaway storage across launches.
    /// `-demoData` also uses throwaway storage, filled with sample tasks.
    /// Debug builds only.
    static func makeDefault() -> ChecklistStore {
        #if !DEBUG
        return realStore()
        #else
        let arguments = ProcessInfo.processInfo.arguments
        let reusableID = arguments.firstIndex(of: "-isolatedDataID").flatMap { arguments.indices.contains($0 + 1) ? arguments[$0 + 1] : nil }
        let demo = launchesWithDemoData
        guard arguments.contains("-isolatedData") || reusableID != nil || demo else { return realStore() }
        let directory = FileManager.default.temporaryDirectory.appending(path: "isolated-\(reusableID ?? UUID().uuidString)")
        let hadData = FileManager.default.fileExists(atPath: directory.appending(path: "checklist.json").path)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent) ?? .standard,
                                   // `-demoToday` with saved test data too, so a UI test can come back a week later.
                                   now: demo || arguments.contains("-demoToday") ? demoClock() : { Date() })
        // App Store screenshots: sample tasks, no onboarding (DemoData.swift). With
        // `-isolatedDataID` too, only its first launch fills the week; later ones keep what was
        // added since and take only `-demoAppearance` (the website's flow screenshots, 2026-12-05:
        // a goal set in Dark, a list made in Retro, both seen again in Seasonal).
        if demo {
            if reusableID != nil && hadData { store.applyDemoAppearance() } else { store.fillWithDemoData() }
        }
        // Throwaway data never goes online: page names only as `-fakeLinkNames` makes them up.
        store.linkNamer = arguments.contains("-fakeLinkNames") ? FakeLinkNamer() : nil
        return store
        #endif
    }

    /// The store on the app's own data, which looks up page names for links.
    private static func realStore() -> ChecklistStore {
        let store = ChecklistStore()
        store.linkNamer = WebPageLinkNamer()
        return store
    }

    /// Init order matters: settings → seed starter templates → weeks → current week.
    /// Stops at the first unreadable file so defaults never overwrite it.
    private func loadAndPrepare() {
        loadSettings()
        guard settingsLoadError == nil else { return }
        seedStarterTemplates()
        load()
        guard weekLoadError == nil else { return }
        inferWeekStartFromSavedWeeks()
        keepWhatBefore12Showed()
        if let version = versionToRecord {
            defaults.set(version, forKey: Self.lastLaunchedVersionKey)
            versionToRecord = nil
        }
        // The current week, in the middle (see `midweek`); also after Retry or Start Fresh
        // on another day than the app was opened on.
        selectedDate = midweek(weekStartDay(containing: now()))
        saveThisWeekOnlyCategories()
        makeThisWeekOnlyCardsOneTime()
        pruneEditTimes()
        let currentWeek = ensureWeekExists(for: now())
        migrateStartersIfNeeded(into: currentWeek)
        syncWithPreviousWeek(for: now())
        removeExpiredTasks()
    }

    /// The saved weeks say which day weeks start on: they always move with the setting, so
    /// when the two disagree the setting is the one that's wrong. That happens without
    /// settings.json (Start Fresh after it couldn't be read), or when a week-start change
    /// saved one file but not the other (a full device). Trusting the setting would hide
    /// every saved week and build a new current week. The most recent week's weekday says.
    private func inferWeekStartFromSavedWeeks() {
        guard let latest = weeks.first else { return }
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let sunday = gregorian.component(.weekday, from: latest.startDay.date(in: calendar)) == 1
        guard sunday != weekStartsOnSunday else { return }
        weekStartsOnSunday = sunday
        saveSettings()
    }

    /// Adds each starter category to Saved Categories once. A starter the user later
    /// removes or renames isn't added back; one added in an app update is offered once.
    private func seedStarterTemplates() {
        guard let offered = offeredStarterNames else {
            // First launch, or settings from before this was tracked (every starter was
            // added then, so any that are missing were removed by the user).
            if savedCategories.isEmpty { savedCategories = CategoryTemplate.starters }
            offeredStarterNames = CategoryTemplate.starters.map(\.name)
            saveSettings()
            return
        }
        let newStarters = CategoryTemplate.starters.filter { !offered.contains($0.name) }
        guard !newStarters.isEmpty else { return }
        for starter in newStarters where !Self.containsName(starter.name, in: savedCategories.map(\.name)) {
            savedCategories.append(CategoryTemplate(name: starter.name, symbol: starter.symbol))
        }
        offeredStarterNames = offered + newStarters.map(\.name)
        saveSettings()
    }

    /// One-time migration: add missing starters to current week
    private func migrateStartersIfNeeded(into currentWeek: Week) {
        if !defaults.bool(forKey: "didMigrateStarters_v1") {
            if let wi = weeks.firstIndex(where: { $0.id == currentWeek.id }) {
                var didAddToWeek = false
                for starter in CategoryTemplate.starters {
                    if !weeks[wi].categories.contains(where: { $0.name == starter.name }) {
                        weeks[wi].categories.append(Category(name: starter.name, symbol: starter.symbol))
                        didAddToWeek = true
                    }
                }
                if didAddToWeek { save() }
            }
            defaults.set(true, forKey: "didMigrateStarters_v1")
        }
    }

    // MARK: - Persistence

    func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path()) else {
            weekLoadError = nil
            return
        }
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            decoder.userInfo[.weekCalendar] = calendar
            decoder.userInfo[.firstWeekday] = firstWeekday
            weeks = try decoder.decode([Week].self, from: data)
            sortWeeks()
            weekLoadError = nil
            var needsSave = !weeks.isEmpty && data.range(of: Data("\"startDay\"".utf8)) == nil
            // Weeks saved before the final-sync flag: only future ones still need their
            // final sync. Current and past weeks are the user's as they are.
            for wi in weeks.indices where weeks[wi].didFinalSync == nil {
                weeks[wi].didFinalSync = !isFutureWeek(weeks[wi])
                needsSave = true
            }
            // Weeks saved before they had a start day just got one, worked out in this
            // time zone. Saving now means a later time-zone change can't shift them.
            if needsSave { save() }
        } catch {
            weekLoadError = "Your saved weeks could not be opened. The file has not been changed."
            Self.log.error("Failed to load weeks: \(error)")
        }
    }

    func retryLoadingData() {
        loadAndPrepare()
    }

    /// Starts over when a data file can't be read: the unreadable file is renamed (kept
    /// beside the others, never deleted) and the app continues without it.
    func setAsideUnreadableData() {
        let stamp = Int(now().timeIntervalSince1970)
        for (error, url) in [(weekLoadError, fileURL), (settingsLoadError, settingsURL)] where error != nil {
            let name = url.deletingPathExtension().lastPathComponent
            let kept = url.deletingLastPathComponent().appending(path: "\(name)-unreadable-\(stamp).json")
            try? FileManager.default.moveItem(at: url, to: kept)
        }
        loadAndPrepare()
    }

    func dismissSaveError() {
        saveError = nil
    }

    private enum DataFile { case weeks, settings }

    /// Files whose last save failed. The warning clears only when both have saved, so a
    /// small settings save succeeding can't hide that tasks weren't saved.
    @ObservationIgnored private var failedSaves: Set<DataFile> = []

    private func reportSave(_ error: Error?, for file: DataFile) {
        if let error {
            Self.log.error("Failed to save \(file == .weeks ? "weeks" : "settings"): \(error)")
            // Only the first failure alerts; later ones (every tap, while the device is
            // full) leave the lasting notice to say it.
            if failedSaves.isEmpty {
                saveError = "Your latest changes couldn't be saved. If your device is low on storage, free up some space; everything is saved again with your next change."
            }
            failedSaves.insert(file)
            isSaveFailing = true
            return
        }
        guard failedSaves.remove(file) != nil || !failedSaves.isEmpty else { return }
        // This file saved, so there may be room again: retry the other one.
        if failedSaves.contains(.weeks) { save() } else if failedSaves.contains(.settings) { saveSettings() }
        if failedSaves.isEmpty {
            saveError = nil
            isSaveFailing = false
        }
    }

    /// `keepsUndo`: a save of sync's own results, which doesn't end a delete's Undo (going
    /// to another week syncs it; the next sync makes again what undoing loses).
    func save(keepsUndo: Bool = false) {
        guard persistenceError == nil else { return }
        // Any other change ends the chance to undo the last delete: putting the old
        // weeks back would undo that change too.
        if !isSavingDelete && !keepsUndo { clearUndo() }
        unsavedPreviewID = nil
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(weeks)
            try data.write(to: fileURL, options: .atomic)
            reportSave(nil, for: .weeks)
        } catch {
            reportSave(error, for: .weeks)
        }
    }

    // MARK: - Settings Persistence

    private struct Settings: Codable {
        var savedCategories: [CategoryTemplate]
        var appearanceMode: AppearanceMode
        var retroColor: RetroColor?
        var hasSeenWelcome: Bool
        // Optional so settings saved before calendar integration still load.
        var calendarEventsEnabled: Bool?
        var selectedCalendarIDs: [String]?
        var weekStartsOnSunday: Bool?
        var offeredStarterNames: [String]?
        var removedSavedCategoryNames: [String]?
        /// A raw string, so a value from a newer version reads as Manual instead of
        /// making the whole settings file unreadable.
        var categorySort: String?
        var remindsBeforeExpiry: Bool?
        var expiryReminderDaysBefore: Int?
        var expiryReminderTime: Int?
        var alertsAtTaskTimes: Bool?
        var snoozedAlerts: [SnoozedAlert]?
        var sortsCheckedItems: Bool?
        /// "yyyy-MM-dd", a string so an odd one can't make the file unreadable.
        var lastRollUpWeek: String?
        var rollUpSince: String?
    }

    func loadSettings() {
        didFindSettingsFile = FileManager.default.fileExists(atPath: settingsURL.path())
        guard didFindSettingsFile else {
            settingsLoadError = nil
            return
        }
        do {
            let data = try Data(contentsOf: settingsURL)
            let settings = try JSONDecoder().decode(Settings.self, from: data)
            savedCategories = settings.savedCategories
            appearanceMode = settings.appearanceMode
            retroColor = settings.retroColor ?? .green
            hasSeenWelcome = settings.hasSeenWelcome
            calendarEventsEnabled = settings.calendarEventsEnabled ?? false
            selectedCalendarIDs = settings.selectedCalendarIDs
            weekStartsOnSunday = settings.weekStartsOnSunday ?? false
            offeredStarterNames = settings.offeredStarterNames
            removedSavedCategoryNames = settings.removedSavedCategoryNames ?? []
            categorySort = settings.categorySort.flatMap(CategorySortOrder.init(rawValue:)) ?? .manual
            remindsBeforeExpiry = settings.remindsBeforeExpiry ?? true
            expiryReminderDaysBefore = settings.expiryReminderDaysBefore.flatMap { (0...3).contains($0) ? $0 : nil } ?? 1
            expiryReminderTime = settings.expiryReminderTime.flatMap { (0..<24 * 60).contains($0) ? $0 : nil } ?? ExpiryReminder.defaultTime
            alertsAtTaskTimes = settings.alertsAtTaskTimes ?? true
            snoozedAlerts = settings.snoozedAlerts ?? []
            sortsCheckedItems = settings.sortsCheckedItems ?? true
            lastRollUpWeek = settings.lastRollUpWeek.flatMap(DayKey.init(saved:))
            rollUpSince = settings.rollUpSince.flatMap(DayKey.init(saved:))
            settingsLoadError = nil
        } catch {
            settingsLoadError = "Your settings could not be opened. The file has not been changed."
            Self.log.error("Failed to load settings: \(error)")
        }
    }

    func saveSettings() {
        guard persistenceError == nil else { return }
        do {
            let settings = Settings(
                savedCategories: savedCategories,
                appearanceMode: appearanceMode,
                retroColor: retroColor,
                hasSeenWelcome: hasSeenWelcome,
                calendarEventsEnabled: calendarEventsEnabled,
                selectedCalendarIDs: selectedCalendarIDs,
                weekStartsOnSunday: weekStartsOnSunday,
                offeredStarterNames: offeredStarterNames,
                removedSavedCategoryNames: removedSavedCategoryNames,
                categorySort: categorySort.rawValue,
                remindsBeforeExpiry: remindsBeforeExpiry,
                expiryReminderDaysBefore: expiryReminderDaysBefore,
                expiryReminderTime: expiryReminderTime,
                alertsAtTaskTimes: alertsAtTaskTimes,
                snoozedAlerts: snoozedAlerts,
                sortsCheckedItems: sortsCheckedItems,
                lastRollUpWeek: lastRollUpWeek?.description,
                rollUpSince: rollUpSince?.description
            )
            let data = try JSONEncoder().encode(settings)
            try data.write(to: settingsURL, options: .atomic)
            reportSave(nil, for: .settings)
        } catch {
            reportSave(error, for: .settings)
        }
    }

    func dismissWelcome() {
        hasSeenWelcome = true
        saveSettings()
    }

    func setAppearance(_ mode: AppearanceMode) {
        appearanceMode = mode
        saveSettings()
    }

    func setRetroColor(_ color: RetroColor) {
        retroColor = color
        saveSettings()
    }

    var firstWeekday: Int { weekStartsOnSunday ? Week.sunday : Week.monday }

    /// Start of the week containing `date`, honoring the week-start setting.
    func startOfWeek(containing date: Date) -> Date {
        Week.startOfWeek(containing: date, firstWeekday: firstWeekday, calendar: calendar)
    }

    /// The day the week containing `date` starts on, in the current time zone.
    func weekStartDay(containing date: Date) -> DayKey {
        DayKey(startOfWeek(containing: date), in: calendar)
    }

    /// Noon in the middle of the week starting on `day`: the moment `selectedDate` holds.
    /// The week's first midnight could fall into the week before when the time zone moves
    /// west (Monday 00:00 in New York is Sunday 23:00 in Chicago); noon on its fourth day
    /// stays in the week through any time-zone change.
    func midweek(_ day: DayKey) -> Date {
        let calendar = calendar
        let start = day.adding(days: 3).date(in: calendar)
        return calendar.date(byAdding: .hour, value: 12, to: start) ?? start
    }

    // MARK: - Week Status

    /// Today, in the current time zone.
    private var today: DayKey { DayKey(now(), in: calendar) }

    /// The store's current moment: `Date()`, or what tests (and `-demoToday`) set.
    /// Views use it for today so the day strip and the events list agree with the store.
    var currentDate: Date { now() }

    /// Whether today falls within the week (any week start day).
    func isCurrentWeek(_ week: Week) -> Bool {
        let today = today
        return week.startDay <= today && today < week.startDay.adding(days: 7)
    }

    func isFutureWeek(_ week: Week) -> Bool { week.startDay > today }

    /// Past weeks are read-only.
    func isPastWeek(_ week: Week) -> Bool { !isCurrentWeek(week) && !isFutureWeek(week) }

    /// The saved week starting on `day`, if any.
    private func storedWeekIndex(startingOn day: DayKey) -> Int? {
        weeks.firstIndex { $0.startDay == day }
    }

    /// Where the viewed week is in `weeks`, ready to change. A week that's only a preview
    /// is saved first (the first edit is what makes a future week real). Nil for past
    /// weeks, which are read-only, and when data couldn't be loaded.
    private func editableSelectedWeekIndex() -> Int? {
        guard persistenceError == nil, let week = selectedWeek, !isPastWeek(week) else { return nil }
        if let wi = weeks.firstIndex(where: { $0.id == week.id }) {
            // A saved week that became current while it was on screen (the app stayed
            // open into a new week) gets its final sync before the user's first edit,
            // so the sync can't undo that edit later.
            if weeks[wi].didFinalSync == false && !isFutureWeek(weeks[wi]) { syncWithPreviousWeek(for: selectedDate) }
            return wi
        }
        // (Not the dates' next ones it shows: those come when the date before has gone by.)
        var saved = withoutNextDates(week)
        saved.didFinalSync = !isFutureWeek(week)
        weeks.append(saved)
        unsavedPreviewID = saved.id
        sortWeeks()
        return weeks.firstIndex { $0.id == week.id }
    }

    /// Changes the week start day. Every saved week moves by the same number of days, so
    /// its tasks stay with it, the selected week stays selected, and the week containing
    /// today stays the current week: usually one day (Monday ↔ the Sunday before it), but
    /// six on a Sunday, which ends a Monday week and starts a Sunday one. One-time and
    /// carry-over tasks with a date or a day keep their real date (`keepDatesAfterWeekShift`),
    /// as do Day goals' amounts (`keepGoalDaysAfterWeekShift`), and Last Week's record of the
    /// week it last opened in moves with the weeks.
    func setWeekStartsOnSunday(_ sunday: Bool) {
        guard sunday != weekStartsOnSunday, persistenceError == nil else { return }
        let oldFirstWeekday = firstWeekday
        let oldStart = startOfWeek(containing: now())
        let newStart = Week.startOfWeek(containing: now(), firstWeekday: sunday ? Week.sunday : Week.monday,
                                        calendar: calendar)
        let shift = Calendar.weekDates(in: calendar.timeZone)
            .dateComponents([.day], from: oldStart, to: newStart).day ?? (sunday ? -1 : 1)
        let selectedStart = selectedWeek.map { midweek($0.startDay.adding(days: shift)) }
        weeks = weeks.map { week in
            var moved = week
            moved.startDay = week.startDay.adding(days: shift)
            return moved
        }
        weekStartsOnSunday = sunday
        keepGoalDaysAfterWeekShift(shift: shift)
        // The week Last Week last opened by itself in is the same week, under its new first
        // day: unmoved, it opened again that week (the 2026-11-26 review).
        lastRollUpWeek = lastRollUpWeek?.adding(days: shift)
        rollUpSince = rollUpSince?.adding(days: shift)
        // Previews were for the old days: one kept could hand its ID to a saved week's day.
        previewCache.removeAll()
        lastPreviews.removeAll()
        if let selectedStart { selectedDate = selectedStart }
        save()
        saveSettings()
        ensureWeekExists(for: now())
        keepGoalStartsAfterWeekShift(shift: shift, oldFirstWeekday: oldFirstWeekday)
        keepDatesAfterWeekShift(shift: shift, oldFirstWeekday: oldFirstWeekday)
        decideDayGoalsAfterWeekShift()
        // A saved future week may have just become current.
        syncWithPreviousWeek(for: now())
    }

    /// After a week-start change, last: whether a Day goal is met follows its days and open
    /// days, in this week and later ones (a goal done on Sunday and Thursday stayed checked off
    /// at 1 of 2 days: the regression review; decided before its open days were, one met on
    /// 4 of 4 stayed unchecked: the code review). A past week keeps what it finished (the user,
    /// 2026-11-28): re-decided, last week's goal finished on Sunday and Thursday was carried
    /// into this week, and stayed there after switching back.
    private func decideDayGoalsAfterWeekShift() {
        let current = weekStartDay(containing: now())
        var changed = false
        for wi in weeks.indices where weeks[wi].startDay >= current {
            for ci in weeks[wi].categories.indices {
                for ti in weeks[wi].categories[ci].tasks.indices {
                    let task = weeks[wi].categories[ci].tasks[ti]
                    guard task.taskType == .goal, task.isDayGoal, task.isCompleted != task.goalIsComplete else { continue }
                    weeks[wi].categories[ci].tasks[ti].isCompleted = task.goalIsComplete
                    changed = true
                }
            }
        }
        if changed { save() }
    }

    /// After a week-start change: a Day goal set up partway through its week still counts from
    /// the day it was set up (`goalOpenWeekdays`), to the week's new last day. After Monday →
    /// Sunday, a goal set up on Wednesday lit Tuesday, dimmed Sunday and Monday, and kept 5 days
    /// where Wed–Sat is 4 (Nadia, the conflicts study, 2026-11-25). One set up before its
    /// week's new first day counts the whole week.
    private func keepGoalStartsAfterWeekShift(shift: Int, oldFirstWeekday: Int) {
        guard shift != 0 else { return }
        for wi in weeks.indices {
            let start = weeks[wi].startDay, oldStart = start.adding(days: -shift)
            for ci in weeks[wi].categories.indices {
                for ti in weeks[wi].categories[ci].tasks.indices {
                    guard let open = weeks[wi].categories[ci].tasks[ti].goalOpenWeekdays, !open.isEmpty else { continue }
                    // The day it was set up: its first open day in the old week.
                    let offsets = open.map { Weekday.offset($0, firstWeekday: oldFirstWeekday) }
                    let setUp = oldStart.adding(days: offsets.min() ?? 0)
                    let weekday = calendar.component(.weekday, from: setUp.date(in: calendar))
                    weeks[wi].categories[ci].tasks[ti].goalOpenWeekdays = setUp <= start || setUp > start.adding(days: 6) ? nil
                        : ChecklistTask.openWeekdays(from: weekday, firstWeekday: firstWeekday)
                }
            }
        }
    }

    /// After a week-start change (`shift`, the days each week moved): a goal's amounts keep
    /// their dates. Kept by weekday, left as they were they landed on the new week's day of that
    /// name: a glass logged on Sunday showed on the coming Sunday, and after a switch on a
    /// Sunday, Monday–Saturday's on next week's, done ahead (the 2026-11-26 review). An amount
    /// whose date is no longer in its task's week is kept off the week (`goalOffWeekProgress`),
    /// still in the total; one whose date is in the week again goes back onto its day, so
    /// switching back restores every day. Nothing moves between weeks (the user, 2026-11-27:
    /// moving them to the copy in the week holding the date lost the days of a goal's first
    /// week, which has none before it). Whether it's met is decided last
    /// (`decideDayGoalsAfterWeekShift`).
    private func keepGoalDaysAfterWeekShift(shift: Int) {
        guard shift != 0 else { return }
        for wi in weeks.indices {
            let start = weeks[wi].startDay
            for ci in weeks[wi].categories.indices {
                for ti in weeks[wi].categories[ci].tasks.indices {
                    layOutGoalDays(&weeks[wi].categories[ci].tasks[ti], from: start.adding(days: -shift), to: start)
                }
            }
        }
    }

    /// A goal's amounts, each on its date, laid out for the week starting `start`: that week's
    /// days by weekday, the rest off the week (`goalOffWeekProgress`). `oldStart` is the first
    /// day of the week its days were for.
    private func layOutGoalDays(_ task: inout ChecklistTask, from oldStart: DayKey, to start: DayKey) {
        guard task.taskType == .goal, task.goalDayProgress != nil || task.goalOffWeekProgress != nil else { return }
        // Every amount with its date: the old week's days, and those already off it.
        var dated: [DayKey: Double] = [:]
        if let days = task.goalDayProgress, days.count == 7 {
            for offset in 0..<7 {
                let date = oldStart.adding(days: offset)
                let amount = days[calendar.component(.weekday, from: date.date(in: calendar)) - 1]
                if amount > 0 { dated[date, default: 0] += amount }
            }
        }
        for (key, amount) in task.goalOffWeekProgress ?? [:] {
            if let date = DayKey(saved: key) { dated[date, default: 0] += amount }
        }
        var days = Array(repeating: 0.0, count: 7)
        var off: [String: Double] = [:]
        for (date, amount) in dated {
            if date >= start, date <= start.adding(days: 6) {
                let weekday = calendar.component(.weekday, from: date.date(in: calendar))
                days[weekday - 1] = GoalUnitKind.cleaned(days[weekday - 1] + amount)
            } else {
                off[date.description] = GoalUnitKind.cleaned(amount)
            }
        }
        task.goalDayProgress = days.allSatisfy { $0 == 0 } ? nil : days
        task.goalOffWeekProgress = off.isEmpty ? nil : off
    }

    /// After a week-start change: a one-time task in a current or later week keeps its real
    /// date, its date or the day it was for in its old week. Where that date isn't in the
    /// task's week any more, the task goes into the week that holds it, into the card of the
    /// same name, unpinned as a task moved to its date's week is (that card may have its
    /// two) (the 2026-11-15 review: a task dated next Thursday was left in a week after its
    /// date and expired, and a day task moved a week late). Dates gone by are left as they
    /// are. So does a carry-over task of the user's own (not a carried or repeating copy, which
    /// stays in its week), unless the week that holds its date already has a task of its line
    /// other than its own untouched copy, which it takes the place of (next week saved early,
    /// as a task for a day gone by does: the 1.2 review's F3, the task stayed on a day gone by):
    /// a day, or a date now before its week (one after it is where it carries over until then). New
    /// tasks carry over in 1.2, and one for a day gone by, put in next week, stayed a week late
    /// when weeks then started on Sunday (the 2026-11-26 review). Repeating tasks and copies
    /// already span the weeks; sync and expiry sort them out. A Just this week card holding
    /// such a task stops being just this week (as a date
    /// after its week does in `setTaskDate`), so the later week gets the card back and the
    /// task goes there too, like a regular card's. Where it still can't (a date now before
    /// its week), it stays where it is, not late, without a date that would expire it.
    private func keepDatesAfterWeekShift(shift: Int, oldFirstWeekday: Int) {
        guard shift != 0 else { return }
        var moves: [(task: ChecklistTask, name: String, from: DayKey, to: DayKey, real: DayKey)] = []
        // A carry-over task's own untouched copies it takes the place of: week, copy.
        var replaced: [(week: DayKey, copy: UUID, task: UUID)] = []
        // Each saved week's tasks by line, for a carry-over task whose date's week already has
        // it: worked out only when there's such a task (the code review: every task's line, on
        // every switch).
        let hasOwnCarryOver = weeks.contains { week in
            week.categories.contains { $0.tasks.contains { $0.mode == .carryOver && $0.copiedFrom == nil && ($0.expiresOn != nil || $0.dayOfWeek != nil) } }
        }
        let lines = hasOwnCarryOver ? TaskLines(weeks) : nil
        var linesIn: [DayKey: [UUID: [ChecklistTask]]] = [:]
        if let lines {
            for week in weeks { linesIn[week.startDay] = Dictionary(grouping: week.categories.flatMap(\.tasks), by: { lines.first(of: $0.id) }) }
        }
        func tasksOfLine(_ task: ChecklistTask, inWeek start: DayKey) -> [ChecklistTask] {
            guard let lines else { return [] }
            return linesIn[start]?[lines.first(of: task.id)] ?? []
        }
        for wi in weeks.indices {
            let start = weeks[wi].startDay, oldStart = start.adding(days: -shift)
            guard max(start, oldStart).adding(days: 6) >= today else { continue }
            for ci in weeks[wi].categories.indices {
                let name = weeks[wi].categories[ci].name
                weeks[wi].categories[ci].tasks.removeAll { task in
                    // Never a carried or repeating copy, even one given a day: moved, its line's
                    // source was carried in again behind it, twice (the code review).
                    let ownCarryOver = task.mode == .carryOver && task.copiedFrom == nil
                    guard task.mode == .oneTime || ownCarryOver,
                          let real = task.expiresOn ?? task.dayOfWeek.map({
                              oldStart.adding(days: Weekday.offset($0, firstWeekday: oldFirstWeekday)) }),
                          real >= today, real < start || real > start.adding(days: 6) else { return false }
                    let to = weekOfDate(real)
                    if task.mode == .carryOver {
                        guard real < start || task.expiresOn == nil else { return false }
                        let there = tasksOfLine(task, inWeek: to)
                        if !there.isEmpty {
                            // Only its own untouched copy there: the task takes its place.
                            guard there.count == 1, let copy = there.first, copy.carriedFrom == task.id,
                                  !copy.isUserEdited, !copy.isStartedCopy else { return false }
                            replaced.append((to, copy.id, task.id))
                        }
                    }
                    moves.append((task, name, start, to, real))
                    return true
                }
            }
        }
        guard !moves.isEmpty else { return }
        // The copies a task takes the place of go, and the copies made from them follow the task.
        for item in replaced {
            for wi in weeks.indices {
                for ci in weeks[wi].categories.indices {
                    if weeks[wi].startDay == item.week { weeks[wi].categories[ci].tasks.removeAll { $0.id == item.copy } }
                    for ti in weeks[wi].categories[ci].tasks.indices where weeks[wi].categories[ci].tasks[ti].carriedFrom == item.copy {
                        weeks[wi].categories[ci].tasks[ti].carriedFrom = item.task
                    }
                }
            }
        }
        // What left the week on screen says so, with Show: "Call grandma" went to next week
        // without a word (Nadia, the conflicts study, 2026-11-25).
        let shownStart = selectedWeek?.startDay
        var movedAway: [(task: ChecklistTask, name: String, to: DayKey, real: DayKey)] = []
        for move in moves {
            var task = move.task
            task.isPinned = false
            // Its amounts keep their dates in the week it goes to: by weekday, last week's
            // Monday showed as next week's, done ahead (the code review).
            layOutGoalDays(&task, from: move.from, to: move.to)
            if addTask(task, toWeekStarting: move.to, categoryNamed: move.name, isEdit: false) != nil {
                if move.from == shownStart { movedAway.append((task, move.name, move.to, move.real)) }
                continue
            }
            guard let wi = storedWeekIndex(startingOn: move.from),
                  let ci = weeks[wi].categories.firstIndex(where: { $0.name == move.name }) else { continue }
            if move.to > move.from, weeks[wi].categories[ci].isThisWeekOnly {
                // Its card was this week's only: it comes back in the later week (sync adds it
                // to a saved one; a preview is built again), and the task goes there.
                keepCategory(wi, ci, for: .carryOver)
                previewCache[move.to] = nil
                if storedWeekIndex(startingOn: move.to) != nil { syncSavedWeek(startingOn: move.to) }
                if addTask(task, toWeekStarting: move.to, categoryNamed: move.name, isEdit: false) != nil { continue }
            }
            task = move.task
            if let date = task.expiresOn, date < move.from {
                task.expiresOn = nil
                task.expirySetOn = nil
            } else {
                task.daySetOn = today
            }
            weeks[wi].categories[ci].tasks.append(task)
        }
        save()
        if let first = movedAway.first {
            let date = first.real.date(in: calendar).formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().locale(.gregorian))
            let week = first.to > (shownStart ?? first.to) ? "the week after" : "the week before"
            stayedNote = StayedNote(
                title: movedAway.count == 1 ? "“\(first.task.title)” moved to \(week)" : "\(movedAway.count) tasks moved to keep their dates",
                detail: movedAway.count == 1
                    ? "It keeps its date, \(date), which is in \(week) now that weeks start on \(weekStartsOnSunday ? "Sunday" : "Monday")."
                    : "Each keeps its date (" + movedAway.map(\.task.title).map { "“\($0)”" }.joined(separator: ", ")
                        + ") now that weeks start on \(weekStartsOnSunday ? "Sunday" : "Monday").",
                show: (first.to, first.name, first.task.id))
        }
    }

    func setRemindsBeforeExpiry(_ reminds: Bool) {
        remindsBeforeExpiry = reminds
        saveSettings()
    }

    /// When expiration reminders come: `daysBefore` a task's date (0…3), at `time`.
    func setExpiryReminder(daysBefore: Int, time: Int) {
        let days = min(max(daysBefore, 0), 3), time = min(max(time, 0), 24 * 60 - 1)
        guard days != expiryReminderDaysBefore || time != expiryReminderTime else { return }
        expiryReminderDaysBefore = days
        expiryReminderTime = time
        saveSettings()
    }

    func setAlertsAtTaskTimes(_ on: Bool) {
        alertsAtTaskTimes = on
        saveSettings()
    }

    /// A time alert's Remind Me in 1 Hour or Tomorrow: the task of `line` alerts once more at
    /// `until`, if it isn't done by then (the user, 2026-12-02). Snoozes gone by are dropped.
    func snoozeAlert(line: UUID, until: Date) {
        let now = now()
        snoozedAlerts = snoozedAlerts.filter { $0.until > now && !($0.line == line && abs($0.until.timeIntervalSince(until)) < 60) }
            + [SnoozedAlert(line: line, until: until)]
        saveSettings()
    }

    func setSortsCheckedItems(_ sorts: Bool) {
        sortsCheckedItems = sorts
        saveSettings()
    }

    func setCalendarEventsEnabled(_ enabled: Bool) {
        calendarEventsEnabled = enabled
        saveSettings()
    }

    func setSelectedCalendarIDs(_ ids: [String]) {
        selectedCalendarIDs = ids
        saveSettings()
    }

    // MARK: - Saved Category Templates

    func addSavedCategory(name: String, symbol: String) {
        let name = Self.cleanName(name)
        guard !name.isEmpty, !Self.containsName(name, in: savedCategories.map(\.name)) else { return }
        clearUndo()  // Undo puts saved categories back too; it mustn't undo this
        appendSavedCategory(name: name, symbol: symbol)
    }

    /// Adds a saved category whose name is clean and free, without ending a delete's Undo:
    /// a deleted category keeps its template this way, and undoing the delete takes the
    /// template back out with everything else.
    private func appendSavedCategory(name: String, symbol: String) {
        savedCategories.append(CategoryTemplate(name: name, symbol: symbol))
        removedSavedCategoryNames.removeAll { Self.cleanName($0).caseInsensitiveCompare(name) == .orderedSame }
        saveSettings()
    }

    func removeSavedCategory(_ templateID: UUID) {
        clearUndo()
        if let name = savedCategories.first(where: { $0.id == templateID })?.name,
           !Self.containsName(name, in: removedSavedCategoryNames) {
            removedSavedCategoryNames.append(name)
        }
        savedCategories.removeAll { $0.id == templateID }
        saveSettings()
    }

    /// Renames a saved category and changes its icon, and its category in this week and
    /// every future week, so they stay linked like renaming a card does. Past weeks keep
    /// the old name. Fails if another saved category, or another category in those weeks,
    /// has the name.
    @discardableResult
    func updateSavedCategory(_ templateID: UUID, name: String, symbol: String) -> Bool {
        let name = Self.cleanName(name)
        guard !name.isEmpty,
              let index = savedCategories.firstIndex(where: { $0.id == templateID }),
              !isSavedCategoryNameTaken(name, excluding: templateID) else { return false }
        let old = savedCategories[index]
        clearUndo()
        savedCategories[index].name = name
        savedCategories[index].symbol = symbol
        saveSettings()
        if old.name != name || old.symbol != symbol,
           weeks.contains(where: { !isPastWeek($0) && $0.categories.contains { $0.name == old.name } }) {
            updateCategories(named: old.name) {
                $0.name = name
                $0.symbol = symbol
            }
        }
        renameDismissedCategory(old.name, to: name)
        moveEditTime(from: old.name, to: name)
        return true
    }

    func moveSavedCategories(fromOffsets source: IndexSet, toOffset destination: Int) {
        clearUndo()
        savedCategories.move(fromOffsets: source, toOffset: destination)
        saveSettings()
    }

    // MARK: - Category Names

    /// Category names are unique, ignoring case and surrounding spaces: weeks and saved
    /// categories match categories by name.
    static func cleanName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func containsName(_ name: String, in names: [String]) -> Bool {
        let name = cleanName(name)
        return names.contains { cleanName($0).caseInsensitiveCompare(name) == .orderedSame }
    }

    /// Whether a new category can't use `name`: a category in the viewed week or a saved
    /// category already has it.
    func isCategoryNameTaken(_ name: String) -> Bool {
        Self.containsName(name, in: (selectedWeek?.categories.map(\.name) ?? []) + savedCategories.map(\.name))
    }

    /// Whether a saved category other than `templateID` has `name`. Renaming one also
    /// renames its category in this and future weeks, so their other categories count too.
    func isSavedCategoryNameTaken(_ name: String, excluding templateID: UUID?) -> Bool {
        var names = savedCategories.filter { $0.id != templateID }.map(\.name)
        if let oldName = savedCategories.first(where: { $0.id == templateID })?.name {
            for week in weeks where !isPastWeek(week) && week.categories.contains(where: { $0.name == oldName }) {
                names += week.categories.map(\.name).filter { $0 != oldName }
            }
        }
        return Self.containsName(name, in: names)
    }

    // MARK: - Week Management

    @discardableResult
    func ensureWeekExists(for date: Date) -> Week {
        finishSkippedWeeks()
        let monday = weekStartDay(containing: date)
        if let wi = storedWeekIndex(startingOn: monday) {
            return weeks[wi]
        }

        var newWeek = makeWeek(startingOn: monday)
        // A week built as the current week is already in sync; a future one isn't yet.
        newWeek.didFinalSync = !isFutureWeek(newWeek)
        weeks.append(newWeek)
        sortWeeks()
        save()
        return newWeek
    }

    /// Builds (but doesn't store) a new week: rolled forward from the most recent
    /// prior week, or seeded from saved templates if there is none.
    private func makeWeek(startingOn monday: DayKey) -> Week {
        var newWeek = Week(startDay: monday)
        if let previousWeek = mostRecentWeekBefore(monday) {
            newWeek.categories = rollForwardCategories(from: previousWeek, cutoff: expiryCutoff(forWeekStarting: monday))
        } else if !isPastWeek(newWeek) {
            // First ever week: seed from saved category templates
            newWeek.categories = savedCategories.map {
                Category(name: $0.name, symbol: $0.symbol)
            }
        }
        // A past week with no week before it is from before Tasquel was used: it has no
        // cards ("Nothing was planned this week"). Seeded from the templates, it showed every
        // saved card, deleted starters and cards made today alike (2026-11-14).
        return newWeek
    }

    /// The week `navigateToDate(_:)` would show for `date`, without creating or
    /// saving anything. Used to draw neighboring weeks while paging.
    func previewWeek(for date: Date) -> Week {
        let monday = weekStartDay(containing: date)
        if let cached = previewCache[monday] { return cached }
        let stored = storedWeekIndex(startingOn: monday).map { weeks[$0] }
        var week = stored ?? makeWeek(startingOn: monday)
        if let source = mostRecentWeekBefore(monday) { week = caughtUp(week, from: source, lines: TaskLines(weeks)) }
        if let last = lastPreviews[monday] {
            if let stored {
                // What sync adds to a saved week (a card it doesn't have, a task copied from
                // the week before) is made anew each time: without the IDs it had, every
                // change to this week rebuilt those cards on the page beside it (2026-11-12).
                if last.id == stored.id { Self.reuseIDs(of: last, in: &week, saved: stored) }
            } else if !weeks.contains(where: { $0.id == last.id }) {
                Self.reuseIDs(of: last, in: &week)
            }
        }
        lastPreviews[monday] = week
        // With its dates' next ones, shown only (not in `lastPreviews`, whose tasks are copies).
        week = withNextDates(week)
        previewCache[monday] = week
        return week
    }

    /// `week` caught up with `source`, the week before it, as viewing it would: copies follow
    /// their sources, deletions reach on, expired tasks go. Changes nothing saved. A past
    /// week stays as it is. `lines` knows the saved weeks and any built ones `source` came from.
    private func caughtUp(_ week: Week, from source: Week, lines: TaskLines) -> Week {
        guard !isPastWeek(week) else { return week }
        var week = week
        if let dismissed = extendedDismissals(of: week, from: source, lines: lines) { week.dismissedCarryOvers = dismissed }
        // A later week follows the week before, whether or not it was once current (see
        // `syncSavedWeek`).
        let isFuture = isFutureWeek(week)
        let cutoff = expiryCutoff(for: week)
        _ = Self.syncTasks(into: &week, from: source, lines: lines, follows: isFuture, addsCategories: isFuture, cutoff: cutoff)
        // As `removeExpiredTasks` does for saved weeks.
        for ci in week.categories.indices { week.categories[ci].tasks.removeAll { $0.isExpired(before: cutoff) } }
        return week
    }

    /// A week as it will be once the weeks before it have caught up in turn. A saved later
    /// week catches up with the week before it only when it's viewed, so an edit made this
    /// week (a check, a new date, a rename, a deleted copy) hasn't reached it yet; previews
    /// catch up from it as saved. This catches each saved later week up from the one before
    /// it as caught up, and builds an unsaved week from the latest of those. The current
    /// week and earlier ones are as saved. Read only: for reminders (2026-11-14). `lines`
    /// learns each week built (one `TaskLines` for every call with the same `memo`).
    func weekAsItWillBe(startingOn monday: DayKey, _ memo: inout [DayKey: Week], lines: TaskLines) -> Week {
        if let week = memo[monday] { return week }
        let stored = storedWeekIndex(startingOn: monday).map { weeks[$0] }
        let week: Week
        if let stored, !isFutureWeek(stored) {
            week = stored
        } else if let before = mostRecentWeekBefore(monday) {
            let source = weekAsItWillBe(startingOn: before.startDay, &memo, lines: lines)
            var built = stored ?? Week(startDay: monday)
            if stored == nil {
                built.categories = rollForwardCategories(from: source, cutoff: expiryCutoff(forWeekStarting: monday))
            }
            week = caughtUp(built, from: source, lines: lines)
        } else {
            week = stored ?? makeWeek(startingOn: monday)
        }
        lines.note(week)
        memo[monday] = week
        return week
    }

    /// Gives a rebuilt preview the IDs of the previous preview of the same week: the week,
    /// its categories (by name), tasks (by the task they copy) and items (by title). For a
    /// saved week (`saved`), only what sync added: what's saved there keeps its own IDs, which
    /// edits find it by. Each earlier ID goes to one thing only (two cards with one name).
    private static func reuseIDs(of last: Week, in week: inout Week, saved: Week? = nil) {
        let savedCategories = Set(saved?.categories.map(\.id) ?? [])
        let savedTasks = Set(saved?.categories.flatMap { $0.tasks.map(\.id) } ?? [])
        let savedItems = Set(saved?.categories.flatMap { $0.tasks.flatMap { $0.subtasks.map(\.id) } } ?? [])
        if saved == nil { week.id = last.id }
        var usedCategories = Set<UUID>()
        for ci in week.categories.indices {
            let category = week.categories[ci]
            let lastCategory = savedCategories.contains(category.id)
                ? last.categories.first { $0.id == category.id }
                : last.categories.first {
                    $0.name == category.name && !savedCategories.contains($0.id) && !usedCategories.contains($0.id)
                }
            guard let lastCategory else { continue }
            usedCategories.insert(lastCategory.id)
            week.categories[ci].id = lastCategory.id
            var usedTasks = Set<UUID>()
            for ti in category.tasks.indices {
                let task = category.tasks[ti]
                let lastTask: ChecklistTask?
                if savedTasks.contains(task.id) {
                    lastTask = lastCategory.tasks.first { $0.id == task.id }
                } else if let source = task.carriedFrom ?? task.repeatsFrom {
                    lastTask = lastCategory.tasks.first {
                        ($0.carriedFrom ?? $0.repeatsFrom) == source && !savedTasks.contains($0.id) && !usedTasks.contains($0.id)
                    }
                } else {
                    lastTask = nil
                }
                guard let lastTask else { continue }
                usedTasks.insert(lastTask.id)
                week.categories[ci].tasks[ti].id = lastTask.id
                var usedItems = Set<UUID>()
                for si in task.subtasks.indices where !savedItems.contains(task.subtasks[si].id) {
                    guard let lastItem = lastTask.subtasks.first(where: {
                        $0.title == task.subtasks[si].title && !savedItems.contains($0.id) && !usedItems.contains($0.id)
                    }) else { continue }
                    usedItems.insert(lastItem.id)
                    week.categories[ci].tasks[ti].subtasks[si].id = lastItem.id
                }
            }
        }
    }

    private func mostRecentWeekBefore(_ day: DayKey) -> Week? {
        weeks
            .filter { $0.startDay < day }
            .max { $0.startDay < $1.startDay }
    }

    private func rollForwardCategories(from source: Week, cutoff: DayKey) -> [Category] {
        source.categories.filter { !$0.isThisWeekOnly }.map { category in
            var newCategory = Category(name: category.name, symbol: category.symbol)
            newCategory.isPinned = category.isPinned
            // In the same order as this week. Repeating tasks always come back (reset);
            // carry-over tasks only if unfinished; one-time tasks never; none past its last day.
            newCategory.tasks = category.tasks.filter { !$0.isExpired(before: cutoff) }.compactMap { task in
                switch task.mode {
                case .repeating: Self.resetRecurringTask(task)
                case .carryOver: task.isCompleted ? nil : Self.carriedCopy(of: task)
                case .oneTime: nil
                }
            }
            return newCategory
        }
    }

    /// Shows the week containing `date`. Only the current week is created and saved by
    /// looking at it; any other week that hasn't been saved stays a preview until edited,
    /// so it keeps following the weeks before it.
    func navigateToDate(_ date: Date) {
        guard persistenceError == nil else { return }
        if let id = unsavedPreviewID {
            weeks.removeAll { $0.id == id }
            unsavedPreviewID = nil
        }
        selectedDate = midweek(weekStartDay(containing: date))
        if let week = selectedWeek, isCurrentWeek(week) { ensureWeekExists(for: date) }
        catchUpSavedWeeks(before: weekStartDay(containing: date))
        syncWithPreviousWeek(for: date)
        // (Also after midnight: ContentView comes back here on a new day.)
        removeExpiredTasks()
    }

    /// Brings the current or a future week up to date with the most recent week before
    /// it. Weeks are built from the week before only once, when first opened, so this
    /// picks up what changed since: unfinished carry-over tasks, and for a future week
    /// also its categories and recurring tasks.
    private func syncWithPreviousWeek(for date: Date) {
        finishSkippedWeeks()
        syncSavedWeek(startingOn: weekStartDay(containing: date))
    }

    /// Each saved later week before `monday` catches up with the week before it, in order,
    /// as paging through them would. A saved later week otherwise catches up only when it's
    /// viewed, so jumping ahead (Go to Week, the calendar) built the week from one still
    /// missing what changed since: "Meeting 1/27", added this week, wasn't in its week of
    /// January (the user, 2026-11-14). The week jumped to then catches up from them.
    private func catchUpSavedWeeks(before monday: DayKey) {
        let between = weeks.filter { isFutureWeek($0) && $0.startDay < monday }.map(\.startDay).sorted()
        for start in between { syncSavedWeek(startingOn: start) }
    }

    /// The saved week starting `monday` (current or later) brought up to date with the
    /// most recent week before it (see `syncWithPreviousWeek`).
    private func syncSavedWeek(startingOn monday: DayKey) {
        guard let wi = storedWeekIndex(startingOn: monday),
              !isPastWeek(weeks[wi]),
              let sourceWeek = mostRecentWeekBefore(monday) else { return }
        var changed = false
        let lines = TaskLines(weeks)
        if let dismissed = extendedDismissals(of: weeks[wi], from: sourceWeek, lines: lines) {
            weeks[wi].dismissedCarryOvers = dismissed
            changed = true
        }
        // A later week follows the week before it, also one that was once the current week
        // and is in the future again: opened where it was already that week (Tokyo on a
        // Sunday evening in New York), then back west. Kept as "had its final sync", it
        // stopped following, so a task finished this week stayed, unchecked, in next week
        // (the 2026-11-15 review). It gets its final sync again when it becomes current. The
        // user's own changes there stay theirs (`isUserEdited`), as in any later week. (A
        // week-start change keeps the current week current, so it never moves one ahead.)
        if isFutureWeek(weeks[wi]) && weeks[wi].didFinalSync == true {
            weeks[wi].didFinalSync = false
            changed = true
        }
        let isFuture = isFutureWeek(weeks[wi])
        // A saved week that has just become current gets one last full sync, so changes
        // made last week after it was saved (a task finished, a repeating task renamed)
        // still reach it. Only once: after that the week is the user's own.
        let isFinalSync = !isFuture && weeks[wi].didFinalSync == false
        let follows = isFuture || isFinalSync
        let cutoff = expiryCutoff(for: weeks[wi])
        // On a copy, written back only when it differs: `inout` on `weeks[wi]` is a write to
        // `weeks` whatever sync does, and this runs on every week change. Each one cleared the
        // preview cache (the neighbor weeks built again), worked out the reminders again, and
        // redrew every view that reads the weeks (2026-11-19, step 2: ~11ms of each handover).
        var synced = weeks[wi]
        // The final sync adds the cards the week before has that this one doesn't, as a later
        // week's sync does: a later week saved early (a task dated into it) otherwise missed
        // every card added after that, for good (Rosa's "Kids School", added Dec 2, gone from
        // Dec 14 on; the conflicts study, 2026-11-25). Not after it: a current week's
        // deletions are the user's.
        _ = Self.syncTasks(into: &synced, from: sourceWeek, lines: lines, follows: follows,
                           addsCategories: isFuture || isFinalSync, cutoff: cutoff)
        if synced != weeks[wi] {
            weeks[wi] = synced
            changed = true
        }
        if isFinalSync {
            weeks[wi].didFinalSync = true
            changed = true
        }
        // Sync's own saves keep a delete's Undo (it would only lose what sync makes again).
        if changed { save(keepsUndo: true) }
    }

    /// A task deleted from a week stays deleted there even as its source moves on: a week
    /// later the source is a copy of the task that was deleted (linked to it, or to a copy
    /// of it), and so on each week. Any task in `source` whose links lead back to a
    /// dismissed task is dismissed too. Returns the week's dismissals with those added, or
    /// nil when there's nothing to add. (Returned, not changed in place: it reads `weeks`.)
    private func extendedDismissals(of week: Week, from source: Week, lines: TaskLines) -> [UUID]? {
        let dismissed = Set(week.dismissedCarryOvers ?? [])
        guard !dismissed.isEmpty else { return nil }
        lines.note(source)
        var added: [UUID] = []
        for task in source.categories.flatMap(\.tasks) where !dismissed.contains(task.id) {
            if task.copiedFrom.map(dismissed.contains) == true || lines.isCopy(task.id, ofAny: dismissed) { added.append(task.id) }
        }
        guard !added.isEmpty else { return nil }
        return (week.dismissedCarryOvers ?? []) + added
    }

    /// A saved future week the app was never opened in while it was current never got
    /// its final sync, so it still shows the week before as it was when it was saved
    /// (a task since finished, a repeating task since renamed). Gives each such week,
    /// oldest first, the final sync it missed, so weeks built or synced from it don't
    /// bring those back.
    private func finishSkippedWeeks() {
        let skipped = weeks.indices
            .filter { weeks[$0].didFinalSync == false && isPastWeek(weeks[$0]) }
            .sorted { weeks[$0].startDay < weeks[$1].startDay }
        guard !skipped.isEmpty else { return }
        for wi in skipped {
            if let source = mostRecentWeekBefore(weeks[wi].startDay) {
                let lines = TaskLines(weeks)
                if let dismissed = extendedDismissals(of: weeks[wi], from: source, lines: lines) { weeks[wi].dismissedCarryOvers = dismissed }
                let cutoff = expiryCutoff(for: weeks[wi])
                // With the cards it missed, as any final sync (`syncSavedWeek`): the weeks
                // after it are built from it.
                _ = Self.syncTasks(into: &weeks[wi], from: source, lines: lines, follows: true, addsCategories: true, cutoff: cutoff)
            }
            weeks[wi].didFinalSync = true
        }
        save(keepsUndo: true)
    }

    // MARK: - Days

    /// Gives the task a day of the week (1 Sunday … 7 Saturday), or with nil takes it away.
    /// An edit, like a new mode; later weeks' untouched copies take it when they next sync.
    func setTaskDay(categoryID: UUID, taskID: UUID, day: Int?) {
        let day = day.flatMap { (1...7).contains($0) ? $0 : nil }
        guard viewedTask(categoryID, taskID)?.dayOfWeek != day,
              let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        weeks[wi].categories[ci].tasks[ti].dayOfWeek = day
        // A day given after it had gone by this week isn't "late" (`ChecklistTask.isLate`).
        weeks[wi].categories[ci].tasks[ti].daySetOn = day == nil ? nil : today
        markEdited(wi, ci, ti)
        noteEdit(categoryID)
        save()
    }

    /// Gives the task a time of day (minutes after midnight) and an alert that many minutes
    /// before it, or with nil takes them away. An edit, like a new day; later weeks' untouched
    /// copies take it when they next sync (1.3 step 5).
    func setTaskTime(categoryID: UUID, taskID: UUID, time: Int?, alertMinutesBefore: Int?) {
        let time = time.flatMap { (0..<1440).contains($0) ? $0 : nil }
        let alert = time == nil ? nil : alertMinutesBefore
        guard let task = viewedTask(categoryID, taskID), task.timeOfDay != time || task.alertMinutesBefore != alert,
              let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        weeks[wi].categories[ci].tasks[ti].timeOfDay = time
        weeks[wi].categories[ci].tasks[ti].alertMinutesBefore = alert
        markEdited(wi, ci, ti)
        noteEdit(categoryID)
        save()
    }

    /// Gives the task a link, a new one, or with nil takes it away (its options' Link row).
    /// An edit, like a new day; later weeks' untouched copies take it when they next sync.
    func setTaskLink(categoryID: UUID, taskID: UUID, link: URL?) {
        guard viewedTask(categoryID, taskID)?.link != link,
              let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        weeks[wi].categories[ci].tasks[ti].link = link
        markEdited(wi, ci, ti)
        noteEdit(categoryID)
        save()
        if let link { lookUpPageName(taskID: taskID, link: link, title: weeks[wi].categories[ci].tasks[ti].title) }
    }

    /// A task named for its link's site ("Spotify": the link came with no words, or a new
    /// link went on a task named for the old one's site) gets the page's own name once it's
    /// found ("Never Gonna Give You Up"; the user, 2026-11-19). Renamed meanwhile, or given
    /// another link, it keeps what it has; no name found (offline, a site that turns apps
    /// away), the site's name stays. One request to the link's site (`WebPageLinkNamer`).
    /// `itemID`: one of the task's items (or sub-tasks), named the same way (a Spotify Tracks
    /// list, the user, 2026-11-19).
    func lookUpPageName(taskID: UUID, itemID: UUID? = nil, link: URL, title: String) {
        guard let linkNamer, title == TaskLink.siteName(link), TaskLink.isWorthAsking(link) else { return }
        pageNameLookup = Task { [weak self] in
            guard let name = await linkNamer.name(for: link) else { return }
            self?.takePageName(name, taskID: taskID, itemID: itemID, link: link)
        }
    }

    /// The page's name, for the task (or its item) with this ID in any week not past, if it
    /// still has this link and is still named for its site. Not an edit of the user's: it's
    /// the name it was meant to have as it was added. Made in a delete's Undo too, which it
    /// keeps.
    func takePageName(_ name: String, taskID: UUID, itemID: UUID? = nil, link: URL) {
        let siteName = TaskLink.siteName(link)
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name != siteName else { return }
        let named = { (task: inout ChecklistTask) -> Bool in
            guard task.id == taskID else { return false }
            if let itemID {
                guard let si = task.subtasks.firstIndex(where: { $0.id == itemID }),
                      task.subtasks[si].link == link, task.subtasks[si].title == siteName else { return false }
                task.subtasks[si].title = name
                return true
            }
            guard task.link == link, task.title == siteName else { return false }
            task.title = name
            // A copy's own name (as a rename): it no longer follows its source's.
            if task.carriedFrom != nil || task.repeatsFrom != nil { task.hasOwnTitle = true }
            return true
        }
        for wi in weeks.indices where !isPastWeek(weeks[wi]) {
            for ci in weeks[wi].categories.indices {
                guard let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { continue }
                // Checked before writing: an `inout` on `weeks` is a write however little changes.
                var task = weeks[wi].categories[ci].tasks[ti]
                guard named(&task) else { return }
                weeks[wi].categories[ci].tasks[ti] = task
                save(keepsUndo: changeInUndo(week: weeks[wi].startDay, taskID: taskID, named))
                return
            }
        }
    }

    /// The weekday has already gone by in the viewed week, which is this week (Tuesday on a
    /// Saturday). A new task given such a day goes into next week (`addParsedTask`).
    func dayHasGoneBy(_ weekday: Int) -> Bool {
        guard let week = selectedWeek, isCurrentWeek(week) else { return false }
        return week.startDay.adding(days: Weekday.offset(weekday, firstWeekday: firstWeekday)) < today
    }

    /// Whether the week starting `start` has the task (one added to next week, say).
    func hasTask(_ taskID: UUID, inWeekStarting start: DayKey) -> Bool {
        guard let wi = storedWeekIndex(startingOn: start) else { return false }
        return weeks[wi].categories.contains { $0.tasks.contains { $0.id == taskID } }
    }

    /// Takes back a task just added to another week than the one viewed (a day gone by this
    /// week put it in next week): no Undo message, as for a Smart Add taken back.
    func removeAddedTask(_ taskID: UUID, inWeekStarting start: DayKey) {
        guard persistenceError == nil, let wi = storedWeekIndex(startingOn: start) else { return }
        for ci in weeks[wi].categories.indices {
            weeks[wi].categories[ci].tasks.removeAll { $0.id == taskID }
        }
        save()
    }

    // MARK: - Expiration

    /// Today, as the store's clock and calendar see it.
    var currentDay: DayKey { today }

    /// A task whose last day is before this is gone from `week`: the week's first day. Past
    /// its date in the current week it stays, ran out (`ChecklistTask.hasRunOut`), until the
    /// week ends, and Last Week then lists it (the dates study, 2026-11-23: deleted the day
    /// after, a task opened past daily never reached Last Week, and three of four testers
    /// lost one). Past weeks keep what they had (history).
    private func expiryCutoff(for week: Week) -> DayKey { week.startDay }

    private func expiryCutoff(forWeekStarting start: DayKey) -> DayKey { start }

    /// Takes tasks whose last day is before their week out of the current and later saved
    /// weeks (`expiryCutoff`; see `ChecklistTask.expiresOn`). Past weeks keep them.
    /// Like sync, it keeps a delete's Undo.
    func removeExpiredTasks() {
        // A date that repeats puts its next one in place first (1.2 step 4).
        placeNextDates()
        var changed = false
        for wi in weeks.indices where !isPastWeek(weeks[wi]) {
            let cutoff = expiryCutoff(for: weeks[wi])
            for ci in weeks[wi].categories.indices where weeks[wi].categories[ci].tasks.contains(where: { $0.isExpired(before: cutoff) }) {
                weeks[wi].categories[ci].tasks.removeAll { $0.isExpired(before: cutoff) }
                changed = true
            }
        }
        if changed { save(keepsUndo: true) }
    }

    /// A task's date, from the type and mode popup or the edit mode's clock: its last day
    /// (`setTaskExpiry`), and what a date changes besides. A one-time task dated after its
    /// week goes into the week of its date (`moveToItsDatesWeek`); where it can't (no card of
    /// its name there), it carries over until then (`ChecklistTask.dateMode`). A date inside
    /// the week is its day (`dateWeekday`). Nil takes the date away and changes nothing else.
    ///
    /// `repeats` (1.2 step 4): Every Month or Every Year, for a date (not a whole week); nil
    /// ends a repeat. It changes nothing else: the date's rules are the same with it (a
    /// carry-over task stays in front of you until its date, a one-time one goes into its
    /// date's week). The user, 2026-11-22: a Christmas list set to repeat every year was made
    /// One-Time and went to its date's week; "it should be persistent through the expiration
    /// date". What the repeat adds is the next one, once the date has gone by (`placeNextDates`).
    func setTaskDate(categoryID: UUID, taskID: UUID, lastDay: DayKey?, wholeWeek: Bool = false,
                     repeats: DateRepeat? = nil) {
        let repeats = lastDay == nil || wholeWeek ? nil : repeats
        if let task = viewedTask(categoryID, taskID), task.dateRepeat != repeats || (repeats != nil && task.dateRepeatDay != lastDay?.day) {
            setDateRepeat(categoryID: categoryID, taskID: taskID, repeats, day: lastDay?.day)
        }
        if let lastDay, moveToItsDatesWeek(categoryID: categoryID, taskID: taskID, lastDay: lastDay, wholeWeek: wholeWeek) {
            return
        }
        if let lastDay, let week = selectedWeek, let task = viewedTask(categoryID, taskID) {
            let mode = ChecklistTask.dateMode(task.mode, lastDay: lastDay, weekStart: week.startDay)
            if mode != task.mode { updateTaskMode(categoryID: categoryID, taskID: taskID, mode: mode) }
            if let weekday = ChecklistTask.dateWeekday(lastDay, wholeWeek: wholeWeek, weekStart: week.startDay, calendar: calendar) {
                setTaskDay(categoryID: categoryID, taskID: taskID, day: weekday)
            } else if mode != .repeating {
                // A day and a date are one choice for a one-time or carry-over task: a later
                // week's date takes its day away (it read "Today" or "Thu · late" beside a
                // date weeks off). A repeating task keeps its day, every week until its date.
                setTaskDay(categoryID: categoryID, taskID: taskID, day: nil)
            }
        }
        setTaskExpiry(categoryID: categoryID, taskID: taskID, lastDay: lastDay, wholeWeek: wholeWeek)
    }

    // MARK: Offered dates

    /// Offers `offer` on the task's line (`OfferedDate`), wherever the task is (Smart Add may
    /// have put it in another week). Not an edit.
    func offerDate(_ offer: OfferedDate, taskID: UUID) {
        for wi in weeks.indices where !isPastWeek(weeks[wi]) {
            for ci in weeks[wi].categories.indices {
                guard let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { continue }
                weeks[wi].categories[ci].tasks[ti].offeredDate = offer
                save(keepsUndo: true)
                return
            }
        }
    }

    /// Set Date on a date offered (`OfferedDate`): as Smart Add decided when it found it. The
    /// name loses the date's words (unless renamed since); a deadline (or a bill) carries
    /// over until then; a date alone, weeks off, is when to do it: One-Time, into its date's
    /// week (the screen follows), unless the words said a mode; and the date, with its repeat.
    func setOfferedDate(categoryID: UUID, taskID: UUID) {
        guard let task = viewedTask(categoryID, taskID), let offer = task.offeredDate else { return }
        // Renamed first: a one-time task then goes into its date's week (`setTaskDate`).
        if task.title == offer.typedTitle, offer.title != task.title {
            renameTask(categoryID: categoryID, taskID: taskID, newTitle: offer.title)
        }
        let mode = viewedTask(categoryID, taskID)?.mode
        if offer.isDeadline, mode == .oneTime {
            updateTaskMode(categoryID: categoryID, taskID: taskID, mode: .carryOver)
        } else if !offer.isDeadline, mode == .carryOver, !offer.wordsSayMode,
                  let start = selectedWeek?.startDay, offer.day > start.adding(days: 6) {
            // (Carry Over is only the default, 1.2 step 5.)
            updateTaskMode(categoryID: categoryID, taskID: taskID, mode: .oneTime)
        }
        setTaskDate(categoryID: categoryID, taskID: taskID, lastDay: offer.day, repeats: offer.repeats)
        // Where it was dated so already, nothing changed to take the offer away.
        if viewedTask(categoryID, taskID)?.offeredDate != nil { dismissOfferedDate(categoryID: categoryID, taskID: taskID) }
    }

    /// The ✕ beside a date offered: no date. The task and its copies in later weeks stop
    /// offering it. Not an edit.
    func dismissOfferedDate(categoryID: UUID, taskID: UUID) {
        guard viewedTask(categoryID, taskID)?.offeredDate != nil, let wi = editableSelectedWeekIndex() else { return }
        let start = weeks[wi].startDay
        weeks = Self.withoutOffer(of: taskID, from: start, in: weeks)
        // Made in a delete's snapshot too, so that delete's Undo doesn't bring the offer back
        // (the 1.2 logic test's 4), as a rename is (`changeInUndo`).
        if let saved = weeksBeforeDelete { weeksBeforeDelete = Self.withoutOffer(of: taskID, from: start, in: saved) }
        save(keepsUndo: true)
    }

    /// `weeks` with no offered date on the task's line, from the week starting `start` on.
    private static func withoutOffer(of taskID: UUID, from start: DayKey, in weeks: [Week]) -> [Week] {
        var weeks = weeks
        let lines = TaskLines(weeks)
        let line = lines.first(of: taskID)
        for index in weeks.indices where weeks[index].startDay >= start {
            for ci in weeks[index].categories.indices {
                for ti in weeks[index].categories[ci].tasks.indices
                where weeks[index].categories[ci].tasks[ti].offeredDate != nil && lines.first(of: weeks[index].categories[ci].tasks[ti].id) == line {
                    weeks[index].categories[ci].tasks[ti].offeredDate = nil
                }
            }
        }
        return weeks
    }

    /// A task's Every Month / Every Year, and the day of the month it's for. An edit. Its
    /// copies in later saved weeks take it too, the ones changed there as well: a task and its
    /// copies are one (`placeNextDates`, where the latest copy decides), and a copy with an
    /// item added in a later week, which no longer follows, kept repeating or not on its own
    /// (a 1.1.1 Christmas list given Every Year on updating would then not have come back).
    /// A copy with its own date repeats by its own day.
    private func setDateRepeat(categoryID: UUID, taskID: UUID, _ repeats: DateRepeat?, day: Int?) {
        guard let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        let date = weeks[wi].categories[ci].tasks[ti].expiresOn
        weeks[wi].categories[ci].tasks[ti].dateRepeat = repeats
        weeks[wi].categories[ci].tasks[ti].dateRepeatDay = repeats == nil ? nil : day
        markEdited(wi, ci, ti)
        let lines = TaskLines(weeks)
        let line = lines.first(of: taskID)
        let start = weeks[wi].startDay
        for wj in weeks.indices where weeks[wj].startDay > start {
            for cj in weeks[wj].categories.indices {
                for tj in weeks[wj].categories[cj].tasks.indices {
                    let copy = weeks[wj].categories[cj].tasks[tj]
                    guard lines.first(of: copy.id) == line, copy.dateRepeat != repeats || repeats != nil else { continue }
                    weeks[wj].categories[cj].tasks[tj].dateRepeat = repeats
                    weeks[wj].categories[cj].tasks[tj].dateRepeatDay = repeats == nil ? nil
                        : copy.expiresOn == nil || copy.expiresOn == date ? day : copy.expiresOn?.day
                }
            }
        }
        noteEdit(categoryID)
        save()
    }

    /// Each task whose date repeats (Every Month, Every Year) and has gone by: a new one like
    /// it, unchecked, in its card of that name, with its next date that isn't past
    /// (`nextRepeatDate`; dates the app wasn't opened for are skipped) and the same mode, coming
    /// back as the first one was (the user, 2026-11-22: "persistent through the expiration
    /// date, then disappear"): a one-time task into the week of its date, on its day; a
    /// carry-over (or weekly repeating) one ahead of it, a week before an Every Month date and
    /// a month before an Every Year one (`DateRepeat.comesBack`), or this week if that's gone
    /// by, carrying over until its date. A task and its copies (carried over week to week, each
    /// with the repeat) are one (`TaskLines`): one next one, from the latest copy, and none of
    /// them repeats again; they stay as history (in the current week a task goes the day after
    /// its date, like any dated task). Checked off early, it still comes back; deleted, or its
    /// repeat turned off or its date changed on the latest copy, that copy decides. Where that
    /// week has no card of its name (deleted since), the repeat ends there. Keeps a delete's
    /// Undo. Returns whether anything changed.
    @discardableResult
    func placeNextDates() -> Bool {
        guard persistenceError == nil else { return false }
        var due: [(week: DayKey, category: String, task: ChecklistTask)] = []
        for week in weeks {
            for category in week.categories {
                for task in category.tasks where task.dateRepeat != nil && (task.expiresOn.map { $0 < today } ?? false) {
                    due.append((week.startDay, category.name, task))
                }
            }
        }
        guard !due.isEmpty else { return false }
        // A task and its copies are one (`TaskLines`): what counts is the copy in the latest
        // week. Its next one comes only if that copy is due too (it still repeats, from this
        // date) and none of the line was deleted (a week remembers a deleted copy's source,
        // `dismissedCarryOvers`; an original deleted in its own week leaves nothing to find).
        let lines = TaskLines(weeks)
        let dueLines = Set(due.map { lines.first(of: $0.task.id) })
        var latest: [UUID: (week: DayKey, category: String, task: ChecklistTask)] = [:]
        // Every item a list had along the way, in the order they came: a carried list leaves
        // its checked items behind each week, and next year's list is the whole list again.
        var items: [UUID: [SubTask]] = [:]
        for week in weeks.sorted(by: { $0.startDay < $1.startDay }) {
            for category in week.categories {
                for task in category.tasks {
                    let line = lines.first(of: task.id)
                    guard dueLines.contains(line) else { continue }
                    latest[line] = (week.startDay, category.name, task)
                    for item in task.subtasks where !(items[line] ?? []).contains(where: { DuplicateNames.key($0.title) == DuplicateNames.key(item.title) }) {
                        items[line, default: []].append(SubTask(title: item.title, keepsDuplicate: item.keepsDuplicate, link: item.link))
                    }
                }
            }
        }
        let deleted = Set(weeks.flatMap { $0.dismissedCarryOvers ?? [] }.map { lines.first(of: $0) })
        for item in due {
            // This one stops repeating: the next one does now (or none, below).
            if let wi = storedWeekIndex(startingOn: item.week),
               let ci = weeks[wi].categories.firstIndex(where: { $0.name == item.category }),
               let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == item.task.id }) {
                weeks[wi].categories[ci].tasks[ti].dateRepeat = nil
                weeks[wi].categories[ci].tasks[ti].dateRepeatDay = nil
            }
        }
        let next = latest.filter { line, item in
            !deleted.contains(line) && item.task.dateRepeat != nil && (item.task.expiresOn.map { $0 < today } ?? false)
        }
        let thisWeek = weekStartDay(containing: currentDate)
        markUnpaidBills(next, lines: lines, thisWeek: thisWeek)
        for (line, item) in next.sorted(by: { $0.value.week < $1.value.week }) {
            guard let repeats = item.task.dateRepeat, let date = item.task.expiresOn,
                  let next = item.task.nextRepeatDate(onOrAfter: today) else { continue }
            // A bill paid comes back for its next date even if that went by while the app wasn't
            // opened: late, in this week, as an unpaid one stays (no longer repeating), and the
            // next one comes as usual (the 1.2 logic test's 1: paid on its day, then a month
            // away, next month's never came). Others, and a bill still unpaid (it stays, late),
            // skip dates gone by.
            if item.task.staysUntilPaid, item.task.isCompleted,
               let missed = item.task.nextRepeatDate(onOrAfter: date.adding(days: 1)), missed < today {
                var late = nextOne(of: item.task, on: missed, mode: .carryOver, in: thisWeek, items: items[line] ?? [])
                late.isPastDue = true
                late.dayOfWeek = nil
                late.dateRepeat = nil
                late.dateRepeatDay = nil
                _ = addTask(late, toWeekStarting: thisWeek, categoryNamed: item.category, isEdit: false, keepsUndo: true)
            }
            let mode = item.task.syncMode
            let target = mode == .oneTime ? weekOfDate(next) : max(weekOfDate(repeats.comesBack(before: next)), thisWeek)
            let task = nextOne(of: item.task, on: next, mode: mode, in: target, items: items[line] ?? [])
            _ = addTask(task, toWeekStarting: target, categoryNamed: item.category, isEdit: false, keepsUndo: true)
        }
        save(keepsUndo: true)
        return true
    }

    /// A date's next one (`placeNextDates`): like `task`, all of it unchecked (a list's items
    /// too: next month's bills are all to do), on `date`, in `mode`, for the week starting `week`.
    private func nextOne(of task: ChecklistTask, on date: DayKey, mode: TaskMode, in week: DayKey, items: [SubTask]) -> ChecklistTask {
        var next = task
        next.id = UUID()
        next.isCompleted = false
        next.subtasks = items
        if next.taskType == .goal {
            next.goalProgress = 0
            next.goalDayProgress = nil
            next.goalOffWeekProgress = nil
            next.goalOpenWeekdays = nil
        }
        next.mode = mode
        next.modeBeforeThisWeekOnly = nil
        next.isPastDue = nil
        next.expiresOn = date
        // Its ring counts from the week it comes back in, not from today.
        next.expirySetOn = max(today, week)
        next.expiresWithWeek = false
        // On its date's day when that's in the week it comes back in; a weekly repeating one
        // keeps its day (every Monday until its date).
        if mode != .repeating {
            next.dayOfWeek = ChecklistTask.dateWeekday(date, wholeWeek: false, weekStart: week, calendar: calendar)
        }
        next.daySetOn = nil
        next.carriedFrom = nil
        next.repeatsFrom = nil
        next.isPinned = false
        next.dateRepeatDay = task.dateRepeatDay ?? task.expiresOn?.day
        return next
    }

    /// An Every Month date gone by with its task unfinished, an unpaid bill, doesn't run out:
    /// its copies in this week and later ones carry over, late (`ChecklistTask.isPastDue`),
    /// until it's checked off, as Carry Over (a One-Time one too: it carries over now); not a
    /// goal. Where
    /// this week has no copy (the app wasn't opened for weeks, and the weeks between were made
    /// without it), one is carried straight into it. Yearly dates (a birthday, a Christmas
    /// list) and Every 2 Weeks (an appointment) run out as before (the user, 2026-11-22: the
    /// Christmas list "should be persistent through the expiration date, then disappear").
    /// Rosa, the conflicts study, 2026-11-25: an unpaid bill "ran out", a dealbreaker.
    private func markUnpaidBills(_ due: [UUID: (week: DayKey, category: String, task: ChecklistTask)],
                                 lines: TaskLines, thisWeek: DayKey) {
        for (line, latest) in due {
            let task = latest.task
            // (A goal isn't a bill: a month's goal not met runs out, as before.)
            guard task.staysUntilPaid, !task.isCompleted else { continue }
            var inThisWeek = false
            for wi in weeks.indices where weeks[wi].startDay >= min(latest.week, thisWeek) && !isPastWeek(weeks[wi]) {
                for ci in weeks[wi].categories.indices {
                    for ti in weeks[wi].categories[ci].tasks.indices where lines.first(of: weeks[wi].categories[ci].tasks[ti].id) == line {
                        weeks[wi].categories[ci].tasks[ti].isPastDue = true
                        weeks[wi].categories[ci].tasks[ti].mode = .carryOver
                        weeks[wi].categories[ci].tasks[ti].modeBeforeThisWeekOnly = nil
                        if weeks[wi].startDay == thisWeek { inThisWeek = true }
                    }
                }
            }
            guard !inThisWeek, latest.week < thisWeek else { continue }
            var carried = Self.carriedCopy(of: task)
            carried.isPastDue = true
            carried.dateRepeat = nil
            carried.dateRepeatDay = nil
            carried.dayOfWeek = nil
            carried.isPinned = false
            if let wi = storedWeekIndex(startingOn: thisWeek),
               let ci = weeks[wi].categories.firstIndex(where: { $0.name.caseInsensitiveCompare(latest.category) == .orderedSame }) {
                weeks[wi].categories[ci].tasks.append(Self.arriving(carried, in: weeks[wi].categories[ci]))
            }
        }
    }

    // MARK: - Next dates ahead

    /// The tasks `withNextDates` added to the weeks it showed (`isForeseen`), by their IDs, which
    /// are the same each time (`foreseenID`).
    @ObservationIgnored private var foreseenIDs: Set<UUID> = []

    /// A task in a later week that's a date's next one as it will come (`withNextDates`): shown,
    /// not saved, so nothing can be done to it there yet.
    func isForeseen(_ taskID: UUID) -> Bool { foreseenIDs.contains(taskID) }

    /// The latest task of each line that repeats by its date, with its week and card (as
    /// `placeNextDates` goes by), for `withNextDates`. Worked out once for every change.
    func nextDateHeads() -> [(week: DayKey, category: String, task: ChecklistTask)] {
        if let nextDateHeadsCache { return nextDateHeadsCache }
        var heads: [UUID: (week: DayKey, category: String, task: ChecklistTask)] = [:]
        if weeks.contains(where: { $0.categories.contains { $0.tasks.contains { $0.dateRepeat != nil } } }) {
            let lines = TaskLines(weeks)
            let deleted = Set(weeks.flatMap { $0.dismissedCarryOvers ?? [] }.map { lines.first(of: $0) })
            for week in weeks.sorted(by: { $0.startDay < $1.startDay }) {
                for category in week.categories {
                    for task in category.tasks {
                        let line = lines.first(of: task.id)
                        if task.dateRepeat != nil, !deleted.contains(line) {
                            heads[line] = (week.startDay, category.name, task)
                        } else if heads[line] != nil {
                            // A later copy that no longer repeats: the line stopped.
                            heads[line] = nil
                        }
                    }
                }
            }
        }
        let result = Array(heads.values)
        nextDateHeadsCache = result
        return result
    }
    @ObservationIgnored private var nextDateHeadsCache: [(week: DayKey, category: String, task: ChecklistTask)]?

    /// `week`, a later one, with the next ones of the dates that repeat where `placeNextDates`
    /// will put them, each once the date before it has gone by: a one-time one in its date's
    /// week, another from when it comes back (a week ahead, Every Month) to its date's week.
    /// Shown only (`isForeseen`), never saved: until then the one before can still change.
    /// From Dec 15, January's Bills card was empty, and on Jan 12 the bill was there (Rosa,
    /// the conflicts study, 2026-11-25).
    func withNextDates(_ week: Week) -> Week {
        let thisWeek = weekStartDay(containing: currentDate)
        guard week.startDay > thisWeek else { return week }
        var week = week
        for head in nextDateHeads() {
            guard let repeats = head.task.dateRepeat, var date = head.task.expiresOn,
                  let ci = week.categories.firstIndex(where: { $0.name.caseInsensitiveCompare(head.category) == .orderedSame })
            else { continue }
            let day = head.task.dateRepeatDay ?? date.day
            let mode = head.task.syncMode
            for _ in 0..<240 {
                let next = repeats.next(after: date, day: day)
                let placed = max(weekOfDate(date.adding(days: 1)), thisWeek)
                let from = mode == .oneTime ? weekOfDate(next) : max(weekOfDate(repeats.comesBack(before: next)), placed)
                if from > week.startDay { break }
                defer { date = next }
                guard week.startDay <= weekOfDate(next),
                      !week.categories[ci].tasks.contains(where: {
                          $0.expiresOn == next && DuplicateNames.key($0.title) == DuplicateNames.key(head.task.title)
                      }) else { continue }
                var copy = head.task
                copy.id = Self.foreseenID(head.task.id, next)
                copy.isCompleted = false
                copy.subtasks = copy.subtasks.map { var item = $0; item.isCompleted = false; return item }
                if copy.taskType == .goal {
                    copy.goalProgress = 0
                    copy.goalDayProgress = nil
                    copy.goalOffWeekProgress = nil
                    copy.goalOpenWeekdays = nil
                }
                copy.mode = mode
                copy.modeBeforeThisWeekOnly = nil
                copy.expiresOn = next
                copy.expirySetOn = from
                copy.expiresWithWeek = false
                if mode != .repeating {
                    copy.dayOfWeek = ChecklistTask.dateWeekday(next, wholeWeek: false, weekStart: week.startDay, calendar: calendar)
                }
                copy.daySetOn = nil
                copy.carriedFrom = nil
                copy.repeatsFrom = nil
                copy.isPinned = false
                copy.isPastDue = nil
                copy.offeredDate = nil
                copy.dateRepeatDay = day
                foreseenIDs.insert(copy.id)
                week.categories[ci].tasks.append(copy)
            }
        }
        return week
    }

    /// `week` without what `withNextDates` showed in it: what's saved.
    func withoutNextDates(_ week: Week) -> Week {
        guard !foreseenIDs.isEmpty else { return week }
        var week = week
        for ci in week.categories.indices { week.categories[ci].tasks.removeAll { foreseenIDs.contains($0.id) } }
        return week
    }

    /// The same ID for a date's next one each time it's shown: `head`'s, mixed with the date.
    private static func foreseenID(_ head: UUID, _ date: DayKey) -> UUID {
        var bytes = head.uuid
        let mix = [UInt8(date.year >> 8 & 0xFF), UInt8(date.year & 0xFF), UInt8(date.month), UInt8(date.day), 0x5A, 0xC3]
        withUnsafeMutableBytes(of: &bytes) { raw in
            for (index, value) in mix.enumerated() { raw[10 + index] ^= value }
        }
        return UUID(uuid: bytes)
    }

    /// The week a task dated `lastDay` belongs in: the one holding its date.
    func weekOfDate(_ lastDay: DayKey) -> DayKey { weekStartDay(containing: lastDay.date(in: calendar)) }

    /// A one-time task dated outside the viewed week goes into the week of its date, on that
    /// day, and the screen follows it there (`addedElsewhere`, no Undo: it was moved, not
    /// added). The user's rule, 2026-11-15: as Carry Over until its date, a task months off sat
    /// in every week, and set back to One-Time it was gone before its date. Back as well as
    /// ahead: a later week's task dated this week comes back to it (`earliestDate(for:)`; the
    /// user, 2026-11-23). Into that week's card of the same name; false, with nothing changed,
    /// when there's none (a This week only card).
    private func moveToItsDatesWeek(categoryID: UUID, taskID: UUID, lastDay: DayKey, wholeWeek: Bool) -> Bool {
        guard let week = selectedWeek, !isPastWeek(week), var task = viewedTask(categoryID, taskID),
              task.mode == .oneTime, lastDay >= today,
              lastDay > week.startDay.adding(days: 6) || lastDay < week.startDay,
              let name = week.categories.first(where: { $0.id == categoryID })?.name else { return false }
        let target = weekOfDate(lastDay)
        task.expiresOn = lastDay
        task.expirySetOn = today
        task.expiresWithWeek = wholeWeek
        task.dayOfWeek = ChecklistTask.dateWeekday(lastDay, wholeWeek: wholeWeek, weekStart: target, calendar: calendar)
        task.daySetOn = nil
        // Its own task there: not a copy, and not pinned (that card may have its two).
        task.carriedFrom = nil
        task.repeatsFrom = nil
        task.isPinned = false
        // Dated now: no longer an unpaid bill, or offered a date.
        task.isPastDue = nil
        task.offeredDate = nil
        guard addTask(task, toWeekStarting: target, categoryNamed: name, onTop: true) != nil else { return false }
        deleteTask(categoryID: categoryID, taskID: taskID, undoable: false)
        let shown = lastDay.date(in: calendar).formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().locale(.gregorian))
        addedElsewhere = AddedElsewhere(taskID: task.id, categoryName: name, weekStart: target, text: task.title,
                                        message: "“\(task.title)” moved here, to the week of its date, \(shown)",
                                        isSmartAdd: false, canUndo: false,
                                        detail: "A one-time task goes into the week of its date.")
        return true
    }

    /// Sets the task's last day (`expiresOn`; `wholeWeek` when a week was picked, its last
    /// day), or with nil takes the expiration away. The day it's set on is kept
    /// (`expirySetOn`). An edit, like a new mode; later weeks' untouched copies take it
    /// when they next sync, and leave once it has passed.
    func setTaskExpiry(categoryID: UUID, taskID: UUID, lastDay: DayKey?, wholeWeek: Bool = false) {
        let wholeWeek = lastDay != nil && wholeWeek
        guard let task = viewedTask(categoryID, taskID),
              task.expiresOn != lastDay || task.expiresWithWeek != wholeWeek,
              let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        weeks[wi].categories[ci].tasks[ti].expiresOn = lastDay
        weeks[wi].categories[ci].tasks[ti].expirySetOn = lastDay == nil ? nil : today
        weeks[wi].categories[ci].tasks[ti].expiresWithWeek = wholeWeek
        // A new date (or none) is no longer a bill gone unpaid, and answers a date offered.
        weeks[wi].categories[ci].tasks[ti].isPastDue = nil
        weeks[wi].categories[ci].tasks[ti].offeredDate = nil
        // No date, or a whole week: nothing to repeat by.
        if lastDay == nil || wholeWeek {
            weeks[wi].categories[ci].tasks[ti].dateRepeat = nil
            weeks[wi].categories[ci].tasks[ti].dateRepeatDay = nil
        }
        markEdited(wi, ci, ti)
        noteEdit(categoryID)
        save()
        removeExpiredTasks()
    }

    /// The reminders due, `expiryReminderDaysBefore` each expiring task's last day at
    /// `expiryReminderTime` (the day before at 9 AM unless Settings says otherwise; none with
    /// Expiration Reminders off, none whose time has passed). One per task and date: a task
    /// and its copies (`carriedFrom`, `repeatsFrom`, back to the first) are one, whatever
    /// their names, and two tasks with one name are two. The week the reminder falls in
    /// decides, as it will be once caught up (`weekAsItWillBe`): there's one if a copy with
    /// that date is there unchecked. None when that copy was checked off (a repeating one
    /// comes back unchecked, so it gets one), deleted, finished as a carry-over, or left
    /// behind in a This week only card. A task that starts after that week (one added in
    /// its own later week) is decided by its date's week instead (2026-11-14).
    var expiryReminders: [ExpiryReminder] {
        guard remindsBeforeExpiry else { return [] }
        let lines = TaskLines(weeks)
        let line = lines.first(of:)
        // Each dated task's line and date, and the first week it's in.
        var order: [(line: UUID, last: DayKey)] = []
        var firstWeek: [String: DayKey] = [:]
        for week in weeks.sorted(by: { $0.startDay < $1.startDay }) where !isPastWeek(week) {
            let cutoff = expiryCutoff(for: week)
            for category in week.categories {
                for task in category.tasks where task.expiresOn != nil && !task.isExpired(before: cutoff) {
                    let key = "\(line(task.id))|\(task.expiresOn!)"
                    if firstWeek[key] == nil {
                        firstWeek[key] = week.startDay
                        order.append((line(task.id), task.expiresOn!))
                    }
                }
            }
        }
        let gregorian = Calendar.weekDates(in: calendar.timeZone)
        let now = now()
        var memo: [DayKey: Week] = [:]
        func copy(of taskLine: UUID, lastDay: DayKey, inWeekContaining day: DayKey) -> (task: ChecklistTask, category: String)? {
            let week = weekAsItWillBe(startingOn: weekStartDay(containing: day.date(in: calendar)), &memo, lines: lines)
            for category in week.categories {
                if let task = category.tasks.first(where: { $0.expiresOn == lastDay && line($0.id) == taskLine }) {
                    return (task, category.name)
                }
            }
            return nil
        }
        let daysBefore = expiryReminderDaysBefore, at = expiryReminderTime
        func dayBefore(_ last: DayKey) -> DayKey? {
            let day = last.adding(days: -daysBefore)
            guard let time = gregorian.date(bySettingHour: at / 60, minute: at % 60, second: 0, of: day.date(in: calendar)),
                  time > now else { return nil }
            return day
        }
        func reminder(_ task: ChecklistTask, in category: String, last: DayKey, day: DayKey, id: String) -> ExpiryReminder {
            let lastDate = last.date(in: calendar)
            let date = lastDate.formatted(.dateTime.weekday(.wide).month(.wide).day().locale(.gregorian))
            let when = switch daysBefore {
            case 0: "today"
            case 1: "tomorrow"
            default: lastDate.formatted(.dateTime.weekday(.wide).locale(.gregorian))
            }
            // A bill that stays until paid is due, not on its last day: a monthly bill
            // "expires tomorrow" (the 2026-11-26 review), though it stays, late, unpaid. Any
            // other date, repeating too (a yearly gift, a month's goal), still runs out then.
            if task.staysUntilPaid {
                return ExpiryReminder(id: id, title: "\(task.title) is due \(when)", body: "It's due \(date), in \(category).", day: day, time: at)
            }
            return ExpiryReminder(id: id, title: "\(task.title) expires \(when)", body: "\(date) is its last day in \(category).", day: day, time: at)
        }
        let saved = order.compactMap { item -> ExpiryReminder? in
            guard let day = dayBefore(item.last) else { return nil }
            let key = "\(item.line)|\(item.last)"
            let reminderWeek = weekStartDay(containing: day.date(in: calendar))
            let startsLater = (firstWeek[key] ?? reminderWeek) > reminderWeek
            guard let found = copy(of: item.line, lastDay: item.last, inWeekContaining: startsLater ? item.last : day),
                  !found.task.isCompleted else { return nil }
            return reminder(found.task, in: found.category, last: item.last, day: day, id: key)
        }
        // A date that repeats: its next one is saved only once the app is opened after the date
        // before it (`placeNextDates`), so its reminder comes from the line's latest one, all
        // the same (the 1.2 logic test's 1: a bill paid on its day, then a month without
        // opening the app, got no reminder).
        let ahead = nextDateHeads().compactMap { head -> ExpiryReminder? in
            guard let date = head.task.expiresOn, let next = head.task.nextRepeatDate(onOrAfter: date.adding(days: 1)),
                  let day = dayBefore(next) else { return nil }
            return reminder(head.task, in: head.category, last: next, day: day, id: "\(line(head.task.id))|\(next)")
        }
        let savedIDs = Set(saved.map(\.id))
        return saved + ahead.filter { !savedIDs.contains($0.id) }
    }

    /// The alerts at tasks' times over the coming week, today and the six days after, soonest
    /// first, at most `TimeAlert.limit` (1.3; the user, 2026-12-02: alerts that notify, only
    /// while the task isn't done). A task alerts on its day or its date, or with neither every
    /// day until it's done (`ChecklistTask.alertsOn`), at its time less the alert's minutes.
    /// Later weeks as they will be (`weekAsItWillBe`): an unfinished carry-over task alerts
    /// there too, a repeating one comes back unchecked, a one-time one ends with its week.
    /// None with Time Alerts off, none gone by. Worked out again on every change, so checking a
    /// task off takes its alerts away.
    var timeAlerts: [TimeAlert] {
        guard alertsAtTaskTimes else { return [] }
        let lines = TaskLines(weeks)
        var memo: [DayKey: Week] = [:]
        let now = now(), today = today
        var alerts: [TimeAlert] = []
        var ids = Set<String>()
        for offset in 0..<7 {
            let day = today.adding(days: offset)
            let start = weekStartDay(containing: day.date(in: calendar))
            let week = weekAsItWillBe(startingOn: start, &memo, lines: lines)
            for category in week.categories {
                for task in category.tasks {
                    guard let time = task.timeOfDay, let before = task.alertMinutesBefore,
                          let moment = alertMoment(of: task, on: day, inWeekStarting: start), moment > now else { continue }
                    let line = lines.first(of: task.id)
                    let id = "\(line)|\(day)"
                    guard ids.insert(id).inserted else { continue }
                    alerts.append(TimeAlert(id: id, line: line, day: day, title: task.title,
                                            body: TaskTime.alertBody(time: time, before: before, category: category.name, calendar: calendar),
                                            moment: moment, canMarkDone: task.taskType != .goal))
                }
            }
        }
        // Snoozed ones, once more, while the task (that week's copy) still alerts and isn't
        // done; not where it alerts then anyway ("Tomorrow" on a task with no day).
        for snooze in snoozedAlerts where snooze.until > now {
            let start = weekStartDay(containing: snooze.until)
            let week = weekAsItWillBe(startingOn: start, &memo, lines: lines)
            guard let category = week.categories.first(where: { $0.tasks.contains { lines.first(of: $0.id) == snooze.line } }),
                  let task = category.tasks.first(where: { lines.first(of: $0.id) == snooze.line }),
                  !task.isCompleted, !(task.taskType == .goal && task.goalIsComplete),
                  let time = task.timeOfDay, task.alertMinutesBefore != nil,
                  !alerts.contains(where: { $0.line == snooze.line && abs($0.moment.timeIntervalSince(snooze.until)) < 60 }) else { continue }
            let id = "snooze|\(snooze.line)|\(Int(snooze.until.timeIntervalSince1970))"
            guard ids.insert(id).inserted else { continue }
            alerts.append(TimeAlert(id: id, line: snooze.line, day: DayKey(snooze.until, in: calendar), title: task.title,
                                    body: TaskTime.alertBody(time: time, before: 0, category: category.name, calendar: calendar),
                                    moment: snooze.until, canMarkDone: task.taskType != .goal))
        }
        return Array(alerts.sorted { $0.moment < $1.moment }.prefix(TimeAlert.limit))
    }

    /// The moment a task's alert comes on `day` (its time less the alert's minutes), if it
    /// alerts that day (`ChecklistTask.alertsOn`). The row's bell jingles from it too.
    func alertMoment(of task: ChecklistTask, on day: DayKey, inWeekStarting start: DayKey) -> Date? {
        guard task.alertsOn(day, inWeekStarting: start, firstWeekday: firstWeekday),
              let time = task.timeOfDay, let before = task.alertMinutesBefore,
              let at = calendar.date(bySettingHour: time / 60, minute: time % 60, second: 0, of: day.date(in: calendar)) else { return nil }
        return calendar.date(byAdding: .minute, value: -before, to: at)
    }

    /// Search across weeks (1.3 step 7; 5 of 6 testers asked, the 2026-12-01 study): the
    /// tasks whose name, or one of whose list items or sub-tasks, holds the words (capitals and
    /// accents aside). Each task once, its whole line of copies (`TaskLines`): at its copy in
    /// the current week if it has one, else the nearest later week's, else the latest earlier
    /// week's, as saved. This week's unfinished ones first, then this week's done, later
    /// weeks', earlier weeks'. At most 100.
    func search(_ words: String) -> [SearchResult] {
        let query = words.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        let current = weekStartDay(containing: now())
        // The weeks in the order a task is found in: this one, later ones nearest first, then
        // earlier ones latest first.
        func rank(_ week: Week) -> (Int, Int) {
            let days = current.days(to: week.startDay)
            return days == 0 ? (0, 0) : days > 0 ? (1, days) : (2, -days)
        }
        let lines = TaskLines(weeks)
        var seen = Set<UUID>()
        var found: [(isCurrent: Bool, isDone: Bool, result: SearchResult)] = []
        for week in weeks.sorted(by: { rank($0) < rank($1) }) {
            for category in week.categories {
                for task in category.tasks {
                    let matchedItem = task.title.localizedStandardContains(query)
                        ? nil : task.subtasks.first { $0.title.localizedStandardContains(query) }?.title
                    guard task.title.localizedStandardContains(query) || matchedItem != nil,
                          seen.insert(lines.first(of: task.id)).inserted else { continue }
                    let item = WeekOverview.Item(categoryID: category.id, categoryName: category.name, symbol: category.symbol,
                                                 task: task, weekStart: week.startDay)
                    found.append((week.startDay == current, Self.countsDone(task), SearchResult(item: item, matchedItem: matchedItem)))
                }
            }
        }
        let thisWeek = found.filter(\.isCurrent)
        let ordered = thisWeek.filter { !$0.isDone } + thisWeek.filter(\.isDone) + found.filter { !$0.isCurrent }
        return Array(ordered.map(\.result).prefix(100))
    }

    /// The task of `line` (`TaskLines`) in the week on screen and its card's ID, for a tapped
    /// alert: that week's own copy of the task.
    func shownTask(ofLine line: UUID) -> (taskID: UUID, categoryID: UUID)? {
        guard let week = selectedWeek else { return nil }
        let lines = TaskLines(weeks)
        lines.note(week)
        for category in week.categories {
            if let task = category.tasks.first(where: { lines.first(of: $0.id) == line }) { return (task.id, category.id) }
        }
        return nil
    }

    /// A time alert's Mark Done: checks off the task of `line` in the current week, as its
    /// checkbox would, whatever week is on screen (it stays there). False when the alert's day
    /// isn't in the current week (an old notification), or the task is gone or already done.
    @discardableResult
    func completeFromAlert(line: UUID, day: DayKey) -> Bool {
        let week = weekStartDay(containing: day.date(in: calendar))
        guard persistenceError == nil, week == weekStartDay(containing: now()) else { return false }
        let shown = selectedDate
        let elsewhere = weekStartDay(containing: shown) != week
        if elsewhere { navigateToDate(now()) }
        defer { if elsewhere { navigateToDate(shown) } }
        let lines = TaskLines(weeks)
        if let current = selectedWeek { lines.note(current) }
        guard let current = selectedWeek else { return false }
        for category in current.categories {
            if let task = category.tasks.first(where: { !$0.isCompleted && lines.first(of: $0.id) == line }) {
                toggleTask(categoryID: category.id, taskID: task.id)
                return true
            }
        }
        return false
    }

    /// What the week calendar marks in the week starting `monday` (the user, 2026-11-14):
    /// a task's date (`.date`), and a day some task in that week has (`.day`), a date winning
    /// on its own day. Later weeks as they will be (`weekAsItWillBe`); past weeks as saved
    /// (none for a past week never saved).
    func calendarMarks(weekStartingOn monday: DayKey) -> [DayKey: CalendarMark] {
        let currentStart = weekStartDay(containing: now())
        guard monday >= currentStart || storedWeekIndex(startingOn: monday) != nil else { return [:] }
        var memo: [DayKey: Week] = [:]
        let week = weekAsItWillBe(startingOn: monday, &memo, lines: TaskLines(weeks))
        var marks: [DayKey: CalendarMark] = [:]
        let end = monday.adding(days: 6)
        for category in week.categories {
            for task in category.tasks {
                if let date = task.expiresOn, date >= monday, date <= end { marks[date] = .date }
                if let day = task.day(inWeekStarting: monday, firstWeekday: firstWeekday), marks[day] == nil { marks[day] = .day }
            }
        }
        return marks
    }

    /// The first day a task in the viewed week can be given as its last: today, or the
    /// week's first day in a later week.
    var earliestExpiry: DayKey {
        max(today, selectedWeek?.startDay ?? today)
    }

    /// The first day `task`'s calendar offers. Today for a one-time task, wherever it is: it
    /// goes into the week of its date, back as well as ahead (`moveToItsDatesWeek`; the user,
    /// 2026-11-23: dated Dec 18, a goal went to that week, and there its calendar couldn't go
    /// back to November). Others, `earliestExpiry`: their date is how long they keep coming,
    /// which can't end before the week they're in.
    func earliestDate(for task: ChecklistTask) -> DayKey {
        task.mode == .oneTime ? today : earliestExpiry
    }

    /// Brings `week`'s copies in line with `source`, the most recent week before it, by one
    /// rule for what's already there (`Week.copy(of:comingAs:card:from:lines:)`), in this week's
    /// card for each of the source's cards (`Week.cardIndex`; not This week only cards):
    /// - With `follows` (a later week, or a week's final sync): copies made before copies
    ///   remembered their source are adopted; untouched copies follow their source (name, type,
    ///   goal, items) or go away with it (finished, deleted, or in another mode now), and a copy
    ///   the user started stays as their own when its task changes mode, the task coming in its
    ///   new mode beside it; repeating tasks the week doesn't have are added.
    /// - Always: unfinished carry-over tasks the week doesn't have are added.
    /// - With `addsCategories` (a later week, or a week's final sync, which also follow): a card
    ///   the week doesn't have is added with them (not in a current week after its final sync,
    ///   whose deletions are the user's), unless it was deleted from the week (`dismissedCategories`).
    /// Nothing the user deleted from `week` is added back, and copies the user changed there
    /// are theirs: never followed, removed or adopted. Returns whether anything changed.
    private static func syncTasks(into week: inout Week, from source: Week, lines: TaskLines,
                                  follows: Bool, addsCategories: Bool, cutoff: DayKey) -> Bool {
        var changed = false
        lines.note(source)
        lines.note(week)
        var present = WeekCopies(week, lines: lines)
        let dismissed = Set(week.dismissedCarryOvers ?? [])
        let dismissedTitles = Set(week.dismissedRepeating ?? [])
        let dismissedCategories = Set(week.dismissedCategories ?? [])
        // Deleted from this week: by its own ID or its source's (a week in between was saved
        // later); a repeating task also by title, for copies that never knew their source.
        let isDismissedCarryOver = { (task: ChecklistTask) in
            dismissed.contains(task.id) || task.carriedFrom.map(dismissed.contains) == true
        }
        let isDismissedRepeating = { (task: ChecklistTask) in
            dismissed.contains(task.id) || task.repeatsFrom.map(dismissed.contains) == true
                || dismissedTitles.contains(task.title)
        }
        // A task that comes into a later week as a copy (`mode`, as sync adds it).
        let comes = { (task: ChecklistTask) in
            task.mode == .repeating || (task.mode == .carryOver && !task.isCompleted)
        }

        // A copy coming back takes the name it was given here before it went (`keepOwnName`).
        func takeOwnName(_ copy: inout ChecklistTask, from task: ChecklistTask) {
            guard let name = week.ownNames?.removeValue(forKey: lines.first(of: task.id).uuidString) else { return }
            copy.title = name
            copy.hasOwnTitle = true
            if week.ownNames?.isEmpty == true { week.ownNames = nil }
        }

        for sourceCategory in source.categories where !sourceCategory.isThisWeekOnly {
            let sourceTasks = sourceCategory.tasks
            let ci: Int
            if let found = week.cardIndex(for: sourceCategory, of: source, lines: lines) {
                ci = found
            } else {
                guard follows, addsCategories, !dismissedCategories.contains(sourceCategory.name) else { continue }
                // A card missing from a later week: added, and filled below like any other.
                var card = Category(name: sourceCategory.name, symbol: sourceCategory.symbol)
                card.isPinned = sourceCategory.isPinned
                week.categories.append(card)
                ci = week.categories.count - 1
                changed = true
            }

            if follows {
                // Adopted: an untouched copy from before copies remembered their source, matched
                // as the rule matches by name (a carry-over with nothing checked yet).
                for task in sourceTasks where comes(task) && !week.has(task, comingAs: task.mode, card: nil, from: source, copies: present) {
                    guard let ti = week.categories[ci].tasks.firstIndex(where: { old in
                        old.copiedFrom == nil && !old.isUserEdited && old.isNamesake(of: task, as: task.mode)
                            && (task.mode == .repeating || (!old.isCompleted && !old.subtasks.contains(where: \.isCompleted)))
                    }) else { continue }
                    present.removed(week.categories[ci].tasks[ti])
                    if task.mode == .repeating {
                        week.categories[ci].tasks[ti].repeatsFrom = task.id
                    } else {
                        week.categories[ci].tasks[ti].carriedFrom = task.id
                    }
                    present.added(week.categories[ci].tasks[ti])
                    changed = true
                }

                // Untouched copies follow their source or go with it.
                let byID = Dictionary(sourceTasks.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
                // A name given a copy here that goes is kept, by its line, in case its task comes
                // back (checked off by mistake and unchecked, a week between saved or not).
                func keepOwnName(of copy: ChecklistTask) {
                    guard copy.hasOwnTitle else { return }
                    week.ownNames = (week.ownNames ?? [:]).merging([lines.first(of: copy.id).uuidString: copy.title]) { $1 }
                }
                // A copy that stays as the user's own: no longer its task's copy, so the task
                // comes beside it in the mode it has now.
                func makeOwn(_ ti: Int) {
                    let copy = week.categories[ci].tasks[ti]
                    var own = copy
                    own.carriedFrom = nil
                    own.repeatsFrom = nil
                    markEdited(&own)
                    present.removed(copy)
                    week.categories[ci].tasks[ti] = own
                    present.added(own)
                    changed = true
                }
                for ti in week.categories[ci].tasks.indices.reversed() {
                    let copy = week.categories[ci].tasks[ti]
                    guard let from = copy.copiedFrom else { continue }
                    // The mode it was copied in, as its link says (one the user changed may have
                    // another now).
                    let cameAs: TaskMode = copy.carriedFrom != nil ? .carryOver : .repeating
                    // Its source: the task it was copied from, or the source week's task in its
                    // line (it was copied before the week in between was saved), in that mode first.
                    let task = byID[from]
                        ?? sourceTasks.first { $0.mode == cameAs && lines.sameLine($0.id, copy.id) }
                        ?? sourceTasks.first { lines.sameLine($0.id, copy.id) }
                    guard !copy.isUserEdited, copy.syncMode != .oneTime else {
                        // The user changed it here: it neither follows nor goes. If its task now
                        // comes in another mode than it was copied in, the task comes beside it.
                        if let task, comes(task), task.mode != cameAs { makeOwn(ti) }
                        continue
                    }
                    let started = copy.isStartedCopy
                    if let task, task.mode == copy.syncMode {
                        if copy.syncMode == .carryOver {
                            // A carried copy with something checked is the user's work there.
                            guard !started else { continue }
                            guard !task.isCompleted else {
                                keepOwnName(of: copy)
                                present.removed(week.categories[ci].tasks.remove(at: ti))
                                changed = true
                                continue
                            }
                        }
                        var followed = copy.syncMode == .carryOver ? following(task, copy: copy) : followingRepeating(task, copy: copy)
                        if copy.syncMode == .carryOver { followed.carriedFrom = task.id } else { followed.repeatsFrom = task.id }
                        if followed != copy {
                            present.removed(copy)
                            week.categories[ci].tasks[ti] = followed
                            present.added(followed)
                            changed = true
                        }
                    } else if !started || copy.taskType == .list && copy.syncMode == .repeating && copy.checksChangedHere != true {
                        // Its source is finished with: deleted, or in another mode. (A repeating
                        // list's checks came with it: they don't say the user started on it,
                        // unless they were changed here.)
                        keepOwnName(of: copy)
                        present.removed(week.categories[ci].tasks.remove(at: ti))
                        changed = true
                    } else if let task, comes(task) {
                        // Started here, and its task now comes in another mode: it stays as the
                        // user's own, and the task comes in its new mode beside it.
                        makeOwn(ti)
                    }
                }

                for task in sourceTasks
                where task.mode == .repeating && !isDismissedRepeating(task) && !task.isExpired(before: cutoff)
                    && !week.has(task, comingAs: .repeating, card: ci, from: source, copies: present) {
                    var copy = arriving(resetRecurringTask(task), in: week.categories[ci])
                    takeOwnName(&copy, from: task)
                    week.categories[ci].tasks.append(copy)
                    present.added(copy)
                    changed = true
                }
            }

            for task in sourceTasks
            where task.mode == .carryOver && !task.isCompleted && !isDismissedCarryOver(task) && !task.isExpired(before: cutoff)
                && !week.has(task, comingAs: .carryOver, card: ci, from: source, copies: present) {
                var copy = arriving(carriedCopy(of: task), in: week.categories[ci])
                takeOwnName(&copy, from: task)
                week.categories[ci].tasks.append(copy)
                present.added(copy)
                changed = true
            }
            if follows, !(week.userOrderedCategories ?? []).contains(week.categories[ci].name),
               orderLikeSource(&week.categories[ci].tasks, source: sourceTasks) { changed = true }
        }
        return changed
    }

    /// Puts copies of `source`'s tasks in `source`'s order, so next week lists them the
    /// way this week does. Tasks added only to this week keep their places.
    /// Returns whether the order changed.
    private static func orderLikeSource(_ tasks: inout [ChecklistTask], source: [ChecklistTask]) -> Bool {
        let rank = Dictionary(source.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { first, _ in first })
        let sourceRank = { (task: ChecklistTask) in (task.repeatsFrom ?? task.carriedFrom).flatMap { rank[$0] } }
        let slots = tasks.indices.filter { sourceRank(tasks[$0]) != nil }
        let sorted = slots.map { tasks[$0] }.sorted { sourceRank($0)! < sourceRank($1)! }
        guard sorted.map(\.id) != slots.map({ tasks[$0].id }) else { return false }
        for (slot, task) in zip(slots, sorted) { tasks[slot] = task }
        return true
    }

    /// A copy of a carry-over task for the next week: its unchecked sub-tasks and its
    /// goal progress so far.
    private static func carriedCopy(of task: ChecklistTask) -> ChecklistTask {
        var newTask = ChecklistTask(title: task.title, mode: .carryOver, subtasks: task.subtasks.filter { !$0.isCompleted }.map {
            SubTask(title: $0.title, keepsDuplicate: $0.keepsDuplicate, link: $0.link)
        })
        newTask.keepsDuplicate = task.keepsDuplicate
        newTask.taskType = task.taskType
        newTask.goalTarget = task.goalTarget
        // A Week goal brings its total, with no days (they were last week's); a Day goal's
        // days were last week's, so it starts the week with none.
        newTask.goalProgress = task.isDayGoal ? (task.goalProgress == nil ? nil : 0) : task.goalProgress
        newTask.goalUnit = task.goalUnit
        newTask.goalUnitKind = task.goalUnitKind
        newTask.goalStep = task.goalStep
        newTask.goalDays = task.goalDays
        newTask.goalPeriod = task.goalPeriod
        newTask.goalWeekdays = task.goalWeekdays
        newTask.goalLimit = task.goalLimit
        newTask.isListFolded = task.isListFolded
        newTask.isPinned = task.isPinned
        newTask.link = task.link
        newTask.takeExpiry(from: task)
        newTask.carriedFrom = task.id
        return newTask
    }

    /// An untouched future copy updated from its source: title (unless the copy was given its
    /// own, `hasOwnTitle`), type and goal from the source; items checked off in the source
    /// drop out and new unchecked ones are added. Items added only to the copy stay.
    private static func following(_ task: ChecklistTask, copy: ChecklistTask) -> ChecklistTask {
        var copy = copy
        if !copy.hasOwnTitle { copy.title = task.title }
        copy.taskType = task.taskType
        copy.goalTarget = task.goalTarget
        // As `carriedCopy`: a Week goal's total with no days, a Day goal from none.
        copy.goalProgress = task.isDayGoal ? (task.goalProgress == nil ? nil : 0) : task.goalProgress
        copy.goalDayProgress = nil
        copy.goalOffWeekProgress = nil
        copy.goalUnit = task.goalUnit
        copy.goalUnitKind = task.goalUnitKind
        copy.goalStep = task.goalStep
        copy.goalDays = task.goalDays
        copy.goalPeriod = task.goalPeriod
        copy.goalWeekdays = task.goalWeekdays
        copy.goalLimit = task.goalLimit
        copy.link = task.link
        copy.takeExpiry(from: task)
        copy.keepsDuplicate = task.keepsDuplicate
        let pairs = itemPairs(source: task.subtasks, copy: copy.subtasks)
        var items: [SubTask] = []
        for (i, item) in copy.subtasks.enumerated() {
            guard let si = pairs[i] else { items.append(item); continue }
            let source = task.subtasks[si]
            guard !source.isCompleted else { continue }
            items.append(item.following(source))
        }
        let paired = Set(pairs.values)
        items += task.subtasks.indices
            .filter { !paired.contains($0) && !task.subtasks[$0].isCompleted }
            .map { SubTask(title: task.subtasks[$0].title, keepsDuplicate: task.subtasks[$0].keepsDuplicate, link: task.subtasks[$0].link) }
        copy.subtasks = items
        return copy
    }

    /// A later week's copy of a repeating task updated from its source: name (unless it has
    /// its own, `hasOwnTitle`), type and goal setup follow; the copy's own progress and checks
    /// stay. A list gains the source's new items and drops unchecked items the source no
    /// longer has.
    private static func followingRepeating(_ task: ChecklistTask, copy original: ChecklistTask) -> ChecklistTask {
        var copy = original
        if !copy.hasOwnTitle { copy.title = task.title }
        copy.taskType = task.taskType
        copy.goalTarget = task.goalTarget
        // Its own progress crosses a switch to or from Time as its source's did (30m logged
        // next week stayed 30, of 1.17 hours, and was done, 2026-11-20).
        if let progress = copy.goalProgress, original.goalKind != task.goalKind {
            copy.goalProgress = GoalUnitKind.converted(progress, from: original.goalKind, to: task.goalKind)
            copy.goalDayProgress = copy.goalDayProgress?.map { GoalUnitKind.converted($0, from: original.goalKind, to: task.goalKind) }
            copy.goalOffWeekProgress = copy.goalOffWeekProgress?.mapValues { GoalUnitKind.converted($0, from: original.goalKind, to: task.goalKind) }
        }
        copy.goalUnit = task.goalUnit
        copy.goalUnitKind = task.goalUnitKind
        copy.goalStep = task.goalStep
        copy.goalDays = task.goalDays
        copy.goalPeriod = task.goalPeriod
        copy.goalWeekdays = task.goalWeekdays
        copy.goalLimit = task.goalLimit
        copy.link = task.link
        copy.takeExpiry(from: task)
        if task.taskType != .goal {
            copy.goalProgress = nil
            copy.goalDayProgress = nil
            copy.goalOffWeekProgress = nil
        }
        copy.keepsDuplicate = task.keepsDuplicate
        if task.taskType == .list {
            // Its checks are its source's until they're changed here (`checksChangedHere`), as
            // a new week's copy has them (`resetRecurringTask`).
            let follows = original.checksChangedHere != true
            let pairs = itemPairs(source: task.subtasks, copy: copy.subtasks)
            var items: [SubTask] = []
            for (i, item) in copy.subtasks.enumerated() {
                guard let si = pairs[i] else {
                    // An unchecked item the source no longer has goes; a checked one stays.
                    if item.isCompleted { items.append(item) }
                    continue
                }
                var item = item.following(task.subtasks[si])
                if follows { item.isCompleted = task.subtasks[si].isCompleted }
                items.append(item)
            }
            let paired = Set(pairs.values)
            items += task.subtasks.indices.filter { !paired.contains($0) }.map {
                let source = task.subtasks[$0]
                return SubTask(title: source.title, isCompleted: follows && source.isCompleted, keepsDuplicate: source.keepsDuplicate, link: source.link)
            }
            copy.subtasks = items
            if copy.subtasks != original.subtasks, !copy.subtasks.isEmpty {
                copy.isCompleted = copy.subtasks.allSatisfy(\.isCompleted)
            }
        }
        // A changed target re-decides whether the goal is met (a new unit changes it), and so does a new type (as
        // `updateTaskType` decides it: a checkbox keeps its check).
        if task.taskType == .goal, copy.goalTarget != original.goalTarget || copy.taskType != original.taskType
            || copy.goalPeriod != original.goalPeriod || copy.goalDays != original.goalDays
            || copy.goalWeekdays != original.goalWeekdays || copy.goalLimit != original.goalLimit {
            copy.isCompleted = copy.goalIsComplete
        } else if task.taskType == .list, original.taskType != .list {
            copy.isCompleted = !copy.subtasks.isEmpty && copy.subtasks.allSatisfy(\.isCompleted)
        }
        return copy
    }

    /// Which of its source's items each of a following copy's items is (copy index → source
    /// index): the same name and link first, then the same name, in order (an item whose link
    /// changed in the source). Each source item pairs once, so two items of one name ("Instagram",
    /// two posts) stay two, each with its own link (by name alone, both took the first one's,
    /// and checking one dropped both: the 1.2 logic test's 3).
    static func itemPairs(source: [SubTask], copy: [SubTask]) -> [Int: Int] {
        var pairs: [Int: Int] = [:]
        var used = Set<Int>()
        for sameLink in [true, false] {
            for (i, item) in copy.enumerated() where pairs[i] == nil {
                guard let si = source.indices.first(where: { si in
                    !used.contains(si) && source[si].title == item.title
                        && (!sameLink || source[si].link?.absoluteString == item.link?.absoluteString)
                }) else { continue }
                pairs[i] = si
                used.insert(si)
            }
        }
        return pairs
    }

    /// Next week's copy of a repeating task: unchecked, with goal progress back to zero.
    /// A repeating list keeps its items as they were, checked ones included (like a
    /// standing shopping list), and is done only if every item is still checked.
    private static func resetRecurringTask(_ task: ChecklistTask) -> ChecklistTask {
        let keepsItems = task.taskType == .list
        let subtasks = task.subtasks.map {
            SubTask(title: $0.title, isCompleted: keepsItems && $0.isCompleted, keepsDuplicate: $0.keepsDuplicate, link: $0.link)
        }
        var newTask = ChecklistTask(title: task.title, mode: .repeating, subtasks: subtasks)
        newTask.keepsDuplicate = task.keepsDuplicate
        newTask.isCompleted = keepsItems && !subtasks.isEmpty && subtasks.allSatisfy(\.isCompleted)
        newTask.taskType = task.taskType
        newTask.goalTarget = task.goalTarget
        newTask.goalProgress = 0
        newTask.goalUnit = task.goalUnit
        newTask.goalUnitKind = task.goalUnitKind
        newTask.goalStep = task.goalStep
        newTask.goalDays = task.goalDays
        newTask.goalPeriod = task.goalPeriod
        newTask.goalWeekdays = task.goalWeekdays
        newTask.goalLimit = task.goalLimit
        newTask.isListFolded = task.isListFolded
        newTask.isPinned = task.isPinned
        newTask.link = task.link
        newTask.takeExpiry(from: task)
        newTask.repeatsFrom = task.id
        return newTask
    }

    // MARK: - Category CRUD

    /// Adds a category to the selected week. Unless `thisWeekOnly`, it rolls forward
    /// into later weeks like every other category.
    func addCategory(name: String, symbol: String, thisWeekOnly: Bool = false) {
        let name = Self.cleanName(name)
        guard !name.isEmpty,
              !Self.containsName(name, in: selectedWeek?.categories.map(\.name) ?? []),
              let wi = editableSelectedWeekIndex() else { return }
        var category = Category(name: name, symbol: symbol)
        category.isThisWeekOnly = thisWeekOnly
        weeks[wi].categories.append(category)
        weeks[wi].dismissedCategories?.removeAll { $0 == name }
        noteEdit(named: name)
        save()
    }

    /// Deletes the category (matched by name) from the viewed week and every later week,
    /// so future-week syncing can't bring it back. Earlier weeks keep it. A "this week
    /// only" category is deleted from the viewed week alone. Its saved template is kept
    /// (or created) so it can be re-added from Add Category.
    func deleteCategory(_ categoryID: UUID) {
        guard let wi = editableSelectedWeekIndex(),
              let category = weeks[wi].categories.first(where: { $0.id == categoryID }) else { return }
        rememberForUndo("“\(category.name)”")
        let fromDay = weeks[wi].startDay
        if category.isThisWeekOnly {
            weeks[wi].categories.removeAll { $0.id == categoryID }
        } else {
            for index in weeks.indices where weeks[index].startDay >= fromDay {
                // Its carried and repeating copies stay deleted too, so adding the category
                // back later starts it empty, as the delete message says.
                for task in weeks[index].categories.filter({ $0.name == category.name }).flatMap(\.tasks) {
                    for link in [task.carriedFrom, task.repeatsFrom].compactMap({ $0 }) {
                        weeks[index].dismissCarryOver(link)
                    }
                }
                weeks[index].categories.removeAll { $0.name == category.name }
            }
            // The week before may still have it; a future week's sync would add it back.
            if isFutureWeek(weeks[wi]), !(weeks[wi].dismissedCategories ?? []).contains(category.name) {
                weeks[wi].dismissedCategories = (weeks[wi].dismissedCategories ?? []) + [category.name]
            }
        }
        saveDelete()
        keepSavedCategory(for: category)
    }

    /// Makes sure `category` has a saved category, unless the user removed that saved
    /// category (deleting or keeping the card mustn't bring it back).
    private func keepSavedCategory(for category: Category) {
        let name = Self.cleanName(category.name)
        if !name.isEmpty && !Self.containsName(name, in: savedCategories.map(\.name))
            && !Self.containsName(name, in: removedSavedCategoryNames) {
            appendSavedCategory(name: name, symbol: category.symbol)
        }
    }

    /// Turns "This week only" on or off for a category in the viewed week (its card's
    /// edit mode). On: its carry-over and repeating tasks become one-time, since nothing
    /// in it comes back (each remembers its mode), and later weeks lose it, keeping only
    /// tasks the user added or changed there. Off: its tasks get their modes back, and it
    /// comes back in later weeks like any category.
    func setCategoryThisWeekOnly(_ categoryID: UUID, _ thisWeekOnly: Bool) {
        guard let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              weeks[wi].categories[ci].isThisWeekOnly != thisWeekOnly else { return }
        let category = weeks[wi].categories[ci]
        weeks[wi].categories[ci].isThisWeekOnly = thisWeekOnly
        if !thisWeekOnly { restoreModes(wi, ci) }
        if thisWeekOnly {
            for ti in category.tasks.indices where category.tasks[ti].mode != .oneTime {
                weeks[wi].categories[ci].tasks[ti] = Self.madeOneTime(category.tasks[ti])
                weeks[wi].categories[ci].tasks[ti].isUserEdited = true
            }
            // Later weeks lose the copies of its tasks the user hasn't touched there (nor
            // started: progress on a repeating goal's copy was lost, 2026-11-20), and the
            // category itself once nothing of theirs is left in it.
            let fromDay = weeks[wi].startDay
            for index in weeks.indices where weeks[index].startDay > fromDay {
                guard let li = weeks[index].categories.firstIndex(where: { $0.name == category.name }) else { continue }
                weeks[index].categories[li].tasks.removeAll { !$0.isUserEdited && !$0.isStartedCopy }
                if weeks[index].categories[li].tasks.isEmpty { weeks[index].categories.remove(at: li) }
            }
        }
        noteEdit(categoryID)
        save()
        if !thisWeekOnly { keepSavedCategory(for: category) }
    }

    /// A carry-over or repeating task comes back next week, so its category has to as
    /// well: adding one to a "This week only" category (or changing a task to one) turns
    /// that off, and its other tasks get their modes back as when the switch is turned off.
    private func keepCategory(_ wi: Int, _ ci: Int, for mode: TaskMode) {
        guard mode != .oneTime, weeks[wi].categories[ci].isThisWeekOnly else { return }
        weeks[wi].categories[ci].isThisWeekOnly = false
        restoreModes(wi, ci)
        keepSavedCategory(for: weeks[wi].categories[ci])
    }

    /// A task made one-time for a "This week only" card, remembering its mode (and whether
    /// the user had changed it) for when the card stops being this week only.
    private static func madeOneTime(_ task: ChecklistTask) -> ChecklistTask {
        guard task.mode != .oneTime else { return task }
        var task = task
        task.modeBeforeThisWeekOnly = .init(mode: task.mode, wasUserEdited: task.isUserEdited)
        task.mode = .oneTime
        return task
    }

    /// A copy synced into `category`: one-time if the card is this week only, since
    /// nothing in it carries on (the copy remembers its mode, like the card's other tasks).
    /// A task copied into `category` by sync: one-time in a This week only card, and not
    /// pinned once the card has its two pinned tasks (a copy's pin could make a third).
    private static func arriving(_ task: ChecklistTask, in category: Category) -> ChecklistTask {
        var task = category.isThisWeekOnly ? madeOneTime(task) : task
        if task.isPinned && category.pinnedTaskCount >= Category.maxPinnedTasks { task.isPinned = false }
        return task
    }

    /// Puts back the modes a card's tasks had before it was made this week only.
    private func restoreModes(_ wi: Int, _ ci: Int) {
        for ti in weeks[wi].categories[ci].tasks.indices {
            guard let saved = weeks[wi].categories[ci].tasks[ti].modeBeforeThisWeekOnly else { continue }
            weeks[wi].categories[ci].tasks[ti].mode = saved.mode
            weeks[wi].categories[ci].tasks[ti].isUserEdited = saved.wasUserEdited
            weeks[wi].categories[ci].tasks[ti].modeBeforeThisWeekOnly = nil
        }
    }

    /// A This week only card holds only one-time tasks, each remembering its mode (as when
    /// the switch is turned on, and as copies arrive there). Data saved by 1.0.2 can still
    /// have carry-over or repeating copies that sync put there before arrivals were made
    /// one-time; they're made one-time the same way (still following their source by the
    /// mode they had), so none says Carry Over and then doesn't carry. Past weeks stay as
    /// they were.
    private func makeThisWeekOnlyCardsOneTime() {
        var changed = false
        for wi in weeks.indices where !isPastWeek(weeks[wi]) {
            for ci in weeks[wi].categories.indices where weeks[wi].categories[ci].isThisWeekOnly {
                for ti in weeks[wi].categories[ci].tasks.indices where weeks[wi].categories[ci].tasks[ti].mode != .oneTime {
                    weeks[wi].categories[ci].tasks[ti] = Self.madeOneTime(weeks[wi].categories[ci].tasks[ti])
                    changed = true
                }
            }
        }
        if changed { save() }
    }

    /// Categories added for this week only before they were kept in Saved Categories
    /// get a saved category too (unless the user removed one with that name).
    private func saveThisWeekOnlyCategories() {
        for week in weeks where !isPastWeek(week) {
            for category in week.categories where category.isThisWeekOnly { keepSavedCategory(for: category) }
        }
    }

    /// Renames a category in this week and every future week, and its saved category,
    /// so they stay linked (weeks match categories by name). Past weeks keep the old
    /// name. Fails if another category in this week, or another saved category, has it.
    @discardableResult
    func renameCategory(_ categoryID: UUID, newName: String) -> Bool {
        let newName = Self.cleanName(newName)
        guard !newName.isEmpty,
              let wi = editableSelectedWeekIndex(),
              let oldName = weeks[wi].categories.first(where: { $0.id == categoryID })?.name else { return false }
        let week = weeks[wi]
        guard newName != oldName else { return true }
        // The rename reaches every later week with this category, so their other
        // categories count too (a this-week-only "Trip" there, say).
        var otherNames = week.categories.filter { $0.id != categoryID }.map(\.name)
            + savedCategories.filter { $0.name != oldName }.map(\.name)
        for other in weeks where !isPastWeek(other) && other.categories.contains(where: { $0.name == oldName }) {
            otherNames += other.categories.map(\.name).filter { $0 != oldName }
        }
        guard !Self.containsName(newName, in: otherNames) else { return false }
        updateCategories(named: oldName) { $0.name = newName }
        renameDismissedCategory(oldName, to: newName)
        moveEditTime(from: oldName, to: newName)
        if let ti = savedCategories.firstIndex(where: { $0.name == oldName }) {
            savedCategories[ti].name = newName
            saveSettings()
        }
        return true
    }

    /// Changes a category's icon in this week, every future week, and its saved category.
    func setCategorySymbol(_ categoryID: UUID, symbol: String) {
        guard let wi = editableSelectedWeekIndex(),
              let name = weeks[wi].categories.first(where: { $0.id == categoryID })?.name else { return }
        updateCategories(named: name) { $0.symbol = symbol }
        if let ti = savedCategories.firstIndex(where: { $0.name == name }) {
            savedCategories[ti].symbol = symbol
            saveSettings()
        }
    }

    /// Puts categories in the order of `names` in this week and every future week.
    /// Categories not named keep their relative order, after the named ones.
    func setCategoryOrder(_ names: [String]) {
        guard editableSelectedWeekIndex() != nil else { return }
        let rank = Dictionary(names.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        var changed = false
        for wi in weeks.indices where !isPastWeek(weeks[wi]) {
            let sorted = weeks[wi].categories.enumerated()
                .sorted { (rank[$0.element.name] ?? names.count, $0.offset) < (rank[$1.element.name] ?? names.count, $1.offset) }
                .map(\.element)
            if sorted.map(\.id) != weeks[wi].categories.map(\.id) {
                weeks[wi].categories = sorted
                changed = true
            }
        }
        if changed { save() }
    }

    /// A future week remembers categories deleted from it by name; after a rename it must
    /// remember the new name, or syncing would add the category back under it.
    private func renameDismissedCategory(_ oldName: String, to newName: String) {
        guard oldName != newName else { return }
        var changed = false
        for wi in weeks.indices where !isPastWeek(weeks[wi]) {
            if let ordered = weeks[wi].userOrderedCategories, ordered.contains(oldName) {
                weeks[wi].userOrderedCategories = ordered.map { $0 == oldName ? newName : $0 }
                changed = true
            }
            guard let dismissed = weeks[wi].dismissedCategories, dismissed.contains(oldName) else { continue }
            weeks[wi].dismissedCategories = dismissed.map { $0 == oldName ? newName : $0 }
            changed = true
        }
        if changed { save() }
    }

    /// Applies `change` to the category named `name` in the current and future weeks.
    private func updateCategories(named name: String, _ change: (inout Category) -> Void) {
        for wi in weeks.indices where !isPastWeek(weeks[wi]) {
            for ci in weeks[wi].categories.indices where weeks[wi].categories[ci].name == name {
                change(&weeks[wi].categories[ci])
            }
        }
        save()
    }

    // MARK: - Task CRUD

    /// Returns the new task's ID.
    @discardableResult
    func addTask(categoryID: UUID, title: String, mode: TaskMode = .carryOver, type: TaskType = .checkbox) -> UUID? {
        guard let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }) else { return nil }
        // Last, in the order given: tests build their cards with it. The app's adds go
        // through `placeParsedTask`, which puts them on top (`insertNew`).
        let task = ChecklistTask(title: title, mode: mode, taskType: type, isUserEdited: true)
        weeks[wi].categories[ci].tasks.append(task)
        keepCategory(wi, ci, for: mode)
        noteEdit(categoryID)
        save()
        return task.id
    }

    /// Moves a task within its category to where `targetID` is. Later weeks' copies take
    /// the new order when they next sync with this week.
    func moveTask(categoryID: UUID, taskID: UUID, to targetID: UUID) {
        guard taskID != targetID,
              let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let from = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }),
              let to = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == targetID }),
              // Among the tasks pinned like it (`reorderGroup`).
              weeks[wi].categories[ci].tasks[from].isPinned == weeks[wi].categories[ci].tasks[to].isPinned else { return }
        weeks[wi].categories[ci].tasks.move(fromOffsets: [from], toOffset: to > from ? to + 1 : to)
        // Syncing with the week before must not put the old order back.
        let name = weeks[wi].categories[ci].name
        if !(weeks[wi].userOrderedCategories ?? []).contains(name) {
            weeks[wi].userOrderedCategories = (weeks[wi].userOrderedCategories ?? []) + [name]
        }
        noteEdit(categoryID)
        save()
    }

    /// Moves a task one place up (-1) or down (+1) in its category, among the pinned tasks
    /// if it's pinned, else among the rest.
    func moveTask(categoryID: UUID, taskID: UUID, by offset: Int) {
        guard let tasks = selectedWeek?.categories.first(where: { $0.id == categoryID })?.reorderGroup(for: taskID),
              let index = tasks.firstIndex(where: { $0.id == taskID }),
              tasks.indices.contains(index + offset) else { return }
        moveTask(categoryID: categoryID, taskID: taskID, to: tasks[index + offset].id)
    }

    /// Adds a task to a later week than the one viewed (next week, for a day gone by this
    /// week), into its card named `name`, saving that week first if it's still a preview.
    /// Nil, with nothing changed, when that week has no such card. `isEdit` false (a task
    /// a setting moved) leaves the card's edit time, which sorts the cards, alone.
    /// `onTop`: a task the user adds or moves there goes on top (`insertNew`); one the app
    /// places (a date's next one, a week-start change's move) goes last, as it always has.
    func addTask(_ task: ChecklistTask, toWeekStarting start: DayKey, categoryNamed name: String,
                 isEdit: Bool = true, keepsUndo: Bool = false, onTop: Bool = false) -> UUID? {
        guard persistenceError == nil else { return nil }
        var wi = storedWeekIndex(startingOn: start)
        if wi == nil {
            var preview = withoutNextDates(previewWeek(for: midweek(start)))
            guard isFutureWeek(preview), preview.categories.contains(where: { $0.name == name }) else { return nil }
            preview.didFinalSync = false
            weeks.append(preview)
            sortWeeks()
            wi = storedWeekIndex(startingOn: start)
        }
        guard let wi, let ci = weeks[wi].categories.firstIndex(where: { $0.name == name }) else { return nil }
        var task = task
        task.isUserEdited = true
        if onTop { insertNew(task, into: ci, of: wi) } else { weeks[wi].categories[ci].tasks.append(task) }
        keepCategory(wi, ci, for: task.mode)
        if isEdit { noteEdit(named: name) }
        save(keepsUndo: keepsUndo)
        return task.id
    }

    /// Adds a fully built task (a parsed one, with its goal or items) in one save, on top
    /// (`insertNew`), or right after `anchor`: the line before it, pasted with it.
    @discardableResult
    func addTask(_ task: ChecklistTask, categoryID: UUID, after anchor: UUID? = nil) -> UUID? {
        guard let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }) else { return nil }
        var task = task
        task.isUserEdited = true
        insertNew(task, into: ci, of: wi, after: anchor)
        keepCategory(wi, ci, for: task.mode)
        noteEdit(categoryID)
        save()
        return task.id
    }

    func toggleTask(categoryID: UUID, taskID: UUID) {
        guard let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        weeks[wi].categories[ci].tasks[ti].isCompleted.toggle()
        // Checking a task with sub-tasks (or a list) checks them all, so the task and its
        // sub-tasks never disagree (see toggleSubtask). Unchecking it straight after puts
        // back the checks it had (a mis-tap loses nothing); otherwise it clears them.
        let isCompleted = weeks[wi].categories[ci].tasks[ti].isCompleted
        let subtasks = weeks[wi].categories[ci].tasks[ti].subtasks
        if isCompleted {
            subtaskChecksBeforeCheck[taskID] = Dictionary(uniqueKeysWithValues: subtasks.map { ($0.id, $0.isCompleted) })
        }
        let before = isCompleted ? nil : subtaskChecksBeforeCheck.removeValue(forKey: taskID)
        for si in subtasks.indices {
            weeks[wi].categories[ci].tasks[ti].subtasks[si].isCompleted = isCompleted || (before?[subtasks[si].id] ?? false)
        }
        if !subtasks.isEmpty { weeks[wi].categories[ci].tasks[ti].checksChangedHere = true }
        noteEdit(categoryID)
        save()
    }

    /// With `undoable` false (taking back a Smart Add) there's no Undo message and the
    /// category's edit time isn't touched.
    func deleteTask(categoryID: UUID, taskID: UUID, undoable: Bool = true) {
        guard let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }) else { return }
        if let task = weeks[wi].categories[ci].tasks.first(where: { $0.id == taskID }) {
            if undoable { rememberForUndo("“\(task.title)”") }
            if let sourceID = task.carriedFrom {
                weeks[wi].dismissCarryOver(sourceID)
            }
            // In a future week, a deleted repeating task must not be synced back in.
            // Remembered by its source, so a different task given the same name still
            // repeats into this week; by title only if the copy never knew its source.
            if task.syncMode == .repeating && isFutureWeek(weeks[wi]) {
                if let sourceID = task.repeatsFrom {
                    weeks[wi].dismissCarryOver(sourceID)
                } else if !task.isUserEdited, !(weeks[wi].dismissedRepeating ?? []).contains(task.title) {
                    // (A task the user made in this week isn't a copy: deleting it mustn't
                    // block a repeating task of the same name.)
                    weeks[wi].dismissedRepeating = (weeks[wi].dismissedRepeating ?? []) + [task.title]
                }
            }
        }
        weeks[wi].categories[ci].tasks.removeAll { $0.id == taskID }
        guard undoable else { return save() }
        noteEdit(categoryID)
        saveDelete()
    }

    /// Moves a task to another card in its week (1.3 step 3, Move to…). Its type, mode, day,
    /// date, time, link and checks come with it, and its pin if the card has room; into a Just
    /// this week card it's One-Time, as anything added there is. Its untouched copies in saved
    /// later weeks move too, into the card of that name there; past weeks keep theirs, as
    /// history. Undo, in the delete's message, puts it all back.
    func moveTask(categoryID: UUID, taskID: UUID, toCategoryID target: UUID) {
        guard target != categoryID, let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }),
              let tci = weeks[wi].categories.firstIndex(where: { $0.id == target }) else { return }
        let fromName = weeks[wi].categories[ci].name, toName = weeks[wi].categories[tci].name
        var task = weeks[wi].categories[ci].tasks[ti]
        rememberForUndo("“\(task.title)” to \(toName)", verb: "Moved")
        let lines = TaskLines(weeks)
        let line = lines.first(of: taskID)
        weeks[wi].categories[ci].tasks.remove(at: ti)
        placeMoved(&task, into: tci, of: wi)
        let start = weeks[wi].startDay
        for w in weeks.indices where weeks[w].startDay > start {
            guard let from = weeks[w].categories.firstIndex(where: { $0.name.caseInsensitiveCompare(fromName) == .orderedSame }),
                  let to = weeks[w].categories.firstIndex(where: { $0.name.caseInsensitiveCompare(toName) == .orderedSame }),
                  from != to else { continue }
            let moving = weeks[w].categories[from].tasks.filter { lines.first(of: $0.id) == line && !$0.isUserEdited }
            guard !moving.isEmpty else { continue }
            let ids = Set(moving.map(\.id))
            weeks[w].categories[from].tasks.removeAll { ids.contains($0.id) }
            for var copy in moving { placeMoved(&copy, into: to, of: w) }
        }
        noteEdit(categoryID)
        noteEdit(target)
        saveDelete()
    }

    /// A moved task (or copy) on top of its new card (`insertNew`): One-Time in a Just this
    /// week card, and unpinned where the card has its pins already.
    private func placeMoved(_ task: inout ChecklistTask, into ci: Int, of wi: Int) {
        if weeks[wi].categories[ci].isThisWeekOnly { task.mode = .oneTime }
        if task.isPinned, weeks[wi].categories[ci].tasks.filter(\.isPinned).count >= Category.maxPinnedTasks { task.isPinned = false }
        insertNew(task, into: ci, of: wi)
    }

    /// A task the user adds or brings to a card goes first among its unpinned tasks, the
    /// pinned ones still shown above it (`orderedTasks`): Add Task is at the card's top (the
    /// user, 2026-12-04, "sorted newest to oldest"). After `anchor` when that's in the card:
    /// pasted lines keep their order. The copies a week makes itself keep their place.
    private func insertNew(_ task: ChecklistTask, into ci: Int, of wi: Int, after anchor: UUID? = nil) {
        if let anchor, let at = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == anchor }) {
            weeks[wi].categories[ci].tasks.insert(task, at: at + 1)
        } else {
            weeks[wi].categories[ci].tasks.insert(task, at: 0)
        }
    }

    /// A task in the viewed week, read without saving a preview week.
    func viewedTask(_ categoryID: UUID, _ taskID: UUID) -> ChecklistTask? {
        selectedWeek?.categories.first { $0.id == categoryID }?.tasks.first { $0.id == taskID }
    }

    // Edits that change nothing are ignored: marking the task edited would stop a
    // carried or repeating copy from following its source.

    /// Picking a mode, even the one the task has, also brings it back into later weeks it was
    /// deleted from (`undismissCopies`; the user asked, 2026-11-12: a list carried into next
    /// week, its copy there renamed and then deleted, never came back however its mode was
    /// set). The same mode isn't an edit: only that changes.
    func updateTaskMode(categoryID: UUID, taskID: UUID, mode: TaskMode) {
        guard let task = viewedTask(categoryID, taskID), let week = selectedWeek, !isPastWeek(week) else { return }
        guard task.mode != mode else {
            if undismissCopies(of: taskID, after: week.startDay) { save() }
            return
        }
        guard let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        weeks[wi].categories[ci].tasks[ti].mode = mode
        // A day and a date are one choice for a task that isn't Repeating (`setTaskDate`):
        // leaving Repeating, it takes its date's day, or none for a date in a later week. It
        // kept the day it repeated on: "BIO 340 exam Sun" beside its Friday date (Zoe, the
        // 2026-12-01 study).
        if task.mode == .repeating, let date = task.expiresOn {
            let weekday = ChecklistTask.dateWeekday(date, wholeWeek: task.expiresWithWeek, weekStart: weeks[wi].startDay, calendar: calendar)
            if weeks[wi].categories[ci].tasks[ti].dayOfWeek != weekday {
                weeks[wi].categories[ci].tasks[ti].dayOfWeek = weekday
                weeks[wi].categories[ci].tasks[ti].daySetOn = weekday == nil ? nil : today
            }
        }
        markEdited(wi, ci, ti)
        // The user picked this mode: it isn't put back to the one from before This week only.
        weeks[wi].categories[ci].tasks[ti].modeBeforeThisWeekOnly = nil
        keepCategory(wi, ci, for: mode)
        undismissCopies(of: taskID, after: weeks[wi].startDay)
        noteEdit(categoryID)
        save()
        // Made One-Time with a date after its week: into its date's week, as giving a one-time
        // task that date does, the screen following with the usual note. It stayed, "Dec 22 ·
        // in 3 weeks", until a week-start change moved it without a word (Nadia, the conflicts
        // study, 2026-11-25).
        if mode == .oneTime, let date = task.expiresOn {
            _ = moveToItsDatesWeek(categoryID: categoryID, taskID: taskID, lastDay: date, wholeWeek: task.expiresWithWeek)
        }
    }

    /// A past week's task given another mode (its type/mode popup there shows only the modes):
    /// the past week records it, and Repeating, or Carry Over for a task that isn't done,
    /// brings it into this week's card of the same name as it would have come with that mode:
    /// Carry Over with its unchecked items, Repeating unchecked (a list keeps its checks). The
    /// weeks after follow as usual, and the screen goes there (`addedElsewhere`). The user,
    /// 2026-11-16: a list set One-Time by mistake stayed in last week, and past weeks couldn't
    /// be changed. Returns the copy's ID.
    ///
    /// Never nothing without a word (the 2026-11-16 review):
    /// - Already here, by the rule sync uses (`Week.copy(of:comingAs:card:from:lines:)`: a task in
    ///   its line, in any card, or one of its name, day and the mode picked in its card): the
    ///   screen goes to it, "Already in this week".
    /// - Into this week's card of its name, or the card it was renamed to since (`Week.cardIndex`).
    /// - Neither this week (deleted, or This week only then): the card comes
    ///   back, as from Saved Categories, with the task in it. A This week only card here stops
    ///   being one, as when one of its tasks is given Carry Over or Repeating (`keepCategory`).
    /// - Done (for Carry Over): it stays, and a pop-up there says why (`stayedNote`). One-Time
    ///   brings nothing and says nothing: that's what was picked.
    /// - Its date gone by (ran out): it comes without the date (or the day, or the date's
    ///   repeat: the next one is already in its week), from its mode button as from Last Week's
    ///   Bring. One rule: the mode button refused it ("Its date has gone by… so it stays in that
    ///   week") while Bring brought it, and its note and Help said it could (Sam, the release
    ///   study, 2026-11-26).
    @discardableResult
    func bringIntoCurrentWeek(categoryID: UUID, taskID: UUID, fromWeekStarting start: DayKey, mode: TaskMode,
                              keepingBoth: Bool = false) -> UUID? {
        guard persistenceError == nil, let pw = storedWeekIndex(startingOn: start), isPastWeek(weeks[pw]),
              let pc = weeks[pw].categories.firstIndex(where: { $0.id == categoryID }),
              let pt = weeks[pw].categories[pc].tasks.firstIndex(where: { $0.id == taskID }) else { return nil }
        let task = weeks[pw].categories[pc].tasks[pt]
        let pastCard = weeks[pw].categories[pc]
        let name = pastCard.name
        weeks[pw].categories[pc].tasks[pt].mode = mode
        weeks[pw].categories[pc].tasks[pt].modeBeforeThisWeekOnly = nil
        defer { save() }
        guard mode != .oneTime else { return nil }
        guard mode == .repeating || !task.isCompleted else {
            stayedNote = StayedNote(title: "Done tasks don't carry over",
                                    detail: "Pick Repeating to have “\(task.title)” back every week, \(task.taskType == .list ? "with its checks" : "unchecked").")
            return nil
        }
        var made = mode == .repeating ? Self.resetRecurringTask(task) : Self.carriedCopy(of: task)
        if made.isExpired(before: weekStartDay(containing: currentDate)) {
            made.expiresOn = nil
            made.expirySetOn = nil
            made.expiresWithWeek = false
            made.dayOfWeek = nil
            made.dateRepeat = nil
            made.dateRepeatDay = nil
        }
        let current = ensureWeekExists(for: currentDate)
        guard let cw = weeks.firstIndex(where: { $0.id == current.id }) else { return nil }

        // Already here by the one rule for copies (`Week.copy(of:comingAs:card:from:lines:)`), and
        // into the card of its name or the card it was renamed to since (`Week.cardIndex`).
        let lines = TaskLines(weeks + Array(lastPreviews.values))
        let card = weeks[cw].cardIndex(for: pastCard, of: weeks[pw], lines: lines)
        if let place = weeks[cw].copy(of: task, comingAs: mode, card: card, from: weeks[pw], lines: lines) {
            let holder = weeks[cw].categories[place.category]
            let present = holder.tasks[place.task]
            addedElsewhere = AddedElsewhere(taskID: present.id, categoryName: holder.name, weekStart: weeks[cw].startDay,
                                            text: task.title, message: "“\(task.title)” is already here",
                                            isSmartAdd: false, canUndo: false,
                                            detail: "“\(present.title)” is in \(holder.name) this week, so nothing was added.",
                                            title: "Already in this week")
            return nil
        }

        let ci: Int
        if let card {
            ci = card
        } else {
            let symbol = savedCategories.first { Self.cleanName($0.name).caseInsensitiveCompare(name) == .orderedSame }?.symbol
            weeks[cw].categories.append(Category(name: name, symbol: symbol ?? pastCard.symbol))
            weeks[cw].dismissedCategories?.removeAll { $0 == name }
            ci = weeks[cw].categories.count - 1
            keepSavedCategory(for: weeks[cw].categories[ci])
        }
        keepCategory(cw, ci, for: mode)
        let copy = Self.arriving(made, in: weeks[cw].categories[ci])
        insertNew(copy, into: ci, of: cw)
        // Keep Both, picked when this week's card had a task of its name in another mode
        // (`namesakeInCurrentWeek`): neither is marked Duplicate.
        if keepingBoth { Self.keepDuplicates(of: copy, in: &weeks[cw].categories[ci]) }
        undismissCopies(of: task.id, after: start)
        let cardName = weeks[cw].categories[ci].name
        noteEdit(named: cardName)
        let from = start.date(in: calendar).formatted(.dateTime.month(.abbreviated).day().locale(.gregorian))
        let why = mode == .repeating ? "A Repeating task comes back every week." : "A Carry Over task comes along until it's done."
        addedElsewhere = AddedElsewhere(taskID: copy.id, categoryName: cardName, weekStart: weeks[cw].startDay, text: task.title,
                                        message: "“\(task.title)” is here from the week of \(from), \(mode == .repeating ? "repeating" : "carrying over")",
                                        isSmartAdd: false, canUndo: false,
                                        detail: card == nil ? "Its card, \(name), is back in this week too. \(why)" : why,
                                        title: "Brought to this week")
        return copy.id
    }

    /// The saved weeks after `start` forget that the task, or a copy of it, was deleted from
    /// them, so syncing with the week before brings it back (copies found through `TaskLines`,
    /// in saved weeks and the previews shown: a copy deleted two weeks ahead is recorded by the
    /// copy in the week between). Returns whether any forgot.
    @discardableResult
    private func undismissCopies(of taskID: UUID, after start: DayKey) -> Bool {
        let lines = TaskLines(weeks + Array(lastPreviews.values))
        let isTaskOrCopy = { (id: UUID) in id == taskID || lines.isCopy(id, of: taskID) }
        var changed = false
        for wi in weeks.indices where weeks[wi].startDay > start {
            guard let dismissed = weeks[wi].dismissedCarryOvers, dismissed.contains(where: isTaskOrCopy) else { continue }
            weeks[wi].dismissedCarryOvers = dismissed.filter { !isTaskOrCopy($0) }
            changed = true
        }
        return changed
    }

    /// Bringing a past week's task back (`bringIntoCurrentWeek`) where this week's card for it
    /// has a task of its name and day in another mode: that task, which bringing it back would
    /// put a second one beside, so the past week's mode popup asks first (Keep Both, or give
    /// that one the mode picked; the user's ask, 2026-11-18). Nil when there's none, or when
    /// bringing it back would add nothing anyway (already here by the rule for copies, done,
    /// past its date, One-Time) or this week hasn't been made yet.
    func namesakeInCurrentWeek(categoryID: UUID, taskID: UUID, fromWeekStarting start: DayKey,
                               mode: TaskMode) -> (title: String, mode: TaskMode, cardName: String)? {
        namesakePlace(categoryID: categoryID, taskID: taskID, fromWeekStarting: start, mode: mode).map { place in
            let card = weeks[place.cw].categories[place.ci]
            return (card.tasks[place.ti].title, card.tasks[place.ti].syncMode, card.name)
        }
    }

    private func namesakePlace(categoryID: UUID, taskID: UUID, fromWeekStarting start: DayKey,
                               mode: TaskMode) -> (pw: Int, pc: Int, pt: Int, cw: Int, ci: Int, ti: Int)? {
        guard persistenceError == nil, mode != .oneTime,
              let pw = storedWeekIndex(startingOn: start), isPastWeek(weeks[pw]),
              let pc = weeks[pw].categories.firstIndex(where: { $0.id == categoryID }),
              let pt = weeks[pw].categories[pc].tasks.firstIndex(where: { $0.id == taskID }),
              let cw = storedWeekIndex(startingOn: weekStartDay(containing: currentDate)) else { return nil }
        let task = weeks[pw].categories[pc].tasks[pt]
        guard mode == .repeating || !task.isCompleted, !task.isExpired(before: weekStartDay(containing: currentDate)) else { return nil }
        let lines = TaskLines(weeks + Array(lastPreviews.values))
        let pastCard = weeks[pw].categories[pc]
        guard let ci = weeks[cw].cardIndex(for: pastCard, of: weeks[pw], lines: lines),
              weeks[cw].copy(of: task, comingAs: mode, card: ci, from: weeks[pw], lines: lines) == nil else { return nil }
        let key = DuplicateNames.key(task.title)
        guard let ti = weeks[cw].categories[ci].tasks.firstIndex(where: {
            DuplicateNames.key($0.title) == key && $0.dayOfWeek == task.dayOfWeek && $0.syncMode != mode
        }) else { return nil }
        return (pw, pc, pt, cw, ci, ti)
    }

    /// Instead of bringing a past week's task back beside a task of its name this week
    /// (`namesakeInCurrentWeek`): that task takes the mode picked, as if picked there, and the
    /// past week records the mode, as bringing it back does. The screen goes to it.
    func giveNamesakeMode(categoryID: UUID, taskID: UUID, fromWeekStarting start: DayKey, mode: TaskMode) {
        guard let place = namesakePlace(categoryID: categoryID, taskID: taskID, fromWeekStarting: start, mode: mode) else { return }
        weeks[place.pw].categories[place.pc].tasks[place.pt].mode = mode
        weeks[place.pw].categories[place.pc].tasks[place.pt].modeBeforeThisWeekOnly = nil
        let (cw, ci, ti) = (place.cw, place.ci, place.ti)
        weeks[cw].categories[ci].tasks[ti].mode = mode
        weeks[cw].categories[ci].tasks[ti].modeBeforeThisWeekOnly = nil
        markEdited(cw, ci, ti)
        keepCategory(cw, ci, for: mode)
        let task = weeks[cw].categories[ci].tasks[ti]
        undismissCopies(of: task.id, after: weeks[cw].startDay)
        let name = weeks[cw].categories[ci].name
        noteEdit(named: name)
        let why = mode == .repeating ? "A Repeating task comes back every week." : "A Carry Over task comes along until it's done."
        addedElsewhere = AddedElsewhere(taskID: task.id, categoryName: name, weekStart: weeks[cw].startDay, text: task.title,
                                        message: "“\(task.title)” is \(mode.label) now", isSmartAdd: false, canUndo: false,
                                        detail: why, title: "Made \(mode.label)")
        save()
    }

    /// Keep Both, from a task's Duplicate mark (the user's ask, 2026-11-18): every task in its
    /// card it's a duplicate of (`isDuplicate(of:)`) is kept beside the others (`keepsDuplicate`),
    /// so none is marked.
    /// Like a pin, not an edit; saved later weeks' untouched copies take it as they follow.
    func keepDuplicates(categoryID: UUID, taskID: UUID) {
        guard let task = viewedTask(categoryID, taskID), let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }) else { return }
        Self.keepDuplicates(of: task, in: &weeks[wi].categories[ci])
        save()
    }

    private static func keepDuplicates(of task: ChecklistTask, in category: inout Category) {
        for ti in category.tasks.indices where category.tasks[ti].id == task.id || category.tasks[ti].isDuplicate(of: task) {
            category.tasks[ti].keepsDuplicate = true
        }
    }

    /// Keep Both, from a list item's (or sub-task's) Duplicate mark: every item of its name
    /// in the list is kept beside the others.
    func keepDuplicateItems(categoryID: UUID, taskID: UUID, subtaskID: UUID) {
        guard let item = viewedTask(categoryID, taskID)?.subtasks.first(where: { $0.id == subtaskID }),
              let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        let key = DuplicateNames.key(item.title)
        for si in weeks[wi].categories[ci].tasks[ti].subtasks.indices
        where DuplicateNames.key(weeks[wi].categories[ci].tasks[ti].subtasks[si].title) == key {
            weeks[wi].categories[ci].tasks[ti].subtasks[si].keepsDuplicate = true
        }
        save()
    }

    /// Folds a list's items away, or opens it again. A view choice, not an edit: the task
    /// isn't made the user's own and the card's edit time stays. Untouched copies in later
    /// saved weeks fold with it (`fold(_:from:folded:in:)`), so the list is still folded next
    /// week. While a delete can be undone, the fold is made in the weeks Undo puts back too:
    /// it keeps the Undo, and Undo doesn't open the list again.
    func setListFolded(categoryID: UUID, taskID: UUID, folded: Bool) {
        guard let task = viewedTask(categoryID, taskID), task.taskType == .list, task.isListFolded != folded,
              let wi = editableSelectedWeekIndex() else { return }
        let start = weeks[wi].startDay
        Self.fold(taskID, from: start, folded: folded, in: &weeks)
        if weeksBeforeDelete != nil { Self.fold(taskID, from: start, folded: folded, in: &weeksBeforeDelete!) }
        save(keepsUndo: true)
    }

    /// Folds every open list in a card of the viewed week, as their chevrons would, in one
    /// save: closing a card folds its lists, so it opens to its tasks rather than a long
    /// grocery list (the user, 2026-12-04). Not in a past week, nor in a preview, which a fold
    /// alone doesn't save.
    func foldLists(categoryID: UUID) {
        guard let start = selectedWeek?.startDay, let wi = storedWeekIndex(startingOn: start), !isPastWeek(weeks[wi]),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }) else { return }
        let open = weeks[wi].categories[ci].tasks.filter { $0.taskType == .list && !$0.isListFolded }.map(\.id)
        guard !open.isEmpty else { return }
        for id in open {
            Self.fold(id, from: start, folded: true, in: &weeks)
            if weeksBeforeDelete != nil { Self.fold(id, from: start, folded: true, in: &weeksBeforeDelete!) }
        }
        save(keepsUndo: true)
    }

    /// Sets the fold of the list `taskID` in the week starting `start` and of its untouched
    /// copies in the saved weeks after it (`taskAndUntouchedCopies`).
    private static func fold(_ taskID: UUID, from start: DayKey, folded: Bool, in weeks: inout [Week]) {
        for (wi, ci, ti) in taskAndUntouchedCopies(of: taskID, from: start, in: weeks, following: { $0.taskType == .list }) {
            weeks[wi].categories[ci].tasks[ti].isListFolded = folded
        }
    }

    /// Pins a task to the top of its card, or unpins it, up to `Category.maxPinnedTasks` a card.
    /// Like a fold: not an edit (no edited mark, no card edit time), a delete's Undo stays
    /// with the pin made in its snapshot too, and the task's untouched copies in later saved
    /// weeks take it (except in a card already holding two pins).
    func setTaskPinned(categoryID: UUID, taskID: UUID, pinned: Bool) {
        guard let task = viewedTask(categoryID, taskID), task.isPinned != pinned,
              let wi = editableSelectedWeekIndex(),
              let category = weeks[wi].categories.first(where: { $0.id == categoryID }),
              !pinned || category.pinnedTaskCount < Category.maxPinnedTasks else { return }
        let start = weeks[wi].startDay
        Self.pin(taskID, from: start, pinned: pinned, in: &weeks)
        if weeksBeforeDelete != nil {
            // Undo's copy still holds a deleted pinned task: where its card has two pinned
            // already, Undo would bring back a third, so it ends instead.
            let full = weeksBeforeDelete!.first { $0.startDay == start }?.categories.first { $0.id == categoryID }
                .map { $0.pinnedTaskCount >= Category.maxPinnedTasks } ?? false
            if pinned && full { clearUndo() } else { Self.pin(taskID, from: start, pinned: pinned, in: &weeksBeforeDelete!) }
        }
        save(keepsUndo: true)
    }

    private static func pin(_ taskID: UUID, from start: DayKey, pinned: Bool, in weeks: inout [Week]) {
        for (wi, ci, ti) in taskAndUntouchedCopies(of: taskID, from: start, in: weeks) {
            guard !pinned || weeks[wi].startDay == start
                    || weeks[wi].categories[ci].pinnedTaskCount < Category.maxPinnedTasks else { continue }
            weeks[wi].categories[ci].tasks[ti].isPinned = pinned
        }
    }

    /// The task `taskID` in the week starting `start`, then its untouched copies in the saved
    /// weeks after it, found week by week along their links (a week skipped while unsaved
    /// links straight to the week before it). A copy the user changed is their own and is
    /// left out, and so are its copies; `following` leaves out others.
    private static func taskAndUntouchedCopies(of taskID: UUID, from start: DayKey, in weeks: [Week],
                                               following: (ChecklistTask) -> Bool = { _ in true }) -> [(Int, Int, Int)] {
        var sources: Set<UUID> = [taskID]
        var found: [(Int, Int, Int)] = []
        let order = weeks.indices.filter { weeks[$0].startDay >= start }.sorted { weeks[$0].startDay < weeks[$1].startDay }
        for wi in order {
            for ci in weeks[wi].categories.indices {
                for ti in weeks[wi].categories[ci].tasks.indices {
                    let task = weeks[wi].categories[ci].tasks[ti]
                    let isTheTask = weeks[wi].startDay == start && task.id == taskID
                    let isCopy = weeks[wi].startDay > start && !task.isUserEdited && following(task)
                        && [task.carriedFrom, task.repeatsFrom].contains { $0.map(sources.contains) == true }
                    guard isTheTask || isCopy else { continue }
                    found.append((wi, ci, ti))
                    if isCopy { sources.insert(task.id) }
                }
            }
        }
        return found
    }

    /// Pins a card to the start of the grid, or unpins it, from the viewed week on: the
    /// cards with its name in later weeks too. Any number of cards. Not an edit (no card
    /// edit time, so the card sort doesn't change), and a delete's Undo stays, with the pin
    /// made in its snapshot too.
    func setCategoryPinned(categoryID: UUID, pinned: Bool) {
        guard let wi = editableSelectedWeekIndex(),
              let category = weeks[wi].categories.first(where: { $0.id == categoryID }),
              category.isPinned != pinned else { return }
        let start = weeks[wi].startDay
        Self.pinCategory(categoryID, named: category.name, from: start, pinned: pinned, in: &weeks)
        if weeksBeforeDelete != nil {
            Self.pinCategory(categoryID, named: category.name, from: start, pinned: pinned, in: &weeksBeforeDelete!)
        }
        save(keepsUndo: true)
    }

    private static func pinCategory(_ categoryID: UUID, named name: String, from start: DayKey, pinned: Bool,
                                    in weeks: inout [Week]) {
        for wi in weeks.indices where weeks[wi].startDay >= start {
            let isViewed = weeks[wi].startDay == start
            for ci in weeks[wi].categories.indices {
                let category = weeks[wi].categories[ci]
                guard isViewed ? category.id == categoryID : category.name == name, category.isPinned != pinned else { continue }
                weeks[wi].categories[ci].isPinned = pinned
            }
        }
    }

    func renameTask(categoryID: UUID, taskID: UUID, newTitle: String) {
        guard viewedTask(categoryID, taskID)?.title != newTitle,
              let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        // A copy's rename changes only its name (`hasOwnTitle`); another task's makes it the
        // user's own as any change does.
        let source = viewedTask(categoryID, taskID).flatMap { $0.carriedFrom ?? $0.repeatsFrom }
        let sourceTitle = source.flatMap(anyTaskTitle)
        let rename = { (task: inout ChecklistTask) -> Bool in
            task.title = newTitle
            if task.carriedFrom != nil || task.repeatsFrom != nil {
                task.hasOwnTitle = newTitle != sourceTitle
            } else {
                Self.markEdited(&task)
            }
            return true
        }
        _ = rename(&weeks[wi].categories[ci].tasks[ti])
        noteEdit(categoryID)
        save(keepsUndo: changeInUndo(week: weeks[wi].startDay, taskID: taskID, rename))
    }

    /// The name of the task with this ID in any saved week or preview shown, if there is one.
    private func anyTaskTitle(_ id: UUID) -> String? {
        for week in weeks + Array(lastPreviews.values) {
            for category in week.categories {
                if let task = category.tasks.first(where: { $0.id == id }) { return task.title }
            }
        }
        return nil
    }

    /// While a delete can be undone, a rename is made in the weeks Undo puts back too, when
    /// the task is there, so it keeps the Undo: a rename finished after a delete (its field
    /// was still open) never costs the delete its Undo, and Undo doesn't take the rename
    /// back. `change` returns whether it found what it changes. Returns whether it was made.
    private func changeInUndo(week start: DayKey, taskID: UUID, _ change: (inout ChecklistTask) -> Bool) -> Bool {
        guard var saved = weeksBeforeDelete,
              let wi = saved.firstIndex(where: { $0.startDay == start }),
              let ci = saved[wi].categories.firstIndex(where: { $0.tasks.contains { $0.id == taskID } }),
              let ti = saved[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }),
              change(&saved[wi].categories[ci].tasks[ti]) else { return false }
        weeksBeforeDelete = saved
        return true
    }

    /// The user changed this task in its own week: syncing leaves it alone from now on. In a
    /// This week only card the change is also kept in what the card remembers, so turning
    /// the switch off (which puts back the mode and this mark from before) keeps it theirs.
    private func markEdited(_ wi: Int, _ ci: Int, _ ti: Int) {
        Self.markEdited(&weeks[wi].categories[ci].tasks[ti])
    }

    private static func markEdited(_ task: inout ChecklistTask) {
        task.isUserEdited = true
        task.modeBeforeThisWeekOnly?.wasUserEdited = true
    }

    // MARK: - Goal Task CRUD

    func updateTaskType(categoryID: UUID, taskID: UUID, type: TaskType) {
        guard viewedTask(categoryID, taskID)?.taskType != type,
              let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        weeks[wi].categories[ci].tasks[ti].taskType = type
        markEdited(wi, ci, ti)
        // A task that becomes a list starts open, so its first items can be added.
        weeks[wi].categories[ci].tasks[ti].isListFolded = false
        if type != .goal {
            weeks[wi].categories[ci].tasks[ti].goalTarget = nil
            weeks[wi].categories[ci].tasks[ti].goalProgress = nil
            weeks[wi].categories[ci].tasks[ti].goalUnit = nil
            weeks[wi].categories[ci].tasks[ti].goalUnitKind = nil
            weeks[wi].categories[ci].tasks[ti].goalStep = nil
            weeks[wi].categories[ci].tasks[ti].goalDays = nil
            weeks[wi].categories[ci].tasks[ti].goalPeriod = nil
            weeks[wi].categories[ci].tasks[ti].goalDayProgress = nil
            weeks[wi].categories[ci].tasks[ti].goalOffWeekProgress = nil
            weeks[wi].categories[ci].tasks[ti].goalOpenWeekdays = nil
            weeks[wi].categories[ci].tasks[ti].goalWeekdays = nil
            weeks[wi].categories[ci].tasks[ti].goalLimit = nil
        }
        // Done or not as its new type counts it: a goal when its target is met (a new one
        // has none yet), a list when it has items and all are checked. A checkbox keeps it.
        let task = weeks[wi].categories[ci].tasks[ti]
        switch type {
        case .goal: weeks[wi].categories[ci].tasks[ti].isCompleted = task.goalIsComplete
        case .list: weeks[wi].categories[ci].tasks[ti].isCompleted = !task.subtasks.isEmpty && task.subtasks.allSatisfy(\.isCompleted)
        case .checkbox: break
        }
        noteEdit(categoryID)
        save()
    }

    /// Sets a goal's target and unit. Time targets are in minutes. `unit` names a
    /// custom unit; without a `kind`, a non-empty unit means a custom goal.
    func setGoalTarget(categoryID: UUID, taskID: UUID, target: Double, kind: GoalUnitKind? = nil, unit: String = "") {
        guard target.isFinite, target > 0 else { return }
        let target = GoalUnitKind.cleaned(min(target, GoalUnitKind.maxValue))
        let unit = unit.trimmingCharacters(in: .whitespaces)
        let kind = kind ?? (unit.isEmpty ? .quantity : .custom)
        // Nothing changed (Save Goal tapped as it was): not an edit, so a copy keeps following.
        if let task = viewedTask(categoryID, taskID), task.goalTarget == target, task.goalKind == kind,
           (task.goalUnit ?? "") == (kind == .custom ? unit : "") { return }
        guard let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        weeks[wi].categories[ci].tasks[ti].goalTarget = target
        markEdited(wi, ci, ti)
        weeks[wi].categories[ci].tasks[ti].goalUnitKind = kind
        weeks[wi].categories[ci].tasks[ti].goalUnit = kind == .custom ? unit : nil
        // Auto-update completion
        weeks[wi].categories[ci].tasks[ti].isCompleted = weeks[wi].categories[ci].tasks[ti].goalIsComplete
        noteEdit(categoryID)
        save()
    }

    /// Sets the step for a goal's + and − buttons (nil, or not above zero, means automatic),
    /// whether it's counted for the week or per day (`period`, nil is Week), and a Day goal's
    /// days (`days`, nil is 7; a Week goal has none). Met or not is decided again.
    /// `weekdays`: a Day goal's planned days (nil, any days); `limit`: a goal to stay under.
    func setGoalStep(categoryID: UUID, taskID: UUID, step: Double?, days: Int? = nil, period: GoalPeriod? = nil,
                     weekdays: [Int]? = nil, limit: Bool = false) {
        let step = step.flatMap { $0.isFinite && $0 > 0 ? GoalUnitKind.cleaned(min($0, GoalUnitKind.maxValue)) : nil }
        let period: GoalPeriod? = period == .day ? .day : nil
        let weekdays = period == .day ? weekdays.map { Array(Set($0.filter { (1...7).contains($0) })).sorted() }.flatMap { $0.isEmpty ? nil : $0 } : nil
        let days = period == .day ? (weekdays?.count ?? days).flatMap { (1...7).contains($0) ? $0 : nil } : nil
        let limit: Bool? = limit ? true : nil
        // (No days and 7 are the same.)
        guard viewedTask(categoryID, taskID).map({
                  $0.goalStep != step || ($0.goalDays ?? 7) != (days ?? 7) || ($0.goalPeriod ?? .week) != (period ?? .week)
                      || $0.goalWeekdays != weekdays || $0.goalLimit != limit
              }) == true,
              let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        let wasDay = weeks[wi].categories[ci].tasks[ti].goalPeriod == .day
        weeks[wi].categories[ci].tasks[ti].goalStep = step
        weeks[wi].categories[ci].tasks[ti].goalDays = days
        weeks[wi].categories[ci].tasks[ti].goalPeriod = period
        weeks[wi].categories[ci].tasks[ti].goalWeekdays = weekdays
        weeks[wi].categories[ci].tasks[ti].goalLimit = limit
        // Made a Day goal partway through the current week: the days before don't count.
        if period == .day, !wasDay {
            weeks[wi].categories[ci].tasks[ti].goalOpenWeekdays = openWeekdaysInCurrentWeek(weeks[wi])
        } else if period != .day {
            weeks[wi].categories[ci].tasks[ti].goalOpenWeekdays = nil
        }
        markEdited(wi, ci, ti)
        weeks[wi].categories[ci].tasks[ti].isCompleted = weeks[wi].categories[ci].tasks[ti].goalIsComplete
        noteEdit(categoryID)
        save()
    }

    /// Logs `amount` on the goal (negative takes back): on today when the viewed week is the
    /// current one, else with no day (`ChecklistTask.logGoal`). + and −, and a typed amount.
    /// `onWeekday`: a day gone by in the current week, from its dot ("Type an Amount" for
    /// Wednesday: Ken's 11,300 steps went in on Thursday, the goals study, 2026-11-24).
    func logGoal(categoryID: UUID, taskID: UUID, amount: Double, onWeekday day: Int? = nil) {
        // A Day goal counts by day, and a week that hasn't started has none yet: an amount there
        // went in with no day, so no dot showed it (the user, on the phone, 2026-11-28; its row
        // says the week hasn't started instead).
        if let week = selectedWeek, isFutureWeek(week), viewedTask(categoryID, taskID)?.isDayGoal == true { return }
        guard amount.isFinite, amount != 0, let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        let weekday = isCurrentWeek(weeks[wi])
            ? (day.flatMap { (1...7).contains($0) ? $0 : nil } ?? calendar.component(.weekday, from: today.date(in: calendar))) : nil
        weeks[wi].categories[ci].tasks[ti].logGoal(amount, onWeekday: weekday, firstWeekday: firstWeekday)
        goalProgressChanged(wi, ci, ti)
    }

    /// A Day goal's day marked done or not from its dot: today or a day gone by in the
    /// current week (`ChecklistTask.setGoal(done:onWeekday:)`; "forgot to log Tuesday").
    func setGoalDay(categoryID: UUID, taskID: UUID, weekday: Int, done: Bool) {
        guard let wi = editableSelectedWeekIndex(), isCurrentWeek(weeks[wi]),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        weeks[wi].categories[ci].tasks[ti].setGoal(done: done, onWeekday: weekday)
        goalProgressChanged(wi, ci, ti)
    }

    /// The days left in `week`, today on, as the calendar's weekdays, when it's the current
    /// week and some have gone by (a Day goal set up then counts only these,
    /// `goalOpenWeekdays`); nil otherwise.
    func openWeekdaysInCurrentWeek(_ week: Week) -> [Int]? {
        guard isCurrentWeek(week) else { return nil }
        return ChecklistTask.openWeekdays(from: calendar.component(.weekday, from: today.date(in: calendar)), firstWeekday: firstWeekday)
    }

    private func goalProgressChanged(_ wi: Int, _ ci: Int, _ ti: Int) {
        // As `updateGoalProgress`: a repeating copy's progress is its own.
        if weeks[wi].categories[ci].tasks[ti].syncMode != .repeating { markEdited(wi, ci, ti) }
        weeks[wi].categories[ci].tasks[ti].isCompleted = weeks[wi].categories[ci].tasks[ti].goalIsComplete
        noteEdit(weeks[wi].categories[ci].id)
        save()
    }

    /// Sets the goal's total (a unit switch carrying it over); `days`, the days' amounts with
    /// it (converted the same way), else the days are kept as far as the total holds them.
    func updateGoalProgress(categoryID: UUID, taskID: UUID, progress: Double, days: [Double]? = nil,
                            offWeek: [String: Double]? = nil) {
        guard progress.isFinite, progress >= 0 else { return }
        let progress = GoalUnitKind.cleaned(min(progress, GoalUnitKind.maxValue))
        guard let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        if let days, days.count == 7 {
            weeks[wi].categories[ci].tasks[ti].goalDayProgress = days
        }
        // A unit switch: amounts off the week, converted with it, keep their dates (dropped,
        // a switch of weeks back couldn't put them on their days: the code review).
        if let offWeek {
            weeks[wi].categories[ci].tasks[ti].goalOffWeekProgress = offWeek.isEmpty ? nil : offWeek
        }
        let before = weeks[wi].categories[ci].tasks[ti].goalProgress ?? 0
        weeks[wi].categories[ci].tasks[ti].goalProgress = before
        if progress < before {
            weeks[wi].categories[ci].tasks[ti].logGoal(progress - before, onWeekday: nil)
        }
        weeks[wi].categories[ci].tasks[ti].goalProgress = progress
        // A repeating copy keeps its own progress while following its source. A carried
        // copy's progress comes from its source, so entering some makes the copy the user's.
        if weeks[wi].categories[ci].tasks[ti].syncMode != .repeating {
            markEdited(wi, ci, ti)
        }
        weeks[wi].categories[ci].tasks[ti].isCompleted = weeks[wi].categories[ci].tasks[ti].goalIsComplete
        noteEdit(categoryID)
        save()
    }

    // MARK: - Sub-Task CRUD

    /// Returns whether it was added (not when the task isn't in the viewed week any more).
    @discardableResult
    /// `link`: one pasted with the item's words (`TaskLink.split`); with none, the item is
    /// named for its site until its page's name is found, as a task is.
    func addSubtask(categoryID: UUID, taskID: UUID, title: String, link: URL? = nil) -> Bool {
        guard let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return false }
        let item = SubTask(title: title, link: link)
        defer { if let link { lookUpPageName(taskID: taskID, itemID: item.id, link: link, title: title) } }
        weeks[wi].categories[ci].tasks[ti].subtasks.append(item)
        subtaskChecksBeforeCheck[taskID] = nil  // its items changed since the task was checked
        markEdited(wi, ci, ti)
        // A new unchecked item means the task isn't done yet.
        weeks[wi].categories[ci].tasks[ti].isCompleted = false
        noteEdit(categoryID)
        save()
        return true
    }

    func toggleSubtask(categoryID: UUID, taskID: UUID, subtaskID: UUID) {
        guard let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }),
              let si = weeks[wi].categories[ci].tasks[ti].subtasks.firstIndex(where: { $0.id == subtaskID }) else { return }
        weeks[wi].categories[ci].tasks[ti].subtasks[si].isCompleted.toggle()
        weeks[wi].categories[ci].tasks[ti].checksChangedHere = true
        subtaskChecksBeforeCheck[taskID] = nil  // unchecking the task now clears, not restores
        // Auto-complete/uncomplete parent based on subtask state
        let task = weeks[wi].categories[ci].tasks[ti]
        if !task.subtasks.isEmpty {
            weeks[wi].categories[ci].tasks[ti].isCompleted = task.subtasks.allSatisfy(\.isCompleted)
        }
        noteEdit(categoryID)
        save()
    }

    /// Uncheck All (1.3 step 4; the user's "Button to clear lists", Riley's dealbreaker): the
    /// list and every item unchecked at once, with a delete's Undo ("Unchecked …"). It's how
    /// a repeating list, which comes back with its checks, starts over: its untouched copies
    /// in saved later weeks follow, as they follow a check (`checksChangedHere`). Nothing when
    /// nothing is checked, or in a past week.
    func uncheckAll(categoryID: UUID, taskID: UUID) {
        guard let task = viewedTask(categoryID, taskID), task.hasCheckedItems, let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        rememberForUndo("“\(task.title)”", verb: "Unchecked")
        weeks[wi].categories[ci].tasks[ti].isCompleted = false
        for si in weeks[wi].categories[ci].tasks[ti].subtasks.indices {
            weeks[wi].categories[ci].tasks[ti].subtasks[si].isCompleted = false
        }
        weeks[wi].categories[ci].tasks[ti].checksChangedHere = true
        subtaskChecksBeforeCheck[taskID] = nil
        noteEdit(categoryID)
        saveDelete()
    }

    /// With `undoable` false (taking back an item just added, from its Duplicate note)
    /// there's no Undo message of its own.
    func deleteSubtask(categoryID: UUID, taskID: UUID, subtaskID: UUID, undoable: Bool = true) {
        guard let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        if undoable, let subtask = weeks[wi].categories[ci].tasks[ti].subtasks.first(where: { $0.id == subtaskID }) {
            rememberForUndo("“\(subtask.title)”")
        }
        weeks[wi].categories[ci].tasks[ti].subtasks.removeAll { $0.id == subtaskID }
        subtaskChecksBeforeCheck[taskID] = nil
        markEdited(wi, ci, ti)
        // Deleting the last unchecked item completes the task, as checking it would.
        let task = weeks[wi].categories[ci].tasks[ti]
        if !task.subtasks.isEmpty {
            weeks[wi].categories[ci].tasks[ti].isCompleted = task.subtasks.allSatisfy(\.isCompleted)
        }
        noteEdit(categoryID)
        if undoable { saveDelete() } else { save() }
    }

    /// An item's link, set, changed or removed (nil): an edit, as a task's (`setTaskLink`).
    func setSubtaskLink(categoryID: UUID, taskID: UUID, subtaskID: UUID, link: URL?) {
        guard let old = viewedTask(categoryID, taskID)?.subtasks.first(where: { $0.id == subtaskID }), old.link != link,
              let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }),
              let si = weeks[wi].categories[ci].tasks[ti].subtasks.firstIndex(where: { $0.id == subtaskID }) else { return }
        weeks[wi].categories[ci].tasks[ti].subtasks[si].link = link
        markEdited(wi, ci, ti)
        noteEdit(categoryID)
        save()
        if let link { lookUpPageName(taskID: taskID, itemID: subtaskID, link: link, title: old.title) }
    }

    func renameSubtask(categoryID: UUID, taskID: UUID, subtaskID: UUID, newTitle: String) {
        guard viewedTask(categoryID, taskID)?.subtasks.first(where: { $0.id == subtaskID })?.title != newTitle,
              let wi = editableSelectedWeekIndex(),
              let ci = weeks[wi].categories.firstIndex(where: { $0.id == categoryID }),
              let ti = weeks[wi].categories[ci].tasks.firstIndex(where: { $0.id == taskID }),
              weeks[wi].categories[ci].tasks[ti].subtasks.contains(where: { $0.id == subtaskID }) else { return }
        let rename = { (task: inout ChecklistTask) -> Bool in
            guard let si = task.subtasks.firstIndex(where: { $0.id == subtaskID }) else { return false }
            task.subtasks[si].title = newTitle
            Self.markEdited(&task)
            return true
        }
        _ = rename(&weeks[wi].categories[ci].tasks[ti])
        noteEdit(categoryID)
        save(keepsUndo: changeInUndo(week: weeks[wi].startDay, taskID: taskID, rename))
    }

    // MARK: - Category Order

    private static let editTimesKey = "categoryEditTimes"

    func setCategorySort(_ order: CategorySortOrder) {
        guard order != categorySort else { return }
        categorySort = order
        saveSettings()
    }

    /// Drops edit times of names no week or saved category has any more, so a deleted
    /// category's time can't attach to a new one with its name.
    private func pruneEditTimes() {
        let names = Set(weeks.flatMap { $0.categories.map(\.name) } + savedCategories.map(\.name))
        let kept = categoryEditTimes.filter { names.contains($0.key) }
        guard kept.count != categoryEditTimes.count else { return }
        categoryEditTimes = kept
        defaults.set(categoryEditTimes.mapValues(\.timeIntervalSince1970), forKey: Self.editTimesKey)
    }

    /// Records that a category in the viewed week was just edited.
    private func noteEdit(_ categoryID: UUID) {
        guard let name = selectedWeek?.categories.first(where: { $0.id == categoryID })?.name else { return }
        noteEdit(named: name)
    }

    private func noteEdit(named name: String) {
        categoryEditTimes[name] = now()
        defaults.set(categoryEditTimes.mapValues(\.timeIntervalSince1970), forKey: Self.editTimesKey)
        noteActiveDay()
    }

    // MARK: - Asking for a rating (1.3 step 8)

    /// UserDefaults: how many days something was changed, the last of them, and the version
    /// last asked in. Only counts, on the phone; nothing leaves it.
    private static let ratingActiveDaysKey = "ratingActiveDays"
    private static let ratingLastActiveDayKey = "ratingLastActiveDay"
    private static let ratingAskedVersionKey = "ratingAskedVersion"
    /// When the last Undo was used: no rating ask within a minute of it.
    @ObservationIgnored private var lastUndoAt: Date?

    /// Days on which something was changed (a task added, checked, edited or deleted).
    var ratingActiveDays: Int { defaults.integer(forKey: Self.ratingActiveDaysKey) }

    private func noteActiveDay() {
        let day = today.description
        guard defaults.string(forKey: Self.ratingLastActiveDayKey) != day else { return }
        defaults.set(day, forKey: Self.ratingLastActiveDayKey)
        defaults.set(ratingActiveDays + 1, forKey: Self.ratingActiveDaysKey)
    }

    /// Whether to ask for a rating now (the user, 2026-12-01, from the marketing proposal):
    /// the week after a week of 8 or more tasks at least 75% done, from its second day ("don't
    /// want to catch anyone with a case of the Mondays"), the first open that day or after.
    /// Only after 7 days with changes and 2 past weeks with something done, once a version,
    /// not on a version's first launch, not within a minute of an Undo. (The screen adds its
    /// own: nothing open over it, this week on screen; ContentView's `askForRatingIfDue`.)
    func shouldAskForRating(version: String, isFirstLaunchOfVersion: Bool) -> Bool {
        guard persistenceError == nil, !isFirstLaunchOfVersion,
              defaults.string(forKey: Self.ratingAskedVersionKey) != version,
              ratingActiveDays >= 7,
              lastUndoAt.map({ now().timeIntervalSince($0) >= 60 }) ?? true else { return false }
        let thisWeek = weekStartDay(containing: now())
        guard today > thisWeek else { return false }
        let withDone = weeks.filter { $0.startDay < thisWeek && $0.categories.contains { $0.tasks.contains { Self.countsDone($0) } } }
        guard withDone.count >= 2, let last = weeks.first(where: { $0.startDay == thisWeek.adding(days: -7) }) else { return false }
        let tasks = last.categories.flatMap(\.tasks)
        return tasks.count >= 8 && tasks.filter { Self.countsDone($0) }.count * 4 >= tasks.count * 3
    }

    func noteAskedForRating(version: String) {
        defaults.set(version, forKey: Self.ratingAskedVersionKey)
    }

    /// Done for the rating's count: checked off, or a goal met (a limit kept).
    private static func countsDone(_ task: ChecklistTask) -> Bool {
        task.isCompleted || (task.taskType == .goal && task.goalWasMet)
    }

    /// A renamed category keeps its place in the recently-edited order.
    private func moveEditTime(from oldName: String, to newName: String) {
        guard oldName != newName else { return }
        // The new name takes the old one's time, or none (not a deleted category's old time).
        categoryEditTimes[newName] = categoryEditTimes.removeValue(forKey: oldName)
        defaults.set(categoryEditTimes.mapValues(\.timeIntervalSince1970), forKey: Self.editTimesKey)
    }

    /// `categories` in the chosen order: as arranged (manual), or by when they were last
    /// edited. Ones never edited keep their arranged order, after the edited ones.
    func sortedCategories(_ categories: [Category]) -> [Category] {
        guard categorySort != .manual else { return categories }
        let newestFirst = categorySort == .recentFirst
        return categories.enumerated().sorted { a, b in
            switch (categoryEditTimes[a.element.name], categoryEditTimes[b.element.name]) {
            case let (x?, y?) where x != y: return newestFirst ? x > y : x < y
            // Never edited counts as oldest: last when recent comes first, first when the
            // least recent does (the card just edited mustn't lead "least recent").
            case (_?, nil): return newestFirst
            case (nil, _?): return !newestFirst
            default: return a.offset < b.offset
            }
        }.map(\.element)
    }

    // MARK: - Undo

    /// Called by a delete just before it changes anything.
    private func rememberForUndo(_ description: String, verb: String = "Deleted") {
        weeksBeforeDelete = weeks
        savedCategoriesBeforeDelete = savedCategories
        lastDelete = UndoableDelete(description: description, verb: verb, week: selectedWeek?.startDay)
    }

    /// Saves a delete without ending its undo.
    private func saveDelete() {
        isSavingDelete = true
        save()
        isSavingDelete = false
    }

    /// Puts back everything as it was before the last delete.
    func undoLastDelete() {
        guard let weeksBeforeDelete else { return }
        lastUndoAt = now()
        weeks = weeksBeforeDelete
        if let savedCategoriesBeforeDelete, savedCategoriesBeforeDelete != savedCategories {
            savedCategories = savedCategoriesBeforeDelete
            saveSettings()
        }
        clearUndo()
        save()
        // The copy put back is from before the delete: a task whose last day has passed
        // since (midnight came) goes again.
        removeExpiredTasks()
    }

    /// Ends the chance to undo (the message timed out, or something else changed).
    func clearUndo() {
        guard lastDelete != nil || weeksBeforeDelete != nil else { return }
        lastDelete = nil
        weeksBeforeDelete = nil
        savedCategoriesBeforeDelete = nil
    }

    // MARK: - Helpers

    private func sortWeeks() {
        weeks.sort { $0.startDay > $1.startDay }
    }
}
