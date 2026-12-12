import XCTest

/// The design consistency review's fixes that act, not only look (`DesignTourUITests` shows
/// the rest; the review's page, 2026-12-03, and the user's picks, 2026-12-04). Demo data on
/// Wednesday, Dec 2, 2026: the week of Nov 30, which starts in November.
final class DesignConsistencyUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor
    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoGoalsAndLinks", "-fakeCalendar", "-smartAddRules", "-demoToday", "2026-12-02"] + extra
        app.launch()
        return app
    }

    @MainActor
    private func open(_ category: String, in app: XCUIApplication) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(category),")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        card.tap()
        XCTAssertTrue(app.buttons["Edit \(category)"].waitForExistence(timeout: 3))
    }

    /// A6 (the user, on the phone): the week picker opened on the month the picked week starts
    /// in, so the week of Nov 30 was November's sixth row, under the half-height sheet's bar.
    /// The bar went to the top (2026-12-09), and it opens on the month the week starts in again,
    /// scrolled to show its row there: November's last row, the 30th alone (December has the
    /// rest of the week, highlighted too).
    @MainActor
    func testWeekPickerOpensWithThePickedWeekInView() throws {
        let app = launch()
        let calendar = app.buttons["Calendar and events"]
        XCTAssertTrue(calendar.waitForExistence(timeout: 10))
        calendar.tap()
        app.buttons["Weeks"].firstMatch.tap()
        let picked = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND selected == true", "Week of")).firstMatch
        XCTAssertTrue(picked.waitForExistence(timeout: 3))
        sleep(1)
        let november = app.staticTexts["November 2026"]
        XCTAssertTrue(november.exists, "the month the week of Nov 30 starts in")
        XCTAssertGreaterThan(picked.frame.minY, november.frame.minY, "its row in November")
        XCTAssertTrue(picked.isHittable, "the picked week is in view")
        XCTAssertTrue(app.navigationBars.buttons["Go"].exists, "Go is at the top, no bar under the months")
    }

    /// A4: the link's button follows the name like a word, so a name that fits on one line
    /// stays on one ("Banana / bread recipe" broke after its first word), and a longer one
    /// keeps the button with its last word, on its last line.
    @MainActor
    func testLinkFollowsTheNameOnItsLine() throws {
        let app = launch(["-demoFirstCard", "Study"])
        open("Study", in: app)
        let short = app.staticTexts["Focus playlist"]
        XCTAssertTrue(short.waitForExistence(timeout: 3))
        let shortLink = app.buttons["Open link Focus playlist"]
        XCTAssertTrue(shortLink.exists, "the link's button is there")
        XCTAssertLessThan(short.frame.height, 48, "one line, the button on it (two are 60)")
        XCTAssertEqual(shortLink.frame.midY, short.frame.midY, accuracy: 8, "on its line")
        XCTAssertGreaterThan(shortLink.frame.midX, short.frame.minX + 60, "after the name")

        let long = app.staticTexts["Lecture 4: Cell biology"]
        let longLink = app.buttons["Open link Lecture 4: Cell biology"]
        XCTAssertTrue(long.exists && longLink.exists)
        if long.frame.height > 48 {
            XCTAssertGreaterThan(longLink.frame.midY, long.frame.midY, "with the last word, on the last line")
        }
        shortLink.press(forDuration: 0.8)
        XCTAssertTrue(app.buttons["Copy Link"].waitForExistence(timeout: 3), "it's the link's own button: its menu")
    }

    /// A4: a name over two lines has its checkbox on its first line, not halfway down.
    @MainActor
    func testCheckboxSitsOnAWrappedNamesFirstLine() throws {
        let app = launch(["-demoFirstCard", "Errands"])
        open("Errands", in: app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        let long = "Pick up the dry cleaning and the shoes from the repair place downtown"
        field.typeText(long + "\n")
        app.buttons["Done"].firstMatch.tap()  // the keyboard
        let name = app.staticTexts[long]
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        XCTAssertGreaterThan(name.frame.height, 34, "it wraps")
        let checkbox = app.buttons["Complete \(long)"]
        XCTAssertTrue(checkbox.exists)
        XCTAssertLessThan(checkbox.frame.midY, name.frame.minY + 16, "on the first line")
    }

    /// A10: VoiceOver names the list Uncheck All is for, as Delete and Move do.
    @MainActor
    func testUncheckAllSaysItsList() throws {
        let app = launch(["-demoFirstCard", "Errands"])
        open("Errands", in: app)
        let list = app.staticTexts["Groceries"]
        XCTAssertTrue(list.waitForExistence(timeout: 3))
        list.swipeRight()
        let uncheck = app.buttons["Uncheck All"]
        XCTAssertTrue(uncheck.waitForExistence(timeout: 3))
        XCTAssertEqual(uncheck.label, "Uncheck All in Groceries")
    }

    /// A2: while typing in an open card, the card's close steps aside (the screenshot tour
    /// shows it, as a UI test can't see opacity): the keyboard's round button can sit where it
    /// is, when the field is the card's last row. The button closes the keyboard, not the
    /// card. (Add Task, at the card's bottom before 1.3, always put the button there; at its
    /// top it doesn't, so where the button sits isn't checked here.)
    @MainActor
    func testKeyboardButtonClosesTheKeyboardNotTheCard() throws {
        let app = launch(["-demoFirstCard", "Fitness"])
        open("Fitness", in: app)
        let close = app.buttons["Close Fitness"]
        XCTAssertTrue(close.isHittable)
        app.addTaskField.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3))
        let keyboardButton = app.buttons["Done"].firstMatch
        XCTAssertTrue(keyboardButton.waitForExistence(timeout: 3))
        keyboardButton.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Edit Fitness"].exists, "the card stays open")
        XCTAssertTrue(close.waitForHittable(timeout: 3), "the close is back")
    }
}

private extension XCUIElement {
    func waitForHittable(timeout: TimeInterval) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if exists && isHittable { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return false
    }
}
