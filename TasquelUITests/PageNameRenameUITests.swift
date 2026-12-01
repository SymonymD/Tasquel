import XCTest

/// A link's page name that comes while the task is being renamed (the 1.2 review's 9, found by
/// its code reviewer, fixed in 1.3). `-fakeLinkNames` makes a page's name up 3 seconds after a
/// link is added (never online).
final class PageNameRenameUITests: XCTestCase {
    private var app: XCUIApplication!

    @MainActor
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-isolatedData", "-smartAddRules", "-fakeLinkNames"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 5))
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
    }


    /// Adds a link alone ("Spotify" until its page's name comes, 3 s later) and opens its
    /// rename at once, before the name comes.
    @MainActor
    private func addLinkAndOpenRename() -> XCUIElement {
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("https://open.spotify.com/track/4PTG3Z\n")
        XCTAssertTrue(app.buttons["Open link Spotify"].waitForExistence(timeout: 3), "named for its site first")
        app.buttons["Done"].firstMatch.tap()  // the keyboard
        app.staticTexts["Spotify"].tap()
        let name = app.textFields["Task name"]
        XCTAssertTrue(name.waitForExistence(timeout: 3), "the rename is open")
        return name
    }

    /// The page's name comes while the rename is open; ending the rename without typing (Done,
    /// a tap elsewhere) keeps it (it wrote "Spotify" back before 1.3).
    @MainActor
    func testPageNameSurvivesAnUntouchedRename() throws {
        _ = addLinkAndOpenRename()
        // The page's name comes (3 s): the row's check button says it (on iPad the open rename
        // shows the link's field, not its button, so that can't tell).
        XCTAssertTrue(app.buttons["Complete Page 4PTG3Z"].waitForExistence(timeout: 10), "the page's name came")
        app.buttons["Done"].firstMatch.tap()  // the keyboard: ends the rename, nothing typed
        sleep(3)
        XCTAssertTrue(app.buttons["Open link Page 4PTG3Z"].exists, "the page's name, which came while the rename was open, stays")
        XCTAssertFalse(app.buttons["Open link Spotify"].exists, "not put back to the site's name")
    }

    /// Checked: a name typed in the rename while the lookup runs is kept (the page's name
    /// doesn't overwrite it).
    @MainActor
    func testNameTypedDuringLookupIsKept() throws {
        let name = addLinkAndOpenRename()
        let old = name.value as? String ?? ""
        name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
        name.typeText("Gym song")
        sleep(4)  // the page's name comes meanwhile
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Open link Gym song"].waitForExistence(timeout: 3))
        sleep(1)
        XCTAssertFalse(app.buttons["Open link Page 4PTG3Z"].exists)
    }
}
