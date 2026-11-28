import XCTest

/// Accessibility review, 2026-11-26 (1.2 (15)). Each finding has its own test, asserting what
/// should happen (it fails while the bug is there); the "checked and fine" tests assert what
/// worked. Screenshots go to SHOT_DIR.
final class ReviewAccessUITests: XCTestCase {
    private var dir: String { ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory() }

    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.6)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    }

    private func launch(_ extra: [String] = [], id: String? = nil, today: String = "2026-11-26") -> XCUIApplication {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = (id.map { ["-isolatedDataID", $0] } ?? ["-isolatedData"])
            + ["-smartAddRules", "-fakeLinkNames", "-demoToday", today] + extra
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 8))
        return app
    }

    private func openCard(_ app: XCUIApplication, _ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    private func closeKeyboard(_ app: XCUIApplication) {
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)
    }

    private func smartAddGoal(_ app: XCUIApplication, _ words: String) {
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText(words)
        app.buttons["Smart Add"].tap()
        let save = app.buttons["Save Goal"]
        XCTAssertTrue(save.waitForExistence(timeout: 10), "the goal editor opens with what it read")
        for _ in 0..<5 where !save.isHittable { app.swipeUp(velocity: .slow) }
        save.tap()
        Thread.sleep(forTimeInterval: 0.6)
        closeKeyboard(app)
    }

    private var todayDot: XCUIElementQuery {
        XCUIApplication().descendants(matching: .any).matching(NSPredicate(format: "label == 'Thursday' AND value BEGINSWITH 'today'"))
    }

    // MARK: - Findings

    /// A Day limit ("Calories under 2,300 a day") with 575 logged today: the dot shows a ring of
    /// how much of the most is used and the Today line "575 of 2,300 max · 1,725 left", but
    /// VoiceOver hears today's dot as "today, done". Once over, the dot is orange and the line
    /// says "over", but VoiceOver hears "2,875 of 2,300", no "over".
    @MainActor
    func testDayLimitDotSaysOverNotDone() throws {
        let app = launch()
        openCard(app, "Errands")
        smartAddGoal(app, "Calories under 2,300 a day")
        let dot = todayDot.firstMatch
        XCTAssertTrue(dot.waitForExistence(timeout: 3), "a Day limit has dots")
        print("REVIEW: limit today dot before = \(dot.value as? String ?? "nil")")
        let add = app.buttons.matching(NSPredicate(format: "label MATCHES %@", "Add [0-9,]+")).firstMatch
        XCTAssertTrue(add.exists)
        print("REVIEW: limit step button = \(add.label)")
        add.tap()
        Thread.sleep(forTimeInterval: 0.6)
        let line = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Today:'")).firstMatch
        print("REVIEW: limit partway: line='\(line.label)' dot='\(dot.value as? String ?? "nil")'")
        shot("f1-limit-partway")
        XCTAssertTrue(line.label.contains("left"), "still under: the line says what's left")
        XCTAssertFalse((dot.value as? String ?? "").contains("done"),
                       "a limit's today isn't done while it's still going (the dot is a ring, the line says 'left'); VoiceOver hears '\(dot.value as? String ?? "")'")

        for _ in 0..<4 { add.tap(); Thread.sleep(forTimeInterval: 0.3) }
        Thread.sleep(forTimeInterval: 0.6)
        print("REVIEW: limit over: line='\(line.label)' dot='\(dot.value as? String ?? "nil")'")
        shot("f1-limit-over")
        XCTAssertTrue(line.label.contains("over"), "the line says over")
        XCTAssertTrue((dot.value as? String ?? "").contains("over"),
                      "VoiceOver should hear 'over' on an orange dot, as the line says; it hears '\(dot.value as? String ?? "")'")
    }

    /// At the largest text size, a time goal's typed amount (the small + → hours and minutes
    /// fields) pushes its ✓ ("Add amount") off the right edge of the screen: the amount can't
    /// be added by a tap.
    @MainActor
    func testTypedAmountAddReachableAtLargestText() throws {
        // (AccessibilityL and XXXL not checked: in the test, Save Goal sat under the header there.)
        for size in ["UICTContentSizeCategoryAccessibilityXXXL"] {
            let app = launch(["-UIPreferredContentSizeCategoryName", size])
            openCard(app, "Errands")
            smartAddGoal(app, "Admin no more than 4 hours this week")
            let typeAmount = app.buttons["Type an amount"].firstMatch
            XCTAssertTrue(typeAmount.waitForExistence(timeout: 3))
            for _ in 0..<4 where !typeAmount.isHittable { app.swipeUp(velocity: .slow) }
            typeAmount.tap()
            let minutes = app.textFields["Amount minutes"]
            XCTAssertTrue(minutes.waitForExistence(timeout: 3))
            minutes.typeText("30")
            let add = app.buttons["Add amount"]
            let cancel = app.buttons["Cancel amount"]
            let screen = app.windows.firstMatch.frame
            shot("f5-typed-amount-\(size.replacingOccurrences(of: "UICTContentSizeCategory", with: ""))")
            print("REVIEW: \(size) Add amount \(add.frame) Cancel \(cancel.frame) hours \(app.textFields["Amount hours"].frame) minutes \(minutes.frame) screen \(screen)")
            XCTAssertLessThanOrEqual(add.frame.maxX, screen.maxX, "\(size): ✓ is off the screen at \(add.frame)")
            app.terminate()
        }
    }

    /// The Day goal's dots (a tap picks a day) and the offered date's Set Date pill are under
    /// 44pt tall.
    @MainActor
    func testNewTapTargetsAreAtLeast44pt() throws {
        let app = launch()
        openCard(app, "Errands")
        smartAddGoal(app, "Water 8 glasses a day")
        let field = app.addTaskField
        field.tap()
        field.typeText("Renew the passport by Dec 30\n")
        Thread.sleep(forTimeInterval: 3)
        closeKeyboard(app)
        shot("f2-targets")
        let monday = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Monday' AND elementType == %d", XCUIElement.ElementType.button.rawValue)).firstMatch
        XCTAssertTrue(monday.waitForExistence(timeout: 3))
        print("REVIEW: Monday dot frame \(monday.frame)")
        XCTAssertGreaterThanOrEqual(monday.frame.height, 44, "a day's dot takes taps (it picks the day); it's \(monday.frame.size)")
        let setDate = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Set date to")).firstMatch
        XCTAssertTrue(setDate.waitForExistence(timeout: 3))
        print("REVIEW: Set Date frame \(setDate.frame)")
        XCTAssertGreaterThanOrEqual(setDate.frame.height, 44, "Set Date is \(setDate.frame.size)")
        let noDate = app.buttons["No date"].firstMatch
        XCTAssertGreaterThanOrEqual(noDate.frame.height, 44, "the ✕ beside it is 44pt")
    }

    /// With the drop-down down, the cards and the bar under its dimming stay in VoiceOver's
    /// reach (a tap there only closes it): the drop-down isn't modal.
    @MainActor
    func testDropDownIsModalForVoiceOver() throws {
        let app = launch()
        let strip = app.buttons["Week days"]
        XCTAssertTrue(strip.waitForExistence(timeout: 5))
        strip.tap()
        XCTAssertTrue(app.descendants(matching: .any)["Week panel"].waitForExistence(timeout: 3))
        shot("f3-dropdown-open")
        // The cards under the dimming (a tap there only closes the drop-down) and the bar.
        let panel = app.descendants(matching: .any)["Week panel"].frame
        let behind = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open ' AND label CONTAINS ','"))
        var reachable: [String] = []
        for i in 0..<behind.count {
            let b = behind.element(boundBy: i)
            if b.exists, b.frame.minY > panel.maxY { reachable.append(b.label) }
        }
        for name in ["Settings", "Previous week", "Next week", "Edit"] where app.buttons[name].exists {
            reachable.append(name)
        }
        print("REVIEW: behind the drop-down (panel \(panel)), still accessibility elements: \(reachable)")
        XCTAssertTrue(reachable.isEmpty, "covered and dimmed, they shouldn't be in VoiceOver's reach while it's down: \(reachable)")
    }

    /// A monthly bill's next one, shown ahead (faded, read only) in a later week: VoiceOver
    /// hears "Complete pay electric bill" (an action) with the hint "View only" (the past
    /// week's), never that it's not here yet, which a tap says to sighted users.
    @MainActor
    func testForeseenRowSaysNotHereYet() throws {
        let app = launch()
        openCard(app, "Errands")
        let field = app.addTaskField
        field.tap()
        field.typeText("pay electric bill nov 28th\n")
        Thread.sleep(forTimeInterval: 3)
        closeKeyboard(app)
        let setDate = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Set date to")).firstMatch
        XCTAssertTrue(setDate.waitForExistence(timeout: 5))
        print("REVIEW: offered \(setDate.label)")
        setDate.tap()
        Thread.sleep(forTimeInterval: 1)
        let next = app.buttons["Next week"]
        for _ in 0..<5 { next.tap(); Thread.sleep(forTimeInterval: 1.2) }
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        print("REVIEW: now on \(title.label)")
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        if errands.exists { errands.tap(); Thread.sleep(forTimeInterval: 1) }
        shot("f4-foreseen")
        let box = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "electric bill")).firstMatch
        XCTAssertTrue(box.waitForExistence(timeout: 3), "the next one shows ahead")
        let name = app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "pay electric bill")).firstMatch
        let spoken = "\(box.label) | \(box.value as? String ?? "") | name value: \(name.value as? String ?? "")"
        print("REVIEW: foreseen checkbox: \(spoken)")
        XCTAssertTrue(spoken.lowercased().contains("not here yet") || spoken.lowercased().contains("coming"),
                      "VoiceOver should hear that it isn't here yet: \(spoken)")
    }

    // MARK: - Checked and fine

    /// The strip: label, value, hint; the drop-down's rows: name, card and day; checking off
    /// says Done; the Close and week actions exist (by code: WeekPanel.swift:93-96).
    @MainActor
    func testDropDownLabels() throws {
        let app = launch(id: "review-access-dd-\(UUID().uuidString)")
        openCard(app, "Errands")
        let field = app.addTaskField
        field.tap()
        field.typeText("Call the bank\n")
        closeKeyboard(app)
        app.buttons["Task options: Checkbox, Carry Over"].firstMatch.tap()
        app.buttons["Add a date"].firstMatch.tap()
        let saturday = app.buttons["Saturday, November 28"]
        XCTAssertTrue(saturday.waitForExistence(timeout: 3))
        saturday.tap()
        app.buttons["Set"].tap()
        let region = app.otherElements["PopoverDismissRegion"]
        if region.exists { region.tap() }
        Thread.sleep(forTimeInterval: 0.6)

        let strip = app.buttons["Week days"]
        XCTAssertEqual(strip.label, "Today, Thursday, November 26, 2026, day 4 of 7")
        XCTAssertEqual(strip.value as? String ?? "", "")
        strip.tap()
        XCTAssertTrue(app.descendants(matching: .any)["Week panel"].waitForExistence(timeout: 3))
        XCTAssertEqual(strip.value as? String, "Open")
        let show = app.buttons["Show Call the bank"]
        XCTAssertTrue(show.exists)
        XCTAssertEqual(show.label, "Call the bank")
        XCTAssertEqual(show.value as? String, "Errands, Saturday", "its card and day")
        let check = app.buttons["Check Call the bank"]
        XCTAssertEqual(check.value as? String, "Not done")
        check.tap()
        XCTAssertEqual(check.value as? String, "Done")
        XCTAssertTrue(check.isSelected)
        let picker = app.descendants(matching: .any)["Week group"]
        XCTAssertTrue(picker.exists, "the group picker")
        for group in ["Dates", "Goals", "One-Time", "Carry Over"] {
            XCTAssertTrue(app.buttons[group].firstMatch.exists, group)
        }
        XCTAssertTrue(app.buttons["Dates"].firstMatch.isSelected, "only the group shown is Selected")
        XCTAssertFalse(app.buttons["Goals"].firstMatch.isSelected)
    }

    /// Link button: "Open playlist, Spotify" (never tapped); the rename's link line is "Link".
    @MainActor
    func testLinkButtonLabels() throws {
        let app = launch()
        openCard(app, "Errands")
        let field = app.addTaskField
        field.tap()
        field.typeText("Workout mix https://open.spotify.com/playlist/37i9dQZF1DX76Wlfdnj7AP\n")
        closeKeyboard(app)
        let open = app.buttons["Open link Workout mix"]
        XCTAssertTrue(open.waitForExistence(timeout: 3))
        XCTAssertEqual(open.label, "Open playlist, Spotify")
        XCTAssertGreaterThanOrEqual(open.frame.height, 44)
        XCTAssertGreaterThanOrEqual(open.frame.width, 44)
        app.staticTexts["Workout mix"].tap()
        let line = app.textFields["Task link"]
        XCTAssertTrue(line.waitForExistence(timeout: 3))
        XCTAssertEqual(line.label, "Link")
        XCTAssertTrue(app.buttons["Remove link"].exists)
    }

    /// A Day goal's dots: each day's full name, its state, today marked, "Today: 0 of 8 glasses".
    @MainActor
    func testDayGoalDotLabels() throws {
        let app = launch()
        openCard(app, "Errands")
        smartAddGoal(app, "Water 8 glasses a day")
        for day in ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"] {
            XCTAssertTrue(app.descendants(matching: .any)[day].exists, day)
        }
        let today = todayDot.firstMatch
        XCTAssertEqual(today.value as? String, "today, not done")
        XCTAssertTrue(today.isSelected, "today is the day counted")
        XCTAssertTrue(app.staticTexts["Today: 0 of 8 glasses"].exists)
        XCTAssertTrue(app.buttons["Type an amount"].firstMatch.exists)
    }
}
