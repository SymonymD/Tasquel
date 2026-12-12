import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-priya-1207"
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
    }

    /// Dumps buttons/texts to the log for quick reading.
    func note(_ s: String) { print("REVIEW: \(s)") }

    func test01_firstLook() {
        app.launch()
        // Skim the tour: Next through it, glancing at each page
        for i in 1...7 {
            snap("01a-tour-\(i)")
            let next = app.buttons["Next"].firstMatch
            if next.waitForExistence(timeout: 2) && next.isHittable { next.tap(); continue }
            let go = app.buttons["Let's Go!"].firstMatch
            if go.exists && go.isHittable { go.tap(); break }
            dismissTour(); break
        }
        Thread.sleep(forTimeInterval: 1)
        snap("01b-main")
        // Look at the week strip (it looks like a button)
        if tapButton("Week days") { snap("01c-weekstrip-tapped"); tapButton("Week days") }
        Thread.sleep(forTimeInterval: 0.8)
        // Open a card
        let errands = app.buttons["Open Errands, no tasks yet"].firstMatch
        if errands.waitForExistence(timeout: 3) { errands.tap(); snap("01d-errands-open") }
        // Edit
        if tapButton("Edit") { snap("01e-edit"); tapButton("Done") }
        snap("01f-end")
    }

    /// Taps an element at the middle of its frame (for one whose accessibility frame is covered by a neighbor's).
    func tapCenter(_ e: XCUIElement) {
        guard e.waitForExistence(timeout: 3) else { note("no element to tap"); return }
        e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    func hittableButtons(_ tag: String) {
        for b in app.buttons.allElementsBoundByIndex where b.isHittable { note("\(tag) button '\(b.label)' id='\(b.identifier)' \(b.frame)") }
        for b in app.switches.allElementsBoundByIndex { note("\(tag) switch '\(b.label)' val='\(b.value ?? "")' \(b.frame)") }
    }

    func dumpFields(_ tag: String) {
        for tf in app.textFields.allElementsBoundByIndex { note("\(tag) textField '\(tf.label)' id='\(tf.identifier)' ph='\(tf.placeholderValue ?? "")' val='\(tf.value ?? "")' hit=\(tf.isHittable)") }
        for tv in app.textViews.allElementsBoundByIndex { note("\(tag) textView '\(tv.label)' id='\(tv.identifier)' ph='\(tv.placeholderValue ?? "")' val='\(tv.value ?? "")' hit=\(tv.isHittable)") }
    }

    func test02_goal1_categories() {
        app.launch()
        snap("02a-start")
        tapButton("Edit")
        snap("02b-edit")
        tapCenter(app.buttons["Add Category"].firstMatch)
        snap("02c-addcat-sheet")
        dumpFields("02c")
        tapButton("Create New Category")
        snap("02c2-create-new")
        dumpFields("02c2")
        hittableButtons("02c2")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) {
            tf.tap()
            tf.typeText("Orders")
            snap("02d-typed-orders")
            hittableButtons("02d")
            tf.typeText("\n")
            Thread.sleep(forTimeInterval: 1)
            snap("02e-after-return")
            dumpFields("02e")
        }
    }

    func test03_goal1_moreCategoriesAndRestock() {
        app.launch()
        tapButton("Edit")
        tapCenter(app.buttons["Add Category"].firstMatch)
        tapButton("Create New Category")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) {
            tf.tap()
            tf.typeText("Restock\n")
            Thread.sleep(forTimeInterval: 0.8)
            tf.typeText("Market\n")
            Thread.sleep(forTimeInterval: 0.8)
            snap("03a-added-three")
        }
        app.buttons["checkmark"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("03b-after-sheet")
        if app.buttons["Done Editing"].exists { tapCenter(app.buttons["Done Editing"].firstMatch) }
        snap("03c-main-with-cards")
        let restock = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Restock'")).firstMatch
        if restock.waitForExistence(timeout: 3) { restock.tap() }
        snap("03d-restock-open")
        hittableButtons("03d")
        dumpFields("03d")
    }

    func openCard(_ name: String) {
        let c = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if c.waitForExistence(timeout: 3) {
            if !c.isHittable { app.swipeUp(velocity: .slow) }
            c.tap(); Thread.sleep(forTimeInterval: 0.8)
        } else { note("no card \(name)") }
    }

    func test04_restockAddRow() {
        app.launch()
        openCard("Restock")
        tapButton("Add task")
        snap("04a-addtask-open")
        hittableButtons("04a")
        dumpFields("04a")
    }

    func test05_restockList() {
        app.launch()
        openCard("Restock")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 2)
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch
        if opts.waitForExistence(timeout: 3) { note("opts hittable \(opts.isHittable) \(opts.frame)"); opts.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("05a-options-popover")
        tapButton("List")
        tapButton("Repeating")
        snap("05b-list-repeating-picked")
        for t in app.staticTexts.allElementsBoundByIndex where t.frame.minY > 600 && t.frame.minY < 760 { note("05b text '\(t.label)'") }
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("05c-after-done")
        dumpFields("05c")
        let field = app.textFields["Add task"].exists ? app.textFields["Add task"] : app.textViews["Add task"]
        if field.waitForExistence(timeout: 3) {
            if !(field.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { field.tap() }
            field.typeText("Weekly restock\n")
            Thread.sleep(forTimeInterval: 1.5)
        }
        snap("05d-list-added")
        hittableButtons("05d")
        dumpFields("05d")
    }

    /// The widest hittable-or-not button with this label (to skip the keyboard's small Done).
    func widest(_ label: String) -> XCUIElement? {
        let all = app.buttons.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex
        return all.max(by: { $0.frame.width < $1.frame.width })
    }

    func test06_restockItems() {
        app.launch()
        openCard("Restock")
        snap("06a-restock-card")
        hittableButtons("06a")
        dumpFields("06a")
        // Open the list's Add Item
        let addItemBtn = app.buttons["Add item to Weekly restock"].firstMatch
        if addItemBtn.waitForExistence(timeout: 2) { addItemBtn.tap() }
        Thread.sleep(forTimeInterval: 1.5)
        dumpFields("06a2")
        let f = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Add Item'")).firstMatch
        let tv = app.textViews.matching(NSPredicate(format: "placeholderValue == 'Add Item'")).firstMatch
        let field = f.exists ? f : tv
        if field.waitForExistence(timeout: 3) {
            typeLines(["flour", "sugar", "butter", "eggs", "vanilla", "baking soda", "cocoa", "piping bags", "cake boards", "boxes", "ribbon", "labels"], into: field)
        } else { note("no Add Item field") }
        snap("06b-items-typed")
        // keyboard down
        let kb = app.buttons["keyboard.chevron.compact.down"].firstMatch
        if kb.exists { kb.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("06c-restock-done")
        app.swipeUp(velocity: .slow)
        snap("06d-restock-scrolled")
    }

    func addTaskField() -> XCUIElement {
        let f = app.textFields["Add task"].firstMatch
        return f.exists ? f : app.textViews["Add task"].firstMatch
    }

    func keyboardDown() {
        let kb = app.buttons["keyboard.chevron.compact.down"].firstMatch
        if kb.exists { kb.tap(); Thread.sleep(forTimeInterval: 1) }
    }

    func closeAllCards() {
        let c = app.buttons["Close all cards"].firstMatch
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 1) }
    }

    func test07_orders() {
        app.launch()
        closeAllCards()
        openCard("Orders")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 1.5)
        let field = addTaskField()
        var n = 0
        for line in ["Maya birthday cake Sat 10am pickup", "Okafor wedding tasting Dec 19", "Lee gluten-free loaf Thu"] {
            n += 1
            if !field.exists { tapButton("Add task"); Thread.sleep(forTimeInterval: 1.5) }
            addTaskField().typeText(line + "\n")
            Thread.sleep(forTimeInterval: 3.5)
            snap("07a-order-\(n)")
        }
        keyboardDown()
        snap("07b-orders-card")
        hittableButtons("07b")
        // Market, by mistake
        openCard("Market")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 1.5)
        addTaskField().typeText("Henderson 3 dozen sugar cookies Fri\n")
        Thread.sleep(forTimeInterval: 3.5)
        snap("07c-market-mistake")
        keyboardDown()
        snap("07d-market-card")
        closeAllCards()
        snap("07e-all-closed")
    }

    func text(_ prefix: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    func test08_fixupAndMarketMistake() {
        app.launch()
        closeAllCards()
        openCard("Orders")
        // Accept the offered date on Okafor, as the app suggests
        let setDate = app.buttons["Set date to Saturday, December 19"].firstMatch
        if setDate.waitForExistence(timeout: 3) { setDate.tap(); Thread.sleep(forTimeInterval: 2) }
        snap("08a-okafor-set-date")
        // (Test setup: my script put Henderson in Orders; take it out to re-add it in Market by mistake)
        let h = text("Henderson")
        if h.waitForExistence(timeout: 3) { h.swipeLeft(); Thread.sleep(forTimeInterval: 1) }
        snap("08b-henderson-swiped")
        hittableButtons("08b")
        let del = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete Henderson'")).firstMatch
        if del.exists { del.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("08c-henderson-deleted")
        closeAllCards()
        openCard("Market")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 1.5)
        addTaskField().typeText("Henderson 3 dozen sugar cookies Fri\n")
        Thread.sleep(forTimeInterval: 3.5)
        keyboardDown()
        snap("08d-market-mistake")
        closeAllCards()
        snap("08e-all-closed")
    }

    func swipeDelete(_ prefix: String, tag: String) {
        let h = text(prefix)
        guard h.waitForExistence(timeout: 3) else { note("\(tag): no row \(prefix)"); return }
        h.swipeLeft(); Thread.sleep(forTimeInterval: 1)
        snap("\(tag)-swiped")
        let del = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Delete \(prefix)")).firstMatch
        if del.exists { note("\(tag): delete button '\(del.label)' hit=\(del.isHittable)"); del.tap(); Thread.sleep(forTimeInterval: 1) }
        else { hittableButtons(tag) }
        snap("\(tag)-deleted")
    }

    func test09_cleanupMistakes() {
        app.launch()
        snap("09a-launch")
        closeAllCards()
        openCard("Orders")
        swipeDelete("Henderson", tag: "09b")
        closeAllCards()
        openCard("Market")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 1.5)
        addTaskField().typeText("Henderson 3 dozen sugar cookies Fri\n")
        Thread.sleep(forTimeInterval: 3.5)
        keyboardDown()
        snap("09c-market-this-week")
        closeAllCards()
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        openCard("Market")
        swipeDelete("Henderson", tag: "09d")
        closeAllCards()
        snap("09e-next-week")
        tapButton("Previous week")
        Thread.sleep(forTimeInterval: 1.5)
        snap("09f-this-week")
    }

    /// Opens the week's drop-down and its search, types `q`, snaps, taps the first result.
    func search(_ q: String, tag: String, tapResult: Bool = true) {
        if !app.buttons["Search"].firstMatch.exists {
            let strip = app.buttons["Week days"].firstMatch
            if strip.waitForExistence(timeout: 3) { strip.tap(); Thread.sleep(forTimeInterval: 1) }
            snap("\(tag)1-dropdown")
        }
        let sb = app.buttons["Search"].firstMatch
        if sb.waitForExistence(timeout: 3) { sb.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("\(tag)2-search-open")
        dumpFields(tag)
        let f = app.searchFields.firstMatch.exists ? app.searchFields.firstMatch : app.textFields.firstMatch
        if f.waitForExistence(timeout: 3) { f.typeText(q); Thread.sleep(forTimeInterval: 1.2) }
        snap("\(tag)3-results")
        let results = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", q)).allElementsBoundByIndex
        for r in results { note("\(tag) result button '\(r.label)' hit=\(r.isHittable) \(r.frame)") }
        for t in app.staticTexts.allElementsBoundByIndex where t.frame.minY > 140 && t.frame.minY < 560 { note("\(tag) text '\(t.label)'") }
        guard tapResult else { return }
        if let r = results.first(where: { $0.isHittable }) { r.tap() }
        else { let t = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", q)).firstMatch; if t.exists { t.tap() } }
        Thread.sleep(forTimeInterval: 2)
        snap("\(tag)4-after-tap")
    }

    func test10_goal2_search() {
        app.launch()
        snap("10a-main")
        search("Okafor", tag: "10b")
        search("loaf", tag: "10c")
        search("butter", tag: "10d")
    }

    func test11_searchTapRetry() {
        app.launch()
        // Okafor: tap the name text this time, snaps over time
        search("Okafor", tag: "11a", tapResult: false)
        let t = app.staticTexts["Okafor wedding tasting"].firstMatch
        if t.exists { note("11a name frame \(t.frame) hit=\(t.isHittable)"); t.tap() }
        Thread.sleep(forTimeInterval: 0.3); snap("11a5-t0.5")
        Thread.sleep(forTimeInterval: 0.7); snap("11a6-t1.5")
        Thread.sleep(forTimeInterval: 1.5); snap("11a7-t3")
        // loaf: tap the result button, but with the keyboard down first (as a person might)
        search("loaf", tag: "11b", tapResult: false)
        keyboardDown()
        snap("11b4-kb-down")
        let r = app.buttons["Lee gluten-free loaf"].firstMatch
        if r.exists { note("11b btn frame \(r.frame) hit=\(r.isHittable)"); r.tap() }
        Thread.sleep(forTimeInterval: 0.3); snap("11b5-t0.5")
        Thread.sleep(forTimeInterval: 1.2); snap("11b6-t2")
    }

    func test12_goal3_pinsAndQuickOrders() {
        app.launch()
        closeAllCards()
        tapButton("Edit")
        tapButton("Pin Orders to the top")
        snap("12a-orders-pinned-edit")
        tapCenter(app.buttons["Done Editing"].firstMatch)
        snap("12b-main-after-pin")
        // Restock list: pin it inside its card
        openCard("Restock")
        tapButton("Edit Restock")
        snap("12c-restock-card-edit")
        hittableButtons("12c")
        let pin = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'pin' AND label CONTAINS[c] 'Weekly restock'")).firstMatch
        if pin.waitForExistence(timeout: 2) { note("12c pin '\(pin.label)'"); pin.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("12d-restock-pinned")
        let done = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Done' AND label CONTAINS 'Restock'")).firstMatch
        if done.exists { done.tap() } else { tapButton("Edit Restock") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("12e-restock-after-edit")
        closeAllCards()
        // Orders: pin Maya's cake too (biggest order this week)
        openCard("Orders")
        tapButton("Edit Orders")
        let pinMaya = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'pin' AND label CONTAINS[c] 'Maya'")).firstMatch
        if pinMaya.waitForExistence(timeout: 2) { pinMaya.tap(); Thread.sleep(forTimeInterval: 0.8) }
        let doneO = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Done' AND label CONTAINS 'Orders'")).firstMatch
        if doneO.exists { doneO.tap() } else { tapButton("Edit Orders") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("12f-orders-maya-pinned")
        // Three more orders, quickly
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 1.5)
        var n = 0
        for line in ["Patel 2 dozen macarons Sat", "Nguyen sheet cake Dec 18", "Church bake sale brownies Sat"] {
            n += 1
            addTaskField().typeText(line + "\n")
            Thread.sleep(forTimeInterval: 1.2)
            snap("12g-quick-\(n)")
        }
        Thread.sleep(forTimeInterval: 3)
        snap("12h-after-quick")
        keyboardDown()
        snap("12i-kb-down")
        Thread.sleep(forTimeInterval: 10)
        snap("12j-later")
        for t in app.staticTexts.allElementsBoundByIndex where t.frame.minY > 100 && t.frame.minY < 780 { note("12j text '\(t.label)' y=\(Int(t.frame.minY))") }
    }

    func test13_goal4_thursday() {
        launch(on: "2026-12-10")
        Thread.sleep(forTimeInterval: 2)
        snap("13a-thursday-main")
        closeAllCards()
        openCard("Orders")
        snap("13b-orders-thursday")
        tapButton("Complete Lee gluten-free loaf")
        Thread.sleep(forTimeInterval: 1)
        snap("13c-lee-ticked")
        closeAllCards()
        // Move Henderson from Market to Orders without retyping
        openCard("Market")
        let h = text("Henderson")
        if h.waitForExistence(timeout: 3) {
            h.press(forDuration: 1.2)
            Thread.sleep(forTimeInterval: 1)
            snap("13d-henderson-longpress")
            hittableButtons("13d")
            if app.keyboards.count > 0 { keyboardDown() }
            text("Henderson").swipeRight()
            Thread.sleep(forTimeInterval: 1)
            snap("13e-henderson-swiperight")
            hittableButtons("13e")
        }
    }

    func test14_goal4_move() {
        launch(on: "2026-12-10")
        closeAllCards()
        openCard("Market")
        text("Henderson").swipeRight()
        Thread.sleep(forTimeInterval: 1)
        let mv = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Move Henderson'")).firstMatch
        if mv.waitForExistence(timeout: 2) { mv.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("14a-move-menu")
        hittableButtons("14a")
        for t in app.staticTexts.allElementsBoundByIndex where t.isHittable { note("14a text '\(t.label)'") }
        let orders = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Orders'")).allElementsBoundByIndex.filter { $0.isHittable && !$0.label.hasPrefix("Open Orders") }
        if let o = orders.first { note("14a tapping '\(o.label)'"); o.tap(); Thread.sleep(forTimeInterval: 1.5) }
        snap("14b-after-move")
        closeAllCards()
        snap("14c-main-after-move")
        search("Henderson", tag: "14d")
        Thread.sleep(forTimeInterval: 1.5)
        snap("14d5-later")
    }

    func itemOrder(_ tag: String) {
        let items = ["flour","sugar","butter","eggs","vanilla","baking soda","cocoa","piping bags","cake boards","boxes","ribbon","labels"]
        var rows: [(String, CGFloat, String)] = []
        for i in items {
            let t = app.staticTexts[i].firstMatch
            if t.exists { rows.append((i, t.frame.minY, app.buttons["Complete \(i)"].exists ? "open" : (app.buttons["Mark \(i) incomplete"].exists ? "ticked" : "?"))) }
        }
        note("\(tag) order: " + rows.sorted { $0.1 < $1.1 }.map { "\($0.0)[\($0.2)]" }.joined(separator: ", "))
    }

    func tapItem(_ i: String) {
        let b = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@ AND (label BEGINSWITH 'Complete' OR label BEGINSWITH 'Uncheck' OR label BEGINSWITH 'Mark')", " " + i)).firstMatch
        if b.exists { if !b.isHittable { app.swipeUp(velocity: .slow) }; b.tap(); Thread.sleep(forTimeInterval: 0.6) } else { note("no button for item \(i)") }
    }

    func test15_goal5_saturdayShopping() {
        launch(on: "2026-12-12")
        Thread.sleep(forTimeInterval: 2)
        snap("15a-saturday-main")
        closeAllCards()
        snap("15a2-closed")
        openCard("Restock")
        snap("15b-restock-open")
        let fold = app.buttons["Fold Weekly restock"].firstMatch
        if fold.exists && fold.label == "Expand list" { fold.tap(); Thread.sleep(forTimeInterval: 1) }
        app.swipeUp(velocity: .slow)
        snap("15b2-restock-expanded")
        itemOrder("15b")
        for i in ["flour", "butter", "eggs", "boxes", "ribbon"] { tapItem(i) }
        snap("15c-five-ticked")
        itemOrder("15c")
        for b in app.buttons.allElementsBoundByIndex where b.label.contains("sugar") || b.label.contains("flour") { note("15c btn '\(b.label)'") }
        tapItem("sugar")
        snap("15d-sugar-ticked")
        itemOrder("15d")
        tapItem("sugar")
        snap("15e-sugar-unticked")
        itemOrder("15e")
    }

    func test16_goal5_sugarAndReset() {
        launch(on: "2026-12-12")
        closeAllCards()
        openCard("Restock")
        let fold = app.buttons["Fold Weekly restock"].firstMatch
        if fold.exists && fold.label == "Expand list" { fold.tap(); Thread.sleep(forTimeInterval: 1) }
        app.swipeUp(velocity: .slow)
        snap("16a-reopened-state")
        itemOrder("16a")
        tapItem("sugar")
        snap("16b-sugar-ticked")
        itemOrder("16b")
        let sug = app.buttons["Mark sugar incomplete"].firstMatch
        if sug.exists { sug.tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("16c-sugar-unticked")
        itemOrder("16c")
        // Reset in one go: try 1, long-press the list's name
        let name = text("Weekly restock")
        name.press(forDuration: 1.2)
        Thread.sleep(forTimeInterval: 1)
        snap("16d-try1-longpress")
        hittableButtons("16d")
        keyboardDown()
        // try 2: the list's type/mode button
        let opt = app.buttons["Task options: List, Repeating"].firstMatch
        if opt.exists { opt.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("16e-try2-options")
        hittableButtons("16e")
        let pdone = widest("Done")
        if let d = pdone, d.frame.width > 150 { d.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); Thread.sleep(forTimeInterval: 0.8) }
        // try 3: swipe the list's row
        text("Weekly restock").swipeRight()
        Thread.sleep(forTimeInterval: 1)
        snap("16f-try3-swiperight")
        hittableButtons("16f")
        let ua = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'uncheck'")).firstMatch
        if ua.exists { note("16f uncheck '\(ua.label)' enabled=\(ua.isEnabled)"); ua.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("16g-after-uncheck-all")
        itemOrder("16g")
        for t in app.staticTexts.allElementsBoundByIndex where t.label.contains("Unchecked") || t.label.contains("Undo") { note("16g note '\(t.label)'") }
        // Delete checked items? look at swipe-left too
        text("Weekly restock").swipeLeft()
        Thread.sleep(forTimeInterval: 1)
        snap("16h-swipeleft-list")
        hittableButtons("16h")
        app.staticTexts["vanilla"].firstMatch.tap()  // tap elsewhere in the card to close the trash
        Thread.sleep(forTimeInterval: 0.8)
        keyboardDown()
        // Close Restock and open it again
        let close = app.buttons["Close Restock"].firstMatch
        if close.exists { if !close.isHittable { app.swipeUp(velocity: .slow) }; close.tap(); Thread.sleep(forTimeInterval: 2) }
        snap("16i-restock-closed")
        openCard("Restock")
        Thread.sleep(forTimeInterval: 1)
        snap("16j-restock-reopened")
    }

    func safeButtons(_ tag: String) {
        let labels = app.buttons.allElementsBoundByIndex.compactMap { $0.exists ? $0.label : nil }
        note("\(tag) buttons: " + labels.filter { !$0.hasPrefix("Open ") && !$0.hasPrefix("Complete ") && !$0.hasPrefix("Mark ") }.joined(separator: " | "))
    }

    func test17_goal5_closeReopen_goal6_marketList() {
        launch(on: "2026-12-12")
        closeAllCards()
        openCard("Restock")
        let fold = app.buttons["Fold Weekly restock"].firstMatch
        if fold.exists && fold.label == "Expand list" { fold.tap(); Thread.sleep(forTimeInterval: 1) }
        // swipe left on the list's row: anything like "delete checked items"?
        text("Weekly restock").swipeLeft()
        Thread.sleep(forTimeInterval: 1)
        snap("17a-list-swipeleft")
        safeButtons("17a")
        text("Weekly restock").swipeRight()   // close the trash
        Thread.sleep(forTimeInterval: 1)
        snap("17a2-trash-closed")
        // Close Restock and open it again
        let close = app.buttons["Close Restock"].firstMatch
        if close.exists { if !close.isHittable { app.swipeUp(velocity: .slow) }; close.tap(); Thread.sleep(forTimeInterval: 2) }
        snap("17b-restock-closed")
        openCard("Restock")
        Thread.sleep(forTimeInterval: 1)
        snap("17c-restock-reopened")
        closeAllCards()
        // Goal 6: Market setup list, every Saturday
        openCard("Market")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 2)
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch
        if opts.waitForExistence(timeout: 3) { opts.tap(); Thread.sleep(forTimeInterval: 1) }
        tapButton("List")
        tapButton("Repeating")
        tapButton("Saturday")
        Thread.sleep(forTimeInterval: 0.6)
        snap("17d-market-options")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.isHittable { note("17d text '\(t.label)'") }
        if let d = widest("Done"), d.frame.width > 150 { d.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); Thread.sleep(forTimeInterval: 1) }
        snap("17e-market-field")
        dumpFields("17e")
        let f = addTaskField()
        if f.exists { f.typeText("Market setup\n"); Thread.sleep(forTimeInterval: 2) }
        snap("17f-market-list-added")
        keyboardDown()
        let addItem = app.buttons["Add item to Market setup"].firstMatch
        if addItem.waitForExistence(timeout: 3) { addItem.tap(); Thread.sleep(forTimeInterval: 1.5) }
        let itemField = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Add Item'")).firstMatch
        if itemField.waitForExistence(timeout: 3) {
            typeLines(["tent", "table", "cash box", "card reader", "signs", "price tags"], into: itemField)
        } else { note("17 no item field") }
        keyboardDown()
        snap("17g-market-list-done")
        app.swipeUp(velocity: .slow)
        snap("17h-market-list-scrolled")
    }

    func test18_goal6_cancelAndUndo() {
        launch(on: "2026-12-12")
        closeAllCards()
        openCard("Orders")
        snap("18a-orders")
        swipeDelete("Maya", tag: "18b")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && (t.label.contains("Deleted") ) { note("18b toast '\(t.label)'") }
        swipeDelete("Patel", tag: "18c")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && (t.label.contains("Deleted") ) { note("18c toast '\(t.label)'") }
        let undo = app.buttons["Undo"].firstMatch
        if undo.exists { note("undo hittable \(undo.isHittable)"); undo.tap(); Thread.sleep(forTimeInterval: 1.2) } else { note("no Undo button") }
        snap("18d-after-undo")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minY > 120 && t.frame.minY < 780 { note("18d text '\(t.label)'") }
    }

    func test19_goal6_undoForReal() {
        launch(on: "2026-12-12")
        closeAllCards()
        // Patel's delete was too long ago for its Undo: is there a trash / recently deleted somewhere?
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.5)
        snap("19a-settings-top")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.isHittable { note("19a '\(t.label)'") }
        app.swipeUp(velocity: .slow)
        snap("19b-settings-more")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.isHittable { note("19b '\(t.label)'") }
        app.swipeUp(velocity: .slow)
        snap("19b2-settings-more")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.isHittable { note("19b2 '\(t.label)'") }
        let done = app.buttons["Done"].firstMatch
        if done.exists { done.tap() } else { app.swipeDown(velocity: .fast) }
        Thread.sleep(forTimeInterval: 1.2)
        openCard("Orders")
        // delete one by mistake and take it back at once
        let c = text("Church")
        c.swipeLeft(); Thread.sleep(forTimeInterval: 0.8)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete Church'")).firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.5)
        snap("19c-church-deleted")
        let undo = app.buttons["Undo delete"].firstMatch
        if undo.exists { undo.tap(); Thread.sleep(forTimeInterval: 1.2) } else { note("no Undo delete") }
        snap("19d-church-back")
        // Patel retyped
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 1.5)
        addTaskField().typeText("Patel 2 dozen macarons Sat\n")
        Thread.sleep(forTimeInterval: 3)
        keyboardDown()
        snap("19e-patel-retyped")
    }

    func test20_goal7_christmasEve() {
        launch(on: "2026-12-12")
        closeAllCards()
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        snap("20a-next-week")
        openCard("Orders")
        snap("20b-next-orders")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 1.5)
        addTaskField().typeText("Christmas Eve 6 yule logs 2pm pickup\n")
        Thread.sleep(forTimeInterval: 3.5)
        snap("20c-yule-added")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minY > 60 && t.frame.minY < 780 { note("20c text '\(t.label)' \(t.value ?? "")") }
        Thread.sleep(forTimeInterval: 4)
        snap("20d-yule-later")
        keyboardDown()
        snap("20e-kb-down")
        safeButtons("20e")
    }

    func test21_goal7_reminder() {
        launch(on: "2026-12-12")
        closeAllCards()
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        openCard("Orders")
        // Accept the offered due date
        let sd = app.buttons["Set date to Thursday, December 24"].firstMatch
        if sd.waitForExistence(timeout: 3) { sd.tap(); Thread.sleep(forTimeInterval: 2) }
        snap("21a-yule-set-date")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minY > 60 && t.frame.minY < 780 { note("21a text '\(t.label)' \(t.value ?? "")") }
        let ok = app.buttons["OK"].firstMatch
        if ok.exists && ok.isHittable { ok.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("21b-after-ok")
        // Open the yule order's options and its time
        let opt = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex.first { $0.isHittable && $0.frame.minY < 330 }
        let yule = text("Christmas Eve")
        note("yule exists \(yule.exists) frame \(yule.frame)")
        // find the options button on the yule row
        let rowY = yule.frame.minY
        let rowOpt = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex.first { abs($0.frame.minY - rowY) < 30 }
        if let o = rowOpt ?? opt { o.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("21c-yule-options")
        safeButtons("21c")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.isHittable { note("21c text '\(t.label)'") }
        let timeB = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'time' OR label CONTAINS 'PM'")).allElementsBoundByIndex.first { $0.isHittable && !$0.label.hasPrefix("Change") }
        if let tb = timeB { note("tap time '\(tb.label)'"); tb.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("21d-time-page")
        safeButtons("21d")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.isHittable { note("21d text '\(t.label)'") }
    }

    func test22_goal7_timePage() {
        launch(on: "2026-12-12")
        closeAllCards()
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.2)
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.5)
        snap("22a-christmas-week")
        openCard("Orders")
        snap("22b-christmas-orders")
        let yule = text("Christmas Eve")
        let rowY = yule.frame.minY
        let rowOpt = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex.first { abs($0.frame.minY - rowY) < 30 }
        if let o = rowOpt { o.tap(); Thread.sleep(forTimeInterval: 1) }
        let tb = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Time:'")).firstMatch
        if tb.waitForExistence(timeout: 2) { tb.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("22c-time-page")
        safeButtons("22c")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.isHittable { note("22c text '\(t.label)'") }
        // Alert choices
        let alertB = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'alert' OR label CONTAINS[c] 'before' OR label CONTAINS[c] 'At the time'")).allElementsBoundByIndex.first { $0.isHittable }
        if let a = alertB { note("tap alert '\(a.label)'"); a.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("22d-alert-choices")
        safeButtons("22d")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.isHittable { note("22d text '\(t.label)'") }
    }

    func test23_goal7_settingsReminderAndHelp() {
        launch(on: "2026-12-12")
        closeAllCards()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.5)
        let nine = app.buttons.matching(NSPredicate(format: "label CONTAINS '9:00 AM' OR value CONTAINS '9:00 AM'")).firstMatch
        if !nine.isHittable { app.swipeUp(velocity: .slow) }
        snap("23a-settings-reminders")
        safeButtons("23a")
        for e in app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '9:00' OR label CONTAINS 'Day Before'")).allElementsBoundByIndex { note("23a elem \(e.elementType.rawValue) '\(e.label)' val='\(e.value ?? "")' hit=\(e.isHittable)") }
        if nine.exists && nine.isHittable { nine.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("23b-time-menu")
        safeButtons("23b")
        let one = app.buttons["1:00 PM"].firstMatch
        if one.exists && one.isHittable { one.tap(); Thread.sleep(forTimeInterval: 1) } else { note("no 1:00 PM choice") }
        snap("23c-1pm-set")
        // Help: how do I remind myself the day before?
        let help = app.buttons.matching(NSPredicate(format: "label CONTAINS 'How to Use'")).firstMatch
        if !help.isHittable { app.swipeUp(velocity: .slow) }
        if help.exists { help.tap(); Thread.sleep(forTimeInterval: 1.5) }
        snap("23d-help")
        safeButtons("23d")
        let dates = app.buttons["Dates"].firstMatch
        if dates.exists { dates.tap(); Thread.sleep(forTimeInterval: 1.5) }
        snap("23e-help-dates")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.isHittable { note("23e text '\(t.label)'") }
        app.swipeUp(velocity: .slow)
        snap("23f-help-dates-more")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.isHittable { note("23f text '\(t.label)'") }
    }

    func test24_goal7_settingsReminderRetry() {
        // (re-run)
        launch(on: "2026-12-12")
        closeAllCards()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.5)
        app.swipeUp(velocity: .slow)
        Thread.sleep(forTimeInterval: 1)
        let at = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'At,'")).firstMatch
        if !at.exists { app.swipeDown(velocity: .slow); Thread.sleep(forTimeInterval: 1) }
        snap("24a0-settings")
        safeButtons("24a0")
        note("at exists \(at.exists) '\(at.exists ? at.label : "")'")
        if at.exists { at.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5)).tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("24a-time-menu")
        let pm = app.buttons.matching(NSPredicate(format: "label CONTAINS 'PM' OR label CONTAINS 'AM'")).allElementsBoundByIndex.filter { $0.exists }.map { $0.label }
        note("24a choices: \(pm.joined(separator: ", "))")
        let one = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '1:00'")).firstMatch
        if one.exists { one.tap(); Thread.sleep(forTimeInterval: 1) } else { note("no 1:00 PM") }
        snap("24b-after-pick")
        note("24b now: " + (app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'At,'")).firstMatch.label))
        for e in app.staticTexts.allElementsBoundByIndex where e.exists && e.label.contains("Expiration Reminders:") { note("24b footer '\(e.label)'") }
        // Help ▸ Dates
        app.swipeUp(velocity: .slow)
        let help = app.buttons.matching(NSPredicate(format: "label CONTAINS 'How to Use'")).firstMatch
        if help.exists { help.tap(); Thread.sleep(forTimeInterval: 1.5) }
        let dates = app.buttons["Dates"].firstMatch
        for _ in 0..<7 where !(dates.exists && dates.isHittable) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5)))
            Thread.sleep(forTimeInterval: 0.8)
        }
        if dates.exists && dates.isHittable { dates.tap(); Thread.sleep(forTimeInterval: 1.5) } else { note("Dates pill not hittable") }
        snap("24c-help-dates")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.isHittable { note("24c text '\(t.label)'") }
        app.swipeUp(velocity: .slow)
        snap("24d-help-dates-more")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.isHittable { note("24d text '\(t.label)'") }
        app.swipeUp(velocity: .slow)
        snap("24e-help-dates-more2")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.isHittable { note("24e text '\(t.label)'") }
    }

    func texts(_ tag: String, minY: CGFloat = 60, maxY: CGFloat = 790) {
        let ts = app.staticTexts.allElementsBoundByIndex.filter { $0.exists && $0.frame.minY > minY && $0.frame.minY < maxY }.map { $0.label + (($0.value as? String).map { $0.isEmpty ? "" : " {\($0)}" } ?? "") }
        note("\(tag) texts: " + ts.joined(separator: " | "))
    }

    func test25_goal8_monday21() {
        launch(on: "2026-12-21")
        Thread.sleep(forTimeInterval: 3)
        snap("25a-monday-open")
        texts("25a")
        safeButtons("25a")
        // Roll-up groups, if it's showing
        for g in ["Left Behind", "Carried Over", "Done", "Goals"] {
            let b = app.buttons[g].firstMatch
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.8); snap("25b-rollup-\(g.replacingOccurrences(of: " ", with: ""))"); texts("25b-\(g)") }
        }
        let close = app.buttons["Close"].firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("25c-main")
        texts("25c")
        closeAllCards()
        openCard("Restock")
        snap("25d-restock")
        texts("25d")
        let fold = app.buttons["Fold Weekly restock"].firstMatch
        if fold.exists && fold.label == "Expand list" { fold.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("25e-restock-expanded")
        itemOrder("25e")
        closeAllCards()
        openCard("Market")
        snap("25f-market")
        texts("25f")
        closeAllCards()
        openCard("Orders")
        snap("25g-orders")
        texts("25g")
        closeAllCards()
        // last week (Dec 14): did Market setup come back for Sat Dec 19?
        tapButton("Previous week"); Thread.sleep(forTimeInterval: 1.5)
        snap("25h-last-week")
        texts("25h")
        openCard("Market")
        snap("25i-last-week-market")
        texts("25i")
        closeAllCards()
        openCard("Orders")
        snap("25j-last-week-orders")
        texts("25j")
        closeAllCards()
        tapButton("Previous week"); Thread.sleep(forTimeInterval: 1.5)
        openCard("Market")
        snap("25k-dec7-market")
        texts("25k")
    }

    func test26_goal9_searchLater() {
        launch(on: "2026-12-21")
        Thread.sleep(forTimeInterval: 2)
        let close = app.buttons["Close"].firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1.2) }
        closeAllCards()
        search("Okafor", tag: "26a")
        texts("26a-after")
        Thread.sleep(forTimeInterval: 1.5)
        snap("26a5-later")
        search("yule", tag: "26b")
        texts("26b-after")
        // The roll-up again, from the drop-down, to see all four left behind
        let strip = app.buttons["Week days"].firstMatch
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1)
        if strip.exists { strip.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("26c-dropdown-monday")
        texts("26c")
        safeButtons("26c")
        let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Last Week'")).firstMatch
        if lw.exists { lw.tap(); Thread.sleep(forTimeInterval: 1.5) }
        app.swipeUp(velocity: .slow)
        snap("26d-rollup-scrolled")
        texts("26d")
    }

    func test27_helpAndFinalLook() {
        launch(on: "2026-12-21")
        Thread.sleep(forTimeInterval: 2)
        let close = app.buttons["Close"].firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1.2) }
        closeAllCards()
        openCard("Orders")
        snap("27a-final-orders")
        texts("27a")
        closeAllCards()
        snap("27b-final-main")
        tapButton("Settings"); Thread.sleep(forTimeInterval: 1.5)
        app.swipeUp(velocity: .slow); app.swipeUp(velocity: .slow)
        let help = app.buttons.matching(NSPredicate(format: "label CONTAINS 'How to Use'")).firstMatch
        if help.exists { help.tap(); Thread.sleep(forTimeInterval: 1.5) }
        for i in 1...6 {
            let mid = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
            mid.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.6)))
            Thread.sleep(forTimeInterval: 1)
            let sel = app.buttons.allElementsBoundByIndex.filter { $0.exists && $0.isSelected }.map { $0.label }
            note("27c page \(i) selected: \(sel)")
            if sel.contains("Dates") { break }
        }
        snap("27c-help-dates")
        texts("27c")
        app.swipeUp(velocity: .slow)
        snap("27d-help-dates-2")
        texts("27d")
        app.swipeUp(velocity: .slow)
        snap("27e-help-dates-3")
        texts("27e")
    }
}
