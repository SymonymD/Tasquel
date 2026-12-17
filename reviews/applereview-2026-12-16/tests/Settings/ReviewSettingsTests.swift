import XCTest

/// /applereview 2026-12-16, Settings and themes reviewer. Each test starts from a clean launch
/// on throwaway data, with the date pinned to Wednesday 2026-12-16. Screenshots go to SHOT_DIR.
final class ReviewSettingsTests: XCTestCase {
    private let today = "2026-12-16"

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Helpers

    private func shot(_ name: String) {
        let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()
        sleep(1)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    }

    @discardableResult
    private func launchDemo(_ appearance: String, _ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoToday", today, "-demoAppearance", appearance,
                               "-demoFirstCard", "Errands"] + extra
        app.launch()
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 150), "app up")
        return app
    }

    /// The simulator's light or dark is set from the host (`xcrun simctl ui <udid> appearance
    /// dark`) before the run, since XCUIDevice's switch doesn't always take; the run passes
    /// SCHEME=dark so the screenshots are named for it.
    private var scheme: String { ProcessInfo.processInfo.environment["SCHEME"] ?? "light" }

    /// (name, -demoAppearance, dark?, extra arguments). `dark?` filters by the run's scheme;
    /// Light, Dark and Retro don't follow the phone, so they're in the light run only.
    private var looks: [(String, String, Bool, [String])] {
        let all: [(String, String, Bool, [String])] = [
            ("system-light", "system", false, []),
            ("system-dark", "system", true, []),
            ("light", "light", false, []),
            ("dark", "dark", false, []),
            ("retro", "retro", false, []),
            ("seasonal-winter-light", "seasonal", false, ["-demoSeason", "winter"]),
            ("seasonal-winter-dark", "seasonal", true, ["-demoSeason", "winter"]),
            ("seasonal-spring-light", "seasonal", false, ["-demoSeason", "spring"]),
            ("seasonal-summer-dark", "seasonal", true, ["-demoSeason", "summer"]),
            ("seasonal-fall-light", "seasonal", false, ["-demoSeason", "fall"]),
            ("seasonal-spring-dark", "seasonal", true, ["-demoSeason", "spring"]),
            ("seasonal-fall-dark", "seasonal", true, ["-demoSeason", "fall"]),
            ("seasonal-summer-light", "seasonal", false, ["-demoSeason", "summer"]),
        ]
        return all.filter { $0.2 == (scheme == "dark") }
    }

    // MARK: Sweeps (screenshots, looked at by eye)

    /// The options panel in every appearance.
    @MainActor
    func testSweepOptionsPanelEveryAppearance() {
        for (name, mode, dark, extra) in looks {
                        let app = launchDemo(mode, extra + ["-uiState", "optionsOpen:Dentist Thursday 3pm"])
            XCTAssertTrue(app.buttons["Add Task"].waitForExistence(timeout: 20), "\(name): panel up")
            shot("panel-\(name)")
            app.terminate()
        }
    }

    /// The bar while typing words Smart Add reads (lit), and the Smart Add card, in every appearance.
    @MainActor
    func testSweepBarTypingEveryAppearance() {
        for (name, mode, dark, extra) in looks {
                        let app = launchDemo(mode, extra + ["-uiState", "typing:Dentist Thursday 3pm"])
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 20), "\(name): typing")
            sleep(2)
            shot("bar-\(name)")
            app.terminate()
        }
    }

    /// The Reminder page and the Time page in the panel, in the dark and retro looks.
    @MainActor
    func testSweepReminderAndTimePages() {
        for (name, mode, dark, extra) in looks where ["system-dark", "retro", "seasonal-winter-dark", "light"].contains(name) {
                        var app = launchDemo(mode, extra + ["-uiState", "optionsReminder:Dentist Thursday 3pm"])
            sleep(4)
            shot("reminder-\(name)")
            app.terminate()
            app = launchDemo(mode, extra + ["-uiState", "optionsTime:Dentist Thursday 3pm"])
            sleep(4)
            shot("time-\(name)")
            app.terminate()
        }
    }

    /// Settings, top to bottom, in every appearance.
    @MainActor
    func testSweepSettingsEveryAppearance() {
        for (name, mode, dark, extra) in looks {
                        let app = launchDemo(mode, extra)
            app.buttons["Settings"].tap()
            sleep(2)
            shot("settings-\(name)-1")
            for page in 2...5 {
                app.swipeUp(velocity: .slow)
                shot("settings-\(name)-\(page)")
            }
            app.terminate()
        }
    }

    /// What's New 1.3 and Help in every main look.
    @MainActor
    func testSweepWhatsNewAndHelp() {
        for (name, mode, dark, extra) in looks where !name.hasPrefix("seasonal-s") && name != "seasonal-fall-light" {
                        let app = launchDemo(mode, extra + ["-demoWhatsNew"])
            shot("header-\(name)")
            let pill = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "What's New")).firstMatch
            if pill.waitForExistence(timeout: 5) {
                pill.tap()
                sleep(2)
                shot("whatsnew-\(name)-1")
                app.swipeUp(velocity: .slow)
                shot("whatsnew-\(name)-2")
                app.swipeUp(velocity: .slow)
                shot("whatsnew-\(name)-3")
            } else {
                print("REVIEW: \(name): no What's New pill")
            }
            app.terminate()
        }
    }

    /// Each Retro color on the options panel and the bar (the color is set in Settings, and
    /// demo data doesn't keep it between launches, so all in one launch).
    @MainActor
    func testSweepRetroColors() {
        let app = launchDemo("retro", ["-uiState", "rest"])
        for color in ["Green", "Amber", "Blue", "White", "Red", "Purple"] {
            app.buttons["Settings"].tap()
            let swatch = app.buttons[color].firstMatch
            XCTAssertTrue(swatch.waitForExistence(timeout: 10), "\(color) swatch")
            swatch.tap()
            sleep(1)
            shot("retro-\(color)-settings")
            app.buttons["Done"].firstMatch.tap()
            sleep(1)
            let field = app.addTaskField
            XCTAssertTrue(field.waitForExistence(timeout: 10))
            field.tap()
            field.typeText("Dentist Thursday 3pm")
            sleep(2)
            shot("retro-\(color)-bar")
            let options = app.buttons["New task options"].firstMatch
            if options.waitForExistence(timeout: 5) {
                options.tap()
                sleep(2)
                shot("retro-\(color)-panel")
                app.buttons["New task options cancel"].firstMatch.tap()
                sleep(1)
            }
            // Clear the words and put the keyboard away.
            if let value = field.value as? String, !value.isEmpty {
                field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: value.count))
            }
            let done = app.buttons["keyboard.chevron.compact.down"].firstMatch
            if done.exists { done.tap() }
            sleep(1)
        }
    }

    // MARK: Checks

    /// Settings ▸ About shows the project's version, 1.3 (17).
    @MainActor
    func testSettingsShowsProjectVersion() {
        let app = launchDemo("light")
        app.buttons["Settings"].tap()
        let whatsNew = app.buttons["What's New in 1.3"].firstMatch
        for _ in 0..<6 where !whatsNew.exists { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(whatsNew.exists, "What's New in 1.3 row")
        let any = app.descendants(matching: .any)
        let version = any.matching(NSPredicate(format: "label == '1.3' OR value == '1.3' OR label CONTAINS 'Version, 1.3'")).firstMatch
        for _ in 0..<10 where !version.exists { app.swipeUp() }
        XCTAssertTrue(version.exists, "Version 1.3")
        XCTAssertTrue(any.matching(NSPredicate(format: "label == '17' OR value == '17' OR label CONTAINS 'Build, 17'")).firstMatch.exists, "Build 17")
        shot("check-version")
    }

    /// The system switching to dark while the options panel is up: the open panel, bar and card
    /// follow at once with System, and back again.
    @MainActor
    func testSystemDarkSwitchWhilePanelOpen() {
        let app = launchDemo("system", ["-uiState", "optionsOpen:Dentist Thursday 3pm"])
        XCTAssertTrue(app.buttons["Add Task"].waitForExistence(timeout: 20))
        shot("switch-0-light")
        XCUIDevice.shared.appearance = .dark
        sleep(2)
        shot("switch-1-dark")
        XCTAssertLessThan(brightness(atX: 0.5, y: 0.5), 0.4, "the screen went dark")
        XCUIDevice.shared.appearance = .light
        sleep(2)
        shot("switch-2-light")
        XCTAssertGreaterThan(brightness(atX: 0.5, y: 0.5), 0.6, "and light again")
    }

    /// Appearance and Week Starts On survive a relaunch, and the day strip follows Sunday start.
    @MainActor
    func testWeekStartAndAppearanceSurviveRelaunch() {
        let id = "reviewSettingsRelaunch\(Int(Date().timeIntervalSince1970))"
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedDataID", id, "-demoToday", today]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 10) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 30))
        shot("weekstart-0-monday")
        app.buttons["Settings"].tap()
        app.buttons["Dark"].firstMatch.tap()
        let sunday = app.buttons["Sunday"].firstMatch
        XCTAssertTrue(sunday.waitForExistence(timeout: 5))
        sunday.tap()
        sleep(1)
        shot("weekstart-1-settings")
        app.buttons["Done"].firstMatch.tap()
        sleep(1)
        shot("weekstart-2-sunday")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 30))
        sleep(1)
        shot("weekstart-3-relaunch")
        XCTAssertLessThan(brightness(atX: 0.5, y: 0.9), 0.4, "still Dark after relaunch")
        app.buttons["Settings"].tap()
        let sundayAgain = app.buttons["Sunday"].firstMatch
        XCTAssertTrue(sundayAgain.waitForExistence(timeout: 5))
        print("REVIEW: Sunday selected after relaunch: \(sundayAgain.isSelected)")
        XCTAssertTrue(sundayAgain.isSelected, "Sunday kept")
        app.buttons["Monday"].firstMatch.tap()
        app.buttons["System"].firstMatch.tap()
        sleep(1)
        shot("weekstart-4-restored")
    }

    /// Settings ▸ Reminders: Date Reminders on shows Remind and At; off hides them; choices kept.
    @MainActor
    func testRemindersRows() {
        let app = launchDemo("light")
        app.buttons["Settings"].tap()
        let date = app.switches["Date Reminders"].firstMatch
        for _ in 0..<4 where !(date.exists && date.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(date.exists)
        app.swipeUp(velocity: .slow)
        sleep(1)
        shot("reminders-0")
        print("REVIEW: date reminders value \(String(describing: date.value)); time alerts \(String(describing: app.switches["Time Alerts"].firstMatch.value))")
        if (date.value as? String) == "0" { date.switches.firstMatch.tap(); sleep(1) }
        let remind = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Remind")).firstMatch
        XCTAssertTrue(remind.waitForExistence(timeout: 3), "Remind row while on")
        remind.tap()
        sleep(1)
        shot("reminders-1-menu")
        let twoDays = app.buttons["2 Days Before"].firstMatch
        if twoDays.exists { twoDays.tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.05)).tap() }
        sleep(1)
        shot("reminders-2-picked")
        date.switches.firstMatch.tap()
        sleep(1)
        XCTAssertFalse(remind.exists, "Remind gone while off")
        shot("reminders-3-off")
        date.switches.firstMatch.tap()
        sleep(1)
        shot("reminders-4-on")
        // The ? opens Help on Reminders.
        app.buttons["Reminders Help"].firstMatch.tap()
        sleep(2)
        shot("reminders-5-help")
    }

    /// The raccoon and holiday mark in Dark and Retro.
    @MainActor
    func testSweepRaccoon() {
        for (name, mode, dark, extra) in looks where ["dark", "retro", "system-light", "seasonal-winter-dark"].contains(name) {
                        let app = launchDemo(mode, extra + ["-demoRaccoon"])
            sleep(2)
            shot("raccoon-\(name)-a")
            sleep(2)
            shot("raccoon-\(name)-b")
            app.terminate()
        }
    }

    /// Help says a new task given a day gone by "goes into next week". Since today's fix 4 (a)
    /// it stays in this week, dated next week's day. Help should say what the app does.
    @MainActor
    func testHelpMatchesGoneByDayRule() {
        let app = launchDemo("light", ["-uiState", "rest"])
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 20))
        field.tap()
        field.typeText("Call Bob monday\n")
        sleep(2)
        let done = app.buttons["keyboard.chevron.compact.down"].firstMatch
        if done.exists { done.tap() }
        sleep(1)
        shot("goneby-0-added")
        let task = app.buttons["Complete Call Bob"].firstMatch
        let inThisWeek = task.waitForExistence(timeout: 5)
        print("REVIEW: 'Call Bob monday' typed Wed: in this week = \(inThisWeek)")
        XCTAssertTrue(inThisWeek, "the app keeps a gone-by day in this week (rule 4a)")
        // Help's words for it.
        app.buttons["Settings"].tap()
        let how = app.buttons["How to Use Tasquel"].firstMatch
        for _ in 0..<8 where !(how.exists && how.isHittable) { app.swipeUp(velocity: .slow) }
        how.tap()
        sleep(2)
        app.buttons["Help Search"].firstMatch.tap()
        let search = app.textFields.firstMatch
        if search.waitForExistence(timeout: 5) {
            search.tap()
            search.typeText("gone by")
            sleep(2)
            shot("goneby-1-help")
        }
        let stale = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "gone by goes into next week")).count
            + app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "already gone by this week: it goes into next week")).count
        print("REVIEW: Help lines saying a gone-by day goes into next week: \(stale)")
        XCTAssertEqual(stale, 0, "Help no longer says a gone-by day goes into next week")
    }

    /// "Call Bob monday" typed on a Wednesday stays here as Carry Over (rule 4a), but the
    /// "Added …" note (and the Smart Add card) call it one-time.
    @MainActor
    func testAddedNoteMatchesModeForGoneByDay() {
        let app = launchDemo("light", ["-uiState", "rest"])
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 20))
        field.tap()
        field.typeText("Call Bob monday")
        sleep(2)
        let card = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Call Bob")).allElementsBoundByIndex.map(\.label)
        print("REVIEW: Smart Add card while typing: \(card)")
        shot("goneby-card-typing")
        field.typeText("\n")
        sleep(2)
        shot("goneby-note")
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).firstMatch
        let modes = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).allElementsBoundByIndex.map(\.label)
        print("REVIEW: task options labels: \(modes.prefix(3))")
        let note = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Added Call Bob")).firstMatch
        let noteText = note.exists ? note.label : "(no note)"
        print("REVIEW: note: \(noteText)")
        XCTAssertTrue(options.label.contains("Carry Over"), "the task is Carry Over (rule 4a)")
        XCTAssertFalse(noteText.lowercased().contains("one-time"), "the note says what was added, not one-time")
    }

    /// What's New's first item describes the new task field as it is: the type and mode
    /// button is on the keyboard's bar, not beside Add Task.
    @MainActor
    func testWhatsNewDescribesTheBar() {
        let app = launchDemo("light", ["-demoWhatsNew"])
        let pill = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "What's New")).firstMatch
        XCTAssertTrue(pill.waitForExistence(timeout: 10))
        pill.tap()
        sleep(2)
        let stale = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "button beside Add Task")).count
        print("REVIEW: What's New texts saying 'button beside Add Task': \(stale)")
        XCTAssertEqual(stale, 0, "What's New points to the keyboard bar's button")
    }

    /// Help's search finds each 1.3 feature by the words a user would type.
    @MainActor
    func testHelpSearchFinds13Features() {
        let app = launchDemo("dark")
        app.buttons["Settings"].tap()
        let how = app.buttons["How to Use Tasquel"].firstMatch
        for _ in 0..<8 where !(how.exists && how.isHittable) { app.swipeUp(velocity: .slow) }
        how.tap()
        sleep(2)
        shot("help-0-dark")
        XCTAssertTrue(app.buttons["Help Search"].firstMatch.waitForExistence(timeout: 5), "Help has search")
        app.buttons["Help Search"].firstMatch.tap()
        let search = app.textFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5), "its field")
        for words in ["skip", "move", "uncheck", "reminder", "search", "cancel", "app icon", "smart add", "time"] {
            search.tap()
            if let v = search.value as? String, !v.isEmpty, v != "Search" {
                search.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count))
            }
            search.typeText(words)
            sleep(2)
            let hits = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", words)).count
            print("REVIEW: help search '\(words)': \(hits) texts")
            let nothing = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Nothing in Help")).firstMatch.exists
            XCTAssertFalse(nothing, "Help finds \(words)")
            shot("help-search-\(words.replacingOccurrences(of: " ", with: "_"))")
        }
    }

    private func brightness(atX fx: Double, y fy: Double) -> CGFloat {
        let image = XCUIScreen.main.screenshot().image
        guard let cg = image.cgImage, let data = cg.dataProvider?.data, let bytes = CFDataGetBytePtr(data) else { return -1 }
        let x = Int(Double(cg.width) * fx), y = Int(Double(cg.height) * fy)
        let offset = y * cg.bytesPerRow + x * (cg.bitsPerPixel / 8)
        return (CGFloat(bytes[offset]) + CGFloat(bytes[offset + 1]) + CGFloat(bytes[offset + 2])) / (3 * 255)
    }
}
