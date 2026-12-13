import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-jordan-1212"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    /// The launch arguments, with the app's clock on `day` (yyyy-MM-dd).
    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-demoToday", day]
    }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = Self.arguments(on: "2026-12-16")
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
        print("STUDY: no hittable button '\(label)'")
        return false
    }

    /// The last hittable button with this label (sheets sit on top, so later matches win).
    func hittableButton(_ label: String) -> XCUIElement? {
        let all = app.buttons.matching(identifier: label).allElementsBoundByIndex
        for b in all.reversed() where b.exists && b.isHittable { return b }
        let byLabel = app.buttons.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex
        for b in byLabel.reversed() where b.exists && b.isHittable { return b }
        return nil
    }

    /// Taps at an element's centre, for one that's on screen but not "hittable".
    func tapCenter(_ e: XCUIElement) {
        e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
        // Skim the tour: look at a couple of pages, then leave it.
        for i in 1...3 {
            if let next = hittableButton("Next") ?? hittableButton("Continue") {
                next.tap(); snap("00-tour-\(i)")
            }
        }
        dismissTour()
        snap("00b-main")
    }

    /// First button whose label contains any of these words (case-insensitive), hittable.
    func buttonContaining(_ words: [String]) -> XCUIElement? {
        for w in words {
            let q = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", w)).allElementsBoundByIndex
            for b in q.reversed() where b.exists && b.isHittable { return b }
        }
        return nil
    }

    func test01_categories() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1.0)
        snap("01a-edit-mode")
        for (i, name) in ["Family", "House"].enumerated() {
            let add = app.buttons["Add Category"].firstMatch
            guard add.waitForExistence(timeout: 3) else { print("STUDY: no Add Category"); return }
            if add.isHittable { add.tap() } else { tapCenter(add) }
            snap("01b-add-category-\(i)")
            let field = app.textFields.firstMatch
            if field.waitForExistence(timeout: 3) {
                if !(field.value as? String ?? "").isEmpty { }
                field.tap()
                field.typeText(name)
                snap("01c-typed-\(name)")
                app.typeText("\n")
                Thread.sleep(forTimeInterval: 1.0)
                snap("01d-after-return-\(name)")
            } else {
                print("STUDY: no text field after Add Category")
            }
        }
    }

    func printButtons(_ tag: String) {
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.isHittable {
            print("STUDY: [\(tag)] button '\(b.label)' id='\(b.identifier)'")
        }
    }

    func test01b_createCategories() {
        app.launch()
        dismissTour()
        for name in ["Family", "House"] {
            if !app.buttons["Add Category"].exists { tapButton("Edit"); Thread.sleep(forTimeInterval: 1.0) }
            let add = app.buttons["Add Category"].firstMatch
            guard add.waitForExistence(timeout: 3) else { print("STUDY: no Add Category"); return }
            tapCenter(add)
            let create = app.buttons["Create New Category"].firstMatch
            guard create.waitForExistence(timeout: 3) else { print("STUDY: no Create New"); return }
            create.tap()
            snap("01e-create-\(name)")
            printButtons("create")
            let field = app.textFields.firstMatch
            if field.waitForExistence(timeout: 3) {
                field.tap()
                field.typeText(name)
                snap("01f-create-typed-\(name)")
                if let save = hittableButton("Save") ?? hittableButton("Add") ?? hittableButton("Done") ?? hittableButton("Create") {
                    print("STUDY: tapping \(save.label)")
                    save.tap()
                }
                Thread.sleep(forTimeInterval: 1.0)
                snap("01g-after-save-\(name)")
                // close the Add Category sheet if still up
                if let done = hittableButton("Done") { done.tap(); Thread.sleep(forTimeInterval: 0.8) }
            } else {
                print("STUDY: no text field on create screen")
                return
            }
        }
        if let done = hittableButton("Done Editing") { done.tap() }
        snap("01h-board-with-new-cards")
    }

    func openCard(_ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if card.waitForExistence(timeout: 3) { if card.isHittable { card.tap() } else { tapCenter(card) } }
        else { print("STUDY: no card \(name)") }
        Thread.sleep(forTimeInterval: 1.0)
    }

    func test01c_openErrands() {
        app.launch()
        dismissTour()
        openCard("Errands")
        snap("01i-errands-open")
        printButtons("errands")
        if let add = buttonContaining(["Add Task"]) {
            add.tap()
            snap("01j-add-task")
            printButtons("addtask")
        }
    }

    func test01d_groceryList() {
        app.launch()
        dismissTour()
        openCard("Errands")
        if let add = buttonContaining(["Add task"]) { add.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        if let opt = buttonContaining(["New task options"]) {
            opt.tap()
            snap("01k-new-task-options")
            printButtons("options")
            if let list = buttonContaining(["List"]) {
                print("STUDY: tapping \(list.label)")
                list.tap()
                Thread.sleep(forTimeInterval: 0.6)
                snap("01l-list-chosen")
                printButtons("listchosen")
            }
        }
        let field = app.textFields["Add task"].firstMatch
        if field.waitForExistence(timeout: 2) {
            if !field.hasFocus { field.tap() }
            field.typeText("Saturday groceries")
            snap("01m-typed-list-name")
            app.typeText("\n")
            Thread.sleep(forTimeInterval: 1.0)
            snap("01n-after-return")
            printButtons("afterlist")
        }
    }

    func test01e_lookAtGroceries() {
        app.launch()
        dismissTour()
        openCard("Errands")
        snap("01o-errands-now")
        printButtons("errands")
        if let opt = buttonContaining(["Task options: "]) {
            opt.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("01p-task-options-menu")
            printButtons("taskoptions")
        }
    }

    /// Types a task into an open card's Add Task field and presses Return, then waits for Smart Add.
    func addTask(_ text: String, shot: String) {
        let field = app.textFields["Add task"].firstMatch
        if !field.exists || !field.hasFocus {
            if let add = buttonContaining(["Add task"]) { add.tap() } else if field.exists { field.tap() }
        }
        guard field.waitForExistence(timeout: 3) else { print("STUDY: no Add task field"); return }
        field.typeText(text)
        app.typeText("\n")
        Thread.sleep(forTimeInterval: 3.5)
        snap(shot)
    }

    func closeKeyboard() {
        if let d = hittableButton("Done"), d.identifier == "keyboard.chevron.compact.down" { d.tap() }
        else if app.keyboards.count > 0 { app.typeText("\n") }
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Opens each task's options menu in the open card, snaps it, and closes it with Done.
    func snapAllTaskOptions(_ prefix: String) {
        let count = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).count
        for k in 0..<count {
            let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).element(boundBy: k)
            guard b.exists else { continue }
            print("STUDY: \(prefix)-\(k) \(b.label)")
            if b.isHittable { b.tap() } else { tapCenter(b) }
            Thread.sleep(forTimeInterval: 0.8)
            snap("\(prefix)-\(k)")
            if let d = hittableButton("Done") { d.tap() }
            Thread.sleep(forTimeInterval: 0.6)
        }
    }

    func test02_houseRhythm() {
        app.launch()
        dismissTour()
        // Groceries: make it a list that repeats every week.
        openCard("Errands")
        if let opt = buttonContaining(["Task options: "]) {
            opt.tap(); Thread.sleep(forTimeInterval: 0.8)
            tapButton("List"); Thread.sleep(forTimeInterval: 0.4)
            tapButton("Repeating"); Thread.sleep(forTimeInterval: 0.4)
            snap("02a-groceries-list-repeating-menu")
            tapButton("Done"); Thread.sleep(forTimeInterval: 0.8)
        }
        snap("02b-groceries-after")
        tapButton("Close Errands")
        Thread.sleep(forTimeInterval: 0.8)
        // House rhythm, said the way I'd say it to Siri.
        openCard("House")
        addTask("Put the trash out every Tuesday night", shot: "02c-trash-typed")
        addTask("Recycling every other Tuesday starting December 22", shot: "02d-recycling-typed")
        closeKeyboard()
        snap("02e-house-card")
        snapAllTaskOptions("02f-house-options")
        tapButton("Close House")
        Thread.sleep(forTimeInterval: 0.8)
        openCard("Family")
        addTask("Ava piano every Thursday at 4:30pm", shot: "02g-piano-typed")
        addTask("Leo swim Monday and Wednesday at 5pm", shot: "02h-swim-typed")
        addTask("Kids allowance every 2 weeks on Friday starting December 18", shot: "02i-allowance-typed")
        closeKeyboard()
        snap("02j-family-card")
        snapAllTaskOptions("02k-family-options")
    }

    func test02b_peekNextWeeks() {
        app.launch()
        dismissTour()
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.2)
        snap("02l-next-week-board")
        openCard("House")
        snap("02m-next-week-house")
        snapAllTaskOptions("02n-next-week-house-options")
        tapButton("Close House"); Thread.sleep(forTimeInterval: 0.8)
        openCard("Family")
        snap("02o-next-week-family")
        tapButton("Close Family"); Thread.sleep(forTimeInterval: 0.8)
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.2)
        snap("02p-week-dec28-board")
        openCard("House")
        snap("02q-week-dec28-house")
        tapButton("Close House"); Thread.sleep(forTimeInterval: 0.8)
        openCard("Family")
        snap("02r-week-dec28-family")
        tapButton("Close Family"); Thread.sleep(forTimeInterval: 0.8)
        tapButton("This Week"); Thread.sleep(forTimeInterval: 1.2)
        snap("02s-back-this-week")
    }

    func test03_groceriesAndSettings() {
        app.launch()
        dismissTour()
        openCard("Errands")
        snap("03a-errands")
        if let addItem = buttonContaining(["Add Item", "Add item"]) {
            addItem.tap()
            Thread.sleep(forTimeInterval: 0.6)
            snap("03b-add-item-field")
            let f = app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
            let target = f.exists ? f : app.textFields.element(boundBy: 0)
            typeLines(["milk", "eggs", "bread", "apples", "coffee", "birthday candles"], into: target)
            snap("03c-items-typed")
            closeKeyboard()
            snap("03d-grocery-list")
        } else { printButtons("noadditem") }
        tapButton("Close Errands"); Thread.sleep(forTimeInterval: 0.8)
        // Goal 4: reminders an hour ahead
        tapButton("Settings"); Thread.sleep(forTimeInterval: 1.0)
        snap("04a-settings")
        printButtons("settings")
        app.swipeUp(); Thread.sleep(forTimeInterval: 0.6)
        snap("04b-settings-scrolled")
        printButtons("settings2")
    }

    func dumpTexts(_ tag: String) {
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && !t.label.isEmpty {
            print("STUDY: [\(tag)] text '\(t.label)'")
        }
    }

    func test04_groceriesAndReminders() {
        app.launch()
        dismissTour()
        openCard("Errands")
        if let exp = buttonContaining(["Expand list"]) { exp.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("03e-list-expanded")
        if let addItem = buttonContaining(["Add Item", "Add item"]) {
            addItem.tap()
            Thread.sleep(forTimeInterval: 0.6)
            snap("03f-add-item-field")
            let f = app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
            print("STUDY: focused field exists \(f.exists) id=\(f.identifier) ph=\(f.placeholderValue ?? "")")
            let target = f.exists ? f : app.textFields.element(boundBy: 0)
            typeLines(["milk", "eggs", "bread", "apples", "coffee", "birthday candles"], into: target)
            snap("03g-items-typed")
            closeKeyboard()
            snap("03h-grocery-list")
        } else { printButtons("noadditem2") }
        tapButton("Close Errands"); Thread.sleep(forTimeInterval: 0.8)
        snap("03i-board")
        // Goal 4
        tapButton("Settings"); Thread.sleep(forTimeInterval: 1.0)
        app.swipeUp(); Thread.sleep(forTimeInterval: 0.6)
        if let remind = buttonContaining(["Remind, "]) {
            remind.tap(); Thread.sleep(forTimeInterval: 0.8)
            snap("04c-remind-menu")
            printButtons("remindmenu")
            if let same = buttonContaining(["1 Day Before"]) { same.tap() } else { app.swipeDown() }
            Thread.sleep(forTimeInterval: 0.6)
        }
        if let about = buttonContaining(["About Reminders"]) {
            about.tap(); Thread.sleep(forTimeInterval: 1.0)
            snap("04d-about-reminders")
            dumpTexts("aboutreminders")
            app.swipeUp(); Thread.sleep(forTimeInterval: 0.6)
            snap("04e-about-reminders-2")
            dumpTexts("aboutreminders2")
            printButtons("about")
            if let d = hittableButton("Done") { d.tap() } else if let c = hittableButton("Close") { c.tap() }
            Thread.sleep(forTimeInterval: 0.8)
        }
        app.swipeUp(); app.swipeUp(); Thread.sleep(forTimeInterval: 0.6)
        snap("04f-settings-bottom")
        printButtons("settingsbottom")
    }

    func taskOptions(containing words: String) -> XCUIElement? {
        let q = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).allElementsBoundByIndex
        return q.first { $0.label.contains(words) }
    }

    func test05_hourAheadAlerts() {
        app.launch()
        dismissTour()
        openCard("Family")
        snap("04g-family")
        // piano is the Checkbox, Repeating one
        if let piano = taskOptions(containing: "Checkbox, Repeating") {
            if piano.isHittable { piano.tap() } else { tapCenter(piano) }
            Thread.sleep(forTimeInterval: 0.8)
            if let time = buttonContaining(["4:30"]) {
                time.tap(); Thread.sleep(forTimeInterval: 0.8)
                snap("04h-piano-time-editor")
                printButtons("pianotime")
                dumpTexts("pianotime")
            } else { printButtons("nopianotime") }
        }
    }

    func setHourAhead(optionsWith: String, time: String, tag: String) {
        guard let opt = taskOptions(containing: optionsWith) else { print("STUDY: no options \(optionsWith)"); return }
        if opt.isHittable { opt.tap() } else { tapCenter(opt) }
        Thread.sleep(forTimeInterval: 0.8)
        guard let t = buttonContaining([time]) else { print("STUDY: no time \(time)"); return }
        t.tap(); Thread.sleep(forTimeInterval: 0.8)
        guard let alert = buttonContaining(["Alert, "]) else { print("STUDY: no alert button"); return }
        alert.tap(); Thread.sleep(forTimeInterval: 0.8)
        snap("\(tag)-alert-menu")
        printButtons("\(tag)-alertmenu")
        if let hour = buttonContaining(["1 hour", "1 Hour", "Hour Before", "hour before"]) {
            print("STUDY: picking \(hour.label)")
            hour.tap(); Thread.sleep(forTimeInterval: 0.6)
        }
        snap("\(tag)-alert-picked")
        tapButton("Set"); Thread.sleep(forTimeInterval: 0.8)
        snap("\(tag)-after-set")
        if let d = hittableButton("Done") { d.tap() }
        Thread.sleep(forTimeInterval: 0.6)
    }

    func test05b_setHourAhead() {
        app.launch()
        dismissTour()
        openCard("Family")
        setHourAhead(optionsWith: "Checkbox, Repeating", time: "4:30", tag: "04i-piano")
        setHourAhead(optionsWith: "Goal, Repeating", time: "5:00", tag: "04j-swim")
        snap("04k-family-after-alerts")
    }

    func test06_saturdayShop() {
        launch(on: "2026-12-19")
        dismissTour()
        snap("05a-saturday-board")
        printButtons("satboard")
        openCard("Errands")
        if let exp = buttonContaining(["Expand list"]) { exp.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("05b-errands-saturday")
        for item in ["milk", "eggs", "bread", "apples", "birthday candles"] {
            let b = app.buttons["Complete \(item)"].firstMatch
            if b.waitForExistence(timeout: 2) {
                if b.isHittable { b.tap() } else { tapCenter(b) }
                Thread.sleep(forTimeInterval: 0.8)
            } else { print("STUDY: no Complete \(item)") }
        }
        snap("05c-ticked-but-coffee")
        printButtons("afterticks")
        tapButton("Close Errands"); Thread.sleep(forTimeInterval: 0.8)
        openCard("Family")
        snap("05d-family-saturday")
        printButtons("famsat")
        let mon = app.buttons["Monday"].firstMatch
        if mon.waitForExistence(timeout: 2) {
            print("STUDY: Monday dot value=\(mon.value ?? "")")
            if mon.isHittable { mon.tap() } else { tapCenter(mon) }
            Thread.sleep(forTimeInterval: 0.8)
            snap("05e-swim-monday-tapped")
            print("STUDY: Monday dot after value=\(app.buttons["Monday"].firstMatch.value ?? "")")
        }
        let wed = app.buttons["Wednesday"].firstMatch
        if wed.exists { print("STUDY: Wednesday dot value=\(wed.value ?? "")") }
        tapButton("Close Family"); Thread.sleep(forTimeInterval: 0.8)
        openCard("House")
        snap("05f-house-saturday")
        printButtons("housesat")
    }

    func test06b_swimMondayAndAllowance() {
        launch(on: "2026-12-19")
        dismissTour()
        openCard("Family")
        let mon = app.otherElements["Monday"].firstMatch
        if mon.waitForExistence(timeout: 2) {
            tapCenter(mon); Thread.sleep(forTimeInterval: 0.8)
            snap("05g-swim-monday-tap")
            print("STUDY: Monday after tap value=\(app.otherElements["Monday"].firstMatch.value ?? "") / btn \(app.buttons["Monday"].exists)")
            mon.press(forDuration: 1.2); Thread.sleep(forTimeInterval: 0.8)
            snap("05h-swim-monday-hold")
            printButtons("monhold")
            if let c = hittableButton("Cancel") { c.tap(); Thread.sleep(forTimeInterval: 0.5) }
        }
        if let eg = buttonContaining(["Edit goal"]) {
            eg.tap(); Thread.sleep(forTimeInterval: 0.8)
            snap("05i-swim-edit-goal")
            printButtons("editgoal")
            dumpTexts("editgoal")
            if let c = hittableButton("Cancel") { c.tap() } else if let d = hittableButton("Done") { d.tap() }
            Thread.sleep(forTimeInterval: 0.6)
        }
        if let opt = taskOptions(containing: "Checkbox, Carry Over") {
            if opt.isHittable { opt.tap() } else { tapCenter(opt) }
            Thread.sleep(forTimeInterval: 0.8)
            snap("05j-allowance-options-saturday")
            if let d = hittableButton("Done") { d.tap() }
            Thread.sleep(forTimeInterval: 0.6)
        }
        if let cd = buttonContaining(["Change date of Kids allowance"]) {
            cd.tap(); Thread.sleep(forTimeInterval: 0.8)
            snap("05k-allowance-change-date")
            printButtons("allowdate")
            if let c = hittableButton("Cancel") { c.tap() } else { app.swipeDown() }
            Thread.sleep(forTimeInterval: 0.6)
        }
        snap("05l-family-end")
    }

    func test07_skipPiano() {
        launch(on: "2026-12-19")
        dismissTour()
        openCard("Family")
        let allow = app.buttons["Complete Kids allowance starting December 18"].firstMatch
        if allow.waitForExistence(timeout: 2) { allow.tap(); Thread.sleep(forTimeInterval: 1.0) }
        snap("05m-allowance-ticked")
        printButtons("allowticked")
        tapButton("Close Family"); Thread.sleep(forTimeInterval: 0.8)
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.2)
        openCard("Family")
        snap("06a-dec21-family")
        let piano = app.staticTexts["Ava piano"].firstMatch
        if piano.waitForExistence(timeout: 2) {
            piano.swipeLeft(); Thread.sleep(forTimeInterval: 0.8)
            snap("06b-piano-swiped")
            printButtons("pianoswipe")
            if let skip = buttonContaining(["Skip"]) {
                print("STUDY: tapping \(skip.label)")
                skip.tap(); Thread.sleep(forTimeInterval: 1.0)
                snap("06c-piano-skip-tapped")
                printButtons("afterskip")
                dumpTexts("afterskip")
            }
        }
    }

    func ensureCardOpen(_ name: String) {
        if !app.buttons["Close \(name)"].exists { openCard(name) }
    }

    func test07b_skipNYEAndTrash() {
        launch(on: "2026-12-19")
        dismissTour()
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.2)
        ensureCardOpen("Family")
        if let cd = buttonContaining(["Change date of Kids allowance"]) {
            cd.tap(); Thread.sleep(forTimeInterval: 0.8)
            snap("06d-dec21-allowance-date")
            dumpTexts("allowdate21")
            if let c = hittableButton("Cancel") { c.tap() }
            Thread.sleep(forTimeInterval: 0.6)
        }
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.2)
        ensureCardOpen("Family")
        snap("06e-dec28-family-before")
        let piano = app.staticTexts["Ava piano"].firstMatch
        if piano.waitForExistence(timeout: 2) {
            piano.swipeLeft(); Thread.sleep(forTimeInterval: 0.8)
            if let skip = buttonContaining(["Skip Ava piano"]) { skip.tap(); Thread.sleep(forTimeInterval: 1.0) }
            snap("06f-dec28-piano-skipped")
        }
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.2)
        ensureCardOpen("Family")
        snap("06g-jan4-family")
        dumpTexts("jan4")
        // back to the week of Dec 21 for trash night
        tapButton("Previous week"); Thread.sleep(forTimeInterval: 1.0)
        tapButton("Previous week"); Thread.sleep(forTimeInterval: 1.2)
        snap("06h-dec21-board")
        if app.buttons["Close Family"].exists { tapButton("Close Family"); Thread.sleep(forTimeInterval: 0.8) }
        ensureCardOpen("House")
        snap("06i-dec21-house")
        let trash = app.staticTexts["Put the trash out"].firstMatch
        if trash.waitForExistence(timeout: 2) {
            trash.swipeLeft(); Thread.sleep(forTimeInterval: 0.8)
            snap("06j-trash-swiped")
            if let del = buttonContaining(["Delete Put the trash out"]) {
                del.tap(); Thread.sleep(forTimeInterval: 1.0)
                snap("06k-trash-deleted")
                printButtons("afterdelete")
                dumpTexts("afterdelete")
            }
        }
    }

    func test07c_getTrashBackAndIcon() {
        launch(on: "2026-12-19")
        dismissTour()
        snap("06l-relaunch-board")
        print("STUDY: undo visible after relaunch: \(app.buttons["Undo delete"].exists)")
        // look for it with search
        tapButton("Search Tasks"); Thread.sleep(forTimeInterval: 0.8)
        let sf = app.searchFields.firstMatch.exists ? app.searchFields.firstMatch : app.textFields.firstMatch
        if sf.waitForExistence(timeout: 2) { if !sf.hasFocus { sf.tap() }; sf.typeText("trash"); Thread.sleep(forTimeInterval: 1.0) }
        snap("06m-search-trash")
        dumpTexts("searchtrash")
        if let c = hittableButton("Cancel") ?? hittableButton("Close") ?? hittableButton("Done") { c.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        // is it gone from later weeks too?
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.0)
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.2)
        ensureCardOpen("House")
        snap("06n-dec28-house-after-delete")
        tapButton("Previous week"); Thread.sleep(forTimeInterval: 1.2)
        ensureCardOpen("House")
        // put it back the way I made it, then swipe it away again and use Undo right away
        let field = app.textFields["Add task"].firstMatch
        if let add = buttonContaining(["Add task"]) { add.tap() }
        if field.waitForExistence(timeout: 2) {
            field.typeText("Put the trash out every Tuesday night"); app.typeText("\n")
            Thread.sleep(forTimeInterval: 3.5)
        }
        closeKeyboard()
        snap("06o-trash-readded")
        let trash = app.staticTexts["Put the trash out"].firstMatch
        if trash.waitForExistence(timeout: 2) {
            trash.swipeLeft(); Thread.sleep(forTimeInterval: 0.6)
            if let del = buttonContaining(["Delete Put the trash out"]) {
                del.tap(); Thread.sleep(forTimeInterval: 0.5)
                snap("06p-trash-deleted-again")
                let undo = app.buttons["Undo delete"].firstMatch
                if undo.exists { if undo.isHittable { undo.tap() } else { tapCenter(undo) } }
                else { print("STUDY: Undo gone before tap") }
                Thread.sleep(forTimeInterval: 1.0)
                snap("06q-trash-undone")
            }
        }
        if let opt = taskOptions(containing: "Repeating") {
            if opt.isHittable { opt.tap() } else { tapCenter(opt) }
            Thread.sleep(forTimeInterval: 0.8)
            snap("06r-trash-options-after-undo")
            if let d = hittableButton("Done") { d.tap() }
            Thread.sleep(forTimeInterval: 0.6)
        }
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.2)
        ensureCardOpen("House")
        snap("06s-dec28-house-after-undo")
        tapButton("Back to This Week"); Thread.sleep(forTimeInterval: 1.0)
        // Goal 7: the home screen picture
        tapButton("Settings"); Thread.sleep(forTimeInterval: 1.0)
        snap("07a-settings-icons")
        let retro = app.buttons["App Icon Retro"].firstMatch
        if retro.waitForExistence(timeout: 2) {
            retro.tap(); Thread.sleep(forTimeInterval: 1.5)
            snap("07b-icon-retro-tapped")
            allowSystemAlert("OK")
            Thread.sleep(forTimeInterval: 1.0)
            snap("07c-icon-after-ok")
        }
    }

    func test07d_trashBackAndIcon() {
        launch(on: "2026-12-19")
        dismissTour()
        tapButton("Search Tasks"); Thread.sleep(forTimeInterval: 0.8)
        let sf = app.textFields["Search field"].firstMatch
        if sf.waitForExistence(timeout: 2) { if !sf.hasFocus { sf.tap() }; sf.typeText("trash"); Thread.sleep(forTimeInterval: 1.0) }
        if let go = hittableButton("Go") ?? buttonContaining(["Go"]) { go.tap(); Thread.sleep(forTimeInterval: 1.5) }
        else { app.buttons["Search result Put the trash out"].firstMatch.tap(); Thread.sleep(forTimeInterval: 1.5) }
        snap("06t-search-go")
        if app.buttons["Close Search"].exists { tapButton("Close Search"); Thread.sleep(forTimeInterval: 0.8) }
        ensureCardOpen("House")
        snap("06u-dec28-house")
        tapButton("Previous week"); Thread.sleep(forTimeInterval: 1.2)
        ensureCardOpen("House")
        snap("06v-dec21-house")
        // get Tuesday Dec 22's trash night back: type it again the way I did before
        if let add = buttonContaining(["Add task"]) { add.tap() }
        let field = app.textFields["Add task"].firstMatch
        if field.waitForExistence(timeout: 2) {
            field.typeText("Put the trash out every Tuesday night"); app.typeText("\n")
            Thread.sleep(forTimeInterval: 3.5)
        }
        snap("06w-trash-retyped")
        closeKeyboard()
        snap("06x-dec21-house-after-retype")
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.2)
        ensureCardOpen("House")
        snap("06y-dec28-house-after-retype")
        dumpTexts("dec28house")
        tapButton("Back to This Week"); Thread.sleep(forTimeInterval: 1.0)
        // Goal 7: the home screen picture
        tapButton("Settings"); Thread.sleep(forTimeInterval: 1.0)
        snap("07a-settings-icons")
        let retro = app.buttons["App Icon Retro"].firstMatch
        if retro.waitForExistence(timeout: 2) {
            retro.tap(); Thread.sleep(forTimeInterval: 1.5)
            snap("07b-icon-retro-tapped")
            allowSystemAlert("OK")
            Thread.sleep(forTimeInterval: 1.0)
            snap("07c-icon-after-ok")
        }
    }

    func test08_monday28() {
        launch(on: "2026-12-28")
        Thread.sleep(forTimeInterval: 1.5)
        snap("08a-dec28-launch")
        printButtons("launch28")
        dumpTexts("launch28")
        dismissTour()
        Thread.sleep(forTimeInterval: 1.0)
        snap("08b-dec28-board")
        ensureCardOpen("Family")
        snap("08c-dec28-family")
        dumpTexts("family28")
        printButtons("family28")
        tapButton("Close Family"); Thread.sleep(forTimeInterval: 0.8)
        ensureCardOpen("House")
        snap("08d-dec28-house")
        dumpTexts("house28")
        if let cd = buttonContaining(["Change date of Recycling"]) {
            cd.tap(); Thread.sleep(forTimeInterval: 0.8)
            snap("08e-recycling-date")
            dumpTexts("recycdate")
            if let c = hittableButton("Cancel") { c.tap() }
            Thread.sleep(forTimeInterval: 0.6)
        }
        tapButton("Close House"); Thread.sleep(forTimeInterval: 0.8)
        // Goal 9: batteries, counting taps from the board
        var taps = 0
        openCard("Errands"); taps += 1
        snap("08f-dec28-errands")
        dumpTexts("errands28")
        if let exp = buttonContaining(["Expand list"]) { exp.tap(); taps += 1; Thread.sleep(forTimeInterval: 0.8) }
        if let addItem = buttonContaining(["Add item to", "Add Item"]) {
            addItem.tap(); taps += 1
            Thread.sleep(forTimeInterval: 0.5)
            let f = app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
            f.typeText("batteries"); f.typeText("\n"); taps += 1
            Thread.sleep(forTimeInterval: 0.8)
            closeKeyboard(); taps += 1
        }
        print("STUDY: batteries taps = \(taps)")
        snap("09a-batteries-added")
    }

    func test08b_monday28Cards() {
        launch(on: "2026-12-28")
        Thread.sleep(forTimeInterval: 1.5)
        snap("08g-dec28-relaunch")
        for tab in ["Done", "Goals", "Left Behind"] {
            if let b = hittableButton(tab) { b.tap(); Thread.sleep(forTimeInterval: 0.8); snap("08h-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))"); dumpTexts("lw-\(tab)") }
        }
        if let c = app.buttons["Close"].firstMatch as XCUIElement?, c.exists { c.tap(); Thread.sleep(forTimeInterval: 1.0) }
        dismissTour()
        snap("08i-dec28-board")
        ensureCardOpen("Family")
        snap("08j-dec28-family")
        dumpTexts("family28")
        tapButton("Close Family"); Thread.sleep(forTimeInterval: 0.8)
        ensureCardOpen("House")
        snap("08k-dec28-house")
        dumpTexts("house28")
        if let cd = buttonContaining(["Change date of Recycling"]) {
            cd.tap(); Thread.sleep(forTimeInterval: 0.8)
            snap("08l-recycling-date")
            dumpTexts("recycdate")
            if let c = hittableButton("Cancel") { c.tap() }
            Thread.sleep(forTimeInterval: 0.6)
        }
        tapButton("Close House"); Thread.sleep(forTimeInterval: 0.8)
        // Goal 9: batteries, counting taps from the board
        var taps = 0
        openCard("Errands"); taps += 1
        snap("08m-dec28-errands")
        dumpTexts("errands28")
        if let exp = buttonContaining(["Expand list"]) { exp.tap(); taps += 1; Thread.sleep(forTimeInterval: 0.8) }
        snap("08n-dec28-errands-expanded")
        if let addItem = buttonContaining(["Add item to", "Add Item"]) {
            addItem.tap(); taps += 1
            Thread.sleep(forTimeInterval: 0.5)
            let f = app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
            f.typeText("batteries"); f.typeText("\n"); taps += 1
            Thread.sleep(forTimeInterval: 0.8)
            closeKeyboard(); taps += 1
        }
        print("STUDY: batteries taps = \(taps)")
        snap("09a-batteries-added")
    }

    func test08c_tidyDec28() {
        launch(on: "2026-12-28")
        dismissTour()
        ensureCardOpen("House")
        // the late Dec 22 recycling: I did put it out, so tick it
        let late = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Complete Recycling starting December 22", "late")).firstMatch
        if late.waitForExistence(timeout: 2) {
            var n = 0
            while late.frame.midY > app.windows.firstMatch.frame.height * 0.7 && n < 4 {
                app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.6); n += 1
            }
            snap("08o0-scrolled")
            if late.isHittable { late.tap() } else { tapCenter(late) }
            Thread.sleep(forTimeInterval: 1.2)
        } else { print("STUDY: no late recycling") }
        snap("08o-dec28-house-late-ticked")
        dumpTexts("houseticked")
        for b in app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Recycling")).allElementsBoundByIndex {
            print("STUDY: recyc btn '\(b.label)' value='\(b.value ?? "")'")
        }
        tapButton("Close House"); Thread.sleep(forTimeInterval: 0.8)
        // a fresh grocery list for Saturday? look for a way to clear the checks
        ensureCardOpen("Errands")
        let title = app.staticTexts["Saturday groceries"].firstMatch
        if title.waitForExistence(timeout: 2) {
            title.press(forDuration: 1.2); Thread.sleep(forTimeInterval: 0.8)
            snap("08p-groceries-hold")
            printButtons("grochold")
            if let c = hittableButton("Cancel") { c.tap() } else { app.tap() }
            Thread.sleep(forTimeInterval: 0.6)
        }
        if let opt = taskOptions(containing: "List, Repeating") {
            opt.tap(); Thread.sleep(forTimeInterval: 0.8)
            snap("08q-groceries-options")
            dumpTexts("grocopts")
            if let d = hittableButton("Done") { d.tap() }
        }
    }

    func dumpCard(_ tag: String) {
        for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ OR label BEGINSWITH %@", "Complete ", "Mark ")).allElementsBoundByIndex {
            print("STUDY: [\(tag)] '\(b.label)' value='\(b.value ?? "")'")
        }
        for o in app.otherElements.matching(NSPredicate(format: "label CONTAINS %@", "progress")).allElementsBoundByIndex {
            print("STUDY: [\(tag)] '\(o.label)' value='\(o.value ?? "")'")
        }
    }

    func test10_jan14() {
        launch(on: "2027-01-14")
        Thread.sleep(forTimeInterval: 1.5)
        snap("10a-jan14-launch")
        dumpTexts("launch14")
        for tab in ["Done", "Goals", "Carried", "Left"] {
            let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", tab)).allElementsBoundByIndex.last
            if let b = b, b.exists, b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.8); snap("10b-lastweek-\(tab)"); dumpTexts("lw-\(tab)") }
        }
        let close = app.buttons["Close"].firstMatch
        if close.exists { close.tap(); Thread.sleep(forTimeInterval: 1.0) }
        dismissTour()
        snap("10c-jan14-board")
        for name in ["Family", "House", "Errands"] {
            ensureCardOpen(name)
            snap("10d-jan14-\(name)")
            dumpCard(name)
            app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.6)
            snap("10e-jan14-\(name)-scrolled")
            if app.buttons["Close \(name)"].exists { let c = app.buttons["Close \(name)"]; if c.isHittable { c.tap() } else { app.swipeDown(velocity: .slow); Thread.sleep(forTimeInterval: 0.5); if c.isHittable { c.tap() } } }
            Thread.sleep(forTimeInterval: 0.8)
        }
    }

    func test10b_lastLook() {
        launch(on: "2027-01-14")
        dismissTour()
        ensureCardOpen("Errands")
        let t = app.staticTexts["Saturday groceries"].firstMatch
        if t.waitForExistence(timeout: 2) {
            t.swipeLeft(); Thread.sleep(forTimeInterval: 0.8)
            snap("10f-groceries-swiped")
            printButtons("grocswipe")
            t.swipeRight(); Thread.sleep(forTimeInterval: 0.6)
            snap("10g-groceries-swiped-right")
        }
        tapButton("Close Errands"); Thread.sleep(forTimeInterval: 0.8)
        ensureCardOpen("Family")
        let dup = app.staticTexts.matching(NSPredicate(format: "label == %@", "Kids allowance starting December 18")).firstMatch
        if dup.waitForExistence(timeout: 2) {
            dup.swipeLeft(); Thread.sleep(forTimeInterval: 0.8)
            snap("10h-allowance-dup-swiped")
            printButtons("dupswipe")
        }
    }
}
