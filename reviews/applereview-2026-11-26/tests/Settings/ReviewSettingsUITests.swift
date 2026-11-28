import XCTest

/// The 2026-11-26 App Review audit, Settings and themes: every appearance on 1.2's new parts,
/// Sort Checked Items, Week start, Reminders, Feature Ideas (never sent), Help, the version.
final class ReviewSettingsUITests: XCTestCase {

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        setPhone(dark: false)
    }

    override func tearDown() {
        setPhone(dark: false)
    }

    /// The phone's light or dark, switched from the Mac (a watcher runs `simctl ui appearance`
    /// on request): XCUIDevice's switch doesn't always take on a fresh simulator.
    private func setPhone(dark: Bool) {
        let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()
        let want = dark ? "dark" : "light"
        try? want.write(to: URL(fileURLWithPath: "\(dir)/appearance-request"), atomically: true, encoding: .utf8)
        for _ in 0..<40 {
            if (try? String(contentsOf: URL(fileURLWithPath: "\(dir)/appearance-ack"), encoding: .utf8)) == want { break }
            Thread.sleep(forTimeInterval: 0.5)
        }
        XCUIDevice.shared.appearance = dark ? .dark : .light
        Thread.sleep(forTimeInterval: 1.5)
    }


    // MARK: - Helpers

    private var shotDir: String { ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory() }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.7)
        let data = XCUIScreen.main.screenshot().pngRepresentation
        try? data.write(to: URL(fileURLWithPath: "\(shotDir)/\(name).png"))
    }

    private func launch(_ app: XCUIApplication, id: String, today: String? = nil, extra: [String] = []) {
        app.launchArguments = ["-isolatedDataID", id, "-smartAddRules", "-fakeLinkNames"]
            + (today.map { ["-demoToday", $0] } ?? []) + extra
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 4) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
    }

    private func openCard(_ app: XCUIApplication, _ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
        if card.waitForExistence(timeout: 5) { card.tap() }
        Thread.sleep(forTimeInterval: 1)
    }

    private func closeKeyboard(_ app: XCUIApplication) {
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Types a line and presses Return, at a human pace; waits out Smart Add's 2 s rules.
    private func addLine(_ app: XCUIApplication, _ text: String, wait: TimeInterval = 0.6) {
        let field = app.textFields["Add task"]
        if !field.exists { _ = app.addTaskField }
        if !(field.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { field.tap() }
        field.typeText(text)
        Thread.sleep(forTimeInterval: 0.3)
        field.typeText("\n")
        Thread.sleep(forTimeInterval: wait)
    }

    /// Smart Add on typed words (the rules alone, -smartAddRules): a goal opens its editor.
    private func smartAdd(_ app: XCUIApplication, _ text: String, editorShot: String? = nil) {
        let field = app.textFields["Add task"]
        if !field.exists { _ = app.addTaskField }
        if !(field.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { field.tap() }
        field.typeText(text)
        let sparkles = app.buttons["Smart Add"]
        XCTAssertTrue(sparkles.waitForExistence(timeout: 3))
        sparkles.tap()
        let save = app.buttons["Save Goal"]
        if save.waitForExistence(timeout: 20) {
            if let editorShot { shot(editorShot) }
            if !save.isHittable { app.swipeUp(velocity: .slow) }
            save.tap()
            Thread.sleep(forTimeInterval: 0.8)
        }
    }

    private func openSettings(_ app: XCUIApplication) {
        let settings = app.buttons["Settings"]
        if app.keyboards.firstMatch.exists { closeKeyboard(app) }
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()
        XCTAssertTrue(app.buttons["System"].waitForExistence(timeout: 5), "Settings is open")
    }

    private func closeSettings(_ app: XCUIApplication) {
        app.buttons["Done"].firstMatch.tap()
        _ = app.buttons["Week days"].waitForExistence(timeout: 5)
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Picks an appearance (and Retro color) in Settings.
    private func pick(_ app: XCUIApplication, appearance: String, retroColor: String? = nil) {
        openSettings(app)
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", appearance)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 3), "\(appearance) row")
        row.tap()
        Thread.sleep(forTimeInterval: 0.8)
        // Match App Icon to Theme raises iOS's own alert on a Retro change.
        let ok = app.alerts.buttons["OK"]
        if ok.waitForExistence(timeout: 2) { ok.tap() }
        if let retroColor {
            let swatch = app.buttons[retroColor]
            if swatch.waitForExistence(timeout: 3) { swatch.tap() }
            Thread.sleep(forTimeInterval: 0.5)
        }
        closeSettings(app)
    }

    private func panel(_ app: XCUIApplication) -> XCUIElement { app.descendants(matching: .any)["Week panel"] }

    private func openPanel(_ app: XCUIApplication) -> Bool {
        let strip = app.buttons["Week days"]
        guard strip.waitForExistence(timeout: 5) else { return false }
        if strip.value as? String != "Open" { strip.tap() }
        return panel(app).waitForExistence(timeout: 4)
    }

    private func closePanel(_ app: XCUIApplication) {
        let strip = app.buttons["Week days"]
        if strip.value as? String == "Open" { strip.tap() }
        Thread.sleep(forTimeInterval: 0.6)
    }

    private func pickGroup(_ app: XCUIApplication, _ title: String) {
        let button = app.buttons[title].firstMatch
        if button.waitForExistence(timeout: 2) { button.tap() }
        Thread.sleep(forTimeInterval: 0.5)
    }

    /// Builds a board with 1.2's parts. Nov 18 (the week before): a one-time task left behind,
    /// a carry-over, a done task, a monthly bill gone by unpaid, a task dated Friday that runs
    /// out. Nov 26 (today, Thanksgiving): Last Week opens by itself (-demoRollUp); a Day goal,
    /// a limit gone over, a link, a written date offered.
    private func buildBoard(_ app: XCUIApplication, id: String, extra: [String] = []) {
        launch(app, id: id, today: "2026-11-18")
        openCard(app, "Errands")
        addLine(app, "Fix the gate Friday", wait: 3.5)
        addLine(app, "Call the bank")
        addLine(app, "Buy stamps")
        addLine(app, "Pay electric bill nov 19th", wait: 3.5)
        addLine(app, "Return books by friday", wait: 3.5)
        closeKeyboard(app)
        let stamps = app.buttons["Complete Buy stamps"]
        if stamps.waitForExistence(timeout: 3) { stamps.tap() }
        shot("setup-nov18-errands")
        app.terminate()

        launch(app, id: id, today: "2026-11-26", extra: ["-demoRollUp"] + extra)
    }

    private func addTodaysParts(_ app: XCUIApplication) {
        openCard(app, "Errands")
        smartAdd(app, "Drink 8 glasses of water a day", editorShot: "setup-editor-dayGoal")
        smartAdd(app, "Admin no more than 4 hours a week", editorShot: "setup-editor-limit")
        addLine(app, "https://open.spotify.com/track/4uLU6hMCjMI75M1A2tKUQC", wait: 4)
        addLine(app, "Exam 12/15", wait: 3.5)
        closeKeyboard(app)
        // The Day goal: 3 glasses today. The limit: over (4 h, a quarter a tap: five taps).
        let glass = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Add 1")).firstMatch
        for _ in 0..<3 where glass.exists { glass.tap(); Thread.sleep(forTimeInterval: 0.3) }
        let step = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Add 45")).firstMatch
        for _ in 0..<6 where step.exists { step.tap(); Thread.sleep(forTimeInterval: 0.3) }
    }

    /// The open card, the drop-down's groups and Last Week, in the look on screen.
    private func tour(_ app: XCUIApplication, _ name: String) {
        // The open card, top and further down.
        shot("\(name)-01-card")
        app.swipeUp(velocity: .slow)
        shot("\(name)-02-cardLower")
        app.swipeDown(velocity: .slow)
        Thread.sleep(forTimeInterval: 0.4)
        if openPanel(app) {
            shot("\(name)-03-panelDates")
            pickGroup(app, "Goals"); shot("\(name)-04-panelGoals")
            pickGroup(app, "Carry Over"); shot("\(name)-05-panelCarryOver")
            pickGroup(app, "Later"); shot("\(name)-06-panelLater")
            let lastWeek = app.buttons["Last Week"].firstMatch
            if lastWeek.exists && lastWeek.isHittable {
                lastWeek.tap()
                if app.buttons["Close"].waitForExistence(timeout: 4) {
                    for group in ["Done", "Goals", "Carried Over", "Left Behind"] {
                        pickGroup(app, group)
                        shot("\(name)-07-lastWeek-\(group.replacingOccurrences(of: " ", with: ""))")
                    }
                    app.buttons["Close"].tap()
                    Thread.sleep(forTimeInterval: 0.8)
                }
            } else {
                print("REVIEW: \(name): no Last Week line in the drop-down")
                closePanel(app)
            }
        } else {
            print("REVIEW: \(name): drop-down didn't open")
        }
        closePanel(app)
    }

    // MARK: - Every appearance on 1.2's parts

    /// System (light and dark), Light, Dark, Retro: the open card with a Day goal, a limit
    /// over, a link, an offered date, a late bill; the drop-down's groups; Last Week's groups.
    @MainActor
    func testThemesTourOnNewParts() throws {
        let app = XCUIApplication()
        let id = "review-themes-\(UUID().uuidString)"
        buildBoard(app, id: id)
        // Last Week opens by itself on the first open in a new week.
        let close = app.buttons["Close"]
        XCTAssertTrue(close.waitForExistence(timeout: 6), "Last Week opened by itself")
        shot("setup-lastWeekByItself")
        if close.exists { close.tap() }
        addTodaysParts(app)

        tour(app, "system-light")
        setPhone(dark: true)
        Thread.sleep(forTimeInterval: 1.5)
        tour(app, "system-dark")
        setPhone(dark: false)
        Thread.sleep(forTimeInterval: 1)
        pick(app, appearance: "Light"); tour(app, "light")
        pick(app, appearance: "Dark"); tour(app, "dark")
        pick(app, appearance: "Retro", retroColor: "Green"); tour(app, "retro-green")
        for color in ["Amber", "Blue", "White", "Red", "Purple"] {
            pick(app, appearance: "Retro", retroColor: color)
            shot("retro-\(color.lowercased())-01-card")
            if openPanel(app) { shot("retro-\(color.lowercased())-03-panelDates") }
            closePanel(app)
        }
    }

    /// Seasonal, each season (-demoSeason), light and dark, on the same parts.
    @MainActor
    func testSeasonalTourOnNewParts() throws {
        let app = XCUIApplication()
        let id = "review-seasonal-\(UUID().uuidString)"
        buildBoard(app, id: id)
        if app.buttons["Close"].waitForExistence(timeout: 6) { app.buttons["Close"].tap() }
        addTodaysParts(app)
        pick(app, appearance: "Seasonal")
        // Relaunch per season, light and dark.
        for season in ["spring", "summer", "fall", "winter"] {
            app.terminate()
            launch(app, id: id, today: "2026-11-26", extra: ["-demoSeason", season])
            openCard(app, "Errands")
            setPhone(dark: false)
            Thread.sleep(forTimeInterval: 1)
            tour(app, "seasonal-\(season)-light")
            setPhone(dark: true)
            Thread.sleep(forTimeInterval: 1.5)
            tour(app, "seasonal-\(season)-dark")
        }
    }
}
