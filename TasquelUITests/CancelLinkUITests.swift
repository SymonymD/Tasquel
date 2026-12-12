import XCTest

/// Cancel links (1.3; the user, 2026-12-06): a task about cancelling a known service's
/// subscription or trial comes with its cancel page as its link; another service's offers Add
/// Cancel Link to paste one, or ✕ for none. The links are never opened here (it would leave
/// the app).
final class CancelLinkUITests: XCTestCase {
    private var app: XCUIApplication!

    @MainActor
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-isolatedData", "-smartAddRules"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 5))
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
    }

    @MainActor
    func testKnownServiceComesWithItsPage() throws {
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Cancel Netflix trial\n")
        let open = app.buttons["Open link Cancel Netflix trial"]
        XCTAssertTrue(open.waitForExistence(timeout: 3), "its cancel page, on the link button after the name")
        XCTAssertEqual(open.label, "Open subscription page, Netflix")
        XCTAssertTrue(app.buttons["Task options: Checkbox, Carry Over"].exists, "it stays until it's done")
        XCTAssertFalse(app.buttons["Add cancel link"].exists, "nothing to offer")
    }

    @MainActor
    func testOtherServiceOffersToAddOne() throws {
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Cancel gym membership\n")
        let offer = app.buttons["Add cancel link"]
        XCTAssertTrue(offer.waitForExistence(timeout: 3), "offered under the task")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Add Cancel Link offered"
        shot.lifetime = .keepAlways
        add(shot)
        offer.tap()
        let line = app.textFields["Task link"]
        XCTAssertTrue(line.waitForExistence(timeout: 3), "the rename opens with an empty link line")
        XCTAssertEqual(line.placeholderValue, "Paste the Cancel Page's Link")
        line.typeText("example.com/account/cancel\n")
        XCTAssertTrue(app.buttons["Open link Cancel gym membership"].waitForExistence(timeout: 3), "pasted, it's the task's link")
        XCTAssertTrue(app.staticTexts["Cancel gym membership"].exists, "the name as it was")
        XCTAssertTrue(offer.waitForNonExistence(timeout: 3), "no offer once it has one")

        // ✕: no link, and no more offers.
        app.addTaskField.typeText("Cancel yoga membership\n")
        XCTAssertTrue(app.buttons["Add cancel link"].waitForExistence(timeout: 3))
        app.buttons["No cancel link"].tap()
        XCTAssertTrue(app.buttons["Add cancel link"].waitForNonExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Open link Cancel yoga membership"].exists)
    }
}
