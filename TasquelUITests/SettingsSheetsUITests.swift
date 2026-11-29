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

    @MainActor
    func testWhatsNewOpensFromSettings() {
        openSettings()
        open("What's New in 1.2", shows: app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Links in Tasks")).firstMatch)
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
