import XCTest

/// Settings ▸ Sort Checked Items (the user's ask, 2026-11-18, as Notes does): a checked item
/// moves below the unchecked ones at once, first among the checked (the user, 2026-12-06: it
/// waited a second, and went by the list's order), and back to its place unchecked.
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
        endTyping()
        XCTAssertEqual(order(), ["Eggs", "Milk", "Bread"])

        app.buttons["Complete Eggs"].tap()
        usleep(600_000)  // moved by now: it went with the check (it waited a second, then glided)
        XCTAssertEqual(order(), ["Milk", "Bread", "Eggs"], "checked, it goes after the rest at once")

        app.buttons["Complete Bread"].tap()
        usleep(600_000)
        XCTAssertEqual(order(), ["Milk", "Bread", "Eggs"], "the latest check first among the checked")

        app.buttons["Mark Eggs incomplete"].tap()
        usleep(600_000)
        XCTAssertEqual(order(), ["Eggs", "Milk", "Bread"], "unchecked, back to its place")
    }

    /// The keyboard's Done. With no software keyboard there's none (the iOS 27.2 simulator
    /// switches to its hardware one while a test types), and nothing covers the items: the
    /// first check ends the typing. (A tap on "Week of …" opened the week's drop-down.)
    @MainActor
    private func endTyping() {
        let done = app.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 1) { done.tap() }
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
