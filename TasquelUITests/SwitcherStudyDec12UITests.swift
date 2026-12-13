import XCTest

/// The switcher study of 2026-12-12 (`reviews/switcher-study-2026-12-12/`), what only the
/// screen shows: Skip on any task whose date repeats (the user's pick (a)), with its countdown
/// naming the date, the faint line it leaves with Bring Back (A5), and Skip in a date shown
/// ahead's "Not here yet" pop-up. Today is Wednesday, Dec 16, 2026.
final class SwitcherStudyDec12UITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-isolatedData", "-smartAddRules", "-demoToday", "2026-12-16"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 8))
    }

    private func attach(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// "Recycling every other Friday" in Errands, by Return (Smart Add's rules): Fri Dec 18,
    /// Every 2 Weeks, carrying over until then.
    private func addRecycling() -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Recycling every other Friday\n")
        let recycling = app.staticTexts["Recycling"]
        XCTAssertTrue(recycling.waitForExistence(timeout: 8), "Smart Add's rules took the day out of the name")
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        sleep(1)
        return recycling
    }

    private func changeWeek(_ button: String) {
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        let before = title.label
        app.buttons[button].tap()
        let deadline = Date().addingTimeInterval(5)
        while title.label == before && Date() < deadline { usleep(200_000) }
        sleep(1)
    }

    @MainActor
    func testSkipADateAndBringItBack() throws {
        let recycling = addRecycling()
        recycling.swipeLeft()
        let skip = app.buttons["Skip Date"]
        XCTAssertTrue(skip.waitForExistence(timeout: 3), "a date that repeats has Skip on its swipe")
        XCTAssertFalse(app.buttons["Skip This Week"].exists)
        XCTAssertEqual(skip.label, "Skip Recycling on Fri, Dec 18")
        sleep(1)
        attach("swipe-skip-date")
        skip.tap()

        let skipping = app.staticTexts["Skipping Recycling"]
        XCTAssertTrue(skipping.waitForExistence(timeout: 3), "counting down under it")
        XCTAssertTrue(skipping.label.contains("Fri, Dec 18"), "the countdown names the date: \(skipping.label)")
        attach("countdown-date")
        app.buttons["Confirm skipping Recycling"].tap()

        // Its next is Jan 1, back a week before: next week's. Nothing stays in the card; the
        // week's drop-down lists it under Skipped.
        XCTAssertTrue(recycling.waitForNonExistence(timeout: 5), "moved on to its next date")
        let line = app.descendants(matching: .any)["Skipped Recycling"]
        XCTAssertFalse(line.exists, "no line in the card")
        openSkipped()
        XCTAssertTrue(line.waitForExistence(timeout: 3), "listed under Skipped")
        XCTAssertTrue(line.label.contains("skipped Fri, Dec 18"), line.label)
        let bringBack = app.buttons["Bring back Recycling"]
        XCTAssertTrue(bringBack.exists)
        attach("skipped-group")

        bringBack.tap()
        XCTAssertTrue(line.waitForNonExistence(timeout: 3), "off the list")
        app.buttons["Week days"].tap()
        XCTAssertTrue(recycling.waitForExistence(timeout: 5), "Bring Back gives it its date back here")
        let checkbox = app.buttons.matching(NSPredicate(format: "label == %@", "Complete Recycling")).firstMatch
        XCTAssertTrue((checkbox.value as? String)?.contains("December 18") == true, "dated Dec 18 again: \(checkbox.value ?? "")")
    }

    @MainActor
    func testSkipADateShownAhead() throws {
        _ = addRecycling()
        // Next week shows Jan 1's, ahead, faded (it comes back a week before, Dec 25). Its
        // checkbox is named for the task alone, as a past week's is.
        changeWeek("Next week")
        let ahead = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Recycling", "Not here yet")).firstMatch
        XCTAssertTrue(ahead.waitForExistence(timeout: 5), "its next one, shown ahead")
        ahead.tap()
        let skip = app.buttons["Moved Skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 3), "the pop-up offers Skip")
        XCTAssertEqual(skip.label, "Skip Fri, Jan 1")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "the next is Fri, Jan 15")).firstMatch.exists,
                      "it says which comes instead")
        attach("not-here-yet-skip")
        skip.tap()

        XCTAssertTrue(ahead.waitForNonExistence(timeout: 3), "Jan 1's isn't shown ahead any more")
        let line = app.descendants(matching: .any)["Skipped Recycling"]
        openSkipped()
        XCTAssertTrue(line.waitForExistence(timeout: 3), "next week's Skipped lists it")
        XCTAssertTrue(line.label.contains("skipped Fri, Jan 1"), line.label)
        attach("skipped-ahead")

        app.buttons["Bring back Recycling"].tap()
        XCTAssertTrue(line.waitForNonExistence(timeout: 3))
        app.buttons["Week days"].tap()
        XCTAssertTrue(ahead.waitForExistence(timeout: 5), "brought back, shown ahead again")
    }

    /// The week's drop-down, on Skipped.
    private func openSkipped() {
        app.buttons["Week days"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Week panel"].waitForExistence(timeout: 3))
        let group = app.buttons["Skipped"].firstMatch
        XCTAssertTrue(group.waitForExistence(timeout: 3), "the drop-down has Skipped")
        group.tap()
        Thread.sleep(forTimeInterval: 0.6)
    }
}
