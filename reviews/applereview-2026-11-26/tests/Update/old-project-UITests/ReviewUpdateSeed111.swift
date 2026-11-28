import XCTest

/// The update review (2026-11-26), 1.1.1's side. Launched with REAL data (no throwaway flags)
/// on the review's own simulator. `update_check.sh` first puts the files 1.1.1's own store
/// wrote (shots/datalevel, OldMain.swift: weeks of use since Oct 26) into the app's container;
/// this test then adds to them through the UI and screenshots every card: the "before".
final class ReviewUpdateSeed111: XCTestCase {
    private var shots: String { ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory() }

    private func shot(_ app: XCUIApplication, _ name: String) {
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
    }

    @MainActor
    func testSeedAndRecordBefore() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = []  // real data
        app.launch()
        // The injected settings say onboarding was seen; if not (a run without the files), go through it.
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) {
            for _ in 0..<4 { app.buttons["Next"].tap() }
            app.buttons["Let's Go!"].tap()
        }
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Home,")).firstMatch.waitForExistence(timeout: 10),
                      "1.1.1 shows the seeded Home card")
        Thread.sleep(forTimeInterval: 4)  // the Thanksgiving turkey runs
        shot(app, "before-01-grid")

        // Through the UI: a task added and checked in Home, a sub-task checked on Fix faucet.
        XCTAssertTrue(openCard(app, "Home"))
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Typed in 1.1.1\n")
        Thread.sleep(forTimeInterval: 0.6)
        app.buttons["Done"].firstMatch.tapIfExists()
        let check = app.buttons["Complete Typed in 1.1.1"].firstMatch
        if check.waitForExistence(timeout: 3) { check.tap() }
        shot(app, "before-02-home")
        print("REVIEW: before Home tree\n\(app.debugDescription)")
        closeCard(app, "Home")

        for name in ["Work", "Study", "Errands", "Appointments", "Fitness", "Trip"] {
            guard openCard(app, name) else { print("REVIEW: before could not open \(name)"); continue }
            shot(app, "before-card-\(name)")
            print("REVIEW: before \(name) tree\n\(app.debugDescription)")
            closeCard(app, name)
        }
        app.terminate()
    }
}

extension XCUIElement {
    func tapIfExists() { if exists && isHittable { tap() } }
}
