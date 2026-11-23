import XCTest

/// Your first days in Tasquel. Every test launches with the same saved data, so each run
/// continues where the last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-walt"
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

    /// Walt reads every page of the tour.
    func test01_tour() {
        app.launch()
        snap("01a-tour-page1")
        for i in 2...7 {
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 3) {
                next.tap()
                snap("01a-tour-page\(i)")
            } else {
                // last page may have a different button
                let labels = app.buttons.allElementsBoundByIndex.map { $0.label }
                print("WALT: no Next on page \(i). Buttons: \(labels)")
                break
            }
        }
    }

    /// Finish the tour, look at the main screen, then try Edit to see where categories are made.
    func test02_lookAround() {
        app.launch()
        // The tour came back because I never finished it. Page through to the end.
        let go = app.buttons["Let's Go!"]
        for _ in 0..<6 {
            if go.exists { break }
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 3) { next.tap(); Thread.sleep(forTimeInterval: 0.6) }
        }
        if go.waitForExistence(timeout: 3) { go.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("02a-main-screen")
        let edit = app.buttons["Edit"]
        if edit.waitForExistence(timeout: 3) {
            edit.tap()
            snap("02b-edit-mode")
        }
    }

    /// Goal 1: no "Health" card. Edit, then the plus, to make one for the doctor's orders.
    func test03_addCategory() {
        app.launch()
        app.buttons["Edit"].tap()
        let add = app.buttons["Add Category"]
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        add.tap()
        snap("03a-add-category-sheet")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 3) {
            field.tap()
            field.typeText("Doctor's Orders")
            snap("03b-add-category-typed")
        }
        print("WALT: buttons: \(app.buttons.allElementsBoundByIndex.map { $0.label })")
    }

    /// Goal 1 cont.: look further down the saved list for something like Health, then make my own.
    func test04_createCategory() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        let create = app.buttons["Create New Category"]
        XCTAssertTrue(create.waitForExistence(timeout: 3))
        app.swipeUp()
        snap("04a-saved-categories-scrolled")
        print("WALT: saved list: \(app.cells.allElementsBoundByIndex.map { $0.label })")
        print("WALT: texts: \(app.staticTexts.allElementsBoundByIndex.map { $0.label })")
        if create.isHittable { create.tap() } else { app.swipeDown(); create.tap() }
        snap("04b-create-new-category")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 3) {
            print("WALT: field placeholder: \(field.placeholderValue ?? "-") value: \(String(describing: field.value))")
            field.tap()
            field.typeText("Doctor's Orders")
            snap("04c-category-name-typed")
        }
        print("WALT: buttons: \(app.buttons.allElementsBoundByIndex.map { $0.label })")
    }

    /// Goal 1 cont.: name it "Doctor's Orders", look for a heart icon, and add it.
    func test05_saveCategory() {
        app.launch()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        let create = app.buttons["Create New Category"]
        XCTAssertTrue(create.waitForExistence(timeout: 3))
        create.tap()
        let field = app.textFields["Category name"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Doctor's Orders")
        let cont = app.buttons["Continue"]
        if cont.waitForExistence(timeout: 2) { cont.tap() }   // the iPhone's typing tip
        let icon = app.buttons["Icon: Folder"]
        if icon.waitForExistence(timeout: 2) {
            icon.tap()
            snap("05a-icon-picker")
            let all = app.buttons.allElementsBoundByIndex.map { $0.label }
            print("WALT: icon picker buttons: \(all)")
            let heart = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'heart'")).firstMatch
            if heart.exists { print("WALT: tapping \(heart.label)"); heart.tap() }
            else { print("WALT: no heart icon") }
            snap("05b-after-icon")
        }
        // The blue "Add Category" button in the sheet (the bottom bar has one too).
        let addButtons = app.buttons.matching(identifier: "Add Category")
        print("WALT: add buttons count \(addButtons.count)")
        let sheetAdd = app.buttons.matching(NSPredicate(format: "label == 'Add Category'")).allElementsBoundByIndex.last
        sheetAdd?.tap()
        snap("05c-after-add")
        let done = app.buttons["Done"]
        if done.exists && done.isHittable { done.tap() }
        let doneEditing = app.buttons["Done Editing"]
        if doneEditing.waitForExistence(timeout: 2) { doneEditing.tap() }
        snap("05d-main-with-new-card")
    }

    /// Goal 2 start: open my Doctor's Orders card.
    func test06_openCard() {
        app.launch()
        snap("06a-main-after-relaunch")
        print("WALT: buttons: \(app.buttons.allElementsBoundByIndex.map { $0.label })")
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Doctor'")).firstMatch
        if card.waitForExistence(timeout: 3) {
            if !card.isHittable { app.swipeUp() }
            card.tap()
            snap("06b-doctors-orders-open")
            print("WALT: open card buttons: \(app.buttons.allElementsBoundByIndex.map { $0.label })")
            print("WALT: texts: \(app.staticTexts.allElementsBoundByIndex.map { $0.label })")
        }
    }

    /// Opens the Doctor's Orders card if it isn't open already.
    func openDoctorsOrders() {
        let close = app.buttons["Close Doctor's Orders"]
        if close.waitForExistence(timeout: 2) { return }
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Doctor'")).firstMatch
        if card.waitForExistence(timeout: 3) {
            if !card.isHittable { app.swipeUp() }
            card.tap()
            Thread.sleep(forTimeInterval: 1.2)   // let the card finish opening
        }
    }

    func dump(_ tag: String) {
        print("WALT: [\(tag)] buttons: \(app.buttons.allElementsBoundByIndex.map { $0.label })")
        print("WALT: [\(tag)] texts: \(app.staticTexts.allElementsBoundByIndex.map { $0.label })")
        print("WALT: [\(tag)] fields: \(app.textFields.allElementsBoundByIndex.map { "\($0.placeholderValue ?? "")=\(String(describing: $0.value))" }) views: \(app.textViews.count)")
    }

    /// Goal 2: tap Add Task and see what I'm given.
    func test07_addTaskLook() {
        app.launch()
        openDoctorsOrders()
        app.buttons["Add task"].tap()
        snap("07a-add-task-tapped")
        dump("add task")
    }

    /// Goal 2: type the doctor's words for the walk, and try the sparkles the tour mentioned.
    func test08_typeWalk() {
        app.launch()
        openDoctorsOrders()
        app.buttons["Add task"].tap()
        let field = app.textFields["Add Task"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("walk 30 minutes every day")
        snap("08a-walk-typed")
        dump("typed")
        let sparkle = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'smart' OR label CONTAINS[c] 'sparkle' OR identifier CONTAINS[c] 'sparkle'")).firstMatch
        if sparkle.waitForExistence(timeout: 2) {
            print("WALT: sparkle button: \(sparkle.label) / \(sparkle.identifier)")
            sparkle.tap()
            Thread.sleep(forTimeInterval: 3.0)
            snap("08b-walk-after-sparkles")
            dump("after sparkles")
        } else {
            print("WALT: no sparkles button found")
        }
    }

    /// Types a phrase in the Add Task field and taps the sparkles (Smart Add).
    func smartAdd(_ phrase: String, shot: String) {
        let field = app.textFields["Add Task"]
        if !field.waitForExistence(timeout: 2) {
            app.buttons["Add task"].tap()
        }
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        if !(field.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { field.tap() }
        field.typeText(phrase)
        let sparkle = app.buttons["Smart Add"]
        if sparkle.waitForExistence(timeout: 2) {
            sparkle.tap()
            Thread.sleep(forTimeInterval: 3.0)
        } else {
            print("WALT: no Smart Add for \(phrase)")
        }
        snap(shot)
        print("WALT: [\(phrase)] texts: \(app.staticTexts.allElementsBoundByIndex.map { $0.label })")
        print("WALT: [\(phrase)] buttons: \(app.buttons.allElementsBoundByIndex.map { $0.label })")
    }

    /// Goal 2 cont.: the other three of the doctor's orders, in my words.
    func test09_typeTheRest() {
        app.launch()
        openDoctorsOrders()
        snap("09a-card-with-walk")
        smartAdd("8 glasses of water a day", shot: "09b-water-smart-added")
        smartAdd("blood pressure pills morning and night", shot: "09c-pills-smart-added")
        smartAdd("PT exercises 3 times a week", shot: "09d-pt-smart-added")
        let done = app.buttons["Done"]
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("09e-card-all-four")
        dump("all four")
    }

    /// Goal 2 fix-up: the pills came out one-time with one check. The tour said "tap the icons
    /// at the end of a task to choose". Also look in Settings for Help, and at "Edit goal" on Water.
    func test10_pillOptionsAndSettings() {
        app.launch()
        openDoctorsOrders()
        let pillOpts = app.buttons["Task options: Checkbox, One-Time"]
        if pillOpts.waitForExistence(timeout: 3) {
            pillOpts.tap()
            snap("10a-pill-options")
            dump("pill options")
        }
        // Fresh start: what is "Edit goal" on Water (the little sliders)?
        app.terminate(); app.launch()
        openDoctorsOrders()
        let editGoals = app.buttons.matching(identifier: "Edit goal")
        print("WALT: edit goal count \(editGoals.count)")
        let editGoalButtons = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'")).allElementsBoundByIndex
        if editGoalButtons.count >= 2 {
            editGoalButtons[1].tap()
            snap("10b-water-edit-goal")
            dump("water edit goal")
        }
        // Fresh start: Settings, looking for Help and text size.
        app.terminate(); app.launch()
        app.buttons["Settings"].tap()
        snap("10c-settings")
        dump("settings")
        app.swipeUp()
        snap("10d-settings-scrolled")
        dump("settings scrolled")
    }

    /// Help, opened from Settings ▸ Help ▸ How to Use Tasquel. Walt reads every word.
    func test11_readHelp() {
        app.launch()
        app.buttons["Settings"].tap()
        let how = app.buttons["How to Use Tasquel"]
        for _ in 0..<4 where !how.isHittable { app.swipeUp() }
        how.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("11a-help-top")
        var seen = Set<String>()
        for i in 0..<14 {
            for t in app.staticTexts.allElementsBoundByIndex.map({ $0.label }) where !seen.contains(t) {
                seen.insert(t)
                print("WALT-HELP[\(i)]: \(t)")
            }
            for b in app.buttons.allElementsBoundByIndex.map({ $0.label }) where !seen.contains("b:" + b) {
                seen.insert("b:" + b)
                print("WALT-HELP-BTN[\(i)]: \(b)")
            }
            app.swipeUp()
            if i % 3 == 2 { snap("11b-help-scroll\(i)") }
        }
        snap("11c-help-bottom")
    }

    func openHelp() {
        app.buttons["Settings"].tap()
        let how = app.buttons["How to Use Tasquel"]
        for _ in 0..<4 where !how.isHittable { app.swipeUp() }
        how.tap()
        Thread.sleep(forTimeInterval: 1.0)
    }

    /// Reads every text on each Help tab, scrolling down.
    func readHelpTabs(_ tabs: [String], prefix: String) {
        var seen = Set(app.staticTexts.allElementsBoundByIndex.map { $0.label })
        for tab in tabs {
            let b = app.buttons[tab]
            guard b.waitForExistence(timeout: 2) else { print("WALT-HELP: no tab \(tab)"); continue }
            b.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("\(prefix)-\(tab.lowercased())")
            for i in 0..<6 {
                for t in app.staticTexts.allElementsBoundByIndex.map({ $0.label }) where !seen.contains(t) {
                    seen.insert(t)
                    print("WALT-HELP[\(tab) \(i)]: \(t)")
                }
                app.swipeUp()
            }
            // Swiping down closes Help, so open it fresh for the next tab.
            app.terminate(); app.launch(); openHelp()
        }
    }

    /// Help again: the Tasks, Types and Modes pages, for counting and twice-a-day things.
    func test12_readHelpTypes() {
        app.launch()
        openHelp()
        readHelpTabs(["Tasks", "Types", "Modes", "Weeks"], prefix: "12")
    }

    /// Help again: the Types, Modes and Weeks pages.
    func test13_readHelpMore() {
        app.launch()
        openHelp()
        readHelpTabs(["Types", "Modes", "Weeks"], prefix: "13")
    }

    /// Goal 3 prep: Help says "tap the sliders beside the bar" to change the target or step.
    /// Try it on Walk, and see if I can type 20 minutes anywhere.
    func test14_walkSliders() {
        app.launch()
        openDoctorsOrders()
        let sliders = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'")).firstMatch
        XCTAssertTrue(sliders.waitForExistence(timeout: 3))
        print("WALT: walk sliders frame \(sliders.frame) hittable \(sliders.isHittable)")
        sliders.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("14a-walk-sliders")
        dump("walk sliders")
        print("WALT: tree after sliders:\n\(app.debugDescription)")
    }

    /// Clears a small number field and types a new value, one finger.
    func setField(_ label: String, _ value: String) {
        let f = app.textFields[label]
        guard f.waitForExistence(timeout: 2) else { print("WALT: no field \(label)"); return }
        f.tap()
        let old = (f.value as? String) ?? ""
        f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: max(old.count, 3)))
        f.typeText(value)
        Thread.sleep(forTimeInterval: 0.3)
    }

    /// Buttons with this label on the week I'm looking at (the pages for the weeks either side
    /// sit off screen with the same buttons).
    func visibleButtons(_ label: String) -> [XCUIElement] {
        let q = app.buttons.matching(NSPredicate(format: "label == %@", label))
        var out: [XCUIElement] = []
        let n = q.count
        print("WALT: \(n) buttons '\(label)'")
        for i in 0..<n {
            let e = q.element(boundBy: i)
            guard e.exists else { continue }
            let f = e.frame
            print("WALT:   \(label)[\(i)] \(f)")
            if f.minX >= -1 && f.maxX <= 403 { out.append(e) }
        }
        return out
    }

    func goalEditor(_ index: Int) {
        let all = visibleButtons("Edit goal")
        guard index < all.count else { print("WALT: no goal editor \(index)"); return }
        let b = all[index]
        if !b.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5) }
        b.tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    func tapTimes(_ label: String, _ n: Int) {
        let b = app.buttons[label]
        guard b.waitForExistence(timeout: 2) else { print("WALT: no button \(label)"); return }
        for _ in 0..<n { b.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    /// Goal 3: Wednesday. Walked 20 + 15, 5 glasses, the morning pill.
    func test15_wednesdayEntries() {
        // Tries 1 and 2 (tap the figure, hold +30m) were run in an earlier version of this test:
        // shots 15a and 15b. Try 3: the sliders. Make one tap count 5 minutes, then 4 taps (20)
        // and 3 taps (15).
        app.launch(); openDoctorsOrders()
        goalEditor(0)
        snap("15c0-walk-editor-open")
        setField("Auto minutes", "5")
        snap("15c-walk-step-5")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("15d-walk-saved")
        dump("walk saved")
        let plusWalk = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add 5'")).firstMatch
        if plusWalk.waitForExistence(timeout: 2) {
            for _ in 0..<4 { plusWalk.tap(); Thread.sleep(forTimeInterval: 0.5) }
            snap("15e-walk-20")
            for _ in 0..<3 { plusWalk.tap(); Thread.sleep(forTimeInterval: 0.5) }
            snap("15f-walk-35")
        }
        // Water: +8 is a whole day's worth. Make a tap one glass.
        goalEditor(1)
        snap("15g-water-editor")
        dump("water editor")
        let stepField = app.textFields.matching(NSPredicate(format: "label CONTAINS[c] 'step' OR label CONTAINS[c] 'auto'")).firstMatch
        if stepField.exists { setField(stepField.label, "1") }
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        dump("water saved")
        tapTimes("Add 1 glasses", 0)
        let plusWater = app.buttons.matching(NSPredicate(format: "label == 'Add 1'")).firstMatch
        if plusWater.waitForExistence(timeout: 2) {
            for _ in 0..<5 { plusWater.tap(); Thread.sleep(forTimeInterval: 0.5) }
        }
        snap("15h-water-5")
        dump("after water")
    }

    func setElement(_ f: XCUIElement, _ value: String) {
        guard f.waitForExistence(timeout: 2) else { print("WALT: no field"); return }
        f.tap()
        let old = (f.value as? String) ?? ""
        f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: max(old.count, 3)))
        f.typeText(value)
        Thread.sleep(forTimeInterval: 0.3)
    }

    /// Goal 3 cont.: my test code put 5 taps on PT by mistake (undo it), the walk target went to
    /// 35m when I changed the step (put 3h 30m back), water one glass a tap, then 5 glasses,
    /// then the pills: make them a repeating count of 14 a week and tick the morning one.
    func test16_wednesdayFixAndPills() {
        app.launch(); openDoctorsOrders()
        snap("16_00-card-now")
        // Undo the test's own mistake on PT (5 taps that weren't Walt's).
        // PT's − sits under the bottom bar: scroll the cards up a little first.
        app.staticTexts["Doctor's Orders"].firstMatch.swipeUp()
        Thread.sleep(forTimeInterval: 1.0)
        for _ in 0..<5 {
            if let ptMinus = visibleButtons("Remove 1").first, ptMinus.isHittable {
                ptMinus.tap(); Thread.sleep(forTimeInterval: 0.5)
            } else { print("WALT: PT minus not hittable") }
        }
        snap("16_0-pt-back-to-0")
        app.terminate(); app.launch(); openDoctorsOrders()
        // Walk: put the target back to 3h 30m, keep 5-minute steps.
        goalEditor(0)
        setElement(app.textFields["Target hours"], "3")
        setElement(app.textFields["Target minutes"], "30")
        snap("16a-walk-target-back")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("16b-walk-35-of-3h30")
        // Water: one glass a tap, keeping 56.
        goalEditor(1)
        setElement(app.textFields.matching(NSPredicate(format: "placeholderValue == 'Auto'")).firstMatch, "1")
        snap("16c-water-step-typed")
        print("WALT: water target after step typed: \(String(describing: app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch.value))")
        setElement(app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch, "56")
        snap("16d-water-step1-target56")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        let waterPlus = visibleButtons("Add 1").first
        if let w = waterPlus { for _ in 0..<5 { w.tap(); Thread.sleep(forTimeInterval: 0.5) } }
        snap("16e-water-5")
        dump("after water")
        // Pills: Goal + Repeating.
        let pillOpts = app.buttons["Task options: Checkbox, One-Time"]
        if pillOpts.waitForExistence(timeout: 2) {
            if !pillOpts.isHittable { app.swipeUp() }
            pillOpts.tap()
            app.buttons["Goal"].tap()
            app.buttons["Repeating"].tap()
            snap("16f-pill-goal-repeating")
            app.buttons["Done"].tap()
            Thread.sleep(forTimeInterval: 0.8)
        }
        snap("16g-pill-as-goal")
        dump("pill goal")
        goalEditor(2)
        snap("16h-pill-editor")
        dump("pill editor")
    }

    /// Taps the n-th visible button with this label, scrolling the cards if it's under the bar.
    func tapVisible(_ label: String, _ n: Int, times: Int = 1) {
        for _ in 0..<times {
            let v = visibleButtons(label)
            guard n < v.count else { print("WALT: no \(label)[\(n)]"); return }
            var b = v[n]
            if !b.isHittable || b.frame.maxY > 780 {
                app.staticTexts["Water"].firstMatch.swipeUp()
                Thread.sleep(forTimeInterval: 0.8)
                let v2 = visibleButtons(label)
                guard n < v2.count else { return }
                b = v2[n]
            }
            b.tap()
            Thread.sleep(forTimeInterval: 0.5)
        }
    }

    /// Goal 3 end, goal 5 and goal 4, all on Wednesday.
    func test17_pillsWaterMistakeTextSize() {
        app.launch(); openDoctorsOrders()
        // Pills: the row now asks "Quantity / Target / Set". 7 days × 2 pills = 14.
        let pillTarget = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        if pillTarget.waitForExistence(timeout: 2) {
            pillTarget.tap(); pillTarget.typeText("14")
            app.buttons["Set"].tap()
            Thread.sleep(forTimeInterval: 0.8)
        }
        snap("17a-pills-target-14")
        dump("pills 14")
        // One tap should be one pill: step 1, and type 14 again so it stays.
        goalEditor(2)
        snap("17b0-pill-editor")
        setElement(app.textFields.matching(NSPredicate(format: "placeholderValue == 'Auto'")).firstMatch, "1")
        setElement(app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch, "14")
        snap("17b-pill-step1-target14")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        // The morning pill.
        tapVisible("Add 1", 1)
        snap("17c-morning-pill")
        dump("morning pill")
        // My test's slip from before: PT had 5 taps Walt never made. Take them back.
        tapVisible("Remove 1", 2, times: 5)
        snap("17d-pt-back-to-0")
        // Goal 5: one glass too many, then fix it.
        tapVisible("Add 1", 0)
        snap("17e-water-one-too-many")
        dump("water 6")
        tapVisible("Remove 1", 0)
        snap("17f-water-fixed")
        dump("water fixed")
        // Goal 4: the print is small. Try spreading two fingers on the card.
        app.pinch(withScale: 2.0, velocity: 1.0)
        snap("17g-pinch")
        // Then the iPhone's own Larger Text (as my daughter would set it in the phone's Settings).
        app.terminate()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch(); openDoctorsOrders()
        snap("17h-larger-text")
        app.staticTexts["Doctor's Orders"].firstMatch.swipeUp()
        snap("17i-larger-text-scrolled")
        dump("larger text")
    }

    /// Goal 6: Thursday and Friday, then my daughter's question.
    /// (Driven at the normal text size so the test can reach the buttons; see 17h for larger text.)
    func test18_thursdayFriday() {
        launch(on: "2026-12-03")
        openDoctorsOrders()
        snap("18a-thursday-open")
        dump("thursday open")
        tapVisible("Add 5 minutes", 0, times: 6)   // walked 30 minutes
        tapVisible("Add 1", 0, times: 8)           // 8 glasses
        tapVisible("Add 1", 1, times: 2)           // both pills
        snap("18b-thursday-done")
        dump("thursday done")
        app.terminate()
        launch(on: "2026-12-04")
        openDoctorsOrders()
        snap("18c-friday-open")
        dump("friday open")
        tapVisible("Add 5 minutes", 0, times: 2)   // only 10 minutes, it rained
        tapVisible("Add 1", 0, times: 6)           // 6 glasses
        tapVisible("Add 1", 1, times: 2)           // both pills
        tapVisible("Add 1", 2, times: 1)           // PT exercises
        snap("18d-friday-done")
        dump("friday done")
        // "How many days did you get your 30 minutes in this week, Dad?"
        // Look for days: tap Thursday's little number at the top.
        let thu = app.staticTexts["3"].firstMatch
        if thu.exists { thu.tap(); Thread.sleep(forTimeInterval: 1.0) }
        snap("18e-tap-thursday-chip")
        dump("tap thursday")
        // And the calendar button between the arrows.
        app.terminate(); launch(on: "2026-12-04")
        app.buttons["Go to week"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("18f-calendar-button")
        dump("calendar button")
    }

    /// Goal 7 and 8, Friday: walk 5 days a week now; keep today's blood pressure, 128/82.
    func test19_fridayDoctorAndBP() {
        launch(on: "2026-12-04")
        openDoctorsOrders()
        goalEditor(0)
        snap("19a-walk-editor-friday")
        let five = app.buttons["5 days"]
        if five.waitForExistence(timeout: 2) { five.tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("19b-walk-5-days-picked")
        print("WALT: after 5 days: target \(String(describing: app.textFields["Target hours"].value))h \(String(describing: app.textFields["Target minutes"].value))m step \(String(describing: app.textFields["Auto minutes"].value))")
        dump("5 days")
        // 30 minutes on 5 days is 2 and a half hours.
        setElement(app.textFields["Target hours"], "2")
        setElement(app.textFields["Target minutes"], "30")
        snap("19c-walk-target-2h30")
        print("WALT: after typing target: step \(String(describing: app.textFields["Auto minutes"].value)) days 5 selected \(app.buttons["5 days"].isSelected)")
        app.buttons["Save Goal"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("19d-walk-saved-5-days")
        dump("walk 5 days saved")
        // Goal 8, try 1: hold the pills' name, looking for a note.
        let pillName = app.staticTexts["blood pressure pills morning and night"].firstMatch
        if pillName.exists { pillName.press(forDuration: 1.2); Thread.sleep(forTimeInterval: 0.8) }
        snap("19e-hold-pill-name")
        dump("hold pill name")
        // Try 2: write it as a task, the way I'd write it in the margin.
        app.terminate(); launch(on: "2026-12-04"); openDoctorsOrders()
        app.buttons["Add task"].tap()
        let field = app.textFields["Add Task"]
        if field.waitForExistence(timeout: 3) {
            field.typeText("Blood pressure 128/82")
            snap("19f-bp-typed")
            field.typeText("\n")
            Thread.sleep(forTimeInterval: 1.0)
            snap("19g-bp-return")
            dump("bp added")
            app.textFields["Add Task"].typeText("\n")
            Thread.sleep(forTimeInterval: 1.0)
        }
        snap("19h-bp-done")
        dump("bp done")
    }

    /// Goal 8, try 2 (again): write the blood pressure as a task, like in the margin.
    func test20_bloodPressureTask() {
        launch(on: "2026-12-04")
        openDoctorsOrders()
        snap("20_0-card-before")
        // Scroll by dragging on an empty bit of the card, a short way.
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.0)).withOffset(CGVector(dx: 0, dy: 700))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.0)).withOffset(CGVector(dx: 0, dy: 450))
        start.press(forDuration: 0.1, thenDragTo: end)
        Thread.sleep(forTimeInterval: 1.0)
        snap("20_1-card-scrolled")
        let add = app.buttons["Add task"]
        if add.waitForExistence(timeout: 2) {
            print("WALT: add task frame \(add.frame) hittable \(add.isHittable)")
            add.tap()
        } else { dump("no add task") }
        let field = app.textFields["Add Task"]
        if field.waitForExistence(timeout: 3) {
            Thread.sleep(forTimeInterval: 1.0)
            snap("20_2-add-task-open")
            // Type into whatever has the keyboard, one word at a time like a one-finger typist.
            for w in ["Blood ", "pressure ", "128/82"] { app.typeText(w); Thread.sleep(forTimeInterval: 0.4) }
            snap("20a-bp-typed")
            dump("bp typed")
            app.typeText("\n")
            Thread.sleep(forTimeInterval: 1.0)
            snap("20b-bp-return")
            dump("bp added")
            app.typeText("\n")
            Thread.sleep(forTimeInterval: 1.0)
        } else { print("WALT: no Add Task field") }
        snap("20c-bp-done")
        dump("bp done")
    }

    /// Goal 9: Sunday, look the week over; then Monday, the new week.
    func test21_sundayMonday() {
        launch(on: "2026-12-06")
        openDoctorsOrders()
        snap("21a-sunday-card")
        dump("sunday")
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.0)).withOffset(CGVector(dx: 0, dy: 700))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.0)).withOffset(CGVector(dx: 0, dy: 400))
        start.press(forDuration: 0.1, thenDragTo: end)
        snap("21b-sunday-card-scrolled")
        // Close all the cards for the overview.
        let closeAll = app.buttons["Close all cards"]
        if closeAll.exists { closeAll.tap() }
        snap("21c-sunday-overview")
        app.terminate()
        launch(on: "2026-12-07")
        snap("21d-monday-first-look")
        dump("monday first")
        openDoctorsOrders()
        snap("21e-monday-card")
        dump("monday card")
        start.press(forDuration: 0.1, thenDragTo: end)
        snap("21f-monday-card-scrolled")
        dump("monday scrolled")
        // Last week's sheet: the ‹ arrow.
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("21g-last-week")
        dump("last week")
    }
}
