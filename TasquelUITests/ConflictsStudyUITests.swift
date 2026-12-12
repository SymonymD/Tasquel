import XCTest

/// The switcher study of 2026-11-25 (collisions between 1.2's features and 1.1's), as the
/// testers met them on screen: dates typed line after line are all dated (offered until
/// 2026-12-10); Coming Up; a Day
/// goal's row at XXXL; a past week's checkbox; a long date mark at the default size.
final class ConflictsStudyUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launch(_ app: XCUIApplication, today: String = "2026-12-02", extra: [String] = []) {
        app.launchArguments = ["-isolatedDataID", "conflicts-\(UUID().uuidString)", "-smartAddRules", "-demoToday", today] + extra
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
    }

    private func openErrands(_ app: XCUIApplication) {
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 5))
        errands.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    private func closeKeyboard(_ app: XCUIApplication) {
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private var setDateButtons: XCUIElementQuery { XCUIApplication().buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Set date to")) }

    /// Three dated lines typed one after another (all four testers lost every date but the
    /// last, 2026-11-25, when the note offered them): each is dated at once (since 2026-12-10,
    /// "just.. set the date for the user"), out of its name; the bill monthly, which asks Hide
    /// Until in a pop-up as it's added (answered Don't Hide, so it stays here); Coming Up then
    /// lists the dates ahead, and a tap goes to one's week.
    @MainActor
    func testDatesTypedInARowAreSet() throws {
        let app = XCUIApplication()
        launch(app)
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        for line in ["Cardiologist Dec 10", "pay electric bill dec 29th", "Dentist Dec 22"] {
            app.openAddTaskField().typeText(line + "\n")
            Thread.sleep(forTimeInterval: 3)  // Smart Add's rules take 2 s
            let ask = app.alerts["Hide “pay electric bill” Until…"]
            if line.contains("bill") {
                XCTAssertTrue(ask.waitForExistence(timeout: 3), "a bill is every month: Hide Until asks")
                ask.buttons["Don't Hide"].tap()
                XCTAssertTrue(ask.waitForNonExistence(timeout: 2))
                Thread.sleep(forTimeInterval: 0.6)
            }
        }
        closeKeyboard(app)
        XCTAssertFalse(setDateButtons.firstMatch.exists, "nothing offered")
        for name in ["Cardiologist", "pay electric bill", "Dentist"] {
            XCTAssertTrue(app.buttons["Change date of \(name)"].exists, "\(name) is dated, the date out of its name")
        }
        let named = NSPredicate(format: "label ==[c] %@", "pay electric bill")
        XCTAssertTrue(app.staticTexts.matching(named).firstMatch.exists)
        shot("dated")

        // Coming Up: the bill and its next ones.
        app.buttons["Week days"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Week panel"].waitForExistence(timeout: 3))
        let comingUp = app.buttons["Later"].firstMatch
        XCTAssertTrue(comingUp.exists)
        comingUp.tap()
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", "coming up, soonest first")).firstMatch.exists)
        let shows = app.buttons.matching(NSPredicate(format: "identifier ==[c] %@", "Show pay electric bill"))
        XCTAssertEqual(shows.count, 1, "a monthly bill once, its next date")
        shot("coming-up")
        // Its next one, January's, is shown ahead in its week.
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 0.6)
        for _ in 0..<7 { app.buttons["Next week"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.5) }
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        let moved = NSPredicate { _, _ in title.label.contains("Jan") }
        wait(for: [XCTNSPredicateExpectation(predicate: moved, object: nil)], timeout: 5)
        Thread.sleep(forTimeInterval: 1)
        shot("january")
        XCTAssertTrue(app.staticTexts.matching(named).firstMatch.exists, "January's bill, ahead of time")
    }

    /// At XXXL a Day goal's row fit its card: the amount, the editor's buttons (Walt).
    @MainActor
    func testDayGoalFitsAtXXXL() throws {
        let app = XCUIApplication()
        launch(app, extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"])
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Pills 2 a day")
        app.buttons["Smart Add"].tap()
        // Its settings, opened by its sliders (Smart Add leaves them shut since 2026-12-11).
        app.goalSliders(for: "Pills").tap()
        Thread.sleep(forTimeInterval: 1.5)
        closeKeyboard(app)
        shot("xxxl-goal")
        let screen = app.windows.firstMatch.frame
        let amount = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", "days")).firstMatch
        XCTAssertTrue(amount.waitForExistence(timeout: 3))
        XCTAssertLessThanOrEqual(amount.frame.maxX, screen.maxX - 8, "the amount on the card")
        for label in ["Delete Task", "Cancel"] {
            let button = app.buttons[label].firstMatch
            if button.exists { XCTAssertLessThanOrEqual(button.frame.maxX, screen.maxX - 8, "\(label) on the card") }
        }
        XCTAssertTrue(app.staticTexts["1 a step"].exists, "two pills a day go one at a time")
    }

    /// A past week's checkbox says why nothing happens (Walt, Dana, Nadia).
    @MainActor
    func testPastWeekCheckboxSaysWhy() throws {
        let app = XCUIApplication()
        launch(app)
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Return library books\n")
        closeKeyboard(app)
        app.terminate()
        // A week later: last week's view-only copy.
        app.launchArguments = app.launchArguments.map { $0 == "2026-12-02" ? "2026-12-09" : $0 }
        app.launch()
        Thread.sleep(forTimeInterval: 1.5)
        if app.buttons["Done"].firstMatch.waitForExistence(timeout: 2) { app.buttons["Done"].firstMatch.tap() }
        app.buttons["Previous week"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        openErrands(app)
        let box = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Return library books")).firstMatch
        XCTAssertTrue(box.waitForExistence(timeout: 3))
        box.tap()
        XCTAssertTrue(app.staticTexts["Past weeks are view only"].waitForExistence(timeout: 3))
        shot("past-week-note")
    }

    /// "Dec 22 · in 3 weeks · every 2 weeks" wraps under the name instead of pushing the
    /// options button off the card, at the default text size (Dana).
    @MainActor
    func testLongDateMarkWraps() throws {
        let app = XCUIApplication()
        launch(app)
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Physical therapy appointment with Dr. Alvarez every other Tuesday starting Dec 22\n")
        Thread.sleep(forTimeInterval: 3)
        closeKeyboard(app)
        if setDateButtons.firstMatch.exists { setDateButtons.firstMatch.tap(); Thread.sleep(forTimeInterval: 1) }
        shot("long-mark")
        let screen = app.windows.firstMatch.frame
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options")).firstMatch
        XCTAssertTrue(options.waitForExistence(timeout: 3))
        XCTAssertLessThanOrEqual(options.frame.maxX, screen.maxX, "the options button on screen")
    }
}
