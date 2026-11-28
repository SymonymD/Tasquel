import XCTest

/// iPad windows (iPadOS 26 windowed apps): the app's window resized narrow by its corner
/// handle, then the drop-down, a card and swipe to delete at that width.
final class ReviewIPadWindowUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    }

    private func log(_ s: String) { print("REVIEW: \(s)") }

    private func panel(_ app: XCUIApplication) -> XCUIElement { app.descendants(matching: .any)["Week panel"] }

    private func inside(_ inner: CGRect, _ outer: CGRect, slack: CGFloat = 1) -> Bool {
        inner.minX >= outer.minX - slack && inner.minY >= outer.minY - slack
            && inner.maxX <= outer.maxX + slack && inner.maxY <= outer.maxY + slack
    }

    /// Resizes the app's window by dragging its bottom-right corner to `width`.
    private func resize(_ app: XCUIApplication, toWidth width: CGFloat, height: CGFloat? = nil) {
        let w = app.windows.firstMatch.frame
        let screen = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let origin = screen.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: w.maxX - 6, dy: w.maxY - 6))
        let end = origin.withOffset(CGVector(dx: w.minX + width, dy: w.minY + (height ?? w.height) - 6))
        start.press(forDuration: 0.6, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 2)
    }

    /// Settings ▸ Multitasking & Gestures ▸ Windowed Apps (the screenshot script leaves Full Screen Apps).
    @MainActor
    private func useWindowedApps() {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        let multitasking = settings.staticTexts["Multitasking & Gestures"]
        for _ in 0..<6 where !multitasking.waitForExistence(timeout: 1) || !multitasking.isHittable {
            settings.tables.firstMatch.exists ? settings.tables.firstMatch.swipeUp() : settings.collectionViews.firstMatch.swipeUp()
        }
        multitasking.tap()
        let windowed = settings.staticTexts["Windowed Apps"]
        XCTAssertTrue(windowed.waitForExistence(timeout: 3), settings.debugDescription)
        windowed.tap()
        Thread.sleep(forTimeInterval: 1)
        settings.terminate()
    }

    @MainActor
    func testNarrowWindow() throws {
        useWindowedApps()
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoToday", "2026-11-26"]
        app.launch()
        XCTAssertTrue(app.buttons["Week days"].waitForExistence(timeout: 10))
        log("window at launch \(app.windows.firstMatch.frame)")
        resize(app, toWidth: 420)
        let w = app.windows.firstMatch.frame
        log("window after resize \(w)")
        shot("narrow-1-board")
        let strip = app.buttons["Week days"]
        log("strip \(strip.frame) hittable \(strip.isHittable)")
        XCTAssertTrue(inside(strip.frame, w), "the day strip fits the window")
        strip.tap()
        XCTAssertTrue(panel(app).waitForExistence(timeout: 3))
        shot("narrow-2-dropdown")
        log("narrow panel \(panel(app).frame) window \(w)")
        XCTAssertTrue(inside(panel(app).frame, w), "the drop-down fits the window")
        for g in ["Dates", "Goals", "One-Time", "Carry Over", "Later"] {
            let b = app.buttons[g].firstMatch
            log("group \(g) \(b.frame) hittable \(b.isHittable)")
        }
        app.buttons["Goals"].firstMatch.tap()
        shot("narrow-3-dropdown-goals")
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).tap()
        XCTAssertFalse(panel(app).waitForExistence(timeout: 1.5))

        // A card and swipe to delete at this width.
        let work = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Work,")).firstMatch
        XCTAssertTrue(work.waitForExistence(timeout: 3))
        work.tap()
        Thread.sleep(forTimeInterval: 1)
        let name = app.staticTexts["Inbox zero"]
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        if !name.isHittable { app.windows.firstMatch.swipeUp(velocity: .slow) }
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: w.maxX - 50, dy: name.frame.midY))
        let end = origin.withOffset(CGVector(dx: w.minX + 40, dy: name.frame.midY))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        let delete = app.buttons["Delete"].firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 3))
        shot("narrow-4-trash")
        log("narrow trash \(delete.frame) window \(w)")
        XCTAssertLessThanOrEqual(delete.frame.width, w.width / 5 + 1)

        // Last Week's sheet and Settings at this width.
        delete.tap()
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Settings"].tap()
        Thread.sleep(forTimeInterval: 1.5)
        shot("narrow-5-settings")
        log("settings navbar \(app.navigationBars.firstMatch.frame)")
        // Back to full size.
        let close = app.buttons["Done"].firstMatch
        if close.exists { close.tap() }
        resize(app, toWidth: 2000, height: 2000)
        log("window restored \(app.windows.firstMatch.frame)")
    }

    private func titles(_ app: XCUIApplication) -> [String] {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).allElementsBoundByIndex
            .map { "\($0.label)@\(Int($0.frame.minX))" }
    }

    /// Two windows of the app (the icon's New Window): the front one made the left half, it
    /// pages to next week; the other window should stay on its own week (as Notes, Mail and
    /// Calendar windows do). Run after `xcrun simctl uninstall` so no windows are restored from
    /// an earlier run (13-inch coordinates).
    @MainActor
    func testTwoWindowsKeepTheirOwnWeek() throws {
        try XCTSkipIf(true, "1.2 turns multiple windows off (UIApplicationSupportsMultipleScenes NO, the 2026-11-26 review's finding 20): there is no second window to open.")

        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoToday", "2026-11-26"]
        app.launch()
        XCTAssertTrue(app.buttons["Week days"].waitForExistence(timeout: 10))
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 2)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let icon = springboard.icons["Tasquel"].firstMatch
        XCTAssertTrue(icon.waitForExistence(timeout: 5))
        icon.press(forDuration: 1.5)
        let newWindow = springboard.buttons["New Window"]
        guard newWindow.waitForExistence(timeout: 3) else { return XCTFail("no New Window") }
        newWindow.tap()
        Thread.sleep(forTimeInterval: 3)
        log("windows \(app.windows.count) frames \(app.windows.allElementsBoundByIndex.map { $0.frame })")
        // The front window to the left half.
        let screen = springboard.coordinate(withNormalizedOffset: .zero)
        screen.withOffset(CGVector(dx: 1032 - 6, dy: 1376 - 6))
            .press(forDuration: 0.6, thenDragTo: screen.withOffset(CGVector(dx: 500, dy: 1376 - 6)),
                   withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 2.5)
        shot("twowin-3-side-by-side")
        log("after resize: windows \(app.windows.allElementsBoundByIndex.map { $0.frame }) titles \(titles(app))")
        let strips = app.buttons.matching(identifier: "Week days").allElementsBoundByIndex
        log("strips \(strips.map { $0.frame })")
        // The narrow window's Next week.
        let nexts = app.buttons.matching(NSPredicate(format: "label == %@", "Next week")).allElementsBoundByIndex
        log("next buttons \(nexts.map { $0.frame })")
        // The real buttons (not an App Switcher thumbnail's), the narrow window's first.
        guard let narrowNext = nexts.filter({ $0.frame.height >= 40 })
            .min(by: { $0.frame.midX < $1.frame.midX }) else { return XCTFail("no Next week") }
        narrowNext.tap()
        Thread.sleep(forTimeInterval: 2.5)
        shot("twowin-4-after-next-in-one")
        let after = titles(app)
        log("titles after Next week in the narrow window: \(after)")
        XCTAssertTrue(after.contains { $0.hasPrefix("Week of Nov 30") }, "the narrow window went to next week")
        XCTAssertTrue(after.contains { $0.hasPrefix("Week of Nov 23") }, "the other window stays on its own week")
    }
}
