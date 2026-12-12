import XCTest

/// Settings opens Help, What's New and the Welcome Tour as sheets over itself. On the 11-inch
/// iPad held upright each of them crashed 1.2 until Nov 28: a UIKit focus assertion
/// (`parentEnvironment != nil`) set off by the Sort Checked Items switch sitting in Categories
/// beside the sort menu, so it now has its own section below. Each opens, and stays open
/// through turning the iPad. (Only the 11-inch showed it; the tests run on every device.)
final class SettingsSheetsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-isolatedData"]
    }

    override func tearDownWithError() throws {
        XCUIDevice.shared.orientation = .portrait
    }

    private func openSettings() {
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 8))
        app.buttons["Settings"].tap()
    }

    /// Taps a Settings row (scrolling to it) and waits for what its sheet shows.
    private func open(_ row: String, shows content: XCUIElement) {
        app.settingsButton(row).tap()
        XCTAssertTrue(content.waitForExistence(timeout: 5), "\(row) opened (app: \(app.state.rawValue))")
        sleep(1)
        XCTAssertEqual(app.state, .runningForeground, "still running after \(row)")
    }

    @MainActor
    func testHelpOpensFromSettings() {
        openSettings()
        open("How to Use Tasquel", shows: app.staticTexts["Is there a Someday list?"])
    }

    /// Help's search (the user, 2026-12-08): the magnifying glass left of the tabs turns their
    /// row into a field; an everyday word finds an entry in another tab ("remove" finds Delete,
    /// in Tasks), and ✕ brings the tabs back, on Q&A as before.
    @MainActor
    func testHelpSearch() {
        openSettings()
        open("How to Use Tasquel", shows: app.staticTexts["Is there a Someday list?"])
        let glass = app.buttons["Help Search"]
        XCTAssertTrue(glass.exists)
        XCTAssertLessThan(glass.frame.maxX, app.buttons["Q&A"].frame.minX, "left of Q&A")
        glass.tap()
        let field = app.textFields["Search field"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Q&A"].exists, "the tabs give way to the field")
        field.typeText("remove")
        XCTAssertTrue(app.staticTexts["Rename, Reorder and Delete"].waitForExistence(timeout: 3))
        // An entry with no delete, trash or remove in it (Someday's says "delete it": with Help's
        // shorter text, 2026-12-12, it's on screen among the results, rightly).
        XCTAssertFalse(app.staticTexts["Will an unfinished task disappear?"].exists, "only what the word finds")
        app.buttons["Close Search"].tap()
        XCTAssertTrue(app.buttons["Q&A"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Will an unfinished task disappear?"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testWhatsNewOpensFromSettings() {
        openSettings()
        open("What's New in 1.3", shows: app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Reminders at a Time")).firstMatch)
    }

    @MainActor
    func testTourOpensFromSettings() {
        openSettings()
        open("Show Welcome Tour", shows: app.staticTexts["Welcome to Tasquel"])
    }

    /// Retro's Settings is its own layout (a scroll view, the switch under its sort row): Help
    /// opens from it too.
    @MainActor
    func testHelpOpensFromRetroSettings() {
        app.launchArguments = ["-demoData", "-fakeCalendar", "-demoAppearance", "retro"]
        app.launch()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
        app.buttons["Settings"].tap()
        open("How to Use Tasquel", shows: app.staticTexts
            .matching(NSPredicate(format: "label CONTAINS[c] %@", "Someday list")).firstMatch)
    }

    /// Help opened in landscape, then the iPad turned upright with it open.
    @MainActor
    func testHelpStaysOpenTurningUpright() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad: turning with a sheet over Settings")
        XCUIDevice.shared.orientation = .landscapeLeft
        openSettings()
        open("How to Use Tasquel", shows: app.staticTexts["Is there a Someday list?"])
        XCUIDevice.shared.orientation = .portrait
        sleep(2)
        XCTAssertEqual(app.state, .runningForeground, "still running after turning upright")
        XCTAssertTrue(app.staticTexts["Is there a Someday list?"].exists, "Help still open")
    }
}
