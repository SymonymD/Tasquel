import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-walt-conflicts"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    /// The launch arguments, with the app's clock on `day` (yyyy-MM-dd).
    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-demoToday", day,
         // Walt reads his phone at the largest standard text size.
         "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"]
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

    /// Prints every button and static text label on screen, for the log.
    func dumpLabels(_ tag: String) {
        if tag != "" { return }  // the snap's .txt has the full tree; enumerating can fail mid-animation
        let btns = app.buttons.allElementsBoundByIndex.prefix(60).map { $0.label }
        print("REVIEW: [\(tag)] buttons: \(btns)")
    }

    /// Watch the whole tour, page by page.
    func test01_tour() {
        app.launch()
        snap("01a-tour-start")
        dumpLabels("tour0")
        for i in 1...14 {
            if app.buttons["Let's Go!"].exists && app.buttons["Let's Go!"].isHittable {
                snap("01b-tour-last")
                break
            }
            var moved = false
            for label in ["Next", "Continue", "Next Tip", "Show Me", "Got It"] {
                let b = app.buttons[label].firstMatch
                if b.exists && b.isHittable { b.tap(); moved = true; break }
            }
            if !moved { app.swipeLeft() }
            Thread.sleep(forTimeInterval: 0.6)
            snap(String(format: "01a-tour-%02d", i))
            dumpLabels("tour\(i)")
        }
    }

    func dumpFields(_ tag: String) {
        if tag != "" { return }
        let tf = app.textFields.allElementsBoundByIndex.prefix(20).map { "\($0.identifier)|\($0.placeholderValue ?? "")|\($0.value as? String ?? "")" }
        let tv = app.textViews.allElementsBoundByIndex.prefix(20).map { "\($0.identifier)|\($0.value as? String ?? "")" }
        print("REVIEW: [\(tag)] textFields: \(tf) textViews: \(tv)")
    }

    /// First minute looking, then goal 1: make places for chart, appointments, groceries.
    func test02_lookAndPlaces() {
        app.launch()
        // The tour shows again from page 1; page through it to the end and tap Let's Go!
        for _ in 0..<6 {
            if app.buttons["Let's Go!"].waitForExistence(timeout: 1.5) { app.buttons["Let's Go!"].tap(); break }
            if app.buttons["Next"].exists { app.buttons["Next"].tap(); Thread.sleep(forTimeInterval: 0.6) }
        }
        Thread.sleep(forTimeInterval: 1)
        snap("02a-main-first-look")
        dumpLabels("main")
        app.swipeUp()
        snap("02b-main-scrolled")
        app.swipeDown()
        Thread.sleep(forTimeInterval: 0.5)
        // Goal 1: the tour said "Tap Edit at the bottom to add or delete categories."
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1)
        snap("02c-edit-mode")
        dumpLabels("edit")
        app.swipeUp()
        snap("02d-edit-mode-scrolled")
        dumpLabels("edit-scrolled")
        dumpFields("edit")
    }

    /// Adds a category through Edit ▸ +, naming it, snapping each step under `prefix`.
    func addCategory(_ name: String, prefix: String) {
        if !app.buttons["Add Category"].exists { tapButton("Edit"); Thread.sleep(forTimeInterval: 1) }
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1)
        snap("\(prefix)-sheet")
        dumpLabels("\(prefix)-sheet")
        dumpFields("\(prefix)-sheet")
        // Look down the saved list first, in case it's already there.
        if let saved = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", name)).allElementsBoundByIndex.first, saved.exists {
            print("REVIEW: saved category matching \(name): \(saved.label)")
        }
        let grabber = app.buttons["Sheet Grabber"].firstMatch
        if grabber.exists {
            grabber.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.2, thenDragTo: app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)))
            Thread.sleep(forTimeInterval: 0.8)
            snap("\(prefix)-sheet-tall")
            dumpLabels("\(prefix)-sheet-tall")
        }
        tapButton("Create New Category")
        Thread.sleep(forTimeInterval: 1)
        snap("\(prefix)-create")
        dumpLabels("\(prefix)-create")
        dumpFields("\(prefix)-create")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 2) {
            field.tap()
            field.typeText(name)
            Thread.sleep(forTimeInterval: 0.5)
            snap("\(prefix)-typed")
            dumpLabels("\(prefix)-typed")
        }
    }

    /// Goal 1: a place for the health chart (and look at what the Add Category sheet offers).
    func test03_addHealth() {
        app.launch()
        addCategory("Health Chart", prefix: "03a-health")
    }

    func dismissKeyboardTip() {
        let c = app.buttons["Continue"].firstMatch
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.6) }
    }

    /// Creates a category from the open Add Category sheet, picking an icon whose label
    /// contains one of `iconHints` if the icon picker offers one.
    func createCategory(_ name: String, iconHints: [String], prefix: String) {
        tapButton("Create New Category")
        Thread.sleep(forTimeInterval: 1)
        let field = app.textFields["Category name"].firstMatch
        guard field.waitForExistence(timeout: 3) else { print("REVIEW: no name field"); return }
        field.tap()
        dismissKeyboardTip()
        field.typeText(name)
        Thread.sleep(forTimeInterval: 0.5)
        snap("\(prefix)-typed")
        // The folder icon in front of the name looks tappable.
        let icon = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).firstMatch
        if icon.exists && icon.isHittable {
            icon.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("\(prefix)-icon-picker")
            dumpLabels("\(prefix)-icon-picker")
            var picked = false
            for hint in iconHints {
                let b = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", hint)).firstMatch
                if b.exists && b.isHittable { print("REVIEW: picking icon \(b.label)"); b.tap(); picked = true; break }
            }
            Thread.sleep(forTimeInterval: 0.8)
            snap("\(prefix)-icon-picked")
            dumpLabels("\(prefix)-icon-picked")
            if !picked { print("REVIEW: no icon matching \(iconHints)") }
        }
        // Back in the Create New row, tap the blue Add Category button (the last one).
        let adds = app.buttons.matching(identifier: "Add Category").allElementsBoundByIndex.filter { $0.isHittable }
        print("REVIEW: hittable Add Category buttons: \(adds.count)")
        if let add = adds.last { add.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("\(prefix)-added")
        dumpLabels("\(prefix)-added")
    }

    /// Goal 1: Health Chart and Groceries cards; take Work and Study off (Walt is retired).
    func test04_places() {
        app.launch()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1)
        createCategory("Health Chart", iconHints: ["heart", "pill", "medical", "health", "cross"], prefix: "04a-health")
        if !app.buttons["Create New Category"].exists { tapButton("Add Category") ; Thread.sleep(forTimeInterval: 1) }
        createCategory("Groceries", iconHints: ["cart", "basket", "bag", "grocer"], prefix: "04b-groceries")
        // Close the sheet with the check mark.
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("04c-edit-after-adding")
        dumpLabels("04c-edit-after-adding")
        // Walt is retired: Work and Study are clutter.
        for cat in ["Work", "Study"] {
            tapButton("Delete \(cat)")
            Thread.sleep(forTimeInterval: 1)
            snap("04d-delete-\(cat.lowercased())-asked")
            dumpLabels("04d-delete-\(cat.lowercased())-asked")
            let alertDelete = app.alerts.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).firstMatch
            let sheetDelete = app.sheets.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).firstMatch
            if alertDelete.exists { alertDelete.tap() } else if sheetDelete.exists { sheetDelete.tap() }
            Thread.sleep(forTimeInterval: 1)
            snap("04d-delete-\(cat.lowercased())-done")
        }
        tapButton("Done Editing")
        Thread.sleep(forTimeInterval: 1)
        snap("04e-main-with-places")
        dumpLabels("04e-main")
    }

    /// Goal 1 continued: Groceries (Shopping icon), then take Work and Study off.
    func test05_places2() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        snap("05a-main-before")
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1)
        createCategory("Groceries", iconHints: ["Shopping"], prefix: "05b-groceries")
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("05c-edit-after-adding")
        for cat in ["Work", "Study"] {
            tapButton("Delete \(cat)")
            Thread.sleep(forTimeInterval: 1)
            snap("05d-delete-\(cat.lowercased())-asked")
            dumpLabels("05d-delete-\(cat.lowercased())-asked")
            let alertDelete = app.alerts.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).firstMatch
            let sheetDelete = app.sheets.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).firstMatch
            if alertDelete.exists { alertDelete.tap() } else if sheetDelete.exists { sheetDelete.tap() }
            Thread.sleep(forTimeInterval: 1)
            snap("05d-delete-\(cat.lowercased())-done")
            dumpLabels("05d-delete-\(cat.lowercased())-done")
        }
        tapButton("Done Editing")
        Thread.sleep(forTimeInterval: 1)
        snap("05e-main-with-places")
        dumpLabels("05e-main")
    }

    /// Goal 1 continued: take Work and Study off (Walt is retired).
    func test06_removeWorkStudy() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        snap("06a-main-before")
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1)
        for cat in ["Work", "Study"] {
            tapButton("Delete \(cat)")
            Thread.sleep(forTimeInterval: 1)
            snap("06b-delete-\(cat.lowercased())-asked")
            dumpLabels("06b-delete-\(cat.lowercased())-asked")
            let alertDelete = app.alerts.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).firstMatch
            let sheetDelete = app.sheets.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).firstMatch
            if alertDelete.exists { print("REVIEW: alert: \(app.alerts.firstMatch.label)"); alertDelete.tap() } else if sheetDelete.exists { sheetDelete.tap() }
            Thread.sleep(forTimeInterval: 1)
            snap("06b-delete-\(cat.lowercased())-done")
            dumpLabels("06b-delete-\(cat.lowercased())-done")
        }
        tapButton("Done Editing")
        Thread.sleep(forTimeInterval: 1)
        snap("06c-main-with-places")
        dumpLabels("06c-main")
    }

    func dumpTexts(_ tag: String) {
        if tag != "" { return }
        let t = app.staticTexts.allElementsBoundByIndex.prefix(80).map { $0.label }
        print("REVIEW: [\(tag)] texts: \(t)")
    }

    /// Goal 2, first row: open Health Chart and type the first line in my own words.
    func test07_firstChartRow() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        tapButton("Open Health Chart, no tasks yet")
        Thread.sleep(forTimeInterval: 1.2)
        snap("07a-health-open")
        dumpLabels("07a"); dumpFields("07a"); dumpTexts("07a")
        // Look for an Add Task control
        let addTask = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add Task'")).firstMatch
        if addTask.exists && addTask.isHittable { addTask.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("07b-add-task")
        dumpLabels("07b"); dumpFields("07b")
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        if field.waitForExistence(timeout: 2) {
            if !field.hasFocus { field.tap() }
            dismissKeyboardTip()
            field.typeText("Pills morning and night")
            Thread.sleep(forTimeInterval: 0.8)
            snap("07c-typed-pills")
            dumpLabels("07c"); dumpTexts("07c")
        } else { print("REVIEW: no field to type in") }
    }

    /// Goal 2: type each chart row in my own words and tap the sparkles, as the tour said.
    func test08_chartRows() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        let open = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Health Chart'")).firstMatch
        if open.exists { open.tap(); Thread.sleep(forTimeInterval: 1.2) }
        let rows = ["Pills morning and night", "Walk 30 minutes a day", "8 glasses of water a day", "Blood pressure Monday and Thursday"]
        for (i, row) in rows.enumerated() {
            let tag = "08\(Character(UnicodeScalar(97 + i)!))"
            let addTask = app.buttons["Add task"].firstMatch
            let field = app.textFields["Add task"].firstMatch
            if !field.exists && addTask.exists && addTask.isHittable { addTask.tap(); Thread.sleep(forTimeInterval: 1) }
            guard field.waitForExistence(timeout: 2) else { print("REVIEW: \(tag) no field"); snap("\(tag)-nofield"); break }
            if !field.hasFocus { field.tap() }
            field.typeText(row)
            Thread.sleep(forTimeInterval: 0.5)
            let smart = app.buttons["Smart Add"].firstMatch
            if smart.waitForExistence(timeout: 2) && smart.isHittable {
                smart.tap()
                Thread.sleep(forTimeInterval: 3.5)
            } else { print("REVIEW: \(tag) no Smart Add") }
            snap("\(tag)-smart-\(row.prefix(12).replacingOccurrences(of: " ", with: "-"))")
            dumpLabels(tag); dumpTexts(tag); dumpFields(tag)
            let v = (app.textFields["Add task"].firstMatch.value as? String) ?? ""
            if v == row { print("REVIEW: \(tag) text still in the field; stopping"); break }
        }
        // Close the keyboard the way a person would: tap Done if it's there.
        tapButton("Done", timeout: 1)
        Thread.sleep(forTimeInterval: 1)
        snap("08e-health-after-rows")
        dumpLabels("08e"); dumpTexts("08e")
    }

    func openCard(_ name: String) {
        let open = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if open.exists && open.isHittable { open.tap(); Thread.sleep(forTimeInterval: 1.2) }
    }

    /// Types one task into the open card's Add Task field and taps the sparkles.
    /// If a goal editor opens, snaps it and taps Save Goal. Returns false if stuck.
    @discardableResult
    func smartAdd(_ row: String, tag: String) -> Bool {
        let field = app.textFields["Add task"].firstMatch
        if !field.exists {
            let addTask = app.buttons["Add task"].firstMatch
            if addTask.exists && addTask.isHittable { addTask.tap(); Thread.sleep(forTimeInterval: 1) }
        }
        guard field.waitForExistence(timeout: 2) else { print("REVIEW: \(tag) no field"); snap("\(tag)-nofield"); return false }
        if !field.hasFocus { field.tap() }
        field.typeText(row)
        Thread.sleep(forTimeInterval: 0.5)
        let smart = app.buttons["Smart Add"].firstMatch
        if smart.waitForExistence(timeout: 2) && smart.isHittable {
            smart.tap()
            Thread.sleep(forTimeInterval: 3.5)
        } else { print("REVIEW: \(tag) no Smart Add") }
        snap("\(tag)-smart")
        dumpLabels(tag); dumpTexts(tag); dumpFields(tag)
        let save = app.buttons["Save Goal"].firstMatch
        if save.exists {
            if !save.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.6) }
            if save.isHittable { save.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: \(tag) Save Goal not hittable") }
            snap("\(tag)-saved")
            dumpTexts("\(tag)-saved")
        }
        return true
    }

    /// Goal 2: the other three chart rows.
    func test09_chartRows2() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        snap("09a-main-start")
        openCard("Health Chart")
        snap("09b-health-open")
        dumpLabels("09b"); dumpTexts("09b")
        let rows = ["Walk 30 minutes a day", "8 glasses of water a day", "Blood pressure Monday and Thursday"]
        for (i, row) in rows.enumerated() {
            if !smartAdd(row, tag: "09\(Character(UnicodeScalar(99 + i)!))") { break }
        }
        tapButton("Done", timeout: 1)
        Thread.sleep(forTimeInterval: 1)
        snap("09f-health-after-rows")
        dumpLabels("09f"); dumpTexts("09f")
        app.swipeUp()
        snap("09g-health-after-rows-scrolled")
    }

    /// Goal 2: water and blood pressure.
    func test10_chartRows3() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        openCard("Health Chart")
        snap("10a-health-open")
        let rows = ["8 glasses of water a day", "Blood pressure Monday and Thursday"]
        for (i, row) in rows.enumerated() {
            if !smartAdd(row, tag: "10\(Character(UnicodeScalar(98 + i)!))") { break }
        }
        tapButton("Done", timeout: 1)
        Thread.sleep(forTimeInterval: 1)
        snap("10d-health-after-rows")
        app.swipeUp()
        snap("10e-health-after-rows-scrolled")
        app.swipeDown()
        Thread.sleep(forTimeInterval: 0.5)
        snap("10f-health-top")
    }

    /// Goal 3: appointments, typed in my own words with the sparkles.
    func test11_appointments() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        snap("11a-main-start")
        // Close the open Health Chart first so I can see the Appointments card.
        let close = app.buttons["Close Health Chart"].firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1) }
        openCard("Appointments")
        snap("11b-appts-open")
        let rows = ["Cardiologist Dec 10", "Physical therapy every other Wednesday", "Church potluck Sunday, bring deviled eggs"]
        for (i, row) in rows.enumerated() {
            if !smartAdd(row, tag: "11\(Character(UnicodeScalar(99 + i)!))") { break }
        }
        snap("11f-appts-after")
        app.swipeUp()
        snap("11g-appts-after-scrolled")
    }

    /// Goal 4: groceries, one per line like my magnet pad, then check off three.
    func test12_groceries() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        snap("12a-main-start")
        openCard("Groceries")
        snap("12b-groceries-open")
        let addTask = app.buttons["Add task"].firstMatch
        let field = app.textFields["Add task"].firstMatch
        if !field.exists && addTask.exists && addTask.isHittable { addTask.tap(); Thread.sleep(forTimeInterval: 1) }
        if field.waitForExistence(timeout: 2) {
            if !field.hasFocus { field.tap() }
            typeLines(["milk", "bread", "eggs", "bananas", "oatmeal", "low-salt soup"], into: field)
            Thread.sleep(forTimeInterval: 0.8)
            snap("12c-groceries-typed")
        } else { print("REVIEW: no Add task field in Groceries") }
        // Put the keyboard away: the keyboard button at the card's corner, or Done.
        if !tapButton("Done", timeout: 1) {
            let kb = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'keyboard'")).firstMatch
            if kb.exists && kb.isHittable { kb.tap() }
        }
        Thread.sleep(forTimeInterval: 1)
        snap("12d-groceries-list")
        for item in ["milk", "bread", "eggs"] {
            let b = app.buttons["Complete \(item)"].firstMatch
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: can't tick \(item)") }
        }
        snap("12e-groceries-three-ticked")
        Thread.sleep(forTimeInterval: 2)
        snap("12f-groceries-after-wait")
    }

    /// Types an amount into a goal row via its "+" (Type an amount) button, the `index`-th on screen.
    func typeAmount(_ amount: String, index: Int, tag: String) {
        let plus = app.buttons.matching(identifier: "plus").matching(NSPredicate(format: "label == 'Type an amount'")).element(boundBy: index)
        guard plus.exists else { print("REVIEW: \(tag) no Type an amount #\(index)"); return }
        if !plus.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.6) }
        plus.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("\(tag)-amount-field")
        let mins = app.textFields["Amount minutes"].firstMatch
        let f = mins.exists ? mins : app.textFields.matching(NSPredicate(format: "placeholderValue == 'Amount' OR label BEGINSWITH 'Amount'")).firstMatch
        print("REVIEW: \(tag) typing into \(f.label)")
        f.typeText(amount)
        Thread.sleep(forTimeInterval: 0.5)
        snap("\(tag)-amount-typed")
        let add = app.buttons["Add amount"].firstMatch
        if add.exists && add.isHittable { add.tap() } else { f.typeText("\n") }
        Thread.sleep(forTimeInterval: 1)
        snap("\(tag)-amount-done")
    }

    /// Goal 5: morning pills (tick today's box like my chart), 20 minutes' walk, 5 glasses.
    func test13_today() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        let closeG = app.buttons["Close Groceries"].firstMatch
        if closeG.exists && closeG.isHittable { closeG.tap(); Thread.sleep(forTimeInterval: 1) }
        openCard("Health Chart")
        snap("13a-health-open")
        // Chart habit: tick today's box on the Pills row.
        let wed = app.buttons.matching(NSPredicate(format: "label == 'Wednesday'")).firstMatch
        if wed.exists && wed.isHittable { wed.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: no Wednesday box") }
        snap("13b-pills-tapped-W")
        // Walk: I walked 20 minutes, not 30. Use the + to type it.
        typeAmount("20", index: 1, tag: "13c-walk")
        // Water: 5 glasses.
        typeAmount("5", index: 2, tag: "13d-water")
        tapButton("Done", timeout: 1)
        Thread.sleep(forTimeInterval: 1)
        snap("13e-health-after")
        app.swipeDown()
        snap("13f-health-after-top")
    }

    /// Goal 5 again: the Wednesday box did nothing, so type amounts: 1 pill, 20 min, 5 glasses.
    func test14_today2() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        openCard("Health Chart")
        snap("14a-health-open")
        typeAmount("1", index: 0, tag: "14b-pills")
        typeAmount("20", index: 1, tag: "14c-walk")
        typeAmount("5", index: 2, tag: "14d-water")
        let kb = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'keyboard'")).firstMatch
        if kb.exists && kb.isHittable { kb.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("14e-health-after")
        app.swipeDown()
        Thread.sleep(forTimeInterval: 0.5)
        snap("14f-health-after-top")
        app.swipeUp()
        Thread.sleep(forTimeInterval: 0.5)
        snap("14g-health-after-bottom")
        // What's left for today? Close the card and look at the board.
        let close = app.buttons["Close Health Chart"].firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("14h-board-whats-left")
    }

    /// A slow finger drag between two points of the screen (normalized), like a careful thumb.
    func drag(from a: CGVector, to b: CGVector, hold: TimeInterval = 0.05) {
        let w = app.windows.firstMatch
        w.coordinate(withNormalizedOffset: a).press(forDuration: hold, thenDragTo: w.coordinate(withNormalizedOffset: b),
                                                     withVelocity: XCUIGestureVelocity(300), thenHoldForDuration: 0.1)
        Thread.sleep(forTimeInterval: 0.8)
    }

    func headerState(_ tag: String) {
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Week of' OR label BEGINSWITH 'Last Week' OR label BEGINSWITH 'Next Week' OR label BEGINSWITH 'This Week'")).firstMatch
        let strip = app.buttons["Week days"].firstMatch
        print("REVIEW: [\(tag)] title=\(title.exists ? title.label : "?") strip=\(strip.exists ? strip.label : "?")")
    }

    /// Goal 5 end (what's left today?) and goal 6 (scroll slowly through everything, thumb slipping sideways).
    func test15_scrollAround() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        snap("15a-board")
        // What's left today? The strip of days looks like my chart's top row: tap it.
        let strip = app.buttons["Week days"].firstMatch
        if strip.exists { strip.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("15b-strip-tapped")
        headerState("15b")
        // Put it back the way it was if something opened: tap the strip again.
        if strip.exists && strip.isHittable { strip.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("15c-strip-again")
        headerState("15c")
        // Goal 6: open everything so I can read it all, then scroll slowly.
        tapButton("Open all cards")
        Thread.sleep(forTimeInterval: 1.2)
        snap("15d-all-open")
        headerState("15d")
        drag(from: CGVector(dx: 0.5, dy: 0.75), to: CGVector(dx: 0.5, dy: 0.40))
        snap("15e-scroll1"); headerState("15e")
        drag(from: CGVector(dx: 0.65, dy: 0.75), to: CGVector(dx: 0.30, dy: 0.45))   // thumb slides sideways
        snap("15f-scroll2-diagonal"); headerState("15f")
        drag(from: CGVector(dx: 0.5, dy: 0.75), to: CGVector(dx: 0.5, dy: 0.40))
        snap("15g-scroll3"); headerState("15g")
        drag(from: CGVector(dx: 0.75, dy: 0.55), to: CGVector(dx: 0.25, dy: 0.50))   // nearly flat slide to the left
        snap("15h-slide-left"); headerState("15h")
        drag(from: CGVector(dx: 0.5, dy: 0.75), to: CGVector(dx: 0.5, dy: 0.40))
        snap("15i-scroll4"); headerState("15i")
        drag(from: CGVector(dx: 0.5, dy: 0.35), to: CGVector(dx: 0.5, dy: 0.70))
        snap("15j-scroll-down1"); headerState("15j")
        drag(from: CGVector(dx: 0.30, dy: 0.40), to: CGVector(dx: 0.70, dy: 0.62))  // sideways the other way
        snap("15k-scroll-down2-diagonal"); headerState("15k")
        drag(from: CGVector(dx: 0.5, dy: 0.35), to: CGVector(dx: 0.5, dy: 0.70))
        snap("15l-scroll-down3"); headerState("15l")
        drag(from: CGVector(dx: 0.5, dy: 0.35), to: CGVector(dx: 0.5, dy: 0.70))
        snap("15m-scroll-down4"); headerState("15m")
    }

    func hasButton(containing text: String) -> XCUIElement? {
        let b = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
        return (b.exists && b.isHittable) ? b : nil
    }

    /// Goal 5 (the drop-down's other tabs), goal 6 (the slide that moved the week, again), and
    /// deleting the wrong grocery and getting it back.
    func test16_slipsAndDelete() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        snap("16a-board"); headerState("16a")
        let strip = app.buttons["Week days"].firstMatch
        strip.tap(); Thread.sleep(forTimeInterval: 1.2)
        for tab in ["Goals", "One-Time", "Carry Over"] {
            tapButton(tab); Thread.sleep(forTimeInterval: 1)
            snap("16b-dropdown-\(tab.replacingOccurrences(of: " ", with: ""))")
        }
        strip.tap(); Thread.sleep(forTimeInterval: 1)
        // Goal 6 again: everything open, then the thumb slips flat to the left.
        tapButton("Open all cards"); Thread.sleep(forTimeInterval: 1.2)
        snap("16c-all-open"); headerState("16c")
        drag(from: CGVector(dx: 0.75, dy: 0.55), to: CGVector(dx: 0.25, dy: 0.50))
        snap("16d-slip-left"); headerState("16d")
        // And slips back the other way, a bit downward.
        drag(from: CGVector(dx: 0.30, dy: 0.40), to: CGVector(dx: 0.70, dy: 0.62))
        snap("16e-slip-right"); headerState("16e")
        if let back = hasButton(containing: "Back to This Week") { back.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("16f-back-this-week"); headerState("16f")
        // Deleting: I want the bought milk gone, but my finger takes bananas.
        if !app.buttons["Complete bananas"].exists { openCard("Groceries") }
        let bananas = app.staticTexts["bananas"].firstMatch
        if bananas.exists {
            if !bananas.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.8) }
            snap("16g-groceries-before-swipe")
            let h = app.windows.firstMatch.frame.height
            let y = bananas.frame.midY / h
            drag(from: CGVector(dx: 0.85, dy: y), to: CGVector(dx: 0.15, dy: y))
            snap("16h-swiped-bananas"); headerState("16h")
            if let del = hasButton(containing: "Delete") {
                print("REVIEW: delete button after swipe: \(del.label)")
                del.tap(); Thread.sleep(forTimeInterval: 0.8)
                snap("16i-deleted")
            } else {
                print("REVIEW: no Delete after swipe; trying a long press")
                bananas.press(forDuration: 1.2); Thread.sleep(forTimeInterval: 1)
                snap("16i-longpress-menu")
                if let del = hasButton(containing: "Delete") {
                    print("REVIEW: delete in menu: \(del.label)")
                    del.tap(); Thread.sleep(forTimeInterval: 0.8)
                    snap("16j-deleted")
                }
            }
            Thread.sleep(forTimeInterval: 1.5)   // a moment to realise it was the wrong one
            snap("16k-oh-no")
            if let undo = hasButton(containing: "Undo") {
                print("REVIEW: undo button: \(undo.label)")
                undo.tap(); Thread.sleep(forTimeInterval: 1)
            } else { print("REVIEW: no Undo visible") }
            snap("16l-after-undo")
        } else { print("REVIEW: bananas not found") }
    }

    /// Goal 6: delete the wrong grocery (bananas instead of milk) and get it back.
    func test17_deleteWrong() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        if !app.buttons["Complete bananas"].exists { openCard("Groceries") }
        // Scroll so the list sits in the middle of the screen.
        drag(from: CGVector(dx: 0.5, dy: 0.75), to: CGVector(dx: 0.5, dy: 0.40))
        snap("17a-groceries-mid")
        let bananas = app.staticTexts["bananas"].firstMatch
        guard bananas.exists else { print("REVIEW: no bananas"); return }
        let h = app.windows.firstMatch.frame.height
        let y = bananas.frame.midY / h
        print("REVIEW: bananas at y=\(y)")
        drag(from: CGVector(dx: 0.80, dy: y), to: CGVector(dx: 0.20, dy: y))
        snap("17b-swiped-bananas"); headerState("17b")
        var deleted = false
        if let del = hasButton(containing: "Delete") {
            print("REVIEW: delete button after swipe: \(del.label)")
            del.tap(); Thread.sleep(forTimeInterval: 0.8); deleted = true
            snap("17c-deleted")
        } else {
            if app.staticTexts["Week of Dec 7"].exists, let back = hasButton(containing: "Back to This Week") {
                print("REVIEW: the row swipe changed the week")
                back.tap(); Thread.sleep(forTimeInterval: 1.2)
                if !app.buttons["Complete bananas"].exists { openCard("Groceries") }
            }
            let b2 = app.staticTexts["bananas"].firstMatch
            if b2.exists {
                b2.press(forDuration: 1.2); Thread.sleep(forTimeInterval: 1)
                snap("17c-longpress-menu")
                if let del = hasButton(containing: "Delete") {
                    print("REVIEW: delete in menu: \(del.label)")
                    del.tap(); Thread.sleep(forTimeInterval: 0.8); deleted = true
                    snap("17d-deleted")
                } else { print("REVIEW: no Delete in long-press") }
            }
        }
        if deleted {
            Thread.sleep(forTimeInterval: 1.5)
            snap("17e-oh-no")
            if let undo = hasButton(containing: "Undo") {
                print("REVIEW: undo button: \(undo.label)")
                undo.tap(); Thread.sleep(forTimeInterval: 1)
            } else { print("REVIEW: no Undo visible") }
            snap("17f-after-undo")
        }
    }

    /// Goal 6, at Walt's pace: delete the wrong one, take 10 seconds to notice, then look for a way back.
    /// Then the right-hand slip again with every card open, on this week.
    func test18_slowUndo() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        if !app.buttons["Complete bananas"].exists { openCard("Groceries") }
        drag(from: CGVector(dx: 0.5, dy: 0.75), to: CGVector(dx: 0.5, dy: 0.40))
        let bananas = app.staticTexts["bananas"].firstMatch
        guard bananas.exists else { print("REVIEW: no bananas"); return }
        let y = bananas.frame.midY / app.windows.firstMatch.frame.height
        drag(from: CGVector(dx: 0.80, dy: y), to: CGVector(dx: 0.20, dy: y))
        if let del = hasButton(containing: "Delete") { del.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("18a-deleted")
        Thread.sleep(forTimeInterval: 9)   // Walt puts his glasses on and reads the list
        snap("18b-ten-seconds-later")
        if let undo = hasButton(containing: "Undo") { print("REVIEW: Undo still there after 10s: \(undo.label)") }
        else { print("REVIEW: Undo gone after 10s") }
        // Look for a way back: the card's pencil, then Settings.
        if let pencil = hasButton(containing: "Edit Groceries") { pencil.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("18c-edit-groceries")
        tapButton("Cancel", timeout: 1); tapButton("Done", timeout: 1)
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        snap("18d-settings")
        app.swipeUp(); Thread.sleep(forTimeInterval: 0.6)
        snap("18e-settings-2")
        app.swipeUp(); Thread.sleep(forTimeInterval: 0.6)
        snap("18f-settings-3")
    }

    /// Opens Settings ▸ How to Use Tasquel and snaps it page by page under `prefix`.
    func readHelp(prefix: String, pages: Int = 8) {
        tapButton("Settings"); Thread.sleep(forTimeInterval: 1.2)
        let how = app.buttons["How to Use Tasquel"].firstMatch
        var tries = 0
        while !(how.exists && how.isHittable) && tries < 4 { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5); tries += 1 }
        if how.exists && how.isHittable { how.tap() } else { print("REVIEW: no How to Use Tasquel"); return }
        Thread.sleep(forTimeInterval: 1.2)
        snap("\(prefix)-help-01")
        if pages >= 2 { for i in 2...pages {
            app.swipeUp(); Thread.sleep(forTimeInterval: 0.6)
            snap(String(format: "\(prefix)-help-%02d", i)) }
        }
    }

    /// Goal 6: Undo was gone. Help, then type bananas back in.
    func test19_helpDelete() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        readHelp(prefix: "19a", pages: 10)
    }

    /// Goal 6: Help's Tasks tab for getting a deleted task back; then retype bananas if that's the way.
    func test20_helpTasksTab() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        readHelp(prefix: "20a", pages: 1)
        for tab in ["Tasks", "Cards", "Weeks"] {
            tapButton(tab); Thread.sleep(forTimeInterval: 1)
            snap("20b-help-\(tab)-01")
            for i in 2...7 { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5); snap("20b-help-\(tab)-0\(i)") }
            for _ in 0..<7 { app.swipeDown() }
        }
        tapButton("Done"); Thread.sleep(forTimeInterval: 1)
        tapButton("Done", timeout: 1); Thread.sleep(forTimeInterval: 1)
        snap("20c-back-to-board")
    }

    /// Goal 6 end: Help said only "tap Undo in the message", which had gone. Type bananas back in.
    /// Also: tap a grocery's name the way I'd tick beside it on paper.
    func test21_retypeBananas() {
        app.launch()
        Thread.sleep(forTimeInterval: 1)
        if !app.buttons["Complete oatmeal"].exists { openCard("Groceries") }
        drag(from: CGVector(dx: 0.5, dy: 0.75), to: CGVector(dx: 0.5, dy: 0.40))
        snap("21a-groceries")
        let addTask = app.buttons["Add task"].firstMatch
        let field = app.textFields["Add task"].firstMatch
        if !field.exists && addTask.exists && addTask.isHittable { addTask.tap(); Thread.sleep(forTimeInterval: 1) }
        if field.waitForExistence(timeout: 2) {
            if !field.hasFocus { field.tap() }
            field.typeText("bananas\n")
            Thread.sleep(forTimeInterval: 0.8)
            snap("21b-bananas-typed")
            field.typeText("\n")   // Help: Return on an empty line finishes
            Thread.sleep(forTimeInterval: 1)
            snap("21c-finished")
        }
        // Paper habit: tick beside the name. Tap the name "low-salt soup".
        let soup = app.staticTexts["low-salt soup"].firstMatch
        if soup.exists && soup.isHittable {
            soup.tap(); Thread.sleep(forTimeInterval: 1)
            snap("21d-tapped-soup-name")
            // Then tap an empty spot to get out of it.
            app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.14)).tap()
            Thread.sleep(forTimeInterval: 1)
            snap("21e-tapped-away")
        }
    }

    /// Goal 7, Thursday: yesterday's evening pills, then how many days I walked 30 minutes.
    func test22_thursday() {
        launch(on: "2026-12-03")
        Thread.sleep(forTimeInterval: 1.2)
        snap("22a-thursday-board")
        let closeG = app.buttons["Close Groceries"].firstMatch
        if closeG.exists && closeG.isHittable { closeG.tap(); Thread.sleep(forTimeInterval: 1) }
        openCard("Health Chart")
        snap("22b-health-thursday")
        // The Pills row's W box: yesterday.
        let wed = app.buttons.matching(NSPredicate(format: "label == 'Wednesday'")).firstMatch
        if wed.exists && wed.isHittable { wed.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: no Wednesday button") }
        snap("22c-pills-wednesday-picked")
        typeAmount("1", index: 0, tag: "22d-pills-wed")
        let kb = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'keyboard'")).firstMatch
        if kb.exists && kb.isHittable { kb.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("22e-after-wed-pills")
        // How many days did I walk 30 minutes? Look at the Walk row and the board.
        drag(from: CGVector(dx: 0.5, dy: 0.70), to: CGVector(dx: 0.5, dy: 0.50))
        snap("22f-walk-row")
        let close = app.buttons["Close Health Chart"].firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("22g-board-after")
        app.buttons["Week days"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1)
        tapButton("Goals"); Thread.sleep(forTimeInterval: 1)
        snap("22h-dropdown-goals")
        app.buttons["Week days"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1)
    }

    /// Goal 8, Friday: make sure the potluck won't come back next week; find the cardiologist fast.
    func test23_friday() {
        launch(on: "2026-12-04")
        Thread.sleep(forTimeInterval: 1.2)
        snap("23a-friday-board")
        let closeH = app.buttons["Close Health Chart"].firstMatch
        if closeH.exists && closeH.isHittable { closeH.tap(); Thread.sleep(forTimeInterval: 1) }
        openCard("Appointments")
        snap("23b-appts-open")
        // The potluck's round button at the end of its row.
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        print("REVIEW: task option buttons: \(opts.map { $0.label })")
        let potluckOpts = app.buttons.matching(NSPredicate(format: "label CONTAINS 'One-Time'")).firstMatch
        if potluckOpts.exists && potluckOpts.isHittable {
            potluckOpts.tap(); Thread.sleep(forTimeInterval: 1.2)
            snap("23c-potluck-options")
            let keep = app.buttons["One-Time"].firstMatch
            if keep.exists && keep.isHittable { keep.tap(); Thread.sleep(forTimeInterval: 1) }
            else { app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.05)).tap(); Thread.sleep(forTimeInterval: 1) }
            snap("23d-potluck-after-options")
        } else { print("REVIEW: no One-Time options button") }
        // Check next week with the › arrow.
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.5)
        snap("23e-next-week")
        headerState("23e")
        if let back = hasButton(containing: "Back to This Week") { back.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("23f-back")
        // Find the cardiologist fast: the days drop-down's Dates, then the calendar button.
        app.buttons["Week days"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1.2)
        tapButton("Dates"); Thread.sleep(forTimeInterval: 0.8)
        snap("23g-dropdown-dates")
        tapButton("Carry Over"); Thread.sleep(forTimeInterval: 0.8)
        snap("23h-dropdown-carryover")
        app.buttons["Week days"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1)
        tapButton("Go to week"); Thread.sleep(forTimeInterval: 1.5)
        snap("23i-calendar-button")
    }

    /// Goal 8 again: close the potluck's options with Done, check next week, then find the cardiologist.
    func test24_friday2() {
        launch(on: "2026-12-04")
        Thread.sleep(forTimeInterval: 1.2)
        if !app.buttons["Complete Cardiologist Dec 10"].exists { openCard("Appointments") }
        let potluckOpts = app.buttons.matching(NSPredicate(format: "label CONTAINS 'One-Time'")).firstMatch
        if potluckOpts.exists && potluckOpts.isHittable {
            potluckOpts.tap(); Thread.sleep(forTimeInterval: 1.2)
            let done = app.buttons["Done"].firstMatch
            print("REVIEW: options Done exists=\(done.exists) hittable=\(done.isHittable) frame=\(done.frame)")
            if done.exists && done.isHittable { done.tap() } else if done.exists {
                done.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap()
            }
            Thread.sleep(forTimeInterval: 1)
            snap("24a-options-closed")
        }
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.5)
        headerState("24b")
        snap("24b-next-week")
        if !app.buttons["Complete Cardiologist Dec 10"].exists { openCard("Appointments") }
        snap("24c-next-week-appts")
        if let back = hasButton(containing: "Back to This Week") { back.tap(); Thread.sleep(forTimeInterval: 1.2) }
        headerState("24d")
        app.buttons["Week days"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1.2)
        tapButton("Dates"); Thread.sleep(forTimeInterval: 0.8)
        snap("24e-dropdown-dates")
        tapButton("Carry Over"); Thread.sleep(forTimeInterval: 0.8)
        snap("24f-dropdown-carryover")
        app.buttons["Week days"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1)
        tapButton("Go to week"); Thread.sleep(forTimeInterval: 1.5)
        snap("24g-calendar-button")
    }

    /// Goal 9, Monday: a new week. Where did last week go? Look at it, and tick Thursday's blood pressure I forgot.
    func test25_monday() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        snap("25a-monday-board")
        headerState("25a")
        app.swipeUp(); Thread.sleep(forTimeInterval: 0.6)
        snap("25b-monday-board-scrolled")
        app.swipeDown(); Thread.sleep(forTimeInterval: 0.6)
        // Last week: the ‹ arrow.
        tapButton("Previous week"); Thread.sleep(forTimeInterval: 1.5)
        headerState("25c")
        snap("25c-last-week")
        openCard("Health Chart")
        snap("25d-last-week-health")
        drag(from: CGVector(dx: 0.5, dy: 0.75), to: CGVector(dx: 0.5, dy: 0.45))
        snap("25e-last-week-health-2")
        drag(from: CGVector(dx: 0.5, dy: 0.75), to: CGVector(dx: 0.5, dy: 0.45))
        snap("25f-last-week-health-3")
    }

    /// Goal 9 again: the Last Week sheet's tabs, then last week's chart itself, and the late tick.
    func test26_lastWeek() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        let grab = app.buttons["Sheet Grabber"].firstMatch
        if grab.exists {
            grab.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.2, thenDragTo: app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)))
            Thread.sleep(forTimeInterval: 0.8)
        }
        for tab in ["Goals", "Done", "Carried Over"] {
            tapButton(tab); Thread.sleep(forTimeInterval: 1)
            snap("26a-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))")
            app.swipeUp(); Thread.sleep(forTimeInterval: 0.5)
            snap("26a-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))-2")
            app.swipeDown(); Thread.sleep(forTimeInterval: 0.5)
        }
        // Close it with the check mark, then go to last week with the ‹ arrow.
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1.2)
        snap("26b-board-after-sheet")
        tapButton("Previous week"); Thread.sleep(forTimeInterval: 1.5)
        headerState("26c")
        snap("26c-last-week")
        openCard("Health Chart")
        snap("26d-last-week-health")
        drag(from: CGVector(dx: 0.5, dy: 0.75), to: CGVector(dx: 0.5, dy: 0.45))
        snap("26e-last-week-health-2")
        drag(from: CGVector(dx: 0.5, dy: 0.75), to: CGVector(dx: 0.5, dy: 0.45))
        snap("26f-last-week-health-3")
    }

    /// Goal 9: three tries to tick last Thursday's blood pressure, then get the Last Week review back;
    /// goal 10: what I'd show the doctor.
    func test27_lateTick() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        tapButton("Previous week"); Thread.sleep(forTimeInterval: 1.5)
        headerState("27a")
        openCard("Health Chart")
        drag(from: CGVector(dx: 0.5, dy: 0.75), to: CGVector(dx: 0.5, dy: 0.45))
        snap("27a-last-week-bp")
        // Try 1: Thursday's circle on the Blood pressure row (the last Thursday on screen).
        let thursdays = app.otherElements.matching(NSPredicate(format: "label == 'Thursday'")).allElementsBoundByIndex
        if let t = thursdays.last { t.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("27b-try1-thursday-circle")
        // Try 2: the round check at the start of the row.
        let bp = app.otherElements["Blood pressure progress"].firstMatch
        if bp.exists { bp.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("27c-try2-row-circle")
        // Try 3: hold on the name.
        let name = app.staticTexts["Blood pressure"].firstMatch
        if name.exists { name.press(forDuration: 1.2); Thread.sleep(forTimeInterval: 1) }
        snap("27d-try3-hold")
        // Its icons at the end (type and mode).
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        print("REVIEW: last-week option buttons: \(opts.map { $0.label })")
        snap("27e-after-tries")
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.02)).tap()
        Thread.sleep(forTimeInterval: 0.8)
        // Back to this week: the green house.
        if let back = hasButton(containing: "Back to This Week") { back.tap(); Thread.sleep(forTimeInterval: 1.2) }
        else { tapButton("This Week"); Thread.sleep(forTimeInterval: 1.2) }
        headerState("27f")
        // Goal 10: the review for the doctor. Days drop-down, its bottom.
        app.buttons["Week days"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1.2)
        snap("27g-dropdown")
        let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Last Week'")).firstMatch
        if lw.exists {
            if !lw.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.6) }
            if lw.isHittable { lw.tap(); Thread.sleep(forTimeInterval: 1.5) }
        } else { print("REVIEW: no Last Week in the drop-down") }
        snap("27h-lastweek-review")
        for tab in ["Goals", "Done", "Carried Over"] {
            tapButton(tab); Thread.sleep(forTimeInterval: 1)
            snap("27i-review-\(tab.replacingOccurrences(of: " ", with: ""))")
        }
    }

    /// Tuesday: does a day I picked yesterday-style stay picked, and where does the big +2 go then?
    /// And the blood pressure +1 on a day that isn't a BP day.
    func test28_pickedDaySticks() {
        launch(on: "2026-12-08")
        Thread.sleep(forTimeInterval: 1.5)
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap(); Thread.sleep(forTimeInterval: 1) }   // Last Week sheet, if it shows
        if !app.buttons["Add 2"].exists { openCard("Health Chart") }
        snap("28a-tuesday-health")
        // Last night's pills: pick Monday on the Pills row.
        let mon = app.buttons.matching(NSPredicate(format: "label == 'Monday'")).firstMatch
        if mon.exists && mon.isHittable { mon.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("28b-monday-picked")
        // Put the card away and come back to it, like after a phone call.
        let close = app.buttons["Close Health Chart"].firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1) }
        openCard("Health Chart")
        snap("28c-reopened")
        // Now this morning's pills: the big blue +2 button.
        let plus2 = app.buttons["Add 2"].firstMatch
        if plus2.exists && plus2.isHittable { plus2.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("28d-after-plus2")
        // Blood pressure isn't today (Tuesday). Its +1 is still blue: tap it.
        drag(from: CGVector(dx: 0.5, dy: 0.75), to: CGVector(dx: 0.5, dy: 0.45))
        let plus1 = app.buttons["Add 1"].firstMatch
        snap("28e-bp-before")
        if plus1.exists && plus1.isHittable { plus1.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: no Add 1") }
        snap("28f-bp-after-plus1")
    }
}
