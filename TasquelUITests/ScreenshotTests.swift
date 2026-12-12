import XCTest

/// App Store screenshots. Steps through the screens with sample data (`-demoData`) and, at
/// each one, asks the host to take the picture with `xcrun simctl io <device> screenshot`
/// (so the status bar override shows): it writes the screenshot's name to `ready` in
/// `SHOT_DIR` and waits until the host removes it. Run by `scripts/app-store-screenshots.sh`,
/// which passes the folder as `TEST_RUNNER_SHOT_DIR`; skipped otherwise.
final class ScreenshotTests: XCTestCase {
    private var shotDirectory: URL?

    override func setUpWithError() throws {
        let path = ProcessInfo.processInfo.environment["SHOT_DIR"]
        try XCTSkipIf(path == nil, "only for scripts/app-store-screenshots.sh")
        shotDirectory = URL(fileURLWithPath: path!)
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    /// 1.2's ten: the week, the week at a glance, Last Week, goals by the week or the day,
    /// links, Smart Add, an open card, the type and mode picker, calendar events, Retro.
    @MainActor
    func testAppStoreScreenshots() throws {
        if UIDevice.current.userInterfaceIdiom == .pad { useFullScreenApps() }
        // A Day goal (Water, in Fitness) and links (Study, Errands).
        let new = ["-demoGoalsAndLinks"]

        // 1. The week, cards closed.
        var app = launch(extra: new)
        snap("01-week")

        // 2. The week at a glance: the day strip's drop-down, on Dates (days on a few tasks).
        app = launch(extra: new + ["-demoDaysAndPins"])
        let strip = app.buttons["Week days"]
        XCTAssertTrue(strip.waitForExistence(timeout: 3))
        strip.tap()
        XCTAssertTrue(app.descendants(matching: .any)["Week panel"].waitForExistence(timeout: 3))
        snap("02-week-glance")

        // 3. Last Week, as it opens by itself in a new week.
        app = launch(extra: new + ["-demoLastWeek", "-demoRollUp"])
        XCTAssertTrue(app.navigationBars["Last Week"].waitForExistence(timeout: 8))
        snap("03-last-week")

        // 4. Goals by the week or the day: Fitness, Run's bar and Water's dots.
        app = launch(extra: new + ["-demoFirstCard", "Fitness"])
        open("Fitness", in: app)
        snap("04-goals")

        // 5. Links: Study, with a playlist and a lecture.
        app = launch(extra: new + ["-demoFirstCard", "Study"])
        open("Study", in: app)
        snap("05-links")

        // 6. Smart Add: a sentence becomes a repeating goal. (`-smartAddRules`: the same
        // rules Smart Add applies after the model, since a simulator has no model.)
        app = launch(extra: ["-smartAddRules", "-demoFirstCard", "Fitness"])
        open("Fitness", in: app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Swim 3 times a week")
        app.buttons["Smart Add"].tap()
        XCTAssertTrue(app.buttons["Undo Smart Add"].waitForExistence(timeout: 10))
        // With demo data the "Added …" message stays (it's gone after 4 seconds otherwise,
        // which a slow simulator missed).
        let keyboardDone = app.buttons["keyboard.chevron.compact.down"]
        if keyboardDone.exists { keyboardDone.tap() }
        XCTAssertTrue(app.buttons["Undo Smart Add"].exists)
        snap("06-smart-add")

        // 7. A card open: a list, sub-tasks, a goal and a link.
        app = launch(extra: new)
        open("Errands", in: app)
        snap("07-card-open")

        // 8. The type and mode picker, in Dark.
        app = launch(appearance: "dark", extra: new)
        open("Errands", in: app)
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).element(boundBy: 1)
        XCTAssertTrue(options.waitForExistence(timeout: 3))
        options.tap()
        XCTAssertTrue(app.buttons["Carry Over"].waitForExistence(timeout: 3))
        snap("08-type-and-mode")

        // 9. Dark: the week's calendar events (the week selector's calendar sheet) over an
        // open card of goals.
        app = launch(appearance: "dark", extra: new + ["-demoFirstCard", "Fitness"])
        open("Fitness", in: app)
        let showEvents = app.buttons["Calendar and events"]
        XCTAssertTrue(showEvents.waitForExistence(timeout: 5))
        showEvents.tap()
        app.buttons["Events"].tap()  // it opens on Weeks
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Dentist")).firstMatch
            .waitForExistence(timeout: 5))
        snap("09-calendar-events")

        // 10. Retro, with goals showing.
        app = launch(appearance: "retro", extra: new)
        open("Fitness", in: app)
        snap("10-retro")
    }

    /// Seasonal (`seasonal-1` … `4`, not in 1.2's ten), one 1.1 feature a season, each on a Wednesday of that season (holiday marks
    /// follow the demo's today; the season's colors come from `-demoSeason`). Spring and summer
    /// light, fall and winter dark: Seasonal follows the device's setting, which the host switches.
    @MainActor
    func testSeasonalScreenshots() throws {
        if UIDevice.current.userInterfaceIdiom == .pad { useFullScreenApps() }
        let seasonal = ["-demoDaysAndPins", "-demoSeason"]

        // 1. Spring: days for tasks ("Today", "Tue · late", the day strip's dates).
        systemAppearance("light")
        var app = launch(appearance: "seasonal", today: "2026-04-15", extra: seasonal + ["spring"])
        open("Appointments", in: app)
        snap("seasonal-1-spring-days")

        // 2. Summer: a task's date, in its calendar.
        app = launch(appearance: "seasonal", today: "2026-07-15", extra: seasonal + ["summer"])
        open("Errands", in: app)
        optionsButton(for: "Plan Mom's birthday", in: app).tap()
        let date = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Date:")).firstMatch
        XCTAssertTrue(date.waitForExistence(timeout: 3))
        date.tap()
        XCTAssertTrue(app.buttons["Set"].waitForExistence(timeout: 3))
        snap("seasonal-2-summer-dates")

        // 3. Fall, in Thanksgiving week (the feathered mark): pinned cards and their rings.
        systemAppearance("dark")
        app = launch(appearance: "seasonal", today: "2026-11-25", extra: seasonal + ["fall"])
        snap("seasonal-3-fall-pins")

        // 4. Winter, under the holiday lights: Smart Add reads a date and offers to set it.
        app = launch(appearance: "seasonal", today: "2026-12-16", extra: seasonal + ["winter", "-smartAddRules"])
        open("Appointments", in: app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Dentist December 18")
        app.buttons["Smart Add"].tap()
        XCTAssertTrue(app.buttons["Undo Smart Add"].waitForExistence(timeout: 10))
        let keyboardDone = app.buttons["keyboard.chevron.compact.down"]
        if keyboardDone.exists { keyboardDone.tap() }
        XCTAssertTrue(app.buttons["Change date of Dentist"].waitForExistence(timeout: 3))
        snap("seasonal-4-winter-smart-add")

        systemAppearance("light")
    }

    /// The website's flow (the carousel at symonymdesign.com/tasquel; the user, 2026-12-05):
    /// nine screens that follow on, three a look. Dark: a goal set with Smart Add. Retro: a
    /// list made the same way. Seasonal (winter, light): the week with both, and the week
    /// after, where the goal starts again and the list carries what's left. One set of data
    /// throughout (`-isolatedDataID` with `-demoData`: filled on the first launch, kept after).
    /// Wednesday, Dec 16: the string lights' first week. Run by
    /// `scripts/app-store-screenshots.sh iphone website`.
    @MainActor
    func testWebsiteFlowScreenshots() throws {
        let day = "2026-12-16"
        let data = ["-isolatedDataID", "website-flow-\(UUID().uuidString)", "-demoGoalsAndLinks", "-smartAddRules"]

        // Dark: setting a goal.
        // 1. "Swim 3 times a week" typed into Fitness's Add Task.
        var app = launch(appearance: "dark", today: day, extra: data)
        open("Fitness", in: app)
        var field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Swim 3 times a week")
        snap("01-goal-typed")

        // 2. Smart Add made it a repeating goal of 3, its settings opened to check (they stay
        // shut after Smart Add since 2026-12-11).
        app.buttons["Smart Add"].tap()
        app.goalSliders(for: "Swim").tap()
        let save = app.buttons["Save Goal"]
        XCTAssertTrue(save.waitForExistence(timeout: 10), "its settings open")
        snap("02-goal-made")

        // 3. Saved, and a first swim logged. (Opened again: the note, kept for screenshots
        // with demo data, is gone.)
        save.tap()
        app = launch(appearance: "dark", today: day, extra: data)
        open("Fitness", in: app)
        step(for: "Swim", in: app).tap()
        snap("03-goal-logged")

        // Retro: making a list.
        // 4. "Mom's party: balloons, candles, cake, plates" typed into Errands' Add Task.
        app = launch(appearance: "retro", today: day, extra: data)
        open("Errands", in: app)
        field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Mom's party: balloons, candles, cake, plates")
        snap("04-list-typed")

        // 5. The list made, with its items and the note under it.
        app.buttons["Smart Add"].tap()
        XCTAssertTrue(app.buttons["Undo Smart Add"].waitForExistence(timeout: 10))
        let keyboardDown = app.buttons["keyboard.chevron.compact.down"]
        if keyboardDown.exists { keyboardDown.tap() }
        XCTAssertTrue(app.staticTexts["balloons"].waitForExistence(timeout: 3))
        snap("05-list-made")

        // 6. Two items checked, sorted to the end.
        app = launch(appearance: "retro", today: day, extra: data)
        open("Errands", in: app)
        app.buttons["Complete balloons"].tap()
        app.buttons["Complete candles"].tap()
        Thread.sleep(forTimeInterval: 2)  // they glide down a second after the last check
        snap("06-list-checked")

        // Seasonal, winter, light: the week, and the next.
        // 7. The week, cards closed.
        systemAppearance("light")
        // Winter's look: the season changes at the solstice, so Dec 16 is still fall's.
        app = launch(appearance: "seasonal", today: day, extra: data + ["-demoSeason", "winter"])
        snap("07-week")

        // 8. The week's drop-down, on Goals.
        let strip = app.buttons["Week days"]
        strip.tap()
        XCTAssertTrue(app.descendants(matching: .any)["Week panel"].waitForExistence(timeout: 3))
        app.buttons["Goals"].firstMatch.tap()
        snap("08-week-goals")

        // 9. Next week: the goal starts again, the list has carried what's left. Two takes,
        // Fitness open and Errands open; one goes on the site.
        // Put away first: a tap while it's going up only finishes putting it away.
        strip.tap()
        XCTAssertTrue(app.descendants(matching: .any)["Week panel"].waitForNonExistence(timeout: 3))
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        let thisWeek = title.label
        let next = app.buttons["Next week"]
        next.waitUntilStill()
        next.tap()
        let deadline = Date().addingTimeInterval(5)
        while title.label == thisWeek && Date() < deadline { usleep(200_000) }
        XCTAssertNotEqual(title.label, thisWeek, "on next week")
        open("Fitness", in: app)
        snap("09a-next-week-fitness")
        app.closeAllCards()
        sleep(1)
        open("Errands", in: app)
        snap("09b-next-week-errands")
    }

    // MARK: Helpers

    /// A goal's + step ("Add 1", …) on the row named `title`: the nearest below its name.
    @MainActor
    private func step(for title: String, in app: XCUIApplication) -> XCUIElement {
        let name = app.staticTexts[title].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        let steps = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Add ")).allElementsBoundByIndex
            .filter { $0.frame.minY > name.frame.minY && !$0.label.hasPrefix("Add task") && !$0.label.hasPrefix("Add item") }
        return steps.min { $0.frame.minY < $1.frame.minY } ?? app.buttons["Add 1"]
    }

    /// The type/mode button on the row showing `title` (each row's reads "Task options: …").
    @MainActor
    private func optionsButton(for title: String, in app: XCUIApplication) -> XCUIElement {
        let name = app.staticTexts[title].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        let buttons = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).allElementsBoundByIndex
        let row = name.frame.midY
        return buttons.min { abs($0.frame.midY - row) < abs($1.frame.midY - row) } ?? buttons[0]
    }

    /// Has the host switch the simulator to light or dark (`xcrun simctl ui … appearance`).
    private func systemAppearance(_ style: String) {
        let request = shotDirectory!.appending(path: "appearance")
        try? style.write(to: request, atomically: true, encoding: .utf8)
        let deadline = Date().addingTimeInterval(30)
        while FileManager.default.fileExists(atPath: request.path), Date() < deadline {
            Thread.sleep(forTimeInterval: 0.2)
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: request.path), "the host didn't switch to \(style)")
        Thread.sleep(forTimeInterval: 1)
    }

    /// iPadOS 26 windowed apps show a resize handle in the corner; full-screen apps don't.
    /// Settings ▸ Multitasking & Gestures ▸ Full Screen Apps.
    @MainActor
    private func useFullScreenApps() {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        let multitasking = settings.staticTexts["Multitasking & Gestures"]
        for _ in 0..<6 where !multitasking.waitForExistence(timeout: 1) || !multitasking.isHittable {
            settings.tables.firstMatch.exists ? settings.tables.firstMatch.swipeUp() : settings.collectionViews.firstMatch.swipeUp()
        }
        guard multitasking.exists else {
            print(settings.debugDescription)
            return XCTFail("Multitasking & Gestures not found")
        }
        multitasking.tap()
        let fullScreen = settings.staticTexts["Full Screen Apps"]
        guard fullScreen.waitForExistence(timeout: 3) else {
            print(settings.debugDescription)
            return XCTFail("Full Screen Apps not found")
        }
        fullScreen.tap()
        Thread.sleep(forTimeInterval: 1)
        settings.terminate()
    }

    @MainActor
    private func launch(appearance: String = "light", today day: String? = nil, extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        // DEMO_TODAY (from the script): the day the demo week treats as today, unless given.
        let today = (day ?? ProcessInfo.processInfo.environment["DEMO_TODAY"]).map { ["-demoToday", $0] } ?? []
        app.launchArguments = ["-demoData", "-fakeCalendar", "-demoAppearance", appearance] + today + extra
        app.launch()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
            .waitForExistence(timeout: 10))
        return app
    }

    @MainActor
    private func open(_ category: String, in app: XCUIApplication) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(category),")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
        XCTAssertTrue(app.buttons["Edit \(category)"].waitForExistence(timeout: 3))
    }

    /// Lets animations settle, then has the host take the screenshot.
    private func snap(_ name: String) {
        Thread.sleep(forTimeInterval: 1.5)
        let ready = shotDirectory!.appending(path: "ready")
        try? name.write(to: ready, atomically: true, encoding: .utf8)
        let deadline = Date().addingTimeInterval(30)
        while FileManager.default.fileExists(atPath: ready.path), Date() < deadline {
            Thread.sleep(forTimeInterval: 0.2)
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: ready.path), "the host didn't take \(name)")
    }
}
