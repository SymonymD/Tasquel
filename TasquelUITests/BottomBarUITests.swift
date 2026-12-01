import XCTest

/// The bottom bar and what's placed by its height (the Undo message, the grid's bottom
/// padding) after something under a sheet changed the bar.
final class BottomBarUITests: XCTestCase {
    /// Turning calendar events on and off in Settings, under a sheet, changes the bar's
    /// calendar button. The Undo message afterwards sits just above the bar, as before.
    @MainActor
    func testUndoMessageFollowsBarAfterSettingsChange() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedData", "-fakeCalendar"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 5))

        // Both tasks first: typing shows the keyboard, which hides the bar and measures it
        // afresh, and the deletes below must happen without it.
        addTasks(["Milk", "Eggs"], in: app)
        let before = undoGap(in: app, task: "Milk")

        setCalendarEvents(in: app)  // on
        XCTAssertTrue(app.buttons["Calendar and events"].waitForExistence(timeout: 3))
        setCalendarEvents(in: app)  // off
        XCTAssertTrue(app.buttons["Go to week"].waitForExistence(timeout: 3))

        let after = undoGap(in: app, task: "Eggs")
        print("REVIEW gap before=\(before) after=\(after)")
        XCTAssertEqual(after, before, accuracy: 2, "the Undo message sits just above the bar again")
    }

    // MARK: Helpers

    /// Adds `task` to Errands, deletes it, and returns the space between the "Deleted …"
    /// message and the Settings button below it.
    @MainActor
    private func addTasks(_ tasks: [String], in app: XCUIApplication) {
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 3))
        errands.tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        for task in tasks { field.typeText(task + "\n") }
        app.buttons["Done"].firstMatch.tap()  // the keyboard's Done
        sleep(1)
    }

    @MainActor
    private func undoGap(in app: XCUIApplication, task: String) -> CGFloat {
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        if errands.exists { errands.tap() }
        XCTAssertTrue(app.buttons["Edit Errands"].waitForExistence(timeout: 3))
        app.editCard("Errands")  // waits for the task icons to run out to their places
        app.buttons["Delete \(task)"].tap()
        let message = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Deleted")).firstMatch
        XCTAssertTrue(message.waitForExistence(timeout: 3))
        sleep(1)
        let gap = app.buttons["Settings"].frame.minY - message.frame.maxY
        // Deleting the card's only task ends its editing by itself.
        let doneEditing = app.buttons["Done editing Errands"]
        if doneEditing.exists { doneEditing.tap() }
        XCTAssertTrue(message.waitForNonExistence(timeout: 8))
        return gap
    }

    /// Flips Settings ▸ Calendar ▸ Show Calendar Events and closes Settings.
    @MainActor
    private func setCalendarEvents(in app: XCUIApplication) {
        app.buttons["Settings"].tap()
        let toggle = app.switches["Show Calendar Events"]
        for _ in 0..<5 where !toggle.waitForExistence(timeout: 1) || !toggle.isHittable {
            app.collectionViews.firstMatch.swipeUp(velocity: .slow)
        }
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        sleep(1)
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 3))
        sleep(1)
    }

    /// The week selector's arrows are a full 44pt wide: each side of the bar is only as
    /// wide as Edit (sized for two buttons, they left the arrows ~30pt on an SE, 39pt on
    /// this phone). The selector is centered. While editing, Add Category's + comes out of
    /// Done to its left and the selector moves over to make room (2026-11-18), its arrows
    /// narrowing a little only where the row is short (an SE, or the largest text).
    @MainActor
    func testWeekArrowsAreFullSize() throws {
        try checkWeekArrows(launchArguments: ["-isolatedData"])
    }

    /// At the largest text size too: Edit/Done stops growing at xxxLarge (wider, it squeezed
    /// the arrows between the two sides, which copy its width).
    @MainActor
    func testWeekArrowsAreFullSizeAtLargestText() throws {
        try checkWeekArrows(launchArguments: ["-isolatedData", "-UIPreferredContentSizeCategoryName",
                                              "UICTContentSizeCategoryAccessibilityXXXL"])
    }

    @MainActor
    private func checkWeekArrows(launchArguments: [String]) throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = launchArguments
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        let previous = app.buttons["Previous week"], next = app.buttons["Next week"]
        XCTAssertTrue(previous.waitForExistence(timeout: 5))
        for arrow in [previous, next] {
            XCTAssertGreaterThanOrEqual(arrow.frame.width, 44, arrow.label)
        }
        let middle = app.buttons["Go to week"].frame.midX
        let window = app.windows.firstMatch.frame
        XCTAssertEqual(middle, window.midX, accuracy: 1, "centered")
        XCTAssertGreaterThanOrEqual(app.buttons["Settings"].frame.minX, window.minX, "on the screen")
        XCTAssertLessThanOrEqual(app.buttons["Edit"].frame.maxX, window.maxX, "on the screen")
        XCTAssertLessThanOrEqual(app.descendants(matching: .any)["Week days"].frame.width, window.width - 32, "the day strip fits")
        app.buttons["Edit"].tap()
        let done = app.buttons["Done Editing"], plus = app.buttons["Add Category"]
        XCTAssertTrue(done.waitForExistence(timeout: 2) && plus.waitForExistence(timeout: 2))
        sleep(1)  // the + and the selector settle
        XCTAssertLessThan(app.buttons["Go to week"].frame.midX, middle, "moved over for the +")
        XCTAssertLessThanOrEqual(app.buttons["Settings"].frame.maxX, previous.frame.minX + 1, "clear of Settings")
        XCTAssertLessThanOrEqual(next.frame.maxX, plus.frame.minX + 1, "clear of the +")
        // Left of Done's own capsule (on iOS 27 Done's frame takes in the +'s glass too).
        XCTAssertLessThanOrEqual(plus.frame.maxX, done.frame.maxX - 44, "the + beside Done")
        XCTAssertLessThanOrEqual(done.frame.maxX, window.maxX, "on the screen")
        for arrow in [previous, next] {
            XCTAssertGreaterThanOrEqual(arrow.frame.width, 36, "\(arrow.label) while editing")
        }
        app.buttons["Done Editing"].tap()
        sleep(1)
        XCTAssertEqual(app.buttons["Go to week"].frame.midX, middle, accuracy: 0.5, "back in the middle")
    }
}
