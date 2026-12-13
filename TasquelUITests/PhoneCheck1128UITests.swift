import XCTest

/// What the user found on the phone, 2026-11-28, as the screen shows it: ✓ beside a name being
/// renamed; "This week hasn't started yet" under a Day goal's dots in a week to come; a Day
/// goal's − for its own day only. The day is fixed: Thursday, Nov 26, 2026.
final class PhoneCheck1128UITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    /// Thursday, Nov 26, 2026, unless another day is given; with a data ID, the same data as
    /// the last launch with it.
    private func launch(on day: String = "2026-11-26", dataID: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = (dataID.map { ["-isolatedDataID", $0] } ?? ["-isolatedData"]) + ["-smartAddRules", "-demoToday", day]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 8))
        return app
    }

    private func openErrands(_ app: XCUIApplication) {
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 5))
        errands.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    private func closeKeyboard(_ app: XCUIApplication) {
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// "Drink 8 glasses of water a day" by Smart Add, saved as read.
    @MainActor
    private func addWaterGoal(_ app: XCUIApplication) {
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Drink 8 glasses of water a day")
        app.buttons["Smart Add"].tap()
        // Its settings stay shut (the user, 2026-12-11).
        _ = app.goalSliders(for: "Drink")
        closeKeyboard(app)
    }

    private func dot(_ app: XCUIApplication, _ weekday: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(
            format: "label == %@ AND (value CONTAINS 'done' OR value CONTAINS ' of ' OR value CONTAINS 'not yet')", weekday)).firstMatch
    }

    private func attach(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// A task's name being renamed has ✓ beside it, which saves the name and closes the field.
    @MainActor
    func testRenameHasSaveButton() throws {
        let app = launch()
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Buy milk\n")
        closeKeyboard(app)
        let name = app.staticTexts["Buy milk"].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        name.tap()
        let rename = app.descendants(matching: .any)["Task name"].firstMatch
        XCTAssertTrue(rename.waitForExistence(timeout: 3))
        let save = app.buttons["Save Name"]
        XCTAssertTrue(save.waitForExistence(timeout: 2), "✓ beside the name")
        XCTAssertGreaterThan(save.frame.minX, rename.frame.midX, "after the name, on its line")
        rename.typeText(" now")
        attach("rename-save")
        save.tap()
        XCTAssertTrue(app.staticTexts["Buy milk now"].waitForExistence(timeout: 3), "saved")
        XCTAssertFalse(rename.exists, "the field closed")
        XCTAssertFalse(save.exists, "and its ✓ with it")
    }

    /// In next week (the screen had gone there with a new task), + on a Day goal says the week
    /// hasn't started, under its dots, for a few seconds, and logs nothing.
    @MainActor
    func testDayGoalInNextWeekSaysNotStarted() throws {
        let app = launch()
        app.buttons["Next week"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        openErrands(app)
        addWaterGoal(app)
        let add = app.buttons["Add 1"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        add.tap()
        let note = app.staticTexts["This week hasn't started yet"]
        XCTAssertTrue(note.waitForExistence(timeout: 2), "it says why nothing happened")
        attach("week-not-started")
        let monday = dot(app, "Monday"), sunday = dot(app, "Sunday")
        XCTAssertTrue(monday.exists)
        let dotsMid = (monday.frame.midX + sunday.frame.midX) / 2
        XCTAssertEqual(note.frame.midX, dotsMid, accuracy: 3, "centered under the dots: \(note.frame) vs \(dotsMid)")
        XCTAssertFalse((monday.value as? String ?? "").contains("1 of"), "nothing logged: \(monday.value ?? "")")
        XCTAssertTrue(note.waitForNonExistence(timeout: 6), "and goes after a few seconds")
        monday.tap()
        XCTAssertTrue(note.waitForExistence(timeout: 2), "a dot says so too")
    }

    /// − on a day picked from the dots takes back that day's amount and stops at its zero;
    /// today's amount stays (the user: past a picked day's zero it took from the next day).
    /// Set up on Wednesday and used on Thursday: a day before it was set up takes no amount
    /// (`takesAmount`, the user's pick 15a, the logic test of 2026-12-12).
    @MainActor
    func testDayGoalMinusStaysOnItsDay() throws {
        let id = "minus-\(UUID().uuidString)"
        var app = launch(on: "2026-11-25", dataID: id)        // Wednesday: set up
        openErrands(app)
        addWaterGoal(app)
        Thread.sleep(forTimeInterval: 1)
        app.terminate()
        app = launch(dataID: id)                               // Thursday
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        if errands.waitForExistence(timeout: 3) { errands.tap(); Thread.sleep(forTimeInterval: 1) }
        let add = app.buttons["Add 1"].firstMatch, remove = app.buttons["Remove 1"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        add.tap(); add.tap()                                  // today, Thursday: 2
        XCTAssertEqual(dot(app, "Thursday").value as? String, "today, 2 of 8")
        dot(app, "Wednesday").tap()                           // picks Wednesday
        Thread.sleep(forTimeInterval: 0.4)
        XCTAssertFalse(remove.isEnabled, "Wednesday has nothing to take back")
        add.tap()
        XCTAssertTrue(remove.isEnabled)
        remove.tap()
        Thread.sleep(forTimeInterval: 0.4)
        XCTAssertFalse(remove.isEnabled, "at Wednesday's zero, − rests")
        attach("minus-picked-day")
        XCTAssertEqual(dot(app, "Thursday").value as? String, "today, 2 of 8", "today keeps its 2")
    }
}
