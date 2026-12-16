import XCTest

/// The switcher study of 2026-12-12 (`reviews/switcher-study-2026-12-12/`): its fixes that only
/// the screen shows. The day is fixed: Wednesday, Dec 16, 2026.
final class SwitcherStudy1212UITests: XCTestCase {
    private let largeText = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
    /// Screenshots for a person to look at, when `TEST_RUNNER_SHOT_DIR` names a folder.
    private let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"]

    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    private func launch(_ arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedData", "-smartAddRules", "-demoToday", "2026-12-16"] + arguments
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) { app.buttons["Skip"].tap() }
        return app
    }

    private func snap(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let shotDir { try? shot.pngRepresentation.write(to: URL(fileURLWithPath: "\(shotDir)/\(name).png")) }
    }

    private func openCard(_ name: String, in app: XCUIApplication) {
        let open = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
        XCTAssertTrue(open.waitForExistence(timeout: 5), "the \(name) card")
        open.tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Types each line into the open card's Add Task field, then puts the keyboard away.
    private func addTasks(_ lines: [String], in app: XCUIApplication) {
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        for line in lines {
            field.typeText(line + "\n")
            XCTAssertTrue(app.staticTexts[line].waitForExistence(timeout: 3), line)
        }
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
    }

    /// The floating bottom bar's top: its Edit button's.
    private func barTop(_ app: XCUIApplication) -> CGFloat {
        let edit = app.buttons["Edit"].firstMatch
        XCTAssertTrue(edit.exists)
        return edit.frame.minY
    }

    // MARK: Bug 5 (a): the options' last row above the bar

    /// Over the lowest row the options went down to the home indicator, Move and Done under
    /// the bar's Edit (Jordan's Done opened Edit mode).
    func testOptionsOverALowRowKeepTheirButtonsAboveTheBar() throws {
        let app = launch()
        openCard("Appointments", in: app)
        addTasks(["Dentist", "Renew passport", "Vet for Rufus", "Haircut"], in: app)
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:"))
        let lowest = options.allElementsBoundByIndex.filter { $0.isHittable }.max { $0.frame.midY < $1.frame.midY }
        let row = try XCTUnwrap(lowest)
        let bar = barTop(app)
        XCTAssertGreaterThan(row.frame.maxY, bar - 120, "a row low on the screen: \(row.frame)")
        row.tap()
        let popup = app.popovers.firstMatch
        let done = popup.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.8)
        snap("5a-options-low-row")
        let move = popup.buttons["Move to another card"].firstMatch
        XCTAssertLessThanOrEqual(done.frame.maxY, bar, "Done above the bar: \(done.frame)")
        XCTAssertLessThanOrEqual(move.frame.maxY, bar, "Move above the bar: \(move.frame)")
        XCTAssertLessThanOrEqual(popup.frame.maxY, bar, "the pop-up above the bar: \(popup.frame)")
        XCTAssertTrue(done.isHittable)
        done.tap()
        XCTAssertFalse(popup.waitForExistence(timeout: 1) && popup.isHittable, "Done closed the options")
        XCTAssertTrue(app.buttons["Edit"].firstMatch.exists, "not Edit mode")
    }

    // MARK: Bug 5 (b): the date pop-up shows its days

    /// Gives "Expense report" Friday's date through its options, `others` added after it above it
    /// (new tasks go on top), and opens the date pop-up again from its options.
    private func openDatePopup(tasksAbove others: [String], in app: XCUIApplication) -> XCUIElement {
        openCard("Errands", in: app)
        addTasks(["Expense report"] + others, in: app)
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:"))
        let lowest = options.allElementsBoundByIndex.filter { $0.isHittable }.max { $0.frame.midY < $1.frame.midY }
        lowest?.tap()
        let addDate = app.buttons["Add a date"].firstMatch
        XCTAssertTrue(addDate.waitForExistence(timeout: 3))
        addDate.tap()
        let friday = app.buttons["Friday, December 18"].firstMatch
        XCTAssertTrue(friday.waitForExistence(timeout: 3))
        friday.tap()
        app.buttons["Set"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.6)
        if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        // Its options again and their calendar (its date mark opened it until cad118d; the
        // mark is text now, the options the one way in).
        let itsOptions = app.taskOptions(for: "Expense report")
        XCTAssertTrue(itsOptions.waitForExistence(timeout: 3))
        itsOptions.tap()
        let date = app.optionsDateButton
        XCTAssertTrue(date.waitForExistence(timeout: 3))
        date.tap()
        XCTAssertTrue(friday.waitForExistence(timeout: 3), "the day grid")
        Thread.sleep(forTimeInterval: 0.8)
        return friday
    }

    /// Marcus: after Every 2 Weeks, the pop-up over a high row had no days.
    func testDatePopupOverAHighRowShowsItsDays() throws {
        let app = launch()
        let friday = openDatePopup(tasksAbove: [], in: app)
        snap("5b-date-high-row")
        let repeatMenu = app.buttons["Repeat"].firstMatch
        XCTAssertTrue(repeatMenu.waitForExistence(timeout: 3))
        repeatMenu.tap()
        let two = app.buttons["Every 2 Weeks"].firstMatch
        XCTAssertTrue(two.waitForExistence(timeout: 3))
        two.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("5b-date-high-row-2-weeks")
        XCTAssertTrue(friday.isHittable, "the day grid shows: \(friday.frame)")
        XCTAssertTrue(app.buttons["Set"].firstMatch.isHittable)
    }

    /// In the screen's middle there's room for it neither above nor below: squeezed, it still
    /// shows its days, and its buttons.
    func testSqueezedDatePopupShowsItsDays() throws {
        let app = launch()
        let friday = openDatePopup(tasksAbove: ["Pick up dry cleaning", "Return library books", "Buy stamps"], in: app)
        snap("5b-date-squeezed")
        let popup = app.popovers.firstMatch
        XCTAssertTrue(friday.isHittable, "the day grid shows: \(friday.frame) in \(popup.frame)")
        let set = app.buttons["Set"].firstMatch
        if !set.isHittable { popup.swipeUp(velocity: .slow) }
        XCTAssertTrue(set.isHittable, "Set: \(set.frame) in \(popup.frame)")
        XCTAssertLessThanOrEqual(popup.frame.maxY, barTop(app), "above the bar: \(popup.frame)")
    }

    // MARK: Bug 5 (c): the date pop-up's last rows at Accessibility L

    func testDatePopupRowsWrapAtLargeText() throws {
        try datePopupRows(retro: false)
    }

    func testDatePopupRowsWrapAtLargeTextInRetro() throws {
        try datePopupRows(retro: true)
    }

    /// Settings ▸ Appearance ▸ Retro, and Settings closed again.
    private func chooseRetro(_ app: XCUIApplication) {
        app.buttons["Settings"].firstMatch.tap()
        let retro = app.buttons["Retro"].firstMatch
        XCTAssertTrue(retro.waitForExistence(timeout: 3))
        retro.tap()
        Thread.sleep(forTimeInterval: 0.8)
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    private func datePopupRows(retro: Bool) throws {
        let app = launch(largeText)
        if retro { chooseRetro(app) }
        openCard("Errands", in: app)
        addTasks(["Refill Frank's prescription"], in: app)
        app.buttons["Task options: Checkbox, Carry Over"].firstMatch.tap()
        let addDate = app.buttons["Add a date"].firstMatch
        XCTAssertTrue(addDate.waitForExistence(timeout: 3))
        addDate.tap()
        let day = app.buttons["Monday, December 28"].firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 3))
        day.tap()
        let repeatMenu = app.buttons["Repeat"].firstMatch
        XCTAssertTrue(repeatMenu.waitForExistence(timeout: 3))
        repeatMenu.tap()
        let monthly = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Every Month (on the 28th")).firstMatch
        XCTAssertTrue(monthly.waitForExistence(timeout: 3))
        monthly.tap()
        Thread.sleep(forTimeInterval: 0.6)
        app.buttons["Set"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        // The options again (still open), then its date: ✕ Date shows once a date is set.
        let dateButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Date:")).firstMatch
        XCTAssertTrue(dateButton.waitForExistence(timeout: 3))
        dateButton.tap()
        let remove = app.buttons["Remove date"].firstMatch
        XCTAssertTrue(remove.waitForExistence(timeout: 3))
        let set = app.buttons["Set"].firstMatch
        if !set.isHittable { app.swipeUp(velocity: .slow) }
        Thread.sleep(forTimeInterval: 0.6)
        snap(retro ? "5c-date-popup-ax-l-retro" : "5c-date-popup-ax-l")
        // Reminder, at the row's right until cad118d took it out of the calendar (JB: the
        // options' only), was what ran off; the row's Repeat menu is whole.
        let screen = app.windows.firstMatch.frame
        XCTAssertFalse(app.buttons["Date Reminder"].exists, "Reminder is the options' since cad118d")
        XCTAssertLessThanOrEqual(repeatMenu.frame.maxX, screen.maxX - 8, "Repeat whole: \(repeatMenu.frame)")
        XCTAssertTrue(repeatMenu.isHittable)
        let cancel = app.buttons["Cancel"].firstMatch
        XCTAssertLessThan(remove.frame.height, cancel.frame.height * 1.5, "✕ Date on one line: \(remove.frame) \(cancel.frame)")
        XCTAssertGreaterThanOrEqual(set.frame.minY, max(remove.frame.maxY, cancel.frame.maxY) - 1, "Set under them: \(set.frame)")
    }

    // MARK: Bug 5 (d): the tour's Turn On Calendar Events at Accessibility L

    func testTourCalendarButtonInSightAtLargeText() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedData", "-demoToday", "2026-12-16"] + largeText
        app.launch()
        XCTAssertTrue(app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5))
        for _ in 0..<4 {
            app.buttons["Next"].firstMatch.tap()
            Thread.sleep(forTimeInterval: 0.6)
        }
        let turnOn = app.buttons["Turn On Calendar Events"].firstMatch
        let go = app.buttons["Let's Go!"].firstMatch
        XCTAssertTrue(go.waitForExistence(timeout: 3), "the last page")
        XCTAssertTrue(turnOn.waitForExistence(timeout: 3))
        snap("5d-tour-calendar-ax-l")
        XCTAssertLessThanOrEqual(turnOn.frame.maxY, go.frame.minY, "above Let's Go!: \(turnOn.frame) \(go.frame)")
        XCTAssertTrue(turnOn.isHittable)
    }

    func testTourCalendarPage() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedData", "-demoToday", "2026-12-16"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5))
        for _ in 0..<4 {
            app.buttons["Next"].firstMatch.tap()
            Thread.sleep(forTimeInterval: 0.6)
        }
        XCTAssertTrue(app.buttons["Turn On Calendar Events"].firstMatch.waitForExistence(timeout: 3))
        snap("5d-tour-calendar-default")
    }

    // MARK: Bug 12: a days goal's options show its days

    func testDaysGoalOptionsShowItsDays() throws {
        let app = launch()
        openCard("Fitness", in: app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Leo swim mon wed\n")
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options: Goal")).firstMatch
        XCTAssertTrue(options.waitForExistence(timeout: 5), "a days goal")
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        options.tap()
        // In the pop-up: the row's own dots are named for their days too.
        let popup = app.popovers.firstMatch
        let monday = popup.buttons["Monday"].firstMatch
        XCTAssertTrue(monday.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.6)
        snap("12-days-goal-options")
        XCTAssertTrue(monday.isSelected, "Monday is one of its days")
        XCTAssertTrue(popup.buttons["Wednesday"].firstMatch.isSelected)
        XCTAssertFalse(popup.buttons["Tuesday"].firstMatch.isSelected)
        XCTAssertFalse(popup.buttons["Any day"].firstMatch.isSelected, "not Any")
    }

    // MARK: Bug 13: the App Icon carousel shows there's more

    private func checkCarouselPeeks(_ app: XCUIApplication, shot: String) {
        let carousel = app.descendants(matching: .any)["App Icon Carousel"].firstMatch
        if !carousel.waitForExistence(timeout: 3) || !carousel.isHittable {
            let list = app.collectionViews.firstMatch.exists ? app.collectionViews.firstMatch : app.scrollViews.firstMatch
            for _ in 0..<4 where !(carousel.exists && carousel.isHittable) { list.swipeUp(velocity: .slow) }
        }
        XCTAssertTrue(carousel.exists)
        Thread.sleep(forTimeInterval: 0.6)
        snap(shot)
        let edge = carousel.frame.maxX
        let tiles = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "App Icon ")).allElementsBoundByIndex
        let cut = tiles.first { $0.frame.minX < edge - 20 && $0.frame.maxX > edge + 20 }
        XCTAssertNotNil(cut, "a tile cut by the edge: \(tiles.map { "\($0.identifier) \($0.frame)" }) edge \(edge)")
    }

    func testAppIconCarouselPeeksAtLargeText() throws {
        let app = launch(largeText)
        app.buttons["Settings"].firstMatch.tap()
        checkCarouselPeeks(app, shot: "13-app-icon-ax-l")
    }

    func testAppIconCarouselPeeks() throws {
        let app = launch()
        app.buttons["Settings"].firstMatch.tap()
        checkCarouselPeeks(app, shot: "13-app-icon-default")
    }

    func testAppIconCarouselPeeksInRetro() throws {
        for (text, name) in [([String](), "13-app-icon-retro"), (largeText, "13-app-icon-retro-ax-l")] {
            let app = launch(["-demoData", "-demoAppearance", "retro"] + text)
            app.buttons["Settings"].firstMatch.tap()
            checkCarouselPeeks(app, shot: name)
            app.terminate()
        }
    }

    // MARK: Bookmark: category icons aren't read beside their card's name

    func testCategoryIconsAreNotRead() throws {
        let app = launch()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Study,")).firstMatch.waitForExistence(timeout: 5))
        let bookmark = NSPredicate(format: "label CONTAINS[c] %@", "Bookmark")
        XCTAssertEqual(app.descendants(matching: .any).matching(bookmark).count, 0, "the screen")
        app.buttons["Edit"].firstMatch.tap()
        let add = app.buttons["Add Category"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.6)
        add.tap()
        let study = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Study")).firstMatch
        XCTAssertTrue(study.waitForExistence(timeout: 3))
        XCTAssertEqual(app.descendants(matching: .any).matching(bookmark).count, 0, "Add Category")
    }
}
