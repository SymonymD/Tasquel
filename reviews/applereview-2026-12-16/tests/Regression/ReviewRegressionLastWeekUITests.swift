import XCTest

/// /applereview 2026-12-16, regression reviewer: around fix 7 (Last Week's "Still to come"
/// lists only dates from today on). Pinned dates, its own throwaway data across launches.
final class ReviewRegressionLastWeekUITests: XCTestCase {
    static let shots = "/Volumes/T7/Scratch/applereview-2026-12-16/Regression/shots"

    func testStillToComeKeepsTodayAndLaterOnly() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        let id = "reg-tocome-\(Int(Date().timeIntervalSince1970))"
        let app = XCUIApplication()
        app.launchArguments = ["-smartAddRules", "-isolatedDataID", id, "-demoToday", "2026-12-16"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 30) { app.buttons["Skip"].tap() }
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open ")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        card.tap()
        sleep(1)
        for line in ["dentist dec 22", "haircut dec 23", "party dec 26"] {
            let field = app.openAddTaskField(timeout: 5)
            if !app.keyboards.firstMatch.exists { field.tap() }
            field.typeText(line)
            sleep(1)
            field.typeText("\n")
            sleep(3)
        }
        app.terminate()
        app.launchArguments = ["-smartAddRules", "-isolatedDataID", id, "-demoToday", "2026-12-23", "-demoRollUp"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Last Week"].waitForExistence(timeout: 30))
        sleep(2)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(Self.shots)/reg-lastweek-dec23.png"))
        let texts = app.staticTexts.allElementsBoundByIndex.map { "\($0.label)@\(Int($0.frame.minY))" }
        print("REVIEW lastweek: \(texts)")
        let toCome = app.staticTexts["Still to come: carried along until their dates"]
        XCTAssertTrue(toCome.exists, "a Still to come group")
        let y = toCome.frame.minY
        XCTAssertTrue(app.staticTexts["haircut"].firstMatch.frame.minY > y, "today's date (Dec 23) is still to come")
        XCTAssertTrue(app.staticTexts["party"].firstMatch.frame.minY > y, "Dec 26 is still to come")
        XCTAssertTrue(app.staticTexts["dentist"].firstMatch.exists, "Dec 22 is listed")
        XCTAssertFalse(app.staticTexts["dentist"].firstMatch.frame.minY > y, "Dec 22 has gone by: not still to come")
    }
}
