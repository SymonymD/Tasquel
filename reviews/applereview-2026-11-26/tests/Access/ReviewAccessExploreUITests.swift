import XCTest

/// Accessibility review, 2026-11-26 (1.2 (15)): dumps of the accessibility tree, audits and
/// screenshots of the 1.2 screens in each state, at the default size and the largest sizes.
/// These collect evidence (REVIEW lines, files in SHOT_DIR); the asserting tests are in
/// ReviewAccessUITests.swift.
final class ReviewAccessExploreUITests: XCTestCase {
    private var dir: String { ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory() }

    func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.6)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    }

    func dump(_ app: XCUIApplication, _ name: String) {
        try? app.debugDescription.write(toFile: "\(dir)/\(name).tree.txt", atomically: true, encoding: .utf8)
    }

    func audit(_ app: XCUIApplication, _ name: String) {
        do {
            try app.performAccessibilityAudit(for: .all) { issue in
                let e = issue.element
                print("REVIEW: audit[\(name)] \(issue.auditType.rawValue) \(issue.compactDescription) | label=\(e?.label ?? "-") id=\(e?.identifier ?? "-") frame=\(e?.frame ?? .zero)")
                return true
            }
        } catch {
            print("REVIEW: audit[\(name)] threw \(error)")
        }
    }

    func capture(_ app: XCUIApplication, _ name: String, audit doAudit: Bool = true) {
        shot(name)
        dump(app, name)
        if doAudit { audit(app, name) }
    }

    func launch(_ extra: [String], id: String? = nil) -> XCUIApplication {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = (id.map { ["-isolatedDataID", $0] } ?? ["-isolatedData"]) + ["-smartAddRules", "-fakeLinkNames", "-fakeCalendar"] + extra
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 8))
        return app
    }

    func openCard(_ app: XCUIApplication, _ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    func closeKeyboard(_ app: XCUIApplication) {
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Errands with a limit (over), a Day goal, a link and an offered date.
    func fillErrands(_ app: XCUIApplication, typesAmount: Bool = true) {
        openCard(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Admin no more than 4 hours this week")
        app.buttons["Smart Add"].tap()
        let save = app.buttons["Save Goal"]
        if save.waitForExistence(timeout: 10) { save.tap() }
        Thread.sleep(forTimeInterval: 0.5)
        app.openAddTaskField()
        field.typeText("Water 8 glasses a day")
        app.buttons["Smart Add"].tap()
        if save.waitForExistence(timeout: 10) { save.tap() }
        Thread.sleep(forTimeInterval: 0.5)
        app.openAddTaskField()
        field.typeText("Workout mix https://open.spotify.com/playlist/37i9dQZF1DX76Wlfdnj7AP\n")
        Thread.sleep(forTimeInterval: 0.5)
        field.typeText("Renew the passport by Dec 30\n")
        Thread.sleep(forTimeInterval: 3)
        closeKeyboard(app)
        // The limit over: 5h of 4h.
        let typeAmount = app.buttons["Type an amount"].firstMatch
        if typesAmount, typeAmount.exists {
            typeAmount.tap()
            let minutes = app.textFields["Amount minutes"]
            if minutes.waitForExistence(timeout: 3) {
                minutes.typeText("300")
                app.buttons["Add amount"].tap()
            }
        }
        closeKeyboard(app)
    }

    @MainActor
    func testExploreBoardDefault() throws {
        let app = launch(["-demoToday", "2026-11-26"])
        capture(app, "x-board-empty")
        fillErrands(app)
        app.swipeDown(velocity: .slow)
        capture(app, "x-errands-filled")
        app.swipeUp(velocity: .slow)
        capture(app, "x-errands-filled-2", audit: false)
        // The drop-down, each group.
        app.buttons["Week days"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Week panel"].waitForExistence(timeout: 3))
        capture(app, "x-dropdown-dates")
        for group in ["Goals", "One-Time", "Carry Over", "Later"] {
            let b = app.buttons[group].firstMatch
            if b.exists { b.tap(); capture(app, "x-dropdown-\(group)") }
        }
    }

    @MainActor
    func testExploreBoardAX5() throws {
        let app = launch(["-demoToday", "2026-11-26", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        fillErrands(app, typesAmount: false)
        capture(app, "ax-errands-1")
        for i in 2...6 {
            app.swipeUp(velocity: .slow)
            capture(app, "ax-errands-\(i)", audit: i == 2)
        }
        let strip = app.buttons["Week days"]
        for _ in 0..<8 where !strip.isHittable { app.swipeDown(velocity: .fast) }
        strip.tap()
        XCTAssertTrue(app.descendants(matching: .any)["Week panel"].waitForExistence(timeout: 3))
        capture(app, "ax-dropdown-dates")
        for group in ["Goals", "One-Time", "Carry Over", "Later"] {
            let b = app.buttons[group].firstMatch
            if b.exists { b.tap(); capture(app, "ax-dropdown-\(group)") }
        }
    }

    @MainActor
    func testExploreGoalEditorAX5() throws {
        let app = launch(["-demoToday", "2026-11-26", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        openCard(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Water 8 glasses a day")
        app.buttons["Smart Add"].tap()
        let save = app.buttons["Save Goal"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        capture(app, "ax-goaleditor-1", audit: false)
        for i in 2...4 {
            app.swipeUp(velocity: .slow)
            capture(app, "ax-goaleditor-\(i)", audit: false)
        }
        // The app still answers after the scrolling (the audit here once ran past 5 minutes).
        let started = Date()
        print("REVIEW: goal editor AX5 Save Goal exists=\(save.exists) hittable=\(save.isHittable) in \(Date().timeIntervalSince(started))s")
        print("REVIEW: goal editor AX5 buttons: \(app.buttons.allElementsBoundByIndex.prefix(40).map { "\($0.label)@\(Int($0.frame.minX)),\(Int($0.frame.minY)) \(Int($0.frame.width))x\(Int($0.frame.height))" })")
    }

    /// Last Week: a week of tasks, then the next week.
    @MainActor
    func testExploreLastWeek() throws {
        let id = "review-access-lw-\(UUID().uuidString)"
        var app = launch(["-demoToday", "2026-11-19"], id: id)
        seedLastWeek(app)
        app.terminate()
        app = launch(["-demoToday", "2026-11-26", "-demoRollUp"], id: id)
        XCTAssertTrue(app.navigationBars["Last Week"].waitForExistence(timeout: 8))
        capture(app, "x-lastweek-open")
        for group in ["Done", "Goals", "Carried Over", "Left Behind"] {
            let b = app.buttons[group].firstMatch
            if b.exists { b.tap(); capture(app, "x-lastweek-\(group)") }
        }
        app.terminate()
        app = launch(["-demoToday", "2026-11-26", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"], id: id)
        let strip = app.buttons["Week days"]
        XCTAssertTrue(strip.waitForExistence(timeout: 5))
        strip.tap()
        let lw = app.buttons["Last Week"]
        for _ in 0..<5 where !(lw.exists && lw.isHittable) { app.swipeUp(velocity: .slow) }
        capture(app, "ax-dropdown-lastweek-line", audit: false)
        if lw.exists { lw.tap() }
        XCTAssertTrue(app.navigationBars["Last Week"].waitForExistence(timeout: 5))
        capture(app, "ax-lastweek-open")
        for group in ["Done", "Goals", "Carried Over", "Left Behind"] {
            let b = app.buttons[group].firstMatch
            if b.exists {
                b.tap(); capture(app, "ax-lastweek-\(group)")
                app.swipeUp(velocity: .slow); capture(app, "ax-lastweek-\(group)-2", audit: false)
                app.swipeDown(velocity: .slow)
            }
        }
    }

    func seedLastWeek(_ app: XCUIApplication) {
        openCard(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Call the plumber about the kitchen sink leak\n")
        Thread.sleep(forTimeInterval: 0.5)
        field.typeText("Pick up the dry cleaning\n")
        Thread.sleep(forTimeInterval: 0.5)
        field.typeText("Read 100 pages")
        app.buttons["Smart Add"].tap()
        let save = app.buttons["Save Goal"]
        if save.waitForExistence(timeout: 10) { save.tap() }
        Thread.sleep(forTimeInterval: 0.5)
        closeKeyboard(app)
        let done = app.buttons["Complete Pick up the dry cleaning"]
        if done.exists { done.tap() }
        // A one-time task left behind, dated Friday.
        app.openAddTaskField()
        app.buttons["New task options: Checkbox, Carry Over"].firstMatch.tap()
        app.buttons["One-Time"].firstMatch.tap()
        let region = app.otherElements["PopoverDismissRegion"]
        if region.exists { region.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        field.tap()
        field.typeText("Fix the gate\n")
        closeKeyboard(app)
    }
}

/// Bold Text, Increase Contrast, Button Shapes and Reduce Transparency on (Settings app), then
/// the board, an open card and the drop-down; all four back off at the end.
final class ReviewAccessDisplaySettingsUITests: XCTestCase {
    private var dir: String { ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory() }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    }

    private func setDisplaySettings(_ on: Bool) {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.terminate()
        settings.launch()
        let accessibility = settings.staticTexts["Accessibility"].firstMatch
        for _ in 0..<6 where !(accessibility.exists && accessibility.isHittable) { settings.swipeUp(velocity: .slow) }
        guard accessibility.waitForExistence(timeout: 5) else {
            try? settings.debugDescription.write(toFile: "\(dir)/settings-root.tree.txt", atomically: true, encoding: .utf8)
            XCTFail("no Accessibility row"); return
        }
        accessibility.tap()
        let display = settings.staticTexts["Display & Text Size"].firstMatch
        guard display.waitForExistence(timeout: 5) else {
            try? settings.debugDescription.write(toFile: "\(dir)/settings-acc.tree.txt", atomically: true, encoding: .utf8)
            XCTFail("no Display & Text Size"); return
        }
        display.tap()
        Thread.sleep(forTimeInterval: 1)
        try? settings.debugDescription.write(toFile: "\(dir)/settings-display.tree.txt", atomically: true, encoding: .utf8)
        for name in ["Bold Text", "Button Shapes", "Reduce Transparency", "Increase Contrast"] {
            let toggle = settings.switches[name].firstMatch
            for _ in 0..<4 where !(toggle.exists && toggle.isHittable) { settings.swipeUp(velocity: .slow) }
            guard toggle.exists else { print("REVIEW: settings: no switch \(name)"); continue }
            let isOn = (toggle.value as? String) == "1"
            if isOn != on {
                // The switch's knob, at its right end.
                toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
                Thread.sleep(forTimeInterval: 0.6)
            }
            print("REVIEW: settings: \(name) = \(toggle.value as? String ?? "?")")
        }
        shot(on ? "ds-settings-on" : "ds-settings-off")
        settings.terminate()
    }

    @MainActor
    func testBoldContrastShapesTransparency() throws {
        XCUIDevice.shared.orientation = .portrait
        setDisplaySettings(true)
        defer { setDisplaySettings(false) }
        for look in ["light", "seasonal"] {
            let app = XCUIApplication()
            app.launchArguments = ["-demoData", "-demoToday", "2026-11-26", "-demoAppearance", look, "-demoFirstCard", "Errands", "-demoDaysAndPins"]
            app.launch()
            let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
            XCTAssertTrue(errands.waitForExistence(timeout: 8))
            shot("ds-\(look)-board")
            errands.tap()
            Thread.sleep(forTimeInterval: 1)
            shot("ds-\(look)-errands")
            app.buttons["Week days"].tap()
            Thread.sleep(forTimeInterval: 1)
            shot("ds-\(look)-dropdown")
            app.terminate()
        }
    }
}
