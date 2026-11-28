import XCTest

/// The 2026-11-26 App Review audit, iPad reviewer: rotation, window sizes, keyboards, sheets
/// and popovers, the week's drop-down, Last Week, half-width lanes, swipe to delete.
final class ReviewIPadUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDownWithError() throws {
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Helpers

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    }

    private func launchDemo(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoToday", "2026-11-26"] + extra
        app.launch()
        XCTAssertTrue(app.buttons["Week days"].waitForExistence(timeout: 10))
        return app
    }

    private func launch(_ app: XCUIApplication, id: String, today: String, extra: [String] = []) {
        app.launchArguments = ["-isolatedDataID", id, "-demoToday", today] + extra
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
    }

    private func panel(_ app: XCUIApplication) -> XCUIElement { app.descendants(matching: .any)["Week panel"] }

    private func window(_ app: XCUIApplication) -> CGRect { app.windows.firstMatch.frame }

    private func open(_ app: XCUIApplication, _ card: String) {
        let button = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(card),")).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5), "card \(card)")
        button.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    private func log(_ s: String) { print("REVIEW: \(s)") }

    private func inside(_ inner: CGRect, _ outer: CGRect, slack: CGFloat = 1) -> Bool {
        inner.minX >= outer.minX - slack && inner.minY >= outer.minY - slack
            && inner.maxX <= outer.maxX + slack && inner.maxY <= outer.maxY + slack
    }

    // MARK: Findings and checks

    private func dismissPopover(_ app: XCUIApplication) {
        let region = app.otherElements["PopoverDismissRegion"]
        if region.exists { region.tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.03)).tap() }
        Thread.sleep(forTimeInterval: 0.8)
    }

    private func keyboardFrame(_ app: XCUIApplication) -> CGRect? {
        let k = app.keyboards.firstMatch
        return k.exists ? k.frame : nil
    }

    /// On iPad, picking a mode for the next task in the add row's popup and tapping outside it
    /// closes the Add task field (back behind its +) and takes the keyboard: the next task
    /// can't just be typed. (WeekPanelUITests' own flow types on into the field there.)
    @MainActor
    func testAddFieldStaysOpenAfterModePopup() throws {
        let app = XCUIApplication()
        launch(app, id: "ipad-addrow-\(UUID().uuidString)", today: "2026-11-26")
        open(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Call the plumber\n")
        XCTAssertTrue(app.staticTexts["Call the plumber"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.keyboards.firstMatch.exists, "typing: the keyboard is up")
        app.buttons["New task options: Checkbox, Carry Over"].firstMatch.tap()
        let oneTime = app.buttons["One-Time"].firstMatch
        XCTAssertTrue(oneTime.waitForExistence(timeout: 3))
        log("popup open: keyboard \(app.keyboards.firstMatch.exists)")
        oneTime.tap()
        shot("addrow-1-popup")
        dismissPopover(app)
        Thread.sleep(forTimeInterval: 1)
        shot("addrow-2-after-popup")
        log("after popup: field \(app.textFields["Add task"].exists) keyboard \(app.keyboards.firstMatch.exists) plus \(app.buttons["Add task"].exists)")
        XCTAssertTrue(app.textFields["Add task"].exists, "the Add task field stays open for the next task")
        XCTAssertTrue(app.textFields["Add task"].value(forKey: "hasKeyboardFocus") as? Bool ?? false,
                      "and has the keyboard back, as Add Task hands it back")
    }

    /// Last Week's sheet on iPad: a form-sized sheet, not the whole screen, in both orientations.
    @MainActor
    func testLastWeekSheetSize() throws {
        let app = XCUIApplication()
        let id = "ipad-lastweek-\(UUID().uuidString)"
        launch(app, id: id, today: "2026-11-18")
        open(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Paint the fence\n")
        XCTAssertTrue(app.staticTexts["Paint the fence"].waitForExistence(timeout: 3))
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 1)
        app.terminate()

        launch(app, id: id, today: "2026-11-26", extra: ["-demoRollUp"])
        let bar = app.navigationBars["Last Week"]
        XCTAssertTrue(bar.waitForExistence(timeout: 10), "the roll-up opens by itself")
        shot("lastweek-portrait")
        var w = window(app)
        log("lastweek portrait window \(w) bar \(bar.frame)")
        XCTAssertLessThan(bar.frame.width, w.width * 0.9, "a sheet, not the whole screen (portrait)")
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 2)
        shot("lastweek-landscape")
        w = window(app)
        log("lastweek landscape window \(w) bar \(bar.frame)")
        XCTAssertLessThan(bar.frame.width, w.width * 0.8, "a sheet, not the whole screen (landscape)")
        XCTAssertTrue(inside(bar.frame, w))
        // The drop-down's Last Week line opens it again, in landscape.
        app.buttons["Close"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Week days"].tap()
        XCTAssertTrue(panel(app).waitForExistence(timeout: 3))
        let line = app.buttons["Last Week"]
        XCTAssertTrue(line.waitForExistence(timeout: 3), "the drop-down has Last Week")
        line.tap()
        XCTAssertTrue(bar.waitForExistence(timeout: 5), "open again from the drop-down")
        XCTAssertFalse(panel(app).exists, "the drop-down went up")
    }

    /// Rotating while typing in Add Task: the field keeps its words and the keyboard, and stays
    /// above the keyboard, both ways.
    @MainActor
    func testRotateWhileTyping() throws {
        let app = launchDemo()
        open(app, "Appointments")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Half typed")
        for (i, o) in [UIDeviceOrientation.landscapeLeft, .portrait, .landscapeRight].enumerated() {
            XCUIDevice.shared.orientation = o
            Thread.sleep(forTimeInterval: 2)
            shot("rotate-typing-\(i)")
            let f = app.textFields["Add task"]
            XCTAssertTrue(f.exists, "the field is still there (\(o.rawValue))")
            XCTAssertEqual(f.value as? String, "Half typed", "the words stay (\(o.rawValue))")
            XCTAssertTrue(f.value(forKey: "hasKeyboardFocus") as? Bool ?? false, "it keeps the keyboard (\(o.rawValue))")
            if let k = keyboardFrame(app) {
                log("rotate \(o.rawValue): field \(f.frame) keyboard \(k)")
                XCTAssertLessThanOrEqual(f.frame.maxY, k.minY + 1, "the field stays above the keyboard (\(o.rawValue))")
            }
            XCTAssertTrue(inside(f.frame, window(app)), "on screen (\(o.rawValue))")
        }
    }

    /// The drop-down: under the header and inside the window both ways, 560pt at most, turned
    /// while open; a swipe in it pages weeks in landscape; a tap outside closes it.
    @MainActor
    func testDropDownRotationAndSize() throws {
        let app = launchDemo()
        let strip = app.buttons["Week days"]
        strip.tap()
        XCTAssertTrue(panel(app).waitForExistence(timeout: 3))
        app.buttons["Goals"].firstMatch.tap()
        for o in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = o
            Thread.sleep(forTimeInterval: 2)
            let p = panel(app).frame
            XCTAssertTrue(panel(app).exists, "stays down when turned (\(o.rawValue))")
            XCTAssertTrue(inside(p, window(app)), "inside the window (\(o.rawValue))")
            XCTAssertLessThanOrEqual(p.width, 561, "not stretched (\(o.rawValue))")
            XCTAssertGreaterThanOrEqual(p.minY, strip.frame.maxY - 1, "below the strip (\(o.rawValue))")
            XCTAssertEqual(p.midX, window(app).midX, accuracy: 2, "centered (\(o.rawValue))")
            XCTAssertTrue(app.buttons["Goals"].firstMatch.isSelected, "the group picked stays (\(o.rawValue))")
        }
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        let before = title.label
        app.staticTexts["Week group caption"].swipeLeft()
        let deadline = Date().addingTimeInterval(5)
        while title.label == before && Date() < deadline { usleep(200_000) }
        XCTAssertNotEqual(title.label, before, "a swipe in it pages the week (landscape)")
        XCTAssertTrue(panel(app).exists)
        shot("dropdown-landscape-next-week")
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)).tap()
        XCTAssertFalse(panel(app).waitForExistence(timeout: 1.5), "a tap outside closes it")
    }

    /// The add row's popup with the keyboard up, from the card at the bottom of an 11" in
    /// landscape: the popup, the Day row and the Repeat menu stay on screen.
    @MainActor
    func testRepeatMenuWithKeyboardInLandscape() throws {
        let app = launchDemo()
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 2)
        open(app, "Appointments")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Haircut")
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch
        XCTAssertTrue(options.exists)
        options.tap()
        let saturday = app.buttons["Saturday"].firstMatch
        XCTAssertTrue(saturday.waitForExistence(timeout: 3))
        shot("repeat-1-popup-keyboard")
        let w = window(app)
        let k = keyboardFrame(app)
        log("popup: window \(w) keyboard \(String(describing: k)) saturday \(saturday.frame) addTask \(app.buttons["Add Task"].firstMatch.frame)")
        XCTAssertTrue(saturday.isHittable, "the Day row can be reached")
        saturday.tap()
        let repeatMenu = app.buttons["Repeat"].firstMatch
        XCTAssertTrue(repeatMenu.waitForExistence(timeout: 3))
        XCTAssertTrue(repeatMenu.isHittable, "Repeat can be reached")
        repeatMenu.tap()
        let every2 = app.buttons["Every 2 Weeks"].firstMatch
        XCTAssertTrue(every2.waitForExistence(timeout: 3))
        shot("repeat-2-menu-keyboard")
        for label in ["Every Week", "Every 2 Weeks", "Off"] {
            let b = app.buttons[label].firstMatch
            log("menu \(label) \(b.frame) hittable \(b.isHittable)")
            XCTAssertTrue(inside(b.frame, window(app)), "\(label) on screen")
            XCTAssertTrue(b.isHittable, "\(label) can be tapped")
        }
        every2.tap()
        let addTask = app.buttons["Add Task"].firstMatch
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        log("add task button \(addTask.frame) hittable \(addTask.isHittable)")
        XCTAssertTrue(addTask.isHittable, "Add Task stays reachable")
        shot("repeat-3-after-choice")
        addTask.tap()
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertTrue(app.staticTexts["Haircut"].waitForExistence(timeout: 3), "added")
    }

    /// The link button's hold menu in landscape; Edit Link opens the rename on the link's line,
    /// which stays above the keyboard; Escape puts both back; Return on the line saves.
    @MainActor
    func testLinkMenuAndLinkLineLandscape() throws {
        let app = XCUIApplication()
        launch(app, id: "ipad-link-\(UUID().uuidString)", today: "2026-11-26", extra: ["-fakeLinkNames"])
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 2)
        open(app, "Errands")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Workout mix https://open.spotify.com/playlist/37i9dQZF1DX76Wlfdnj7AP\n")
        let link = app.buttons["Open link Workout mix"]
        XCTAssertTrue(link.waitForExistence(timeout: 3))
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1) }
        link.press(forDuration: 1.2)
        let edit = app.buttons["Edit Link"]
        XCTAssertTrue(app.buttons["Copy Link"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Remove Link"].exists)
        shot("link-1-menu")
        for label in ["Copy Link", "Edit Link", "Remove Link"] {
            XCTAssertTrue(inside(app.buttons[label].frame, window(app)), "\(label) on screen")
        }
        edit.tap()
        let line = app.textFields["Task link"]
        XCTAssertTrue(line.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1.2)
        shot("link-2-line")
        XCTAssertTrue(line.value(forKey: "hasKeyboardFocus") as? Bool ?? false, "the keyboard is on the link")
        if let k = keyboardFrame(app) {
            log("link line \(line.frame) keyboard \(k)")
            XCTAssertLessThanOrEqual(line.frame.maxY, k.minY + 1, "the line stays above the keyboard")
        }
        // Return on the line saves. (XCUITest's typeKey Escape never reaches the app's key
        // command, so Escape is a phone/keyboard check.)
        let old = line.value as? String ?? ""
        line.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
        line.typeText("open.spotify.com/track/1\n")
        XCTAssertTrue(line.waitForNonExistence(timeout: 3), "Return on the line saves")
        XCTAssertEqual(app.buttons["Open link Workout mix"].label, "Open song, Spotify")
    }

    /// The half-width lane in landscape: a Day goal's dots and today's line, the goal editor,
    /// and Smart Add's offered date on a line stay inside the card's lane.
    @MainActor
    func testLaneDayGoalAndOfferedDate() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoToday", "2026-11-26", "-demoFirstCard", "Fitness", "-smartAddRules"]
        app.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 2)
        open(app, "Fitness")
        let yoga = app.staticTexts["Yoga"]
        XCTAssertTrue(yoga.waitForExistence(timeout: 3))
        let edit = app.buttons.matching(identifier: "Edit goal").allElementsBoundByIndex
            .filter { $0.frame.minY > yoga.frame.minY }.min { $0.frame.minY < $1.frame.minY }
        try XCTUnwrap(edit).tap()
        XCTAssertTrue(app.buttons["Save Goal"].waitForExistence(timeout: 3))
        shot("lane-1-goal-editor")
        let w = window(app)
        for label in ["Week", "Day", "Save Goal"] {
            let b = app.buttons[label].firstMatch
            log("editor \(label) \(b.frame)")
            XCTAssertTrue(inside(b.frame, w), "\(label) on screen")
        }
        app.buttons["Day"].tap()
        app.buttons["Days"].tap()
        app.buttons["3 Days a Week"].tap()
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 1)
        // The lane: the card's right edge is its Close button's.
        let laneRight = app.buttons["Close Fitness"].frame.maxX
        log("lane right \(laneRight) window \(w)")
        XCTAssertLessThan(laneRight, w.midX + 10, "the card sits in the left lane")
        for day in ["Monday", "Thursday", "Sunday"] {
            let dot = app.descendants(matching: .any)[day]
            XCTAssertTrue(dot.exists, "a dot for \(day)")
            XCTAssertLessThanOrEqual(dot.frame.maxX, laneRight + 1, "\(day)'s dot inside the lane")
        }
        let todayLine = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Today:")).firstMatch
        XCTAssertTrue(todayLine.exists, "today's line")
        XCTAssertLessThanOrEqual(todayLine.frame.maxX, laneRight + 1)
        shot("lane-2-day-goal")

        // Smart Add's offered date on its own line in the lane.
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Renew the gym membership before Dec 22\n")
        Thread.sleep(forTimeInterval: 3.5)
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1) }
        let setDate = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Set date to")).firstMatch
        XCTAssertTrue(setDate.waitForExistence(timeout: 5), "the date is offered")
        shot("lane-3-offered-date")
        log("set date \(setDate.frame) lane right \(laneRight)")
        XCTAssertLessThanOrEqual(setDate.frame.maxX, laneRight + 1, "Set Date inside the lane")
        XCTAssertTrue(setDate.isHittable)
    }

    /// Swipe to delete in a half-width lane (iPad landscape): the trash is a fifth of the
    /// window, about half of the lane's line, and covers a long name. Asserts the suggested
    /// fix: a fifth of the line it's on.
    @MainActor
    func testSwipeTrashInLaneCoversName() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoToday", "2026-11-26", "-demoFirstCard", "Work"]
        app.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 2)
        open(app, "Work")
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Renew passport and book the flights home\n")
        let name = app.staticTexts["Renew passport and book the flights home"]
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        if app.keyboards.firstMatch.exists, app.keyboards.firstMatch.frame.height > 100 {
            app.buttons["Done"].firstMatch.tap()
        }
        Thread.sleep(forTimeInterval: 1)
        let close = app.buttons["Close Work"].frame
        let lineRight = close.maxX
        let w = window(app)
        let origin = app.coordinate(withNormalizedOffset: .zero)
        origin.withOffset(CGVector(dx: lineRight - 20, dy: name.frame.midY))
            .press(forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: name.frame.minX, dy: name.frame.midY)),
                   withVelocity: .slow, thenHoldForDuration: 0.1)
        let delete = app.buttons["Delete"].firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        shot("lane-trash-long-name")
        let lineWidth = lineRight - name.frame.minX
        log("lane trash \(delete.frame) window \(w.width) line from \(name.frame.minX) to \(lineRight) (\(lineWidth))")
        XCTAssertTrue(name.exists, "a swipe doesn't delete")
        XCTAssertLessThanOrEqual(delete.frame.width, w.width / 5 + 1, "a fifth of the window at most (the spec)")
        XCTAssertLessThanOrEqual(delete.frame.width, (lineRight - close.minX + lineWidth) / 5 + 1,
                                 "a fifth of the line it's on, so the name stays readable")
    }
}
