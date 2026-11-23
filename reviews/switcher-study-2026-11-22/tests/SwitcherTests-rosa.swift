import XCTest

/// Your first days in Tasquel. Every test launches with the same saved data, so each run
/// continues where the last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-rosa"
    /// The app's "today" on day one (Wednesday). See `launch(on:)` to come back later.
    static let dayOne = "2026-12-02"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = ["-isolatedDataID", Self.dataID, "-smartAddRules", "-demoToday", Self.dayOne]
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

    /// Launches the app as if today were `day` ("2026-12-03" is Thursday), with the same
    /// saved data, to come back on a later day.
    func launch(on day: String) {
        app.launchArguments = ["-isolatedDataID", Self.dataID, "-smartAddRules", "-demoToday", day]
        app.launch()
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
    }
    /// Skim the tour page by page, then look at the main screen.
    func test01_tour() {
        app.launch()
        snap("01a-tour-p1")
        for i in 2...6 {
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 3) && next.isHittable {
                next.tap()
                snap("01a-tour-p\(i)")
            } else {
                print("REVIEW: no Next on page \(i); buttons: \(app.buttons.allElementsBoundByIndex.map { $0.label })")
                break
            }
        }
        snap("01b-tour-last")
    }
    /// Gets past the tour if it shows.
    func passTour() {
        let go = app.buttons["Let's Go!"]
        let skip = app.buttons["Skip"]
        if go.waitForExistence(timeout: 3), go.isHittable { go.tap() }
        else if skip.exists, skip.isHittable { skip.tap() }
        Thread.sleep(forTimeInterval: 0.8)
    }

    /// First minute: just looking at the main screen and inside one card.
    func test02_firstLook() {
        app.launch()
        snap("02a-before-tour-done")
        passTour()
        snap("02b-main-screen")
        let card = app.buttons["Open Errands, no tasks yet"]
        if card.waitForExistence(timeout: 3) { card.tap() }
        snap("02c-errands-open")
    }

    /// Goal 1, try 1: the tour said "Tap Edit at the bottom to add or delete categories."
    func test03_editMode() {
        app.launch()
        passTour()
        app.buttons["Edit"].tap()
        snap("03a-edit-mode")
    }

    /// Goal 1, try 2: the "+" in edit mode (Add Category).
    func test04_addCategorySheet() {
        app.launch()
        passTour()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        snap("04a-add-category-sheet")
    }

    /// Goal 1, try 2 continued: Create New Category form.
    func test05_createNewForm() {
        app.launch()
        passTour()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        app.buttons["Create New Category"].tap()
        snap("05a-create-new-form")
    }

    func dismissKeyboardIntro() {
        let c = app.buttons["Continue"]
        if c.exists, c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    /// Picks the first icon whose label contains one of the words, if the picker shows it.
    @discardableResult
    func pickIcon(_ words: [String]) -> String? {
        for b in app.buttons.allElementsBoundByIndex {
            let l = b.label.lowercased()
            if words.contains(where: { l.contains($0) }), b.isHittable {
                let name = b.label
                b.tap()
                return name
            }
        }
        return nil
    }

    /// Goal 1: make a "Savings" category and a "Book Club" category.
    func test06_makeCategories() {
        app.launch()
        passTour()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        app.buttons["Create New Category"].tap()
        dismissKeyboardIntro()
        let name = app.textFields["Category name"]
        name.tap()
        name.typeText("Savings")
        snap("06a-savings-typed")
        app.buttons["Icon: Folder"].tap()
        snap("06b-icon-picker")
        print("REVIEW: icon picker buttons: \(app.buttons.allElementsBoundByIndex.prefix(80).map { $0.label })")
        let picked = pickIcon(["dollar", "money", "bank", "piggy", "banknote", "wallet"])
        print("REVIEW: picked icon \(picked ?? "none")")
        snap("06c-after-icon")
    }

    /// Goal 1 for real: Savings (money emoji) and Book Club (Reading icon).
    func test07_makeCategoriesForReal() {
        app.launch()
        passTour()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        app.buttons["Create New Category"].tap()
        dismissKeyboardIntro()
        let name = app.textFields["Category name"]
        name.tap()
        name.typeText("Savings")
        app.buttons["Icon: Folder"].tap()
        app.buttons["Choose Emoji…"].tap()
        snap("07a-choose-emoji")
        // A person would tap the emoji key and pick the money bag; typing it is the stand-in.
        app.typeText("💰")
        snap("07b-emoji-typed")
        print("REVIEW: after emoji buttons: \(app.buttons.allElementsBoundByIndex.prefix(40).map { $0.label })")
        let add = app.buttons.matching(NSPredicate(format: "label == 'Add Category' AND enabled == true")).allElementsBoundByIndex.last
        snap("07c-before-add")
        if let add, add.isHittable { add.tap() } else { print("REVIEW: Add Category not hittable after emoji") }
        snap("07d-after-add-savings")
    }

    /// Goal 1: Book Club with the Reading icon, then finish editing.
    func test08_bookClub() {
        app.launch()
        passTour()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        app.buttons["Create New Category"].tap()
        dismissKeyboardIntro()
        let name = app.textFields["Category name"]
        name.tap()
        name.typeText("Book Club")
        app.buttons["Icon: Folder"].tap()
        app.buttons["Reading"].tap()
        let add = app.buttons.matching(NSPredicate(format: "label == 'Add Category' AND enabled == true")).allElementsBoundByIndex.last
        if let add, add.isHittable { add.tap() }
        snap("08a-added-bookclub")
        app.buttons["Done"].firstMatch.tap()
        snap("08b-after-sheet-done")
        let doneEditing = app.buttons["Done Editing"]
        if doneEditing.exists, doneEditing.isHittable { doneEditing.tap() }
        snap("08c-main-with-new-cards")
    }

    /// Launch, get past the tour, leave edit mode if it stuck.
    func start(_ day: String? = nil) {
        if let day { launch(on: day) } else { app.launch() }
        passTour()
        let doneEditing = app.buttons["Done Editing"]
        if doneEditing.exists, doneEditing.isHittable { doneEditing.tap() }
    }

    /// Finds a card button by its category name ("Open Savings, …").
    func card(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
    }

    func dumpButtons(_ tag: String) {
        print("REVIEW: \(tag) buttons: \(app.buttons.allElementsBoundByIndex.prefix(60).map { $0.label })")
        print("REVIEW: \(tag) fields: \(app.textFields.allElementsBoundByIndex.map { $0.placeholderValue ?? $0.label }) views: \(app.textViews.count)")
    }

    /// Goal 2, first task: open Savings, tap Add Task, type in my own words.
    func test09_firstTask() {
        start()
        snap("09a-main")
        let savings = card("Savings")
        if !savings.isHittable { app.swipeUp() }
        savings.tap()
        snap("09b-savings-open")
        app.buttons["Add task"].firstMatch.tap()
        dismissKeyboardIntro()
        snap("09c-add-task-empty")
        dumpButtons("add task")
    }

    /// Opens a card and starts a new task, returning the Add Task field.
    func openAddTask(in name: String) -> XCUIElement {
        let c = card(name)
        if c.waitForExistence(timeout: 3) {
            var tries = 0
            while !c.isHittable && tries < 3 { app.swipeUp(velocity: .slow); tries += 1 }
            c.tap()
        } else {
            print("REVIEW: card \(name) not found; buttons: \(app.buttons.allElementsBoundByIndex.map { $0.label })")
        }
        let field = app.textFields["Add Task"]
        if !field.waitForExistence(timeout: 2) || !field.isHittable {
            app.buttons["Add task"].firstMatch.tap()
        }
        dismissKeyboardIntro()
        return app.textFields["Add Task"]
    }

    /// Goal 2: type the first one in my own words and look before pressing anything.
    func test10_typeSaveTask() {
        start()
        let field = openAddTask(in: "Savings")
        field.typeText("Save $150 a week for the trip")
        snap("10a-typed-save150")
        dumpButtons("typed")
    }

    /// Goal 2: first task through the sparkles (Smart Add).
    func test11_smartAddSave() {
        start()
        let field = openAddTask(in: "Savings")
        field.typeText("Save $150 a week for the trip")
        app.buttons["Smart Add"].tap()
        Thread.sleep(forTimeInterval: 3)
        snap("11a-smart-add-result")
        dumpButtons("after smart add")
        let texts = app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty }
        print("REVIEW: texts: \(texts)")
    }

    func printTexts(_ tag: String) {
        let texts = app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty && $0.count > 2 }
        print("REVIEW: \(tag) texts: \(texts)")
    }

    /// Smart-adds one line in the open card's Add Task field.
    func smartAdd(_ text: String, shot: String) {
        let field = app.textFields["Add Task"]
        if !field.exists || !field.isHittable { app.buttons["Add task"].firstMatch.tap() }
        field.tap()
        field.typeText(text)
        let sparkle = app.buttons["Smart Add"]
        if sparkle.waitForExistence(timeout: 2) { sparkle.tap() } else { print("REVIEW: no Smart Add for \(text)") }
        Thread.sleep(forTimeInterval: 3)
        snap(shot)
        printTexts(shot)
        print("REVIEW: \(shot) task buttons: \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.hasPrefix("Task options") || $0.hasPrefix("Complete") || $0.contains("progress") })")
    }

    /// Goal 2: the other four, in my own words, through the sparkles.
    func test12_smartAddRest() {
        start()
        _ = openAddTask(in: "Savings")
        smartAdd("Trip fund $3,000 by June", shot: "12a-trip-fund")
        smartAdd("No-spend days: 3 this week", shot: "12b-no-spend")
        smartAdd("Pay the electric bill Friday", shot: "12c-electric-bill")
        app.buttons["Close Savings"].tap()
        _ = openAddTask(in: "Book Club")
        smartAdd("Read 50 pages a week for book club", shot: "12d-read-50")
        app.buttons["Close all cards"].firstMatch.tap()
        snap("12e-main-after-adding")
    }

    /// Goal 2: the reading task in Book Club.
    func test13_smartAddReading() {
        start()
        snap("13a-main")
        _ = openAddTask(in: "Book Club")
        smartAdd("Read 50 pages a week for book club", shot: "13b-read-50")
        let closeAll = app.buttons["Close all cards"]
        if closeAll.exists { closeAll.tap() }
        snap("13c-main-after-adding")
    }

    /// Goal 2: the reading task in Book Club, step by step.
    func test14_bookClubStepwise() {
        start()
        card("Book Club").tap()
        snap("14a-bookclub-open")
        dumpButtons("bookclub open")
        let addBtn = app.buttons["Add task"].firstMatch
        if addBtn.exists { addBtn.tap() }
        dismissKeyboardIntro()
        snap("14b-bookclub-addtask")
        dumpButtons("bookclub add")
        let field = app.textFields.firstMatch
        if field.exists {
            field.typeText("Read 50 pages a week for book club")
            let sparkle = app.buttons["Smart Add"]
            if sparkle.waitForExistence(timeout: 2) { sparkle.tap() }
            Thread.sleep(forTimeInterval: 3)
            snap("14c-read-50")
            printTexts("14c")
            dumpButtons("14c")
        }
    }

    /// Opens a card without starting a new task.
    func openCard(_ name: String) {
        let c = card(name)
        if c.waitForExistence(timeout: 3) {
            var tries = 0
            while !c.isHittable && tries < 3 { app.swipeUp(velocity: .slow); tries += 1 }
            c.tap()
            Thread.sleep(forTimeInterval: 0.6)
        } else {
            print("REVIEW: card \(name) not found")
        }
    }

    /// Goal 2 fix-up: the icons at the end of "Save $150 a week for the trip".
    func test15_taskOptions() {
        start()
        openCard("Savings")
        snap("15a-savings-open")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        opts.tap()
        snap("15b-task-options")
        dumpButtons("task options")
        printTexts("task options")
    }

    /// The first button with this label prefix that comes after the task's own "Complete …"
    /// (or goal) element in screen order.
    func buttonAfter(task title: String, prefix: String) -> XCUIElement? {
        let all = app.buttons.allElementsBoundByIndex
        guard let start = all.firstIndex(where: { $0.label.contains(title) }) else {
            print("REVIEW: no element for task \(title)")
            return nil
        }
        return all[start...].first(where: { $0.label.hasPrefix(prefix) })
    }

    /// Goal 2 fix-up: make "Save $150 a week" a repeating goal, then look at its goal editor.
    func test16_makeSaveAGoal() {
        start()
        openCard("Savings")
        guard let opts = buttonAfter(task: "Save $150", prefix: "Task options") else { return }
        opts.tap()
        snap("16a-options-save150")
        app.buttons["Goal"].tap()
        snap("16b-picked-goal")
        app.buttons["Repeating"].tap()
        snap("16c-picked-repeating")
        printTexts("16c")
        app.buttons["Done"].firstMatch.tap()
        snap("16d-after-done")
        printTexts("16d")
        if let edit = buttonAfter(task: "Save $150", prefix: "Edit goal") {
            edit.tap()
            dismissKeyboardIntro()
            snap("16e-goal-editor")
            dumpButtons("goal editor")
            printTexts("goal editor")
        }
    }

    /// Goal 2 fix-up: units and target for the $150 savings goal.
    func test17_setSaveTarget() {
        start()
        openCard("Savings")
        let unit = app.buttons["Goal unit: Quantity"].firstMatch
        if unit.waitForExistence(timeout: 2) {
            unit.tap()
            snap("17a-unit-menu")
            dumpButtons("unit menu")
            printTexts("unit menu")
        } else {
            snap("17a-no-unit")
            return
        }
        // Look for money in the list.
        let money = app.buttons.allElementsBoundByIndex.first { b in
            let l = b.label.lowercased()
            return (l.contains("dollar") || l.contains("$") || l.contains("money") || l.contains("currency")) && b.isHittable
        }
        if let money { print("REVIEW: picking unit \(money.label)"); money.tap() } else { print("REVIEW: no money unit") }
        snap("17b-after-unit")
        dumpButtons("after unit")
        printTexts("after unit")
    }

    /// Goal 2 fix-up: Custom unit "dollars", target 150.
    func test18_customDollars() {
        start()
        openCard("Savings")
        app.buttons["Goal unit: Quantity"].firstMatch.tap()
        app.buttons["Custom"].tap()
        dismissKeyboardIntro()
        snap("18a-custom-unit")
        dumpButtons("custom")
        printTexts("custom")
    }

    /// Goal 2 fix-up: dollars/150 for the weekly savings, then the trip fund as a carry-over goal.
    func test19_dollarsAndTripFund() {
        start()
        openCard("Savings")
        let unitBtn = app.buttons["Goal unit: Quantity"].firstMatch
        if unitBtn.exists { unitBtn.tap(); app.buttons["Custom"].tap() }
        dismissKeyboardIntro()
        let unit = app.textFields["Unit"].firstMatch
        unit.tap()
        unit.typeText("dollars")
        let target = app.textFields["Target"].firstMatch
        target.tap()
        target.typeText("150")
        snap("19a-dollars-150-typed")
        app.buttons["Set"].firstMatch.tap()
        snap("19b-save150-set")
        printTexts("19b")
        dumpButtons("19b")
        // Trip fund: a goal that carries over until it's done.
        guard let opts = buttonAfter(task: "Trip fund", prefix: "Task options") else { return }
        opts.tap()
        app.buttons["Goal"].tap()
        app.buttons["Carry Over"].tap()
        snap("19c-trip-options")
        printTexts("19c")
        app.buttons["Done"].firstMatch.tap()
        snap("19d-trip-goal-editor")
        dumpButtons("19d")
    }

    /// Goal 2 fix-up: trip fund 3000 dollars; then look at the no-spend goal's editor.
    func test20_tripTargetAndNoSpend() {
        start()
        openCard("Savings")
        let unitBtn = app.buttons["Goal unit: Quantity"].firstMatch
        if unitBtn.exists { unitBtn.tap(); app.buttons["Custom"].tap() }
        dismissKeyboardIntro()
        let unit = app.textFields["Unit"].firstMatch
        if unit.exists {
            unit.tap(); unit.typeText("dollars")
            let target = app.textFields["Target"].firstMatch
            target.tap(); target.typeText("3000")
            snap("20a-trip-typed")
            app.buttons["Set"].firstMatch.tap()
        }
        snap("20b-trip-set")
        printTexts("20b")
        // No-spend: its sliders button.
        guard let edit = buttonAfter(task: "No-spend", prefix: "Edit goal") else { return }
        edit.tap()
        dismissKeyboardIntro()
        snap("20c-nospend-editor")
        dumpButtons("20c")
        printTexts("20c")
    }

    /// The first button with this label prefix below the task's title on screen.
    func buttonBelow(task title: String, prefix: String) -> XCUIElement? {
        let titleEl = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        guard titleEl.exists else { print("REVIEW: no title \(title)"); return nil }
        let y = titleEl.frame.minY - 20
        let candidates = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).allElementsBoundByIndex
            .filter { $0.frame.minY >= y }
            .sorted { $0.frame.minY < $1.frame.minY }
        return candidates.first
    }

    /// Goal 2 fix-up: the no-spend goal's editor.
    func test21_noSpendEditor() {
        start()
        openCard("Savings")
        app.swipeUp(velocity: .slow)
        guard let edit = buttonBelow(task: "No-spend", prefix: "Edit goal") else { return }
        edit.tap()
        dismissKeyboardIntro()
        snap("21a-nospend-editor")
        dumpButtons("21a")
        printTexts("21a")
    }

    func clearAndType(_ field: XCUIElement, _ text: String) {
        field.tap()
        let current = (field.value as? String) ?? ""
        let n = max(current.count, 12)
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: n))
        field.typeText(text)
    }

    /// Goal 2 fix-up: no-spend unit "days"; then try to rename the garbled title by tapping it.
    func test22_fixNoSpend() {
        start()
        openCard("Savings")
        app.swipeUp(velocity: .slow)
        guard let edit = buttonBelow(task: "No-spend", prefix: "Edit goal") else { return }
        edit.tap()
        dismissKeyboardIntro()
        let unit = app.textFields["Unit"].firstMatch
        clearAndType(unit, "days")
        snap("22a-unit-days")
        app.buttons["Save Goal"].tap()
        snap("22b-saved")
        printTexts("22b")
        // Rename: tap the title.
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'No-spend'")).firstMatch
        title.tap()
        dismissKeyboardIntro()
        snap("22c-tap-title")
        dumpButtons("22c")
    }

    /// Renames a task by tapping its title.
    func rename(task prefix: String, to newName: String) {
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
        guard title.exists else { print("REVIEW: no title \(prefix) to rename"); return }
        let current = title.label
        title.tap()
        dismissKeyboardIntro()
        Thread.sleep(forTimeInterval: 0.5)
        // Type into whatever has focus, as a person's keyboard does.
        app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count + 2))
        app.typeText(newName)
        Thread.sleep(forTimeInterval: 0.3)
        app.typeText("\n")
        Thread.sleep(forTimeInterval: 0.5)
    }

    /// Sets a task's "after this week" choice through its options popover.
    func setOptions(task prefix: String, type: String?, after: String?) {
        guard let opts = buttonBelow(task: prefix, prefix: "Task options") else { return }
        opts.tap()
        if let type { app.buttons[type].tap() }
        if let after { app.buttons[after].tap() }
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.5)
    }

    /// Goal 2 fix-up: tidy the no-spend and reading tasks, both coming back every week.
    func test23_tidyUp() {
        start()
        openCard("Savings")
        app.swipeUp(velocity: .slow)
        rename(task: "No-spend", to: "No-spend days")
        setOptions(task: "No-spend", type: nil, after: "Repeating")
        snap("23a-savings-tidied")
        printTexts("23a")
        app.buttons["Close Savings"].tap()
        openCard("Book Club")
        rename(task: "Read a week", to: "Read for book club")
        setOptions(task: "Read for book club", type: nil, after: "Repeating")
        snap("23b-bookclub-tidied")
        printTexts("23b")
        dumpButtons("23b")
        app.buttons["Close all cards"].tap()
        snap("23c-main-end-goal2")
    }

    /// Goal 3: I put $40 aside. The button says +22; how do I enter 40?
    func test24_enter40() {
        start()
        openCard("Savings")
        snap("24a-savings-before")
        let fieldsBefore = app.textFields.count
        // Try 1: tap the "0/150" number.
        let number = app.staticTexts["0/150"].firstMatch
        if number.exists { number.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        dismissKeyboardIntro()
        snap("24b-tap-number")
        print("REVIEW: fields before \(fieldsBefore) after tap number \(app.textFields.count) kb \(app.keyboards.count)")
        dumpButtons("24b")
        printTexts("24b")
        if app.keyboards.count == 0 {
            // Try 2: hold the +22 button.
            if let plus = buttonBelow(task: "Save $150", prefix: "Add 22") {
                plus.press(forDuration: 1.2)
                Thread.sleep(forTimeInterval: 0.6)
                snap("24c-hold-plus")
                dumpButtons("24c")
                printTexts("24c")
            }
        }
    }

    /// Goal 3: undo the accidental +22, then open Help (stuck on entering 40).
    func test25_helpForAmounts() {
        start()
        openCard("Savings")
        if let minus = buttonBelow(task: "Save $150", prefix: "Remove 22") { minus.tap() }
        printTexts("25a")
        app.buttons["Close Savings"].tap()
        app.buttons["Settings"].tap()
        snap("25b-settings")
        dumpButtons("25b")
        printTexts("25b")
        let help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'help'")).firstMatch
        if !help.exists { app.swipeUp(velocity: .slow) }
        if help.exists {
            help.tap()
            snap("25c-help")
            dumpButtons("25c")
            printTexts("25c")
        } else {
            snap("25c-no-help")
            printTexts("25c-nohelp")
        }
    }

    /// Goal 3: Settings > Help > How to Use Tasquel, scrolled through looking for amounts.
    func test26_readHelp() {
        start()
        app.buttons["Settings"].tap()
        let how = app.buttons["How to Use Tasquel"]
        var n = 0
        while !how.isHittable && n < 5 { app.swipeUp(velocity: .slow); n += 1 }
        how.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("26a-help-top")
        dumpButtons("26a")
        var seen = Set<String>()
        for i in 0..<14 {
            for t in app.staticTexts.allElementsBoundByIndex {
                let l = t.label
                if l.count > 2 && !seen.contains(l) { seen.insert(l); print("HELP[\(i)]: \(l)") }
            }
            for b in app.buttons.allElementsBoundByIndex {
                let l = b.label
                if l.count > 2 && !seen.contains("B:" + l) { seen.insert("B:" + l); print("HELPBTN[\(i)]: \(l)") }
            }
            if i == 3 { snap("26b-help-scrolled") }
            app.swipeUp(velocity: .slow)
        }
        snap("26c-help-bottom")
    }

    /// Help tabs, read one by one (Types first: that's where goals should be).
    func test27_helpTabs() {
        start()
        app.buttons["Settings"].tap()
        let how = app.buttons["How to Use Tasquel"]
        var n = 0
        while !how.isHittable && n < 5 { app.swipeUp(velocity: .slow); n += 1 }
        how.tap()
        Thread.sleep(forTimeInterval: 1)
        var seen = Set<String>()
        for tab in ["Types", "Tasks", "Modes", "Dates", "Cards", "Weeks"] {
            let b = app.buttons[tab].firstMatch
            if !b.isHittable { app.swipeDown(velocity: .fast) }
            if b.exists { b.tap() } else { print("HELPTAB missing \(tab)"); continue }
            Thread.sleep(forTimeInterval: 0.8)
            snap("27-help-\(tab)")
            for i in 0..<4 {
                for t in app.staticTexts.allElementsBoundByIndex {
                    let l = t.label
                    if l.count > 2 && !seen.contains(l) { seen.insert(l); print("HELP<\(tab)>: \(l)") }
                }
                if i < 3 { app.swipeUp(velocity: .slow) }
            }
            app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast)
        }
    }

    /// Opens a goal's sliders editor, types the step (and target if given), saves.
    func editGoal(task prefix: String, step: String?, target: String?, shot: String) {
        guard let edit = buttonBelow(task: prefix, prefix: "Edit goal") else { return }
        edit.tap()
        dismissKeyboardIntro()
        Thread.sleep(forTimeInterval: 0.5)
        if let target {
            let t = app.textFields["Target"].firstMatch
            clearAndType(t, target)
        }
        if let step {
            // The step box shows "Auto" when empty, or the step once one is typed.
            let fields = app.textFields.allElementsBoundByIndex
            let stepField = fields.first { $0.placeholderValue == "Auto" } ?? fields.last!
            clearAndType(stepField, step)
        }
        snap(shot + "-editor")
        printTexts(shot + "-editor")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.5)
        snap(shot + "-saved")
        printTexts(shot + "-saved")
    }

    /// Goal 3: $40 and 18 pages, by making the step the amount (the only way Help offers).
    func test28_wednesdayNumbers() {
        start()
        openCard("Savings")
        editGoal(task: "Save $150", step: "40", target: nil, shot: "28a-save-step40")
        if let plus = buttonBelow(task: "Save $150", prefix: "Add ") { print("REVIEW: plus label \(plus.label)"); plus.tap() }
        snap("28b-save-40")
        printTexts("28b")
        app.buttons["Close Savings"].tap()
        openCard("Book Club")
        editGoal(task: "Read for book club", step: "18", target: nil, shot: "28c-read-step18")
        if let plus = buttonBelow(task: "Read for book club", prefix: "Add ") { print("REVIEW: plus label \(plus.label)"); plus.tap() }
        snap("28d-read-18")
        printTexts("28d")
    }

    /// Goal 3 (trip total too), goal 4 (70 pages, steps of 10), goal 5 (look for a Friday 9 AM alert).
    func test29_tripReadingAlert() {
        start()
        openCard("Savings")
        editGoal(task: "Trip fund", step: "40", target: nil, shot: "29a-trip-step40")
        if let plus = buttonBelow(task: "Trip fund", prefix: "Add ") { plus.tap() }
        snap("29b-trip-40")
        printTexts("29b")
        app.buttons["Close Savings"].tap()
        // Goal 4
        openCard("Book Club")
        snap("29c-bookclub-before")
        editGoal(task: "Read for book club", step: "10", target: "70", shot: "29d-read-70-by-10")
        dumpButtons("29d")
        app.buttons["Close Book Club"].tap()
        snap("29e-main-after-goal4")
        // Goal 5: the day row and its calendar in the task's options.
        openCard("Savings")
        if let opts = buttonBelow(task: "Save $150", prefix: "Task options") {
            opts.tap()
            snap("29f-options-day-row")
            let date = app.buttons["Add a date"]
            if date.exists {
                date.tap()
                Thread.sleep(forTimeInterval: 0.8)
                snap("29g-add-a-date")
                dumpButtons("29g")
                printTexts("29g")
            }
        }
    }

    /// Goal 5 (the Reminders switch in Settings), goal 6 (delete the trip fund by accident, get it back).
    func test30_reminderSwitchAndDelete() {
        start()
        app.buttons["Settings"].tap()
        let sw = app.switches.matching(NSPredicate(format: "label CONTAINS[c] 'Expiration'")).firstMatch
        if sw.exists {
            print("REVIEW: expiration switch value before \(String(describing: sw.value))")
            sw.tap()
            allowSystemAlert()
            Thread.sleep(forTimeInterval: 0.8)
            print("REVIEW: expiration switch value after \(String(describing: sw.value))")
        }
        snap("30a-settings-reminders")
        printTexts("30a")
        app.buttons["Done"].firstMatch.tap()
        // Goal 6
        openCard("Savings")
        let trip = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Trip fund'")).firstMatch
        trip.swipeLeft()
        Thread.sleep(forTimeInterval: 0.6)
        snap("30b-swipe-left-trip")
        dumpButtons("30b")
        let del = app.buttons.matching(NSPredicate(format: "label ==[c] 'Delete'")).firstMatch
        if del.exists && del.isHittable {
            del.tap()
        } else if let edit = buttonBelow(task: "Trip fund", prefix: "Edit goal") {
            print("REVIEW: no swipe delete; using Delete Task in the goal editor")
            edit.tap()
            app.buttons["Delete Task"].tap()
        }
        Thread.sleep(forTimeInterval: 0.5)
        snap("30c-after-delete")
        dumpButtons("30c")
        printTexts("30c")
        let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Undo'")).firstMatch
        if undo.exists && undo.isHittable {
            undo.tap()
            Thread.sleep(forTimeInterval: 0.6)
            snap("30d-after-undo")
            printTexts("30d")
            dumpButtons("30d")
        } else {
            print("REVIEW: no Undo on screen")
        }
    }

    /// Goal 6: delete the trip fund (hold it, else the goal editor's Delete Task), then get it back.
    func test31_deleteAndUndo() {
        start()
        let back = app.buttons["Back to This Week"]
        if back.exists && back.isHittable { back.tap() }
        openCard("Savings")
        let trip = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Trip fund'")).firstMatch
        trip.press(forDuration: 1.2)
        Thread.sleep(forTimeInterval: 0.6)
        snap("31a-hold-trip")
        dumpButtons("31a")
        let menuDelete = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete'")).allElementsBoundByIndex.filter { $0.isHittable }
        print("REVIEW: hittable delete-ish after hold: \(menuDelete.map { $0.label })")
        if app.textFields.count > 0 { app.typeText("\n") }  // the hold may have opened the name for editing
        if let edit = buttonBelow(task: "Trip fund", prefix: "Edit goal") {
            edit.tap()
            Thread.sleep(forTimeInterval: 0.5)
            snap("31b-editor-delete")
            let del = app.buttons["Delete task"].firstMatch
            if del.exists { del.tap() } else { app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] 'Delete task'")).firstMatch.tap() }
        }
        Thread.sleep(forTimeInterval: 0.4)
        snap("31c-after-delete")
        dumpButtons("31c")
        printTexts("31c")
        let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Undo'")).firstMatch
        if undo.exists && undo.isHittable {
            undo.tap()
            Thread.sleep(forTimeInterval: 0.6)
            snap("31d-after-undo")
            printTexts("31d")
            dumpButtons("31d")
        } else {
            print("REVIEW: no Undo on screen")
        }
    }

    /// Adds an amount to a goal by setting its step to the amount and tapping + once.
    func addAmount(_ amount: String, to task: String, shot: String) {
        editGoal(task: task, step: amount, target: nil, shot: shot)
        if let plus = buttonBelow(task: task, prefix: "Add ") {
            print("REVIEW: \(shot) tapping \(plus.label)")
            plus.tap()
        }
        Thread.sleep(forTimeInterval: 0.4)
    }

    /// Goal 7: Thursday ($25, 20 pages, a no-spend day) and Friday (bill, $85), in both savings goals.
    func test32_thursdayFriday() {
        start("2026-12-03")
        snap("32a-thursday-main")
        printTexts("32a")
        openCard("Savings")
        snap("32b-thursday-savings")
        addAmount("25", to: "Save $150", shot: "32c-save-25")
        addAmount("25", to: "Trip fund", shot: "32d-trip-25")
        if let plus = buttonBelow(task: "No-spend", prefix: "Add 1") { plus.tap() }
        snap("32e-thursday-savings-done")
        printTexts("32e")
        app.buttons["Close Savings"].tap()
        openCard("Book Club")
        for _ in 0..<2 { buttonBelow(task: "Read for book club", prefix: "Add 10")?.tap(); Thread.sleep(forTimeInterval: 0.4) }
        snap("32f-thursday-reading")
        printTexts("32f")
        // Friday
        app.terminate()
        start("2026-12-04")
        snap("32g-friday-main")
        printTexts("32g")
        openCard("Savings")
        let bill = app.buttons["Complete Pay the electric bill"]
        if bill.exists { bill.tap() }
        Thread.sleep(forTimeInterval: 0.5)
        snap("32h-friday-bill-paid")
        addAmount("85", to: "Save $150", shot: "32i-save-85")
        addAmount("85", to: "Trip fund", shot: "32j-trip-85")
        snap("32k-friday-savings-done")
        printTexts("32k")
        dumpButtons("32k")
    }

    /// Goal 7, Friday: $85 more into both savings goals (the bill is already paid).
    func test33_friday85() {
        start("2026-12-04")
        openCard("Savings")
        addAmount("85", to: "Save $150", shot: "33a-save-85")
        addAmount("85", to: "Trip fund", shot: "33b-trip-85")
        snap("33c-friday-savings-done")
        printTexts("33c")
        app.buttons["Close Savings"].tap()
        snap("33d-friday-main")
    }

    func progressValues(_ tag: String) {
        let vals = app.otherElements.matching(NSPredicate(format: "label ENDSWITH ' progress'")).allElementsBoundByIndex
            .map { "\($0.label) = \(($0.value as? String) ?? "")" }
        print("REVIEW: \(tag) progress: \(vals)")
        let done = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Mark '")).allElementsBoundByIndex.map { $0.label }
        print("REVIEW: \(tag) checked: \(done)")
    }

    /// Goal 8 (Sunday check) and goal 9 (next Monday).
    func test34_sundayMonday() {
        start("2026-12-06")
        snap("34a-sunday-main")
        openCard("Savings")
        snap("34b-sunday-savings")
        progressValues("34b")
        app.buttons["Close Savings"].tap()
        openCard("Book Club")
        snap("34c-sunday-reading")
        progressValues("34c")
        app.terminate()
        start("2026-12-07")
        snap("34d-monday-main")
        printTexts("34d")
        openCard("Savings")
        snap("34e-monday-savings")
        progressValues("34e")
        printTexts("34e")
        app.buttons["Close Savings"].tap()
        openCard("Book Club")
        snap("34f-monday-reading")
        progressValues("34f")
        printTexts("34f")
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("34g-last-week")
        printTexts("34g")
    }

    /// Goal 10: the taps from opening the app to adding $25 to savings (Monday, step left at 85).
    /// Then the first week as a whole, every card open.
    func test35_tapCountAndOverview() {
        start("2026-12-07")
        var taps = 1  // opening the app from the home screen
        openCard("Savings"); taps += 1
        let plus = buttonBelow(task: "Save $150", prefix: "Add ")
        print("REVIEW: Monday savings + button reads \(plus?.label ?? "none")")
        snap("35a-monday-savings-step")
        if plus?.label == "Add 25" {
            plus?.tap(); taps += 1
        } else {
            // sliders, step box, two backspaces, "2", "5", Save Goal, then +
            let before = (plus?.label ?? "").replacingOccurrences(of: "Add ", with: "")
            addAmount("25", to: "Save $150", shot: "35b-save-25")
            taps += 1 + 1 + before.count + 2 + 1 + 1
        }
        snap("35c-monday-25-added")
        progressValues("35c")
        print("REVIEW: taps to add $25 to weekly savings: \(taps)")
        // and again for the trip fund
        let tripPlus = buttonBelow(task: "Trip fund", prefix: "Add ")
        print("REVIEW: Monday trip + button reads \(tripPlus?.label ?? "none")")
        app.buttons["Close Savings"].tap()
        // Overview of the first week
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        app.buttons["Open all cards"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("35d-first-week-all-open")
        app.swipeUp(velocity: .slow)
        snap("35e-first-week-all-open-2")
    }
}
