import XCTest

/// Accessibility reviewer (applereview 2026-12-16): search, the week's drop-down, Settings ▸ App
/// Icon, at the default and the largest text size. Trees, screenshots and audit issues to SHOT_DIR.
final class ReviewAccessSurvey2UITests: XCTestCase {
    override func setUp() { continueAfterFailure = true }
    typealias S = ReviewAccessSurveyUITests

    func searchSurvey(size: String?, tag: String) {
        let app = S.launch([], size: size)
        let search = app.buttons["Search Tasks"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        let field = app.searchFields.firstMatch.exists ? app.searchFields.firstMatch : app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("e")
        Thread.sleep(forTimeInterval: 1.5)
        S.snap(app, "s2-search\(tag)")
        S.audit(app, "s2-search\(tag)")
        app.terminate()
    }
    func testSearch() { searchSurvey(size: nil, tag: ""); searchSurvey(size: "UICTContentSizeCategoryAccessibilityXXXL", tag: "-ax") }

    func testDropDown() {
        let app = S.launch(["-demoDaysAndPins"])
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1.5)
        S.snap(app, "s2-dropdown")
        S.audit(app, "s2-dropdown")
    }

    func testAppIcon() {
        let app = S.launch([])
        app.buttons["Settings"].tap()
        let list = app.collectionViews.firstMatch
        for _ in 0..<8 where !app.staticTexts["App Icon"].exists && !app.buttons.matching(NSPredicate(format: "label CONTAINS 'Notepad'")).firstMatch.exists {
            list.swipeUp(velocity: .slow)
        }
        Thread.sleep(forTimeInterval: 1)
        S.snap(app, "s2-appicon")
        S.audit(app, "s2-appicon")
    }
}
