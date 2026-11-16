import XCTest

/// A past week's task given Carry Over comes into this week (1.1.1; the user, 2026-11-16: a
/// list set One-Time by mistake stayed in last week, and past weeks couldn't be changed).
final class PastWeekUITests: XCTestCase {
    @MainActor
    func testPastWeekTaskComesIntoThisWeek() throws {
        let id = "pastweek-\(UUID().uuidString)"
        let app = XCUIApplication()
        // Last week: a One-Time task.
        app.launchArguments = ["-isolatedDataID", id, "-demoToday", "2026-11-10"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Wallpapers\n")
        XCTAssertTrue(app.staticTexts["Wallpapers"].waitForExistence(timeout: 3))
        app.terminate()

        // A week later it stayed behind. In last week its type and mode still open, with the
        // modes only.
        app.launchArguments = ["-isolatedDataID", id, "-demoToday", "2026-11-17"]
        app.launch()
        let previous = app.buttons["Previous week"]
        XCTAssertTrue(previous.waitForExistence(timeout: 10))
        previous.tap()
        openErrands(app)
        let options = app.buttons["Task options: Checkbox, One-Time"]
        XCTAssertTrue(options.waitForExistence(timeout: 3), "a past week's task keeps its type and mode")
        options.tap()
        let heading = app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "After That Week")).firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 3), "the modes, for after that week")
        XCTAssertFalse(app.buttons["List"].exists, "not the type: a past week is history")
        app.buttons["Carry Over"].firstMatch.tap()

        XCTAssertTrue(app.staticTexts["Brought to this week"].waitForExistence(timeout: 5), "the screen goes to this week and says so")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of Nov 16")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts["Wallpapers"].exists, "it's here")
        XCTAssertTrue(app.buttons["Task options: Checkbox, Carry Over"].exists, "carrying over")
    }

    @MainActor
    private func openErrands(_ app: XCUIApplication) {
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 5))
        errands.tap()
        sleep(1)
    }
}
