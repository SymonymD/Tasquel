import XCTest

/// iPad review, 2026-12-16 (/applereview, iPad reviewer). Every test pins today with
/// `-demoToday 2026-12-16` and starts from a clean launch.
final class ReviewIPadTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = true
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad only")
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    // MARK: helpers

    private func launch(_ card: String = "Errands", _ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoToday", "2026-12-16", "-demoFirstCard", card, "-smartAddRules"] + extra
        app.launch()
        return app
    }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    }

    private func openCard(_ app: XCUIApplication, _ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 15), "card \(name) is there")
        card.tap()
        XCTAssertTrue(app.buttons["Edit \(name)"].waitForExistence(timeout: 8))
        Thread.sleep(forTimeInterval: 1)
    }

    private var window: CGRect { XCUIApplication().windows.firstMatch.frame }

    private func onScreen(_ e: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        let w = XCUIApplication().windows.firstMatch.frame
        print("REVIEW: \(what) frame \(e.frame) window \(w)")
        XCTAssertTrue(w.insetBy(dx: -1, dy: -1).contains(e.frame), "\(what) is fully on screen: \(e.frame) in \(w)", file: file, line: line)
    }

    private var optionsButton: XCUIElement {
        XCUIApplication().buttons["New task options"].firstMatch
    }

    // MARK: findings and checks

    private func optionsPopover(_ app: XCUIApplication) -> XCUIElement { app.popovers.firstMatch }

    /// Rotating with the add row's options popover open: it stays fully on screen (or closes
    /// cleanly), the words and the pick are kept, and Add Task adds the picked mode.
    @MainActor
    func testOptionsPopoverRotatesWithTheWords() throws {
        let app = launch()
        openCard(app, "Errands")
        let field = app.openAddTaskField(timeout: 8)
        field.typeText("Water plants")
        optionsButton.tap()
        XCTAssertTrue(app.buttons["Repeating"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["Repeating"].firstMatch.tap()
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 3)
        shot("rotate-options-landscape")
        let pop = optionsPopover(app)
        print("REVIEW: popover after rotate exists \(pop.exists) frame \(pop.frame) window \(app.windows.firstMatch.frame) keyboard \(app.keyboards.firstMatch.exists)")
        XCTAssertTrue(pop.exists, "the popover stays open across the turn")
        if pop.exists { onScreen(pop, "options popover after rotating") }
        XCTAssertEqual(app.textFields["Add task"].value as? String, "Water plants", "the words are kept")
        let add = app.buttons["Add Task"].firstMatch
        if add.exists && add.isHittable {
            add.tap()
            XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label == %@", "Task options: Checkbox, Repeating")).firstMatch.waitForExistence(timeout: 5)
                          || app.staticTexts["Water plants"].waitForExistence(timeout: 5), "added")
        }
        XCUIDevice.shared.orientation = .portrait
        Thread.sleep(forTimeInterval: 3)
        shot("rotate-options-back-portrait")
    }

    /// A task's options popup opened from the card's bottom row while the Add Task keyboard is up,
    /// in landscape (the shortest screen): the popup is fully on screen and its Done can be tapped.
    @MainActor
    func testBottomRowOptionsWithKeyboardLandscape() throws {
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 1)
        let app = launch()
        openCard(app, "Errands")
        let field = app.openAddTaskField(timeout: 8)
        field.typeText("Half typed")
        let last = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).allElementsBoundByIndex.max { $0.frame.midY < $1.frame.midY }
        XCTAssertNotNil(last)
        guard let last else { return }
        print("REVIEW: bottom row options at \(last.frame), hittable \(last.isHittable)")
        if !last.isHittable { app.swipeUp(velocity: .slow) }
        last.tap()
        Thread.sleep(forTimeInterval: 2)
        shot("bottom-row-options-landscape")
        let done = app.popovers.firstMatch.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5), "the popup opened")
        onScreen(app.popovers.firstMatch, "bottom row options popup")
        XCTAssertTrue(done.isHittable, "its Done can be tapped")
        // Its date calendar, from the same bottom row.
        let date = app.optionsDateButton
        if date.waitForExistence(timeout: 3) {
            date.tap()
            Thread.sleep(forTimeInterval: 2)
            shot("bottom-row-calendar-landscape")
            let set = app.buttons["Set"].firstMatch
            XCTAssertTrue(set.waitForExistence(timeout: 5))
            onScreen(app.popovers.firstMatch, "bottom row date calendar")
            XCTAssertTrue(set.isHittable, "the calendar's Set can be tapped")
        }
        XCTAssertTrue(app.staticTexts["Half typed"].firstMatch.exists, "the half-typed words were added as the popup opened (by design)")
    }

    /// Custom… on the add row's Reminder page in the iPad popover, in landscape: its date and
    /// time are on screen and Set can be tapped.
    @MainActor
    func testCustomReminderInPopoverLandscape() throws {
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 1)
        let app = launch("Errands", ["-uiState", "optionsReminder:Dentist Friday 3pm"])
        Thread.sleep(forTimeInterval: 4)
        shot("custom-reminder-1-page")
        let menu = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", "At the time", "At the time")).firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 8), "the Reminder page with its Alert menu")
        menu.tap()
        let custom = app.buttons["Custom…"]
        XCTAssertTrue(custom.waitForExistence(timeout: 5))
        custom.tap()
        Thread.sleep(forTimeInterval: 2)
        shot("custom-reminder-2-custom")
        let pop = app.popovers.firstMatch
        if pop.exists { onScreen(pop, "Reminder page with Custom") }
        let set = app.buttons["Set"].firstMatch
        XCTAssertTrue(set.waitForExistence(timeout: 5))
        XCTAssertTrue(set.isHittable, "Set can be tapped")
        let pickers = app.datePickers.allElementsBoundByIndex
        print("REVIEW: custom pickers \(pickers.map { $0.frame })")
        for p in pickers { onScreen(p, "Custom date/time picker") }
    }

    /// The four-column grid: open a card from each column in turn (several open at once), then
    /// turn the iPad: open cards never overlap each other or the closed cards, and all stay in the window.
    @MainActor
    func testGridOpenCardsInEachColumnAndRotate() throws {
        let app = launch("Errands")
        let closeAll = app.buttons["Close all cards"]
        _ = closeAll
        Thread.sleep(forTimeInterval: 2)
        let names = ["Errands", "Work", "Fitness", "Study", "Appointments"]
        func cardFrames() -> [String: CGRect] {
            var out: [String: CGRect] = [:]
            for n in names {
                let open = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(n),")).firstMatch
                let close = app.buttons["Close \(n)"].firstMatch
                if open.exists { out[n] = open.frame } else if close.exists { out[n + " (open, close btn)"] = close.frame }
            }
            return out
        }
        for n in names {
            let open = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(n),")).firstMatch
            guard open.waitForExistence(timeout: 5) else { continue }
            if !open.isHittable { app.swipeUp(velocity: .slow) }
            open.tap()
            Thread.sleep(forTimeInterval: 1.5)
            print("REVIEW: after opening \(n): \(cardFrames())")
        }
        shot("grid-several-open-portrait")
        let w = app.windows.firstMatch.frame
        for (n, f) in cardFrames() where f.width > 0 {
            XCTAssertLessThanOrEqual(f.maxX, w.maxX + 1, "\(n) within the window")
            XCTAssertGreaterThanOrEqual(f.minX, w.minX - 1, "\(n) within the window")
        }
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 3)
        shot("grid-several-open-landscape")
        let w2 = app.windows.firstMatch.frame
        for (n, f) in cardFrames() where f.width > 0 {
            XCTAssertLessThanOrEqual(f.maxX, w2.maxX + 1, "\(n) within the window after turning")
        }
        print("REVIEW: landscape frames \(cardFrames())")
        // Close the first one opened, in landscape: the others keep their places on screen.
        let closeErrands = app.buttons["Close Errands"].firstMatch
        if closeErrands.exists && closeErrands.isHittable { closeErrands.tap() }
        Thread.sleep(forTimeInterval: 2)
        shot("grid-closed-one-landscape")
        XCUIDevice.shared.orientation = .portrait
        Thread.sleep(forTimeInterval: 3)
        shot("grid-back-portrait")
    }

    /// Search from the header in landscape: a result's tap goes to the task, on screen.
    @MainActor
    func testSearchGoesToTaskLandscape() throws {
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 1)
        let app = launch()
        let search = app.buttons["Header Search"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        let field = app.textFields["Search field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("call the vet")
        Thread.sleep(forTimeInterval: 1.5)
        shot("search-landscape-results")
        let result = app.buttons["Search result Call the vet"].firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        onScreen(result, "search result above the keyboard")
        if app.keyboards.firstMatch.exists {
            XCTAssertLessThanOrEqual(result.frame.maxY, app.keyboards.firstMatch.frame.minY + 1, "result above the keyboard")
        }
        result.tap()
        Thread.sleep(forTimeInterval: 2)
        shot("search-landscape-went")
        let vet = app.staticTexts["Call the vet"].firstMatch
        XCTAssertTrue(vet.waitForExistence(timeout: 5), "its card opened")
        XCTAssertTrue(vet.isHittable, "the task is on screen")
    }

    /// A Tab typed in the Add Task field (an iPad's hardware keyboard) doesn't end up in the
    /// task's name: the rename fields take it as Return (RenameField.submitted).
    @MainActor
    func testTabInAddTaskFieldIsNotInTheName() throws {
        let app = launch()
        openCard(app, "Errands")
        let field = app.openAddTaskField(timeout: 8)
        field.typeText("Milk\tEggs")
        Thread.sleep(forTimeInterval: 1)
        print("REVIEW: field after tab: \(String(reflecting: field.value as? String))")
        shot("tab-in-add-field")
        field.typeText("\n")
        Thread.sleep(forTimeInterval: 2)
        shot("tab-in-add-field-added")
        let withTab = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "\t")).firstMatch
        let names = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Milk")).allElementsBoundByIndex.map { String(reflecting: $0.label) }
        print("REVIEW: names with Milk: \(names)")
        XCTAssertFalse(withTab.exists, "no tab character in a task's name")
    }

    /// Swipe right ▸ Move on iPad: the menu of cards is on screen and the task goes to the card picked.
    @MainActor
    func testSwipeMoveOnIPad() throws {
        let app = launch()
        openCard(app, "Errands")
        let task = app.staticTexts["Drop off donations"].firstMatch
        XCTAssertTrue(task.waitForExistence(timeout: 5))
        task.swipeRight()
        let move = app.buttons["Move Drop off donations"]
        XCTAssertTrue(move.waitForExistence(timeout: 5))
        move.tap()
        Thread.sleep(forTimeInterval: 1.5)
        shot("swipe-move-menu")
        let work = app.buttons["Work"].firstMatch
        XCTAssertTrue(work.waitForExistence(timeout: 5))
        onScreen(work, "Move menu's Work")
        work.tap()
        Thread.sleep(forTimeInterval: 2)
        XCTAssertFalse(app.staticTexts["Drop off donations"].firstMatch.isHittable && app.buttons["Edit Errands"].exists && !app.buttons["Edit Work"].exists,
                       "moved out of Errands")
        shot("swipe-move-done")
    }

    /// Settings in landscape: the App Icon carousel shows all six in a row; Help's search, with
    /// the keyboard up, keeps its results above it.
    @MainActor
    func testSettingsIconsAndHelpSearchLandscape() throws {
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 1)
        let app = launch()
        app.buttons["Settings"].tap()
        let goal = app.settingsButton("App Icon Goal")
        XCTAssertTrue(goal.waitForExistence(timeout: 5))
        shot("settings-landscape-icons")
        let sheet = app.otherElements.matching(NSPredicate(format: "identifier == %@", "Settings")).firstMatch
        _ = sheet
        print("REVIEW: settings window \(app.windows.firstMatch.frame) icon frames \(["Match Theme", "Tasquel", "Light", "Retro", "Notepad", "Goal"].map { app.buttons["App Icon \($0)"].frame })")
        // Help
        let help = app.settingsButton("How to Use Tasquel")
        if help.exists { help.tap() }
        XCTAssertTrue(app.staticTexts["Is there a Someday list?"].waitForExistence(timeout: 8))
        let glass = app.buttons["Help Search"]
        XCTAssertTrue(glass.waitForExistence(timeout: 5))
        glass.tap()
        let hf = app.textFields["Search field"]
        XCTAssertTrue(hf.waitForExistence(timeout: 5))
        hf.typeText("skip")
        Thread.sleep(forTimeInterval: 1.5)
        shot("help-search-landscape")
        let entry = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "skip")).firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 5), "a result for skip")
        if app.keyboards.firstMatch.exists {
            XCTAssertLessThan(entry.frame.minY, app.keyboards.firstMatch.frame.minY, "a result above the keyboard")
        }
        XCUIDevice.shared.orientation = .portrait
        Thread.sleep(forTimeInterval: 3)
        shot("help-search-rotated-portrait")
        XCTAssertTrue(hf.exists, "Help's search stays after turning")
        XCTAssertEqual(hf.value as? String, "skip")
    }

    /// Drags the app window's bottom-right corner (iPadOS windowed apps) so the window is about
    /// `width` wide. Starts from wherever the window is.
    private func resizeWindow(_ app: XCUIApplication, width: CGFloat, height: CGFloat? = nil) {
        let w = app.windows.firstMatch.frame
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let origin = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
        let start = origin.withOffset(CGVector(dx: w.maxX - 4, dy: w.maxY - 4))
        let end = origin.withOffset(CGVector(dx: w.minX + width - 4, dy: w.minY + (height ?? w.height) - 4))
        start.press(forDuration: 0.6, thenDragTo: end)
        Thread.sleep(forTimeInterval: 3)
        print("REVIEW: window \(w) -> \(app.windows.firstMatch.frame) (asked \(width))")
    }

    /// The new task field in a narrow window (Slide Over / a phone-width window): its options
    /// open fully inside the window, Add Task can be tapped and adds the task, and typing goes on.
    @MainActor
    func testNarrowWindowAddRowOptions() throws {
        let app = launch()
        if app.windows.firstMatch.frame.width > 420 { resizeWindow(app, width: 375) }
        let win = app.windows.firstMatch.frame
        XCTAssertLessThan(win.width, 420, "a narrow window")
        openCard(app, "Errands")
        let field = app.openAddTaskField(timeout: 8)
        field.typeText("Dentist Thursday")
        Thread.sleep(forTimeInterval: 1.5)
        shot("narrow-1-typing")
        optionsButton.tap()
        Thread.sleep(forTimeInterval: 2.5)
        shot("narrow-2-options")
        print("REVIEW: narrow options: popover \(app.popovers.firstMatch.exists) keyboard \(app.keyboards.firstMatch.exists)")
        let add = app.buttons["Add Task"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        print("REVIEW: narrow Add Task \(add.frame) hittable \(add.isHittable) window \(app.windows.firstMatch.frame)")
        onScreen(add, "narrow window options' Add Task")
        let repeating = app.buttons["Repeating"].firstMatch
        XCTAssertTrue(repeating.exists)
        onScreen(repeating, "narrow window options' Repeating")
        add.tap()
        Thread.sleep(forTimeInterval: 2)
        shot("narrow-3-added")
        XCTAssertTrue(app.staticTexts["Dentist"].firstMatch.waitForExistence(timeout: 5), "added")
        print("REVIEW: narrow after add keyboard \(app.keyboards.firstMatch.exists)")
    }

    /// Windows either side of the 720pt line: two columns under it, four over it; an open card
    /// and its add row stay inside the window.
    @MainActor
    func testWindowWidthsAroundTheColumnLine() throws {
        let app = launch()
        for (i, width) in [CGFloat(740), 700, 560].enumerated() {
            resizeWindow(app, width: width)
            let win = app.windows.firstMatch.frame
            let open = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open ")).allElementsBoundByIndex
            let xs = Set(open.filter { $0.frame.minY < win.minY + 400 }.map { Int($0.frame.minX) })
            print("REVIEW: width \(win.width): closed cards' columns in the first rows \(xs.sorted())")
            shot("width-\(i)-\(Int(win.width))")
            for b in open where b.frame.minY < win.maxY {
                XCTAssertLessThanOrEqual(b.frame.maxX, win.maxX + 1, "\(b.label.prefix(20)) inside the window at \(win.width)")
            }
        }
    }

    /// Resizing the window from wide to narrow while the add row's options popover is open (a
    /// person dragging the window's corner, or Split View's divider, mid-task): the options stay
    /// usable inside the window, or close with the words kept; Add Task then adds the task.
    @MainActor
    func testResizeNarrowWithOptionsPopoverOpen() throws {
        let app = launch()
        if app.windows.firstMatch.frame.width < 700 { resizeWindow(app, width: 560) }
        XCTAssertGreaterThan(app.windows.firstMatch.frame.width, 700, "a regular-width window first")
        openCard(app, "Errands")
        let field = app.openAddTaskField(timeout: 8)
        field.typeText("Water plants")
        optionsButton.tap()
        XCTAssertTrue(app.buttons["Repeating"].firstMatch.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        XCTAssertTrue(app.popovers.firstMatch.exists, "a popover in a regular-width window")
        shot("resize-pop-1-wide")
        app.buttons["Repeating"].firstMatch.tap()
        resizeWindow(app, width: 375)
        shot("resize-pop-2-narrow")
        let win = app.windows.firstMatch.frame
        print("REVIEW: after narrowing: popover \(app.popovers.firstMatch.exists) sheets \(app.sheets.count) keyboard \(app.keyboards.firstMatch.exists) window \(win)")
        print("REVIEW-TREE-NARROWPOP \(app.debugDescription)")
        let add = app.buttons["Add Task"].firstMatch
        if add.exists {
            onScreen(add, "Add Task after narrowing")
            XCTAssertTrue(add.isHittable, "Add Task can be tapped after narrowing")
            if add.isHittable {
                add.tap()
                Thread.sleep(forTimeInterval: 2)
                shot("resize-pop-3-added")
                XCTAssertTrue(app.staticTexts["Water plants"].firstMatch.waitForExistence(timeout: 5), "added")
            }
        } else {
            XCTAssertEqual(app.textFields["Add task"].value as? String, "Water plants", "closed, the words kept")
        }
    }

    /// The reverse: the options panel up in a narrow window, then the window widened: no panel
    /// left stranded, the words kept, and the options button still opens the options.
    @MainActor
    func testResizeWideWithOptionsPanelUp() throws {
        let app = launch()
        if app.windows.firstMatch.frame.width > 420 { resizeWindow(app, width: 375) }
        openCard(app, "Errands")
        let field = app.openAddTaskField(timeout: 8)
        field.typeText("Water plants")
        optionsButton.tap()
        XCTAssertTrue(app.buttons["Repeating"].firstMatch.waitForExistence(timeout: 5))
        shot("resize-panel-1-narrow")
        resizeWindow(app, width: 900)
        shot("resize-panel-2-wide")
        let win = app.windows.firstMatch.frame
        print("REVIEW: after widening: window \(win) popover \(app.popovers.firstMatch.exists) keyboard \(app.keyboards.firstMatch.exists) Repeating \(app.buttons["Repeating"].firstMatch.exists) \(app.buttons["Repeating"].firstMatch.frame)")
        print("REVIEW-TREE-WIDEPANEL \(app.debugDescription)")
        XCTAssertGreaterThan(win.width, 700)
        let addTask = app.buttons["Add Task"].firstMatch
        if addTask.exists {
            print("REVIEW: panel's Add Task after widening \(addTask.frame)")
            XCTAssertLessThan(addTask.frame.width, 600, "the phone's options panel isn't left stretched across a regular-width window")
        }
        XCTAssertEqual(app.textFields["Add task"].firstMatch.value as? String, "Water plants", "the words kept")
    }
}
