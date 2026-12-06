import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-marcus-1201"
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
        if b.exists {
            print("REVIEW: button '\(label)' exists but not hittable; coordinate tap")
            b.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            return true
        }
        print("REVIEW: no hittable button '\(label)'")
        return false
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
        if !tapButton("Skip") { dismissTour() }
        snap("00b-after-first-look")
    }

    func test01_lookAround() {
        app.launch()
        dismissTour()
        // Edit at the bottom: maybe where I add projects
        tapButton("Edit")
        snap("01a-edit-mode")
        // look for anything to add a card
        for l in ["Done", "Cancel"] { if app.buttons[l].exists { app.buttons[l].firstMatch.tap(); break } }
        Thread.sleep(forTimeInterval: 0.5)
        snap("01b-after-edit-done")
        // open the Work card
        let work = app.buttons["Open Work, no tasks yet"]
        if work.waitForExistence(timeout: 3) { work.tap() }
        snap("01c-work-open")
        // long press on a card header
        app.swipeDown()
        snap("01d-after-swipe")
    }

    func test02_addCategory() {
        app.launch()
        dismissTour()
        if !app.buttons["Add Category"].exists { tapButton("Edit") }
        tapButton("Add Category")
        snap("02a-add-category-sheet")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) {
            tf.tap()
            tf.typeText("Personal")
            snap("02b-typed-personal")
        } else { print("REVIEW: no text field in add sheet") }
    }

    func test03_createCategory() {
        app.launch()
        dismissTour()
        if !app.buttons["Add Category"].exists { tapButton("Edit") }
        tapButton("Add Category")
        tapButton("Create New Category")
        snap("03a-create-new-category")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) {
            tf.tap()
            tf.typeText("Personal")
            snap("03b-typed-personal")
        } else { print("REVIEW: no text field in create form") }
        print("REVIEW: buttons: " + app.buttons.allElementsBoundByIndex.map { $0.label }.joined(separator: " | "))
    }

    func dumpButtons(_ tag: String) {
        print("REVIEW: [\(tag)] buttons: " + app.buttons.allElementsBoundByIndex.filter { $0.isHittable }.map { $0.label }.joined(separator: " | "))
    }

    func addCategory(_ name: String, step: String) {
        if !app.buttons["Add Category"].exists { tapButton("Edit") }
        tapButton("Add Category")
        tapButton("Create New Category")
        if app.buttons["Continue"].waitForExistence(timeout: 1) { app.buttons["Continue"].tap() }
        let tf = app.textFields.firstMatch
        guard tf.waitForExistence(timeout: 3) else { print("REVIEW: no field"); return }
        tf.tap()
        tf.typeText(name)
        snap("\(step)-typed")
        // the blue Add Category button in the form (not the bottom bar +)
        let adds = app.buttons.matching(identifier: "Add Category").allElementsBoundByIndex
        if let formAdd = adds.first(where: { $0.frame.minY < 500 && $0.isHittable }) { formAdd.tap() }
        else { print("REVIEW: no form Add button; pressing return"); tf.typeText("\n") }
        snap("\(step)-added")
    }

    func test04_setUpProjects() {
        app.launch()
        dismissTour()
        addCategory("Personal", step: "04a-personal")
        // the sheet may still be open; look at what it shows
        dumpButtons("after Personal")
        if !app.buttons["Create New Category"].exists { tapButton("Add Category") }
        tapButton("Create New Category")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) {
            tf.tap(); tf.typeText("Side Project")
            let adds = app.buttons.matching(identifier: "Add Category").allElementsBoundByIndex
            if let formAdd = adds.first(where: { $0.frame.minY < 500 && $0.isHittable }) { formAdd.tap() }
            snap("04b-side-project-added")
        }
        tapButton("Done")
        snap("04c-board-with-new")
        // remove the cards I don't use
        tapButton("Delete Errands")
        snap("04d-delete-errands-confirm")
        dumpButtons("delete confirm")
    }

    func test05_removeDefaults() {
        app.launch()
        dismissTour()
        if !app.buttons["Done Editing"].exists { tapButton("Edit") }
        Thread.sleep(forTimeInterval: 1)
        tapButton("Delete Errands")
        snap("05a-delete-errands-confirm")
        dumpButtons("confirm")
        print("REVIEW: alerts=\(app.alerts.count) sheets=\(app.sheets.count)")
        for t in app.staticTexts.allElementsBoundByIndex where t.frame.minY > 300 { print("REVIEW: text '\(t.label)'") }
    }

    func dumpFields(_ tag: String) {
        for t in app.textFields.allElementsBoundByIndex { print("REVIEW: [\(tag)] textField id='\(t.identifier)' label='\(t.label)' ph='\(t.placeholderValue ?? "")' value='\(t.value ?? "")' hit=\(t.isHittable)") }
        for t in app.textViews.allElementsBoundByIndex { print("REVIEW: [\(tag)] textView id='\(t.identifier)' label='\(t.label)' ph='\(t.placeholderValue ?? "")' value='\(t.value ?? "")' hit=\(t.isHittable)") }
    }

    func test06_deleteDefaultsAndOpenWork() {
        app.launch()
        dismissTour()
        if !app.buttons["Done Editing"].exists { tapButton("Edit") }
        Thread.sleep(forTimeInterval: 1)
        for name in ["Errands", "Fitness", "Study", "Appointments"] {
            tapButton("Delete \(name)")
            tapButton("Delete Category")
            Thread.sleep(forTimeInterval: 0.8)
        }
        snap("06a-after-deletes")
        tapButton("Done Editing")
        snap("06b-three-projects")
        let work = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Work'")).firstMatch
        if work.waitForExistence(timeout: 3) { work.tap() }
        snap("06c-work-open")
        dumpButtons("work open")
        dumpFields("work open")
    }

    func openCard(_ name: String) {
        let c = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if c.waitForExistence(timeout: 3) { c.tap(); Thread.sleep(forTimeInterval: 0.6) } else { print("REVIEW: no card \(name) to open") }
    }

    func test07_firstQuickAdd() {
        app.launch()
        dismissTour()
        if !app.buttons["Close Work"].exists { openCard("Work") }
        tapButton("Add task")
        snap("07a-add-task-tapped")
        dumpButtons("add task")
        dumpFields("add task")
        let field: XCUIElement = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        if field.waitForExistence(timeout: 2) {
            field.typeText("Draft Q1 roadmap by Friday")
            snap("07b-typed-roadmap")
            Thread.sleep(forTimeInterval: 3)
            snap("07c-typed-roadmap-wait")
            dumpButtons("after typing")
            for t in app.staticTexts.allElementsBoundByIndex where t.frame.minY > 130 { print("REVIEW: text '\(t.label)'") }
        }
    }

    func texts(_ tag: String, minY: CGFloat = 130) {
        for t in app.staticTexts.allElementsBoundByIndex where t.frame.minY > minY && !t.label.isEmpty { print("REVIEW: [\(tag)] text '\(t.label)'") }
        for b in app.buttons.allElementsBoundByIndex where b.frame.minY > minY && b.frame.minY < 780 && !b.label.isEmpty { print("REVIEW: [\(tag)] button '\(b.label)' id='\(b.identifier)'") }
    }

    func test08_roadmapAndPriya() {
        app.launch()
        dismissTour()
        if !app.buttons["Close Work"].exists { openCard("Work") }
        tapButton("Add task")
        let field = app.textFields["Add task"]
        guard field.waitForExistence(timeout: 3) else { return }
        // Todoist habit: type and hit return
        field.typeText("Draft Q1 roadmap by Friday\n")
        Thread.sleep(forTimeInterval: 2.5)
        snap("08a-roadmap-return")
        texts("after roadmap return")
        // second one: try the sparkle button
        let f2 = app.textFields["Add task"]
        if f2.waitForExistence(timeout: 2) {
            if !f2.hasFocus { f2.tap() }
            f2.typeText("1:1 with Priya every other Thursday")
            Thread.sleep(forTimeInterval: 0.5)
            tapButton("Smart Add")
            Thread.sleep(forTimeInterval: 3)
            snap("08b-priya-smart-add")
            texts("after priya smart add")
        }
    }

    /// Types one Quick-Add style line into the open card's Add Task field and hits return.
    func quickAdd(_ line: String, step: String) {
        var field = app.textFields["Add task"].firstMatch
        if !field.exists { tapButton("Add task"); field = app.textFields["Add task"].firstMatch }
        guard field.waitForExistence(timeout: 3) else { print("REVIEW: no add field for \(line)"); return }
        if !field.hasFocus { field.tap() }
        field.typeText(line + "\n")
        Thread.sleep(forTimeInterval: 3)
        snap(step)
        for t in app.staticTexts.allElementsBoundByIndex where t.label.hasPrefix("Added") || t.label.contains("·") { print("REVIEW: [\(step)] note '\(t.label)'") }
        for t in app.otherElements.allElementsBoundByIndex where t.label.hasPrefix("Added") { print("REVIEW: [\(step)] note(o) '\(t.label)'") }
    }

    func test09_restOfTheWeek() {
        app.launch()
        dismissTour()
        if !app.buttons["Close Work"].exists { openCard("Work") }
        // quick, while still in Work: Call mom lands here by mistake
        quickAdd("Call mom Sunday", step: "09a-call-mom-in-work")
        quickAdd("Standup notes tmrw", step: "09b-standup")
        texts("work after 4")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        openCard("Personal")
        snap("09c-personal-open")
        quickAdd("Gym 3x this week", step: "09d-gym")
        quickAdd("Pay Amex on the 15th every month", step: "09e-amex")
        // a work task, typed in Personal by mistake
        quickAdd("Ship pricing page in 2 weeks", step: "09f-pricing-in-personal")
        quickAdd("Renew passport by Feb 26", step: "09g-passport")
        texts("personal after 4")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        snap("09h-board")
    }

    func scrollTo(_ el: XCUIElement) {
        for _ in 0..<6 {
            if el.exists && el.isHittable && el.frame.midY > 200 && el.frame.midY < 700 { return }
            if el.exists && el.frame.midY > 600 { app.swipeUp(velocity: .slow) } else { app.swipeDown(velocity: .slow) }
            Thread.sleep(forTimeInterval: 0.5)
        }
    }

    func test10_acceptOffersAndLookForMove() {
        app.launch()
        dismissTour()
        if !app.buttons["Close Work"].exists { openCard("Work") }
        snap("10a-work-start")
        // the offers under Amex and passport
        let amexSet = app.buttons["Set date to Friday, January 15, every month"]
        scrollTo(amexSet)
        if amexSet.exists { amexSet.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: amex offer gone") }
        snap("10b-amex-set-date")
        let passSet = app.buttons["Set date to Friday, February 26"]
        scrollTo(passSet)
        if passSet.exists { passSet.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: passport offer gone") }
        snap("10c-passport-set-date")
        texts("after offers")
        // Move Call mom: try long-press on its name like Todoist's drag
        let mom = app.staticTexts["Call mom"]
        scrollTo(mom)
        mom.press(forDuration: 1.2)
        snap("10d-call-mom-long-press")
        dumpButtons("long press")
        print("REVIEW: menus=\(app.menus.count) menuItems=" + app.menuItems.allElementsBoundByIndex.map { $0.label }.joined(separator: " | "))
    }

    func dismissAny() {
        // close a menu/popover/sheet the way a person would: tap empty space near the top
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)).tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    func test11_hunt_for_move() {
        app.launch()
        dismissTour()
        if !app.buttons["Close Work"].exists { openCard("Work") }
        // 1. the little pill on the right of Call mom
        let opts = app.buttons.matching(identifier: "").matching(NSPredicate(format: "label == 'Task options: Checkbox, One-Time'")).firstMatch
        if opts.exists { opts.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("11a-call-mom-options")
        dumpButtons("options")
        texts("options", minY: 0)
        dismissAny()
        snap("11a2-after-dismiss")
        // 2. swipe left on Call mom
        let mom = app.staticTexts["Call mom"]
        if mom.exists { mom.swipeLeft(); Thread.sleep(forTimeInterval: 0.8) }
        snap("11b-call-mom-swipe-left")
        dumpButtons("swipe left")
        dismissAny()
        // 3. tap the name
        if mom.exists { mom.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("11c-call-mom-tap-name")
        dumpButtons("tap name")
        dumpFields("tap name")
    }

    func test12_optionsPillAndEditCard() {
        app.launch()
        dismissTour()
        if !app.buttons["Close Work"].exists { openCard("Work") }
        let pill = app.buttons["Task options: Checkbox, One-Time"].firstMatch
        if pill.exists { pill.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: no pill") }
        snap("12a-call-mom-pill")
        print("REVIEW: menuItems=" + app.menuItems.allElementsBoundByIndex.map { $0.label }.joined(separator: " | "))
        print("REVIEW: collectionCells=" + app.collectionViews.buttons.allElementsBoundByIndex.map { $0.label }.joined(separator: " | "))
        dismissAny()
        tapButton("Edit Work")
        Thread.sleep(forTimeInterval: 1)
        snap("12b-edit-work")
        dumpButtons("edit work")
        dumpFields("edit work")
    }

    func test13_editPencilAndDrag() {
        app.launch()
        dismissTour()
        if !app.buttons["Close Work"].exists { openCard("Work") }
        Thread.sleep(forTimeInterval: 1)
        tapButton("Edit Work")
        Thread.sleep(forTimeInterval: 1)
        snap("13a-edit-work-pencil")
        dumpButtons("pencil")
        dumpFields("pencil")
        texts("pencil", minY: 0)
        for l in ["Done", "Cancel", "Close"] { if app.buttons[l].exists && app.buttons[l].isHittable { app.buttons[l].firstMatch.tap(); break } }
        Thread.sleep(forTimeInterval: 1)
        snap("13b-after-pencil-close")
        // Todoist habit: drag the task onto the other project
        let mom = app.staticTexts["Call mom"]
        let personal = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Personal'")).firstMatch
        if mom.exists && personal.exists {
            mom.press(forDuration: 1.0, thenDragTo: personal, withVelocity: .slow, thenHoldForDuration: 1.0)
            Thread.sleep(forTimeInterval: 1.5)
        } else { print("REVIEW: mom=\(mom.exists) personal=\(personal.exists)") }
        snap("13c-after-drag-to-personal")
        texts("after drag", minY: 130)
    }

    func test14_dragHandleThenHelp() {
        app.launch()
        dismissTour()
        if !app.buttons["Close Work"].exists { openCard("Work") }
        Thread.sleep(forTimeInterval: 1)
        tapButton("Edit Work")
        Thread.sleep(forTimeInterval: 1)
        // the three-line handle on Call mom's row, dragged down toward Personal
        let mom = app.staticTexts["Call mom"]
        if mom.exists {
            let y = mom.frame.midY
            let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 347, dy: y))
            let end = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 100, dy: 790))
            start.press(forDuration: 0.8, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 1.5)
            Thread.sleep(forTimeInterval: 1.5)
        }
        snap("14a-handle-drag-to-personal")
        texts("after handle drag", minY: 130)
        tapButton("Done editing Work")
        Thread.sleep(forTimeInterval: 1)
        // three tries failed: look for Help
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        snap("14b-settings")
        dumpButtons("settings")
        texts("settings", minY: 0)
    }

    func test15_findHelp() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        for i in 1...4 {
            app.swipeUp(velocity: .slow)
            Thread.sleep(forTimeInterval: 0.6)
            snap("15a-settings-scroll-\(i)")
        }
        let visible = app.buttons.allElementsBoundByIndex.filter { $0.isHittable }.map { $0.label }
        print("REVIEW: settings buttons: " + visible.joined(separator: " | "))
        let help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'help' OR label CONTAINS[c] 'how' OR label CONTAINS[c] 'guide' OR label CONTAINS[c] 'tips'")).firstMatch
        if help.exists {
            print("REVIEW: help button '\(help.label)'")
            help.tap(); Thread.sleep(forTimeInterval: 1.2)
            snap("15b-help")
            texts("help", minY: 0)
        }
    }

    func test16_howToUse() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        let how = app.buttons["How to Use Tasquel"]
        for _ in 0..<4 where !(how.exists && how.isHittable) { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5) }
        how.tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("16a-how-to-use")
        var seen = Set<String>()
        for i in 0..<8 {
            for t in app.staticTexts.allElementsBoundByIndex where !seen.contains(t.label) && t.label.count > 1 {
                seen.insert(t.label); print("REVIEW: [help] \(t.label)")
            }
            for b in app.buttons.allElementsBoundByIndex where !seen.contains(b.label) && b.label.count > 1 {
                seen.insert(b.label); print("REVIEW: [help btn] \(b.label)")
            }
            app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5)
            if i == 2 { snap("16b-how-to-use-scrolled") }
        }
    }

    func readAll(_ tag: String, swipes: Int) {
        var seen = Set<String>()
        for _ in 0..<swipes {
            for t in app.staticTexts.allElementsBoundByIndex where !seen.contains(t.label) && t.label.count > 12 {
                seen.insert(t.label); print("REVIEW: [\(tag)] \(t.label)")
            }
            app.swipeUp(velocity: .fast); Thread.sleep(forTimeInterval: 0.3)
        }
    }

    func test17_helpTabs() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        let how = app.buttons["How to Use Tasquel"]
        for _ in 0..<4 where !(how.exists && how.isHittable) { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5) }
        how.tap()
        Thread.sleep(forTimeInterval: 1.2)
        readAll("qa", swipes: 14)
        for tab in ["Tasks", "Cards"] {
            if app.buttons[tab].exists { app.buttons[tab].tap(); Thread.sleep(forTimeInterval: 1) } else { app.swipeDown(); app.swipeDown(); tapButton(tab) }
            snap("17-help-\(tab)")
            readAll(tab, swipes: 8)
            app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast)
        }
    }

    func swipeDelete(_ name: String, step: String) {
        let t = app.staticTexts[name].firstMatch
        guard t.waitForExistence(timeout: 3) else { print("REVIEW: no task \(name)"); return }
        scrollTo(t)
        t.swipeLeft()
        Thread.sleep(forTimeInterval: 0.8)
        snap("\(step)-swiped")
        let d = app.buttons["Delete \(name)"].firstMatch
        if d.exists { d.tap() } else { print("REVIEW: no Delete \(name) after swipe") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("\(step)-deleted")
        let notes = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'delet' OR label CONTAINS[c] 'undo'"))
        for i in 0..<notes.count { let x = notes.element(boundBy: i); if x.exists { print("REVIEW: [\(step)] note '\(x.label)'") } }
        let undos = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'undo'"))
        for i in 0..<undos.count { let x = undos.element(boundBy: i); if x.exists { print("REVIEW: [\(step)] undo button '\(x.label)'") } }
    }

    func test18_moveByDeleteAndRetype() {
        app.launch()
        dismissTour()
        if !app.buttons["Close Work"].exists { openCard("Work") }
        swipeDelete("Call mom", step: "18a-del-call-mom")
        swipeDelete("Gym 3x this week", step: "18b-del-gym")
        swipeDelete("Pay Amex", step: "18c-del-amex")
        swipeDelete("Renew passport", step: "18d-del-passport")
        tapButton("Close Work")
        Thread.sleep(forTimeInterval: 0.8)
        openCard("Personal")
        tapButton("Add task")
        quickAdd("Call mom Sunday", step: "18e-retype-call-mom")
        quickAdd("Gym 3x this week", step: "18f-retype-gym")
        quickAdd("Pay Amex on the 15th every month", step: "18g-retype-amex")
        quickAdd("Renew passport by Feb 26", step: "18h-retype-passport")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        for label in ["Set date to Friday, January 15, every month", "Set date to Friday, February 26"] {
            let b = app.buttons[label].firstMatch
            if b.exists { scrollTo(b); b.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: no offer '\(label)'") }
        }
        snap("18i-personal-after-retype")
        texts("personal after retype")
    }

    func test19_searchPinDelete() {
        app.launch()
        dismissTour()
        if app.buttons["Close all cards"].exists { tapButton("Close all cards"); Thread.sleep(forTimeInterval: 0.6) }
        snap("19a-board-closed")
        // GOAL 4 try 1: pull down on the board, like a search bar in a list
        app.swipeDown(velocity: .slow)
        Thread.sleep(forTimeInterval: 0.8)
        snap("19b-pull-down")
        print("REVIEW: searchFields=\(app.searchFields.count)")
        // try 2: the drop-down under the days
        tapButton("Today, Wednesday, January 13, 2027, day 3 of 7")
        Thread.sleep(forTimeInterval: 1)
        snap("19c-days-dropdown")
        texts("dropdown", minY: 130)
        print("REVIEW: searchFields=\(app.searchFields.count)")
        // Later tab, where far dates go
        if app.buttons["Later"].exists { app.buttons["Later"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8); snap("19d-dropdown-later"); texts("later", minY: 130) }
        tapButton("Today, Wednesday, January 13, 2027, day 3 of 7")
        Thread.sleep(forTimeInterval: 0.8)
        // try 3: the calendar button in the bottom bar
        tapButton("Go to week")
        Thread.sleep(forTimeInterval: 1)
        snap("19e-go-to-week")
        texts("go to week", minY: 0)
        print("REVIEW: searchFields=\(app.searchFields.count)")
        dismissAny()
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)

        // GOAL 5: roadmap is p1
        openCard("Work")
        tapButton("Edit Work")
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Pin Draft Q1 roadmap to the top")
        Thread.sleep(forTimeInterval: 0.6)
        snap("19f-pinned-roadmap-edit")
        tapButton("Done editing Work")
        Thread.sleep(forTimeInterval: 0.8)
        snap("19g-pinned-roadmap")
        let rm = app.staticTexts["Draft Q1 roadmap"].firstMatch
        print("REVIEW: roadmap label='\(rm.label)' value='\(rm.value ?? "")'")

        // GOAL 7: delete two fast, the first by mistake
        swipeDelete("Ship pricing page", step: "19h-del-pricing-mistake")
        swipeDelete("Standup notes", step: "19i-del-standup")
        let undo = app.buttons["Undo delete"].firstMatch
        if undo.exists { undo.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: no Undo after second delete") }
        snap("19j-after-undo")
        texts("after undo")
    }

    func test20_thursdayPriyaReminder() {
        launch(on: "2027-01-14")
        dismissTour()
        snap("20a-thursday-open")
        texts("thu board", minY: 0)
        if !app.buttons["Close Work"].exists { openCard("Work") }
        snap("20b-thursday-work")
        // try 1: the date chip on the 1:1
        tapButton("Change date of 1:1 with Priya")
        Thread.sleep(forTimeInterval: 1)
        snap("20c-priya-date")
        texts("priya date", minY: 0)
        print("REVIEW: datePickers=\(app.datePickers.count) switches=" + app.switches.allElementsBoundByIndex.map { $0.label }.joined(separator: " | "))
        dismissAny()
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        // try 2: type a time the Quick Add way, as a new line
        quickAdd("1:1 with Priya today at 3:30pm remind me 15 min before", step: "20d-priya-time-typed")
        texts("after time typed")
        // try 3: the options pill on the 1:1
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        let pill = app.buttons["Task options: Checkbox, Carry Over, every 2 weeks"].firstMatch
        if pill.exists { pill.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("20e-priya-options")
        texts("priya options", minY: 0)
        dismissAny()
        // end of Thursday: the 1:1 happened, standup notes done
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].firstMatch.tap() }
        tapButton("Complete Standup notes")
        Thread.sleep(forTimeInterval: 0.6)
        tapButton("Complete 1:1 with Priya")
        Thread.sleep(forTimeInterval: 1)
        snap("20f-thursday-checked")
        texts("thu checked")
    }

    func test19b_pinAndDelete() {
        app.launch()
        dismissTour()
        if !app.buttons["Close Work"].exists { openCard("Work") }
        snap("19k-work-open")
        tapButton("Edit Work")
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Pin Draft Q1 roadmap to the top")
        Thread.sleep(forTimeInterval: 0.6)
        snap("19f-pinned-roadmap-edit")
        tapButton("Done editing Work")
        Thread.sleep(forTimeInterval: 0.8)
        snap("19g-pinned-roadmap")
        let rm = app.staticTexts["Draft Q1 roadmap"].firstMatch
        if rm.exists { print("REVIEW: roadmap label='\(rm.label)' value='\(rm.value ?? "")'") }
        // GOAL 7: delete two fast, the first by mistake
        swipeDelete("Ship pricing page", step: "19h-del-pricing-mistake")
        swipeDelete("Standup notes", step: "19i-del-standup")
        let undo = app.buttons["Undo delete"].firstMatch
        if undo.exists { undo.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: no Undo after second delete") }
        snap("19j-after-undo")
        texts("after undo")
    }

    func test19c_retypePricingWrongThenRight() {
        app.launch()
        dismissTour()
        if app.buttons["Close all cards"].exists { tapButton("Close all cards"); Thread.sleep(forTimeInterval: 0.6) }
        // quick re-add, but Personal is the card I tap
        openCard("Personal")
        quickAdd("Ship pricing page in 2 weeks", step: "19l-pricing-in-personal")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        // a work task in the wrong project: fix it the only way there is (tap count noted in report)
        swipeDelete("Ship pricing page", step: "19m-del-pricing-from-personal")   // swipe + trash
        tapButton("Close Personal")                                             // 1
        openCard("Work")                                                        // 1
        tapButton("Add task")                                                   // 1
        quickAdd("Ship pricing page in 2 weeks", step: "19n-pricing-back-in-work")  // type + return
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("19o-work-final-wed")
        texts("work wed final")
    }

    func test20b_thursdayTimeTyped() {
        launch(on: "2027-01-14")
        dismissTour()
        if !app.buttons["Close Work"].exists { openCard("Work") }
        // try 2: Todoist-style time + reminder in the text
        tapButton("Add task")
        quickAdd("Priya 1:1 at 3:30pm remind me 15 min before", step: "20g-time-typed")
        texts("time typed")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        // try 3: the options pill of the 1:1
        let pill = app.buttons["Task options: Checkbox, Carry Over, every 2 weeks"].firstMatch
        if pill.exists { pill.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: no priya pill") }
        snap("20h-priya-options")
        let opts = app.staticTexts.allElementsBoundByIndex.filter { $0.frame.minY > 150 && $0.frame.minY < 600 }.map { $0.label }
        print("REVIEW: priya options texts: " + opts.joined(separator: " | "))
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        // the stray task I just made: delete it
        let stray = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Priya 1:1'")).firstMatch
        if stray.exists { swipeDelete(stray.label, step: "20i-delete-stray") }
        snap("20j-thursday-end")
    }

    func test21_mondayReview() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 2)
        snap("21a-monday-first-open")
        texts("mon open", minY: 0)
        app.swipeUp(velocity: .slow)
        Thread.sleep(forTimeInterval: 0.6)
        snap("21b-monday-scrolled")
        texts("mon scrolled", minY: 0)
    }

    func sheetTexts(_ tag: String) {
        let ts = app.staticTexts.allElementsBoundByIndex.filter { $0.frame.minY > 400 && !$0.label.isEmpty }.map { $0.label }
        print("REVIEW: [\(tag)] " + ts.joined(separator: " | "))
    }

    func test22_mondayDecide() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1.5)
        if !app.buttons["Left Behind"].exists {
            print("REVIEW: Last Week sheet not shown on second open; opening from the drop-down")
            tapButton("Today, Monday, January 18, 2027, day 1 of 7")
            Thread.sleep(forTimeInterval: 1)
            snap("22a-dropdown-monday")
            texts("dropdown mon", minY: 130)
            let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Last Week'")).firstMatch
            if lw.exists { scrollTo(lw); lw.tap(); Thread.sleep(forTimeInterval: 1) }
        }
        tapButton("Done", timeout: 2)
        Thread.sleep(forTimeInterval: 0.6)
        snap("22b-lastweek-done")
        sheetTexts("done tab")
        tapButton("Carried Over")
        Thread.sleep(forTimeInterval: 0.6)
        snap("22c-lastweek-carried")
        sheetTexts("carried tab")
        tapButton("Goals")
        Thread.sleep(forTimeInterval: 0.6)
        sheetTexts("goals tab")
        tapButton("Left Behind")
        Thread.sleep(forTimeInterval: 0.6)
        // decide: the roadmap slipped, bring it; I still need to call mom, bring it
        tapButton("Bring Draft Q1 roadmap to this week")
        Thread.sleep(forTimeInterval: 1)
        snap("22d-brought-roadmap")
        sheetTexts("after bring roadmap")
        let mom = app.buttons["Bring Call mom to this week"]
        if mom.exists { scrollTo(mom); mom.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("22e-brought-mom")
        sheetTexts("after bring mom")
        tapButton("Close")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Open all cards")
        Thread.sleep(forTimeInterval: 1)
        snap("22f-monday-cards")
        texts("monday cards")
        app.swipeUp(velocity: .slow)
        snap("22g-monday-cards-2")
        texts("monday cards 2")
    }

    func test23_wednesdayLater() {
        launch(on: "2027-01-20")
        Thread.sleep(forTimeInterval: 1.5)
        snap("23a-wed-first-open")
        texts("wed open", minY: 0)
        if app.buttons["Close"].exists && app.buttons["Close"].isHittable { app.buttons["Close"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        if app.buttons["Open all cards"].exists { tapButton("Open all cards"); Thread.sleep(forTimeInterval: 1) }
        snap("23b-wed-cards")
        texts("wed cards")
        // the week drop-down: Dates and Later
        tapButton("Today, Wednesday, January 20, 2027, day 3 of 7")
        Thread.sleep(forTimeInterval: 1)
        snap("23c-wed-dates")
        texts("wed dates", minY: 130)
        if app.buttons["Later"].exists { app.buttons["Later"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("23d-wed-later")
        texts("wed later", minY: 130)
        tapButton("Today, Wednesday, January 20, 2027, day 3 of 7")
        Thread.sleep(forTimeInterval: 0.8)
        // pay the Amex now
        let amex = app.buttons["Complete Pay Amex"].firstMatch
        if amex.exists { scrollTo(amex); amex.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("REVIEW: no Complete Pay Amex") }
        snap("23e-amex-paid")
        texts("after amex paid")
        // Later again: does the next Amex show?
        app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast)
        tapButton("Today, Wednesday, January 20, 2027, day 3 of 7")
        Thread.sleep(forTimeInterval: 1)
        if app.buttons["Later"].exists { app.buttons["Later"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("23f-wed-later-after-pay")
        texts("later after pay", minY: 130)
        tapButton("Today, Wednesday, January 20, 2027, day 3 of 7")
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Close all cards")
        Thread.sleep(forTimeInterval: 1)
        snap("23g-wed-end-board")
    }
}
