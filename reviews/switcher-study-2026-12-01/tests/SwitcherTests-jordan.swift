import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-jordan-1201"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    /// The launch arguments, with the app's clock on `day` (yyyy-MM-dd).
    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-demoToday", day]
    }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = Self.arguments(on: "2027-01-13")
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

    /// Waits until the element is hittable (polls), then taps. Returns whether it tapped.
    @discardableResult
    func tapWhenReady(_ e: XCUIElement, timeout: TimeInterval = 6, name: String = "") -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if e.exists && e.isHittable { e.tap(); return true }
            Thread.sleep(forTimeInterval: 0.3)
        }
        if e.exists {
            print("REVIEW: not hittable '\(name.isEmpty ? e.description : name)' frame \(e.frame) - coordinate tap")
            e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            return true
        }
        print("REVIEW: missing '\(name.isEmpty ? e.description : name)'")
        return false
    }

    @discardableResult
    func tapB(_ label: String, timeout: TimeInterval = 6) -> Bool {
        tapWhenReady(app.buttons[label].firstMatch, timeout: timeout, name: label)
    }

    func dumpButtons(_ tag: String) {
        for b in app.buttons.allElementsBoundByIndex { print("REVIEW: \(tag) button '\(b.label)' id '\(b.identifier)' y=\(Int(b.frame.minY))") }
    }

    /// Short drags from the middle until the element sits in the middle band of the screen.
    func scrollTo(_ e: XCUIElement, maxSwipes: Int = 8) {
        let h = app.windows.firstMatch.frame.height
        var n = 0
        while n < maxSwipes {
            if e.exists {
                let y = e.frame.midY
                if y > h * 0.22 && y < h * 0.75 && e.isHittable { return }
                let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
                let dy: CGFloat = y > h * 0.75 ? -0.3 : 0.3
                start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6 + dy)))
            } else {
                let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
                start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
            }
            Thread.sleep(forTimeInterval: 0.4)
            n += 1
        }
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
        // Skim the tour: swipe through it.
        for i in 1...8 {
            if app.buttons["Let's Go!"].exists && app.buttons["Let's Go!"].isHittable { break }
            app.swipeLeft()
            snap("00-tour-\(i)")
        }
        dismissTour()
        snap("00b-after-first-look")
    }

    func test01a_lookAtEdit() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        snap("01a-edit-mode")
    }

    func test01b_addFamily() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        tapButton("Add Category")
        snap("01b-add-category-sheet")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 3) {
            field.tap()
            field.typeText("Family")
            snap("01b-family-typed")
        } else { print("REVIEW: no text field in add category") }
        for b in app.buttons.allElementsBoundByIndex { print("REVIEW: button '\(b.label)' id '\(b.identifier)'") }
    }

    func test01c_createFamily() {
        app.launch()
        dismissTour()
        tapB("Edit")
        Thread.sleep(forTimeInterval: 1.0)
        snap("01c-edit")
        tapB("Add Category")
        let sheetTitle = app.staticTexts["Add Category"]
        _ = sheetTitle.waitForExistence(timeout: 3)
        app.swipeUp()
        snap("01c-saved-categories-scrolled")
        for b in app.buttons.allElementsBoundByIndex where b.label.contains("Add") || b.label.contains(",") { print("REVIEW: saved '\(b.label)'") }
        tapB("Create New Category")
        snap("01c-create-new-category")
        for t in app.textFields.allElementsBoundByIndex { print("REVIEW: field '\(t.label)' ph '\(t.placeholderValue ?? "")' id '\(t.identifier)'") }
        for b in app.buttons.allElementsBoundByIndex { print("REVIEW: button2 '\(b.label)' id '\(b.identifier)'") }
    }

    func openAddCategory() {
        tapB("Edit")
        Thread.sleep(forTimeInterval: 1.0)
        tapB("Add Category")
        _ = app.staticTexts["Add Category"].waitForExistence(timeout: 3)
    }

    func test01d_createThree() {
        app.launch()
        dismissTour()
        openAddCategory()
        tapB("Create New Category")
        let cont = app.buttons["Continue"]
        if cont.waitForExistence(timeout: 2) { cont.tap() }
        // Look at the icon choice first
        tapB("Icon: Folder")
        snap("01d-icon-picker")
        dumpButtons("icon")
        for t in app.textFields.allElementsBoundByIndex { print("REVIEW: iconfield ph '\(t.placeholderValue ?? "")'") }
    }

    func test01e_createThree() {
        app.launch()
        dismissTour()
        openAddCategory()
        let items: [(String, String)] = [("Family", "Home"), ("Groceries", "Shopping"), ("Kids", "Heart")]
        for (i, item) in items.enumerated() {
            let create = app.buttons["Create New Category"]
            if create.waitForExistence(timeout: 3) { tapWhenReady(create, name: "Create New Category") }
            let cont = app.buttons["Continue"]
            if cont.waitForExistence(timeout: 1.5) { cont.tap() }
            let iconMenu = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).firstMatch
            if iconMenu.waitForExistence(timeout: 3) {
                tapWhenReady(iconMenu, name: "icon menu")
                tapB(item.1)
            }
            let field = app.textFields["Category name"].exists ? app.textFields["Category name"] : app.textFields.firstMatch
            tapWhenReady(field, name: "name field")
            field.typeText(item.0)
            snap("01e-\(i)-\(item.0)-typed")
            if i == 0 {
                // Try the keyboard's return first, as a person would
                field.typeText("\n")
                snap("01e-\(i)-\(item.0)-after-return")
            } else {
                let addInForm = app.buttons.matching(NSPredicate(format: "label == 'Add Category'")).allElementsBoundByIndex.filter { $0.frame.minY < 700 }
                if let b = addInForm.first { tapWhenReady(b, name: "form Add Category") } else { print("REVIEW: no form add button") }
                snap("01e-\(i)-\(item.0)-added")
            }
        }
        dumpButtons("after3")
        tapWhenReady(app.buttons["Done"].firstMatch, name: "sheet Done")
        snap("01e-after-sheet-done")
        tapB("Done Editing")
        snap("01e-board-with-three")
    }

    func test01f_boardAndTidy() {
        app.launch()
        dismissTour()
        snap("01f-board-relaunched")
        tapB("Edit")
        Thread.sleep(forTimeInterval: 1.0)
        tapB("Delete Study")
        snap("01f-after-delete-study")
        dumpButtons("del")
        let confirm = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete'")).allElementsBoundByIndex.filter { $0.frame.minY > 400 && !$0.label.contains("Delete Errands") }
        for c in confirm { print("REVIEW: confirm candidate '\(c.label)' \(c.frame)") }
    }

    func dumpFields(_ tag: String) {
        for t in app.textFields.allElementsBoundByIndex { print("REVIEW: \(tag) field '\(t.label)' ph '\(t.placeholderValue ?? "")' val '\(t.value as? String ?? "")' id '\(t.identifier)' \(t.frame)") }
        for t in app.textViews.allElementsBoundByIndex { print("REVIEW: \(tag) textview '\(t.label)' ph '\(t.placeholderValue ?? "")' val '\(t.value as? String ?? "")' id '\(t.identifier)' \(t.frame)") }
    }

    func test02a_tidyAndOpenAppointments() {
        app.launch()
        dismissTour()
        tapB("Edit")
        Thread.sleep(forTimeInterval: 1.0)
        tapB("Delete Study")
        tapB("Delete Category")
        snap("02a-study-deleted")
        tapB("Done Editing")
        Thread.sleep(forTimeInterval: 1.0)
        snap("02a-board")
        let appt = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Appointments'")).firstMatch
        tapWhenReady(appt, name: "Open Appointments")
        snap("02a-appointments-open")
        dumpButtons("appt")
        dumpFields("appt")
    }

    func openCard(_ name: String) {
        let c = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        tapWhenReady(c, name: "Open \(name)")
        Thread.sleep(forTimeInterval: 0.6)
    }

    func test02b_dentistTyped() {
        app.launch()
        dismissTour()
        openCard("Family")
        snap("02b-family-open")
        tapB("Add task")
        snap("02b-add-task-tapped")
        dumpFields("add")
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        field.typeText("Dentist for Ava Thursday 3:40 PM")
        Thread.sleep(forTimeInterval: 2.5)
        snap("02b-dentist-typed")
        dumpButtons("typed")
        dumpFields("typed")
    }

    func test02c_dentistSmartAdd() {
        app.launch()
        dismissTour()
        openCard("Family")
        tapB("Add task")
        let field = app.textFields["Add task"]
        _ = field.waitForExistence(timeout: 3)
        if (field.value as? String ?? "").contains("Dentist") == false {
            field.typeText("Dentist for Ava Thursday 3:40 PM")
        }
        Thread.sleep(forTimeInterval: 1)
        tapB("Smart Add")
        Thread.sleep(forTimeInterval: 3.5)
        snap("02c-after-smart-add")
        dumpButtons("sa")
        dumpFields("sa")
        for t in app.staticTexts.allElementsBoundByIndex where t.frame.minY > 140 { print("REVIEW: sa text '\(t.label)'") }
    }

    func btn(_ prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    func dumpTexts(_ tag: String, minY: CGFloat = 0) {
        for t in app.staticTexts.allElementsBoundByIndex where t.frame.minY > minY && !t.label.isEmpty { print("REVIEW: \(tag) text '\(t.label)'") }
    }

    func test02d_lookForReminder() {
        app.launch()
        dismissTour()
        openCard("Family")
        snap("02d-family")
        // 1. the day chip
        tapWhenReady(btn("Change day of Dentist"), name: "day chip")
        Thread.sleep(forTimeInterval: 1)
        snap("02d-1-day-chip")
        dumpButtons("day")
        dumpTexts("day")
    }

    func test02e_lookForReminder2() {
        app.launch()
        dismissTour()
        openCard("Family")
        tapWhenReady(btn("Change day of Dentist"), name: "day chip")
        Thread.sleep(forTimeInterval: 1)
        tapB("Add a date")
        Thread.sleep(forTimeInterval: 1)
        snap("02e-1-add-a-date")
        dumpButtons("date")
        dumpTexts("date", minY: 140)
        for p in app.datePickers.allElementsBoundByIndex { print("REVIEW: datepicker '\(p.label)' \(p.frame)") }
        // back out
        let cancel = app.buttons["Cancel"]
        if cancel.exists { tapWhenReady(cancel, name: "Cancel") }
        Thread.sleep(forTimeInterval: 0.6)
        snap("02e-2-after-cancel")
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        // 2. hold the task
        let row = app.staticTexts["Dentist for Ava 3:40 PM"].firstMatch
        if row.waitForExistence(timeout: 3) { row.press(forDuration: 1.2) }
        Thread.sleep(forTimeInterval: 1)
        snap("02e-3-hold-task")
        dumpButtons("hold")
    }

    func test02f_lookForReminder3() {
        app.launch()
        dismissTour()
        openCard("Family")
        let row = app.staticTexts["Dentist for Ava 3:40 PM"].firstMatch
        _ = row.waitForExistence(timeout: 3)
        row.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("02f-1-tap-title")
        dumpButtons("title")
        dumpFields("title")
        // tap away
        app.staticTexts["Week of Jan 11, 2027"].tap()
        Thread.sleep(forTimeInterval: 1)
        let row2 = app.staticTexts["Dentist for Ava 3:40 PM"].firstMatch
        if row2.waitForExistence(timeout: 3) { row2.swipeLeft() }
        Thread.sleep(forTimeInterval: 1)
        snap("02f-2-swipe-left")
        dumpButtons("swipe")
        app.staticTexts["Week of Jan 11, 2027"].tap()
        Thread.sleep(forTimeInterval: 1)
        // Help: try Settings
        tapB("Settings")
        Thread.sleep(forTimeInterval: 1)
        snap("02f-3-settings")
        dumpButtons("settings")
        dumpTexts("settings")
    }

    func test02g_settingsScroll() {
        app.launch()
        dismissTour()
        tapB("Settings")
        Thread.sleep(forTimeInterval: 1)
        for i in 1...4 {
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.6)
            snap("02g-settings-\(i)")
        }
        dumpButtons("set")
        dumpTexts("set")
    }

    func openHelp() {
        tapB("Settings")
        Thread.sleep(forTimeInterval: 1)
        let h = app.buttons["How to Use Tasquel"]
        var n = 0
        while !(h.exists && h.isHittable) && n < 6 { app.swipeUp(velocity: .slow); n += 1 }
        tapWhenReady(h, name: "How to Use Tasquel")
        Thread.sleep(forTimeInterval: 1)
    }

    func test02h_help() {
        app.launch()
        dismissTour()
        openHelp()
        snap("02h-help-1")
        dumpButtons("help")
        dumpTexts("help")
    }

    func test02i_helpRead() {
        app.launch()
        dismissTour()
        openHelp()
        var seen = Set<String>()
        for i in 1...14 {
            for t in app.staticTexts.allElementsBoundByIndex where !t.label.isEmpty && !seen.contains(t.label) {
                seen.insert(t.label); print("REVIEW: QA \(t.label)")
            }
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.4)
            if i == 3 || i == 7 { snap("02i-help-\(i)") }
        }
    }

    func smartAdd(_ text: String, shot: String) {
        let field = app.textFields["Add task"]
        if !(field.exists && field.isHittable) { tapB("Add task") }
        _ = field.waitForExistence(timeout: 3)
        tapWhenReady(field, name: "Add task field")
        field.typeText(text)
        Thread.sleep(forTimeInterval: 0.8)
        snap(shot + "-typed")
        tapB("Smart Add")
        Thread.sleep(forTimeInterval: 3.5)
        snap(shot + "-result")
        dumpButtons(shot)
        dumpTexts(shot, minY: 140)
    }

    func test02j_dentistDateAndGoal3() {
        app.launch()
        dismissTour()
        openCard("Family")
        tapWhenReady(btn("Change day of Dentist"), name: "day chip")
        Thread.sleep(forTimeInterval: 1)
        tapB("Add a date")
        Thread.sleep(forTimeInterval: 1)
        tapB("Thursday, January 14")
        snap("02j-1-jan14-picked")
        tapB("Set")
        Thread.sleep(forTimeInterval: 1)
        snap("02j-2-after-set")
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("02j-3-dentist-with-date")
        dumpButtons("dent")
        // Goal 3
        smartAdd("Take out the trash every Tuesday night", shot: "03a-trash")
        smartAdd("Rent on the 1st of every month", shot: "03b-rent")
    }

    func test03c_rentDate() {
        app.launch()
        dismissTour()
        snap("03c-1-relaunch-this-week")
        tapB("Next week")
        Thread.sleep(forTimeInterval: 1)
        openCard("Family")
        snap("03c-2-next-week-family")
        dumpButtons("nw")
        if btn("Set date to").exists {
            tapWhenReady(btn("Set date to"), name: "Set Date")
            Thread.sleep(forTimeInterval: 1)
            snap("03c-3-rent-date-set")
            dumpButtons("rentset")
            dumpTexts("rentset", minY: 140)
        } else {
            // Set the date by hand
            tapWhenReady(btn("Task options: Checkbox, Carry Over"), name: "rent options")
            Thread.sleep(forTimeInterval: 1)
            snap("03c-3-rent-options")
        }
    }

    func test04_groceries() {
        app.launch()
        dismissTour()
        openCard("Groceries")
        tapB("Add task")
        let field = app.textFields["Add task"]
        _ = field.waitForExistence(timeout: 3)
        field.typeText("Milk\n")
        Thread.sleep(forTimeInterval: 0.8)
        snap("04a-after-first-item")
        dumpFields("g1")
        let f2 = app.textFields["Add task"]
        if !(f2.value as? String ?? "").isEmpty && f2.exists && !app.keyboards.firstMatch.exists { tapWhenReady(f2, name: "field again") }
        typeLines(["eggs", "bread", "apples", "yogurt", "cheese", "chicken", "rice", "bananas", "coffee", "cereal", "paper towels"], into: app.textFields["Add task"])
        snap("04b-all-typed")
        tapB("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("04c-groceries-card")
        dumpTexts("g", minY: 140)
        dumpButtons("g")
    }

    func test05a_giftMistake() {
        app.launch()
        dismissTour()
        openCard("Groceries")
        scrollTo(app.buttons["Add task"])
        tapB("Add task")
        let field = app.textFields["Add task"]
        _ = field.waitForExistence(timeout: 3)
        field.typeText("Buy Ava's birthday gift\n")
        Thread.sleep(forTimeInterval: 1)
        tapB("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("05a-1-gift-in-groceries")
        let gift = app.staticTexts["Buy Ava's birthday gift"].firstMatch
        scrollTo(gift)
        if gift.waitForExistence(timeout: 3) {
            // Try 1: hold it, as in Reminders' drag
            gift.press(forDuration: 1.5)
            Thread.sleep(forTimeInterval: 0.8)
            snap("05a-2-hold-gift")
            dumpButtons("hold")
        }
        // Try 2: its options button
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex.last
        if let o = opts { tapWhenReady(o, name: "gift options") }
        Thread.sleep(forTimeInterval: 1)
        snap("05a-3-gift-options")
        dumpButtons("opts")
        dumpTexts("opts", minY: 140)
    }

    func test05b_giftMove() {
        app.launch()
        dismissTour()
        openCard("Groceries")
        let gift = app.staticTexts["Buy Ava's birthday gift"].firstMatch
        scrollTo(gift)
        snap("05b-0-before-drag")
        let kids = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Kids'")).firstMatch
        if gift.exists && kids.exists {
            print("REVIEW: gift \(gift.frame) kids \(kids.frame)")
            gift.press(forDuration: 1.0, thenDragTo: kids, withVelocity: .slow, thenHoldForDuration: 1.0)
            Thread.sleep(forTimeInterval: 1)
        } else { print("REVIEW: gift or kids missing \(gift.exists) \(kids.exists)") }
        snap("05b-1-after-drag")
        dumpTexts("drag", minY: 140)
        // Try: the card's pencil
        let pencil = app.buttons["Edit Groceries"]
        scrollTo(pencil)
        tapWhenReady(pencil, name: "Edit Groceries")
        Thread.sleep(forTimeInterval: 1)
        snap("05b-2-card-edit")
        dumpButtons("cedit")
    }

    func test05c_giftHandleDrag() {
        app.launch()
        dismissTour()
        openCard("Groceries")
        let pencil = app.buttons["Edit Groceries"]
        scrollTo(pencil)
        tapWhenReady(pencil, name: "Edit Groceries")
        Thread.sleep(forTimeInterval: 1)
        let del = app.buttons["Delete Buy Ava's birthday gift"]
        scrollTo(del)
        let kids = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Kids'")).firstMatch
        // nudge so Kids shows below
        var n = 0
        while kids.exists && kids.frame.minY > 760 && n < 3 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)))
            Thread.sleep(forTimeInterval: 0.4); n += 1
        }
        snap("05c-0-edit-gift-and-kids")
        print("REVIEW: del \(del.frame) kids \(kids.frame)")
        // the handle (three lines) sits right of the trash
        let handle = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 348, dy: del.frame.midY))
        let target = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: kids.frame.midX, dy: kids.frame.midY))
        handle.press(forDuration: 1.0, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 1.2)
        Thread.sleep(forTimeInterval: 1)
        snap("05c-1-after-handle-drag")
        dumpTexts("hd", minY: 100)
        for b in app.buttons.allElementsBoundByIndex where b.label.contains("Kids") || b.label.contains("gift") { print("REVIEW: hd button '\(b.label)' \(b.frame)") }
    }

    func test05d_helpTabs() {
        app.launch()
        dismissTour()
        openHelp()
        for tab in ["Cards", "Tasks", "Types", "Modes", "Dates"] {
            tapB(tab)
            Thread.sleep(forTimeInterval: 0.8)
            var seen = Set<String>()
            for i in 0..<6 {
                for t in app.staticTexts.allElementsBoundByIndex where !t.label.isEmpty && !seen.contains(t.label) {
                    seen.insert(t.label); print("REVIEW: H[\(tab)] \(t.label)")
                }
                if i == 0 { snap("05d-help-\(tab)") }
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
                Thread.sleep(forTimeInterval: 0.3)
            }
            // back to top
            for _ in 0..<6 { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9))) }
        }
    }

    func test05e_helpTasksTab() {
        app.launch()
        dismissTour()
        openHelp()
        tapB("Tasks")
        Thread.sleep(forTimeInterval: 0.8)
        snap("05e-help-tasks-0")
        for i in 1...5 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
            Thread.sleep(forTimeInterval: 0.3)
            snap("05e-help-tasks-\(i)")
        }
    }

    func menuItem(_ name: String) -> XCUIElement? {
        let m = app.menuItems[name]
        if m.waitForExistence(timeout: 2) { return m }
        let b = app.buttons[name]
        if b.exists { return b }
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard").menuItems[name]
        if sb.exists { return sb }
        print("REVIEW: no menu item '\(name)'")
        return nil
    }

    func test05f_giftCopyPaste() {
        app.launch()
        dismissTour()
        openCard("Groceries")
        let gift = app.staticTexts["Buy Ava's birthday gift"].firstMatch
        scrollTo(gift)
        gift.tap()
        Thread.sleep(forTimeInterval: 0.8)
        let nameField = app.textFields["Task name"]
        if nameField.waitForExistence(timeout: 3) {
            nameField.press(forDuration: 1.2)
            Thread.sleep(forTimeInterval: 0.6)
            snap("05f-1-hold-name")
            if let sa = menuItem("Select All") { sa.tap(); Thread.sleep(forTimeInterval: 0.6) }
            snap("05f-2-selected")
            if let c = menuItem("Copy") { c.tap(); Thread.sleep(forTimeInterval: 0.4) }
        }
        tapWhenReady(app.buttons["keyboard.chevron.compact.down"].firstMatch, timeout: 3, name: "keyboard button")
        Thread.sleep(forTimeInterval: 0.8)
        // Delete from Groceries by swiping left
        let gift2 = app.staticTexts["Buy Ava's birthday gift"].firstMatch
        scrollTo(gift2)
        gift2.swipeLeft()
        Thread.sleep(forTimeInterval: 0.8)
        snap("05f-3-swiped-left")
        for b in app.buttons.allElementsBoundByIndex where b.label.contains("gift") || b.label.contains("Delete") { print("REVIEW: sw '\(b.label)' id '\(b.identifier)' \(b.frame)") }
    }

    func test05g_giftDeleteAndPaste() {
        app.launch()
        dismissTour()
        openCard("Groceries")
        let gift = app.staticTexts["Buy Ava's birthday gift"].firstMatch
        scrollTo(gift)
        gift.swipeLeft()
        Thread.sleep(forTimeInterval: 0.8)
        tapWhenReady(app.buttons["Delete Buy Ava's birthday gift"].firstMatch, name: "trash")
        Thread.sleep(forTimeInterval: 0.5)
        snap("05g-1-gift-deleted")
        dumpTexts("del", minY: 400)
        // Into Kids
        let close = app.buttons["Close Groceries"]
        scrollTo(close)
        tapWhenReady(close, name: "Close Groceries")
        Thread.sleep(forTimeInterval: 0.8)
        openCard("Kids")
        tapB("Add task")
        let field = app.textFields["Add task"]
        _ = field.waitForExistence(timeout: 3)
        field.press(forDuration: 1.2)
        Thread.sleep(forTimeInterval: 0.6)
        snap("05g-2-hold-add-field")
        if let p = menuItem("Paste") { p.tap() }
        allowSystemAlert("Allow Paste")
        Thread.sleep(forTimeInterval: 0.8)
        snap("05g-3-pasted")
        dumpFields("paste")
        field.typeText("\n")
        Thread.sleep(forTimeInterval: 0.8)
        // Goal 6: the permission slip
        app.textFields["Add task"].typeText("Sign permission slip\n")
        Thread.sleep(forTimeInterval: 0.8)
        tapWhenReady(app.buttons["keyboard.chevron.compact.down"].firstMatch, timeout: 3, name: "keyboard button")
        Thread.sleep(forTimeInterval: 0.8)
        snap("05g-4-kids-card")
        dumpTexts("kids", minY: 140)
    }

    func test05h_pasteAgainAndPin() {
        app.launch()
        dismissTour()
        openCard("Kids")
        // remove the stray "T" my fingers added
        let t = app.staticTexts["T"].firstMatch
        if t.waitForExistence(timeout: 2) {
            t.swipeLeft()
            Thread.sleep(forTimeInterval: 0.6)
            tapWhenReady(app.buttons["Delete T"].firstMatch, name: "Delete T")
            Thread.sleep(forTimeInterval: 0.6)
        }
        tapB("Add task")
        let field = app.textFields["Add task"]
        _ = field.waitForExistence(timeout: 3)
        Thread.sleep(forTimeInterval: 1.5)
        field.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("05h-1-tap-focused-field")
        if let p = menuItem("Paste") { p.tap() }
        allowSystemAlert("Allow Paste")
        Thread.sleep(forTimeInterval: 0.8)
        snap("05h-2-pasted")
        dumpFields("paste")
        let v = app.textFields["Add task"].value as? String ?? ""
        if v.contains("gift") {
            app.textFields["Add task"].typeText("\n")
        } else {
            print("REVIEW: paste failed, value '\(v)'")
        }
        Thread.sleep(forTimeInterval: 0.8)
        tapWhenReady(app.buttons["keyboard.chevron.compact.down"].firstMatch, timeout: 3, name: "keyboard button")
        Thread.sleep(forTimeInterval: 0.8)
        snap("05h-3-kids-card")
        // Goal 6: flag -> try the card's edit button for the pin seen in Help
        tapWhenReady(app.buttons["Edit Kids"], name: "Edit Kids")
        Thread.sleep(forTimeInterval: 1)
        snap("05h-4-kids-edit")
        dumpButtons("kedit")
    }

    func test06_pinAndSearch() {
        app.launch()
        dismissTour()
        openCard("Kids")
        tapWhenReady(app.buttons["Edit Kids"], name: "Edit Kids")
        Thread.sleep(forTimeInterval: 1)
        tapWhenReady(app.buttons["Pin Sign permission slip to the top"].firstMatch, name: "pin slip")
        Thread.sleep(forTimeInterval: 0.6)
        snap("06a-1-slip-pinned-edit")
        tapWhenReady(app.buttons["Done editing Kids"], name: "Done editing Kids")
        Thread.sleep(forTimeInterval: 0.8)
        snap("06a-2-kids-after-pin")
        dumpTexts("pin", minY: 400)
        for b in app.buttons.allElementsBoundByIndex where b.label.contains("slip") { print("REVIEW: slip '\(b.label)'") }
        // Search, try 1: pull the board down, as in Reminders
        let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
        top.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)))
        Thread.sleep(forTimeInterval: 1)
        snap("06b-1-pull-down")
        print("REVIEW: searchFields \(app.searchFields.count)")
        // try 2: the days drop-down
        tapWhenReady(app.buttons["Week days"], name: "Week days")
        Thread.sleep(forTimeInterval: 1)
        snap("06b-2-dropdown")
        print("REVIEW: searchFields \(app.searchFields.count)")
        dumpButtons("dd")
        dumpTexts("dd", minY: 140)
    }

    func test07_dropdownSettingsShop() {
        app.launch()
        dismissTour()
        // Goal 6, try 3: browse the drop-down's Carry Over tab for the slip
        tapWhenReady(app.buttons["Week days"], name: "Week days")
        Thread.sleep(forTimeInterval: 1)
        tapB("Carry Over")
        Thread.sleep(forTimeInterval: 0.8)
        snap("06c-dropdown-carry-over")
        dumpTexts("co", minY: 140)
        tapWhenReady(app.buttons["Week days"], name: "Week days close")
        Thread.sleep(forTimeInterval: 0.8)
        // Goal 7: Settings > Reminders
        tapB("Settings")
        Thread.sleep(forTimeInterval: 1)
        let sw = app.switches.matching(NSPredicate(format: "label CONTAINS 'Expiration'")).firstMatch
        print("REVIEW: switch exists \(sw.exists) value \(sw.value as? String ?? "")")
        snap("07a-settings-reminders")
        if sw.exists {
            sw.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
            Thread.sleep(forTimeInterval: 1)
            snap("07b-reminders-off")
            print("REVIEW: switch after off \(sw.value as? String ?? "")")
            sw.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
            Thread.sleep(forTimeInterval: 1.5)
            snap("07c-reminders-on-again")
            let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
            print("REVIEW: springboard alerts \(sb.alerts.count)")
            for a in sb.alerts.allElementsBoundByIndex { print("REVIEW: alert '\(a.label)'") }
            allowSystemAlert("Allow")
            print("REVIEW: switch after on \(sw.value as? String ?? "")")
        }
        tapWhenReady(app.buttons["checkmark"].firstMatch, name: "Settings Done")
        Thread.sleep(forTimeInterval: 1)
        // End of day one: the shop is done, all but coffee and cereal
        openCard("Groceries")
        for item in ["Milk", "eggs", "bread", "apples", "yogurt", "cheese", "chicken", "rice", "bananas", "paper towels"] {
            let c = app.buttons["Complete \(item)"].firstMatch
            scrollTo(c)
            tapWhenReady(c, name: "Complete \(item)")
            Thread.sleep(forTimeInterval: 0.4)
        }
        Thread.sleep(forTimeInterval: 1)
        snap("08pre-1-groceries-shopped")
        dumpTexts("shop", minY: 100)
        for b in app.buttons.allElementsBoundByIndex where b.label.hasPrefix("Complete") || b.label.hasPrefix("Uncheck") || b.label.hasPrefix("Undo") { print("REVIEW: shopb '\(b.label)'") }
    }

    func test08a_mondayFirstLook() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 2)
        snap("08a-1-monday-open")
        dumpButtons("mon")
        dumpTexts("mon")
        app.swipeUp()
        Thread.sleep(forTimeInterval: 0.6)
        snap("08a-2-monday-scrolled")
        dumpTexts("mon2")
    }

    func test08b_mondayReview() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1.5)
        for tab in ["Done", "Carried Over"] {
            tapB(tab)
            Thread.sleep(forTimeInterval: 0.8)
            snap("08b-review-\(tab.replacingOccurrences(of: " ", with: ""))")
            dumpTexts("rv-\(tab)", minY: 450)
            for b in app.buttons.allElementsBoundByIndex where b.frame.minY > 450 && b.frame.minY < 780 { print("REVIEW: rv-\(tab) button '\(b.label)'") }
        }
        tapWhenReady(app.buttons["Close"].firstMatch, name: "Close review")
        Thread.sleep(forTimeInterval: 1)
        snap("08c-1-board")
        openCard("Family")
        snap("08c-2-family")
        dumpTexts("fam", minY: 140)
        tapWhenReady(app.buttons["Close Family"], name: "Close Family")
        Thread.sleep(forTimeInterval: 0.6)
        openCard("Groceries")
        snap("08c-3-groceries")
        dumpTexts("gro", minY: 140)
    }

    func test08d_reuseList() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1.5)
        // Try 1: the drop-down's Last Week review, Done tab
        tapWhenReady(app.buttons["Week days"], name: "Week days")
        Thread.sleep(forTimeInterval: 1)
        snap("08d-1-dropdown")
        let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Last Week'")).firstMatch
        scrollTo(lw)
        tapWhenReady(lw, name: "Last Week")
        Thread.sleep(forTimeInterval: 1)
        let doneTab = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.filter { $0.frame.minY > 450 }.first
        if let d = doneTab { tapWhenReady(d, name: "Done tab") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("08d-2-review-done-tab")
        dumpTexts("done", minY: 400)
        for b in app.buttons.allElementsBoundByIndex where b.frame.minY > 400 && b.frame.minY < 800 { print("REVIEW: done button '\(b.label)'") }
    }

    func test08e_lastWeekMilk() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1.5)
        tapB("Previous week")
        Thread.sleep(forTimeInterval: 1)
        openCard("Groceries")
        snap("08e-1-last-week-groceries")
        // Try 2: untick Milk there, as in Reminders
        let milk = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Milk' AND NOT (label BEGINSWITH 'Task options') AND NOT (label BEGINSWITH 'Add sub-task')")).firstMatch
        print("REVIEW: milk button '\(milk.label)'")
        tapWhenReady(milk, name: "Milk circle")
        Thread.sleep(forTimeInterval: 0.6)
        snap("08e-2-tap-milk-circle")
        dumpTexts("lw", minY: 140)
        // Try 3: Milk's type and mode button
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        tapWhenReady(opts, name: "Milk options")
        Thread.sleep(forTimeInterval: 0.8)
        snap("08e-3-milk-options")
        dumpButtons("mopt")
        dumpTexts("mopt", minY: 140)
    }

    func test08f_bringListBackAndUndo() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1.5)
        tapB("Previous week")
        Thread.sleep(forTimeInterval: 1)
        openCard("Groceries")
        let items = ["Milk", "eggs", "bread", "apples", "yogurt", "cheese", "chicken", "rice", "bananas", "paper towels"]
        for (i, item) in items.enumerated() {
            let mark = app.buttons["Mark \(item) incomplete"].firstMatch
            scrollTo(mark)
            let y = mark.frame.minY
            let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex.first { abs($0.frame.minY - y) < 8 }
            guard let o = opts else { print("REVIEW: no options for \(item)"); continue }
            tapWhenReady(o, name: "\(item) options")
            Thread.sleep(forTimeInterval: 0.6)
            tapB("Repeating")
            Thread.sleep(forTimeInterval: 0.5)
            if i == 0 { snap("08f-1-milk-repeating-picked") }
            let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).firstMatch
            if done.exists && done.isHittable { done.tap() }
            Thread.sleep(forTimeInterval: 0.6)
            if i == 0 { snap("08f-2-after-milk"); dumpTexts("m1", minY: 100) }
            // a dialog may appear
            for a in app.alerts.allElementsBoundByIndex { print("REVIEW: alert \(a.label)") }
        }
        snap("08f-3-last-week-after-all")
        tapB("This Week")
        Thread.sleep(forTimeInterval: 1)
        openCard("Groceries")
        snap("08f-4-this-week-groceries")
        dumpTexts("tw", minY: 140)
        // Goal 9: delete the wrong family task, then get it back
        let closeG = app.buttons["Close Groceries"]
        scrollTo(closeG)
        tapWhenReady(closeG, name: "Close Groceries")
        Thread.sleep(forTimeInterval: 0.6)
        openCard("Family")
        let trash = app.staticTexts["Take out the trash"].firstMatch
        scrollTo(trash)
        trash.swipeLeft()
        Thread.sleep(forTimeInterval: 0.6)
        tapWhenReady(app.buttons["Delete Take out the trash"].firstMatch, name: "trash button")
        Thread.sleep(forTimeInterval: 0.3)
        snap("09a-1-trash-deleted")
        dumpTexts("del", minY: 140)
        for b in app.buttons.allElementsBoundByIndex where b.label.contains("Undo") { print("REVIEW: undo '\(b.label)' enabled=\(b.isEnabled)") }
        let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Undo'")).firstMatch
        tapWhenReady(undo, timeout: 3, name: "Undo")
        Thread.sleep(forTimeInterval: 0.8)
        snap("09a-2-after-undo")
        dumpTexts("undo", minY: 140)
    }

    func test08g_bringRestAndUndo() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1.5)
        let items = ["eggs", "bread", "apples", "yogurt", "cheese", "chicken", "rice", "bananas", "paper towels"]
        var taps = 0
        for item in items {
            if app.buttons["OK"].exists { app.buttons["OK"].tap(); taps += 1; Thread.sleep(forTimeInterval: 0.4) }
            tapB("Previous week"); taps += 1
            Thread.sleep(forTimeInterval: 0.8)
            let mark = app.buttons["Mark \(item) incomplete"].firstMatch
            if !mark.waitForExistence(timeout: 1.5) { openCard("Groceries"); taps += 1 }
            scrollTo(mark)
            let y = mark.frame.minY
            let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex.first { abs($0.frame.minY - y) < 8 }
            guard let o = opts else { print("REVIEW: no options for \(item)"); continue }
            tapWhenReady(o, name: "\(item) options"); taps += 1
            Thread.sleep(forTimeInterval: 0.5)
            tapB("Repeating"); taps += 1
            Thread.sleep(forTimeInterval: 0.4)
            let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).firstMatch
            if done.exists && done.isHittable { done.tap(); taps += 1 }
            Thread.sleep(forTimeInterval: 0.8)
        }
        if app.buttons["OK"].exists { app.buttons["OK"].tap(); taps += 1 }
        print("REVIEW: taps for 9 items \(taps)")
        Thread.sleep(forTimeInterval: 0.8)
        let g = app.staticTexts["Groceries"].firstMatch
        scrollTo(g)
        snap("08g-1-this-week-groceries")
        dumpTexts("tw", minY: 100)
    }

    func test09_10_undoThenFeb1() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1.5)
        let closeG = app.buttons["Close Groceries"]
        if closeG.exists { scrollTo(closeG); tapWhenReady(closeG, name: "Close Groceries"); Thread.sleep(forTimeInterval: 0.6) }
        openCard("Family")
        let trash = app.staticTexts["Take out the trash"].firstMatch
        scrollTo(trash)
        snap("09a-0-family-before")
        trash.swipeLeft()
        Thread.sleep(forTimeInterval: 0.6)
        tapWhenReady(app.buttons["Delete Take out the trash"].firstMatch, name: "trash button")
        Thread.sleep(forTimeInterval: 0.3)
        snap("09a-1-trash-deleted")
        dumpTexts("del", minY: 140)
        for b in app.buttons.allElementsBoundByIndex where b.label.contains("Undo") { print("REVIEW: undo '\(b.label)' enabled=\(b.isEnabled)") }
        let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Undo'")).firstMatch
        tapWhenReady(undo, timeout: 3, name: "Undo")
        Thread.sleep(forTimeInterval: 0.8)
        snap("09a-2-after-undo")
        dumpTexts("undo", minY: 140)
        // Goal 10: Monday, February 1
        app.terminate()
        launch(on: "2027-02-01")
        Thread.sleep(forTimeInterval: 2)
        snap("10a-1-feb1-open")
        dumpTexts("feb", minY: 0)
        for b in app.buttons.allElementsBoundByIndex where b.frame.minY > 380 && b.frame.minY < 800 { print("REVIEW: feb button '\(b.label)'") }
        for tab in ["Carried Over", "Left Behind"] {
            let t = app.buttons[tab].firstMatch
            if t.exists { tapWhenReady(t, name: tab); Thread.sleep(forTimeInterval: 0.6); snap("10a-2-review-\(tab.replacingOccurrences(of: " ", with: ""))"); dumpTexts("rv-\(tab)", minY: 450)
                for b in app.buttons.allElementsBoundByIndex where b.frame.minY > 600 && b.frame.minY < 800 { print("REVIEW: rv-\(tab) button '\(b.label)'") } }
        }
        let close = app.buttons["Close"].firstMatch
        if close.exists { tapWhenReady(close, name: "Close review") }
        Thread.sleep(forTimeInterval: 1)
        snap("10b-1-board")
        dumpButtons("board")
        openCard("Family")
        snap("10b-2-family")
        dumpTexts("fam", minY: 140)
        tapWhenReady(app.buttons["Week days"], name: "Week days")
        Thread.sleep(forTimeInterval: 1)
        snap("10b-3-dropdown-dates")
        dumpTexts("dates", minY: 140)
    }

    func test10c_skippedWeek() {
        launch(on: "2027-02-01")
        Thread.sleep(forTimeInterval: 1.5)
        let fam = app.buttons["Close Family"]
        if fam.exists { tapWhenReady(fam, name: "Close Family") }
        tapB("Previous week")
        Thread.sleep(forTimeInterval: 1)
        snap("10c-1-week-jan25")
        dumpButtons("j25")
        openCard("Family")
        snap("10c-2-week-jan25-family")
        dumpTexts("j25f", minY: 140)
    }
}
