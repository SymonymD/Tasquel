import XCTest

/// A past week's task given Carry Over comes into this week (1.1.1; the user, 2026-11-16: a
/// list set One-Time by mistake stayed in last week, and past weeks couldn't be changed).
final class PastWeekUITests: XCTestCase {
    @MainActor
    func testPastWeekTaskComesIntoThisWeek() throws {
        let id = "pastweek-\(UUID().uuidString)"
        let app = XCUIApplication()
        // Last week: a One-Time task.
        app.launchArguments = ["-isolatedDataID", id, "-demoToday", "2026-11-10"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Wallpapers")
        addOneTime(app)
        XCTAssertTrue(app.staticTexts["Wallpapers"].waitForExistence(timeout: 3))
        app.terminate()

        // A week later it stayed behind. In last week its type and mode still open, with the
        // modes only.
        app.launchArguments = ["-isolatedDataID", id, "-demoToday", "2026-11-17"]
        app.launch()
        let previous = app.buttons["Previous week"]
        XCTAssertTrue(previous.waitForExistence(timeout: 10))
        previous.tap()
        openErrands(app)
        let options = app.buttons["Task options: Checkbox, One-Time"]
        XCTAssertTrue(options.waitForExistence(timeout: 3), "a past week's task keeps its type and mode")
        options.tap()
        let heading = app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "After That Week")).firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 3), "the modes, for after that week")
        XCTAssertFalse(app.buttons["List"].exists, "not the type: a past week is history")
        app.buttons["Carry Over"].firstMatch.tap()

        XCTAssertTrue(app.staticTexts["Brought to this week"].waitForExistence(timeout: 5), "a pop-up says so")
        // The screen stays (2026-12-08); Show goes there.
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of Nov 9")).firstMatch.exists)
        app.buttons["Moved Show"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of Nov 16")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Wallpapers"].exists, "it's here")
        XCTAssertTrue(app.buttons["Task options: Checkbox, Carry Over"].exists, "carrying over")
    }

    /// The 2026-11-16 review: when nothing came, the popup just closed. A done task given Carry
    /// Over says why it stays; Repeating brings it; picking it again shows the one already here.
    @MainActor
    func testPastWeekTaskSaysWhatHappened() throws {
        let id = "pastweek-\(UUID().uuidString)"
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedDataID", id, "-demoToday", "2026-11-10"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Wallpapers")
        addOneTime(app)
        let complete = app.buttons["Complete Wallpapers"]
        XCTAssertTrue(complete.waitForExistence(timeout: 3))
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        sleep(1)
        complete.tap()
        sleep(1)
        app.terminate()

        app.launchArguments = ["-isolatedDataID", id, "-demoToday", "2026-11-17"]
        app.launch()
        let previous = app.buttons["Previous week"]
        XCTAssertTrue(previous.waitForExistence(timeout: 10))
        previous.tap()
        openErrands(app)
        let oneTime = app.buttons["Task options: Checkbox, One-Time"]
        XCTAssertTrue(oneTime.waitForExistence(timeout: 3))
        oneTime.tap()
        app.buttons["Carry Over"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Done tasks don't carry over"].waitForExistence(timeout: 5), "it says why nothing came")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of Nov 9")).firstMatch.exists,
                      "and stays in that week")
        XCTAssertTrue(app.buttons["Moved Back to This Week"].exists, "from a past week, it offers the way back")
        app.buttons["Moved OK"].tap()
        sleep(1)

        let carryOver = app.buttons["Task options: Checkbox, Carry Over"]
        XCTAssertTrue(carryOver.waitForExistence(timeout: 3), "the past week records the mode")
        carryOver.tap()
        app.buttons["Repeating"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Brought to this week"].waitForExistence(timeout: 5))
        // The screen stays on that week (2026-12-08): Show, not the way back.
        XCTAssertTrue(app.buttons["Moved Show"].exists, "Show goes to it")
        XCTAssertFalse(app.buttons["Moved Back to This Week"].exists, "Show, not Back to This Week")
        app.buttons["Moved OK"].tap()
        sleep(1)

        let repeating = app.buttons["Task options: Checkbox, Repeating"].firstMatch
        if !repeating.waitForExistence(timeout: 2) { openErrands(app) }
        XCTAssertTrue(repeating.waitForExistence(timeout: 3))
        repeating.tap()
        app.buttons["Repeating"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Already in this week"].waitForExistence(timeout: 5), "not a second one: the one here")
        app.buttons["Moved Show"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of Nov 16")).firstMatch.waitForExistence(timeout: 5))
        sleep(1)
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == %@", "Wallpapers")).count, 1, "once")
    }

    /// A task of its name already here in another mode: the mode popup asks Keep Both or Make
    /// That One <mode> first (the user, 2026-11-18); Keep Both brings it beside it.
    @MainActor
    func testNamesakeHereAsksFirst() throws {
        let id = "pastweek-\(UUID().uuidString)"
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedDataID", id, "-demoToday", "2026-11-10"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        openErrands(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Wallpapers")
        addOneTime(app)
        XCTAssertTrue(app.staticTexts["Wallpapers"].waitForExistence(timeout: 3))
        app.terminate()

        // This week, "Wallpapers" typed again, in the usual mode.
        app.launchArguments = ["-isolatedDataID", id, "-demoToday", "2026-11-17"]
        app.launch()
        openErrands(app)
        let here = app.addTaskField
        XCTAssertTrue(here.waitForExistence(timeout: 3))
        here.tap()
        here.typeText("Wallpapers\n")
        XCTAssertTrue(app.staticTexts["Wallpapers"].waitForExistence(timeout: 3))
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        sleep(1)

        app.buttons["Previous week"].tap()
        sleep(1)
        let oneTime = app.buttons["Task options: Checkbox, One-Time"]
        if !oneTime.waitForExistence(timeout: 2) { openErrands(app) }
        XCTAssertTrue(oneTime.waitForExistence(timeout: 3))
        oneTime.tap()
        app.buttons["Repeating"].firstMatch.tap()
        let keepBoth = app.buttons["Keep Both"]
        XCTAssertTrue(keepBoth.waitForExistence(timeout: 5), "it asks first")
        XCTAssertTrue(app.buttons["Make That One Repeating"].exists)
        keepBoth.tap()
        XCTAssertTrue(app.staticTexts["Brought to this week"].waitForExistence(timeout: 5))
        app.buttons["Moved Show"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of Nov 16")).firstMatch.waitForExistence(timeout: 5))
        sleep(1)
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == %@", "Wallpapers")).count, 2, "both here")
    }

    /// New tasks carry over (1.2): these start from a One-Time task, picked for the words typed
    /// (the options wait for words, the user, 2026-12-09) and added from the options.
    @MainActor
    private func addOneTime(_ app: XCUIApplication) {
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch
        XCTAssertTrue(options.waitForExistence(timeout: 3))
        options.tap()
        app.buttons["One-Time"].firstMatch.tap()
        app.buttons["Add Task"].firstMatch.tap()
        sleep(1)
    }

    @MainActor
    private func openErrands(_ app: XCUIApplication) {
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 5))
        errands.tap()
        sleep(1)
    }
}
