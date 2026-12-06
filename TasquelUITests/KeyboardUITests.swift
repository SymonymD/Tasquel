import XCTest

/// The keyboard's room after rotating, and the bottom bar's margin on a phone with a Home
/// button (2026-11-10 review findings 11 and 16). Escape (finding 21) is in the unit tests
/// (`EscapeKeyTests`): a UI test's Escape types on the on-screen keyboard, which has none,
/// so it never reaches the app.
final class KeyboardUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchDemo() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoFirstCard", "Errands"]
        app.launch()
        return app
    }

    private func openErrands(_ app: XCUIApplication) {
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 5))
        errands.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    /// On iPad, the Add task field being typed in is scrolled back above the keyboard
    /// after rotating; what was typed stays.
    @MainActor
    func testRotatingWhileTypingKeepsFieldAboveKeyboard() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad only")
        XCUIDevice.shared.orientation = .portrait
        let app = launchDemo()
        openErrands(app)
        let field = app.openAddTaskField()
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Rotate me")
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        Thread.sleep(forTimeInterval: 3)
        let keyboard = app.keyboards.firstMatch
        XCTAssertEqual(field.value as? String, "Rotate me", "the words are kept")
        if keyboard.exists {
            XCTAssertLessThanOrEqual(field.frame.maxY, keyboard.frame.minY + 1, "the field is above the keyboard")
        }
    }

    /// A tap anywhere but a text field ends the typing, as dragging the keyboard down does,
    /// keeping what was typed (the user, 2026-12-04: "I can't simply tap outside of the text
    /// field to exit"). A tap in the field keeps typing.
    @MainActor
    func testTapOutsideTheFieldEndsTyping() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoFirstCard", "Fitness"]
        app.launch()
        let fitness = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Fitness,")).firstMatch
        XCTAssertTrue(fitness.waitForExistence(timeout: 5))
        fitness.tap()
        XCTAssertTrue(app.buttons["Edit Fitness"].waitForExistence(timeout: 3))
        let field = app.openAddTaskField()
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Buy")
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.exists, "a tap in the field keeps the keyboard")
        field.typeText(" stamps")
        tapBeside(field, in: app)
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3), "the keyboard goes")
        XCTAssertTrue(app.staticTexts["Buy stamps"].waitForExistence(timeout: 3), "what was typed is added")
    }

    /// A tap on the field's own box, just outside its text (its fill reaches 8pt past it),
    /// keeps typing: it's on the field as a person sees it (the final review, 2026-12-04).
    @MainActor
    func testTapOnTheFieldsEdgeKeepsTyping() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoFirstCard", "Fitness"]
        app.launch()
        let fitness = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Fitness,")).firstMatch
        XCTAssertTrue(fitness.waitForExistence(timeout: 5))
        fitness.tap()
        XCTAssertTrue(app.buttons["Edit Fitness"].waitForExistence(timeout: 3))
        let field = app.openAddTaskField()
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Buy")
        let frame = field.frame
        app.windows.firstMatch.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.minX - 4, dy: frame.midY)).tap()
        sleep(1)
        XCTAssertTrue(field.exists && (field.value(forKey: "hasKeyboardFocus") as? Bool ?? false), "still typing")
        field.typeText(" milk")
        XCTAssertEqual(field.value as? String, "Buy milk")
    }

    /// The same while renaming a task: the new name is kept.
    @MainActor
    func testTapOutsideARenameKeepsIt() throws {
        let app = launchDemo()
        openErrands(app)
        app.staticTexts["Plan Mom's birthday"].tap()
        let field = app.textFields["Task name"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText(" party")
        tapBeside(field, in: app)
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3), "the keyboard goes")
        XCTAssertTrue(app.staticTexts["Plan Mom's birthday party"].waitForExistence(timeout: 3), "the new name is kept")
        XCTAssertFalse(field.exists, "its field is gone")
    }

    /// A tap on another task's name while renaming one saves the first and renames the other:
    /// only the field typed in lets go.
    @MainActor
    func testTapOnAnotherNameRenamesThatOne() throws {
        let app = launchDemo()
        openErrands(app)
        app.staticTexts["Plan Mom's birthday"].tap()
        let field = app.textFields["Task name"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText(" party")
        app.staticTexts["Drop off donations"].tap()
        XCTAssertTrue(app.staticTexts["Plan Mom's birthday party"].waitForExistence(timeout: 3), "the first is saved")
        XCTAssertTrue(field.waitForExistence(timeout: 3), "the other's name is being renamed")
        XCTAssertEqual(field.value as? String, "Drop off donations")
        XCTAssertTrue(app.keyboards.firstMatch.exists, "with the keyboard")
    }

    /// The margin left of the cards, level with the field: nothing there but the screen.
    private func tapBeside(_ field: XCUIElement, in app: XCUIApplication) {
        app.windows.firstMatch.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: 6, dy: field.frame.midY)).tap()
    }

    /// The bottom bar's buttons keep a margin above the screen's edge, also where there's
    /// no home indicator (iPhone SE).
    @MainActor
    func testBottomBarClearsBottomEdge() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedData"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        let settings = app.buttons["Settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        let window = app.windows.firstMatch.frame
        for button in [settings, app.buttons["Go to week"], app.buttons["Edit"]] {
            XCTAssertLessThanOrEqual(button.frame.maxY, window.maxY - 7.5, "\(button.label) keeps a margin above the bottom edge")
        }
    }
}
