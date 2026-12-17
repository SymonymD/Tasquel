import XCTest

/// The update review (2026-12-16), 1.2's side. Launched with REAL data (no throwaway flags) on
/// the review's own simulator. `shots/update_check.sh` first puts the files 1.2's own store
/// wrote (shots/datalevel/old/OldMain.swift: weeks of use since Nov 30) into the container;
/// this test adds to them through 1.2's UI and screenshots every card: the "before".
final class ReviewUpdateSeed12: XCTestCase {
    private var shots: String { ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory() }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(shots)/\(name).png"))
    }

    private func openCard(_ app: XCUIApplication, _ name: String) -> Bool {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
        for _ in 0..<4 where !(card.exists && card.isHittable) { app.swipeUp(velocity: .slow) }
        guard card.waitForExistence(timeout: 5) else { return false }
        card.tap()
        return app.buttons["Close \(name)"].waitForExistence(timeout: 5)
    }

    private func closeCard(_ app: XCUIApplication, _ name: String) {
        let close = app.buttons["Close \(name)"]
        for _ in 0..<6 where close.exists && !close.isHittable { app.swipeDown(velocity: .slow) }
        if close.exists { close.tap() }
        Thread.sleep(forTimeInterval: 0.5)
        for _ in 0..<4 { app.swipeDown(velocity: .fast) }
    }

    @MainActor
    func testSeedAndRecordBefore() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = []  // real data
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) {
            for _ in 0..<4 { app.buttons["Next"].tap() }
            app.buttons["Let's Go!"].tap()
        }
        let close = app.buttons["Close"].firstMatch  // Last Week, if it opened by itself
        if close.waitForExistence(timeout: 4) { close.tap() }
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Home,")).firstMatch.waitForExistence(timeout: 15),
                      "1.2 shows the seeded Home card")
        Thread.sleep(forTimeInterval: 3)
        shot("before-01-grid")

        // Through 1.2's UI: a task added and checked in Home.
        XCTAssertTrue(openCard(app, "Home"))
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("Typed in 1.2\n")
        Thread.sleep(forTimeInterval: 0.8)
        if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        let check = app.buttons["Complete Typed in 1.2"].firstMatch
        if check.waitForExistence(timeout: 3) { check.tap() }
        shot("before-card-Home")
        print("REVIEW: before Home tree\n\(app.debugDescription)")
        closeCard(app, "Home")

        for name in ["Work", "Bills", "Study", "Errands", "Appointments", "Fitness", "Trip"] {
            guard openCard(app, name) else { print("REVIEW: before could not open \(name)"); continue }
            shot("before-card-\(name)")
            print("REVIEW: before \(name) tree\n\(app.debugDescription)")
            closeCard(app, name)
        }
        app.terminate()
    }
}
