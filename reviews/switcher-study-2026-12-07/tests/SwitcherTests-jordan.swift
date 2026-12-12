import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-jordan-1207"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    /// The launch arguments, with the app's clock on `day` (yyyy-MM-dd).
    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-demoToday", day]
    }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = Self.arguments(on: "2026-12-09")
    }

    /// Launches with the app's clock on a later day (yyyy-MM-dd), once your goals say it has
    /// come. The data stays the same, as on a real phone. Never go back to an earlier day.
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

    /// Taps a system alert's button (notifications, calendar, photos, paste) if one is showing.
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
        // Skim the tour by swiping through it.
        for i in 1...7 {
            app.swipeLeft()
            snap("00-tour-\(i)")
        }
        dismissTour()
        snap("00-main")
    }

    /// The first text field or text view that can be typed in.
    func firstField() -> XCUIElement {
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 2) { return tf }
        return app.textViews.firstMatch
    }

    func test01_setUpCategories() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        snap("01a-edit")
        tapButton("Add Category")
        snap("01b-add-category-sheet")
        let f = firstField()
        if f.waitForExistence(timeout: 3) {
            f.tap()
            f.typeText("Family")
            snap("01c-typed-family")
        }
        // the sheet's add button
        let adds = app.buttons.matching(identifier: "Add Category")
        print("REVIEW: add buttons \(adds.count)")
        if adds.count > 0 { adds.element(boundBy: adds.count - 1).tap() }
        snap("01d-after-add-family")
        let f2 = firstField()
        if f2.waitForExistence(timeout: 3) {
            f2.tap()
            f2.typeText("Groceries")
            snap("01e-typed-groceries")
        }
        let adds2 = app.buttons.matching(identifier: "Add Category")
        if adds2.count > 0 { adds2.element(boundBy: adds2.count - 1).tap() }
        snap("01f-after-add-groceries")
    }

    /// Taps the hittable button with this label whose frame lies between minY and maxY.
    @discardableResult
    func tapButton(_ label: String, minY: CGFloat, maxY: CGFloat) -> Bool {
        let all = app.buttons.matching(NSPredicate(format: "label == %@", label))
        for i in 0..<all.count {
            let b = all.element(boundBy: i)
            if b.exists && b.isHittable && b.frame.minY >= minY && b.frame.minY <= maxY { b.tap(); return true }
        }
        print("REVIEW: no hittable button '\(label)' between \(minY) and \(maxY)")
        return false
    }

    /// Waits for a button with this label and taps it, hittable or not.
    @discardableResult
    func tapAny(_ label: String, timeout: TimeInterval = 4) -> Bool {
        let b = app.buttons[label].firstMatch
        if b.waitForExistence(timeout: timeout) { b.tap(); return true }
        print("REVIEW: no button '\(label)'")
        return false
    }

    func test01b_createFamilyAndGroceries() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1)
        tapAny("Add Category")
        Thread.sleep(forTimeInterval: 1)
        tapAny("Create New Category")
        snap("01g-create-new")
        let f = firstField()
        if f.waitForExistence(timeout: 3) {
            f.tap()
            f.typeText("Family")
            snap("01h-typed-family")
        }
        tapButton("Add Category", minY: 150, maxY: 770)
        snap("01i-added-family")
        let f2 = firstField()
        if f2.waitForExistence(timeout: 3) {
            f2.tap()
            f2.typeText("Groceries")
        }
        tapButton("Add Category", minY: 150, maxY: 770)
        snap("01j-added-groceries")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("01k-sheet-closed")
        if app.buttons["Done Editing"].exists { app.buttons["Done Editing"].tap() }
        snap("01l-main")
    }

    func dumpButtons(_ tag: String) {
        let all = app.buttons.allElementsBoundByIndex
        for b in all where b.exists && b.frame.minY > 100 && b.frame.minY < 790 {
            print("REVIEW: [\(tag)] button '\(b.label)' id '\(b.identifier)' \(b.frame)")
        }
    }

    func test01c_groceryList() {
        app.launch()
        dismissTour()
        snap("01m-main-with-new-cards")
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Groceries'")).firstMatch
        if card.waitForExistence(timeout: 3) { card.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("01n-groceries-open")
        dumpButtons("open")
        tapAny("Add task")
        Thread.sleep(forTimeInterval: 1)
        snap("01o-add-task-field")
        let f = firstField()
        if f.waitForExistence(timeout: 3) {
            f.typeText("Groceries: milk, eggs, bread, bananas, apples, cheese, yogurt, chicken, rice, coffee")
        }
        snap("01p-typed")
        dumpButtons("typed")
    }

    func openCard(_ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if card.waitForExistence(timeout: 3) { card.tap() } else { print("REVIEW: no card \(name)") }
        Thread.sleep(forTimeInterval: 1)
    }

    func dumpTexts(_ tag: String) {
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minY > 100 && t.frame.minY < 790 {
            print("REVIEW: [\(tag)] text '\(t.label)' value '\(t.value ?? "")' y \(Int(t.frame.minY))")
        }
    }

    func test01d_smartAddGroceries() {
        app.launch()
        dismissTour()
        openCard("Groceries")
        snap("01q-groceries-after-relaunch")
        tapAny("Add task")
        Thread.sleep(forTimeInterval: 1)
        let f = firstField()
        if f.waitForExistence(timeout: 3) {
            f.typeText("Groceries: milk, eggs, bread, bananas, apples, cheese, yogurt, chicken, rice, coffee")
        }
        tapAny("Smart Add")
        Thread.sleep(forTimeInterval: 4)
        snap("01r-smart-added")
        dumpTexts("smart")
        dumpButtons("smart")
    }

    func smartAdd(_ text: String, shot: String) {
        let f = firstField()
        if f.waitForExistence(timeout: 3) {
            if !(f.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { f.tap() }
            f.typeText(text)
        } else { print("REVIEW: no field for \(text)") }
        tapAny("Smart Add")
        Thread.sleep(forTimeInterval: 4)
        snap(shot)
        dumpTexts(shot)
    }

    func test02_timedTasks() {
        app.launch()
        dismissTour()
        if app.buttons["Close Groceries"].exists { app.buttons["Close Groceries"].tap() }
        openCard("Family")
        tapAny("Add task")
        Thread.sleep(forTimeInterval: 1)
        smartAdd("Dentist Thursday 3 PM", shot: "02a-dentist")
        smartAdd("Ava's piano every Tuesday 4:30pm", shot: "02b-piano")
        smartAdd("Trash out every Sunday 8pm", shot: "02c-trash")
        tapAny("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("02d-family-card")
        dumpTexts("family")
        dumpButtons("family")
        if app.buttons["Close Family"].exists { app.buttons["Close Family"].tap() }
        openCard("Errands")
        tapAny("Add task")
        Thread.sleep(forTimeInterval: 1)
        smartAdd("Pick up Ava's birthday cake Dec 23 at 5pm", shot: "02e-cake")
        tapAny("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("02f-errands-card")
        dumpButtons("errands")
    }

    func dismissKeyboard() {
        let d = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if d.exists { d.tap(); Thread.sleep(forTimeInterval: 1) }
    }

    func test02g_trashAndDentistAlert() {
        app.launch()
        dismissTour()
        snap("02g-relaunch")
        openCard("Family")
        tapAny("Add task")
        Thread.sleep(forTimeInterval: 1)
        smartAdd("Trash out every Sunday 8pm", shot: "02h-trash")
        dismissKeyboard()
        snap("02i-family")
        dumpButtons("family")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'"))
        print("REVIEW: options buttons \(opts.count)")
        // Dentist's options: the one on the Dentist row
        let dentist = app.staticTexts["Dentist"]
        var tapped = false
        for i in 0..<opts.count {
            let o = opts.element(boundBy: i)
            if dentist.exists && abs(o.frame.midY - dentist.frame.midY) < 25 { o.tap(); tapped = true; break }
        }
        if !tapped { print("REVIEW: no dentist options") }
        Thread.sleep(forTimeInterval: 1.5)
        snap("02j-dentist-options")
        dumpButtons("opts")
        dumpTexts("opts")
    }

    /// Taps the button whose label begins with `prefix` on the same row as the text `rowText`.
    @discardableResult
    func tapOnRow(_ prefix: String, row rowText: String) -> Bool {
        let t = app.staticTexts[rowText].firstMatch
        guard t.waitForExistence(timeout: 3) else { print("REVIEW: no row \(rowText)"); return false }
        let bs = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix))
        for i in 0..<bs.count {
            let b = bs.element(boundBy: i)
            if abs(b.frame.midY - t.frame.midY) < 25 { b.tap(); return true }
        }
        print("REVIEW: no '\(prefix)' on row \(rowText)")
        return false
    }

    /// Taps a button in the popover whose label begins with `prefix`.
    @discardableResult
    func tapPop(_ prefix: String) -> Bool {
        let b = app.popovers.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
        if b.waitForExistence(timeout: 4) { b.tap(); return true }
        print("REVIEW: no popover button \(prefix)")
        return false
    }

    func dumpPopover(_ tag: String) {
        let pop = app.popovers.firstMatch
        guard pop.exists else { print("REVIEW: [\(tag)] no popover"); return }
        for b in pop.buttons.allElementsBoundByIndex { print("REVIEW: [\(tag)] pbutton '\(b.label)' value '\(b.value ?? "")' sel \(b.isSelected)") }
        for t in pop.staticTexts.allElementsBoundByIndex { print("REVIEW: [\(tag)] ptext '\(t.label)'") }
    }

    func test02k_dentistAlertAt2() {
        app.launch()
        dismissTour()
        openCard("Family")
        tapOnRow("Task options", row: "Dentist")
        Thread.sleep(forTimeInterval: 1.5)
        tapPop("Time")
        Thread.sleep(forTimeInterval: 1.5)
        snap("02k-time-page")
        dumpPopover("time")
    }

    func test02l_setAlertAndCakeDate() {
        app.launch()
        dismissTour()
        openCard("Family")
        tapOnRow("Task options", row: "Dentist")
        Thread.sleep(forTimeInterval: 1.5)
        tapPop("Time")
        Thread.sleep(forTimeInterval: 1.5)
        tapPop("Alert")
        Thread.sleep(forTimeInterval: 1.5)
        snap("02l-alert-menu")
        let items = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'before' OR label CONTAINS[c] 'hour' OR label CONTAINS[c] 'time' OR label CONTAINS[c] 'None'"))
        for i in 0..<items.count { print("REVIEW: menu '\(items.element(boundBy: i).label)'") }
        let hour = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'hour'")).firstMatch
        if hour.exists { hour.tap() } else { print("REVIEW: no hour item") }
        Thread.sleep(forTimeInterval: 1)
        snap("02m-alert-picked")
        dumpPopover("picked")
        tapPop("Set")
        Thread.sleep(forTimeInterval: 1)
        snap("02n-after-set")
        dumpPopover("afterset")
        tapPop("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("02o-dentist-row")
        dumpButtons("dentist")
        dumpTexts("dentist")
        // Next week: the piano and the cake
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        snap("02p-next-week")
        openCard("Errands")
        snap("02q-next-week-errands")
        tapAny("Set date to Wednesday, December 23")
        Thread.sleep(forTimeInterval: 2)
        snap("02r-cake-set-date")
        dumpTexts("cake")
        dumpButtons("cake")
    }

    func dumpAllTexts(_ tag: String, matching words: [String]) {
        for t in app.staticTexts.allElementsBoundByIndex where t.exists {
            let l = t.label.lowercased()
            if words.isEmpty || words.contains(where: { l.contains($0) }) { print("REVIEW: [\(tag)] '\(t.label)'") }
        }
    }

    func test03_alertsInSettingsAndHelp() {
        app.launch()
        dismissTour()
        tapAny("Settings")
        Thread.sleep(forTimeInterval: 1.5)
        snap("03a-settings")
        dumpAllTexts("set0", matching: [])
        for i in 1...4 {
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.8)
            snap("03b-settings-\(i)")
            dumpAllTexts("set\(i)", matching: [])
        }
        for b in app.buttons.allElementsBoundByIndex where b.exists { print("REVIEW: [setb] '\(b.label)'") }
    }

    func openHelp() {
        tapAny("Settings")
        Thread.sleep(forTimeInterval: 1.5)
        for _ in 0..<3 {
            if app.buttons["How to Use Tasquel"].exists && app.buttons["How to Use Tasquel"].isHittable { break }
            app.swipeUp(); Thread.sleep(forTimeInterval: 0.6)
        }
        tapAny("How to Use Tasquel")
        Thread.sleep(forTimeInterval: 1.5)
    }

    func test03b_help() {
        app.launch()
        dismissTour()
        openHelp()
        snap("03c-help")
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.frame.minY < 250 { print("REVIEW: [helpb] '\(b.label)' \(b.frame)") }
        let words = ["alert", "snooze", "notif", "mark done", "remind", "lock", "time", "later", "1 hour", "tomorrow"]
        for tab in ["Q&A", "Tasks", "Dates"] {
            tapAny(tab)
            Thread.sleep(forTimeInterval: 1.2)
            snap("03d-help-\(tab == "Q&A" ? "qa" : tab.lowercased())")
            for i in 0..<6 {
                dumpAllTexts("help-\(tab)", matching: words)
                app.swipeUp(); Thread.sleep(forTimeInterval: 0.6)
                if i == 2 { snap("03e-help-\(tab == "Q&A" ? "qa" : tab.lowercased())-scrolled") }
            }
        }
    }

    let groceries = ["milk", "eggs", "bread", "bananas", "apples", "cheese", "yogurt", "chicken", "rice", "coffee"]

    /// Prints the grocery items top to bottom, with their checkbox's label.
    func printGroceryOrder(_ tag: String) {
        var rows: [(CGFloat, String)] = []
        for g in groceries {
            let t = app.staticTexts[g].firstMatch
            guard t.exists else { rows.append((9999, "\(g)(missing)")); continue }
            var state = "?"
            let bs = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@ OR label == %@", " \(g)", "Mark \(g) incomplete"))
            for i in 0..<bs.count {
                let b = bs.element(boundBy: i)
                if abs(b.frame.midY - t.frame.midY) < 20 { state = b.label; break }
            }
            rows.append((t.frame.minY, "\(g) [\(state)] v=\(t.value ?? "")"))
        }
        let line = rows.sorted { $0.0 < $1.0 }.map { "\(Int($0.0)): \($0.1)" }.joined(separator: " | ")
        print("REVIEW: [\(tag)] ORDER \(line)")
    }

    /// Taps the checkbox on the row of the item `name`.
    func tickItem(_ name: String) {
        let t = app.staticTexts[name].firstMatch
        guard t.waitForExistence(timeout: 3) else { print("REVIEW: no item \(name)"); return }
        if !t.isHittable || t.frame.midY > 760 || t.frame.midY < 150 {
            // bring it into view
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            let dy: CGFloat = t.frame.midY > 450 ? -250 : 250
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: dy)))
            Thread.sleep(forTimeInterval: 0.8)
        }
        let bs = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@ OR label == %@", " \(name)", "Mark \(name) incomplete"))
        for i in 0..<bs.count {
            let b = bs.element(boundBy: i)
            if abs(b.frame.midY - t.frame.midY) < 20 && b.frame.minX < 120 { print("REVIEW: tapping '\(b.label)'"); b.tap(); return }
        }
        print("REVIEW: no checkbox for \(name)")
    }

    func test04_saturdayGroceryRun() {
        launch(on: "2026-12-12")
        dismissTour()
        Thread.sleep(forTimeInterval: 1)
        snap("04a-saturday-main")
        openCard("Groceries")
        snap("04b-groceries-open")
        printGroceryOrder("start")
        var n = 0
        for item in ["bananas", "apples", "bread", "milk", "cheese", "cheese", "cheese", "eggs"] {
            n += 1
            tickItem(item)
            Thread.sleep(forTimeInterval: 0.6)
            printGroceryOrder("after \(n) \(item)")
            snap(String(format: "04c-%02d-%@", n, item))
        }
        tapAny("Close Groceries")
        Thread.sleep(forTimeInterval: 2)
        snap("04d-groceries-closed")
        openCard("Groceries")
        Thread.sleep(forTimeInterval: 1)
        snap("04e-groceries-reopened")
        printGroceryOrder("reopened")
        dumpTexts("reopened")
        dumpButtons("reopened")
    }

    func test04b_cheeseMistake() {
        launch(on: "2026-12-12")
        dismissTour()
        openCard("Groceries")
        snap("04f-groceries-folded")
        tapAny("Expand list")
        Thread.sleep(forTimeInterval: 1)
        snap("04g-groceries-expanded")
        printGroceryOrder("expanded")
        tickItem("cheese")
        Thread.sleep(forTimeInterval: 0.6)
        printGroceryOrder("cheese untick")
        snap("04h-cheese-unticked")
        tickItem("cheese")
        Thread.sleep(forTimeInterval: 0.6)
        printGroceryOrder("cheese retick")
        snap("04i-cheese-reticked")
        tapAny("Close Groceries")
        Thread.sleep(forTimeInterval: 2)
        openCard("Groceries")
        Thread.sleep(forTimeInterval: 1)
        snap("04j-reopened-again")
        dumpTexts("reopen2")
    }

    func expandIfFolded() {
        let e = app.buttons["Expand list"].firstMatch
        if e.waitForExistence(timeout: 1.5) { e.tap(); Thread.sleep(forTimeInterval: 1) }
    }

    /// The Groceries list's name text (the task row, not the card title).
    func groceriesListRow() -> XCUIElement {
        let all = app.staticTexts.matching(NSPredicate(format: "label == 'Groceries'"))
        var best: XCUIElement? = nil
        for i in 0..<all.count {
            let t = all.element(boundBy: i)
            if t.frame.minX < 80 && (best == nil || t.frame.minY > best!.frame.minY) { best = t }
        }
        return best ?? all.firstMatch
    }

    func test05_readyForNextWeek() {
        launch(on: "2026-12-12")
        dismissTour()
        openCard("Groceries")
        expandIfFolded()
        snap("05a-this-week-list")
        printGroceryOrder("this week before")
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        snap("05b-next-week")
        if !app.buttons["Close Groceries"].exists { openCard("Groceries") }
        expandIfFolded()
        snap("05c-next-week-groceries-before")
        printGroceryOrder("next week before")
        dumpTexts("nextweek")
        tapAny("Previous week")
        Thread.sleep(forTimeInterval: 1.5)
        expandIfFolded()
        // Look in the list's options first
        tapOnRow("Task options", row: "Groceries")
        Thread.sleep(forTimeInterval: 1.2)
        snap("05d-list-options")
        dumpPopover("listopts")
        tapPop("Done")
        Thread.sleep(forTimeInterval: 1)
        // Then a swipe right on the list's line
        let row = groceriesListRow()
        print("REVIEW: list row at \(row.frame)")
        let st = row.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5))
        st.press(forDuration: 0.05, thenDragTo: st.withOffset(CGVector(dx: 180, dy: 0)))
        Thread.sleep(forTimeInterval: 1)
        snap("05e-swiped-right")
        dumpButtons("swiped")
        let un = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'uncheck'")).firstMatch
        if un.exists { print("REVIEW: found '\(un.label)'"); un.tap() } else { print("REVIEW: no uncheck button") }
        Thread.sleep(forTimeInterval: 1)
        snap("05f-after-uncheck-all")
        printGroceryOrder("this week after")
        dumpTexts("after")
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        expandIfFolded()
        snap("05g-next-week-groceries-after")
        printGroceryOrder("next week after")
    }

    func test06_makeGroceriesRepeat() {
        launch(on: "2026-12-12")
        dismissTour()
        openCard("Groceries")
        expandIfFolded()
        let o = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options: List'")).firstMatch
        if o.waitForExistence(timeout: 3) { o.tap() } else { print("REVIEW: no list options") }
        Thread.sleep(forTimeInterval: 1.2)
        snap("06a-list-options")
        dumpPopover("listopts")
        tapPop("Repeating")
        Thread.sleep(forTimeInterval: 1)
        snap("06b-repeating-picked")
        dumpPopover("picked")
        tapPop("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("06c-this-week-after")
        printGroceryOrder("this week")
        dumpButtons("thisweek")
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        expandIfFolded()
        snap("06d-next-week")
        printGroceryOrder("next week")
        dumpTexts("nextweek")
        dumpButtons("nextweek")
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        expandIfFolded()
        snap("06e-week-after")
        printGroceryOrder("week after next")
    }

    func test06b_checksKept() {
        launch(on: "2026-12-12")
        dismissTour()
        openCard("Groceries")
        expandIfFolded()
        tickItem("coffee")
        Thread.sleep(forTimeInterval: 0.8)
        printGroceryOrder("this week coffee ticked")
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        expandIfFolded()
        snap("06f-next-week-after-coffee")
        printGroceryOrder("next week coffee ticked")
        tapAny("Previous week")
        Thread.sleep(forTimeInterval: 1.5)
        expandIfFolded()
        tickItem("coffee")
        Thread.sleep(forTimeInterval: 0.8)
        printGroceryOrder("this week coffee unticked")
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        expandIfFolded()
        snap("06g-next-week-after-untick")
        printGroceryOrder("next week coffee unticked")
    }

    func test07_monday() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 2)
        snap("07a-monday-open")
        dumpAllTexts("open", matching: [])
        for b in app.buttons.allElementsBoundByIndex where b.exists { print("REVIEW: [openb] '\(b.label)' \(b.frame)") }
        for g in ["Left Behind", "Left", "Carried Over", "Carried", "Done"] {
            let b = app.buttons[g].firstMatch
            if b.exists && b.isHittable {
                b.tap(); Thread.sleep(forTimeInterval: 1)
                snap("07b-rollup-\(g.replacingOccurrences(of: " ", with: "-"))")
                dumpAllTexts("rollup-\(g)", matching: [])
            }
        }
    }

    func test07b_mondayCards() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 2)
        if app.buttons["Close"].exists { app.buttons["Close"].tap(); Thread.sleep(forTimeInterval: 1) }
        snap("07c-monday-main")
        openCard("Family")
        snap("07d-monday-family")
        dumpTexts("family")
        openCard("Groceries")
        expandIfFolded()
        snap("07e-monday-groceries")
        printGroceryOrder("monday")
        tapAny("Previous week")
        Thread.sleep(forTimeInterval: 1.5)
        snap("07f-last-week")
        dumpTexts("lastweek")
        dumpButtons("lastweek")
    }

    func rowDump(_ tag: String, _ words: [String]) {
        // all texts on rows that contain any of words, and images/buttons on same line
        for t in app.staticTexts.allElementsBoundByIndex where t.exists {
            if words.contains(where: { t.label.contains($0) }) {
                print("REVIEW: [\(tag)] row '\(t.label)' value '\(t.value ?? "")' y \(Int(t.frame.minY))")
                for b in app.buttons.allElementsBoundByIndex where b.exists && abs(b.frame.midY - t.frame.midY) < 40 {
                    print("REVIEW: [\(tag)]    btn '\(b.label)' value '\(b.value ?? "")'")
                }
                for o in app.staticTexts.allElementsBoundByIndex where o.exists && o.frame.minY > t.frame.minY && o.frame.minY < t.frame.maxY + 30 && o.label != t.label {
                    print("REVIEW: [\(tag)]    txt '\(o.label)'")
                }
            }
        }
    }

    func toggleTimeAlerts(_ shot: String) {
        tapAny("Settings")
        Thread.sleep(forTimeInterval: 1.5)
        let sw = app.switches["Time Alerts"].firstMatch
        if !sw.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.8) }
        if sw.waitForExistence(timeout: 3) {
            print("REVIEW: Time Alerts was \(sw.value ?? "")")
            sw.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
            Thread.sleep(forTimeInterval: 1)
            print("REVIEW: Time Alerts now \(sw.value ?? "")")
        } else { print("REVIEW: no Time Alerts switch") }
        snap(shot)
        dumpAllTexts(shot, matching: ["alert", "notif", "remind"])
        let done = app.buttons.matching(identifier: "checkmark").firstMatch
        if done.exists { done.tap() } else { tapAny("Done") }
        Thread.sleep(forTimeInterval: 1.2)
    }

    func test08_moveCakeAndAlerts() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1.5)
        if app.buttons["Close"].exists { app.buttons["Close"].tap(); Thread.sleep(forTimeInterval: 1) }
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        openCard("Errands")
        snap("08a-dec21-errands")
        rowDump("before", ["cake"])
        tapOnRow("Task options", row: "Pick up Ava's birthday cake")
        Thread.sleep(forTimeInterval: 1.2)
        snap("08b-cake-options")
        dumpPopover("cakeopts")
        tapPop("Move")
        Thread.sleep(forTimeInterval: 1.2)
        snap("08c-move-picker")
        for b in app.buttons.allElementsBoundByIndex where b.exists { print("REVIEW: [picker] '\(b.label)' \(b.frame)") }
        dumpAllTexts("picker", matching: [])
        let fam = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Family'")).firstMatch
        if fam.exists { fam.tap() } else { print("REVIEW: no Family choice") }
        Thread.sleep(forTimeInterval: 1.5)
        snap("08d-after-move")
        dumpTexts("aftermove")
        if !app.buttons["Close Family"].exists { openCard("Family") }
        Thread.sleep(forTimeInterval: 1)
        snap("08e-family-with-cake")
        rowDump("family", ["cake", "piano", "Trash"])
        toggleTimeAlerts("08f-alerts-off-settings")
        snap("08g-family-alerts-off")
        rowDump("off", ["cake", "piano", "Trash"])
        toggleTimeAlerts("08h-alerts-on-settings")
        snap("08i-family-alerts-on")
        rowDump("on", ["cake", "piano"])
    }

    func test08b_alertsOffOn() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1.5)
        if app.buttons["Close"].exists { app.buttons["Close"].tap(); Thread.sleep(forTimeInterval: 1) }
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        if !app.buttons["Close Family"].exists { openCard("Family") }
        snap("08j-family-before-toggle")
        toggleTimeAlerts("08k-alerts-off-settings")
        snap("08l-family-alerts-off")
        rowDump("off", ["cake", "piano"])
        // look at the cake's time in its options while alerts are off
        tapOnRow("Task options", row: "Pick up Ava's birthday cake")
        Thread.sleep(forTimeInterval: 1.2)
        snap("08m-cake-options-alerts-off")
        dumpPopover("cakeoff")
        tapPop("Done")
        Thread.sleep(forTimeInterval: 1)
        toggleTimeAlerts("08n-alerts-on-settings")
        snap("08o-family-alerts-on")
        rowDump("on", ["cake", "piano"])
    }

    func test09_christmasEve() {
        launch(on: "2026-12-24")
        Thread.sleep(forTimeInterval: 2)
        snap("09a-christmas-eve-open")
        dumpAllTexts("open", matching: [])
        for g in ["Left Behind", "Carried Over", "Goals", "Done"] {
            let b = app.buttons[g].firstMatch
            if b.exists && b.isHittable {
                b.tap(); Thread.sleep(forTimeInterval: 1)
                snap("09b-rollup-\(g.replacingOccurrences(of: " ", with: "-"))")
                dumpAllTexts("rollup-\(g)", matching: [])
            }
        }
        if app.buttons["Close"].exists { app.buttons["Close"].tap(); Thread.sleep(forTimeInterval: 1) }
        snap("09c-main")
        openCard("Family")
        snap("09d-family")
        rowDump("family", ["cake", "piano", "Trash"])
        // next week first: is the piano there?
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        if !app.buttons["Close Family"].exists { openCard("Family") }
        snap("09e-next-week-before-skip")
        rowDump("nextbefore", ["piano"])
        tapAny("Previous week")
        Thread.sleep(forTimeInterval: 1.5)
        // try a long press on the piano's name, looking for skip
        let piano = app.staticTexts["Ava's piano"].firstMatch
        if piano.waitForExistence(timeout: 3) {
            piano.press(forDuration: 1.2)
            Thread.sleep(forTimeInterval: 1)
            snap("09f-piano-long-press")
            for b in app.buttons.allElementsBoundByIndex where b.exists && b.frame.minY > 100 && b.frame.minY < 780 && !b.label.hasPrefix("Open ") { print("REVIEW: [lp] '\(b.label)'") }
            // whatever that did, get out of it
            if app.keyboards.count > 0 { dismissKeyboard() }
        }
    }

    func test09b_skipPiano() {
        launch(on: "2026-12-24")
        Thread.sleep(forTimeInterval: 1.5)
        if app.buttons["Close"].exists { app.buttons["Close"].tap(); Thread.sleep(forTimeInterval: 1) }
        openCard("Family")
        // options first: is there a Skip?
        tapOnRow("Task options", row: "Ava's piano")
        Thread.sleep(forTimeInterval: 1.2)
        snap("09g-piano-options")
        dumpPopover("pianoopts")
        tapPop("Repeat")
        Thread.sleep(forTimeInterval: 1)
        snap("09h-piano-repeat-menu")
        for b in app.buttons.allElementsBoundByIndex where b.exists && (b.label.contains("Week") || b.label.contains("Off") || b.label.contains("Skip")) { print("REVIEW: [repeatmenu] '\(b.label)'") }
        // close the menu without choosing
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap()
        Thread.sleep(forTimeInterval: 1)
        if app.popovers.count > 0 { tapPop("Done"); Thread.sleep(forTimeInterval: 1) }
        snap("09i-after-options")
        // swipe left on the piano's line for the trash
        let piano = app.staticTexts["Ava's piano"].firstMatch
        if piano.waitForExistence(timeout: 3) {
            let st = piano.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5))
            st.press(forDuration: 0.05, thenDragTo: st.withOffset(CGVector(dx: -170, dy: 0)))
            Thread.sleep(forTimeInterval: 1)
            snap("09j-piano-swiped-left")
            for b in app.buttons.allElementsBoundByIndex where b.exists && b.label.contains("Delete") { print("REVIEW: [del] '\(b.label)' \(b.frame)") }
            let del = app.buttons["Delete Ava's piano"].firstMatch
            if del.exists { del.tap() } else { print("REVIEW: no delete for piano") }
            Thread.sleep(forTimeInterval: 0.8)
            snap("09k-piano-deleted")
            dumpAllTexts("deleted", matching: ["Deleted", "Undo", "piano"])
        }
        Thread.sleep(forTimeInterval: 5)
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        if !app.buttons["Close Family"].exists { openCard("Family") }
        snap("09l-next-week-after-skip")
        rowDump("nextafter", ["piano", "Trash", "cake"])
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        if !app.buttons["Close Family"].exists { openCard("Family") }
        snap("09m-week-after-next")
        rowDump("after2", ["piano", "Trash"])
    }

    func test09c_readdPiano() {
        launch(on: "2026-12-24")
        Thread.sleep(forTimeInterval: 1.5)
        if app.buttons["Close"].exists { app.buttons["Close"].tap(); Thread.sleep(forTimeInterval: 1) }
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        if !app.buttons["Close Family"].exists { openCard("Family") }
        tapAny("Add task")
        Thread.sleep(forTimeInterval: 1)
        smartAdd("Ava's piano every Tuesday 4:30pm", shot: "09n-readd-piano")
        dismissKeyboard()
        snap("09o-next-week-piano-back")
        rowDump("readd", ["piano", "Trash"])
        tapAny("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        if !app.buttons["Close Family"].exists { openCard("Family") }
        snap("09p-jan4-week")
        rowDump("jan4", ["piano", "Trash"])
    }

    func openDropDown() {
        let strip = app.buttons["Week days"].firstMatch
        if strip.waitForExistence(timeout: 3) { strip.tap() } else { print("REVIEW: no day strip") }
        Thread.sleep(forTimeInterval: 1.2)
    }

    func test10_search() {
        launch(on: "2026-12-24")
        Thread.sleep(forTimeInterval: 1.5)
        if app.buttons["Close"].exists { app.buttons["Close"].tap(); Thread.sleep(forTimeInterval: 1) }
        openDropDown()
        snap("10a-drop-down")
        dumpAllTexts("dd", matching: [])
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.frame.minY > 90 && b.frame.minY < 780 && !b.label.hasPrefix("Open ") { print("REVIEW: [ddb] '\(b.label)' id '\(b.identifier)' \(b.frame)") }
        let mag = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'search' OR identifier CONTAINS 'magnifyingglass'")).firstMatch
        if mag.exists { mag.tap() } else { print("REVIEW: no search button") }
        Thread.sleep(forTimeInterval: 1.2)
        snap("10b-search-open")
        let f = app.searchFields.firstMatch.exists ? app.searchFields.firstMatch : firstField()
        if f.waitForExistence(timeout: 3) { f.typeText("piano") }
        Thread.sleep(forTimeInterval: 1.5)
        snap("10c-search-piano")
        dumpAllTexts("piano", matching: [])
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.label.lowercased().contains("piano") { print("REVIEW: [pianob] '\(b.label)' value '\(b.value ?? "")' \(b.frame)") }
        let r = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'piano'")).firstMatch
        if r.exists { r.tap() } else { print("REVIEW: no piano result button") }
        Thread.sleep(forTimeInterval: 2)
        snap("10d-piano-tapped")
        dumpAllTexts("pianotap", matching: ["Week of", "piano"])
    }

    func searchFor(_ word: String, shot: String) {
        openDropDown()
        let mag = app.buttons["Search"].firstMatch
        if mag.waitForExistence(timeout: 2) { mag.tap() } else { print("REVIEW: no search button") }
        Thread.sleep(forTimeInterval: 1.2)
        let f = app.searchFields.firstMatch.exists ? app.searchFields.firstMatch : firstField()
        if f.waitForExistence(timeout: 3) { f.typeText(word) }
        Thread.sleep(forTimeInterval: 1.5)
        snap(shot)
        dumpAllTexts(shot, matching: [])
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.label.lowercased().contains(word) { print("REVIEW: [\(shot)] result '\(b.label)' value '\(b.value ?? "")'") }
    }

    func test10b_searchCakeAndPianoTap() {
        launch(on: "2026-12-24")
        Thread.sleep(forTimeInterval: 1.5)
        if app.buttons["Close"].exists { app.buttons["Close"].tap(); Thread.sleep(forTimeInterval: 1) }
        searchFor("cake", shot: "10e-search-cake")
        let r = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'cake'")).firstMatch
        if r.exists { r.tap() }
        Thread.sleep(forTimeInterval: 3)
        snap("10f-cake-tapped")
        print("REVIEW: after cake tap, Family open: \(app.buttons["Close Family"].exists)")
        dumpAllTexts("caketap", matching: ["Week of", "cake"])
        searchFor("piano", shot: "10g-search-piano-again")
        let rs = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'piano'"))
        if rs.count > 1 { rs.element(boundBy: 1).tap() } else if rs.count == 1 { rs.element(boundBy: 0).tap() }
        Thread.sleep(forTimeInterval: 3)
        snap("10h-piano-last-week-tapped")
        print("REVIEW: after piano tap, Family open: \(app.buttons["Close Family"].exists)")
        dumpAllTexts("pianotap2", matching: ["Week of", "piano"])
        // and the next-week one again
        tapAny("This Week")
        Thread.sleep(forTimeInterval: 1.5)
        searchFor("piano", shot: "10i-search-piano-3")
        let r3 = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'piano'")).firstMatch
        if r3.exists { r3.tap() }
        Thread.sleep(forTimeInterval: 4)
        snap("10j-piano-next-week-tapped")
        print("REVIEW: after piano next-week tap, Family open: \(app.buttons["Close Family"].exists)")
    }

    func test10c_searchOtherWeekOpensCard() {
        launch(on: "2026-12-24")
        Thread.sleep(forTimeInterval: 1.5)
        if app.buttons["Close"].exists { app.buttons["Close"].tap(); Thread.sleep(forTimeInterval: 1) }
        print("REVIEW: before, Family open: \(app.buttons["Close Family"].exists)")
        searchFor("piano", shot: "10k-search-piano-fresh")
        let r = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'piano'")).firstMatch
        print("REVIEW: tapping result value '\(r.value ?? "")'")
        if r.exists { r.tap() }
        Thread.sleep(forTimeInterval: 2)
        snap("10l-piano-next-week-fresh-2s")
        Thread.sleep(forTimeInterval: 3)
        snap("10m-piano-next-week-fresh-5s")
        print("REVIEW: after, Family open: \(app.buttons["Close Family"].exists)")
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.label.contains("Family") { print("REVIEW: [fam] '\(b.label)'") }
    }

    func test11_lastDayLook() {
        launch(on: "2026-12-24")
        Thread.sleep(forTimeInterval: 1.5)
        if app.buttons["Close"].exists { app.buttons["Close"].tap(); Thread.sleep(forTimeInterval: 1) }
        tapAny("Open all cards")
        Thread.sleep(forTimeInterval: 1.5)
        snap("11a-all-open")
        app.swipeUp(); Thread.sleep(forTimeInterval: 1)
        snap("11b-all-open-scrolled")
        app.swipeUp(); Thread.sleep(forTimeInterval: 1)
        snap("11c-all-open-scrolled-2")
        openDropDown()
        tapAny("Later")
        Thread.sleep(forTimeInterval: 1)
        snap("11d-dropdown-later")
        dumpAllTexts("later", matching: [])
    }
}
