import XCTest

/// The pre-ship review of 1.2 (2026-11-26): its fixes that only the screen shows. The group
/// pickers' names (13) and a typed amount at the largest text size (3). The day is fixed.
final class AppleReview12FixUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedData", "-smartAddRules", "-demoToday", "2026-11-26"] + extra
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 8))
        return app
    }

    /// Scrolls `element` into the part of the screen between the header and the bottom bar,
    /// by small drags (at the largest text sizes a swipe went right past it).
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        let screen = app.windows.firstMatch.frame
        let top = screen.height * 0.28, bottom = screen.height * 0.72
        for _ in 0..<12 {
            let frame = element.frame
            if frame.midY > top, frame.midY < bottom { return }
            let start = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
            let distance = frame.midY >= bottom ? -150.0 : 150.0
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)))
            Thread.sleep(forTimeInterval: 0.5)
        }
    }

    private func attach(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// The week's drop-down: every group can be picked by its full name (VoiceOver and Voice
    /// Control hear it), however the picker has to show it to fit.
    @MainActor
    func testWeekGroupsKeepTheirFullNames() throws {
        let app = launch()
        app.buttons["Week days"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Week panel"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.6)
        attach("week-groups")
        for name in ["Dates", "Goals", "One-Time", "Carry Over", "Skipped"] {
            XCTAssertTrue(app.buttons[name].firstMatch.exists, "\(name) is there by its full name")
        }
        app.buttons["Carry Over"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Carry Over"].firstMatch.isSelected)
    }

    /// At AccessibilityXXXL, a time goal's typed amount: its fields on a line of their own,
    /// ✕ and ✓ under them, all on the screen, the minutes field wide enough for "30".
    @MainActor
    func testTypedAmountFitsAtLargestText() throws {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 5))
        errands.tap()
        Thread.sleep(forTimeInterval: 1)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Admin no more than 4 hours this week")
        app.buttons["Smart Add"].tap()
        // Smart Add leaves its settings shut (the user, 2026-12-11): its own button opens them.
        app.goalSliders(for: "Admin").tap()
        let save = app.buttons["Save Goal"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1)
        reveal(save, in: app)
        save.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 3), "saved: the editor closed")
        Thread.sleep(forTimeInterval: 0.6)
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        let typeAmount = app.buttons["Type an amount"].firstMatch
        XCTAssertTrue(typeAmount.waitForExistence(timeout: 3))
        reveal(typeAmount, in: app)
        typeAmount.tap()
        let minutes = app.textFields["Amount minutes"]
        XCTAssertTrue(minutes.waitForExistence(timeout: 3))
        minutes.typeText("30")
        Thread.sleep(forTimeInterval: 0.6)
        attach("typed-amount-ax5")
        let screen = app.windows.firstMatch.frame
        let add = app.buttons["Add amount"], cancel = app.buttons["Cancel amount"]
        XCTAssertLessThanOrEqual(add.frame.maxX, screen.maxX, "✓ on the screen: \(add.frame)")
        XCTAssertGreaterThanOrEqual(cancel.frame.minX, screen.minX)
        XCTAssertGreaterThan(add.frame.midY, minutes.frame.maxY, "✓ under the fields (its tap area reaches up a little)")
        XCTAssertEqual(minutes.value as? String, "30")
        XCTAssertGreaterThan(minutes.frame.width, 70, "wide enough for two digits at this size: \(minutes.frame)")
        add.tap()
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertFalse(app.buttons["Add amount"].exists, "added and closed")
    }
    /// At AccessibilityXXXL a goal with a unit, "Read 300 pages this week": its amount under the
    /// bar stays on the card (the unit under the number), and its editor's Save Goal is on the
    /// screen and can be tapped (the amount ran off the card and took the editor with it).
    @MainActor
    func testGoalWithUnitFitsAtLargestText() throws {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 5))
        errands.tap()
        Thread.sleep(forTimeInterval: 1)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Read 300 pages this week")
        app.buttons["Smart Add"].tap()
        // Smart Add leaves its settings shut (the user, 2026-12-11): its own button opens them.
        app.goalSliders(for: "Read").tap()
        let save = app.buttons["Save Goal"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1)
        reveal(save, in: app)
        let screen = app.windows.firstMatch.frame
        attach("goal-unit-editor-ax5")
        XCTAssertLessThanOrEqual(save.frame.maxX, screen.maxX + 0.5, "Save Goal on the screen: \(save.frame)")
        // A tap where it shows saves the goal (XCUITest calls the wrapped button "not hittable").
        save.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 3), "saved: the editor closed")
        Thread.sleep(forTimeInterval: 0.6)
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        let unit = app.staticTexts["pages"].firstMatch
        XCTAssertTrue(unit.waitForExistence(timeout: 3))
        reveal(unit, in: app)
        attach("goal-unit-row-ax5")
        XCTAssertLessThanOrEqual(unit.frame.maxX, screen.maxX + 0.5, "the unit on the card: \(unit.frame)")
        let amount = app.staticTexts["0/300"].firstMatch
        XCTAssertTrue(amount.exists)
        XCTAssertLessThanOrEqual(amount.frame.maxX, screen.maxX + 0.5, "the amount on the card: \(amount.frame)")
        // Squeezed, "+50"'s words shrink inside its capsule (1.3; they ran past it): the steps
        // stay on the screen, − and the typed amount's + included, and nothing overlaps.
        let minus = app.buttons["Remove 50"], plus = app.buttons["Add 50"], typed = app.buttons["Type an amount"]
        XCTAssertTrue(minus.exists && plus.exists && typed.exists)
        XCTAssertGreaterThanOrEqual(minus.frame.minX, screen.minX, "− on the screen: \(minus.frame)")
        XCTAssertLessThanOrEqual(typed.frame.maxX, screen.maxX, "the typed amount's + on the screen: \(typed.frame)")
        XCTAssertLessThanOrEqual(minus.frame.maxX, plus.frame.minX, "− clear of +50")
        XCTAssertLessThanOrEqual(plus.frame.maxX, typed.frame.minX, "+50 clear of the typed amount's +")
    }
}
