import XCTest

/// One window only (1.2; the 2026-11-26 review's finding 20: two iPad windows shared the week
/// shown, the keyboard's Done, an open trash and the drop-down). `Tasquel/Info.plist` sets
/// `UIApplicationSupportsMultipleScenes` NO, so the home screen icon's menu offers no New
/// Window. iPad only.
final class OneWindowUITests: XCTestCase {
    override func setUpWithError() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad only: an iPhone has one window")
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor
    func testNoNewWindowInTheIconMenu() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedData"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 8))

        XCUIDevice.shared.press(.home)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let icon = springboard.icons.matching(NSPredicate(format: "label == %@", "Tasquel")).firstMatch
        XCTAssertTrue(icon.waitForExistence(timeout: 5), "Tasquel's icon on the home screen")
        icon.press(forDuration: 1.5)
        // The menu is up once it has its Options (iPadOS 26: Tasquel, New Window and Show All
        // Windows for an app with several, then Options).
        let menu = springboard.buttons["Options"]
        XCTAssertTrue(menu.waitForExistence(timeout: 3),
                      "the icon's menu: \(springboard.buttons.allElementsBoundByIndex.map(\.label))")
        let labels = springboard.buttons.allElementsBoundByIndex.map(\.label)
        XCTAssertFalse(labels.contains("New Window"), "no New Window: \(labels)")
        XCUIDevice.shared.press(.home)
    }
}
