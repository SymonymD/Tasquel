import XCTest

/// Your first days in Tasquel. Every test launches with the same saved data, so each run
/// continues where the last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-hannah"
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

    /// The tour shows until it's finished: page through it with Next, then Let's Go!.
    func finishTourIfShown() {
        let next = app.buttons["Next"]
        if next.waitForExistence(timeout: 3) {
            var n = 0
            while next.exists && next.isHittable && n < 6 { next.tap(); n += 1; Thread.sleep(forTimeInterval: 0.4) }
            let go = app.buttons["Let's Go!"]
            if go.waitForExistence(timeout: 2) { go.tap() }
        }
    }

    /// The "Add Category" button inside the sheet (the toolbar has one too).
    func sheetAddCategoryButton() -> XCUIElement {
        let all = app.buttons.matching(NSPredicate(format: "label == 'Add Category'")).allElementsBoundByIndex
        return all.first(where: { $0.frame.minY < 600 }) ?? all.last!
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
    }

    /// Read the tour page by page, then look at the main screen.
    func test01_tour() {
        app.launch()
        for i in 1...6 {
            snap("01-tour-p\(i)")
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 2) && next.isHittable { next.tap() } else {
                let b = app.buttons.allElementsBoundByIndex.filter { $0.isHittable }.map { $0.label }
                print("HANNAH: page \(i) buttons: \(b)")
                break
            }
        }
        snap("01-tour-end")
    }

    /// Finish the tour, look at the home screen, then open Edit to see how categories work.
    func test02_homeAndEdit() {
        app.launch()
        finishTourIfShown()
        snap("02a-home")
        app.buttons["Edit"].tap()
        snap("02b-edit-mode")
    }
    /// Goal 1: open Add Category and look at the sheet.
    func test03_addCategorySheet() {
        app.launch()
        finishTourIfShown()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        snap("03a-add-category-sheet")
    }

    /// Goal 1: Create New Category, look at what it asks for.
    func test04_createCategory() {
        app.launch()
        finishTourIfShown()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        app.buttons["Create New Category"].tap()
        snap("04a-create-new-category")
        print(app.debugDescription)
    }

    /// Goal 1: type "Clients" and open the icon picker.
    func test05_clientsIcon() {
        app.launch()
        finishTourIfShown()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        app.buttons["Create New Category"].tap()
        let cont = app.buttons["Continue"]
        if cont.waitForExistence(timeout: 2) { cont.tap() }
        let name = app.textFields["Category name"]
        name.tap()
        name.typeText("Clients")
        snap("05a-clients-typed")
        app.buttons["Icon: Folder"].tap()
        snap("05b-icon-picker")
    }

    /// Goal 1: add "Clients" (briefcase) and "Novel" (an emoji, as in Notion).
    func test06_addClientsAndNovel() {
        app.launch()
        finishTourIfShown()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        app.buttons["Create New Category"].tap()
        let cont = app.buttons["Continue"]
        if cont.waitForExistence(timeout: 2) { cont.tap() }
        let name = app.textFields["Category name"]
        name.tap()
        name.typeText("Clients")
        app.buttons["Icon: Folder"].tap()
        app.buttons["Work"].firstMatch.tap()
        snap("06a-clients-briefcase")
        sheetAddCategoryButton().tap()
        snap("06b-after-add-clients")
        // Second one: Novel
        let createNew = app.buttons["Create New Category"]
        if createNew.waitForExistence(timeout: 2) {
            createNew.tap()
        } else {
            if app.buttons["Add Category"].exists { app.buttons["Add Category"].firstMatch.tap() }
            if createNew.waitForExistence(timeout: 2) { createNew.tap() }
        }
        let name2 = app.textFields["Category name"]
        name2.tap()
        name2.typeText("Novel")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).firstMatch.tap()
        app.buttons["Choose Emoji…"].tap()
        snap("06c-choose-emoji")
        print(app.debugDescription)
    }

    /// Goal 1: add "Novel" with a ✍️ emoji icon.
    func test07_addNovelEmoji() {
        app.launch()
        finishTourIfShown()
        snap("07a-home-before")
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        app.buttons["Create New Category"].tap()
        let name2 = app.textFields["Category name"]
        name2.tap()
        name2.typeText("Novel")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).firstMatch.tap()
        app.buttons["Choose Emoji…"].tap()
        let emoji = app.textFields["Emoji"]
        if emoji.waitForExistence(timeout: 3) { emoji.typeText("✍️") }
        snap("07b-emoji-typed")
        print(app.debugDescription)
    }

    /// Goal 1: add "Novel" ✍️, then tidy up: delete Work (Clients replaces it) and Study.
    func test08_novelAndTidy() {
        app.launch()
        finishTourIfShown()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        app.buttons["Create New Category"].tap()
        let name2 = app.textFields["Category name"]
        name2.tap()
        name2.typeText("Novel")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).firstMatch.tap()
        app.buttons["Choose Emoji…"].tap()
        let emoji = app.textFields["Emoji"]
        if emoji.waitForExistence(timeout: 3) { emoji.typeText("✍️") }
        sheetAddCategoryButton().tap()
        snap("08a-novel-added")
        app.buttons["Done"].firstMatch.tap()
        snap("08b-edit-mode-with-novel")
        app.buttons["Delete Work"].tap()
        snap("08c-delete-work")
        print(app.debugDescription)
    }

    /// Goal 1: tidy up: delete Work (Clients replaces it) and Study (Novel replaces it).
    func test09_tidy() {
        app.launch()
        finishTourIfShown()
        snap("09a-home-with-novel")
        app.buttons["Edit"].tap()
        for card in ["Work", "Study"] {
            app.buttons["Delete \(card)"].tap()
            let confirm = app.buttons["Delete Category"]
            if confirm.waitForExistence(timeout: 2) { confirm.tap() }
            Thread.sleep(forTimeInterval: 0.6)
        }
        snap("09c-after-deletes")
        if app.buttons["Done Editing"].exists { app.buttons["Done Editing"].tap() }
        snap("09d-home-tidy")
    }

    /// Goal 2: open the Novel card and see how adding a task works.
    func test10_openNovel() {
        app.launch()
        finishTourIfShown()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Novel'")).firstMatch.tap()
        snap("10a-novel-open")
        let add = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add Task'")).firstMatch
        if add.waitForExistence(timeout: 2) { add.tap() }
        snap("10b-add-task")
        print(app.debugDescription)
    }

    /// Taps the open card's Add Task (+) so the new-task field shows.
    func startAddTask() {
        let field = app.textFields["Add task"]
        if field.exists { field.tap(); return }
        let add = app.buttons["Add task"]
        if add.waitForExistence(timeout: 2) { add.tap() }
        _ = field.waitForExistence(timeout: 2)
    }

    /// The wide "Done" button in a popover (the keyboard bar has a small one too).
    func wideDone() -> XCUIElement {
        let all = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex
        return all.first(where: { $0.frame.width > 100 }) ?? app.buttons["Done"].firstMatch
    }

    func openCard(_ name: String) {
        if app.buttons["Close \(name)"].waitForExistence(timeout: 2) { return }
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if card.waitForExistence(timeout: 3) { card.tap() }
        Thread.sleep(forTimeInterval: 0.5)
    }

    /// Goal 2: look at the new-task options menu.
    func test11_newTaskOptions() {
        app.launch()
        finishTourIfShown()
        openCard("Novel")
        snap("11a0-novel-opened")
        startAddTask()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch.tap()
        snap("11a-new-task-options")
        print(app.debugDescription)
    }

    /// Goal 2: choose Goal + Carry Over, type the novel's name, and see what the goal asks for.
    func test12_novelGoalSetup() {
        app.launch()
        finishTourIfShown()
        openCard("Novel")
        startAddTask()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch.tap()
        app.buttons["Goal"].tap()
        app.buttons["Carry Over"].tap()
        snap("12a-goal-carryover-picked")
        print(app.debugDescription)
        wideDone().tap()
        snap("12b-after-done")
        let field = app.textFields["Add task"]
        field.tap()
        field.typeText("Novel first draft")
        snap("12c-name-typed")
        print(app.debugDescription)
    }

    /// Goal 2: add the carry-over goal with Return and see what happens.
    func test13_novelGoalReturn() {
        app.launch()
        finishTourIfShown()
        openCard("Novel")
        startAddTask()
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch
        print("HANNAH: options now \(opts.label)")
        if !opts.label.contains("Goal, Carry Over") {
            opts.tap()
            app.buttons["Goal"].tap()
            app.buttons["Carry Over"].tap()
            wideDone().tap()
        }
        let field = app.textFields["Add task"]
        field.tap()
        field.typeText("Novel first draft\n")
        snap("13a-after-return")
        print(app.debugDescription)
    }

    /// Goal 2: look at the goal-unit menu, then set the target to 20,000.
    func test14_novelTarget() {
        app.launch()
        finishTourIfShown()
        openCard("Novel")
        snap("14a-novel-card")
        let unit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Goal unit'")).firstMatch
        if !unit.waitForExistence(timeout: 2) {
            // tap the goal row to bring the target editor back
            app.staticTexts["Novel first draft"].tap()
            snap("14a2-tapped-goal-row")
        }
        if unit.waitForExistence(timeout: 2) {
            unit.tap()
            snap("14b-unit-menu")
            print(app.debugDescription)
        }
    }

    /// Goal 2: pick Custom unit (words) and see what it asks.
    func test15_novelCustomUnit() {
        app.launch()
        finishTourIfShown()
        openCard("Novel")
        let unit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Goal unit'")).firstMatch
        unit.tap()
        app.buttons["Custom"].tap()
        snap("15a-custom-unit")
        print(app.debugDescription)
    }

    /// Goal 2: unit "words", target 20000, Set. Then look at the goal row.
    func test16_novelSetTarget() {
        app.launch()
        finishTourIfShown()
        openCard("Novel")
        let unitBtn = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Goal unit'")).firstMatch
        if !unitBtn.label.contains("Custom") { unitBtn.tap(); app.buttons["Custom"].tap() }
        let unit = app.textFields["Unit name, for example pages"]
        unit.tap()
        unit.typeText("words")
        let target = app.textFields["Target"]
        target.tap()
        target.typeText("20000")
        snap("16a-target-typed")
        app.buttons["Set"].tap()
        snap("16b-target-set")
        print(app.debugDescription)
    }

    /// Goal 2: the step is +2,858 (not my 500). Open Edit goal to change it.
    func test17_novelEditGoal() {
        app.launch()
        finishTourIfShown()
        openCard("Novel")
        app.buttons["Edit goal"].firstMatch.tap()
        snap("17a-edit-goal")
        print(app.debugDescription)
    }

    /// Goal 2: set Step to 500 and save.
    func test18_novelStep500() {
        app.launch()
        finishTourIfShown()
        openCard("Novel")
        let edit = app.buttons["Edit goal"].firstMatch
        if !app.textFields["Auto"].exists && !(edit.value as? String ?? "").isEmpty == false { }
        if !app.buttons["Save Goal"].exists { edit.tap() }
        let step = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Auto'")).firstMatch
        step.tap()
        step.typeText("500")
        snap("18a-step-typed")
        app.buttons["Save Goal"].tap()
        snap("18b-goal-saved")
        print(app.debugDescription)
    }

    /// Goal 2: a due date: Task options ▸ Add a date. Look before committing.
    func test19_novelDueDate() {
        app.launch()
        finishTourIfShown()
        openCard("Novel")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch.tap()
        snap("19a-task-options")
        print(app.debugDescription)
        app.buttons["Add a date"].tap()
        snap("19b-add-a-date")
        print(app.debugDescription)
    }

    /// Goal 2: set "until" Thursday, December 31 and look at the card.
    func test20_novelUntilDec31() {
        app.launch()
        finishTourIfShown()
        openCard("Novel")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch.tap()
        app.buttons["Add a date"].tap()
        app.buttons["Thursday, December 31"].tap()
        snap("20a-dec31-picked")
        app.buttons["Set"].firstMatch.tap()
        snap("20b-after-set")
        print(app.debugDescription)
        let done = wideDone()
        if done.exists { done.tap() }
        snap("20c-novel-card")
        print(app.debugDescription)
    }

    /// Goal 3: Smart Add "Billable hours 25 this week" in Clients.
    func test21_smartAddBillable() {
        app.launch()
        finishTourIfShown()
        if app.buttons["Close Novel"].exists { app.buttons["Close Novel"].tap() }
        openCard("Clients")
        startAddTask()
        let field = app.textFields["Add task"]
        field.typeText("Billable hours 25 this week")
        snap("21a-billable-typed")
        app.buttons["Smart Add"].tap()
        Thread.sleep(forTimeInterval: 3)
        snap("21b-billable-smart-added")
        print(app.debugDescription)
    }

    /// Goal 3: fix the billable goal: Edit goal, look at the Time unit.
    func test22_billableEditGoal() {
        app.launch()
        finishTourIfShown()
        openCard("Clients")
        app.buttons["Edit goal"].firstMatch.tap()
        snap("22a-billable-edit-goal")
        print(app.debugDescription)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Goal unit'")).firstMatch.tap()
        app.buttons["Time"].tap()
        snap("22b-billable-time-unit")
        print(app.debugDescription)
    }

    /// Goal 3: billable as Time, step 1h, 5 days; save. Then try renaming by tapping the title.
    func test23_billableFix() {
        app.launch()
        finishTourIfShown()
        openCard("Clients")
        app.buttons["Edit goal"].firstMatch.tap()
        let unit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Goal unit'")).firstMatch
        if !unit.label.contains("Time") { unit.tap(); app.buttons["Time"].tap() }
        app.buttons["5 days"].tap()
        snap("23a-5-days-auto")
        let stepH = app.textFields["Auto hours"]
        stepH.tap()
        stepH.typeText("1")
        snap("23b-step-1h")
        app.buttons["Save Goal"].tap()
        snap("23c-billable-saved")
        app.staticTexts["Billable hours week"].tap()
        snap("23d-tapped-title")
        print(app.debugDescription)
    }

    /// Goal 3: rename to "Billable hours"; Smart Add the Acme rebrand and the invoice.
    func test24_renameAndSmartAddRest() {
        app.launch()
        finishTourIfShown()
        openCard("Clients")
        app.staticTexts["Billable hours week"].tap()
        let name = app.textFields["Task name"]
        _ = name.waitForExistence(timeout: 2)
        name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 5))
        name.typeText("\n")
        snap("24a-renamed")
        startAddTask()
        let field = app.textFields["Add task"]
        field.typeText("Acme rebrand: 8 deliverables")
        app.buttons["Smart Add"].tap()
        Thread.sleep(forTimeInterval: 3)
        snap("24b-acme-smart-added")
        print(app.debugDescription)
        let f2 = app.textFields["Add task"]
        if !f2.exists { startAddTask() }
        f2.tap()
        f2.typeText("Send Acme invoice Friday")
        app.buttons["Smart Add"].tap()
        Thread.sleep(forTimeInterval: 3)
        snap("24c-invoice-smart-added")
        print(app.debugDescription)
    }

    /// Goal 4: turn Acme rebrand into a List so its 8 named deliverables count up.
    func test25_acmeToList() {
        app.launch()
        finishTourIfShown()
        openCard("Clients")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        print("HANNAH: options buttons \(opts.map { $0.label + " @\($0.frame.minY)" })")
        // Acme rebrand's options button is the one on the same row as its title
        let titleY = app.staticTexts["Acme rebrand"].frame.midY
        let acmeOpts = opts.min(by: { abs($0.frame.midY - titleY) < abs($1.frame.midY - titleY) })!
        acmeOpts.tap()
        snap("25a-acme-options")
        app.buttons["List"].tap()
        snap("25b-acme-list-picked")
        print(app.debugDescription)
        let done = wideDone()
        if done.exists { done.tap() }
        snap("25c-acme-as-list")
        print(app.debugDescription)
    }

    func optionsButton(for title: String) -> XCUIElement {
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        let titleY = app.staticTexts[title].firstMatch.frame.midY
        return opts.min(by: { abs($0.frame.midY - titleY) < abs($1.frame.midY - titleY) })!
    }

    /// Goal 4: List ▸ confirm "Change Type", then look at how to add the deliverables.
    func test26_acmeListConfirm() {
        app.launch()
        finishTourIfShown()
        openCard("Clients")
        optionsButton(for: "Acme rebrand").tap()
        app.buttons["List"].tap()
        let change = app.buttons["Change Type"]
        if change.waitForExistence(timeout: 2) { change.tap() }
        snap("26a-after-change-type")
        let done = wideDone()
        if done.exists && done.isHittable { done.tap() }
        snap("26b-acme-list")
        print(app.debugDescription)
    }

    /// Goal 4: add the 8 deliverables as list items.
    func test27_acmeItems() {
        app.launch()
        finishTourIfShown()
        openCard("Clients")
        app.buttons["Add item to Acme rebrand"].tap()
        snap("27a-add-item-field")
        let field = app.textFields.element(matching: NSPredicate(format: "hasKeyboardFocus == true"))
        print("HANNAH: focused field \(field.exists) \(field.exists ? field.label + " / " + (field.placeholderValue ?? "") : "")")
        let items = ["Homepage copy", "Tagline", "About page", "Product pages", "Email welcome series", "Social bios", "Brand voice guide", "Press release"]
        let f = field.exists ? field : app.textFields.allElementsBoundByIndex.last!
        typeLines(items, into: f)
        snap("27b-items-typed")
        if app.buttons["Done"].firstMatch.exists { app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch.tap() }
        snap("27c-acme-with-items")
        print(app.debugDescription)
    }

    /// Goal 4/5: open Settings to find Help.
    func test28_settings() {
        app.launch()
        finishTourIfShown()
        app.buttons["Settings"].tap()
        snap("28a-settings")
        print(app.debugDescription)
    }

    /// Help: scroll Settings to find Help, open it.
    func test29_findHelp() {
        app.launch()
        finishTourIfShown()
        app.buttons["Settings"].tap()
        let help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Help'")).firstMatch
        var n = 0
        while !(help.exists && help.isHittable) && n < 6 {
            app.swipeUp(velocity: .slow); n += 1
        }
        snap("29a-settings-scrolled")
        print(app.debugDescription)
        if help.exists && help.isHittable {
            help.tap()
            snap("29b-help")
            print(app.debugDescription)
        }
    }

    /// Help: list everything in Settings while scrolling slowly.
    func test30_settingsAll() {
        app.launch()
        finishTourIfShown()
        app.buttons["Settings"].tap()
        for i in 0..<7 {
            let texts = app.staticTexts.allElementsBoundByIndex.filter { $0.isHittable }.map { $0.label }
            let btns = app.buttons.allElementsBoundByIndex.filter { $0.isHittable }.map { $0.label }
            print("HANNAH: step \(i) texts \(texts)")
            print("HANNAH: step \(i) buttons \(btns)")
            snap("30-settings-\(i)")
            app.swipeUp(velocity: 600)
        }
    }

    func openHelp() {
        app.buttons["Settings"].tap()
        let help = app.buttons["How to Use Tasquel"]
        var n = 0
        while !(help.exists && help.isHittable) && n < 6 { app.swipeUp(velocity: 600); n += 1 }
        help.tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    /// Help (1st visit): how do I log an exact amount, and do lists show progress?
    func test31_helpContents() {
        app.launch()
        finishTourIfShown()
        openHelp()
        snap("31a-help-top")
        print(app.debugDescription)
    }

    /// Help (1st visit, cont.): read the Types tab, and the rest of Q&A.
    func test32_helpTypes() {
        app.launch()
        finishTourIfShown()
        openHelp()
        var seen = Set<String>()
        func dump(_ tag: String) {
            for _ in 0..<6 {
                for t in app.staticTexts.allElementsBoundByIndex where t.isHittable && t.frame.minY > 190 && !seen.contains(t.label) {
                    seen.insert(t.label); print("HANNAH: [\(tag)] \(t.label)")
                }
                app.swipeUp(velocity: 700)
            }
        }
        dump("Q&A")
        app.swipeDown(velocity: 3000); app.swipeDown(velocity: 3000)
        app.buttons["Types"].tap()
        snap("32a-help-types")
        dump("Types")
    }

    func dumpHelp(_ tag: String) {
        var seen = Set<String>()
        for _ in 0..<7 {
            for t in app.staticTexts.allElementsBoundByIndex where t.isHittable && t.frame.minY > 190 && !seen.contains(t.label) {
                seen.insert(t.label); print("HANNAH: [\(tag)] \(t.label)")
            }
            app.swipeUp(velocity: 700)
        }
    }

    /// Help (1st visit, cont.): the Types tab.
    func test33_helpTypesTab() {
        app.launch()
        finishTourIfShown()
        openHelp()
        app.buttons["Types"].tap()
        snap("33a-help-types")
        dumpHelp("Types")
    }

    /// Goal 5: try to log an exact 1,250 words: tap the count, long-press +500.
    func test34_novelExactAmount() {
        app.launch()
        finishTourIfShown()
        if app.buttons["Close Clients"].exists { app.buttons["Close Clients"].tap() }
        openCard("Novel")
        snap("34a-novel-open")
        // try 1: tap the number
        let count = app.staticTexts["0/20,000"]
        if count.exists { count.tap(); snap("34b-tapped-count") }
        print("HANNAH: after tapping count, textFields: \(app.textFields.allElementsBoundByIndex.map { ($0.placeholderValue ?? "") + "=" + (($0.value as? String) ?? "") })")
        // try 2: long-press +500
        let plus = app.buttons["Add 500"]
        if plus.exists { plus.press(forDuration: 1.2); snap("34c-longpress-plus") }
        print(app.debugDescription)
    }

    /// Sets a goal's step via the sliders panel. `fields` are (field label/placeholder, text).
    func setStep(goalTitle: String, clear: [String], type: [(String, String)]) {
        let edits = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'")).allElementsBoundByIndex
        let titleY = app.staticTexts[goalTitle].firstMatch.frame.midY
        let edit = edits.filter { $0.frame.midY > titleY }.min(by: { $0.frame.midY < $1.frame.midY })!
        edit.tap()
        for (name, text) in type {
            var f = app.textFields[name]
            if !f.exists { f = app.textFields.matching(NSPredicate(format: "placeholderValue == %@", name)).firstMatch }
            f.tap()
            if let v = f.value as? String, !v.isEmpty, v != f.placeholderValue {
                f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count))
            }
            f.typeText(text)
        }
        snap("step-\(goalTitle.prefix(6))-\(type.map { $0.1 }.joined())")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.5)
    }

    /// Goal 5: novel to 1,250 words: one more +500, then step 250 for one tap, then back to 500.
    func test35_logNovel1250() {
        app.launch()
        finishTourIfShown()
        openCard("Novel")
        app.buttons["Add 500"].tap()
        snap("35a-novel-1000")
        setStep(goalTitle: "Novel first draft", clear: [], type: [("Auto", "250")])
        snap("35b-step-250")
        print(app.debugDescription)
        let plus = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add 2'")).firstMatch
        plus.tap()
        snap("35c-novel-1250")
        setStep(goalTitle: "Novel first draft", clear: [], type: [("Auto", "500")])
        snap("35d-step-back-500")
        print(app.debugDescription)
    }

    /// Goal 5: 3.5 billable hours (3 × +1h, then a 30-minute step once, then back to 1h), and 2 deliverables.
    func test36_logBillableAndAcme() {
        app.launch()
        finishTourIfShown()
        if app.buttons["Close Novel"].exists { app.buttons["Close Novel"].tap() }
        openCard("Clients")
        let plus = app.buttons["Add 60 minutes"]
        for _ in 0..<3 { plus.tap(); Thread.sleep(forTimeInterval: 0.4) }
        snap("36a-billable-3h")
        setStep(goalTitle: "Billable hours", clear: [], type: [("Auto hours", "0"), ("Auto minutes", "30")])
        snap("36b-billable-step-30m")
        print(app.debugDescription)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add 30'")).firstMatch.tap()
        snap("36c-billable-3h30")
        setStep(goalTitle: "Billable hours", clear: [], type: [("Auto hours", "1"), ("Auto minutes", "0")])
        snap("36d-billable-step-back-1h")
        app.buttons["Complete Homepage copy"].tap()
        Thread.sleep(forTimeInterval: 0.5)
        app.buttons["Complete Tagline"].tap()
        Thread.sleep(forTimeInterval: 1.5)
        snap("36e-acme-2-done")
        print(app.debugDescription)
    }

    /// Goal 4/5: fold the Acme list to see its rolled-up count; then look at the home screen.
    func test37_foldAcme() {
        app.launch()
        finishTourIfShown()
        openCard("Clients")
        app.buttons["Fold Acme rebrand"].tap()
        snap("37a-acme-folded")
        print(app.debugDescription)
        app.buttons["Close Clients"].tap()
        snap("37b-home-day1")
        print(app.debugDescription)
    }

    func progressValues() -> [String] {
        app.otherElements.matching(NSPredicate(format: "label ENDSWITH ' progress'")).allElementsBoundByIndex.map { "\($0.label) = \($0.value as? String ?? "")" }
    }

    /// Goal 6: billable target 25h → 20h; novel step 500 → 750. Check nothing else moved.
    func test38_shortWeek() {
        app.launch()
        finishTourIfShown()
        openCard("Clients")
        openCard("Novel")
        print("HANNAH: before \(progressValues())")
        snap("38a-before")
        // Billable: target hours 25 -> 20
        setStep(goalTitle: "Billable hours", clear: [], type: [("Target hours", "20")])
        snap("38b-billable-20h")
        print("HANNAH: billable step label \(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add ' AND label CONTAINS 'minutes'")).firstMatch.label)")
        // Novel: step 500 -> 750
        setStep(goalTitle: "Novel first draft", clear: [], type: [("Auto", "750")])
        snap("38c-novel-step-750")
        print("HANNAH: after \(progressValues())")
        print(app.debugDescription)
    }

    /// Goal 7: the mistake: turn the novel into a Checkbox, then look for a way back.
    func test39_novelMistake() {
        app.launch()
        finishTourIfShown()
        if app.buttons["Close Clients"].exists { app.buttons["Close Clients"].tap() }
        openCard("Novel")
        optionsButton(for: "Novel first draft").tap()
        app.buttons["Checkbox"].tap()
        snap("39a-change-to-checkbox-alert")
        print("HANNAH: alert texts \(app.staticTexts.allElementsBoundByIndex.filter { $0.isHittable }.map { $0.label }.suffix(6))")
        let change = app.buttons["Change Type"]
        if change.waitForExistence(timeout: 2) { change.tap() }
        snap("39b-after-change")
        print(app.debugDescription)
        let done = wideDone()
        if done.exists && done.isHittable { done.tap() }
        snap("39c-novel-now-checkbox")
        print(app.debugDescription)
    }

    /// Goal 7: try to get it back: switch the type back to Goal; does it remember 20,000 words / 1,250 written?
    func test40_novelBackToGoal() {
        app.launch()
        finishTourIfShown()
        openCard("Novel")
        optionsButton(for: "Novel first draft").tap()
        app.buttons["Goal"].tap()
        snap("40a-back-to-goal")
        let change = app.buttons["Change Type"]
        if change.waitForExistence(timeout: 2) { print("HANNAH: asked to confirm"); change.tap() }
        let done = wideDone()
        if done.exists && done.isHittable { done.tap() }
        snap("40b-novel-goal-again")
        print("HANNAH: progress \(progressValues())")
        print(app.debugDescription)
    }

    /// Help (2nd visit): is there an Undo for a type change? Read the Tasks tab.
    func test41_helpTasksTab() {
        app.launch()
        finishTourIfShown()
        openHelp()
        app.buttons["Tasks"].tap()
        snap("41a-help-tasks")
        dumpHelp("Tasks")
    }

    /// Goal 7: rebuild by hand: words, 20,000, re-log 1,250 (step 1250 once), then step 750.
    func test42_novelRebuild() {
        app.launch()
        finishTourIfShown()
        openCard("Novel")
        let unitBtn = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Goal unit'")).firstMatch
        unitBtn.tap(); app.buttons["Custom"].tap()
        let unit = app.textFields["Unit name, for example pages"]
        unit.tap(); unit.typeText("words")
        let target = app.textFields["Target"]
        target.tap(); target.typeText("20000")
        app.buttons["Set"].tap()
        snap("42a-target-again")
        setStep(goalTitle: "Novel first draft", clear: [], type: [("Auto", "1250")])
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add 1'")).firstMatch.tap()
        snap("42b-relogged-1250")
        setStep(goalTitle: "Novel first draft", clear: [], type: [("Auto", "750")])
        snap("42c-novel-restored")
        print("HANNAH: progress \(progressValues())")
        print("HANNAH: buttons \(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add 7' OR label BEGINSWITH 'Add 1'")).allElementsBoundByIndex.map { $0.label })")
    }

    /// Goal 8: Thursday and Friday. Log words, hours, deliverables; send the invoice on Friday; look at the totals.
    func test43_thuFri() {
        // Thursday
        launch(on: "2026-12-03")
        finishTourIfShown()
        snap("43a-thu-home")
        openCard("Novel")
        app.buttons["Add 750"].tap()
        openCard("Clients")
        let plusH = app.buttons["Add 60 minutes"]
        for _ in 0..<4 { plusH.tap(); Thread.sleep(forTimeInterval: 0.4) }
        app.buttons["Complete About page"].tap(); Thread.sleep(forTimeInterval: 0.6)
        app.buttons["Complete Product pages"].tap(); Thread.sleep(forTimeInterval: 1.2)
        print("HANNAH: thu progress \(progressValues())")
        snap("43b-thu-logged")
        app.terminate()
        // Friday
        launch(on: "2026-12-04")
        finishTourIfShown()
        snap("43c-fri-home")
        openCard("Novel")
        app.buttons["Add 750"].tap()
        openCard("Clients")
        for _ in 0..<3 { app.buttons["Add 60 minutes"].tap(); Thread.sleep(forTimeInterval: 0.4) }
        app.buttons["Complete Email welcome series"].tap(); Thread.sleep(forTimeInterval: 0.6)
        app.buttons["Complete Social bios"].tap(); Thread.sleep(forTimeInterval: 0.6)
        app.buttons["Complete Send Acme invoice"].tap(); Thread.sleep(forTimeInterval: 1.2)
        print("HANNAH: fri progress \(progressValues())")
        snap("43d-fri-logged")
        print(app.debugDescription)
        app.buttons["Close all cards"].tap()
        snap("43e-fri-home-closed")
        print(app.debugDescription)
    }

    func expandAcme() {
        let fold = app.buttons["Fold Acme rebrand"]
        if fold.waitForExistence(timeout: 2) && fold.label == "Expand list" { fold.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    /// Goal 8 (cont.): Thursday's 2 deliverables (list was folded), then Friday.
    func test44_thuDeliverablesThenFri() {
        launch(on: "2026-12-03")
        finishTourIfShown()
        openCard("Clients")
        expandAcme()
        app.buttons["Complete About page"].tap(); Thread.sleep(forTimeInterval: 0.6)
        app.buttons["Complete Product pages"].tap(); Thread.sleep(forTimeInterval: 1.2)
        print("HANNAH: thu progress \(progressValues())")
        snap("44a-thu-logged")
        app.terminate()
        // Friday
        launch(on: "2026-12-04")
        finishTourIfShown()
        snap("44b-fri-home")
        openCard("Novel")
        app.buttons["Add 750"].tap()
        openCard("Clients")
        for _ in 0..<3 { app.buttons["Add 60 minutes"].tap(); Thread.sleep(forTimeInterval: 0.4) }
        expandAcme()
        app.buttons["Complete Email welcome series"].tap(); Thread.sleep(forTimeInterval: 0.6)
        app.buttons["Complete Social bios"].tap(); Thread.sleep(forTimeInterval: 0.6)
        app.buttons["Complete Send Acme invoice"].tap(); Thread.sleep(forTimeInterval: 1.2)
        print("HANNAH: fri progress \(progressValues())")
        snap("44c-fri-logged")
        print(app.debugDescription)
        app.buttons["Close all cards"].tap()
        snap("44d-fri-home-closed")
        print(app.debugDescription)
    }

    /// Goal 8: on Friday, is there a week overview? Tap the logo (This Week) and the day strip.
    func test45_friOverview() {
        launch(on: "2026-12-04")
        finishTourIfShown()
        app.buttons["This Week"].tap()
        snap("45a-fri-this-week-button")
        print(app.debugDescription)
        if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        app.otherElements["Week days"].tap()
        snap("45b-fri-week-days-tapped")
        print(app.debugDescription)
    }

    /// Goal 9: next Monday. Where is everything?
    func test46_nextMonday() {
        launch(on: "2026-12-07")
        finishTourIfShown()
        snap("46a-mon-home")
        print(app.debugDescription)
        let openAll = app.buttons["Open all cards"]
        if openAll.exists { openAll.tap() }
        snap("46b-mon-all-open")
        print("HANNAH: mon progress \(progressValues())")
        print(app.debugDescription)
        app.swipeUp(velocity: 600)
        snap("46c-mon-all-open-scrolled")
        print(app.debugDescription)
    }

    /// Goal 9: look at last week, and bring Acme's 2 unfinished deliverables forward (Help: pick Carry Over in that week).
    func test47_bringBackAcme() {
        launch(on: "2026-12-07")
        finishTourIfShown()
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].tap() }
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("47a-last-week")
        openCard("Clients")
        expandAcme()
        snap("47b-last-week-clients")
        print("HANNAH: last week progress \(progressValues())")
        optionsButton(for: "Acme rebrand").tap()
        snap("47c-acme-options-last-week")
        app.buttons["Carry Over"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("47d-after-carry-over")
        print(app.debugDescription)
        let done = wideDone()
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("47e-after-done")
        print(app.debugDescription)
    }

    /// Goal 10: taps from opening the app to logging one writing session.
    func test48_tapCount() {
        launch(on: "2026-12-07")
        finishTourIfShown()
        if app.buttons["Moved OK"].exists { app.buttons["Moved OK"].tap() }
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].tap() }
        app.terminate()
        launch(on: "2026-12-07")
        snap("48a-open-app")
        var taps = 0
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Novel'")).firstMatch.tap(); taps += 1
        snap("48b-tap1-novel-open")
        app.buttons["Add 750"].tap(); taps += 1
        snap("48c-tap2-logged")
        print("HANNAH: taps \(taps), progress \(progressValues())")
        app.buttons["Close all cards"].firstMatch.tap()
        snap("48d-home-final")
        print(app.debugDescription)
    }
}
