import XCTest

/// Settings ▸ Sort Checked Items (the user's ask, 2026-11-18, as Notes does): a checked item
/// moves below the unchecked ones a moment after it's checked, and back to its place unchecked.
final class CheckedItemsUITests: XCTestCase {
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

    @MainActor
    func testCheckedItemMovesDownAndBack() throws {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Groceries")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        app.buttons["List"].firstMatch.tap()
        app.buttons["Add Task"].tap()
        let item = app.textFields["Add item"]
        XCTAssertTrue(item.waitForExistence(timeout: 3))
        // One at a time: typed at once, the simulator's keyboard can drop a line under load.
        item.typeText("Eggs\n")
        item.typeText("Milk\n")
        item.typeText("Bread\n")
        app.buttons["Done"].firstMatch.tap()  // the keyboard
        XCTAssertEqual(order(), ["Eggs", "Milk", "Bread"])

        app.buttons["Complete Eggs"].tap()
        sleep(2)  // it moves a moment after the check
        XCTAssertEqual(order(), ["Milk", "Bread", "Eggs"], "checked, it goes last")

        app.buttons["Complete Bread"].tap()
        sleep(2)
        XCTAssertEqual(order(), ["Milk", "Eggs", "Bread"], "checked ones keep their saved order")

        app.buttons["Mark Eggs incomplete"].tap()
        sleep(2)
        XCTAssertEqual(order(), ["Eggs", "Milk", "Bread"], "unchecked, back to its place")
    }

    /// The three items' names, top to bottom.
    @MainActor
    private func order() -> [String] {
        ["Eggs", "Milk", "Bread"]
            .map { name in (name, app.staticTexts[name].firstMatch.frame.minY) }
            .sorted { $0.1 < $1.1 }
            .map(\.0)
    }
}
