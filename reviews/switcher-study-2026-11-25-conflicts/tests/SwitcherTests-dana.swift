import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-dana-conflicts"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    /// The launch arguments, with the app's clock on `day` (yyyy-MM-dd).
    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-demoToday", day]
    }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = Self.arguments(on: "2026-12-02")
    }

    /// Launches with the app's clock on a later day (yyyy-MM-dd), once your goals say it has come.
    func launch(on day: String) {
        app.launchArguments = Self.arguments(on: day)
        app.launch()
    }

    /// A screenshot and the accessibility tree, saved as <name>.png and <name>.txt in the
    /// evidence folder (passed as TEST_RUNNER_SHOT_DIR). Waits a moment for animations.
    func snap(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        try? XCUIScreen.main.screenshot().pngRepresentation
            .write(to: URL(fileURLWithPath: "\(shotDir)/\(name).png"))
        try? app.debugDescription
            .write(toFile: "\(shotDir)/\(name).txt", atomically: true, encoding: .utf8)
    }

    /// Taps a system alert's button (notifications, calendar, photos) if one is showing.
    func allowSystemAlert(_ button: String = "Allow") {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let b = springboard.alerts.buttons[button]
        if b.waitForExistence(timeout: 2) { b.tap() }
    }

    /// Types one line at a time, as a person would: one fast typeText with many lines
    /// drops characters in the simulator.
    func typeLines(_ lines: [String], into element: XCUIElement) {
        for line in lines {
            element.typeText(line + "\n")
            Thread.sleep(forTimeInterval: 0.4)
        }
    }

    /// Closes the tour if it's showing.
    func dismissTour() {
        for label in ["Let's Go!", "Skip"] {
            let b = app.buttons[label]
            if b.waitForExistence(timeout: 2) && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.8); return }
        }
    }

    /// Taps the first hittable button with this label, if any. Returns whether it tapped.
    @discardableResult
    func tapButton(_ label: String, timeout: TimeInterval = 3) -> Bool {
        let b = app.buttons[label].firstMatch
        if b.waitForExistence(timeout: timeout) && b.isHittable { b.tap(); return true }
        print("REVIEW: no hittable button '\(label)'")
        return false
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
        let skip = app.buttons["Skip"].firstMatch
        if skip.waitForExistence(timeout: 3) && skip.isHittable { skip.tap() }
        snap("00b-after-skip")
    }

    /// Prints every button label on screen, for the log.
    func listButtons(_ tag: String) {
        for b in app.buttons.allElementsBoundByIndex where b.exists {
            print("REVIEW: [\(tag)] button '\(b.label)' id='\(b.identifier)' hittable=\(b.isHittable)")
        }
    }

    func test01_workAndHome() {
        app.launch()
        dismissTour()
        snap("01a-start")
        tapButton("Edit")
        snap("01b-edit-mode")
        listButtons("edit")
        let add = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'add'")).firstMatch
        if add.waitForExistence(timeout: 2) {
            add.tap()
            snap("01c-after-add-tap")
            let tf = app.textFields.firstMatch
            if tf.waitForExistence(timeout: 2) {
                tf.tap()
                tf.typeText("Home")
                snap("01d-typed-home")
            }
            listButtons("add-sheet")
        }
    }

    func test01b_addHome() {
        app.launch()
        dismissTour()
        if !app.buttons["Add Category"].exists { tapButton("Edit") }
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Errands, Added"].swipeUp()
        snap("01e-saved-categories-scrolled")
        listButtons("saved")
        if app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Home'")).firstMatch.exists {
            print("REVIEW: a saved Home category exists")
        }
        app.buttons["Create New Category"].firstMatch.tap()
        snap("01f-create-new")
        listButtons("create")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 2) {
            print("REVIEW: textfield placeholder='\(tf.placeholderValue ?? "")' label='\(tf.label)'")
            tf.tap()
            tf.typeText("Home")
            snap("01g-typed-home")
        }
    }

    /// The first hittable element of a query.
    func hittable(_ q: XCUIElementQuery) -> XCUIElement? {
        for e in q.allElementsBoundByIndex where e.exists && e.isHittable { return e }
        return nil
    }

    func test01c_addHomeForReal() {
        app.launch()
        dismissTour()
        if !app.buttons["Add Category"].exists { tapButton("Edit") }
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Create New Category"].firstMatch.tap()
        let tf = app.textFields["Category name"].firstMatch
        if tf.waitForExistence(timeout: 2) { tf.tap(); tf.typeText("Home") }
        if app.buttons["Continue"].exists && app.buttons["Continue"].isHittable { app.buttons["Continue"].tap() }
        if let b = hittable(app.buttons.matching(identifier: "Add Category")) { b.tap() }
        else if let b = hittable(app.buttons.matching(NSPredicate(format: "label == 'Add Category'"))) { b.tap() }
        snap("01h-home-added-in-sheet")
        if let b = hittable(app.buttons.matching(NSPredicate(format: "label == 'Done'"))) { b.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("01i-after-sheet-done")
        tapButton("Done Editing")
        snap("01j-board-with-home")
        listButtons("board")
        // open Work
        let work = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Work'")).firstMatch
        if work.waitForExistence(timeout: 2) { work.tap() }
        Thread.sleep(forTimeInterval: 1.5)
        snap("01k-work-open")
        listButtons("work-open")
        for t in app.textFields.allElementsBoundByIndex { print("REVIEW: tf placeholder='\(t.placeholderValue ?? "")' id='\(t.identifier)'") }
        for t in app.textViews.allElementsBoundByIndex { print("REVIEW: tv placeholder='\(t.placeholderValue ?? "")' id='\(t.identifier)'") }
    }

    /// Prints the static texts on screen, for the log.
    func listTexts(_ tag: String) {
        for t in app.staticTexts.allElementsBoundByIndex where t.exists {
            print("REVIEW: [\(tag)] text '\(t.label)'")
        }
    }

    func openCard(_ name: String) {
        let c = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if c.waitForExistence(timeout: 3) && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 1.2) }
        else { print("REVIEW: could not open \(name)") }
    }

    func quickAdd(_ lines: [String], prefix: String) {
        var n = 0
        for line in lines {
            n += 1
            app.typeText(line + "\n")
            Thread.sleep(forTimeInterval: 3.0)
            snap("\(prefix)-\(n)")
        }
    }

    func test02_quickAddWork() {
        app.launch()
        dismissTour()
        openCard("Work")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 1)
        snap("02a-add-task-field")
        for t in app.textFields.allElementsBoundByIndex { print("REVIEW: tf placeholder='\(t.placeholderValue ?? "")' id='\(t.identifier)' value='\(t.value ?? "")'") }
        for t in app.textViews.allElementsBoundByIndex { print("REVIEW: tv placeholder='\(t.placeholderValue ?? "")' id='\(t.identifier)'") }
        listButtons("adding")
        quickAdd(["Board deck due next Fri",
                  "Budget review every other Tuesday",
                  "Read grant guidelines https://www.example.org/grants/2027",
                  "Retreat playlists https://open.spotify.com/playlist/37i9dQZF1DX0XUsuxWHRQd https://open.spotify.com/playlist/37i9dQZF1DWZeKCadgRdKQ"],
                 prefix: "02b-work-line")
        listButtons("after-work-lines")
        listTexts("after-work-lines")
    }

    func hideKeyboard() {
        let d = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if d.exists && d.isHittable { d.tap(); Thread.sleep(forTimeInterval: 0.8) }
    }

    func test02b_quickAddHome() {
        app.launch()
        dismissTour()
        openCard("Home")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 1)
        quickAdd(["Pay rent on the 1st every month", "Renew car insurance in 3 weeks"], prefix: "02c-home-line")
        hideKeyboard()
        snap("02d-home-card")
        listButtons("home")
        listTexts("home")
        tapButton("Close Home")
        Thread.sleep(forTimeInterval: 1)
        snap("02e-board-closed")
        listButtons("board")
        openCard("Work")
        snap("02f-work-card")
        listButtons("work")
    }

    func dumpAll(_ tag: String) {
        listButtons(tag)
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.isHittable { print("REVIEW: [\(tag)] text '\(t.label)'") }
        for t in app.textFields.allElementsBoundByIndex where t.exists { print("REVIEW: [\(tag)] tf '\(t.placeholderValue ?? "")' value='\(t.value ?? "")' id='\(t.identifier)'") }
        for t in app.switches.allElementsBoundByIndex where t.exists { print("REVIEW: [\(tag)] switch '\(t.label)' value='\(t.value ?? "")'") }
        for t in app.menuItems.allElementsBoundByIndex where t.exists { print("REVIEW: [\(tag)] menuItem '\(t.label)'") }
    }

    func test02c_fixRent() {
        app.launch()
        dismissTour()
        openCard("Home")
        // try 1: the options pill on the rent row
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opts.waitForExistence(timeout: 2) { opts.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("02g-rent-options")
        dumpAll("rent-options")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        Thread.sleep(forTimeInterval: 1)
        // try 2: long-press the name
        let name = app.staticTexts["Pay rent on the 1st every month"].firstMatch
        if name.waitForExistence(timeout: 2) { name.press(forDuration: 1.2) }
        Thread.sleep(forTimeInterval: 0.8)
        snap("02h-rent-longpress")
        dumpAll("rent-longpress")
    }

    func test02d_rentRepeat() {
        app.launch()
        dismissTour()
        openCard("Home")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opts.waitForExistence(timeout: 2) { opts.tap(); Thread.sleep(forTimeInterval: 1) }
        tapButton("Repeating")
        Thread.sleep(forTimeInterval: 0.8)
        snap("02i-rent-repeating")
        dumpAll("repeating")
        tapButton("Add a date")
        Thread.sleep(forTimeInterval: 1)
        snap("02j-rent-add-date")
        dumpAll("add-date")
    }

    func test02e_rentDate() {
        app.launch()
        dismissTour()
        openCard("Home")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opts.waitForExistence(timeout: 2) { print("REVIEW: rent options now '\(opts.label)'"); opts.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("02k-rent-options-again")
        tapButton("Add a date")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Friday, January 1")
        snap("02l-jan1-picked")
        dumpAll("jan1")
        let rep = app.buttons["Repeat"].firstMatch
        if rep.exists { rep.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("02m-repeat-menu")
        dumpAll("repeat-menu")
    }

    func test02f_rentMonthly() {
        app.launch()
        dismissTour()
        openCard("Home")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opts.waitForExistence(timeout: 2) { opts.tap(); Thread.sleep(forTimeInterval: 1) }
        tapButton("Add a date")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Friday, January 1")
        let rep = app.buttons["Repeat"].firstMatch
        if rep.exists { rep.tap(); Thread.sleep(forTimeInterval: 1) }
        tapButton("Every Month")
        Thread.sleep(forTimeInterval: 0.8)
        snap("02n-every-month-picked")
        dumpAll("monthly")
        tapButton("Set")
        Thread.sleep(forTimeInterval: 1)
        snap("02o-after-set")
        dumpAll("after-set")
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap(); Thread.sleep(forTimeInterval: 1) }
        snap("02p-rent-row")
        dumpAll("rent-row")
    }

    func test03_thisWeek() {
        app.launch()
        dismissTour()
        tapButton("Close all cards")
        snap("03a-board")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1.2)
        snap("03b-this-week")
        dumpAll("this-week")
        app.swipeUp()
        snap("03c-this-week-scrolled")
        dumpAll("this-week-scrolled")
    }

    func test03b_dayStrip() {
        app.launch()
        dismissTour()
        // tap the chevron at the end of the day strip
        let chev = app.images["Go Down"].firstMatch
        if chev.waitForExistence(timeout: 2) { chev.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("03d-strip-chevron")
        dumpAll("chevron")
        for o in app.otherElements.allElementsBoundByIndex where o.exists && !o.identifier.isEmpty { print("REVIEW: [chevron] other id='\(o.identifier)' label='\(o.label)'") }
    }

    func panelTexts(_ tag: String) {
        let panel = app.otherElements["Week panel"].firstMatch
        for t in panel.descendants(matching: .any).allElementsBoundByIndex where t.exists && !t.label.isEmpty {
            print("REVIEW: [\(tag)] \(t.elementType.rawValue) '\(t.label)' id='\(t.identifier)'")
        }
    }

    func test03c_panelTabs() {
        app.launch()
        dismissTour()
        let chev = app.images["Go Down"].firstMatch
        if chev.waitForExistence(timeout: 2) { chev.tap(); Thread.sleep(forTimeInterval: 1.2) }
        for tab in ["Goals", "One-Time", "Carry Over"] {
            tapButton(tab)
            Thread.sleep(forTimeInterval: 1)
            snap("03e-panel-\(tab)")
            panelTexts(tab)
        }
    }

    func openPanel() {
        let chev = app.images["Go Down"].firstMatch
        if chev.waitForExistence(timeout: 2) && chev.isHittable { chev.tap(); Thread.sleep(forTimeInterval: 1.2) }
        else { print("REVIEW: no Go Down chevron") }
    }

    func test03d_checkFromPanel() {
        app.launch()
        dismissTour()
        openPanel()
        tapButton("Carry Over")
        Thread.sleep(forTimeInterval: 0.8)
        let check = app.descendants(matching: .any).matching(identifier: "Check Retreat playlists").firstMatch
        if check.waitForExistence(timeout: 2) { check.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("03f-panel-checked-playlists")
        panelTexts("after-check")
        let show = app.descendants(matching: .any).matching(identifier: "Show Renew car insurance").firstMatch
        if show.waitForExistence(timeout: 2) { show.tap(); Thread.sleep(forTimeInterval: 1.5) }
        snap("03g-show-insurance")
        dumpAll("show-insurance")
        openCard("Work")
        snap("03h-work-after-panel-check")
        dumpAll("work")
    }

    func rowTexts(_ tag: String) {
        var out: [String] = []
        for t in app.staticTexts.allElementsBoundByIndex where t.exists { out.append(t.label) }
        print("REVIEW: [\(tag)] texts: " + out.joined(separator: " | "))
    }

    func test04_inbox12() {
        app.launch()
        dismissTour()
        tapButton("Close all cards", timeout: 1)
        openCard("Errands")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 0.8)
        let start = Date()
        typeLines(["Buy stamps", "Pick up dry cleaning", "Return library books", "Buy printer ink",
                   "Call plumber", "Order birthday gift", "Get batteries", "Drop off donations",
                   "Refill prescription", "Buy coffee filters", "Mail package", "Book haircut"], into: app)
        print("REVIEW: typing 12 took \(Date().timeIntervalSince(start)) s")
        snap("04a-12-typed")
        Thread.sleep(forTimeInterval: 3)
        hideKeyboard()
        snap("04b-12-added")
        rowTexts("after-12")
        listButtons("after-12")
    }

    /// A person's swipe across a row: from 85% to 15% of the screen width (or back).
    func swipeRow(_ text: String, left: Bool) {
        let t = app.staticTexts[text].firstMatch
        guard t.waitForExistence(timeout: 2) else { print("REVIEW: no row '\(text)'"); return }
        let y = t.frame.midY
        let w = app.frame.width
        let a = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: left ? w * 0.85 : w * 0.15, dy: y))
        let b = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: left ? w * 0.15 : w * 0.85, dy: y))
        a.press(forDuration: 0.05, thenDragTo: b, withVelocity: .fast, thenHoldForDuration: 0)
        Thread.sleep(forTimeInterval: 1)
    }

    func test04b_swipes() {
        app.launch()
        dismissTour()
        if !app.staticTexts["Buy stamps"].exists { openCard("Errands") }
        // try 1: swipe left, as in Todoist's list
        swipeRow("Get batteries", left: true)
        snap("04c-swipe-left-batteries")
        dumpAll("swipe-left")
        rowTexts("swipe-left")
    }

    func dragRow(_ text: String, above target: String, hold: TimeInterval = 0.8) {
        let a = app.staticTexts[text].firstMatch
        let b = app.staticTexts[target].firstMatch
        guard a.waitForExistence(timeout: 2), b.exists else { print("REVIEW: drag rows missing \(text) / \(target)"); return }
        let from = a.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let to = b.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: -0.4))
        from.press(forDuration: hold, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.6)
        Thread.sleep(forTimeInterval: 1)
    }

    func test04c_cleanup() {
        app.launch()
        dismissTour()
        if !app.staticTexts["Buy stamps"].exists { openCard("Errands") }
        var n = 0
        for name in ["Get batteries", "Buy stamps", "Mail package"] {
            n += 1
            swipeRow(name, left: true)
            let del = app.buttons.matching(identifier: "trash.fill").firstMatch
            if del.waitForExistence(timeout: 2) && del.isHittable { del.tap(); Thread.sleep(forTimeInterval: 1) }
            else { print("REVIEW: no Delete after swiping \(name)") }
            snap("04d-deleted-\(n)")
        }
        rowTexts("after-deletes")
        dumpAll("after-deletes")
        // try: swipe right, the way Todoist completes
        swipeRow("Book haircut", left: false)
        snap("04e-swipe-right-haircut")
        rowTexts("swipe-right")
        listButtons("swipe-right")
        // try: hold and drag Refill prescription to the top
        dragRow("Refill prescription", above: "Pick up dry cleaning")
        snap("04f-drag-refill-top")
        rowTexts("after-drag1")
    }

    func backToThisWeek() {
        let b = app.buttons["Back to This Week"].firstMatch
        if b.waitForExistence(timeout: 1) && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 1.2) }
    }

    func test04d_reorder() {
        app.launch()
        dismissTour()
        backToThisWeek()
        snap("04g-relaunch")
        if !app.staticTexts["Pick up dry cleaning"].exists { openCard("Errands") }
        rowTexts("before-drag")
        // try 1: hold and drag, as in Todoist
        dragRow("Refill prescription", above: "Pick up dry cleaning")
        snap("04h-drag-refill")
        rowTexts("after-drag1")
        // try 2: Edit Errands (the pencil)
        tapButton("Edit Errands")
        Thread.sleep(forTimeInterval: 1)
        snap("04i-edit-errands")
        dumpAll("edit-errands")
    }

    func test04e_editMode() {
        app.launch()
        dismissTour()
        backToThisWeek()
        if !app.staticTexts["Pick up dry cleaning"].exists { openCard("Errands") }
        // scroll the board back to the top
        let title = app.staticTexts["Errands"].firstMatch
        if !title.isHittable { app.swipeDown(); Thread.sleep(forTimeInterval: 0.8) }
        snap("04j-errands-top")
        // try 3: the Edit button at the bottom right
        let edit = app.buttons.matching(NSPredicate(format: "label == 'Edit'")).firstMatch
        if edit.exists && edit.isHittable { edit.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("04k-edit-mode-tasks")
        dumpAll("edit-mode")
        for o in app.descendants(matching: .any).matching(NSPredicate(format: "identifier CONTAINS[c] 'drag' OR label CONTAINS[c] 'reorder' OR label CONTAINS[c] 'move'")).allElementsBoundByIndex {
            print("REVIEW: [edit-mode] handle \(o.elementType.rawValue) '\(o.label)' id='\(o.identifier)'")
        }
    }

    func test04f_cardEdit() {
        app.launch()
        dismissTour()
        backToThisWeek()
        tapButton("Done Editing", timeout: 1)
        if !app.staticTexts["Pick up dry cleaning"].exists { openCard("Errands") }
        snap("04l-errands-open")
        let pencil = app.buttons["Edit Errands"].firstMatch
        if pencil.exists && !pencil.isHittable { app.swipeDown(); Thread.sleep(forTimeInterval: 0.8) }
        if pencil.exists && pencil.isHittable { pencil.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("04m-edit-errands")
        dumpAll("edit-errands")
        for o in app.descendants(matching: .any).matching(NSPredicate(format: "identifier CONTAINS[c] 'line' OR identifier CONTAINS[c] 'drag' OR label CONTAINS[c] 'reorder' OR label CONTAINS[c] 'move'")).allElementsBoundByIndex {
            print("REVIEW: [edit-errands] handle \(o.elementType.rawValue) '\(o.label)' id='\(o.identifier)' frame=\(o.frame)")
        }
    }

    func dragHandle(of text: String, above target: String) {
        let a = app.staticTexts[text].firstMatch
        let b = app.staticTexts[target].firstMatch
        guard a.exists, b.exists else { print("REVIEW: handle drag missing rows"); return }
        let x = app.frame.width * 0.867
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let from = origin.withOffset(CGVector(dx: x, dy: a.frame.midY))
        let to = origin.withOffset(CGVector(dx: x, dy: b.frame.minY - 12))
        from.press(forDuration: 0.4, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.5)
        Thread.sleep(forTimeInterval: 1)
    }

    func test04g_pinAndOrder() {
        app.launch()
        dismissTour()
        backToThisWeek()
        if !app.staticTexts["Pick up dry cleaning"].exists { openCard("Errands") }
        let pencil = app.buttons["Edit Errands"].firstMatch
        if pencil.exists && !pencil.isHittable { app.swipeDown(); Thread.sleep(forTimeInterval: 0.8) }
        if pencil.exists && pencil.isHittable { pencil.tap(); Thread.sleep(forTimeInterval: 1.2) }
        tapButton("Pin Refill prescription to the top")
        Thread.sleep(forTimeInterval: 1)
        snap("04n-pinned-refill")
        rowTexts("pin1")
        tapButton("Pin Call plumber to the top")
        Thread.sleep(forTimeInterval: 1)
        snap("04o-pinned-plumber")
        rowTexts("pin2")
        let r = app.staticTexts["Refill prescription"].firstMatch, c = app.staticTexts["Call plumber"].firstMatch
        print("REVIEW: refill y=\(r.frame.midY) plumber y=\(c.frame.midY)")
        if r.frame.midY > c.frame.midY {
            dragHandle(of: "Refill prescription", above: "Call plumber")
            snap("04p-dragged-refill-first")
            rowTexts("after-handle-drag")
            print("REVIEW: after drag refill y=\(r.frame.midY) plumber y=\(c.frame.midY)")
        }
        tapButton("Done editing Errands")
        Thread.sleep(forTimeInterval: 1)
        snap("04q-errands-done")
        rowTexts("errands-final")
        listButtons("errands-final")
    }

    func test05_duplicates() {
        app.launch()
        dismissTour()
        backToThisWeek()
        tapButton("Close Errands", timeout: 1)
        openCard("Work")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 0.8)
        app.typeText("Board deck\n")
        Thread.sleep(forTimeInterval: 1.0)
        snap("05a-board-deck-again-1s")
        Thread.sleep(forTimeInterval: 2.0)
        snap("05b-board-deck-again-3s")
        dumpAll("dup-deck")
        app.typeText("Budget review Thursday\n")
        Thread.sleep(forTimeInterval: 3.0)
        snap("05c-budget-review-thursday")
        dumpAll("dup-budget")
        hideKeyboard()
        snap("05d-work-after-dups")
        rowTexts("work-after-dups")
    }

    func lowest(_ q: XCUIElementQuery) -> XCUIElement? {
        var best: XCUIElement? = nil
        for e in q.allElementsBoundByIndex where e.exists { if best == nil || e.frame.midY > best!.frame.midY { best = e } }
        return best
    }

    func test05b_tidyAndSettings() {
        app.launch()
        dismissTour()
        backToThisWeek()
        if !app.staticTexts["Read grant guidelines"].exists { openCard("Work") }
        let dupTag = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Duplicate'")).firstMatch
        if dupTag.waitForExistence(timeout: 2) {
            print("REVIEW: duplicate tag type \(dupTag.elementType.rawValue) hittable=\(dupTag.isHittable)")
            if dupTag.isHittable { dupTag.tap(); Thread.sleep(forTimeInterval: 1) }
        }
        snap("05e-tap-duplicate-tag")
        dumpAll("dup-tag")
        // close any menu
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap() }
        // delete the lower Board deck with a swipe
        if let dup = lowest(app.staticTexts.matching(NSPredicate(format: "label == 'Board deck'"))) {
            let y = dup.frame.midY, w = app.frame.width
            let o = app.coordinate(withNormalizedOffset: .zero)
            o.withOffset(CGVector(dx: w * 0.85, dy: y)).press(forDuration: 0.05, thenDragTo: o.withOffset(CGVector(dx: w * 0.15, dy: y)), withVelocity: .fast, thenHoldForDuration: 0)
            Thread.sleep(forTimeInterval: 1)
            let del = app.buttons.matching(identifier: "trash.fill").firstMatch
            if del.waitForExistence(timeout: 2) && del.isHittable { del.tap(); Thread.sleep(forTimeInterval: 1) }
        }
        snap("05f-dup-deleted")
        rowTexts("after-dup-delete")
        listButtons("after-dup-delete")
    }

    func test06_settings() {
        app.launch()
        dismissTour()
        backToThisWeek()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        snap("06a-settings")
        dumpAll("settings")
        for c in app.cells.allElementsBoundByIndex where c.exists { print("REVIEW: [settings] cell '\(c.label)'") }
        app.swipeUp()
        snap("06b-settings-scrolled")
        dumpAll("settings2")
    }

    func test06b_sundayStart() {
        app.launch()
        dismissTour()
        backToThisWeek()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        tapButton("Sunday")
        Thread.sleep(forTimeInterval: 0.8)
        snap("06c-sunday-picked")
        dumpAll("sunday")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1.2)
        tapButton("Close all cards", timeout: 1)
        snap("06d-board-sunday-start")
        rowTexts("board-sun")
        listButtons("board-sun")
        openCard("Work")
        snap("06e-work-sunday")
        rowTexts("work-sun")
        tapButton("Close Work", timeout: 1)
        openCard("Home")
        snap("06f-home-sunday")
        rowTexts("home-sun")
        tapButton("Close Home", timeout: 1)
        openPanel()
        tapButton("Dates")
        snap("06g-panel-dates-sun")
        panelTexts("dates-sun")
        tapButton("Carry Over")
        snap("06h-panel-carry-sun")
        panelTexts("carry-sun")
        openPanel() // close it
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        snap("06i-next-week-sun")
        rowTexts("nextweek-sun")
        listButtons("nextweek-sun")
    }

    func test07_thursday() {
        launch(on: "2026-12-03")
        dismissTour()
        backToThisWeek()
        tapButton("Close all cards", timeout: 1)
        snap("07a-thursday-board")
        rowTexts("thu-board")
        openCard("Work")
        snap("07b-thursday-work")
        rowTexts("thu-work")
        // the board deck slips to Monday
        tapButton("Change date of Board deck")
        Thread.sleep(forTimeInterval: 1.2)
        snap("07c-deck-date-picker")
        dumpAll("deck-picker")
        tapButton("Monday, December 7")
        Thread.sleep(forTimeInterval: 0.6)
        snap("07d-deck-monday-picked")
        dumpAll("deck-monday")
        tapButton("Set")
        Thread.sleep(forTimeInterval: 1.2)
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap(); Thread.sleep(forTimeInterval: 1) }
        snap("07e-deck-moved")
        rowTexts("deck-moved")
        listButtons("deck-moved")
    }

    func tapTop() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.06)).tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    func test07b_skipRenameLink() {
        launch(on: "2026-12-03")
        dismissTour()
        backToThisWeek()
        if !app.staticTexts["Read grant guidelines"].exists { openCard("Work") }
        // skip: try 1, the date button of the repeating budget review
        tapButton("Change date of Budget review")
        Thread.sleep(forTimeInterval: 1.2)
        snap("07f-budget-date-picker")
        dumpAll("budget-picker")
        tapButton("Cancel")
        Thread.sleep(forTimeInterval: 0.8)
        // skip: try 2, its options pill
        let pill = app.buttons["Task options: Checkbox, Carry Over, every 2 weeks"].firstMatch
        if pill.exists && pill.isHittable { pill.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("07g-budget-options")
        dumpAll("budget-options")
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        // rename: try 1, tap the name
        let name = app.staticTexts["Read grant guidelines"].firstMatch
        if name.exists { name.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("07h-tap-grant-name")
        dumpAll("tap-name")
        hideKeyboard()
        tapTop()
        // link: hold its button for the menu (never tap it)
        let link = app.buttons.matching(identifier: "Open link Read grant guidelines").firstMatch
        if link.exists && link.isHittable { link.press(forDuration: 1.5); Thread.sleep(forTimeInterval: 1.2) }
        snap("07i-hold-link")
        dumpAll("hold-link")
        for b in app.collectionViews.buttons.allElementsBoundByIndex { print("REVIEW: [hold-link] menu button '\(b.label)'") }
    }

    func clearAndType(_ field: XCUIElement, _ text: String) {
        field.tap()
        Thread.sleep(forTimeInterval: 0.4)
        let current = (field.value as? String) ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count + 5))
        Thread.sleep(forTimeInterval: 0.3)
        field.typeText(text)
        Thread.sleep(forTimeInterval: 0.4)
    }

    func test07c_doSkipRenameLink() {
        launch(on: "2026-12-03")
        dismissTour()
        backToThisWeek()
        if !app.staticTexts["Read grant guidelines"].exists { openCard("Work") }
        // skip: try 3, hold the repeating budget review
        let budget = app.staticTexts["Budget review"].firstMatch
        if budget.exists { budget.press(forDuration: 1.2); Thread.sleep(forTimeInterval: 1) }
        snap("07j-hold-budget")
        dumpAll("hold-budget")
        tapTop()
        // workaround: move it to the next one, Dec 22
        tapButton("Change date of Budget review")
        Thread.sleep(forTimeInterval: 1.2)
        tapButton("Tuesday, December 22")
        Thread.sleep(forTimeInterval: 0.6)
        snap("07k-budget-dec22-picked")
        dumpAll("budget-dec22")
        tapButton("Set")
        Thread.sleep(forTimeInterval: 1.2)
        snap("07l-budget-moved")
        rowTexts("budget-moved")
        listButtons("budget-moved")
        // rename and change the link
        let name = app.staticTexts["Read grant guidelines"].firstMatch
        if name.exists { name.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap(); Thread.sleep(forTimeInterval: 1.2) }
        let nameField = app.textFields["Task name"].firstMatch
        if nameField.waitForExistence(timeout: 2) { clearAndType(nameField, "Read final grant guidelines") }
        let linkField = app.textFields["Task link"].firstMatch
        if linkField.exists { clearAndType(linkField, "https://www.example.org/grants/2027-final") }
        snap("07m-renamed-relinked-editing")
        dumpAll("editing")
        hideKeyboard()
        tapTop()
        snap("07n-renamed-relinked")
        rowTexts("renamed")
        listButtons("renamed")
        // look at the link again by holding (never tapping) it
        let link = app.buttons.matching(identifier: "Open link Read final grant guidelines").firstMatch
        print("REVIEW: new link button exists=\(link.exists) label='\(link.exists ? link.label : "")'")
        let nf = app.staticTexts["Read final grant guidelines"].firstMatch
        if nf.exists { nf.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("07o-check-link-field")
        for t in app.textFields.allElementsBoundByIndex where t.exists { print("REVIEW: [check] tf id='\(t.identifier)' value='\(t.value ?? "")'") }
        hideKeyboard()
        tapTop()
    }

    func test08_monday() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 2)
        snap("08a-monday-launch")
        dumpAll("mon-launch")
        for o in app.otherElements.allElementsBoundByIndex where o.exists && !o.identifier.isEmpty { print("REVIEW: [mon-launch] other id='\(o.identifier)' label='\(o.label)'") }
        app.swipeUp()
        snap("08b-monday-launch-scrolled")
        dumpAll("mon-launch2")
    }

    func sheetDump(_ tag: String) {
        var out: [String] = []
        for e in app.descendants(matching: .any).allElementsBoundByIndex where e.exists && !e.label.isEmpty && (e.elementType == .staticText || e.elementType == .button) && e.frame.minY > 380 {
            out.append("\(e.elementType == .button ? "B" : "T"):\(e.label)")
        }
        print("REVIEW: [\(tag)] " + out.joined(separator: " | "))
    }

    func test08b_lastWeekTabs() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 2)
        let sheetTitle = app.staticTexts["Last Week"].firstMatch
        print("REVIEW: Last Week sheet showing again on relaunch: \(sheetTitle.exists)")
        if !sheetTitle.exists {
            print("REVIEW: sheet not shown; look for it")
            openPanel()
            snap("08c-panel-monday")
            panelTexts("panel-mon")
            listButtons("panel-mon")
            let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'last week'")).firstMatch
            if lw.exists && lw.isHittable { lw.tap(); Thread.sleep(forTimeInterval: 1.5) }
            else { print("REVIEW: no Last Week button in panel"); return }
        }
        for tab in ["Done", "Left Behind", "Goals", "Carried Over"] {
            let b = app.buttons.matching(NSPredicate(format: "label == %@", tab)).allElementsBoundByIndex.last
            if let b = b, b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 1) }
            snap("08d-tab-\(tab.replacingOccurrences(of: " ", with: ""))")
            sheetDump(tab)
        }
        // see the rest of Carried Over
        app.staticTexts["Errands"].firstMatch.swipeUp()
        Thread.sleep(forTimeInterval: 0.8)
        snap("08e-carried-scrolled")
        sheetDump("carried-scrolled")
        app.swipeUp()
        Thread.sleep(forTimeInterval: 0.8)
        snap("08f-carried-scrolled2")
        sheetDump("carried-scrolled2")
    }

    func test09_dropAndLastWeek() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        dismissTour()
        // goal 8: drop the coffee filters from the Last Week sheet
        openPanel()
        tapButton("Last Week")
        Thread.sleep(forTimeInterval: 1.5)
        let carried = app.buttons.matching(NSPredicate(format: "label == 'Carried Over'")).allElementsBoundByIndex.last
        if let c = carried, c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
        app.swipeUp(); Thread.sleep(forTimeInterval: 0.8)
        let drop = app.buttons["Drop Buy coffee filters"].firstMatch
        if drop.exists && drop.isHittable { drop.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("REVIEW: no hittable Drop Buy coffee filters") }
        snap("09a-dropped-coffee")
        sheetDump("after-drop")
        app.swipeUp(); Thread.sleep(forTimeInterval: 0.8)
        snap("09b-carried-bottom")
        sheetDump("carried-bottom")
        tapButton("Close")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Close all cards", timeout: 1)
        snap("09c-this-week-after-drop")
        listButtons("this-week")
        // goal 9: go back to last week and check off the plumber call
        tapButton("Previous week")
        Thread.sleep(forTimeInterval: 1.5)
        snap("09d-last-week-board")
        listButtons("last-week")
        openCard("Work")
        snap("09e-last-week-work")
        rowTexts("lw-work")
        listButtons("lw-work")
        tapButton("Close Work", timeout: 1)
        openCard("Errands")
        snap("09f-last-week-errands")
        listButtons("lw-errands")
        let plumber = app.buttons["Complete Call plumber"].firstMatch
        if plumber.exists && plumber.isHittable { plumber.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("REVIEW: cannot complete Call plumber in last week") }
        snap("09g-last-week-plumber-checked")
        dumpAll("lw-checked")
        backToThisWeek()
        Thread.sleep(forTimeInterval: 1)
        if !app.staticTexts["Refill prescription"].isHittable { openCard("Errands") }
        snap("09h-this-week-errands-after")
        rowTexts("tw-errands")
        listButtons("tw-errands")
    }

    func goToDay(_ label: String, shot: String) {
        tapButton("Go to week")
        Thread.sleep(forTimeInterval: 1.2)
        snap("\(shot)-picker")
        dumpAll("\(shot)-picker")
        var day = app.buttons[label].firstMatch
        if !(day.exists && day.isHittable) { tapButton("Next month"); Thread.sleep(forTimeInterval: 0.8); day = app.buttons[label].firstMatch }
        if day.exists && day.isHittable { day.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("REVIEW: no day \(label) in picker") }
        snap("\(shot)-picked")
        dumpAll("\(shot)-picked")
        for b in ["Go", "Done", "Go to Week", "Show Week"] {
            let g = app.buttons[b].firstMatch
            if g.exists && g.isHittable { g.tap(); Thread.sleep(forTimeInterval: 1.2); break }
        }
    }

    func test10_jump() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        dismissTour()
        backToThisWeek()
        // Help, after three failed tries at checking off last week
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        app.swipeUp(); Thread.sleep(forTimeInterval: 0.6)
        tapButton("How to Use Tasquel")
        Thread.sleep(forTimeInterval: 1.5)
        snap("10h-help")
        var hits: [String] = []
        for t in app.staticTexts.allElementsBoundByIndex where t.exists {
            let l = t.label.lowercased()
            if l.contains("past") || l.contains("last week") || l.contains("view only") || l.contains("earlier week") || l.contains("previous week") { hits.append(t.label) }
        }
        print("REVIEW: [help] matches: " + hits.joined(separator: " || "))
        var heads: [String] = []
        for b in app.buttons.allElementsBoundByIndex where b.exists { heads.append(b.label) }
        print("REVIEW: [help] buttons: " + heads.joined(separator: " | "))
        // close Help and Settings
        for _ in 0..<3 {
            let d = app.buttons.matching(NSPredicate(format: "label == 'Done' OR label == 'Close' OR label == 'Back' OR label == 'Settings'")).firstMatch
            if d.exists && d.isHittable && !app.buttons["Go to week"].isHittable { d.tap(); Thread.sleep(forTimeInterval: 1) }
        }
        tapButton("Close all cards", timeout: 1)
        goToDay("Friday, January 1", shot: "10a-jan1")
        snap("10b-jan1-week")
        listButtons("jan1-week")
        openCard("Home")
        snap("10c-jan1-home")
        rowTexts("jan1-home")
        listButtons("jan1-home")
        tapButton("Close Home", timeout: 1)
        goToDay("Wednesday, December 23", shot: "10d-dec23")
        snap("10e-dec23-week")
        listButtons("dec23-week")
        openCard("Home")
        snap("10f-dec23-home")
        rowTexts("dec23-home")
        listButtons("dec23-home")
        let start = Date()
        backToThisWeek()
        print("REVIEW: back to this week took \(Date().timeIntervalSince(start)) s")
        snap("10g-back-this-week")
        listButtons("back")
    }

    func test09b_confirmDropAndCheckLastWeek() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        dismissTour()
        backToThisWeek()
        // goal 8: drop the coffee filters, and confirm this time
        openPanel()
        tapButton("Last Week")
        Thread.sleep(forTimeInterval: 1.5)
        let carried = app.buttons.matching(NSPredicate(format: "label == 'Carried Over'")).allElementsBoundByIndex.last
        if let c = carried, c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
        app.swipeUp(); Thread.sleep(forTimeInterval: 0.8)
        let drop = app.buttons["Drop Buy coffee filters"].firstMatch
        if drop.exists && drop.isHittable { drop.tap(); Thread.sleep(forTimeInterval: 1.2) }
        let confirm = app.buttons.matching(NSPredicate(format: "label == 'Drop'")).firstMatch
        if confirm.exists && confirm.isHittable { confirm.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("REVIEW: no confirm Drop") }
        snap("09i-coffee-dropped")
        sheetDump("dropped")
        tapButton("Close")
        Thread.sleep(forTimeInterval: 1)
        // goal 9: last week, check off the plumber call
        tapButton("Previous week")
        Thread.sleep(forTimeInterval: 1.5)
        if !app.buttons["Complete Call plumber"].exists { openCard("Errands") }
        // try 2: hold the circle
        let circle = app.buttons["Complete Call plumber"].firstMatch
        if circle.exists { circle.press(forDuration: 1.0); Thread.sleep(forTimeInterval: 1.2) }
        snap("09j-lw-hold-circle")
        dumpAll("lw-hold")
        tapTop()
        // try 3: the week panel in last week
        openPanel()
        snap("09k-lw-panel")
        panelTexts("lw-panel")
        tapButton("Carry Over")
        Thread.sleep(forTimeInterval: 0.8)
        let pc = app.descendants(matching: .any).matching(identifier: "Check Call plumber").firstMatch
        if pc.exists && pc.isHittable { pc.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("REVIEW: no Check Call plumber in last week's panel") }
        snap("09l-lw-panel-check")
        panelTexts("lw-panel-after")
        openPanel()
        listButtons("lw-after")
        backToThisWeek()
        if !app.buttons["Complete Refill prescription"].exists { openCard("Errands") }
        snap("09m-this-week-errands")
        rowTexts("tw-errands")
        listButtons("tw-errands")
    }

    func test10b_jumpOnly() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        dismissTour()
        backToThisWeek()
        tapButton("Close all cards", timeout: 1)
        goToDay("Friday, January 1", shot: "10a-jan1")
        snap("10b-jan1-week")
        listButtons("jan1-week")
        openCard("Home")
        snap("10c-jan1-home")
        rowTexts("jan1-home")
        listButtons("jan1-home")
        tapButton("Close Home", timeout: 1)
        goToDay("Wednesday, December 23", shot: "10d-dec23")
        snap("10e-dec23-week")
        listButtons("dec23-week")
        openCard("Home")
        snap("10f-dec23-home")
        rowTexts("dec23-home")
        listButtons("dec23-home")
        let start = Date()
        backToThisWeek()
        print("REVIEW: back to this week took \(Date().timeIntervalSince(start)) s")
        snap("10g-back-this-week")
        listButtons("back")
    }

    func goToWeekRow(_ label: String) {
        tapButton("Go to week")
        Thread.sleep(forTimeInterval: 1.2)
        let row = app.buttons[label].firstMatch
        if row.exists { if !row.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.6) }; row.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: no row \(label)") }
        tapButton("Go")
        Thread.sleep(forTimeInterval: 1.5)
    }

    func test10c_jumpWeeks() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        dismissTour()
        backToThisWeek()
        tapButton("Close Home", timeout: 1)
        tapButton("Close all cards", timeout: 1)
        goToWeekRow("Week of December 27, 2026")
        snap("10i-week-dec27")
        listButtons("dec27")
        openCard("Home")
        snap("10j-dec27-home")
        rowTexts("dec27-home")
        listButtons("dec27-home")
        openCard("Work")
        snap("10k-dec27-work")
        rowTexts("dec27-work")
        tapButton("Close all cards", timeout: 1)
        goToWeekRow("Week of December 20, 2026")
        snap("10l-week-dec20")
        openCard("Home")
        snap("10m-dec20-home")
        rowTexts("dec20-home")
        openCard("Work")
        snap("10n-dec20-work")
        rowTexts("dec20-work")
        backToThisWeek()
        snap("10o-back")
        rowTexts("back")
    }
}
