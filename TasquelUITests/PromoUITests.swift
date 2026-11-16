import XCTest

/// Throwaway: plays the Thanksgiving promo (2026-11-16) on demo data while the host records the
/// simulator's screen. Skipped unless the runner has PROMO=1 (xcodebuild TEST_RUNNER_PROMO=1).
/// Prints "PROMO <step> <epoch>" at each step, for the edit.
final class PromoUITests: XCTestCase {
    @MainActor
    func testThanksgivingPromo() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["PROMO"] == "1")
        func mark(_ step: String) { print("PROMO \(step) \(Date().timeIntervalSince1970)") }
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoPromo", "-demoAppearance", "seasonal", "-demoSeason", "fall",
                               "-demoToday", "2026-11-17", "-demoFirstCard", "Errands", "-smartAddRules", "-allowTurkey"]
        app.launch()
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 20))
        errands.tap()
        sleep(1)
        // The next task is a list, picked before the take (on a phone, Smart Add makes it one).
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        app.buttons["List"].firstMatch.tap()
        app.buttons["Done"].firstMatch.tap()
        sleep(2)
        let typing = app.addTaskField
        XCTAssertTrue(typing.waitForExistence(timeout: 3))
        if !app.keyboards.firstMatch.exists { typing.tap() }
        sleep(1)

        mark("type")
        typing.typeText("Thanksgiving groceries")
        mark("smart")
        app.buttons["Smart Add"].tap()
        let setDate = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Set date to")).firstMatch
        XCTAssertTrue(setDate.waitForExistence(timeout: 10))
        mark("offer")
        sleep(1)
        mark("set")
        setDate.tap()
        let item = app.textFields["Add item"]
        XCTAssertTrue(item.waitForExistence(timeout: 3))
        sleep(1)
        if !app.keyboards.firstMatch.exists { item.tap() }
        mark("items")
        // One at a time: typed at once, the simulator's keyboard dropped letters under load.
        for name in ["Turkey", "Cranberries", "Stuffing mix", "Sweet potatoes", "Pie crust"] { item.typeText(name + "\n") }
        mark("items-done")
        usleep(400_000)
        app.buttons["Done"].firstMatch.tap()  // the keyboard
        sleep(1)
        mark("check")
        for name in ["Cranberries", "Stuffing mix", "Pie crust"] {
            app.buttons["Complete \(name)"].tap()
            usleep(350_000)
        }
        mark("checked")
        sleep(1)
        mark("swipe")
        let right = app.coordinate(withNormalizedOffset: CGVector(dx: 0.88, dy: 0.62))
        let left = app.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.62))
        right.press(forDuration: 0.02, thenDragTo: left, withVelocity: XCUIGestureVelocity(1200), thenHoldForDuration: 0)
        // Thanksgiving week: its feathers on the mark, and the turkey out 1.5 s after, for 2.5 s.
        sleep(6)
        mark("end")
    }
}
