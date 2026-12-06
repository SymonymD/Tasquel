import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-priya-1201"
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

    /// Waits for a button to become hittable, then taps it; falls back to a tap on its
    /// center if it exists but never reports hittable (animating frames).
    @discardableResult
    func tapSoon(_ label: String, timeout: TimeInterval = 4) -> Bool {
        let b = app.buttons[label].firstMatch
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if b.exists && b.isHittable { b.tap(); return true }
            Thread.sleep(forTimeInterval: 0.3)
        }
        if b.exists { print("REVIEW: coordinate tap '\(label)'"); b.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); return true }
        print("REVIEW: no button '\(label)'"); return false
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
        // Your tour habit decides what happens next.
        snap("00b-after-first-look")
    }

    /// First minute: skim the tour, look at the main screen, peek at Edit and a card.
    func test01_lookAround() {
        app.launch()
        for i in 1...6 {
            snap("01-tour-\(i)")
            if app.buttons["Next"].exists && app.buttons["Next"].isHittable { app.buttons["Next"].tap(); Thread.sleep(forTimeInterval: 0.5); continue }
            dismissTour(); break
        }
        snap("01a-main")
        if tapButton("Edit") { snap("01b-edit-mode") }
        // leave edit mode
        if !tapButton("Done", timeout: 2) { tapButton("Edit", timeout: 1) }
        snap("01c-after-edit")
        if tapButton("Open Errands, no tasks yet") { snap("01d-errands-open") }
    }

    /// Goal 1: Orders, Restock, Market Day. First look at Add Category.
    func test02_addCategoryLook() {
        app.launch()
        dismissTour()
        tapSoon("Edit")
        Thread.sleep(forTimeInterval: 1)
        tapSoon("Add Category")
        snap("02a-add-category-sheet")
        tapSoon("Create New Category")
        snap("02a2-create-new")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) {
            tf.tap(); tf.typeText("Orders")
            snap("02b-typed-orders")
        } else { print("REVIEW: no text field in add category") }
    }

    /// The form's own "Add Category" button (not the bottom bar's).
    func formAddButton() -> XCUIElement? {
        let all = app.buttons.matching(NSPredicate(format: "label == 'Add Category'")).allElementsBoundByIndex
        return all.first { $0.frame.minY < 700 && $0.frame.minY > 150 }
    }

    func createCategory(_ name: String, step: String, tryIcon: [String]) {
        tapSoon("Create New Category")
        let tf = app.textFields["Category name"]
        guard tf.waitForExistence(timeout: 4) else { print("REVIEW: no name field"); return }
        tf.tap(); tf.typeText(name)
        // try picking an icon
        if tapSoon("Icon: Folder", timeout: 2) {
            Thread.sleep(forTimeInterval: 1)
            snap("03\(step)-icon-picker")
            let sf = app.searchFields.firstMatch
            if sf.waitForExistence(timeout: 2) {
                sf.tap(); sf.typeText(tryIcon[0]); snap("03\(step)-icon-search")
            }
            var picked = false
            for k in tryIcon {
                let m = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", k)).firstMatch
                if m.exists && m.isHittable { m.tap(); picked = true; print("REVIEW: picked icon \(m.label)"); break }
            }
            if !picked { print("REVIEW: no icon matched \(tryIcon)"); if !tapSoon("Done", timeout: 1) { tapSoon("Cancel", timeout: 1) } }
            Thread.sleep(forTimeInterval: 1)
            snap("03\(step)-after-icon")
        }
        if let add = formAddButton(), add.isHittable { add.tap() } else { print("REVIEW: form add not hittable"); }
        Thread.sleep(forTimeInterval: 1)
        snap("03\(step)-added-\(name)")
    }

    /// Goal 1 for real: three categories, delete the ones I don't need, look for colors.
    func test03_setupCategories() {
        app.launch()
        dismissTour()
        tapSoon("Edit")
        Thread.sleep(forTimeInterval: 1)
        tapSoon("Add Category")
        Thread.sleep(forTimeInterval: 1)
        createCategory("Orders", step: "a", tryIcon: ["cake", "birthday", "gift", "bag", "list"])
        if !app.buttons["Create New Category"].exists { tapSoon("Add Category"); Thread.sleep(forTimeInterval: 1) }
        createCategory("Restock", step: "b", tryIcon: ["cart", "basket", "box", "shipping"])
        if !app.buttons["Create New Category"].exists { tapSoon("Add Category"); Thread.sleep(forTimeInterval: 1) }
        createCategory("Market Day", step: "c", tryIcon: ["storefront", "store", "tent", "shop", "flag"])
        tapSoon("Done", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        snap("03d-three-added")
        // I don't need the samples.
        for c in ["Errands", "Work", "Fitness", "Study", "Appointments"] {
            if tapSoon("Delete \(c)", timeout: 2) {
                Thread.sleep(forTimeInterval: 0.8)
                if c == "Errands" { snap("03e-delete-confirm") }
                for b in ["Delete", "Delete Category", "Remove"] {
                    let d = app.buttons[b].firstMatch
                    if d.exists && d.isHittable { d.tap(); break }
                }
                Thread.sleep(forTimeInterval: 0.6)
            }
        }
        snap("03f-after-deletes")
        tapSoon("Done Editing", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        snap("03g-my-board")
        // A color per category? Try holding a card.
        let orders = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Orders'")).firstMatch
        if orders.waitForExistence(timeout: 3) {
            orders.press(forDuration: 1.2)
            Thread.sleep(forTimeInterval: 0.8)
            snap("03h-hold-orders-card")
            if app.buttons["Cancel"].exists { app.buttons["Cancel"].tap() }
            else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap() }
        }
    }

    /// Goal 1 continued: remove the sample categories, pin Orders, look for colors.
    func test04_finishSetup() {
        app.launch()
        dismissTour()
        tapSoon("Edit")
        Thread.sleep(forTimeInterval: 1.2)
        var first = true
        for c in ["Errands", "Work", "Fitness", "Study", "Appointments"] {
            let b = app.buttons["Delete \(c)"].firstMatch
            guard b.waitForExistence(timeout: 3) else { print("REVIEW: no Delete \(c)"); continue }
            if b.isHittable { b.tap() } else { print("REVIEW: Delete \(c) not hittable"); continue }
            Thread.sleep(forTimeInterval: 1)
            if first { snap("04a-after-delete-errands"); first = false }
            for name in ["Delete", "Delete Category", "Remove"] {
                let d = app.buttons[name].firstMatch
                if d.exists && d.isHittable { d.tap(); print("REVIEW: confirmed with \(name)"); break }
            }
            Thread.sleep(forTimeInterval: 1)
        }
        snap("04b-after-deletes")
        tapSoon("Pin Orders to the top")
        Thread.sleep(forTimeInterval: 1)
        snap("04c-pinned-orders")
        // Tap the Orders title in edit mode: can I rename it or change its icon/color?
        let title = app.staticTexts["Orders"].firstMatch
        if title.exists && title.isHittable { title.tap(); Thread.sleep(forTimeInterval: 1); snap("04d-tap-orders-title-in-edit") }
        if app.buttons["Done Editing"].exists { tapSoon("Done Editing") }
        Thread.sleep(forTimeInterval: 1)
        snap("04e-board")
        // Colors: Settings
        tapSoon("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        snap("04f-settings")
        app.swipeUp(); Thread.sleep(forTimeInterval: 0.6)
        snap("04g-settings-scrolled")
        app.swipeDown(); Thread.sleep(forTimeInterval: 0.6)
        let ap = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Appearance'")).firstMatch
        if ap.exists && ap.isHittable { ap.tap(); Thread.sleep(forTimeInterval: 1); snap("04h-appearance") }
    }

    /// The field that has keyboard focus, or the first text field / text view.
    func focusedField() -> XCUIElement {
        let f = app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        if f.exists { return f }
        let v = app.textViews.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        if v.exists { return v }
        return app.textFields.firstMatch
    }

    /// Goal 2: this week's orders, one line each.
    func test05_orders() {
        app.launch()
        dismissTour()
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Orders'")).firstMatch
        if card.waitForExistence(timeout: 4) { card.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("05a-orders-open")
        let add = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add Task'")).firstMatch
        if add.waitForExistence(timeout: 3) && add.isHittable { add.tap() } else { print("REVIEW: no Add Task button") }
        Thread.sleep(forTimeInterval: 1)
        snap("05b-add-task-field")
        let lines = ["Chen 2 dozen lemon bars Friday pickup", "Okafor wedding cake tasting Thursday", "Diaz 40 cupcakes Saturday 9am", "Invoice the café on the 1st every month"]
        for (n, line) in lines.enumerated() {
            let f = focusedField()
            guard f.exists else { print("REVIEW: no field for line \(n)"); break }
            f.typeText(line)
            Thread.sleep(forTimeInterval: 0.5)
            snap("05c\(n)-typed")
            f.typeText("\n")
            Thread.sleep(forTimeInterval: 3)
            snap("05d\(n)-after-return")
        }
    }

    func openCard(_ name: String) {
        if app.buttons["Edit \(name)"].exists { return }
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if card.waitForExistence(timeout: 4) { card.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: no card \(name)") }
    }

    /// Goal 2 continued: the Diaz order became a goal. Try to undo it, then add the invoice.
    func test06_ordersFix() {
        app.launch()
        dismissTour()
        openCard("Orders")
        snap("06a-orders-after-relaunch")
        if app.buttons["Undo Smart Add"].exists {
            tapSoon("Undo Smart Add"); Thread.sleep(forTimeInterval: 1.5); snap("06b-after-undo")
        } else {
            print("REVIEW: Undo gone after relaunch")
            tapSoon("Task options: Goal, One-Time"); Thread.sleep(forTimeInterval: 1); snap("06b-goal-task-options")
        }
    }

    /// Replaces the text in a focused field.
    func replaceText(in f: XCUIElement, with text: String) {
        let current = (f.value as? String) ?? ""
        if !current.isEmpty {
            f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count + 2))
        }
        f.typeText(text)
    }

    /// Goal 2 continued: turn Diaz back into a plain checkbox with my words, add the invoice.
    func test07_ordersFix2() {
        app.launch()
        dismissTour()
        openCard("Orders")
        tapSoon("Task options: Goal, One-Time")
        Thread.sleep(forTimeInterval: 1)
        tapSoon("Checkbox")
        Thread.sleep(forTimeInterval: 0.8)
        snap("07a-diaz-checkbox")
        tapSoon("Change Type")
        Thread.sleep(forTimeInterval: 0.8)
        snap("07a2-diaz-changed")
        tapSoon("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("07b-diaz-now")
        // Rename: tap the title
        let t = app.staticTexts["Diaz 9am"].firstMatch
        if t.exists { t.tap(); Thread.sleep(forTimeInterval: 1.2); snap("07c-tap-diaz-title") }
        let f = focusedField()
        if f.exists && (f.value as? String ?? "").contains("Diaz") {
            replaceText(in: f, with: "Diaz 40 cupcakes Saturday 9am")
            snap("07d-diaz-retyped")
            f.typeText("\n"); Thread.sleep(forTimeInterval: 3)
            snap("07e-diaz-after-return")
        } else { print("REVIEW: no title editor") }
        // The invoice
        let add = app.buttons["Add task"].firstMatch
        if add.exists && add.isHittable { add.tap() } else { let tf = app.textFields["Add task"]; if tf.exists { tf.tap() } }
        Thread.sleep(forTimeInterval: 1)
        let g = focusedField()
        if g.exists {
            g.typeText("Invoice the café on the 1st every month")
            Thread.sleep(forTimeInterval: 0.5)
            g.typeText("\n"); Thread.sleep(forTimeInterval: 3.5)
            snap("07f-invoice-added")
        } else { print("REVIEW: no add field for invoice") }
        tapSoon("Done", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        snap("07g-orders-all")
    }

    func startAdding(in card: String) -> XCUIElement? {
        openCard(card)
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 3) && add.isHittable { add.tap() }
        else { let tf = app.textFields["Add task"]; if tf.exists { tf.tap() } }
        Thread.sleep(forTimeInterval: 1)
        let f = focusedField()
        return f.exists ? f : nil
    }

    /// Goal 3: the restock checklist, typed the Keep way.
    func test08_restock() {
        app.launch()
        dismissTour()
        openCard("Orders")
        if tapSoon("Set date to Monday, February 1, every month", timeout: 2) { Thread.sleep(forTimeInterval: 1); snap("08a-invoice-date-set") }
        tapSoon("Close Orders", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        guard let f = startAdding(in: "Restock") else { print("REVIEW: no add field in Restock"); snap("08x-no-field"); return }
        snap("08b-restock-adding")
        let items = ["flour", "butter", "eggs", "vanilla", "sugar", "parchment", "cake boxes", "piping bags", "sprinkles", "lemons", "cream cheese", "ribbon"]
        for (n, it) in items.enumerated() {
            let g = focusedField()
            guard g.exists else { print("REVIEW: lost focus at \(it)"); snap("08x-lost-focus-\(n)"); break }
            g.typeText(it + "\n")
            Thread.sleep(forTimeInterval: 1.2)
            if n == 3 || n == 11 { snap("08c-restock-\(n+1)-items") }
        }
        _ = f
        tapSoon("Done", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        snap("08d-restock-typed")
        // Make it come back every week? Look at a row's options.
        let opt = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opt.exists && opt.isHittable { opt.tap(); Thread.sleep(forTimeInterval: 1); snap("08e-flour-options"); tapSoon("Done", timeout: 2) }
        Thread.sleep(forTimeInterval: 1)
        // The card's edit (pencil) button
        if tapSoon("Edit Restock", timeout: 2) { Thread.sleep(forTimeInterval: 1); snap("08f-edit-restock") }
    }

    /// My restock items landed in Orders in the week of Feb 1 (my test tapped the wrong
    /// Add Task). Go there and look at how to remove them.
    func test09_cleanupLook() {
        app.launch()
        dismissTour()
        snap("09a-relaunch-week")
        var n = 0
        while !app.staticTexts["Week of Feb 1, 2027"].exists && n < 4 { tapSoon("Next week"); Thread.sleep(forTimeInterval: 1); n += 1 }
        snap("09b-feb1")
        openCard("Orders")
        if tapSoon("Edit Orders", timeout: 2) { Thread.sleep(forTimeInterval: 1); snap("09c-edit-orders") }
    }

    /// Cleanup (test error), then goal 3 again in the right card and week.
    func test10_restockRedo() {
        app.launch()
        dismissTour()
        var n = 0
        while !app.staticTexts["Week of Feb 1, 2027"].exists && n < 4 { tapSoon("Next week"); Thread.sleep(forTimeInterval: 1); n += 1 }
        openCard("Orders")
        tapSoon("Edit Orders", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        let items = ["flour", "butter", "eggs", "vanilla", "sugar", "parchment", "cake boxes", "piping bags", "sprinkles", "lemons", "cream cheese", "ribbon"]
        var first = true
        for it in items {
            let d = app.buttons["Delete \(it)"].firstMatch
            if !d.exists { print("REVIEW: no Delete \(it)"); continue }
            if !d.isHittable { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5) }
            if d.isHittable { d.tap() } else { print("REVIEW: Delete \(it) not hittable"); continue }
            Thread.sleep(forTimeInterval: 0.8)
            if first { snap("10a-delete-task-confirm"); first = false }
            for b in ["Delete Task", "Delete"] { let c = app.buttons[b].firstMatch; if c.exists && c.isHittable { c.tap(); break } }
            Thread.sleep(forTimeInterval: 0.5)
        }
        snap("10b-feb1-cleaned")
        tapSoon("Done editing Orders", timeout: 2)
        tapSoon("This Week", timeout: 2)
        Thread.sleep(forTimeInterval: 1.2)
        tapSoon("Close all cards", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        snap("10c-back-this-week")
        // Goal 3, again: Restock card in this week.
        openCard("Restock")
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 3) && add.isHittable { add.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("10d-restock-add")
        for (k, it) in items.enumerated() {
            let g = focusedField()
            guard g.exists else { print("REVIEW: lost focus at \(it)"); break }
            g.typeText(it + "\n")
            Thread.sleep(forTimeInterval: 1.0)
            if k == 11 { snap("10e-restock-12") }
        }
        tapSoon("Done", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        app.swipeDown(velocity: .slow)
        snap("10f-restock-done")
        let opt = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opt.exists && opt.isHittable { opt.tap(); Thread.sleep(forTimeInterval: 1); snap("10g-flour-options") }
    }

    /// Goal 3: make each restock item come back every week; then the packing list as a List.
    func test11_repeatAndPacking() {
        app.launch()
        dismissTour()
        openCard("Restock")
        var taps = 0
        for k in 0..<12 {
            let opt = app.buttons.matching(NSPredicate(format: "label == 'Task options: Checkbox, Carry Over'")).firstMatch
            guard opt.exists else { print("REVIEW: no more carry-over rows at \(k)"); break }
            if !opt.isHittable || opt.frame.midY > 700 { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5) }
            if !opt.isHittable { print("REVIEW: options not hittable at \(k)"); break }
            opt.tap(); taps += 1
            Thread.sleep(forTimeInterval: 0.8)
            tapSoon("Repeating"); taps += 1
            Thread.sleep(forTimeInterval: 0.5)
            if k == 0 { snap("11a-first-repeating") }
            tapSoon("Done"); taps += 1
            Thread.sleep(forTimeInterval: 0.6)
        }
        print("REVIEW: taps to make restock repeating = \(taps)")
        snap("11b-restock-repeating")
        tapSoon("Close Restock", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        // Packing list: try the List type the tour mentioned.
        openCard("Market Day")
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 3) && add.isHittable { add.tap() }
        Thread.sleep(forTimeInterval: 1)
        if tapSoon("New task options: Checkbox, Carry Over", timeout: 2) {
            Thread.sleep(forTimeInterval: 0.8)
            tapSoon("List"); Thread.sleep(forTimeInterval: 0.5)
            tapSoon("Repeating"); Thread.sleep(forTimeInterval: 0.5)
            snap("11c-new-task-list-repeating")
            tapSoon("Done"); Thread.sleep(forTimeInterval: 0.8)
        }
        let f = focusedField()
        if f.exists { f.typeText("Saturday packing\n"); Thread.sleep(forTimeInterval: 2.5) } else { print("REVIEW: no field for packing") }
        snap("11d-packing-list-created")
    }

    /// Goal 3: the packing list's items; then a look at the whole board.
    func test12_packingItems() {
        app.launch()
        dismissTour()
        openCard("Market Day")
        snap("12a-market-day")
        if app.buttons["Expand list"].exists { tapSoon("Expand list"); Thread.sleep(forTimeInterval: 1) }
        tapSoon("Add item to Saturday packing")
        Thread.sleep(forTimeInterval: 1)
        snap("12b-list-open")
        let field = focusedField()
        guard field.exists else { print("REVIEW: no Add item field"); return }
        let items = ["canopy", "table", "cash box", "card reader", "signs", "napkins", "tongs", "price labels"]
        for it in items {
            let g = focusedField()
            guard g.exists else { print("REVIEW: lost focus at \(it)"); break }
            g.typeText(it + "\n")
            Thread.sleep(forTimeInterval: 0.9)
        }
        snap("12c-packing-8")
        tapSoon("Done", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        snap("12d-packing-done")
        tapSoon("Close Market Day", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        snap("12e-board-day1")
    }

    /// Goal 4 (Thursday): find Mrs. Chen's order by name; move Diaz to Market Day.
    func test13_thursdayFind() {
        launch(on: "2027-01-14")
        dismissTour()
        if app.buttons["Done Editing"].exists { tapSoon("Done Editing") }
        Thread.sleep(forTimeInterval: 1)
        snap("13a-thursday-board")
        print("REVIEW: searchFields=\(app.searchFields.count)")
        // Try 1: pull down for a search bar, as in many iPhone apps.
        app.swipeDown(velocity: .slow)
        Thread.sleep(forTimeInterval: 1)
        snap("13b-pull-down")
        print("REVIEW: searchFields after pull=\(app.searchFields.count)")
        // Try 2: the week-days drop-down (the chevron at the top).
        if tapSoon("Week days", timeout: 2) { Thread.sleep(forTimeInterval: 1); snap("13c-week-days-dropdown") ; tapSoon("Week days", timeout: 2); Thread.sleep(forTimeInterval: 1)}
        // Try 3: just open Orders and look.
        openCard("Orders")
        snap("13d-orders-thursday")
        // Diaz → Market Day: hold the task
        let diaz = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Diaz'")).firstMatch
        if diaz.exists {
            diaz.press(forDuration: 1.5)
            Thread.sleep(forTimeInterval: 1)
            snap("13e-hold-diaz")
        }
    }

    func diazInOrders() -> Bool {
        // Diaz row exists and sits above the Market Day title/card
        let d = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Diaz'")).firstMatch
        return d.exists
    }

    /// Goal 4 continued: three tries to move Diaz's order into Market Day.
    func test14_moveDiaz() {
        launch(on: "2027-01-14")
        dismissTour()
        openCard("Orders")
        let diaz = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Diaz'")).firstMatch
        let market = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Market Day'")).firstMatch
        snap("14-0-orders-open")
        guard diaz.exists, market.exists else { print("REVIEW: missing diaz or market"); snap("14x"); return }
        print("REVIEW: diaz frame \(diaz.frame) market \(market.frame)")
        // Try 1: hold and drag the task onto the Market Day card.
        diaz.press(forDuration: 1.0, thenDragTo: market)
        Thread.sleep(forTimeInterval: 1.5)
        snap("14a-drag-diaz-to-market")
        // Try 2: swipe the row.
        let d2 = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Diaz'")).firstMatch
        if d2.exists && d2.isHittable {
            d2.swipeLeft(); Thread.sleep(forTimeInterval: 1); snap("14b-swipe-left-diaz")
            d2.swipeRight(); Thread.sleep(forTimeInterval: 0.8); snap("14c-swipe-right-diaz")
        }
        // Try 3: the card's edit mode, drag by the handle.
        if tapSoon("Edit Orders", timeout: 2) {
            Thread.sleep(forTimeInterval: 1)
            snap("14d-edit-orders")
            let d3 = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Diaz'")).firstMatch
            let m3 = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Market Day'")).firstMatch
            if d3.exists && m3.exists {
                let origin = app.coordinate(withNormalizedOffset: .zero)
                let handle = origin.withOffset(CGVector(dx: 348, dy: d3.frame.midY))
                handle.press(forDuration: 0.8, thenDragTo: m3.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)))
                Thread.sleep(forTimeInterval: 1.5)
                snap("14e-handle-drag-to-market")
            }
            tapSoon("Done editing Orders", timeout: 2)
        }
        Thread.sleep(forTimeInterval: 1)
        tapSoon("Close Orders", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        snap("14f-after-tries")
    }

    /// Goal 4 continued: tries 2 and 3 (swipe, edit-mode handle).
    func test15_moveDiaz2() {
        launch(on: "2027-01-14")
        dismissTour()
        openCard("Orders")
        let d2 = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Diaz'")).firstMatch
        if d2.exists && d2.isHittable {
            d2.swipeLeft(); Thread.sleep(forTimeInterval: 1); snap("15a-swipe-left-diaz")
            app.staticTexts["Orders"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8)
        }
        openCard("Orders")
        if tapSoon("Edit Orders", timeout: 2) {
            Thread.sleep(forTimeInterval: 1)
            snap("15b-edit-orders")
            let d3 = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Diaz'")).firstMatch
            let m3 = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Market Day'")).firstMatch
            if d3.exists && m3.exists {
                let origin = app.coordinate(withNormalizedOffset: .zero)
                let handle = origin.withOffset(CGVector(dx: 348, dy: d3.frame.midY))
                handle.press(forDuration: 0.8, thenDragTo: m3.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)))
                Thread.sleep(forTimeInterval: 1.5)
                snap("15c-handle-drag-to-market")
            }
        }
    }

    /// Goal 4 fallback: delete Diaz from Orders and type it again in Market Day.
    func test16_diazRetype() {
        launch(on: "2027-01-14")
        dismissTour()
        openCard("Orders")
        tapSoon("Edit Orders", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        tapSoon("Delete Diaz 40 cupcakes Saturday 9am", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        snap("16a-diaz-deleted-from-orders")
        tapSoon("Done editing Orders", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        tapSoon("Close Orders", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        openCard("Market Day")
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 3) && add.isHittable { add.tap() }
        Thread.sleep(forTimeInterval: 1)
        let f = focusedField()
        guard f.exists else { print("REVIEW: no field"); snap("16x"); return }
        f.typeText("Diaz 40 cupcakes Saturday 9am pickup at stall")
        Thread.sleep(forTimeInterval: 0.5)
        f.typeText("\n")
        Thread.sleep(forTimeInterval: 3.5)
        snap("16b-diaz-in-market")
        let note = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Added'")).firstMatch
        if note.exists { print("REVIEW: smart add note: \(note.label)") }
        if note.exists && note.label.contains("goal") {
            tapSoon("Undo Smart Add", timeout: 2)
            Thread.sleep(forTimeInterval: 1.5)
            snap("16c-after-undo")
            let g = focusedField()
            if g.exists { print("REVIEW: field after undo value=\(String(describing: g.value))") }
        }
    }

    /// Goal 4 finish (Diaz retyped, fixed by hand), goal 5 (shopping), goal 6 (delete + undo).
    func test17_thursdayChores() {
        launch(on: "2027-01-14")
        dismissTour()
        openCard("Market Day")
        var taps = 0
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 3) && add.isHittable { add.tap(); taps += 1 }
        Thread.sleep(forTimeInterval: 1)
        let f = focusedField()
        if f.exists {
            f.typeText("Diaz 40 cupcakes Saturday 9am pickup at stall\n")
            Thread.sleep(forTimeInterval: 3.5)
            // Goal editor opens: Cancel it, then make it a checkbox and put my words back.
            if tapSoon("Cancel editing goal", timeout: 2) { taps += 1 }
            Thread.sleep(forTimeInterval: 1)
            let opt = app.buttons["Task options: Goal, One-Time"].firstMatch
            if opt.exists && !opt.isHittable { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5) }
            if tapSoon("Task options: Goal, One-Time", timeout: 2) { taps += 1 }
            Thread.sleep(forTimeInterval: 0.8)
            if tapSoon("Checkbox", timeout: 2) { taps += 1 }
            Thread.sleep(forTimeInterval: 0.8)
            if tapSoon("Change Type", timeout: 2) { taps += 1 }
            Thread.sleep(forTimeInterval: 0.8)
            if tapSoon("Done", timeout: 2) { taps += 1 }
            Thread.sleep(forTimeInterval: 1)
            let t = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Diaz'")).firstMatch
            if t.exists { t.tap(); taps += 1; Thread.sleep(forTimeInterval: 1) }
            let g = focusedField()
            if g.exists && ((g.value as? String) ?? "").hasPrefix("Diaz") {
                replaceText(in: g, with: "Diaz 40 cupcakes Saturday 9am pickup at stall")
                g.typeText("\n"); taps += 1
                Thread.sleep(forTimeInterval: 2)
            } else { print("REVIEW: rename field not found") }
            print("REVIEW: taps beyond typing to keep Diaz as I wrote it = \(taps)")
            snap("17a-diaz-in-market-fixed")
        }
        tapSoon("Done", timeout: 1)
        tapSoon("Close Market Day", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        // Goal 5: shopping, tick 8 of 12.
        openCard("Restock")
        snap("17b-restock-before-shopping")
        for it in ["flour", "butter", "eggs", "vanilla", "sugar", "parchment", "cake boxes", "piping bags"] {
            let c = app.buttons["Complete \(it)"].firstMatch
            if c.exists && !c.isHittable { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5) }
            if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.7) } else { print("REVIEW: can't tick \(it)") }
        }
        Thread.sleep(forTimeInterval: 1)
        snap("17c-restock-8-ticked")
        app.swipeDown(velocity: .slow)
        Thread.sleep(forTimeInterval: 0.5)
        snap("17d-restock-8-ticked-top")
        tapSoon("Close Restock", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        // Goal 6: delete the wrong order (meant Okafor, swiped Chen), then get it back.
        openCard("Orders")
        let chen = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Chen'")).firstMatch
        if chen.exists {
            chen.swipeLeft(); Thread.sleep(forTimeInterval: 0.8)
            let trash = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).firstMatch
            print("REVIEW: swipe button label: \(trash.exists ? trash.label : "none")")
            if trash.exists && trash.isHittable { trash.tap() }
            Thread.sleep(forTimeInterval: 0.5)
            snap("17e-chen-deleted")
            Thread.sleep(forTimeInterval: 3)
            snap("17f-3s-later")
            let undo = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Undo'")).firstMatch
            print("REVIEW: undo exists=\(undo.exists) label=\(undo.exists ? undo.label : "")")
            if undo.exists && undo.isHittable { undo.tap(); Thread.sleep(forTimeInterval: 1) }
            snap("17g-after-undo")
        }
    }

    /// Goal 6 continued: Undo faded before I got to it. Look for another way back,
    /// then retype it, and try the mistake again with a quick Undo.
    func test18_getChenBack() {
        launch(on: "2027-01-14")
        dismissTour()
        tapSoon("Close all cards", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        // Try 1: the board's Edit
        tapSoon("Edit"); Thread.sleep(forTimeInterval: 1.2); snap("18a-board-edit")
        tapSoon("Done Editing", timeout: 2); Thread.sleep(forTimeInterval: 1)
        // Try 2: the Orders card's pencil
        openCard("Orders")
        tapSoon("Edit Orders", timeout: 2); Thread.sleep(forTimeInterval: 1); snap("18b-orders-edit")
        tapSoon("Done editing Orders", timeout: 2); Thread.sleep(forTimeInterval: 1)
        // Try 3: the drop-down at the top (Dates / Once / Later)
        tapSoon("Week days", timeout: 2); Thread.sleep(forTimeInterval: 1.2); snap("18c-dropdown")
        tapSoon("Once", timeout: 2); Thread.sleep(forTimeInterval: 1); snap("18d-dropdown-once")
        tapSoon("Week days", timeout: 2); Thread.sleep(forTimeInterval: 1)
        // Give up: type it again.
        openCard("Orders")
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 3) && add.isHittable { add.tap() }
        Thread.sleep(forTimeInterval: 1)
        let f = focusedField()
        if f.exists { f.typeText("Chen 2 dozen lemon bars Friday pickup\n"); Thread.sleep(forTimeInterval: 3) }
        tapSoon("Done", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        snap("18e-chen-retyped")
        // The same slip again, this time I tap Undo at once.
        let chen = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Chen'")).firstMatch
        if chen.exists && chen.isHittable {
            chen.swipeLeft(); Thread.sleep(forTimeInterval: 0.6)
            let trash = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete Chen'")).firstMatch
            if trash.exists && trash.isHittable { trash.tap() }
            let undo = app.buttons["Undo delete"]
            if undo.waitForExistence(timeout: 2) { undo.tap(); print("REVIEW: quick undo tapped") } else { print("REVIEW: no undo toast") }
            Thread.sleep(forTimeInterval: 1)
            snap("18f-quick-undo")
        }
    }

    func dismissPopover() {
        // tap the header area, away from controls
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)).tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    /// Goal 7 (Saturday): tick the packing list, then try to untick it all in one go.
    func test19_saturday() {
        launch(on: "2027-01-16")
        dismissTour()
        Thread.sleep(forTimeInterval: 1)
        tapSoon("Close all cards", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        snap("19a-saturday-board")
        openCard("Market Day")
        if app.buttons["Expand list"].exists { tapSoon("Expand list"); Thread.sleep(forTimeInterval: 1) }
        snap("19b-market-day-saturday")
        let items = ["canopy", "table", "cash box", "card reader", "signs", "napkins", "tongs", "price labels"]
        for (k, it) in items.enumerated() {
            let c = app.buttons["Complete \(it)"].firstMatch
            if c.exists && !c.isHittable { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5) }
            if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: can't tick \(it)") }
            if k == 3 { snap("19c-packing-4-ticked") }
        }
        Thread.sleep(forTimeInterval: 1.5)
        snap("19d-packing-all-ticked")
        let diaz = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Complete Diaz'")).firstMatch
        if diaz.exists && diaz.isHittable { diaz.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("19e-diaz-picked-up")
        app.swipeDown(velocity: .slow); Thread.sleep(forTimeInterval: 0.5)
        // After the market: untick everything for next Saturday.
        let title = app.staticTexts["Saturday packing"].firstMatch
        if title.exists && title.isHittable {
            title.press(forDuration: 1.3); Thread.sleep(forTimeInterval: 1); snap("19f-hold-list-title")
            dismissPopover()
        }
        let opt = app.buttons["Task options: List, Repeating"].firstMatch
        if opt.exists && opt.isHittable { opt.tap(); Thread.sleep(forTimeInterval: 1); snap("19g-list-options"); tapSoon("Done", timeout: 2); Thread.sleep(forTimeInterval: 0.8) }
        let t2 = app.staticTexts["Saturday packing"].firstMatch
        if t2.exists && t2.isHittable { t2.swipeLeft(); Thread.sleep(forTimeInterval: 1); snap("19h-swipe-list"); t2.swipeRight(); Thread.sleep(forTimeInterval: 0.8) }
        if tapSoon("Edit Market Day", timeout: 2) { Thread.sleep(forTimeInterval: 1); snap("19i-edit-market-day"); tapSoon("Done editing Market Day", timeout: 2); Thread.sleep(forTimeInterval: 1) }
        // The list's own circle
        let main = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Saturday packing' AND NOT (label BEGINSWITH 'Task options') AND NOT (label BEGINSWITH 'Change')")).allElementsBoundByIndex
        for b in main { print("REVIEW: list button: \(b.label) id=\(b.identifier)") }
    }

    /// Goal 7 continued: the list's own circle, then one by one if I must. Tick Diaz.
    func test20_untickPacking() {
        launch(on: "2027-01-16")
        dismissTour()
        openCard("Market Day")
        if app.buttons["Expand list"].exists { tapSoon("Expand list"); Thread.sleep(forTimeInterval: 1) }
        var taps = 0
        if tapSoon("Mark Saturday packing incomplete", timeout: 2) { taps += 1 }
        Thread.sleep(forTimeInterval: 1.2)
        snap("20a-tap-list-circle")
        let items = ["canopy", "table", "cash box", "card reader", "signs", "napkins", "tongs", "price labels"]
        var stillTicked = 0
        for it in items { if app.buttons["Mark \(it) incomplete"].exists { stillTicked += 1 } }
        print("REVIEW: items still ticked after list circle = \(stillTicked)")
        if stillTicked > 0 {
            for it in items {
                let b = app.buttons["Mark \(it) incomplete"].firstMatch
                if b.exists && !b.isHittable { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5) }
                if b.exists && b.isHittable { b.tap(); taps += 1; Thread.sleep(forTimeInterval: 0.7) }
            }
        }
        print("REVIEW: taps to untick packing list = \(taps)")
        Thread.sleep(forTimeInterval: 1)
        app.swipeDown(velocity: .slow); Thread.sleep(forTimeInterval: 0.5)
        snap("20b-packing-unticked")
        // Diaz picked up at the stall.
        let diaz = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Complete Diaz'")).firstMatch
        if diaz.exists && (!diaz.isHittable || diaz.frame.midY > 700) { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.6) }
        if diaz.exists && diaz.isHittable && diaz.frame.midY < 740 { diaz.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: Diaz not tickable") }
        snap("20c-diaz-ticked")
        // Mrs. Chen picked up yesterday too.
        tapSoon("Close Market Day", timeout: 1)
        openCard("Orders")
        let chen = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Complete Chen'")).firstMatch
        if chen.exists && chen.isHittable { chen.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("20d-orders-saturday")
    }

    /// Goal 8 (Monday): what came back; goal 9: the supplier call with a nudge; last look.
    func test21_monday() {
        launch(on: "2027-01-18")
        dismissTour()
        Thread.sleep(forTimeInterval: 1.5)
        snap("21a-monday-first-screen")
        for b in ["OK", "Got It", "Done"] { if app.buttons[b].exists && app.buttons[b].isHittable { print("REVIEW: dismissing \(b) on open"); } }
        tapSoon("Close all cards", timeout: 1)
        Thread.sleep(forTimeInterval: 1)
        snap("21b-monday-board")
        openCard("Restock")
        snap("21c-restock-monday")
        app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5)
        snap("21d-restock-monday-bottom")
        app.swipeDown(velocity: .slow); Thread.sleep(forTimeInterval: 0.5)
        tapSoon("Close Restock", timeout: 1)
        openCard("Market Day")
        snap("21e-market-monday")
        tapSoon("Close Market Day", timeout: 1)
        openCard("Orders")
        snap("21f-orders-monday")
        // Last week: did Okafor's tasting stay behind?
        tapSoon("Previous week", timeout: 2)
        Thread.sleep(forTimeInterval: 1.2)
        snap("21g-last-week")
        tapSoon("This Week", timeout: 2)
        Thread.sleep(forTimeInterval: 1.2)
        // Goal 9: the supplier call, Tuesday 8 AM, nudge at 8.
        tapSoon("Close all cards", timeout: 1)
        openCard("Restock")
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 3) && add.isHittable { add.tap() }
        Thread.sleep(forTimeInterval: 1)
        let f = focusedField()
        if f.exists { f.typeText("Call the flour supplier Tuesday 8 AM\n"); Thread.sleep(forTimeInterval: 3.5) }
        snap("21h-supplier-added")
        let note = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Added'")).firstMatch
        if note.exists { print("REVIEW: smart add note: \(note.label)") }
        tapSoon("Done", timeout: 1)
        Thread.sleep(forTimeInterval: 1)
        let opt = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options' AND label CONTAINS 'One-Time'")).firstMatch
        let call = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Call the flour'")).firstMatch
        if call.exists { print("REVIEW: call row: \(call.label) value=\(String(describing: call.value))") }
        if opt.exists && !opt.isHittable { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5) }
        if opt.exists && opt.isHittable { opt.tap(); Thread.sleep(forTimeInterval: 1); snap("21i-call-options")
            if tapSoon("Add a date", timeout: 2) { Thread.sleep(forTimeInterval: 1.2); snap("21j-call-date-picker") }
            dismissPopover()
        } else { print("REVIEW: no options for call row") }
        // Hold the call row: a reminder?
        if call.exists && call.isHittable { call.press(forDuration: 1.2); Thread.sleep(forTimeInterval: 1); snap("21k-hold-call") ; dismissPopover() }
        // Last look at the end of the day.
        tapSoon("Close all cards", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        snap("21l-final-board")
        tapSoon("Open all cards", timeout: 2)
        Thread.sleep(forTimeInterval: 1.2)
        snap("21m-final-all-open")
    }

    func scrollToHittable(_ e: XCUIElement, maxSwipes: Int = 4) {
        var n = 0
        while e.exists && (!e.isHittable || e.frame.midY > 680) && n < maxSwipes { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5); n += 1 }
    }

    /// Goal 8 again (with the Last Week sheet handled) and goal 9.
    func test22_monday2() {
        launch(on: "2027-01-18")
        dismissTour()
        Thread.sleep(forTimeInterval: 1.5)
        if app.staticTexts["Last Week"].exists {
            snap("22a-last-week-sheet-again")
            for tab in ["Carried Over", "Goals"] { if tapSoon(tab, timeout: 1) { Thread.sleep(forTimeInterval: 0.8); snap("22b-last-week-\(tab)") } }
            let doneTab = app.buttons.matching(NSPredicate(format: "label == 'Done' AND frame.minY > 400")).firstMatch
            if doneTab.exists && doneTab.isHittable { doneTab.tap(); Thread.sleep(forTimeInterval: 0.8); snap("22c-last-week-done-tab") }
            tapSoon("Close", timeout: 2)
            Thread.sleep(forTimeInterval: 1.2)
        } else { print("REVIEW: Last Week sheet did not come back on relaunch") }
        snap("22d-monday-board")
        openCard("Restock")
        snap("22e-restock-monday")
        let add = app.buttons["Add task"].firstMatch
        scrollToHittable(add)
        snap("22f-restock-monday-bottom")
        if add.exists && add.isHittable { add.tap() } else { print("REVIEW: restock add not hittable") }
        Thread.sleep(forTimeInterval: 1)
        let f = focusedField()
        if f.exists { f.typeText("Call the flour supplier Tuesday 8 AM"); Thread.sleep(forTimeInterval: 0.4); f.typeText("\n"); Thread.sleep(forTimeInterval: 3.5) } else { print("REVIEW: no field for call") }
        snap("22g-supplier-added")
        let note = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Added'")).firstMatch
        if note.exists { print("REVIEW: smart add note: \(note.label)") }
        let kb = app.buttons["Done"].firstMatch
        if kb.exists && kb.isHittable { kb.tap(); Thread.sleep(forTimeInterval: 1) }
        let call = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Call the flour'")).firstMatch
        if call.exists { print("REVIEW: call row: \(call.label) value=\(String(describing: call.value))") }
        scrollToHittable(call)
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        if let o = opts.last, o.isHittable {
            o.tap(); Thread.sleep(forTimeInterval: 1); snap("22h-call-options")
            if tapSoon("Add a date", timeout: 2) { Thread.sleep(forTimeInterval: 1.2); snap("22i-call-date-picker") }
        }
    }

    /// The last look, Monday evening.
    func test23_finalLook() {
        launch(on: "2027-01-18")
        dismissTour()
        Thread.sleep(forTimeInterval: 1)
        tapSoon("Close all cards", timeout: 2)
        Thread.sleep(forTimeInterval: 1)
        snap("23a-final-board")
        openCard("Market Day")
        if app.buttons["Expand list"].exists { tapSoon("Expand list"); Thread.sleep(forTimeInterval: 1) }
        snap("23b-market-day-monday")
        tapSoon("Close Market Day", timeout: 2)
        Thread.sleep(forTimeInterval: 0.8)
        tapSoon("Open all cards", timeout: 2)
        Thread.sleep(forTimeInterval: 1.2)
        snap("23c-all-open")
    }
}
