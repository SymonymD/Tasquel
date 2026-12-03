import XCTest

/// 1.3 step 5: a time picked in the add row's options goes on the new task, and Settings ▸
/// Reminders has Time Alerts and the expiration reminder's day and time. (Throwaway data never
/// schedules notifications, so they're the unit tests', `TimeAlertTests`.)
final class TimeAlertUITests: XCTestCase {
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
    func testAddRowTimeGoesOnTheTask() throws {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Water plants")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        let time = app.buttons["Add a time"]
        XCTAssertTrue(time.waitForExistence(timeout: 3))
        time.tap()
        app.buttons["Set"].tap()  // 9:00 AM, at the time
        let picked = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Time: 9:00")).firstMatch
        XCTAssertTrue(picked.waitForExistence(timeout: 3), "the add row's options show it")
        XCTAssertTrue(picked.label.hasSuffix("At the time"))
        app.buttons["Add Task"].tap()
        XCTAssertTrue(app.staticTexts["Water plants"].firstMatch.waitForExistence(timeout: 3))
        app.buttons["Done"].firstMatch.tap()  // the keyboard

        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).firstMatch.tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Time: 9:00")).firstMatch.waitForExistence(timeout: 3),
                      "the task has it")
    }

    @MainActor
    func testRemindersRows() throws {
        app.buttons["Settings"].tap()
        let alerts = app.switches["Time Alerts"]
        for _ in 0..<4 where !alerts.waitForExistence(timeout: 2) || !alerts.isHittable {
            app.collectionViews.firstMatch.swipeUp(velocity: .slow)
        }
        XCTAssertEqual(alerts.value as? String, "1", "on by default")
        let remind = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Remind,")).firstMatch
        let at = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "At,")).firstMatch
        // A List only builds rows on screen: At is just under the edge.
        for _ in 0..<3 where !at.waitForExistence(timeout: 1) || !at.isHittable {
            app.collectionViews.firstMatch.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(remind.exists)
        XCTAssertTrue(at.exists)
        XCTAssertTrue(at.label.hasPrefix("At, 9:00"), at.label)

        remind.tap()
        app.buttons["On the Day"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "on the day of a task's date")).firstMatch
            .waitForExistence(timeout: 3), "the footer says when")

        let expiry = app.switches["Expiration Reminders"]
        expiry.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertTrue(remind.waitForNonExistence(timeout: 3), "off, Remind and At go")
        XCTAssertFalse(at.exists)
    }
}
