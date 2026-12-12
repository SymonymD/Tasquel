import XCTest

/// Just this week went on 2026-12-10 (the user: "the user can just remove the card when they're
/// done with it if they want, and it's somewhat confusing"): Create New has no switch and a
/// card's edit mode no chip. Cards set before still end after their week (unit tests,
/// `ThisWeekOnly…`). Also the Done button in an existing task's type and mode picker.
final class ThisWeekOnlyUITests: XCTestCase {
    private var app: XCUIApplication!

    @MainActor
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-isolatedData"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 5))
    }

    /// Edit ▸ Add Category ▸ Create New Category: a name and an icon, no Just this week; the new
    /// card's edit mode has no chip.
    @MainActor
    func testJustThisWeekIsGone() throws {
        app.buttons["Edit"].tap()
        let addCard = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Add Category")).firstMatch
        XCTAssertTrue(addCard.waitForExistence(timeout: 3))
        addCard.tap()
        app.buttons["Create New Category"].tap()
        let field = app.textFields["Category name"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Trip")
        XCTAssertFalse(app.switches.matching(NSPredicate(format: "label BEGINSWITH %@", "Just this week")).firstMatch.exists,
                       "no Just this week switch")
        attachScreenshot("Create New")
        field.typeText("\n")
        app.navigationBars["Add Category"].buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["Add Category"].waitForNonExistence(timeout: 3))

        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Trip,")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 3))
        XCTAssertFalse(card.label.contains("just this week"))
        card.tap()
        app.editCard("Trip")
        XCTAssertTrue(app.buttons["Done editing Trip"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "Just this week chip").firstMatch.exists, "no chip")
    }

    /// An existing task's picker has a Done button that closes it.
    @MainActor
    func testExistingTaskPickerHasDone() throws {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Work,")).firstMatch.tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Report\n")
        app.buttons["keyboard.chevron.compact.down"].tap()
        let options = app.buttons["Task options: Checkbox, Carry Over"]
        XCTAssertTrue(options.waitForExistence(timeout: 3))
        sleep(1)  // the new row slides in; a tap meanwhile can land on the row below
        options.tap()
        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: 3))
        attachScreenshot("Existing task picker")
        done.tap()
        XCTAssertTrue(app.staticTexts["AFTER THIS WEEK"].waitForNonExistence(timeout: 3), "the picker closed")
    }

    // MARK: Helpers

    @MainActor
    private func attachScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
