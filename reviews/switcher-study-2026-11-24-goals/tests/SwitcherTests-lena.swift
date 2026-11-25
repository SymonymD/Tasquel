import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-lena-goals3"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    /// The launch arguments, with the app's clock on `day` (yyyy-MM-dd).
    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-demoToday", day]
    }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = Self.arguments(on: "2026-12-01")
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

    /// Lena reads the tour, then just looks around: the main screen and Settings.
    func test01_tourAndLook() {
        app.launch()
        for i in 1...6 {
            snap("01-tour-p\(i)")
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 2) && next.isHittable { next.tap() } else { break }
        }
        for label in ["Get Started", "Start", "Done", "Continue", "Let's Go", "Start Planning"] {
            let b = app.buttons[label]
            if b.exists && b.isHittable { print("REVIEW: tour end button \(label)"); b.tap(); break }
        }
        snap("01-main")
        let settings = app.buttons["Settings"]
        if settings.waitForExistence(timeout: 3) {
            settings.tap()
            snap("01-settings")
            app.swipeUp()
            snap("01-settings-2")
        }
    }

    /// Settings (looking for Help), then Edit to find where categories are added.
    func test02_settingsAndEdit() {
        app.launch()
        dismissTour()
        snap("02a-main")
        tapButton("Settings")
        snap("02b-settings")
        app.swipeUp()
        snap("02c-settings-scrolled")
        app.swipeUp()
        snap("02d-settings-scrolled2")
        // close settings
        if !tapButton("Done", timeout: 2) { app.swipeDown(velocity: .fast) }
        Thread.sleep(forTimeInterval: 1)
        tapButton("Edit")
        snap("02e-edit-mode")
    }

    /// Goal 1: a Job Hunt category.
    func test03_goal1_jobHuntCategory() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        tapButton("Add Category")
        snap("g1a-add-category-sheet")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 3) {
            field.tap()
            field.typeText("Job Hunt")
            snap("g1b-name-typed")
        } else { print("REVIEW: no text field in Add Category") }
        for label in ["Add", "Save", "Done", "Create"] {
            let b = app.buttons[label].firstMatch
            if b.exists && b.isHittable && b.isEnabled { print("REVIEW: tapping \(label)"); b.tap(); break }
        }
        snap("g1c-after-save")
        tapButton("Done Editing", timeout: 2)
        snap("g1d-main-with-category")
    }

    /// Goal 1, second try: Create New Category.
    func test04_goal1_createNew() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        tapButton("Add Category")
        tapButton("Create New Category")
        snap("g1e-create-new")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 3) {
            field.tap()
            field.typeText("Job Hunt")
            snap("g1f-name-typed")
        } else { print("REVIEW: no text field in Create New") }
    }

    /// The keyboard's one-time "slide to type" note, if it shows.
    func dismissKeyboardIntro() {
        let c = app.buttons["Continue"]
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    /// Goal 1, for real: name it Job Hunt, look at icons, add it, open it.
    func test05_goal1_addJobHunt() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        tapButton("Add Category")
        tapButton("Create New Category")
        let field = app.textFields["Category name"]
        if field.waitForExistence(timeout: 3) {
            field.tap()
            dismissKeyboardIntro()
            field.typeText("Job Hunt")
        }
        tapButton("Icon: Folder")
        snap("g1g-icon-picker")
        // Print icon choices for picking next time
        let icons = app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("Icon") || $0.count < 25 }
        print("REVIEW: buttons \(icons.joined(separator: " | "))")
    }

    /// The sheet's own "Add Category" button (the bottom bar has one too).
    func sheetAddCategoryButton() -> XCUIElement? {
        let all = app.buttons.matching(NSPredicate(format: "label == 'Add Category'")).allElementsBoundByIndex
        return all.first { $0.frame.minY < 700 && $0.isHittable }
    }

    func printButtons(_ tag: String) {
        let labels = app.buttons.allElementsBoundByIndex.map { $0.label }
        print("REVIEW: \(tag) buttons: \(labels.joined(separator: " | "))")
    }

    /// Goal 1 done: Job Hunt with the Work icon; then open it and look at Add Task.
    func test06_goal1_finish() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        tapButton("Add Category")
        tapButton("Create New Category")
        let field = app.textFields["Category name"]
        if field.waitForExistence(timeout: 3) {
            field.tap()
            dismissKeyboardIntro()
            field.typeText("Job Hunt")
        }
        tapButton("Icon: Folder")
        tapButton("Work")
        snap("g1h-ready-to-add")
        sheetAddCategoryButton()?.tap()
        snap("g1i-after-add")
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap() }
        tapButton("Done Editing", timeout: 2)
        snap("g1j-main")
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Job Hunt'")).firstMatch
        if card.waitForExistence(timeout: 3) { card.tap() } else { print("REVIEW: no Job Hunt card") }
        snap("g1k-card-open")
        printButtons("card open")
    }

    func openCard(_ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if card.waitForExistence(timeout: 4) && card.isHittable { card.tap(); Thread.sleep(forTimeInterval: 1.2) }
        else { print("REVIEW: no card \(name)") }
    }

    /// Goal 2, start: open Job Hunt and look at how tasks are added.
    func test07_goal2_openCard() {
        app.launch()
        dismissTour()
        snap("g2a-main")
        openCard("Job Hunt")
        snap("g2b-card-open")
        printButtons("card open")
        tapButton("Add Task")
        snap("g2c-add-task")
        printButtons("add task")
    }

    /// The field where a new task is typed (text field or text view).
    func taskField() -> XCUIElement? {
        let tf = app.textFields.allElementsBoundByIndex.first { $0.hasFocus }
        if let tf { return tf }
        let tv = app.textViews.allElementsBoundByIndex.first { $0.hasFocus }
        if let tv { return tv }
        if app.textFields.firstMatch.exists { return app.textFields.firstMatch }
        if app.textViews.firstMatch.exists { return app.textViews.firstMatch }
        return nil
    }

    /// Goal 2, phrase 1: type it and see what's offered before pressing anything.
    func test08_goal2_phrase1() {
        app.launch()
        dismissTour()
        openCard("Job Hunt")
        tapButton("Add task")
        snap("g2d-add-task-tapped")
        printButtons("after add task")
        guard let f = taskField() else { print("REVIEW: no field"); return }
        print("REVIEW: field placeholder '\(f.placeholderValue ?? "")'")
        dismissKeyboardIntro()
        f.typeText("Apply to 10 jobs a week")
        snap("g2e-phrase1-typed")
        printButtons("phrase typed")
    }

    var newTaskField: XCUIElement {
        app.textFields.matching(NSPredicate(format: "placeholderValue == 'Add Task'")).firstMatch
    }

    /// Types a phrase in the new-task field and taps the sparkles (Smart Add).
    func smartAdd(_ phrase: String, shot: String) {
        if !(newTaskField.exists && newTaskField.hasFocus) {
            tapButton("Add task")
            Thread.sleep(forTimeInterval: 0.6)
        }
        let field = newTaskField
        guard field.waitForExistence(timeout: 3) else { print("REVIEW: no field for \(phrase)"); return }
        if !field.hasFocus { field.tap() }
        dismissKeyboardIntro()
        field.typeText(phrase)
        snap(shot + "-typed")
        if !tapButton("Smart Add") { print("REVIEW: no Smart Add for \(phrase)") }
        Thread.sleep(forTimeInterval: 3.5)
        snap(shot + "-added")
        printButtons(shot)
    }

    /// Goal 2: all five, each with the sparkles, as the tour suggested.
    func test09_goal2_allPhrases() {
        app.launch()
        dismissTour()
        openCard("Job Hunt")
        smartAdd("Apply to 10 jobs a week", shot: "g2f-p1")
        smartAdd("3 coffee chats this week", shot: "g2g-p2")
        smartAdd("5 LinkedIn messages a day on weekdays", shot: "g2h-p3")
        smartAdd("Finish the case study by Friday", shot: "g2i-p4")
        smartAdd("Follow up with recruiters: Acme, Globex, Initech, Umbrella, Stark", shot: "g2j-p5")
        // put the keyboard away and look at the whole card
        if app.buttons["Done"].firstMatch.isHittable { app.buttons["Done"].firstMatch.tap() }
        snap("g2k-card-after-five")
    }

    /// Types into a field: select what's there and replace it.
    func replaceText(in field: XCUIElement, with text: String) {
        field.tap()
        Thread.sleep(forTimeInterval: 0.4)
        let current = (field.value as? String) ?? ""
        if !current.isEmpty && current != field.placeholderValue {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count + 2))
        }
        field.typeText(text)
    }

    /// Goal 2, cont.: phrase 1 step to 1 (one application = one tap), then phrases 2-5,
    /// saving each goal editor as Smart Add leaves it.
    func test10_goal2_fixStepAndRest() {
        app.launch()
        dismissTour()
        openCard("Job Hunt")
        snap("g2l-card-reopened")
        printButtons("reopened")
        // Phrase 1: open its goal editor, set Step to 1
        if tapButton("Edit goal") {
            snap("g2m-p1-editor")
            let step = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Auto'")).firstMatch
            if step.waitForExistence(timeout: 2) {
                replaceText(in: step, with: "1")
                snap("g2n-p1-step-1")
            }
            tapButton("Save Goal")
            snap("g2o-p1-saved")
        }
        for (phrase, shot) in [("3 coffee chats this week", "g2g-p2"),
                               ("5 LinkedIn messages a day on weekdays", "g2h-p3"),
                               ("Finish the case study by Friday", "g2i-p4"),
                               ("Follow up with recruiters: Acme, Globex, Initech, Umbrella, Stark", "g2j-p5")] {
            smartAdd(phrase, shot: shot)
            let save = app.buttons["Save Goal"]
            if save.exists && save.isHittable { save.tap(); snap(shot + "-saved") }
        }
        let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).firstMatch
        if done.exists && done.isHittable { done.tap() }
        snap("g2k-card-after-five")
    }

    func button(labelBeginsWith prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    /// Goal 2 fixes: LinkedIn should be 5 a day on weekdays; coffee chats should count to 3.
    func test11_goal2_fixLinkedInAndCoffee() {
        app.launch()
        dismissTour()
        openCard("Job Hunt")
        // LinkedIn: its goal editor is the second "Edit goal"
        let edits = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'"))
        if edits.count >= 2 {
            let e = edits.element(boundBy: 1)
            if !e.isHittable { app.swipeUp(velocity: .slow) }
            e.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("g2p-linkedin-editor")
            let target = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
            if target.exists { replaceText(in: target, with: "5"); snap("g2q-linkedin-5-a-day") }
            let days = app.buttons.matching(NSPredicate(format: "label == 'Days'")).firstMatch
            if days.exists && days.isHittable {
                days.tap()
                Thread.sleep(forTimeInterval: 0.8)
                snap("g2r-linkedin-days-menu")
                printButtons("days menu")
                let weekdays = button(labelBeginsWith: "Weekdays")
                if weekdays.exists && weekdays.isHittable { weekdays.tap(); snap("g2s-linkedin-weekdays") }
                else { print("REVIEW: no Weekdays option") }
            }
            snap("g2t-linkedin-before-save")
            tapButton("Save Goal")
            snap("g2u-linkedin-saved")
        } else { print("REVIEW: only \(edits.count) Edit goal buttons") }
        // Coffee chats: the icons at the end of the task
        let coffee = app.buttons["Task options: Checkbox, One-Time"]
        if coffee.waitForExistence(timeout: 2) {
            if !coffee.isHittable { app.swipeDown(velocity: .slow) }
            coffee.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("g2v-coffee-options")
            printButtons("coffee options")
        }
    }

    /// Goal 2 fixes, again: LinkedIn 5 a day, step 1, saved; coffee chats -> Goal, Repeating.
    func test12_goal2_fixAgain() {
        app.launch()
        dismissTour()
        openCard("Job Hunt")
        snap("g2w-card-start")
        let edits = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'"))
        if edits.count >= 2 {
            let e = edits.element(boundBy: 1)
            if !e.isHittable { app.swipeUp(velocity: .slow) }
            e.tap()
            Thread.sleep(forTimeInterval: 0.8)
            let target = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
            if target.exists { replaceText(in: target, with: "5") }
            let step = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Auto'")).firstMatch
            if step.exists { replaceText(in: step, with: "1") }
            snap("g2x-linkedin-5-step-1")
            tapButton("Save Goal")
            snap("g2y-linkedin-saved")
        }
        let coffee = app.buttons["Task options: Checkbox, One-Time"]
        if coffee.waitForExistence(timeout: 2) {
            if !coffee.isHittable { app.swipeDown(velocity: .slow) }
            coffee.tap()
            Thread.sleep(forTimeInterval: 0.8)
            tapButton("Goal")
            Thread.sleep(forTimeInterval: 0.6)
            snap("g2z-coffee-goal-picked")
            tapButton("Repeating")
            Thread.sleep(forTimeInterval: 0.6)
            snap("g2z2-coffee-repeating-picked")
            printButtons("coffee after picks")
            let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.first { $0.isHittable && $0.frame.width > 100 }
            done?.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("g2z3-coffee-after-done")
            printButtons("coffee after done")
        }
    }

    /// Goal 2 last fixes: coffee target 3; rename "Apply to" to "Apply to jobs".
    func test13_goal2_coffeeTargetAndRename() {
        app.launch()
        dismissTour()
        openCard("Job Hunt")
        snap("g2z4-card-start")
        let target = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        if target.waitForExistence(timeout: 2) {
            target.tap()
            target.typeText("3")
            snap("g2z5-coffee-3-typed")
            tapButton("Set")
            Thread.sleep(forTimeInterval: 0.8)
            snap("g2z6-coffee-set")
        } else { print("REVIEW: no coffee target field") }
        printButtons("after coffee set")
        // Rename "Apply to": tap its name
        let name = app.staticTexts["Apply to"].firstMatch
        if name.exists && name.isHittable {
            name.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("g2z7-apply-name-tapped")
            let f = app.textFields.allElementsBoundByIndex.first { ($0.value as? String) == "Apply to" }
            if let f {
                f.tap()
                f.typeText(" jobs\n")
                snap("g2z8-apply-renamed")
            } else { print("REVIEW: no editable name field after tapping 'Apply to'") }
        }
        let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).firstMatch
        if done.exists && done.isHittable { done.tap() }
        snap("g2z9-card-end-of-goal2")
    }

    func relaunch() {
        app.terminate()
        app.launch()
        dismissTour()
    }

    /// Goal 3 exploration: where could company names go next to the count?
    func test14_goal3_explore() {
        app.launch()
        dismissTour()
        openCard("Job Hunt")
        // (1) the "+" next to +1 on Apply to jobs
        let typeAmount = app.buttons.matching(NSPredicate(format: "label == 'Type an amount'")).firstMatch
        if typeAmount.exists { typeAmount.tap(); Thread.sleep(forTimeInterval: 0.8); snap("g3a-type-amount"); printButtons("type amount") }
        relaunch()
        openCard("Job Hunt")
        // (2) the goal editor's unit menu
        let edit = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'")).firstMatch
        if edit.exists {
            edit.tap(); Thread.sleep(forTimeInterval: 0.8)
            tapButton("Goal unit: Custom")
            Thread.sleep(forTimeInterval: 0.8)
            snap("g3b-unit-menu")
            printButtons("unit menu")
        }
        relaunch()
        openCard("Job Hunt")
        // (3) long-press the task
        let name = app.staticTexts["Apply to jobs"].firstMatch
        if name.exists { name.press(forDuration: 1.2); Thread.sleep(forTimeInterval: 0.8); snap("g3c-long-press"); printButtons("long press") }
        relaunch()
        openCard("Job Hunt")
        // (4) the task options of the goal
        let opts = app.buttons.matching(NSPredicate(format: "label == 'Task options: Goal, Repeating'")).firstMatch
        if opts.exists { opts.tap(); Thread.sleep(forTimeInterval: 0.8); snap("g3d-goal-options") }
    }

    /// Help visit 1 (goal 3): how do I keep names with a count?
    func test15_goal3_help() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        app.swipeUp()
        tapButton("How to Use Tasquel")
        Thread.sleep(forTimeInterval: 1)
        snap("h1-help-0")
        printButtons("help")
        for i in 1...8 {
            app.swipeUp(velocity: .slow)
            snap("h1-help-\(i)")
        }
    }

    /// Help visit 1, cont.: the Types and Tasks tabs.
    func test16_goal3_helpTabs() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        app.swipeUp()
        tapButton("How to Use Tasquel")
        Thread.sleep(forTimeInterval: 1)
        for tab in ["Types", "Tasks", "Weeks"] {
            tapButton(tab)
            Thread.sleep(forTimeInterval: 0.8)
            snap("h1-\(tab)-0")
            for i in 1...4 { app.swipeUp(velocity: .slow); snap("h1-\(tab)-\(i)") }
            for _ in 1...5 { app.swipeDown(velocity: .fast) }
        }
    }

    /// Scrolls until the element is hittable (small swipes), up to n tries.
    func scrollTo(_ e: XCUIElement, up: Bool = true, tries: Int = 6) {
        var n = 0
        while !(e.exists && e.isHittable) && n < tries {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.7 : 0.35))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.45 : 0.6))
            start.press(forDuration: 0.05, thenDragTo: end)
            n += 1
        }
    }

    /// Goal 3: a list of companies applied to, plus +1 on the goal for each.
    func test17_goal3_listAndCount() {
        app.launch()
        dismissTour()
        openCard("Job Hunt")
        let add = app.buttons["Add task"]
        scrollTo(add)
        smartAdd("Applied: HubSpot, Canva, Zapier", shot: "g3e-applied-list")
        let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        for co in ["HubSpot", "Canva", "Zapier"] {
            let b = app.buttons["Complete \(co)"]
            scrollTo(b)
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.6) } else { print("REVIEW: can't check \(co)") }
        }
        snap("g3f-companies-checked")
        printButtons("after checking companies")
        let plus = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add 1'")).firstMatch
        scrollTo(plus, up: false)
        for _ in 1...3 { plus.tap(); Thread.sleep(forTimeInterval: 0.5) }
        snap("g3g-apply-3-of-10")
        printButtons("after +1 x3")
    }

    /// The nth "Add 1" button in the open card: 0 = Apply to jobs, 1 = coffee chats, 2 = LinkedIn.
    /// Scrolls until the element sits in the clear middle of the screen (not under the
    /// header or the bottom bar).
    func scrollToMiddle(_ e: XCUIElement, tries: Int = 8) {
        var n = 0
        while n < tries {
            guard e.exists else { return }
            let y = e.frame.midY
            if y > 200 && y < 740 && e.isHittable { return }
            let down = y <= 200   // element above: drag content down
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: down ? 0.35 : 0.7))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: down ? 0.6 : 0.45))
            start.press(forDuration: 0.05, thenDragTo: end)
            n += 1
        }
    }

    func addOne(_ index: Int, times: Int) {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add 1'")).element(boundBy: index)
        scrollToMiddle(b)
        for _ in 0..<times {
            if b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.5) } else { print("REVIEW: Add 1 #\(index) not hittable") }
        }
    }

    func hideKeyboard() {
        let kb = app.buttons.matching(NSPredicate(format: "identifier == 'keyboard.chevron.compact.down'")).firstMatch
        if kb.exists && kb.isHittable { kb.tap(); Thread.sleep(forTimeInterval: 0.8); return }
        let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.first { $0.isHittable }
        done?.tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    func addItems(_ items: [String], toList list: String) {
        let add = app.buttons["Add item to \(list)"]
        scrollTo(add)
        guard add.exists && add.isHittable else { print("REVIEW: no Add item to \(list)"); return }
        add.tap()
        let field = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Add Item'")).firstMatch
        guard field.waitForExistence(timeout: 4) else { print("REVIEW: no item field"); return }
        typeLines(items, into: field)
        hideKeyboard()
    }

    func check(_ name: String) {
        let b = app.buttons["Complete \(name)"]
        scrollToMiddle(b)
        if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.6) } else { print("REVIEW: can't check \(name)") }
    }

    /// Goal 4, Wednesday: Figma, Notion; 1 coffee chat; 5 LinkedIn; followed up with Acme.
    func test18_goal4_wednesday() {
        launch(on: "2026-12-02")
        dismissTour()
        snap("g4a-wed-launch")
        openCard("Job Hunt")
        snap("g4b-wed-card")
        addItems(["Figma", "Notion"], toList: "Applied")
        snap("g4c-wed-items-added")
        check("Figma"); check("Notion")
        snap("g4d-wed-items-checked")
        addOne(0, times: 2)
        snap("g4e-wed-apply")
        addOne(1, times: 1)
        snap("g4f-wed-coffee")
        addOne(2, times: 5)
        snap("g4g-wed-linkedin")
        check("Acme")
        snap("g4h-wed-acme")
        for _ in 1...4 { app.swipeDown(velocity: .fast) }
        snap("g4i-wed-top")
    }

    /// Goal 4: Wednesday's 2 applications on the count (the earlier taps missed), then Thursday.
    func test19_goal4_wedFixAndThursday() {
        launch(on: "2026-12-02")
        dismissTour()
        openCard("Job Hunt")
        addOne(0, times: 2)
        snap("g4j-wed-apply-5")
        app.terminate()
        launch(on: "2026-12-03")
        dismissTour()
        snap("g4k-thu-launch")
        openCard("Job Hunt")
        snap("g4l-thu-card")
        addItems(["Airtable", "Stripe"], toList: "Applied")
        check("Airtable"); check("Stripe")
        snap("g4m-thu-items")
        addOne(0, times: 2)
        snap("g4n-thu-apply")
        addOne(1, times: 1)
        addOne(2, times: 3)
        snap("g4o-thu-coffee-linkedin")
        check("Initech")
        snap("g4p-thu-initech")
        let top = app.staticTexts["Job Hunt"].firstMatch
        scrollToMiddle(top)
        snap("g4q-thu-top")
    }

    /// Goal 5, Friday: case study done, 5 messages; then read the week's tally.
    func test20_goal5_friday() {
        launch(on: "2026-12-04")
        dismissTour()
        snap("g5a-fri-launch")
        openCard("Job Hunt")
        snap("g5b-fri-card")
        check("Finish the case study")
        addOne(2, times: 5)
        let top = app.staticTexts["Job Hunt"].firstMatch
        scrollToMiddle(top)
        snap("g5c-fri-card-after")
        // a tap on Thursday's dot of the LinkedIn goal
        let thu = app.buttons["Thursday"].firstMatch
        if thu.exists && thu.isHittable { thu.tap(); Thread.sleep(forTimeInterval: 0.8); snap("g5d-thu-dot"); printButtons("thu dot") }
        relaunchOn("2026-12-04")
        // the days under the week's name
        let days = app.buttons["Week days"].firstMatch
        if days.exists { days.tap(); Thread.sleep(forTimeInterval: 1); snap("g5e-week-dropdown"); printButtons("dropdown") }
        app.swipeUp(velocity: .slow)
        snap("g5f-week-dropdown-2")
    }

    /// Goals 5-8 on Friday: the drop-down's Goals tab; what "hit" looks like (a test tap
    /// on coffee chats, then undone); target 15; the double-counted application.
    func test21_goals5to8_friday() {
        launch(on: "2026-12-04")
        dismissTour()
        // 5: the Goals tab of the drop-down
        let days = app.buttons["Week days"].firstMatch
        if days.exists { days.tap(); Thread.sleep(forTimeInterval: 1) }
        tapButton("Goals")
        Thread.sleep(forTimeInterval: 0.8)
        snap("g5g-dropdown-goals")
        days.tap()
        Thread.sleep(forTimeInterval: 0.8)
        // 6: what does a hit target look like? +1 coffee (3/3), look, then − back to 2/3
        openCard("Job Hunt")
        addOne(1, times: 1)
        snap("g6a-coffee-hit-card")
        tapButton("Close Job Hunt")
        Thread.sleep(forTimeInterval: 1)
        snap("g6b-coffee-hit-closed-card")
        openCard("Job Hunt")
        let minus = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Remove 1'")).element(boundBy: 1)
        scrollToMiddle(minus)
        if minus.isHittable { minus.tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("g6c-coffee-back-to-2")
        // 7: target 15 from now on
        let edit = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'")).firstMatch
        scrollToMiddle(edit)
        edit.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("g7a-apply-editor")
        let target = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        if target.exists { replaceText(in: target, with: "15"); snap("g7b-target-15-typed") }
        tapButton("Save Goal")
        Thread.sleep(forTimeInterval: 0.8)
        snap("g7c-target-15-saved")
        // 8: counted one twice: a slip of +1, then fix it with −
        addOne(0, times: 1)
        snap("g8a-double-counted")
        let minus0 = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Remove 1'")).element(boundBy: 0)
        scrollToMiddle(minus0)
        if minus0.isHittable { minus0.tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("g8b-fixed-with-minus")
        // 8b: same slip in the list: Stripe added twice, then remove the extra one
        addItems(["Stripe"], toList: "Applied")
        snap("g8c-stripe-twice")
        let stripes = app.staticTexts.matching(NSPredicate(format: "label == 'Stripe'"))
        print("REVIEW: Stripe rows \(stripes.count)")
        if stripes.count >= 2 {
            let extra = stripes.element(boundBy: stripes.count - 1)
            scrollToMiddle(extra)
            extra.swipeLeft()
            Thread.sleep(forTimeInterval: 0.8)
            snap("g8d-swipe-left-extra")
            printButtons("after swipe left")
        }
    }

    /// Goal 8, cont.: remove the duplicate Stripe (swiping changed the week).
    func test22_goal8_removeDuplicate() {
        launch(on: "2026-12-04")
        dismissTour()
        openCard("Job Hunt")
        let stripe = app.staticTexts.matching(NSPredicate(format: "label == 'Stripe'")).firstMatch
        scrollToMiddle(stripe)
        snap("g8e-card-with-duplicate")
        printButtons("dup card")
        // try 1: long-press the unchecked Stripe
        stripe.press(forDuration: 1.2)
        Thread.sleep(forTimeInterval: 0.8)
        snap("g8f-longpress-stripe")
        printButtons("after longpress")
        // try 2: tap its name
        relaunchOn("2026-12-04")
        openCard("Job Hunt")
        let s2 = app.staticTexts.matching(NSPredicate(format: "label == 'Stripe'")).firstMatch
        scrollToMiddle(s2)
        s2.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("g8g-tap-stripe-name")
        let f = app.textFields.allElementsBoundByIndex.first { ($0.value as? String) == "Stripe" }
        if let f {
            print("REVIEW: Stripe is editable; clearing it")
            f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 8))
            snap("g8h-stripe-cleared")
            f.typeText("\n")
            Thread.sleep(forTimeInterval: 1)
            hideKeyboard()
            snap("g8i-after-clear")
        }
        printButtons("after clear")
    }

    /// Goal 9: Monday. What happened to the week?
    func test23_goal9_monday() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        snap("g9a-mon-launch")
        printButtons("mon launch")
        app.swipeUp(velocity: .slow)
        snap("g9b-mon-launch-scrolled")
    }

    /// Goal 9, cont.: the Last Week tabs, this week's card, and last week itself.
    func test24_goal9_lastWeek() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1.5)
        for tab in ["Goals", "Done", "Left Behind"] {
            if tapButton(tab) { Thread.sleep(forTimeInterval: 0.8); snap("g9c-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))") }
        }
        let close = app.buttons.matching(NSPredicate(format: "label == 'Done' OR label == 'Close'")).allElementsBoundByIndex.first { $0.isHittable }
        close?.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("g9d-mon-main")
        openCard("Job Hunt")
        snap("g9e-mon-card")
        app.swipeUp(velocity: .slow)
        snap("g9f-mon-card-2")
        tapButton("Close all cards")
        tapButton("Previous week")
        Thread.sleep(forTimeInterval: 1.2)
        snap("g9g-last-week-view")
        openCard("Job Hunt")
        snap("g9h-last-week-card")
        app.swipeUp(velocity: .slow)
        snap("g9i-last-week-card-2")
        app.swipeUp(velocity: .slow)
        snap("g9j-last-week-card-3")
    }

    /// Goal 9 (Last Week again, from the drop-down) and goal 10 (taps to log one application).
    func test25_goal9_review_goal10_speed() {
        launch(on: "2026-12-07")
        dismissTour()
        let days = app.buttons["Week days"].firstMatch
        if days.exists { days.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("g9k-dropdown-monday")
        printButtons("dropdown monday")
        let lw = button(labelBeginsWith: "Last Week")
        if lw.exists { if !lw.isHittable { app.swipeUp(velocity: .slow) }; lw.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("g9l-lastweek-again")
        for tab in ["Goals", "Done", "Left Behind"] {
            let b = app.buttons.matching(NSPredicate(format: "label == %@", tab)).allElementsBoundByIndex.last { $0.isHittable }
            if let b { b.tap(); Thread.sleep(forTimeInterval: 0.8); snap("g9m-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))") }
            else { print("REVIEW: no tab \(tab)") }
        }
        relaunchOn("2026-12-07")
        // Goal 10: from the closed cards. Tap 1: open card. Tap 2: +1.
        snap("g10a-start")
        openCard("Job Hunt")                       // tap 1
        let plus = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add 1'")).firstMatch
        if plus.isHittable { plus.tap() }          // tap 2
        Thread.sleep(forTimeInterval: 0.6)
        snap("g10b-count-logged-2-taps")
        // The name: this week has no Applied list, so make one.
        smartAdd("Applied: Datadog", shot: "g10c-new-applied-list")   // tap 3 Add task, typing, tap 4 sparkles
        hideKeyboard()                             // tap 5
        check("Datadog")                           // tap 6
        snap("g10d-datadog-logged")
        // A second one the steady way: Add Item, type, Return, check, +1
        addItems(["Plaid"], toList: "Applied")     // tap 1 Add Item, typing, Return (2), hide keyboard (3)
        check("Plaid")                             // tap 4
        addOne(0, times: 1)                        // tap 5
        snap("g10e-plaid-logged")
    }

    /// Goal 10, cont.: names for Monday's two (both already counted): a new Applied list.
    func test26_goal10_names() {
        launch(on: "2026-12-07")
        dismissTour()
        openCard("Job Hunt")
        let add = app.buttons["Add task"]
        scrollToMiddle(add)
        smartAdd("Applied: Datadog", shot: "g10c-new-applied-list")   // Add task, typing, sparkles
        hideKeyboard()
        check("Datadog")
        snap("g10d-datadog-logged")
        addItems(["Plaid"], toList: "Applied")     // Add Item, typing, Return, hide keyboard
        snap("g10e2-plaid-typed")
        check("Plaid")
        let top = app.staticTexts["Job Hunt"].firstMatch
        scrollToMiddle(top)
        snap("g10f-monday-card")
        app.swipeUp(velocity: .slow)
        snap("g10g-monday-card-2")
    }

    /// Goal 10, cont.: one company made a checkbox, not a list. Turn it into a list instead.
    func test27_goal10_makeList() {
        launch(on: "2026-12-07")
        dismissTour()
        openCard("Job Hunt")
        let opts = app.buttons["Task options: Checkbox, Carry Over"].firstMatch
        scrollToMiddle(opts)
        // rename first: tap the name, make it "Applied"
        let name = app.staticTexts["Applied: Datadog"].firstMatch
        if name.exists && name.isHittable {
            name.tap(); Thread.sleep(forTimeInterval: 0.8)
            let f = app.textFields.allElementsBoundByIndex.first { ($0.value as? String) == "Applied: Datadog" }
            if let f {
                f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 9))   // ": Datadog"
                f.typeText("\n")
                Thread.sleep(forTimeInterval: 0.6)
            }
            hideKeyboard()
        }
        snap("g10h-renamed-applied")
        let opts2 = app.buttons["Task options: Checkbox, Carry Over"].firstMatch
        scrollToMiddle(opts2)
        opts2.tap(); Thread.sleep(forTimeInterval: 0.8)
        tapButton("List")
        Thread.sleep(forTimeInterval: 0.5)
        snap("g10i-list-picked")
        let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.first { $0.isHittable && $0.frame.width > 100 }
        done?.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("g10j-now-a-list")
        printButtons("now a list")
        addItems(["Datadog", "Plaid"], toList: "Applied")
        check("Datadog"); check("Plaid")
        snap("g10k-monday-applied")
    }

    /// Could the Applied log come back empty every week? Try Repeating, peek at next week,
    /// then put it back to Carry Over.
    func test28_appliedRepeating() {
        launch(on: "2026-12-07")
        dismissTour()
        snap("g11a-monday-main-closed")
        openCard("Job Hunt")
        let opts = app.buttons.matching(NSPredicate(format: "label == 'Task options: List, Carry Over'")).element(boundBy: 1)
        scrollToMiddle(opts)
        opts.tap(); Thread.sleep(forTimeInterval: 0.8)
        tapButton("Repeating")
        Thread.sleep(forTimeInterval: 0.5)
        snap("g11b-applied-repeating-picked")
        let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.first { $0.isHittable && $0.frame.width > 100 }
        done?.tap()
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        let applied = app.staticTexts["Applied"].firstMatch
        scrollToMiddle(applied)
        snap("g11c-next-week-applied")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1.2)
        let opts2 = app.buttons.matching(NSPredicate(format: "label == 'Task options: List, Repeating'")).firstMatch
        scrollToMiddle(opts2)
        if opts2.exists && opts2.isHittable {
            opts2.tap(); Thread.sleep(forTimeInterval: 0.8)
            tapButton("Carry Over")
            let d2 = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.first { $0.isHittable && $0.frame.width > 100 }
            d2?.tap()
            Thread.sleep(forTimeInterval: 0.8)
        } else { print("REVIEW: couldn't find Applied's options to put back") }
        snap("g11d-applied-back-to-carry-over")
        printButtons("end")
    }

    func relaunchOn(_ day: String) {
        app.terminate()
        launch(on: day)
        dismissTour()
    }

}
