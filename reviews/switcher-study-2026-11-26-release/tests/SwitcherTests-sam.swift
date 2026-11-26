import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-sam-release"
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
    }

    // First minute: watch the whole tour, then look around without doing anything.
    func test01_tourAndLook() {
        app.launch()
        snap("01a-tour-1")
        for i in 2...6 {
            if app.buttons["Next"].waitForExistence(timeout: 3) && app.buttons["Next"].isHittable {
                app.buttons["Next"].tap()
                snap("01a-tour-\(i)")
            } else { break }
        }
        dismissTour()
        snap("01b-main")
        // Open Edit to see what it offers
        if tapButton("Edit") { snap("01c-edit") ; tapButton("Done") }
        snap("01d-after-edit")
        if tapButton("Settings") { snap("01e-settings") }
    }

    // Settings: look at the whole list (looking for Help). Then goal 1: try Add Category.
    func test02_settingsAndAddCategory() {
        app.launch()
        dismissTour()
        if app.buttons["Done Editing"].exists { app.buttons["Done Editing"].tap() }
        tapButton("Settings")
        let list = app.collectionViews.firstMatch
        for i in 1...6 {
            list.swipeUp()
            snap("02a-settings-scroll-\(i)")
        }
        // close settings
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        tapButton("Edit")
        tapButton("Add Category")
        snap("02b-add-category")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) {
            tf.tap()
            tf.typeText("School")
            snap("02c-typed-school")
        }
    }

    /// Taps the first hittable button among these labels. Returns the label tapped.
    @discardableResult
    func tapFirst(_ labels: [String]) -> String? {
        for l in labels {
            let b = app.buttons[l].firstMatch
            if b.exists && b.isHittable { b.tap(); return l }
        }
        print("REVIEW: none of \(labels) hittable")
        return nil
    }

    // Goal 1: make School, Home, Self.
    func test03_goal1_sections() {
        app.launch()
        dismissTour()
        if !app.buttons["Done Editing"].exists { tapButton("Edit") }
        tapButton("Add Category")
        tapButton("Create New Category")
        snap("03a-create-new")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) {
            tf.tap()
            tf.typeText("School")
            snap("03b-typed-school")
            let t = tapFirst(["Add", "Save", "Create", "Done"])
            print("REVIEW: tapped \(t ?? "nil") to save School")
            snap("03c-after-save-school")
        }
    }

    /// The hittable button with this label whose top lies between minY and maxY.
    func button(_ label: String, minY: CGFloat, maxY: CGFloat) -> XCUIElement? {
        let all = app.buttons.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex
        return all.first { $0.frame.minY >= minY && $0.frame.minY <= maxY && $0.isHittable }
    }

    func closeKeyboardTip() {
        let c = app.buttons["Continue"]
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    func test04_goal1_makeThree() {
        app.launch()
        dismissTour()
        closeKeyboardTip()
        if !app.buttons["Done Editing"].exists { tapButton("Edit") }
        if !app.staticTexts["Create New"].exists { tapButton("Add Category") }
        let icons = ["School": "book", "Home": "house", "Self": "heart"]
        for name in ["School", "Home", "Self"] {
            if app.buttons["Create New Category"].exists { tapButton("Create New Category") }
            let tf = app.textFields["Category name"].firstMatch
            guard tf.waitForExistence(timeout: 3) else { snap("04x-no-field-\(name)"); continue }
            if tf.isHittable { tf.tap() }
            closeKeyboardTip()
            if let v = tf.value as? String, !v.isEmpty, v != "Category name" {
                // clear leftovers
                tf.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count))
            }
            tf.typeText(name)
            if let ic = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).allElementsBoundByIndex.first(where: { $0.isHittable }) {
                ic.tap()
                let item = app.buttons.matching(identifier: icons[name]!).firstMatch
                if item.waitForExistence(timeout: 2) && item.isHittable { item.tap() } else { print("REVIEW: icon \(icons[name]!) not hittable") }
                Thread.sleep(forTimeInterval: 0.5)
            }
            snap("04b-typed-\(name)")
            if let add = button("Add Category", minY: 150, maxY: 500) { add.tap() } else { print("REVIEW: no sheet Add Category for \(name)") }
            snap("04c-added-\(name)")
        }
        if let done = button("Done", minY: 40, maxY: 140) { done.tap() }
        snap("04d-after-sheet")
        var first = true
        for name in ["Errands", "Work", "Fitness", "Study"] {
            let d = app.buttons["Delete \(name)"].firstMatch
            if d.waitForExistence(timeout: 2) && d.isHittable {
                d.tap()
                if first { snap("04e-delete-\(name)"); first = false }
                for l in ["Delete", "Delete Category", "Remove"] {
                    let b = app.buttons[l].firstMatch
                    if b.exists && b.isHittable { b.tap(); break }
                }
                Thread.sleep(forTimeInterval: 0.6)
            } else { print("REVIEW: no Delete \(name)") }
        }
        snap("04f-after-deletes")
        tapFirst(["Done Editing"])
        snap("04g-main-sections")
    }

    // Goal 1 cont.: remove the sample sections I don't use. Then peek into School.
    func test05_goal1_deleteDefaults() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        var first = true
        for name in ["Errands", "Work", "Fitness", "Study"] {
            let d = app.buttons["Delete \(name)"].firstMatch
            if d.waitForExistence(timeout: 2) && d.isHittable {
                d.tap()
                if first { snap("05a-delete-\(name)"); first = false }
                for l in ["Delete", "Delete Category", "Remove"] {
                    let b = app.buttons[l].firstMatch
                    if b.exists && b.isHittable { b.tap(); break }
                }
                Thread.sleep(forTimeInterval: 0.8)
            } else { print("REVIEW: no Delete \(name)") }
        }
        snap("05b-after-deletes")
        tapFirst(["Done Editing"])
        snap("05c-main-sections")
        let school = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open School'")).firstMatch
        if school.waitForExistence(timeout: 3) { school.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("05d-school-open")
    }

    func openCard(_ name: String) {
        if app.buttons["Close \(name)"].exists { return }
        let c = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if c.waitForExistence(timeout: 3) { c.tap(); Thread.sleep(forTimeInterval: 1.0) } else { print("REVIEW: no card \(name)") }
    }

    /// The text input that has keyboard focus (field or view).
    func focusedInput() -> XCUIElement? {
        let p = NSPredicate(format: "hasKeyboardFocus == true")
        for _ in 0..<8 {
            let f = app.textFields.matching(p).firstMatch
            if f.exists { return f }
            let v = app.textViews.matching(p).firstMatch
            if v.exists { return v }
            Thread.sleep(forTimeInterval: 0.4)
        }
        return nil
    }

    // Goal 2: first task, written the way I write it in my spread.
    func test06_goal2_firstTask() {
        app.launch()
        dismissTour()
        openCard("School")
        tapButton("Add task")
        snap("06a-add-task")
        guard let input = focusedInput() else { print("REVIEW: no focused input"); return }
        closeKeyboardTip()
        input.typeText("Grade essays by Friday")
        Thread.sleep(forTimeInterval: 0.5)
        snap("06b-typed-grade")
        let sp = app.buttons.matching(NSPredicate(format: "identifier CONTAINS 'sparkle' OR label CONTAINS[c] 'sparkle' OR label CONTAINS[c] 'set it up'")).allElementsBoundByIndex.first { $0.isHittable }
        if let sp = sp {
            print("REVIEW: sparkles button: \(sp.label) / \(sp.identifier)")
        }
        input.typeText("\n")
        Thread.sleep(forTimeInterval: 1.0)
        snap("06c-after-return")
    }

    /// Adds tasks to an open card, one line at a time, waiting for the app after each.
    func addTasks(_ card: String, _ lines: [String], shot: String) {
        openCard(card)
        let add = app.buttons.matching(NSPredicate(format: "label == 'Add task'")).allElementsBoundByIndex.first { $0.isHittable }
        let tfa = app.textFields["Add task"].firstMatch
        if tfa.exists && tfa.isHittable { tfa.tap() } else if let add = add { add.tap() } else {
            let tf = app.textFields["Add task"].firstMatch
            if tf.exists { tf.tap() } else { print("REVIEW: no Add task in \(card)") }
        }
        closeKeyboardTip()
        var i = 0
        for line in lines {
            i += 1
            guard let input = focusedInput() else { print("REVIEW: lost focus before \(line)"); snap("\(shot)-lostfocus-\(i)"); return }
            input.typeText(line)
            Thread.sleep(forTimeInterval: 0.4)
            input.typeText("\n")
            Thread.sleep(forTimeInterval: 3.5)
        }
        snap(shot)
    }

    func hideKeyboard() {
        let d = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if d.exists && d.isHittable { d.tap(); Thread.sleep(forTimeInterval: 0.6) }
    }

    func closeCard(_ name: String) {
        let c = app.buttons["Close \(name)"].firstMatch
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
    }

    // Goal 2: the rest of my spread.
    func test07_goal2_spread() {
        app.launch()
        dismissTour()
        addTasks("School", ["Parent conferences Thursday", "Copy lab handouts"], shot: "07a-school")
        hideKeyboard()
        snap("07b-school-done")
        closeCard("School")
        addTasks("Home", ["Laundry", "Groceries: milk, eggs, coffee, apples"], shot: "07c-home")
        hideKeyboard()
        snap("07d-home-done")
        closeCard("Home")
        addTasks("Appointments", ["Dentist Dec 17"], shot: "07e-appointments")
        hideKeyboard()
        snap("07f-appointments-done")
        closeCard("Appointments")
        snap("07g-overview")
        tapButton("Open all cards")
        Thread.sleep(forTimeInterval: 1)
        snap("07h-all-open")
    }

    /// The button with this label prefix on the same row as the text `rowText`.
    func rowButton(_ prefix: String, row rowText: String) -> XCUIElement? {
        let t = app.staticTexts[rowText].firstMatch
        guard t.exists else { print("REVIEW: no row \(rowText)"); return nil }
        let y = t.frame.midY
        let all = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).allElementsBoundByIndex
        return all.min { abs($0.frame.midY - y) < abs($1.frame.midY - y) }
    }

    // Goal 2 cont.: the dentist date, and groceries as a list.
    func test08_goal2_fixups() {
        app.launch()
        dismissTour()
        tapButton("Close all cards", timeout: 2)
        openCard("Appointments")
        snap("08a-appointments")
        let sd = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Set date to'")).firstMatch
        if sd.exists && sd.isHittable { sd.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("08b-dentist-set-date")
        closeCard("Appointments")
        openCard("Home")
        if let opt = rowButton("Task options", row: "Groceries: milk, eggs, coffee, apples") {
            opt.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("08c-groceries-options")
        }
    }

    func goThisWeek() {
        if app.staticTexts["Week of Dec 7"].exists { return }
        let b = app.buttons.matching(NSPredicate(format: "label == 'This Week' OR label == 'Back to This Week'")).allElementsBoundByIndex.first { $0.isHittable }
        b?.tap(); Thread.sleep(forTimeInterval: 1)
    }

    // Goal 2 cont.: back to this week, make Groceries a list.
    func test09_goal2_groceriesList() {
        app.launch()
        dismissTour()
        snap("09a-launch")
        goThisWeek()
        openCard("Home")
        snap("09b-home-this-week")
        if let opt = rowButton("Task options", row: "Groceries: milk, eggs, coffee, apples") {
            opt.tap()
            Thread.sleep(forTimeInterval: 1)
            tapButton("List")
            Thread.sleep(forTimeInterval: 0.8)
            snap("09c-list-picked")
            tapButton("Done")
            Thread.sleep(forTimeInterval: 1)
            snap("09d-after-done")
        }
    }

    // Goal 2 cont.: rename the list to "Groceries" and put the four items in it.
    func test10_goal2_groceryItems() {
        app.launch()
        dismissTour()
        goThisWeek()
        openCard("Home")
        let long = "Groceries: milk, eggs, coffee, apples"
        let t = app.staticTexts[long].firstMatch
        if t.exists { t.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("10a-tap-title")
        if let f = focusedInput() {
            let v = (f.value as? String) ?? ""
            print("REVIEW: editing value '\(v)'")
            if v.hasPrefix("Groceries") {
                f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count - "Groceries".count))
                Thread.sleep(forTimeInterval: 0.5)
                f.typeText("\n")
                Thread.sleep(forTimeInterval: 1)
            }
        }
        hideKeyboard()
        snap("10b-renamed")
        let addItem = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add item' OR label BEGINSWITH 'Add Item'")).allElementsBoundByIndex.first { $0.isHittable }
        if let a = addItem { a.tap() } else {
            let tf = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Add Item'")).firstMatch
            if tf.exists { tf.tap() } else { print("REVIEW: no Add Item") }
        }
        Thread.sleep(forTimeInterval: 0.6)
        snap("10c-add-item")
        if let f = focusedInput() {
            for item in ["milk", "eggs", "coffee", "apples"] {
                f.typeText(item); Thread.sleep(forTimeInterval: 0.3)
                (focusedInput() ?? f).typeText("\n"); Thread.sleep(forTimeInterval: 1.0)
            }
        }
        snap("10d-items-typed")
        hideKeyboard()
        snap("10e-home-list")
    }

    // Goal 3: a "Books to read" collection. Try the sparkles, then read Help about keeping things.
    func test11_goal3_books() {
        app.launch()
        dismissTour()
        goThisWeek()
        tapButton("Close all cards", timeout: 2)
        openCard("Self")
        let tfa = app.textFields["Add task"].firstMatch
        if tfa.exists && tfa.isHittable { tfa.tap() } else { tapButton("Add task") }
        guard let f = focusedInput() else { print("REVIEW: no input"); return }
        f.typeText("Books to read: Klara and the Sun, Project Hail Mary, The Overstory")
        Thread.sleep(forTimeInterval: 0.6)
        snap("11a-books-typed")
        let sp = app.buttons["Smart Add"].firstMatch
        if sp.exists && sp.isHittable { sp.tap() } else { print("REVIEW: no Smart Add button") }
        Thread.sleep(forTimeInterval: 4)
        snap("11b-books-smart-add")
        hideKeyboard()
        snap("11c-self-card")
        // Help
        tapButton("Settings")
        let help = app.buttons["How to Use Tasquel"].firstMatch
        var tries = 0
        while !(help.exists && help.isHittable) && tries < 6 { app.collectionViews.firstMatch.swipeUp(); tries += 1 }
        help.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("11d-help-1")
        for i in 2...9 {
            app.swipeUp()
            snap("11d-help-\(i)")
        }
    }

    func closeSheets() {
        for _ in 0..<3 {
            if let d = button("Done", minY: 40, maxY: 140) { d.tap(); Thread.sleep(forTimeInterval: 1) } else { break }
        }
    }

    // Goal 4: this week's appointments beside my tasks, like my margin.
    func test12_goal4_calendar() {
        app.launch()
        dismissTour()
        closeSheets()
        goThisWeek()
        tapButton("Settings")
        let sw = app.switches["Show Calendar Events"].firstMatch
        var tries = 0
        while !(sw.exists && sw.isHittable) && tries < 5 { app.collectionViews.firstMatch.swipeUp(); tries += 1 }
        snap("12a-settings-calendar")
        if sw.exists { sw.switches.firstMatch.exists ? sw.switches.firstMatch.tap() : sw.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("12b-after-toggle")
        for l in ["Allow Full Access", "Allow", "OK", "Continue"] {
            let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
            let b = springboard.alerts.buttons[l]
            if b.exists { b.tap(); break }
        }
        Thread.sleep(forTimeInterval: 1)
        snap("12c-after-permission")
        closeSheets()
        snap("12d-main")
        let cal = app.buttons.matching(identifier: "calendar").allElementsBoundByIndex.first { $0.isHittable && $0.frame.minY > 700 }
        cal?.tap()
        Thread.sleep(forTimeInterval: 1.5)
        snap("12e-calendar-button")
    }

    // Goal 4 cont.: open the calendar button, and the days drop-down.
    func test13_goal4_events() {
        app.launch()
        dismissTour()
        closeSheets()
        goThisWeek()
        tapButton("Calendar and events")
        Thread.sleep(forTimeInterval: 1.5)
        snap("13a-events")
        app.swipeUp()
        snap("13b-events-scrolled")
        closeSheets()
        // try the days strip under the week name
        let days = app.buttons["Week days"].firstMatch
        if days.exists { days.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("13c-days-dropdown")
        if days.exists && days.isHittable { days.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("13d-closed")
    }

    // Goal 4 cont. (an appointment that isn't in my phone calendar) and goal 5 (report cards, week after next).
    func test14_goal5_reportCards() {
        app.launch()
        dismissTour()
        closeSheets()
        goThisWeek()
        addTasks("Appointments", ["Staff meeting Friday 3:30pm"], shot: "14a-appt-staff-meeting")
        hideKeyboard()
        snap("14b-appointments")
        closeCard("Appointments")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1)
        snap("14c-next-week")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1)
        snap("14d-week-after-next")
        addTasks("School", ["Report cards"], shot: "14e-report-cards-added")
        hideKeyboard()
        snap("14f-week-after-next-school")
        goThisWeek()
        snap("14g-back-this-week")
        let days = app.buttons["Week days"].firstMatch
        if days.exists { days.tap(); Thread.sleep(forTimeInterval: 1.2) }
        tapButton("Later")
        Thread.sleep(forTimeInterval: 0.8)
        snap("14h-later")
        if days.exists && days.isHittable { days.tap() }
    }

    // Goal 6: rent on the 1st, every month.
    func test15_goal6_rent() {
        app.launch()
        dismissTour()
        closeSheets()
        goThisWeek()
        tapButton("Close all cards", timeout: 2)
        openCard("Home")
        let tfa = app.textFields["Add task"].firstMatch
        if tfa.exists && tfa.isHittable { tfa.tap() } else { tapButton("Add task") }
        guard let f = focusedInput() else { print("REVIEW: no input"); return }
        f.typeText("Pay rent on the 1st")
        Thread.sleep(forTimeInterval: 0.6)
        let sp = app.buttons["Smart Add"].firstMatch
        if sp.exists && sp.isHittable { sp.tap() } else { print("REVIEW: no Smart Add button") }
        Thread.sleep(forTimeInterval: 4)
        snap("15a-rent-smart-add")
        hideKeyboard()
        snap("15b-home")
    }

    // Goal 6 cont.: accept "every month". Goal 7: the volcano video with School.
    func test16_goal6_7_rentVideo() {
        app.launch()
        dismissTour()
        closeSheets()
        goThisWeek()
        openCard("Home")
        let sd = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Set date to'")).firstMatch
        if sd.waitForExistence(timeout: 2) && sd.isHittable { sd.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("REVIEW: no Set date for rent") }
        snap("16a-rent-set")
        for l in ["OK"] { let b = app.buttons[l].firstMatch; if b.exists && b.isHittable { snap("16a2-rent-dialog"); b.tap() } }
        goThisWeek()
        openCard("Home")
        app.swipeUp()
        snap("16b-home-rent")
        closeCard("Home")
        tapButton("Close all cards", timeout: 1)
        addTasks("School", ["Volcano demo https://www.youtube.com/watch?v=Xq3mTb8bR2c"], shot: "16c-volcano-added")
        hideKeyboard()
        snap("16d-school-volcano")
    }

    func pickAppearance(_ name: String, shot: String) {
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 0.8)
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).allElementsBoundByIndex.first { $0.isHittable }
        if let b = b { b.tap() } else { print("REVIEW: no appearance \(name)") }
        Thread.sleep(forTimeInterval: 1.0)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let ok = springboard.alerts.buttons["OK"]
        if ok.waitForExistence(timeout: 2) { snap("\(shot)-icon-alert"); ok.tap() }
        snap("\(shot)-settings")
        closeSheets()
        // in Retro the close button may be labelled differently
        if app.staticTexts["Settings"].exists { tapFirst(["Close", "Done", "X", "Back"]) }
        Thread.sleep(forTimeInterval: 0.8)
        snap(shot)
    }

    // Goal 7 cont.: hold the link. Goal 8: how it can look.
    func test17_goal8_looks() {
        app.launch()
        dismissTour()
        closeSheets()
        goThisWeek()
        openCard("School")
        let link = app.buttons["Open link Volcano demo"].firstMatch
        if link.exists && link.isHittable {
            link.press(forDuration: 1.5)
            Thread.sleep(forTimeInterval: 0.8)
            snap("17a-link-held")
            // dismiss the menu without choosing anything that opens it
            app.staticTexts["Week of Dec 7"].firstMatch.tap()
            Thread.sleep(forTimeInterval: 0.8)
        }
        snap("17b-after-hold")
        tapButton("Open all cards", timeout: 2)
        pickAppearance("Retro", shot: "17c-retro")
        pickAppearance("Seasonal", shot: "17d-seasonal")
        pickAppearance("Light", shot: "17e-light")
    }

    func complete(_ name: String) {
        let b = app.buttons["Complete \(name)"].firstMatch
        if b.waitForExistence(timeout: 2) {
            if !b.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5) }
            if b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: Complete \(name) not hittable") }
        } else { print("REVIEW: no Complete \(name)") }
    }

    // Day one, later: tick off what I did today, and settle on the look I like.
    func test18_day1_tickAndLook() {
        app.launch()
        dismissTour()
        closeSheets()
        goThisWeek()
        tapButton("Close all cards", timeout: 1)
        openCard("School")
        complete("Copy lab handouts")
        snap("18a-school-ticked")
        closeCard("School")
        openCard("Home")
        complete("Laundry")
        // list items
        for item in ["milk", "eggs"] {
            let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Complete \(item)")).firstMatch
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.6) } else {
                let t = app.staticTexts[item].firstMatch
                print("REVIEW: no complete button for \(item); text exists \(t.exists)")
            }
        }
        snap("18b-home-ticked")
        closeCard("Home")
        pickAppearance("Seasonal", shot: "18c-seasonal-chosen")
        tapButton("Open all cards", timeout: 2)
        snap("18d-day1-end-top")
        app.swipeUp()
        snap("18e-day1-end-bottom")
    }

    // Goal 9: Monday, Dec 14. Migration night. First look only.
    func test19_monday_firstLook() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1.5)
        snap("19a-monday-open")
        app.swipeUp()
        snap("19b-monday-scrolled")
    }

    /// Opens the Last Week review if it isn't showing (from the days drop-down).
    func openLastWeek() {
        if app.staticTexts["Last Week"].exists { return }
        let days = app.buttons["Week days"].firstMatch
        if days.exists { days.tap(); Thread.sleep(forTimeInterval: 1.2) }
        let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Last Week'")).allElementsBoundByIndex.first { $0.isHittable }
        if let lw = lw { lw.tap() } else {
            app.swipeUp()
            let lw2 = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Last Week'")).allElementsBoundByIndex.first { $0.isHittable }
            if let lw2 = lw2 { lw2.tap() } else { print("REVIEW: no Last Week in drop-down") }
        }
        Thread.sleep(forTimeInterval: 1.2)
    }

    // Goal 9: the migration. Look at each tab, bring back the essays, cross out the rest.
    func test20_monday_migrate() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1.5)
        print("REVIEW: review showing on 2nd open: \(app.staticTexts["Last Week"].exists)")
        snap("20a-second-open")
        openLastWeek()
        for tab in ["Done", "Carried Over"] {
            let b = app.buttons.matching(NSPredicate(format: "label == %@", tab)).allElementsBoundByIndex.first { $0.isHittable && $0.frame.minY > 300 }
            b?.tap(); Thread.sleep(forTimeInterval: 0.8)
            snap("20b-tab-\(tab.replacingOccurrences(of: " ", with: ""))")
        }
        let lb = app.buttons.matching(NSPredicate(format: "label == 'Left Behind'")).allElementsBoundByIndex.first { $0.isHittable }
        lb?.tap(); Thread.sleep(forTimeInterval: 0.8)
        let bring = app.buttons["Bring Grade essays to this week"].firstMatch
        if bring.exists { if !bring.isHittable { app.swipeUp() }; bring.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("REVIEW: no Bring Grade essays") }
        snap("20c-after-bring")
        tapFirst(["Close"])
        Thread.sleep(forTimeInterval: 1)
        snap("20d-week-cards")
        tapButton("Open all cards", timeout: 2)
        snap("20e-all-open-top")
        app.swipeUp()
        snap("20f-all-open-mid")
        app.swipeUp()
        snap("20g-all-open-bottom")
    }

    func smartAdd(_ card: String, _ text: String, shot: String) {
        openCard(card)
        let tfa = app.textFields["Add task"].firstMatch
        if tfa.exists && tfa.isHittable { tfa.tap() } else if !tapButton("Add task") { app.swipeUp(); tapButton("Add task") }
        guard let f = focusedInput() else { print("REVIEW: no input for \(text)"); return }
        f.typeText(text)
        Thread.sleep(forTimeInterval: 0.6)
        let sp = app.buttons["Smart Add"].firstMatch
        if sp.exists && sp.isHittable { sp.tap() } else { print("REVIEW: no Smart Add button") }
        Thread.sleep(forTimeInterval: 4)
        snap(shot)
        hideKeyboard()
    }

    func setMode(_ row: String, _ mode: String, shot: String) {
        if let opt = rowButton("Task options", row: row) {
            opt.tap(); Thread.sleep(forTimeInterval: 1)
            tapButton(mode); Thread.sleep(forTimeInterval: 0.6)
            snap(shot)
            tapButton("Done"); Thread.sleep(forTimeInterval: 1)
        }
    }

    // Goal 9 cont.: cross out, make laundry weekly, plan this week.
    func test21_monday_plan() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1.5)
        closeSheets()
        openLastWeek()
        let co = app.buttons.matching(NSPredicate(format: "label == 'Carried Over'")).allElementsBoundByIndex.first { $0.isHittable }
        co?.tap(); Thread.sleep(forTimeInterval: 0.8)
        snap("21a-carried-over")
        let drop = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Drop' AND label CONTAINS 'Groceries'")).firstMatch
        if drop.exists && drop.isHittable { drop.tap(); Thread.sleep(forTimeInterval: 1) } else {
            print("REVIEW: drop labels: \(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Drop'")).allElementsBoundByIndex.map { $0.label })")
        }
        snap("21b-after-drop")
        for l in ["Drop", "Remove", "Delete"] { let b = app.alerts.buttons[l].firstMatch; if b.exists { b.tap(); snap("21b2-confirmed"); break } }
        tapFirst(["Close"])
        Thread.sleep(forTimeInterval: 1)
        tapButton("Close all cards", timeout: 1)
        snap("21c-cards-after-drop")
        addTasks("Home", ["Laundry"], shot: "21d-laundry-added")
        hideKeyboard()
        setMode("Laundry", "Repeating", shot: "21e-laundry-repeating")
        smartAdd("Home", "Groceries: bread, cheese, bananas", shot: "21f-new-groceries")
        closeCard("Home")
        addTasks("School", ["Science fair permission slips by Friday"], shot: "21g-school-plan")
        hideKeyboard()
        closeCard("School")
        snap("21h-week-planned")
    }

    // Goal 9 cont.: two Groceries lists now. Look at "Duplicate", then cross out the old one from Last Week.
    func test22_monday_duplicateDrop() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1.5)
        closeSheets()
        openCard("Home")
        let dup = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Duplicate'")).allElementsBoundByIndex.first { $0.isHittable }
        if let dup = dup {
            print("REVIEW: duplicate button label: \(dup.label)")
            dup.tap(); Thread.sleep(forTimeInterval: 1)
            snap("22a-duplicate-tapped")
            // close any popup without choosing
            if app.alerts.count > 0 { snap("22a2-duplicate-alert") ; let c = app.alerts.buttons["Cancel"].firstMatch; if c.exists { c.tap() } }
        } else {
            let t = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Duplicate'")).firstMatch
            print("REVIEW: duplicate as text: \(t.exists) \(t.exists ? t.label : "")")
            if t.exists { t.tap(); Thread.sleep(forTimeInterval: 1); snap("22a-duplicate-tapped") }
        }
        snap("22b-home-two-groceries")
        closeCard("Home")
        openLastWeek()
        let co = app.buttons.matching(NSPredicate(format: "label == 'Carried Over'")).allElementsBoundByIndex.first { $0.isHittable }
        co?.tap(); Thread.sleep(forTimeInterval: 0.8)
        // make the sheet tall and scroll to Home
        let grab = app.buttons["Sheet Grabber"].firstMatch
        if grab.exists { grab.swipeUp(); Thread.sleep(forTimeInterval: 0.8) }
        var drop = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Drop' AND label CONTAINS 'Groceries'")).firstMatch
        var tries = 0
        while !(drop.exists && drop.isHittable) && tries < 4 {
            app.swipeUp(); Thread.sleep(forTimeInterval: 0.6); tries += 1
            drop = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Drop' AND label CONTAINS 'Groceries'")).firstMatch
        }
        snap("22c-carried-over-home")
        if drop.exists && drop.isHittable {
            drop.tap(); Thread.sleep(forTimeInterval: 1)
            snap("22d-after-drop")
            for l in ["Drop", "Remove", "Delete"] { let b = app.alerts.buttons[l].firstMatch; if b.exists { b.tap(); Thread.sleep(forTimeInterval: 1); snap("22d2-confirmed"); break } }
        } else { print("REVIEW: no Drop Groceries after scrolling") }
        tapFirst(["Close"])
        Thread.sleep(forTimeInterval: 1)
        openCard("Home")
        snap("22e-home-after-drop")
        app.swipeUp()
        snap("22f-home-after-drop-2")
    }

    // Goal 9 cont.: actually drop the old Groceries (confirm in the popover), then look at Home.
    func test23_monday_dropConfirm() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1.5)
        closeSheets()
        if app.popovers.count > 0 { app.otherElements["PopoverDismissRegion"].firstMatch.tap() }
        tapFirst(["Close"])
        openLastWeek()
        let co = app.buttons.matching(NSPredicate(format: "label == 'Carried Over'")).allElementsBoundByIndex.first { $0.isHittable }
        co?.tap(); Thread.sleep(forTimeInterval: 0.8)
        let grab = app.buttons["Sheet Grabber"].firstMatch
        if grab.exists { grab.swipeUp(); Thread.sleep(forTimeInterval: 0.8) }
        let drop = app.buttons["Drop Groceries"].firstMatch
        if drop.waitForExistence(timeout: 2) && drop.isHittable {
            drop.tap(); Thread.sleep(forTimeInterval: 1)
            let confirm = app.popovers.buttons["Drop"].firstMatch
            if confirm.waitForExistence(timeout: 2) { confirm.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("REVIEW: no popover Drop") }
        } else { print("REVIEW: Drop Groceries not hittable") }
        snap("23a-after-drop-confirmed")
        tapFirst(["Close"])
        Thread.sleep(forTimeInterval: 1)
        openCard("Home")
        snap("23b-home-after-drop")
        app.swipeUp()
        snap("23c-home-after-drop-2")
    }

    // Goal 10: back from winter break, Monday Jan 4, 2027. First look, the review, then the cards.
    func test24_january_firstLook() {
        launch(on: "2027-01-04")
        Thread.sleep(forTimeInterval: 2)
        snap("24a-jan4-open")
        let reviewShown = app.staticTexts["Last Week"].exists
        print("REVIEW: review shown on first open Jan 4: \(reviewShown)")
        if !reviewShown { openLastWeek() }
        let grab = app.buttons["Sheet Grabber"].firstMatch
        if grab.exists { grab.swipeUp(); Thread.sleep(forTimeInterval: 0.8) }
        snap("24b-review-tall")
        for tab in ["Done", "Goals", "Carried Over", "Left Behind"] {
            let b = app.buttons.matching(NSPredicate(format: "label == %@", tab)).allElementsBoundByIndex.first { $0.isHittable && $0.frame.minY > 150 }
            b?.tap(); Thread.sleep(forTimeInterval: 0.8)
            snap("24c-tab-\(tab.replacingOccurrences(of: " ", with: ""))")
            app.swipeUp(); Thread.sleep(forTimeInterval: 0.5)
            snap("24c-tab-\(tab.replacingOccurrences(of: " ", with: ""))-more")
        }
        tapFirst(["Close"])
        Thread.sleep(forTimeInterval: 1)
        if app.popovers.count > 0 { app.otherElements["PopoverDismissRegion"].firstMatch.tap() }
        snap("24d-jan4-cards")
        tapButton("Open all cards", timeout: 2)
        snap("24e-jan4-open-1")
        app.swipeUp(); snap("24e-jan4-open-2")
        app.swipeUp(); snap("24e-jan4-open-3")
        app.swipeUp(); snap("24e-jan4-open-4")
    }

    // Goal 10 cont.: flip back through December like paper pages, find the slips and the dentist.
    func test25_january_flipBack() {
        launch(on: "2027-01-04")
        Thread.sleep(forTimeInterval: 1.5)
        closeSheets()
        tapFirst(["Close"])
        tapButton("Open all cards", timeout: 2)
        let rent = app.buttons["Complete Pay rent"].firstMatch
        if rent.exists { print("REVIEW: Pay rent value = \(String(describing: rent.value))") }
        let rentT = app.staticTexts["Pay rent"].firstMatch
        if rentT.exists { print("REVIEW: Pay rent text value = \(String(describing: rentT.value))") }
        for (i, wk) in ["Dec 28", "Dec 21", "Dec 14"].enumerated() {
            tapButton("Previous week")
            Thread.sleep(forTimeInterval: 1.2)
            tapButton("Open all cards", timeout: 1)
            snap("25a-\(i)-week-\(wk.replacingOccurrences(of: " ", with: ""))")
            app.swipeUp()
            snap("25a-\(i)-week-\(wk.replacingOccurrences(of: " ", with: ""))-more")
            app.swipeDown(); app.swipeDown()
        }
        // in Dec 14: the slips
        let slips = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Science fair'")).firstMatch
        if slips.exists {
            print("REVIEW: slips value = \(String(describing: slips.value))")
            let c = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Complete Science fair'")).firstMatch
            if c.exists { print("REVIEW: slips complete value = \(String(describing: c.value))"); c.tap(); Thread.sleep(forTimeInterval: 1); snap("25b-tap-circle-past-week") }
            if let opt = rowButton("Task options", row: slips.label) {
                opt.tap(); Thread.sleep(forTimeInterval: 1)
                snap("25c-slips-options-past-week")
                if tapButton("Carry Over") { Thread.sleep(forTimeInterval: 1.5) }
                snap("25d-slips-carry-over-picked")
                let d = app.buttons["Done"].firstMatch
                if d.exists && d.isHittable { d.tap(); Thread.sleep(forTimeInterval: 1) }
                snap("25e-after-bring")
            }
        } else { print("REVIEW: no Science fair text in Dec 14") }
        goThisWeekAny()
        tapButton("Open all cards", timeout: 1)
        snap("25f-this-week-after")
    }

    func goThisWeekAny() {
        let b = app.buttons.matching(NSPredicate(format: "label == 'This Week' OR label == 'Back to This Week'")).allElementsBoundByIndex.first { $0.isHittable }
        b?.tap(); Thread.sleep(forTimeInterval: 1.2)
    }

    // Goal 10 cont.: plan the first week back. Pay rent, cross out the essays, retype the slips, look ahead.
    func test26_january_plan() {
        launch(on: "2027-01-04")
        Thread.sleep(forTimeInterval: 1.5)
        closeSheets()
        tapFirst(["OK"])
        goThisWeekAny()
        tapButton("Close all cards", timeout: 1)
        openCard("Home")
        complete("Pay rent")
        Thread.sleep(forTimeInterval: 1)
        snap("26a-rent-paid")
        closeCard("Home")
        openLastWeek()
        let co = app.buttons.matching(NSPredicate(format: "label == 'Carried Over'")).allElementsBoundByIndex.first { $0.isHittable }
        co?.tap(); Thread.sleep(forTimeInterval: 0.8)
        let drop = app.buttons["Drop Grade essays"].firstMatch
        if drop.waitForExistence(timeout: 2) && drop.isHittable {
            drop.tap(); Thread.sleep(forTimeInterval: 1)
            let confirm = app.popovers.buttons["Drop"].firstMatch
            if confirm.waitForExistence(timeout: 2) { confirm.tap(); Thread.sleep(forTimeInterval: 1.2) }
        } else { print("REVIEW: no Drop Grade essays") }
        snap("26b-essays-dropped")
        tapFirst(["Close"])
        Thread.sleep(forTimeInterval: 1)
        openCard("School")
        complete("Report cards")
        addTasks("School", ["Science fair permission slips by Friday", "Plan semester 2 labs"], shot: "26c-school-planned")
        hideKeyboard()
        closeCard("School")
        let days = app.buttons["Week days"].firstMatch
        if days.exists { days.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("26d-dates")
        tapButton("Later"); Thread.sleep(forTimeInterval: 0.8)
        snap("26e-later")
        if days.exists && days.isHittable { days.tap(); Thread.sleep(forTimeInterval: 0.8) }
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1)
        tapButton("Open all cards", timeout: 1)
        snap("26f-next-week")
        app.swipeUp(); snap("26f-next-week-more")
        goThisWeekAny()
        tapButton("Settings"); Thread.sleep(forTimeInterval: 1)
        snap("26g-settings-january")
        closeSheets()
        tapButton("Close all cards", timeout: 1)
        snap("26h-final-closed")
        tapButton("Open all cards", timeout: 1)
        snap("26i-final-open-1")
        app.swipeUp(); snap("26i-final-open-2")
        app.swipeUp(); snap("26i-final-open-3")
    }
}
