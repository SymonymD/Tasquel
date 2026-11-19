import XCTest

/// The Duplicate mark's choices (the user's ask, 2026-11-18): a tap on "Duplicate" after a
/// name asks Keep Both or Delete This One; a tap on the rest of the name still renames.
final class DuplicateUITests: XCTestCase {
    var app: XCUIApplication!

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

    /// Two "Gym" in Errands: tapping one's mark offers Keep Both, which takes both marks away.
    @MainActor
    func testKeepBothTakesTheMarksAway() throws {
        let gyms = addTwoGyms()
        XCTAssertEqual(gyms.allElementsBoundByIndex.filter { ($0.value as? String)?.contains("duplicate") == true }.count, 2,
                       "both marked")
        tapMark(of: gyms.element(boundBy: 0))
        let keep = app.buttons["Keep Both"]
        XCTAssertTrue(keep.waitForExistence(timeout: 3), "the mark's choices")
        XCTAssertTrue(app.buttons["Delete This One"].exists)
        XCTAssertFalse(app.textViews["Rename task"].exists || app.textFields["Rename task"].exists, "and no rename")
        keep.tap()
        XCTAssertTrue(keep.waitForNonExistence(timeout: 3))
        sleep(1)
        XCTAssertEqual(gyms.count, 2, "both stay")
        XCTAssertTrue(gyms.allElementsBoundByIndex.allSatisfy { ($0.value as? String)?.contains("duplicate") != true }, "neither marked")
    }

    /// Delete This One deletes that one, with the usual Undo.
    @MainActor
    func testDeleteThisOne() throws {
        let gyms = addTwoGyms()
        tapMark(of: gyms.element(boundBy: 1))
        let delete = app.buttons["Delete This One"]
        XCTAssertTrue(delete.waitForExistence(timeout: 3))
        delete.tap()
        XCTAssertTrue(app.buttons["Undo delete"].firstMatch.waitForExistence(timeout: 3), "Undo, as for any delete")
        XCTAssertEqual(gyms.count, 1)
        XCTAssertTrue((gyms.element.value as? String)?.contains("duplicate") != true, "the other isn't marked now")
    }

    /// A tap at the start of the name renames, as before.
    @MainActor
    func testTappingTheNameStillRenames() throws {
        let gyms = addTwoGyms()
        gyms.element(boundBy: 0).coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5)).tap()
        XCTAssertFalse(app.buttons["Keep Both"].waitForExistence(timeout: 1.5), "no choices")
        let rename = app.textViews.matching(NSPredicate(format: "value == %@", "Gym")).firstMatch
        let renameField = app.textFields.matching(NSPredicate(format: "value == %@", "Gym")).firstMatch
        XCTAssertTrue(rename.waitForExistence(timeout: 2) || renameField.exists, "the name's field")
    }

    /// Opens Errands and adds "Gym" twice; the two rows' names.
    @MainActor
    private func addTwoGyms() -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        // One at a time: typed at once, the simulator's keyboard can drop a line under load.
        field.typeText("Gym\n")
        field.typeText("Gym\n")
        app.buttons["Done"].firstMatch.tap()  // the keyboard
        sleep(2)  // the "already in this card" note goes
        let gyms = app.staticTexts.matching(NSPredicate(format: "label == %@", "Gym"))
        XCTAssertEqual(gyms.count, 2)
        return gyms
    }

    /// A tap on the word "Duplicate" after the name. (The name's element is as wide as the row
    /// up to its icons, so a point along it can land past the text: "Gym", two spaces and the
    /// mark's icon come to about 60pt, the word to about 55 more.)
    @MainActor
    private func tapMark(of name: XCUIElement) {
        name.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5)).withOffset(CGVector(dx: 88, dy: 0)).tap()
    }
}
