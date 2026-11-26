import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-rosa-conflicts"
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
    }

    func test01_tourAndLook() {
        app.launch()
        for i in 1...5 {
            snap("01-tour-p\(i)")
            if app.buttons["Next"].exists && app.buttons["Next"].isHittable { app.buttons["Next"].tap() }
            else { break }
            Thread.sleep(forTimeInterval: 0.6)
        }
        snap("01-tour-end")
        dismissTour()
        snap("01b-main")
        tapButton("Settings")
        snap("01c-settings")
        app.swipeUp()
        snap("01c-settings-2")
        app.swipeUp()
        snap("01c-settings-3")
    }

    func test02_editLook() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        snap("02a-edit-mode")
        let addBtn = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'add'")).firstMatch
        if addBtn.waitForExistence(timeout: 2) { print("REVIEW: add button \(addBtn.label)"); addBtn.tap() }
        snap("02b-after-add")
    }

    func test03_newCategory() {
        app.launch()
        dismissTour()
        if !app.buttons["Add Category"].exists { tapButton("Edit") }
        tapButton("Add Category")
        tapButton("Create New Category")
        snap("03a-create-new")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) { tf.tap(); tf.typeText("Bills") }
        snap("03b-typed-bills")
    }

    /// Adds a category from Edit mode via Add Category > Create New Category.
    func addCategory(_ name: String, step: String, icon: String? = nil, justThisWeek: Bool = false) {
        if !app.buttons["Add Category"].exists { tapButton("Edit") }
        app.buttons["Add Category"].firstMatch.tap()
        tapButton("Create New Category")
        let tf = app.textFields["Category name"]
        if tf.waitForExistence(timeout: 3) { tf.tap(); tf.typeText(name) }
        if app.buttons["Continue"].exists { app.buttons["Continue"].tap() }
        if let icon = icon {
            tapButton("Icon: Folder")
            Thread.sleep(forTimeInterval: 0.6)
            let b = app.buttons.matching(NSPredicate(format: "label == %@", icon)).firstMatch
            if b.exists && !b.isHittable { app.buttons["Folder"].firstMatch.swipeUp() }
            if b.exists { b.tap() } else { print("REVIEW: no icon \(icon)") }
            Thread.sleep(forTimeInterval: 0.5)
        }
        if justThisWeek { app.switches["Just this week"].firstMatch.tap() }
        snap("\(step)-typed")
        let adds = app.buttons.matching(identifier: "Add Category")
        let inline = adds.count > 1 ? adds.element(boundBy: adds.count - 1) : adds.firstMatch
        if inline.isHittable { inline.tap() } else { print("REVIEW: inline Add Category not hittable") }
        snap("\(step)-added")
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap() }
    }

    func test04_goal1_places() {
        app.launch()
        dismissTour()
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap() }
        addCategory("Bills", step: "04a-bills", icon: "Home")
        addCategory("Puerto Rico Trip", step: "04b-trip", icon: "Travel")
        addCategory("Groceries", step: "04c-groceries", icon: "Shopping")
        addCategory("Office Christmas Party", step: "04d-party", icon: "Gift")
        if app.buttons["Done Editing"].exists { app.buttons["Done Editing"].tap() }
        snap("04e-main-after")
    }

    func test05_billsLook() {
        app.launch()
        dismissTour()
        snap("05a-main")
        app.buttons["Open Bills, no tasks yet"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("05b-bills-open")
        let add = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add Task'")).firstMatch
        if add.waitForExistence(timeout: 3) { add.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("05c-add-task")
    }

    /// Opens a closed card by its name.
    func openCard(_ name: String) {
        let c = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
        if c.waitForExistence(timeout: 3) {
            if !c.isHittable { app.swipeUp() }
            c.tap(); Thread.sleep(forTimeInterval: 1.2)
        } else { print("REVIEW: no card \(name)") }
    }

    /// Types a task in the focused Add Task field, uses the sparkles if they show up.
    func smartAdd(_ text: String, step: String, acceptSuggestion: Bool = true) {
        let tf = app.textFields["Add task"].firstMatch
        if !tf.exists {
            let ab = app.buttons["Add task"].firstMatch
            if ab.exists && ab.frame.maxY > 740 { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.8) }
            ab.tap()
        }
        if !tf.waitForExistence(timeout: 3) { print("REVIEW: no add field"); return }
        tf.tap()
        tf.typeText(text)
        Thread.sleep(forTimeInterval: 0.5)
        snap("\(step)-typed")
        let sp = app.buttons.matching(NSPredicate(format: "label == 'Smart Add'")).firstMatch
        if sp.exists && sp.isHittable {
            print("REVIEW: sparkles '\(sp.label)' id \(sp.identifier)")
            sp.tap(); Thread.sleep(forTimeInterval: 3.5)
            snap("\(step)-sparkled")
            if acceptSuggestion {
                let sd = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] 'Set date'")).firstMatch
                if sd.exists && sd.isHittable { print("REVIEW: suggestion '\(sd.label)'"); sd.tap(); Thread.sleep(forTimeInterval: 1.5); snap("\(step)-setdate") }
                else { print("REVIEW: no Set Date suggestion") }
            }
        }
        let v = tf.exists ? ((tf.value as? String) ?? "") : ""
        if tf.exists && !v.isEmpty && v != "Add Task" { print("REVIEW: field still has '\(v)', pressing return"); tf.typeText("\n"); Thread.sleep(forTimeInterval: 1) }
        snap("\(step)-done")
    }

    func test06_goal2_bills() {
        app.launch()
        dismissTour()
        openCard("Bills")
        smartAdd("Electric bill due the 15th every month", step: "06a-electric")
        smartAdd("Car payment on the 20th monthly", step: "06b-car")
        smartAdd("Netflix every month on the 3rd", step: "06c-netflix")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        snap("06d-bills-card")
    }

    func test07_goal2_billsRetry() {
        app.launch()
        dismissTour()
        openCard("Bills")
        snap("07a-bills-reopened")
        smartAdd("Electric bill due the 15th every month", step: "07b-electric")
        smartAdd("Car payment on the 20th monthly", step: "07c-car")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        snap("07d-bills-card")
    }

    func taskOptions(_ i: Int) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).element(boundBy: i)
    }

    func test08_goal2_options() {
        app.launch()
        dismissTour()
        openCard("Bills")
        snap("08a-bills-relaunched")
        let o = taskOptions(1)
        print("REVIEW: options \(o.label)")
        o.tap(); Thread.sleep(forTimeInterval: 1)
        snap("08b-electric-options")
        app.buttons["Repeating"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8)
        snap("08c-electric-repeating")
        let cal = app.buttons.matching(NSPredicate(format: "identifier CONTAINS 'calendar' AND label != 'Go to week'")).firstMatch
        print("REVIEW: cal \(cal.label) \(cal.identifier)")
        cal.tap(); Thread.sleep(forTimeInterval: 1)
        snap("08d-electric-calendar")
    }

    /// From an open task-options popover: picks a day in the calendar and a repeat.
    func pickDate(_ dayLabel: String, repeatContains: String?, step: String) {
        let cal = app.buttons.matching(NSPredicate(format: "label == 'Add a date calendar' OR (identifier CONTAINS 'calendar' AND label != 'Go to week')")).firstMatch
        cal.tap(); Thread.sleep(forTimeInterval: 1)
        let d = app.buttons[dayLabel].firstMatch
        if d.waitForExistence(timeout: 2) { d.tap() } else { print("REVIEW: no day \(dayLabel)") }
        Thread.sleep(forTimeInterval: 0.5)
        snap("\(step)-day-picked")
        if let r = repeatContains {
            app.buttons["Repeat"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8)
            snap("\(step)-repeat-menu")
            let opt = app.buttons.matching(NSPredicate(format: "label == %@", r)).firstMatch
            if opt.exists { print("REVIEW: repeat option \(opt.label)"); opt.tap() } else { print("REVIEW: no repeat option \(r)") }
            Thread.sleep(forTimeInterval: 0.6)
            snap("\(step)-repeat-chosen")
        }
        let set = app.buttons["Set"].firstMatch
        if set.exists && set.isEnabled { set.tap() } else { print("REVIEW: Set not enabled") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("\(step)-set")
    }

    func test09_goal2_electricMonthly() {
        app.launch()
        dismissTour()
        openCard("Bills")
        taskOptions(1).tap(); Thread.sleep(forTimeInterval: 1)
        snap("09a-electric-options")
        pickDate("Tuesday, December 15", repeatContains: "Every Month", step: "09b-electric")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("09c-bills-after-electric")
    }

    func test10_goal2_carNetflix() {
        app.launch()
        dismissTour()
        openCard("Bills")
        // Car payment is the third row, smart add made it One-Time
        taskOptions(2).tap(); Thread.sleep(forTimeInterval: 1)
        snap("10a-car-options")
        pickDate("Sunday, December 20", repeatContains: "Every Month", step: "10b-car")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("10c-bills-after-car")
        taskOptions(0).tap(); Thread.sleep(forTimeInterval: 1)
        snap("10d-netflix-options")
        pickDate("Thursday, December 3", repeatContains: "Every Month", step: "10e-netflix")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("10f-bills-after-netflix")
        tapButton("Close Bills")
        snap("10g-main-closed")
    }

    func test11_goal2_netflix() {
        app.launch()
        dismissTour()
        snap("11a-relaunch-main")
        openCard("Bills")
        snap("11b-bills-this-week")
        taskOptions(0).tap(); Thread.sleep(forTimeInterval: 1)
        snap("11c-netflix-options")
        pickDate("Thursday, December 3", repeatContains: "Every Month", step: "11d-netflix")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("11e-bills-after-netflix")
        app.buttons["Close all cards"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("11f-main-closed")
    }

    func test12_goal3_trip() {
        app.launch()
        dismissTour()
        openCard("Puerto Rico Trip")
        smartAdd("Trip fund $3,000 by June, save $150 a week", step: "12a-tripfund")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("12b-trip-card")
        taskOptions(0).tap(); Thread.sleep(forTimeInterval: 1)
        snap("12c-tripfund-options")
    }

    func test13_goal3_tripStep() {
        app.launch()
        dismissTour()
        openCard("Puerto Rico Trip")
        snap("13a-trip-card")
        let edit = app.buttons["Edit goal"].firstMatch
        if !app.textFields["Auto"].exists && edit.exists { edit.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("13b-goal-editor")
        let step = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Auto'")).firstMatch
        if step.waitForExistence(timeout: 2) { step.tap(); step.typeText("150") } else { print("REVIEW: no step field") }
        Thread.sleep(forTimeInterval: 0.5)
        snap("13c-step-typed")
        tapButton("Save Goal")
        Thread.sleep(forTimeInterval: 0.8)
        snap("13d-goal-saved")
    }

    func test14_goal3_logAndBudget() {
        app.launch()
        dismissTour()
        openCard("Puerto Rico Trip")
        tapButton("Add 150")
        Thread.sleep(forTimeInterval: 0.8)
        snap("14a-trip-logged-150")
        tapButton("Close Puerto Rico Trip")
        snap("14b-main-after-trip")
        openCard("Bills")
        smartAdd("Dining out, no more than $200 this week", step: "14c-dining")
        snap("14d-dining-editor")
        if app.buttons["Save Goal"].exists { tapButton("Save Goal"); Thread.sleep(forTimeInterval: 0.8) }
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        snap("14e-dining-saved")
        let typeAmt = app.buttons["Type an amount"].firstMatch
        if typeAmt.exists { typeAmt.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: no type amount") }
        snap("14f-type-amount")
    }

    func test15_goal3_dining45() {
        app.launch()
        dismissTour()
        openCard("Bills")
        snap("15a-bills")
        if app.buttons["Save Goal"].exists { tapButton("Save Goal"); Thread.sleep(forTimeInterval: 0.8) }
        let typeAmt = app.buttons["Type an amount"].firstMatch
        if typeAmt.exists { typeAmt.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: no type amount") }
        snap("15b-type-amount")
        let f = app.textFields.firstMatch
        if f.exists { f.typeText("45") }
        snap("15c-typed-45")
        for l in ["Add", "Done", "Log", "Save"] {
            let b = app.buttons[l].firstMatch
            if b.exists && b.isHittable { print("REVIEW: confirming with \(l)"); b.tap(); break }
        }
        Thread.sleep(forTimeInterval: 0.8)
        snap("15d-logged-45")
    }

    func test16_goal4_groceries() {
        app.launch()
        dismissTour()
        openCard("Groceries")
        smartAdd("Grocery list: milk, eggs, bread, apples, coffee, rice, chicken, spinach, yogurt, cheese", step: "16a-grocery")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("16b-grocery-card")
    }

    func test17_goal4_shop() {
        app.launch()
        dismissTour()
        openCard("Groceries")
        snap("17a-groceries")
        tapButton("Complete milk"); Thread.sleep(forTimeInterval: 1.2)
        snap("17b-checked-milk")
        for item in ["eggs", "bread", "coffee"] { tapButton("Complete \(item)"); Thread.sleep(forTimeInterval: 1.2) }
        snap("17c-checked-4")
        let un = app.buttons.matching(NSPredicate(format: "label CONTAINS 'bread' AND NOT (label BEGINSWITH 'Complete')")).firstMatch
        print("REVIEW: uncheck control '\(un.label)'")
        if un.exists { un.tap() } else { print("REVIEW: no uncheck for bread") }
        Thread.sleep(forTimeInterval: 1.2)
        snap("17d-unchecked-bread")
        tapButton("Collapse list"); Thread.sleep(forTimeInterval: 1)
        snap("17e-collapsed")
        smartAdd("Return bottles", step: "17f-second-task", acceptSuggestion: false)
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("17g-after-second-task")
    }

    func test18_goal5_party() {
        app.launch()
        dismissTour()
        openCard("Office Christmas Party")
        smartAdd("Secret Santa gift by Dec 18", step: "18a-santa")
        if app.buttons["Back to This Week"].exists { snap("18a-santa-moved"); tapButton("Back to This Week"); Thread.sleep(forTimeInterval: 1) }
        smartAdd("Bake cookies Dec 19", step: "18b-cookies")
        if app.buttons["Back to This Week"].exists { snap("18b-cookies-moved"); tapButton("Back to This Week"); Thread.sleep(forTimeInterval: 1) }
        smartAdd("Cookie recipe https://www.example.com/sugar-cookies", step: "18c-recipe")
        if app.buttons["Back to This Week"].exists { snap("18c-recipe-moved"); tapButton("Back to This Week"); Thread.sleep(forTimeInterval: 1) }
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("18d-party-card")
    }

    func test19_goal5_recipeAndWeeks() {
        app.launch()
        dismissTour()
        openCard("Office Christmas Party")
        smartAdd("Cookie recipe https://www.example.com/sugar-cookies", step: "19a-recipe")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("19b-party-card")
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8) }
        for (i, wk) in ["dec07", "dec14", "dec21", "dec28", "jan04"].enumerated() {
            tapButton("Next week"); Thread.sleep(forTimeInterval: 1.2)
            if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6) }
            snap("19c\(i)-week-\(wk)")
            let party = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Office Christmas Party'")).firstMatch
            print("REVIEW: \(wk) party: \(party.exists ? party.label : "NO CARD")")
            let bills = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Bills'")).firstMatch
            print("REVIEW: \(wk) bills: \(bills.exists ? bills.label : "NO CARD")")
        }
        tapButton("This Week"); Thread.sleep(forTimeInterval: 1)
        snap("19d-back-this-week")
    }

    func test20_goal5_recipe() {
        app.launch()
        dismissTour()
        openCard("Office Christmas Party")
        smartAdd("Cookie recipe https://www.example.com/sugar-cookies", step: "20a-recipe")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 2.5)
        snap("20b-party-card")
    }

    func printCardOrder(_ tag: String) {
        let cards = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open ' AND NOT (label BEGINSWITH 'Open all') AND NOT (label BEGINSWITH 'Open link')"))
        var rows: [(CGFloat, CGFloat, String)] = []
        for i in 0..<cards.count { let c = cards.element(boundBy: i); rows.append((c.frame.minY, c.frame.minX, String(c.label.prefix(30)))) }
        rows.sort { $0.0 == $1.0 ? $0.1 < $1.1 : $0.0 < $1.0 }
        print("REVIEW: order \(tag): " + rows.map { $0.2 }.joined(separator: " | "))
    }

    func test21_goal6_order() {
        app.launch()
        dismissTour()
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6) }
        tapButton("Edit"); Thread.sleep(forTimeInterval: 0.8)
        for name in ["Puerto Rico Trip", "Bills", "Groceries"] {
            let p = app.buttons["Pin \(name) to the top"].firstMatch
            if p.exists { if !p.isHittable { app.swipeUp() }; p.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: no pin for \(name)") }
            snap("21a-pinned-\(name.prefix(5))")
        }
        printCardOrder("after pins")
        addCategory("Kids School", step: "21b-kids")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8) }
        tapButton("Done Editing"); Thread.sleep(forTimeInterval: 1)
        printCardOrder("after new category")
        snap("21c-main-after")
    }

    func test22_goal6_drag() {
        app.launch()
        dismissTour()
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6) }
        printCardOrder("start")
        tapButton("Edit"); Thread.sleep(forTimeInterval: 0.8)
        let trip = app.otherElements.matching(NSPredicate(format: "label BEGINSWITH 'Puerto Rico Trip,'")).firstMatch
        let bills = app.otherElements.matching(NSPredicate(format: "label BEGINSWITH 'Bills,'")).firstMatch
        if trip.exists && bills.exists {
            let from = trip.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            let to = bills.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5))
            from.press(forDuration: 1.0, thenDragTo: to)
            Thread.sleep(forTimeInterval: 1.2)
        } else { print("REVIEW: cards not found for drag") }
        snap("22a-after-drag")
        tapButton("Done Editing"); Thread.sleep(forTimeInterval: 1)
        printCardOrder("after drag")
        snap("22b-main-after-drag")
    }

    /// Swipes a row left, as a finger would, starting near its right edge.
    func swipeRowLeft(_ text: String) {
        let t = app.staticTexts[text].firstMatch
        guard t.exists else { print("REVIEW: no row \(text)"); return }
        let y = t.frame.midY
        let win = app.windows.firstMatch
        let start = win.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0)).withOffset(CGVector(dx: 340, dy: y))
        let end = win.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0)).withOffset(CGVector(dx: 180, dy: y))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0.1)
        Thread.sleep(forTimeInterval: 0.8)
    }

    func test23_goal7_thursday() {
        launch(on: "2026-12-03")
        dismissTour()
        snap("23a-thursday-main")
        printCardOrder("thursday")
        openCard("Bills")
        let typeAmt = app.buttons["Type an amount"].firstMatch
        if typeAmt.exists { typeAmt.tap(); Thread.sleep(forTimeInterval: 0.8); app.textFields.firstMatch.typeText("60"); snap("23b-typed-60"); tapButton("Done") } else { print("REVIEW: no type amount") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("23c-dining-105")
        tapButton("Complete Netflix every month on the 3rd"); Thread.sleep(forTimeInterval: 1.2)
        snap("23d-netflix-checked")
        tapButton("Close Bills"); Thread.sleep(forTimeInterval: 0.8)
        openCard("Groceries")
        let fold = app.buttons["Fold Grocery list"].firstMatch
        if fold.exists && fold.label != "Collapse list" { fold.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("23e-groceries-open")
        swipeRowLeft("rice")
        snap("23f-swiped-rice")
    }

    func test24_goal7_deleteUndo() {
        launch(on: "2026-12-03")
        dismissTour()
        openCard("Groceries")
        let fold = app.buttons["Fold Grocery list"].firstMatch
        if fold.exists && fold.label != "Collapse list" { fold.tap(); Thread.sleep(forTimeInterval: 0.8) }
        swipeRowLeft("rice")
        tapButton("Delete"); Thread.sleep(forTimeInterval: 1)
        snap("24a-rice-deleted")
        swipeRowLeft("chicken")
        tapButton("Delete"); Thread.sleep(forTimeInterval: 0.6)
        snap("24b-chicken-deleted")
        let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Undo'")).firstMatch
        if undo.exists { print("REVIEW: undo '\(undo.label)' hittable \(undo.isHittable)"); undo.tap() } else { print("REVIEW: no undo visible") }
        Thread.sleep(forTimeInterval: 1)
        snap("24c-after-undo")
    }

    func test25_goal8_seasonal() {
        launch(on: "2026-12-03")
        dismissTour()
        tapButton("Settings"); Thread.sleep(forTimeInterval: 1)
        snap("25a-settings")
        let seas = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Seasonal'")).firstMatch
        print("REVIEW: seasonal row '\(seas.label)'")
        seas.tap(); Thread.sleep(forTimeInterval: 1.5)
        snap("25b-seasonal-picked")
        let done = app.buttons["Done"].firstMatch
        if done.exists { done.tap() } else { app.swipeDown() }
        Thread.sleep(forTimeInterval: 1.5)
        snap("25c-main-seasonal")
        openCard("Bills"); snap("25d-bills-seasonal")
        tapButton("Close Bills"); Thread.sleep(forTimeInterval: 0.6)
        openCard("Groceries"); snap("25e-groceries-seasonal")
        tapButton("Close Groceries"); Thread.sleep(forTimeInterval: 0.6)
        openCard("Puerto Rico Trip"); snap("25f-trip-seasonal")
        tapButton("Close Puerto Rico Trip"); Thread.sleep(forTimeInterval: 0.6)
        openCard("Office Christmas Party"); app.swipeUp(); snap("25g-party-seasonal")
        try? app.performAccessibilityAudit(for: [.contrast]) { issue in
            print("REVIEW: audit \(issue.compactDescription) [\(issue.element?.label ?? "")]"); return true }
    }

    func test26_goal9_monday() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 2)
        snap("26a-monday-launch")
        app.swipeUp(); snap("26b-monday-scrolled")
        app.swipeUp(); snap("26c-monday-scrolled2")
    }

    func test27_goal9_rollup() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 2)
        for tab in ["Done", "Goals", "Left Behind"] {
            let b = app.buttons[tab].firstMatch
            if b.exists { b.tap(); Thread.sleep(forTimeInterval: 1); snap("27a-rollup-\(tab.replacingOccurrences(of: " ", with: ""))") } else { print("REVIEW: no tab \(tab)") }
        }
        let close = app.buttons.matching(NSPredicate(format: "label == 'Done' OR label == 'Close'")).allElementsBoundByIndex.last
        print("REVIEW: buttons near top: " + app.buttons.allElementsBoundByIndex.filter { $0.frame.minY < 120 && $0.frame.minY > 40 }.map { $0.label }.joined(separator: ","))
        let check = app.buttons.allElementsBoundByIndex.filter { $0.frame.minY < 120 && $0.frame.minX > 300 }.first
        if let c = check { c.tap() } else { close?.tap() }
        Thread.sleep(forTimeInterval: 1.2)
        snap("27b-monday-main")
        printCardOrder("monday")
        openCard("Bills"); snap("27c-monday-bills"); tapButton("Close Bills"); Thread.sleep(forTimeInterval: 0.6)
        openCard("Puerto Rico Trip"); snap("27d-monday-trip"); tapButton("Close Puerto Rico Trip"); Thread.sleep(forTimeInterval: 0.6)
        openCard("Groceries")
        let fold = app.buttons["Fold Grocery list"].firstMatch
        if fold.exists && fold.label != "Collapse list" { fold.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("27e-monday-groceries"); tapButton("Close Groceries"); Thread.sleep(forTimeInterval: 0.6)
        openCard("Office Christmas Party"); app.swipeUp(); snap("27f-monday-party")
    }

    func test28_goal9_findRollup() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6) }
        tapButton("This Week"); Thread.sleep(forTimeInterval: 1.2)
        snap("28a-this-week-button")
        for tab in ["Done", "Goals", "Left Behind", "Carried Over"] {
            let b = app.buttons.matching(NSPredicate(format: "label == %@", tab)).allElementsBoundByIndex.last
            if let b = b, b.exists, b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 1); snap("28b-tab-\(tab.replacingOccurrences(of: " ", with: ""))") } else { print("REVIEW: no tab \(tab)") }
        }
        print("REVIEW: buttons: " + app.buttons.allElementsBoundByIndex.prefix(60).map { $0.label }.joined(separator: ","))
    }

    func test29_goal9_rollupTries() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        // try 2: the drop-down by the day strip
        let dd = app.buttons["Week days"].firstMatch
        if dd.exists { dd.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("29a-daystrip-dropdown")
        print("REVIEW: after dropdown buttons: " + app.buttons.allElementsBoundByIndex.prefix(40).map { $0.label }.joined(separator: ","))
        let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Last Week'")).firstMatch
        if lw.exists && lw.isHittable { lw.tap(); Thread.sleep(forTimeInterval: 1.2); snap("29b-last-week-from-dropdown")
            for tab in ["Done", "Goals", "Left Behind"] {
                let b = app.buttons.matching(NSPredicate(format: "label == %@", tab)).allElementsBoundByIndex.last
                if let b = b, b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 1); snap("29c-tab-\(tab.replacingOccurrences(of: " ", with: ""))") }
            }
        }
    }

    func test30_goal10_dec15() {
        launch(on: "2026-12-15")
        Thread.sleep(forTimeInterval: 2)
        snap("30a-dec15-launch")
        app.swipeUp(); snap("30b-dec15-rollup-scrolled")
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close' AND identifier == 'checkmark'")).firstMatch
        if close.exists { close.tap(); Thread.sleep(forTimeInterval: 1) }
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("30c-dec15-main")
        printCardOrder("dec15")
        openCard("Bills"); snap("30d-dec15-bills")
        let el = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Complete Electric'")).firstMatch
        if el.exists { el.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("REVIEW: no electric on dec 15") }
        snap("30e-dec15-electric-paid")
        tapButton("Close Bills"); Thread.sleep(forTimeInterval: 0.6)
        openCard("Office Christmas Party"); app.swipeUp(); snap("30f-dec15-party")
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6) }
        for wk in ["dec21", "dec28", "jan04", "jan11"] {
            tapButton("Next week"); Thread.sleep(forTimeInterval: 1.2)
            let bills = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Bills'")).firstMatch
            print("REVIEW: \(wk) bills: \(bills.exists ? bills.label : "NO CARD")")
            let party = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Office Christmas Party'")).firstMatch
            print("REVIEW: \(wk) party: \(party.exists ? party.label : "NO CARD")")
        }
        snap("30g-jan11-main")
        openCard("Bills"); snap("30h-jan11-bills")
    }

    func test31_help_and_january() {
        // Help first, on the current day (Dec 15)
        launch(on: "2026-12-15")
        Thread.sleep(forTimeInterval: 1.5)
        tapButton("Settings"); Thread.sleep(forTimeInterval: 1)
        let help = app.buttons["How to Use Tasquel"].firstMatch
        if !help.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5) }
        help.tap(); Thread.sleep(forTimeInterval: 1.2)
        snap("31a-help")
        for i in 1...6 { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5); snap("31a-help-\(i)") }
        app.terminate()
        // Then January comes: Tuesday Jan 12, 2027
        launch(on: "2027-01-12")
        Thread.sleep(forTimeInterval: 2)
        snap("31b-jan12-launch")
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close' AND identifier == 'checkmark'")).firstMatch
        if close.exists { close.tap(); Thread.sleep(forTimeInterval: 1) }
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("31c-jan12-main")
        openCard("Bills"); snap("31d-jan12-bills")
    }
}
