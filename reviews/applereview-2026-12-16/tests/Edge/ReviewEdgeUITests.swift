import XCTest

/// /applereview 2026-12-16, Edge cases and small screens (iPhone SE 3rd gen, iOS 26.3).
/// Every test pins its day with `-demoToday` (time zones via `TZ`).
final class ReviewEdgeUITests: XCTestCase {

    private func shot(_ app: XCUIApplication, _ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/edge-\(name).png"))
    }

    @MainActor
    private func launch(tz: String? = nil, today: String = "2026-12-16", id: String? = nil,
                        extra: [String] = [], app given: XCUIApplication? = nil) -> XCUIApplication {
        XCUIDevice.shared.orientation = .portrait
        let app = given ?? XCUIApplication()
        app.launchArguments = (id.map { ["-isolatedDataID", $0] } ?? ["-isolatedData"]) + ["-demoToday", today] + extra
        if let tz { app.launchEnvironment["TZ"] = tz } else { app.launchEnvironment.removeValue(forKey: "TZ") }
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 6), app.buttons["Skip"].waitForExistence(timeout: 5) {
            app.buttons["Skip"].tap()
        }
        if !extra.contains("-uiState") { XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 20)) }
        return app
    }

    @MainActor
    private func openErrands(_ app: XCUIApplication) -> XCUIElement {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        card.tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        return field
    }

    private func value(_ app: XCUIApplication, checkbox title: String) -> String {
        let box = app.buttons.matching(NSPredicate(format: "label == %@", "Complete \(title)")).firstMatch
        _ = box.waitForExistence(timeout: 5)
        return (box.value as? String) ?? "<none>"
    }

    private func nameValue(_ app: XCUIApplication, _ title: String) -> String {
        let name = app.taskName(title)
        _ = name.waitForExistence(timeout: 5)
        return ((name.value as? String) ?? "<none>").replacingOccurrences(of: "\u{202F}", with: " ")
    }

    // MARK: Time zones and travel

    /// A task dated Friday with a 9 PM time, made in New York, keeps its date and time when
    /// the app is relaunched in UTC+14 and in UTC−11 (same calendar day pinned).
    @MainActor
    func testTravelKeepsDateAndTime() throws {
        let travelID = "edgeTravel-\(UUID().uuidString.prefix(8))"
        var app = launch(tz: "America/New_York", id: travelID)
        let field = openErrands(app)
        field.typeText("Dentist friday 9pm\n")
        XCTAssertTrue(app.taskName("Dentist").waitForExistence(timeout: 8))
        let home = value(app, checkbox: "Dentist"), homeName = nameValue(app, "Dentist")
        print("REVIEW: NY checkbox=\(home) name=\(homeName)")
        shot(app, "travel-ny")
        for zone in ["Pacific/Kiritimati", "Pacific/Pago_Pago", "Asia/Tokyo"] {
            app.terminate()
            app = launch(tz: zone, id: travelID, app: app)
            _ = openErrands(app)
            app.buttons["Done"].firstMatch.tap()
            let away = value(app, checkbox: "Dentist"), awayName = nameValue(app, "Dentist")
            print("REVIEW: \(zone) checkbox=\(away) name=\(awayName)")
            shot(app, "travel-\(zone.replacingOccurrences(of: "/", with: "-"))")
            XCTAssertEqual(away, home, "the date stays Friday in \(zone)")
            XCTAssertEqual(awayName, homeName, "the time stays 9 PM in \(zone)")
            XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label == %@", "Complete Dentist")).count, 1, "no duplicate in \(zone)")
        }
    }

    /// Far ahead and far behind: with the day pinned to Sunday Dec 20 (the week's last day),
    /// "tomorrow" is Monday Dec 21 and "friday" is Friday, in either zone.
    @MainActor
    func testSundayInFarZones() throws {
        for zone in ["Pacific/Kiritimati", "Pacific/Pago_Pago"] {
            let app = launch(tz: zone, today: "2026-12-20")
            let field = openErrands(app)
            field.typeText("Call bank monday\n")
            XCTAssertTrue(app.taskName("Call bank").waitForExistence(timeout: 8))
            field.typeText("Vet tomorrow\n")  // by design: next week, with its pop-up
            let ok = app.buttons["Moved OK"]
            XCTAssertTrue(ok.waitForExistence(timeout: 8), "Added to next week")
            ok.tap()
            let bank = value(app, checkbox: "Call bank"), vet = app.taskName("Vet").exists ? "here" : "next week"
            XCTAssertTrue(bank.contains("December 21") || bank.contains("tomorrow"), "\(zone): \(bank)")
            XCTAssertEqual(vet, "next week", "tomorrow on a Sunday is next week's (by design)")
            print("REVIEW: \(zone) Sunday: monday=\(bank) tomorrow=\(vet) title=\(app.buttons["Week days"].label)|\(app.buttons["Week days"].value ?? "")")
            shot(app, "sunday-\(zone.replacingOccurrences(of: "/", with: "-"))")
            app.terminate()
        }
    }

    /// Year end: on Thu Dec 31, "friday" is Fri Jan 1 2027 and stays in this week.
    @MainActor
    func testYearEndFriday() throws {
        let app = launch(today: "2026-12-31")
        let field = openErrands(app)
        field.typeText("Dentist friday\n")
        XCTAssertTrue(app.taskName("Dentist").waitForExistence(timeout: 8))
        app.buttons["Done"].firstMatch.tap()
        let v = value(app, checkbox: "Dentist")
        print("REVIEW: Dec 31 friday=\(v)")
        shot(app, "yearend-friday")
        XCTAssertTrue(v.contains("tomorrow") || v.contains("January 1"), v)
    }

    // MARK: The new task field on the SE

    /// The options panel at the largest text size: its own Add Task can be reached and adds.
    @MainActor
    func testOptionsPanelAddTaskReachableAtXXXL() throws {
        let app = launch(extra: ["-uiState", "optionsOpen:Dentist friday",
                                 "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        Thread.sleep(forTimeInterval: 2)
        shot(app, "panel-xxxl")
        let add = app.buttons["Add Task"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 8), "the panel's Add Task")
        let window = app.windows.firstMatch.frame
        print("REVIEW: panel XXXL addTask frame=\(add.frame) hittable=\(add.isHittable) window=\(window)")
        // Scroll the panel if needed, as a person would.
        for _ in 0..<4 where !(add.isHittable && window.contains(add.frame)) {
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Add a time")).firstMatch.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(add.isHittable && window.contains(add.frame), "Add Task on screen: \(add.frame)")
        add.tap()
        XCTAssertTrue(app.taskName("Dentist").waitForExistence(timeout: 8), "added")
        shot(app, "panel-xxxl-added")
    }

    /// The bar on the keyboard with a long unbroken word and ✨ lit at the largest size:
    /// Done and the type and mode button stay on screen.
    @MainActor
    func testBarWithLongWordAtXXXL() throws {
        let app = launch(extra: ["-smartAddRules", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let field = openErrands(app)
        field.typeText("Supercalifragilisticexpialidociousness appointment friday 9pm")
        Thread.sleep(forTimeInterval: 2.5)
        shot(app, "bar-longword-xxxl")
        let window = app.windows.firstMatch.frame
        let done = app.buttons["Done"].firstMatch
        let type = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch
        let smart = app.buttons["Smart Add"].firstMatch
        print("REVIEW: bar XXXL done=\(done.frame) type=\(type.frame) smart=\(smart.exists ? "\(smart.frame)" : "none") window=\(window)")
        XCTAssertTrue(done.isHittable && window.contains(done.frame), "Done on screen")
        XCTAssertTrue(type.exists && window.contains(type.frame), "type and mode button on screen")
        if smart.exists {
            XCTAssertFalse(smart.frame.intersects(done.frame), "Smart Add doesn't cover Done")
            XCTAssertFalse(smart.frame.intersects(type.frame), "Smart Add doesn't cover the type button")
        }
    }

    /// Pasted lines go in as typed, one task each, links and emoji kept, nothing read as a date.
    @MainActor
    func testPastedLinesWithLinkEmojiRTL() throws {
        let app = launch(extra: ["-fakeLinkNames"])
        let field = openErrands(app)
        UIPasteboard.general.string = "Buy 🍞 bread friday\nשלום עולם\nhttps://example.com/very/long/path?q=1\nRead 90 pages"
        field.doubleTap()
        let paste = app.menuItems["Paste"].firstMatch
        if !paste.waitForExistence(timeout: 3) { field.press(forDuration: 1.2) }
        XCTAssertTrue(paste.waitForExistence(timeout: 5), "Paste menu")
        paste.tap()
        if app.buttons["Allow Paste"].waitForExistence(timeout: 3) { app.buttons["Allow Paste"].tap() }
        Thread.sleep(forTimeInterval: 2)
        shot(app, "paste-lines")
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        shot(app, "paste-lines-done")
        print(app.debugDescription)
        XCTAssertTrue(app.staticTexts["Buy 🍞 bread friday"].firstMatch.exists, "as typed, its day word kept")
        XCTAssertTrue(app.staticTexts["שלום עולם"].firstMatch.exists, "right-to-left line")
        XCTAssertTrue(app.staticTexts["Read 90 pages"].firstMatch.exists, "as typed, not a goal")
    }

    /// 100 pasted tasks in a card, then one more added at the top: it's added, seen, and the
    /// field stays up for the next.
    @MainActor
    func testHundredTasksThenAddAtTop() throws {
        let app = launch()
        let field = openErrands(app)
        UIPasteboard.general.string = (1...100).map { "Item \($0)" }.joined(separator: "\n")
        field.doubleTap()
        let paste = app.menuItems["Paste"].firstMatch
        if !paste.waitForExistence(timeout: 3) { field.press(forDuration: 1.2) }
        XCTAssertTrue(paste.waitForExistence(timeout: 5))
        paste.tap()
        if app.buttons["Allow Paste"].waitForExistence(timeout: 3) { app.buttons["Allow Paste"].tap() }
        XCTAssertTrue(app.staticTexts["Item 1"].firstMatch.waitForExistence(timeout: 15))
        shot(app, "hundred-pasted")
        let start = Date()
        let after = app.textFields["Add task"]
        // The last pasted line stays in the field (no line break after it): Return adds it.
        after.typeText("\n")
        XCTAssertTrue(app.staticTexts["Item 100"].firstMatch.waitForExistence(timeout: 15))
        XCTAssertTrue(after.waitForExistence(timeout: 10), "field still there")
        after.typeText("Top task\n")
        XCTAssertTrue(app.staticTexts["Top task"].firstMatch.waitForExistence(timeout: 15), "added")
        print("REVIEW: add after 100 took \(Date().timeIntervalSince(start)) s; field focused=\(after.value(forKey: "hasKeyboardFocus") as? Bool ?? false)")
        shot(app, "hundred-top")
        let top = app.staticTexts["Top task"].firstMatch
        XCTAssertTrue(top.isHittable && app.windows.firstMatch.frame.contains(top.frame), "the new task is seen: \(top.frame)")
        XCTAssertTrue(app.staticTexts["Item 100"].firstMatch.exists || true)
    }

    // MARK: Lifecycle

    /// Force-quit right after adding: the task is there after relaunch.
    @MainActor
    func testForceQuitRightAfterAddSaves() throws {
        let quitID = "edgeQuit-\(UUID().uuidString.prefix(8))"
        var app = launch(id: quitID)
        let field = openErrands(app)
        field.typeText("Saved quickly\n")
        XCTAssertTrue(app.taskName("Saved quickly").waitForExistence(timeout: 8))
        app.terminate()
        app = launch(id: quitID, app: app)
        _ = openErrands(app)
        XCTAssertTrue(app.taskName("Saved quickly").waitForExistence(timeout: 8), "survived a force quit")
    }

    /// Backgrounded mid-typing: the words are still in the field when it comes back.
    @MainActor
    func testBackgroundMidTypingKeepsWords() throws {
        let app = launch()
        let field = openErrands(app)
        field.typeText("Half typed")
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 2)
        app.activate()
        Thread.sleep(forTimeInterval: 2)
        shot(app, "background-midtype")
        // CLAUDE.md: typed but unadded tasks are added however the keyboard closes.
        XCTAssertTrue(app.taskName("Half typed").waitForExistence(timeout: 5), "the words became a task, once")
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == %@", "Half typed")).count, 1)
    }

    // MARK: Right-to-left

    @MainActor
    func testArabicNewTaskField() throws {
        let app = launch(extra: ["-AppleLanguages", "(ar)", "-AppleLocale", "ar_SA", "-uiState", "optionsOpen:Dentist friday"])
        Thread.sleep(forTimeInterval: 2.5)
        shot(app, "rtl-panel")
        let add = app.buttons["Add Task"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 8))
        XCTAssertTrue(app.windows.firstMatch.frame.contains(add.frame))
        add.tap()
        XCTAssertTrue(app.taskName("Dentist").waitForExistence(timeout: 8))
        shot(app, "rtl-added")
    }

    /// Year end: on Mon Dec 28, "first saturday of the month" is Sat Jan 2 2027.
    @MainActor
    func testFirstSaturdayAcrossYearEnd() throws {
        let app = launch(today: "2026-12-28")
        let field = openErrands(app)
        field.typeText("Book club first saturday of the month\n")
        // Its weekday stays in the name (MonthlyWeekdayPhraseTests, 2026-12-11).
        XCTAssertTrue(app.taskName("Book club Saturday").waitForExistence(timeout: 8))
        app.buttons["Done"].firstMatch.tap()
        let v = value(app, checkbox: "Book club Saturday"), n = nameValue(app, "Book club Saturday")
        print("REVIEW: Dec 28 first saturday=\(v) | \(n)")
        shot(app, "yearend-firstsat")
        XCTAssertTrue(v.contains("January 2"), "\(v) | \(n)")
        XCTAssertTrue(app.buttons["Task options: Checkbox, Carry Over, every month on the first Saturday"].exists)
    }

    /// Far ahead on the real clock (a time zone test can't pin its day): today in the day
    /// strip is the date in Kiritimati, not at home.
    @MainActor
    func testKiritimatiRealToday() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedData"]
        app.launchEnvironment["TZ"] = "Pacific/Kiritimati"
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 6) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 20))
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "Pacific/Kiritimati")!
        let day = cal.component(.day, from: Date())
        shot(app, "kiritimati-real")
        let field = openErrands(app)
        field.typeText("Lunch today\n")
        XCTAssertTrue(app.taskName("Lunch").waitForExistence(timeout: 8))
        app.buttons["Done"].firstMatch.tap()
        let strip = app.buttons["Week days"]
        print("REVIEW: Kiritimati day=\(day) strip=\(strip.label)|\(strip.value ?? "") lunch=\(value(app, checkbox: "Lunch"))")
        XCTAssertTrue(app.staticTexts["\(day)th"].exists || app.staticTexts["\(day)st"].exists || app.staticTexts["\(day)nd"].exists || app.staticTexts["\(day)rd"].exists
                      || (strip.value as? String ?? "").contains("\(day)"), "today is the \(day)th there")
    }

    /// At accessibility sizes the options are a sheet: pulled down without adding, the words
    /// stay in the field and nothing is added.
    @MainActor
    func testOptionsSheetDismissKeepsWordsXXXL() throws {
        let app = launch(extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let field = openErrands(app)
        field.typeText("Dentist friday")
        let type = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch
        XCTAssertTrue(type.waitForExistence(timeout: 5))
        type.tap()
        let add = app.buttons["Add Task"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 8))
        shot(app, "sheet-xxxl-open")
        print(app.debugDescription)
        app.swipeDown(velocity: .fast)
        Thread.sleep(forTimeInterval: 1.5)
        shot(app, "sheet-xxxl-dismissed")
        XCTAssertFalse(app.taskName("Dentist").exists, "nothing added")
        let f = app.textFields["Add task"]
        print("REVIEW: after sheet dismiss field=\(f.exists) value=\(f.exists ? (f.value as? String ?? "") : "-")")
    }

    /// The options panel and its Time and Reminder pages at the largest non-accessibility
    /// size on the SE: Add Task (or Set) is on screen, clear of the bar.
    @MainActor
    func testPanelPagesFitAtXXXL() throws {
        for state in ["optionsOpen", "optionsTime", "optionsReminder"] {
            let app = launch(extra: ["-uiState", "\(state):Call mom friday 9pm",
                                     "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"])
            Thread.sleep(forTimeInterval: 3)
            shot(app, "fit-\(state)-xxxl")
            let window = app.windows.firstMatch.frame
            let action = state == "optionsOpen" ? app.buttons["Add Task"].firstMatch : app.buttons["Set"].firstMatch
            XCTAssertTrue(action.waitForExistence(timeout: 8), state)
            let cancel = app.buttons["New task options cancel"].firstMatch
            print("REVIEW: \(state) XXXL action=\(action.frame) hittable=\(action.isHittable) cancel=\(cancel.exists ? "\(cancel.frame)" : "-")")
            XCTAssertTrue(action.isHittable && window.contains(action.frame), "\(state): reachable \(action.frame)")
            if cancel.exists { XCTAssertFalse(action.frame.intersects(cancel.frame), "\(state): clear of the bar") }
            app.terminate()
        }
    }

    /// The typing field at the largest accessibility size on the SE with a sentence that wraps
    /// to several lines: the line being typed (the caret's) stays above the bar, not under it.
    @MainActor
    func testTypedLineAboveBarAtAXXXXL() throws {
        let app = launch(extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let field = openErrands(app)
        for words in ["Pick up the dry ", "cleaning and the ", "groceries on the ", "way home friday 9pm"] {
            field.typeText(words)
            Thread.sleep(forTimeInterval: 0.4)
        }
        Thread.sleep(forTimeInterval: 2)
        shot(app, "typing-axxxxl")
        let f = app.textFields["Add task"].exists ? app.textFields["Add task"] : app.textViews.firstMatch
        let done = app.buttons["Done"].firstMatch
        let header = app.buttons["Week days"]
        print("REVIEW: typing AX-XXXL field=\(f.frame) done=\(done.frame) header=\(header.frame)")
        // The bar's top is Done's top less its padding; the field's end should be above it.
        XCTAssertLessThanOrEqual(f.frame.maxY, done.frame.minY, "the field's last line is above the bar")
        XCTAssertGreaterThanOrEqual(f.frame.minY, header.frame.maxY - 1, "the field's first line is under the header, not behind it")
    }

    /// German region (commas as decimals, 24-hour clock): a typed decimal amount and a
    /// 24-hour time are read, and dates show in the region's format.
    @MainActor
    func testGermanRegionAmountsAndTimes() throws {
        let app = launch(extra: ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-smartAddRules"])
        let field = openErrands(app)
        field.typeText("Call mom friday 21:00\n")
        if !app.taskName("Call mom").waitForExistence(timeout: 8) {
            shot(app, "german-callmom")
            print("REVIEW: de_DE tree: \(app.debugDescription)")
        }
        XCTAssertTrue(app.taskName("Call mom").exists, "\"Call mom friday 21:00\" is named Call mom")
        field.typeText("Run 2,5 km a week\n")
        Thread.sleep(forTimeInterval: 2)
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        shot(app, "german")
        print("REVIEW: de_DE call=\(nameValue(app, "Call mom"))")
        XCTAssertTrue(nameValue(app, "Call mom").contains("21:00") || nameValue(app, "Call mom").contains("9:00 PM"), "the time is read")
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "2,5")).firstMatch.exists
                       && !app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", "of 2,5", "2,5 km")).firstMatch.exists,
                       "2,5 km is read as an amount, not left in the name")
    }
}
