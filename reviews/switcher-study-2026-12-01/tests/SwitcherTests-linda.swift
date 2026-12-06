import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-linda-1201"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    /// The launch arguments, with the app's clock on `day` (yyyy-MM-dd).
    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL", "-demoToday", day]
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

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
        // Your tour habit decides what happens next.
        snap("00b-after-first-look")
    }

    /// Goal 1a: watch every page of the tour slowly, reading the whole page.
    func test01_tour() {
        app.launch()
        for page in 1...7 {
            snap("01-tour-p\(page)a")
            // Read the rest of the page: scroll the text up.
            let sv = app.collectionViews.firstMatch.scrollViews.firstMatch
            if sv.exists { sv.swipeUp(); snap("01-tour-p\(page)b") }
            if app.buttons["Next"].exists && app.buttons["Next"].isHittable {
                app.buttons["Next"].tap()
            } else {
                print("REVIEW: page \(page) buttons: \(app.buttons.allElementsBoundByIndex.map { $0.label })")
                break
            }
            Thread.sleep(forTimeInterval: 0.6)
        }
        snap("01-tour-last")
        for label in ["Let's Go!", "Get Started", "Done", "Start"] {
            let b = app.buttons[label]
            if b.exists && b.isHittable { b.tap(); break }
        }
        snap("01-main-after-tour")
        // Look at the Edit button at the bottom.
        if tapButton("Edit") { snap("01-edit-mode") }
    }

    func dump(_ tag: String) {
        print("REVIEW: [\(tag)] buttons: \(app.buttons.allElementsBoundByIndex.filter { $0.isHittable }.map { $0.label })")
        print("REVIEW: [\(tag)] fields: \(app.textFields.allElementsBoundByIndex.map { "\($0.identifier)|\($0.placeholderValue ?? "")|\(($0.value as? String) ?? "")" }) views: \(app.textViews.count) alerts: \(app.alerts.count) sheets: \(app.sheets.count)")
    }

    /// Goal 1b: set up Frank, House and Church.
    func test02_categories() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        for (i, name) in ["Frank", "House", "Church"].enumerated() {
            let plus = app.buttons["Add Category"].firstMatch
            if plus.waitForExistence(timeout: 3) {
                print("REVIEW: Add Category hittable=\(plus.isHittable) frame=\(plus.frame)")
                plus.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            }
            Thread.sleep(forTimeInterval: 1)
            snap("02-add-cat-\(i)a")
            tapButton("Create New Category")
            Thread.sleep(forTimeInterval: 1)
            snap("02-add-cat-\(i)b-new")
            dump("new \(name)")
            let field = app.textFields.firstMatch
            if field.waitForExistence(timeout: 3) {
                field.tap()
                field.typeText(name)
                snap("02-add-cat-\(i)c-typed")
                dump("typed \(name)")
                var tapped = false
                for label in ["Add", "Save", "Create", "Done"] {
                    let b = app.buttons[label].firstMatch
                    if b.exists && b.isHittable { print("REVIEW: tapping \(label)"); b.tap(); tapped = true; break }
                }
                if !tapped { field.typeText("\n") }
                Thread.sleep(forTimeInterval: 1)
                snap("02-add-cat-\(i)d-after")
                dump("after \(name)")
                // Close the Add Category sheet if it's still open.
                if app.staticTexts["Add Category"].exists { tapButton("Done"); Thread.sleep(forTimeInterval: 1) }
            } else {
                print("REVIEW: no text field after Create New Category")
            }
        }
        dump("after adds")
        snap("02-after-adds")
    }

    /// Taps a button by a coordinate in its middle (for ones the hit test misses).
    func coordTap(_ e: XCUIElement) { e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }

    /// Dismisses the system keyboard tip if it shows.
    func dismissKeyboardTip() {
        let c = app.buttons["Continue"]
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    /// Deletes a category in Edit mode, confirming if asked.
    func deleteCategory(_ name: String, shot: String) {
        let b = app.buttons["Delete \(name)"].firstMatch
        guard b.waitForExistence(timeout: 3) else { print("REVIEW: no Delete \(name)"); return }
        var tries = 0
        while !b.isHittable && tries < 6 { app.swipeUp(velocity: .slow); tries += 1 }
        b.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap(shot)
        dump("delete \(name)")
        if app.alerts.count > 0 || app.sheets.count > 0 {
            for label in ["Delete", "Delete Category", "Delete \(name)"] {
                let d = app.buttons[label].firstMatch
                if d.exists && d.isHittable { d.tap(); break }
            }
            Thread.sleep(forTimeInterval: 0.8)
        }
    }

    /// Goal 1c: my mistake made "FrankHouse"; delete it, add Frank and House properly, drop the ones I don't need.
    func test03_fixCategories() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        deleteCategory("FrankHouse", shot: "03a-delete-frankhouse")
        snap("03b-after-delete-frankhouse")
        app.swipeDown(velocity: .slow); app.swipeDown(velocity: .slow)
        for (i, name) in ["Frank", "House"].enumerated() {
            coordTap(app.buttons["Add Category"].firstMatch)
            Thread.sleep(forTimeInterval: 1)
            tapButton("Create New Category")
            Thread.sleep(forTimeInterval: 1)
            dismissKeyboardTip()
            if name == "Frank" {
                // I'd like a heart for Frank: try the folder icon.
                if tapButton("Icon: Folder") {
                    Thread.sleep(forTimeInterval: 1)
                    snap("03c-icon-picker")
                    dump("icon picker")
                    let heart = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'heart'")).firstMatch
                    if heart.exists {
                        print("REVIEW: heart icon \(heart.label)")
                        if !heart.isHittable { coordTap(heart) } else { heart.tap() }
                        Thread.sleep(forTimeInterval: 0.8)
                    } else {
                        print("REVIEW: no heart icon")
                    }
                    snap("03d-after-icon")
                    dump("after icon")
                }
            }
            let field = app.textFields["Category name"].firstMatch
            if field.waitForExistence(timeout: 3) {
                field.tap()
                dismissKeyboardTip()
                field.typeText(name)
                snap("03e-\(i)-typed")
                var target: XCUIElement? = nil
                for e in app.buttons.allElementsBoundByIndex where e.label == "Add Category" && e.frame.width > 60 { target = e }
                if let t = target { t.tap() } else { print("REVIEW: no in-sheet Add Category") }
                Thread.sleep(forTimeInterval: 1)
                snap("03f-\(i)-added")
            }
            tapButton("Done")
            Thread.sleep(forTimeInterval: 1)
        }
        snap("03g-after-adds")
        for name in ["Work", "Fitness", "Study"] { deleteCategory(name, shot: "03h-delete-\(name)") }
        snap("03i-after-deletes")
        tapButton("Done Editing")
        Thread.sleep(forTimeInterval: 1)
        app.swipeDown(velocity: .slow)
        snap("03j-home")
        app.swipeUp(velocity: .slow)
        snap("03k-home-scrolled")
    }

    func cards() -> [String] {
        app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.hasPrefix("Open ") }
    }

    /// Goal 1d: tidy up. Remove FrankHouse again, and Work, Fitness, Study.
    func test04_cleanup() {
        app.launch()
        dismissTour()
        print("REVIEW: cards at start \(cards())")
        snap("04a-start")
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 0.8)
        for name in ["FrankHouse", "Work", "Fitness", "Study"] {
            let b = app.buttons["Delete \(name)"].firstMatch
            guard b.waitForExistence(timeout: 2) else { print("REVIEW: no Delete \(name)"); continue }
            var tries = 0
            while (!b.isHittable || b.frame.midY > 700 || b.frame.midY < 150) && tries < 8 {
                if b.frame.midY > 400 { app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow) } else { app.scrollViews.element(boundBy: 1).swipeDown(velocity: .slow) }
                tries += 1
            }
            print("REVIEW: Delete \(name) hittable=\(b.isHittable) y=\(b.frame.midY)")
            if !b.isHittable { continue }
            b.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("04b-confirm-\(name)")
            let d = app.buttons["Delete Category"].firstMatch
            if d.waitForExistence(timeout: 2) && d.isHittable { d.tap() } else { print("REVIEW: no confirm for \(name)") }
            Thread.sleep(forTimeInterval: 1.2)
        }
        snap("04c-after-deletes")
        tapButton("Done Editing")
        Thread.sleep(forTimeInterval: 1)
        print("REVIEW: cards at end \(cards())")
        snap("04d-home")
    }

    func dumpAll(_ tag: String) {
        guard let snap = try? app.snapshot() else { print("REVIEW: [\(tag)] no snapshot"); return }
        var buttons: [String] = [], texts: [String] = [], fields: [String] = []
        func walk(_ e: XCUIElementSnapshot) {
            switch e.elementType {
            case .button: buttons.append(e.label)
            case .staticText: if !e.label.isEmpty { texts.append(e.label) }
            case .textField, .textView: fields.append("\(e.identifier)|\(e.placeholderValue ?? "")|\((e.value as? String) ?? "")")
            default: break
            }
            for c in e.children { walk(c) }
        }
        walk(snap)
        print("REVIEW: [\(tag)] buttons: \(buttons)")
        print("REVIEW: [\(tag)] texts: \(texts)")
        print("REVIEW: [\(tag)] fields: \(fields)")
    }

    /// Goal 2a: open Frank and look at how to add a task.
    func test05_frankFirstTask() {
        app.launch()
        dismissTour()
        let card = app.buttons["Open Frank, no tasks yet"].firstMatch
        if card.waitForExistence(timeout: 3) {
            var tries = 0
            while (!card.isHittable || card.frame.midY > 650) && tries < 6 { app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow); tries += 1 }
            card.tap()
        }
        Thread.sleep(forTimeInterval: 1)
        snap("05a-frank-open")
        dumpAll("frank open")
        if tapButton("Add task") {
            Thread.sleep(forTimeInterval: 1)
            dismissKeyboardTip()
            snap("05b-add-task")
            dumpAll("add task")
            let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
            field.typeText("Frank's heart pills 8am and 8pm every day")
            Thread.sleep(forTimeInterval: 1)
            snap("05c-typed")
            dumpAll("typed")
            let sparkle = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'sparkle' OR identifier CONTAINS[c] 'sparkle' OR label CONTAINS[c] 'Smart'")).firstMatch
            if sparkle.exists {
                print("REVIEW: sparkle button '\(sparkle.label)' id '\(sparkle.identifier)' hittable \(sparkle.isHittable)")
                if sparkle.isHittable { sparkle.tap() } else { coordTap(sparkle) }
                Thread.sleep(forTimeInterval: 4)
                snap("05d-after-sparkles")
                dumpAll("after sparkles")
            } else {
                print("REVIEW: no sparkles button; pressing return")
                field.typeText("\n")
                Thread.sleep(forTimeInterval: 1)
                snap("05d-after-return")
                dumpAll("after return")
            }
        }
    }

    /// Brings an element into the middle of the screen with short swipes on the week's scroll view.
    func bringIntoView(_ e: XCUIElement, maxTries: Int = 8) {
        var tries = 0
        let sv = app.scrollViews.element(boundBy: 1)
        while tries < maxTries && e.exists && (!e.isHittable || e.frame.midY > 680 || e.frame.midY < 180) {
            if e.frame.midY > 430 { sv.swipeUp(velocity: .slow) } else { sv.swipeDown(velocity: .slow) }
            tries += 1
        }
    }

    func openCard(_ name: String) {
        let open = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if open.waitForExistence(timeout: 2) { bringIntoView(open); open.tap(); Thread.sleep(forTimeInterval: 0.8) }
    }

    /// Adds one task through Smart Add, the way the tour showed, and snaps the result.
    func smartAdd(_ text: String, shot: String) {
        let add = app.buttons["Add task"].firstMatch
        let existing = app.textFields["Add task"].firstMatch
        if existing.exists && existing.isHittable {
            existing.tap()
        } else {
            if !add.waitForExistence(timeout: 3) { print("REVIEW: no Add task for \(text)"); return }
            bringIntoView(add)
            add.tap()
        }
        Thread.sleep(forTimeInterval: 0.8)
        dismissKeyboardTip()
        let field = app.textFields["Add task"].firstMatch
        field.typeText(text)
        Thread.sleep(forTimeInterval: 0.5)
        snap("\(shot)-typed")
        let sparkle = app.buttons["Smart Add"].firstMatch
        if sparkle.exists && sparkle.isHittable { sparkle.tap() } else { print("REVIEW: no Smart Add for \(text)"); field.typeText("\n") }
        Thread.sleep(forTimeInterval: 4)
        snap("\(shot)-result")
        dumpAll(shot)
    }

    /// Goal 2b: look at what the pills became, make it twice a day, then add the rest of Frank's routine.
    func test06_frankRoutine() {
        app.launch()
        dismissTour()
        snap("06a-start")
        dumpAll("start")
        if !app.buttons["Add task"].exists { openCard("Frank") }
        snap("06b-frank")
        // The pills: open the goal and see all of it.
        let editGoal = app.buttons["Edit goal"].firstMatch
        if !app.buttons["Save Goal"].exists && editGoal.exists { bringIntoView(editGoal); editGoal.tap(); Thread.sleep(forTimeInterval: 1) }
        let save = app.buttons["Save Goal"].firstMatch
        let target = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        if target.waitForExistence(timeout: 3) {
            bringIntoView(target)
            snap("06c-pills-goal-editor-top")
            target.tap()
            target.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3) + "2")
            Thread.sleep(forTimeInterval: 0.5)
            snap("06d-pills-target-2")
            bringIntoView(save)
            snap("06e-pills-editor-bottom")
            if save.isHittable { save.tap() }
            Thread.sleep(forTimeInterval: 1)
            snap("06f-pills-saved")
            dumpAll("pills saved")
        } else { print("REVIEW: no Target field") }
        smartAdd("Check Frank's blood pressure every morning", shot: "06g-bp")
        if app.buttons["Save Goal"].exists { snap("06g-bp-editor"); let s2 = app.buttons["Save Goal"].firstMatch; bringIntoView(s2); s2.tap(); Thread.sleep(forTimeInterval: 1) }
        smartAdd("Cardiologist Dr. Patel Thursday Jan 21 at 10:30", shot: "06h-cardio")
        if app.buttons["Save Goal"].exists { let s2 = app.buttons["Save Goal"].firstMatch; bringIntoView(s2); s2.tap(); Thread.sleep(forTimeInterval: 1) }
        smartAdd("Refill Frank's prescription every month", shot: "06i-refill")
        if app.buttons["Save Goal"].exists { let s2 = app.buttons["Save Goal"].firstMatch; bringIntoView(s2); s2.tap(); Thread.sleep(forTimeInterval: 1) }
        smartAdd("Weigh Frank every Monday", shot: "06j-weigh")
        if app.buttons["Save Goal"].exists { let s2 = app.buttons["Save Goal"].firstMatch; bringIntoView(s2); s2.tap(); Thread.sleep(forTimeInterval: 1) }
        // Put the keyboard away and look at the whole card.
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1)
        let frankTitle = app.staticTexts["Frank"].firstMatch
        bringIntoView(frankTitle)
        snap("06k-frank-card-1")
        app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow)
        snap("06l-frank-card-2")
        app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow)
        snap("06m-frank-card-3")
        dumpAll("frank card")
    }

    func saveGoalIfOpen(_ shot: String) {
        let s2 = app.buttons["Save Goal"].firstMatch
        if s2.exists { bringIntoView(s2); snap(shot); if s2.isHittable { s2.tap() }; Thread.sleep(forTimeInterval: 1) }
    }

    /// Goal 2c: the rest of Frank's routine (the blood pressure was added already).
    func test07_frankRest() {
        app.launch()
        dismissTour()
        snap("07a-start")
        dumpAll("start")
        if !app.buttons["Add task"].exists { openCard("Frank") }
        saveGoalIfOpen("07b-bp-editor")
        snap("07c-after-bp-save")
        smartAdd("Cardiologist Dr. Patel Thursday Jan 21 at 10:30", shot: "07d-cardio")
        saveGoalIfOpen("07d-cardio-editor")
        smartAdd("Refill Frank's prescription every month", shot: "07e-refill")
        saveGoalIfOpen("07e-refill-editor")
        smartAdd("Weigh Frank every Monday", shot: "07f-weigh")
        saveGoalIfOpen("07f-weigh-editor")
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1)
        let frankTitle = app.staticTexts["Frank"].firstMatch
        bringIntoView(frankTitle)
        snap("07g-frank-card-1")
        app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow)
        snap("07h-frank-card-2")
        app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow)
        snap("07i-frank-card-3")
        dumpAll("frank card")
    }

    /// Goal 2d: accept the cardiologist's date, then the refill and the weigh-in.
    func test08_frankRest2() {
        app.launch()
        dismissTour()
        if !app.buttons["Add task"].exists && !app.textFields["Add task"].exists { openCard("Frank") }
        let setDate = app.buttons["Set date to Thursday, January 21"].firstMatch
        if setDate.waitForExistence(timeout: 2) {
            bringIntoView(setDate)
            snap("08a-cardio-question")
            setDate.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("08b-cardio-date-set")
            dumpAll("cardio date set")
        } else { print("REVIEW: no Set date button now"); snap("08a-no-set-date") }
        smartAdd("Refill Frank's prescription every month", shot: "08c-refill")
        saveGoalIfOpen("08c-refill-editor")
        smartAdd("Weigh Frank every Monday", shot: "08d-weigh")
        saveGoalIfOpen("08d-weigh-editor")
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1)
        let frankTitle = app.staticTexts["Frank"].firstMatch
        bringIntoView(frankTitle)
        snap("08e-frank-card-1")
        app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow)
        snap("08f-frank-card-2")
        app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow)
        snap("08g-frank-card-3")
        dumpAll("frank card")
    }

    /// Goal 2e: make the refill monthly, and try to get the 10:30 back on the cardiologist.
    func test09_fixRefillAndTime() {
        app.launch()
        dismissTour()
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1)
        if !app.buttons["Add task"].exists { openCard("Frank") }
        // The refill: tap the icons at its end, as the tour said.
        let refillOpts = app.buttons.matching(NSPredicate(format: "label == 'Task options: Checkbox, Carry Over'")).firstMatch
        if refillOpts.waitForExistence(timeout: 3) {
            bringIntoView(refillOpts)
            snap("09a-refill-before")
            refillOpts.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("09b-refill-options")
            dumpAll("refill options")
            let monthly = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'month'")).firstMatch
            if monthly.exists {
                print("REVIEW: monthly option '\(monthly.label)'")
                monthly.tap()
                Thread.sleep(forTimeInterval: 1)
                snap("09c-refill-monthly")
                dumpAll("refill monthly")
            } else {
                let rep = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Repeat'")).firstMatch
                if rep.exists { print("REVIEW: repeat option '\(rep.label)'"); rep.tap(); Thread.sleep(forTimeInterval: 1); snap("09c-refill-repeat"); dumpAll("refill repeat") }
            }
        } else { print("REVIEW: no refill options button") }
        // Close any open menu or sheet.
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("09d-after-refill")
        // The cardiologist's time: look in its date.
        let cdate = app.buttons["Change date of Cardiologist Dr. Patel"].firstMatch
        if cdate.waitForExistence(timeout: 3) {
            bringIntoView(cdate)
            cdate.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("09e-cardio-date-picker")
            dumpAll("cardio date picker")
            app.swipeUp(velocity: .slow)
            snap("09f-cardio-date-picker-2")
            for label in ["Cancel", "Done", "Close"] {
                let b = app.buttons[label].firstMatch
                if b.exists && b.isHittable { b.tap(); break }
            }
            Thread.sleep(forTimeInterval: 1)
        }
        // Tap the name to put the time back.
        let title = app.staticTexts["Cardiologist Dr. Patel"].firstMatch
        if title.waitForExistence(timeout: 2) {
            bringIntoView(title)
            title.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("09g-cardio-tap-name")
            dumpAll("cardio tap name")
        }
    }

    /// Goal 2f: refill back to a checkbox, given a date that repeats monthly; 10:30 back in the cardiologist's name.
    func test10_refillMonthlyAndName() {
        app.launch()
        dismissTour()
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1)
        if !app.buttons["Add task"].exists { openCard("Frank") }
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options: List'")).firstMatch
        if opts.waitForExistence(timeout: 3) {
            bringIntoView(opts)
            opts.tap()
            Thread.sleep(forTimeInterval: 1)
            let cb = app.buttons["Checkbox"].firstMatch
            if cb.exists && cb.isHittable { cb.tap(); Thread.sleep(forTimeInterval: 0.8) }
            snap("10a-refill-checkbox")
            let addDate = app.buttons["Add a date"].firstMatch
            if addDate.exists && addDate.isHittable {
                addDate.tap()
                Thread.sleep(forTimeInterval: 1)
                snap("10b-refill-date-picker")
                dumpAll("refill date picker")
                let day = app.buttons["Friday, January 22"].firstMatch
                if day.exists && day.isHittable { day.tap(); Thread.sleep(forTimeInterval: 0.6) }
                let rep = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Repeat'")).firstMatch
                if rep.exists && rep.isHittable {
                    rep.tap()
                    Thread.sleep(forTimeInterval: 1)
                    snap("10c-refill-repeat-menu")
                    dumpAll("repeat menu")
                    let monthly = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Month'")).firstMatch
                    if monthly.exists && monthly.isHittable { print("REVIEW: choosing \(monthly.label)"); monthly.tap(); Thread.sleep(forTimeInterval: 0.8) }
                }
                snap("10d-refill-monthly-chosen")
                dumpAll("monthly chosen")
                let set = app.buttons["Set"].firstMatch
                if set.exists && set.isHittable { set.tap(); Thread.sleep(forTimeInterval: 1) }
                snap("10e-refill-after-set")
                dumpAll("after set")
            } else { print("REVIEW: no Add a date") }
            let done = app.buttons["Done"].firstMatch
            if done.exists && done.isHittable { done.tap(); Thread.sleep(forTimeInterval: 0.8) }
        } else { print("REVIEW: no list options") }
        snap("10f-after-refill")
        let title = app.staticTexts["Cardiologist Dr. Patel"].firstMatch
        if title.waitForExistence(timeout: 2) {
            bringIntoView(title)
            title.tap()
            Thread.sleep(forTimeInterval: 1)
            let f = app.textFields["Task name"].firstMatch
            if f.exists {
                f.typeText(" at 10:30")
                Thread.sleep(forTimeInterval: 0.5)
                snap("10g-cardio-name-typed")
                print("REVIEW: name now '\((f.value as? String) ?? "")'")
                tapButton("Save Name")
                Thread.sleep(forTimeInterval: 1)
                snap("10h-cardio-name-saved")
            }
        }
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap(); Thread.sleep(forTimeInterval: 0.8) }
        dumpAll("next week frank")
        tapButton("Back to This Week")
        Thread.sleep(forTimeInterval: 1)
        let frankTitle = app.staticTexts["Frank"].firstMatch
        bringIntoView(frankTitle)
        snap("10i-this-week-frank-1")
        app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow)
        snap("10j-this-week-frank-2")
        dumpAll("this week frank")
    }

    /// Goal 2g: second and third tries at a monthly date for the refill; then the cardiologist's name.
    func test11_refillDateRetry() {
        app.launch()
        dismissTour()
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1)
        if !app.buttons["Add task"].exists { openCard("Frank") }
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options: Checkbox, Carry Over'")).firstMatch
        if opts.waitForExistence(timeout: 3) {
            bringIntoView(opts)
            opts.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("11a-refill-options")
            let addDate = app.buttons["Add a date"].firstMatch
            if addDate.exists && addDate.isHittable {
                addDate.tap()
                Thread.sleep(forTimeInterval: 2)
                snap("11b-refill-date-picker-try2")
                // Try 2: scroll the calendar.
                let jan22 = app.buttons["Friday, January 22"].firstMatch
                print("REVIEW: Jan 22 hittable=\(jan22.isHittable) frame=\(jan22.frame)")
                let origin = app.coordinate(withNormalizedOffset: .zero)
                origin.withOffset(CGVector(dx: 160, dy: 320)).press(forDuration: 0.1, thenDragTo: origin.withOffset(CGVector(dx: 160, dy: 170)))
                Thread.sleep(forTimeInterval: 1)
                snap("11c-refill-date-picker-swiped")
                print("REVIEW: Jan 22 after swipe hittable=\(jan22.isHittable) frame=\(jan22.frame)")
                if jan22.isHittable { jan22.tap(); Thread.sleep(forTimeInterval: 0.8); snap("11d-jan22-picked") }
                else {
                    // Try 3: the Week tab.
                    let wk = app.buttons["Week"].firstMatch
                    if wk.exists { coordTap(wk); Thread.sleep(forTimeInterval: 1); snap("11d-week-tab"); dumpAll("week tab") }
                }
                let rep = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Repeat'")).firstMatch
                if rep.exists && rep.isHittable {
                    rep.tap()
                    Thread.sleep(forTimeInterval: 1)
                    let monthly = app.buttons["Every Month"].firstMatch
                    if monthly.exists && monthly.isHittable { monthly.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: Every Month not hittable") }
                }
                snap("11e-monthly-chosen")
                dumpAll("monthly chosen")
                let set = app.buttons["Set"].firstMatch
                print("REVIEW: Set enabled=\(set.isEnabled)")
                if set.exists && set.isHittable && set.isEnabled { set.tap(); Thread.sleep(forTimeInterval: 1) }
                else { tapButton("Cancel"); Thread.sleep(forTimeInterval: 1) }
                snap("11f-after-set")
            }
            let done = app.buttons["Done"].firstMatch
            if done.exists && done.isHittable { done.tap(); Thread.sleep(forTimeInterval: 0.8) }
        }
        // The cardiologist's time, in its name.
        let title = app.staticTexts["Cardiologist Dr. Patel"].firstMatch
        if title.waitForExistence(timeout: 2) {
            bringIntoView(title)
            title.tap()
            Thread.sleep(forTimeInterval: 1)
            let f = app.textFields["Task name"].firstMatch
            if f.exists {
                f.typeText(" at 10:30")
                Thread.sleep(forTimeInterval: 0.5)
                snap("11g-cardio-name-typed")
                print("REVIEW: name now '\((f.value as? String) ?? "")'")
                tapButton("Save Name")
                Thread.sleep(forTimeInterval: 1)
                snap("11h-cardio-name-saved")
            }
        }
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap(); Thread.sleep(forTimeInterval: 0.8) }
        let frankTitle = app.staticTexts["Frank"].firstMatch
        bringIntoView(frankTitle)
        app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow)
        snap("11i-next-week-frank")
        dumpAll("next week frank")
        tapButton("Back to This Week")
        Thread.sleep(forTimeInterval: 1)
        bringIntoView(app.staticTexts["Frank"].firstMatch)
        snap("11j-this-week-frank-1")
        app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow)
        snap("11k-this-week-frank-2")
        dumpAll("this week frank")
    }

    /// Answers the app's date question and its "moved" note the way I would.
    func acceptDateQuestion(_ shot: String) {
        let q = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Set date to' OR label BEGINSWITH 'Set day to'")).firstMatch
        if q.exists {
            print("REVIEW: date question '\(q.label)'")
            bringIntoView(q)
            if q.isHittable { q.tap() } else { coordTap(q) }
            Thread.sleep(forTimeInterval: 1.2)
            snap(shot)
            dumpAll(shot)
            for label in ["OK", "Back to This Week"] {
                let b = app.buttons[label].firstMatch
                if b.exists && b.isHittable { print("REVIEW: tapping \(label) on note"); b.tap(); Thread.sleep(forTimeInterval: 1); break }
            }
        }
    }

    /// Goals 3 and 4: the House list, then Frank's two pills today.
    func test12_houseAndPills() {
        app.launch()
        dismissTour()
        openCard("House")
        snap("12a-house-open")
        smartAdd("Water the plants Tuesday and Friday", shot: "12b-plants")
        saveGoalIfOpen("12b-plants-editor")
        acceptDateQuestion("12b-plants-date")
        smartAdd("Trash out Wednesday night", shot: "12c-trash")
        saveGoalIfOpen("12c-trash-editor")
        acceptDateQuestion("12c-trash-date")
        smartAdd("Call the plumber about the drip", shot: "12d-plumber")
        saveGoalIfOpen("12d-plumber-editor")
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1)
        bringIntoView(app.staticTexts["House"].firstMatch)
        snap("12e-house-card-1")
        app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow)
        snap("12f-house-card-2")
        dumpAll("house card")
        // Goal 4: this morning's pill, then this evening's.
        if !app.buttons["Add 1"].exists { openCard("Frank") }
        let plus = app.buttons["Add 1"].firstMatch
        if plus.waitForExistence(timeout: 3) {
            bringIntoView(plus)
            snap("12g-pills-before")
            plus.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("12h-pills-morning")
            dumpAll("pills morning")
            if plus.isHittable { plus.tap() } else { coordTap(plus) }
            Thread.sleep(forTimeInterval: 1)
            snap("12i-pills-evening")
            dumpAll("pills evening")
        } else { print("REVIEW: no Add 1") }
    }

    func closeMenus() {
        for label in ["Done", "Cancel"] {
            let b = app.buttons[label].firstMatch
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.8); return }
        }
        let dismiss = app.otherElements["PopoverDismissRegion"].firstMatch
        if dismiss.exists { dismiss.tap(); Thread.sleep(forTimeInterval: 0.8) }
    }

    /// Goals 4 and 5: undo my slip on the plants, mark Frank's two pills, then look for an 8 PM reminder.
    func test13_pillsAndReminder() {
        app.launch()
        dismissTour()
        // My slip: those two taps went on the plants.
        if !app.buttons["Remove 1"].exists { openCard("House") }
        let minus = app.buttons["Remove 1"].firstMatch
        if minus.waitForExistence(timeout: 2) {
            bringIntoView(minus)
            minus.tap(); Thread.sleep(forTimeInterval: 0.6)
            if minus.isHittable { minus.tap() } else { coordTap(minus) }
            Thread.sleep(forTimeInterval: 0.8)
            snap("13a-plants-undone")
        }
        tapButton("Close House")
        Thread.sleep(forTimeInterval: 0.8)
        openCard("Frank")
        let plus = app.buttons["Add 1"].firstMatch
        if plus.waitForExistence(timeout: 3) {
            bringIntoView(plus)
            snap("13b-pills-before")
            plus.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("13c-pills-morning")
            if plus.isHittable { plus.tap() } else { coordTap(plus) }
            Thread.sleep(forTimeInterval: 1)
            snap("13d-pills-evening")
            dumpAll("pills evening")
        }
        // Goal 5, try 1: the icons at the end of the pills.
        let opts = app.buttons["Task options: Goal, Repeating"].firstMatch
        if opts.exists { bringIntoView(opts); opts.tap(); Thread.sleep(forTimeInterval: 1); snap("13e-reminder-try1-options"); dumpAll("try1 options"); closeMenus() }
        // Try 2: long-press the pills.
        let name = app.staticTexts["Frank's heart pills 8am and 8pm"].firstMatch
        if name.exists { bringIntoView(name); name.press(forDuration: 1.2); Thread.sleep(forTimeInterval: 1); snap("13f-reminder-try2-longpress"); dumpAll("try2 longpress"); closeMenus() }
        // Try 3: the goal's own editor.
        let eg = app.buttons["Edit goal"].firstMatch
        if eg.exists { bringIntoView(eg); eg.tap(); Thread.sleep(forTimeInterval: 1); snap("13g-reminder-try3-editor"); dumpAll("try3 editor"); let c = app.buttons["Cancel editing goal"].firstMatch; if c.exists { bringIntoView(c); c.tap() }; Thread.sleep(forTimeInterval: 0.8) }
        // Try 4: Settings, and Help there.
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        snap("13h-settings-1")
        dumpAll("settings")
        app.swipeUp(velocity: .slow)
        snap("13i-settings-2")
        app.swipeUp(velocity: .slow)
        snap("13j-settings-3")
        dumpAll("settings bottom")
    }

    /// Goal 5 (Help) and goal 6: look in Help for reminders, then put the bake sale in Church.
    func test14_helpAndBakeSale() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        var help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Help'")).firstMatch
        var tries = 0
        while !(help.exists && help.isHittable) && tries < 8 { app.swipeUp(velocity: .slow); tries += 1; help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Help'")).firstMatch }
        snap("14a-settings-bottom")
        dumpAll("settings bottom")
        if help.exists && help.isHittable {
            print("REVIEW: Help button '\(help.label)'")
            help.tap()
            Thread.sleep(forTimeInterval: 1.2)
            snap("14b-help-1")
            dumpAll("help 1")
            // Look for anything about reminders.
            let rem = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'remind' OR label CONTAINS[c] 'notif'")).firstMatch
            if rem.exists { print("REVIEW: help topic '\(rem.label)'"); bringIntoView(rem); if rem.isHittable { rem.tap(); Thread.sleep(forTimeInterval: 1); snap("14c-help-reminders"); dumpAll("help reminders") } }
            else {
                for k in 0..<4 { app.swipeUp(velocity: .slow); snap("14c-help-scroll\(k)") }
                dumpAll("help scrolled")
            }
        } else { print("REVIEW: no Help in Settings") }
        // Close Settings / Help.
        for _ in 0..<3 {
            if app.buttons["Back"].exists && app.buttons["Back"].isHittable { app.buttons["Back"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        }
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap(); Thread.sleep(forTimeInterval: 1) }
        // Goal 6.
        let closeAll = app.buttons["Close all cards"].firstMatch
        if closeAll.exists && closeAll.isHittable { closeAll.tap(); Thread.sleep(forTimeInterval: 1) }
        openCard("Church")
        smartAdd("Bake sale Saturday Feb 20, bring 2 pies", shot: "14d-bakesale")
        saveGoalIfOpen("14d-bakesale-editor")
        let q = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Set date to' OR label BEGINSWITH 'Set day to'")).firstMatch
        if q.exists {
            print("REVIEW: date question '\(q.label)'")
            bringIntoView(q)
            q.tap()
            Thread.sleep(forTimeInterval: 1.2)
            snap("14e-bakesale-moved-note")
            dumpAll("bakesale moved")
            let ok = app.buttons["OK"].firstMatch
            if ok.exists && ok.isHittable { ok.tap(); Thread.sleep(forTimeInterval: 1) }
            snap("14f-bakesale-in-its-week")
            dumpAll("bakesale week")
        }
        tapButton("Back to This Week")
        Thread.sleep(forTimeInterval: 1)
        snap("14g-back-this-week")
    }

    /// Goals 7 and 8: Monday, Jan 18. Look at the week, weigh Frank, then delete the blood pressure by accident and get it back.
    func test15_monday() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 2)
        snap("15a-monday-open")
        dumpAll("monday open")
        // Whatever note shows first, read it, then close it.
        for label in ["OK", "Done", "Got It", "Close"] {
            let b = app.buttons[label].firstMatch
            if b.exists && b.isHittable { print("REVIEW: closing first note with \(label)"); b.tap(); Thread.sleep(forTimeInterval: 1); break }
        }
        snap("15b-monday-home")
        tapButton("Open all cards")
        Thread.sleep(forTimeInterval: 1)
        app.scrollViews.element(boundBy: 1).swipeDown(velocity: .fast)
        snap("15c-all-1")
        for k in 2...6 { app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow); snap("15c-all-\(k)") }
        dumpAll("all open")
        // The day strip: Thursday.
        let strip = app.buttons["Week days"].firstMatch
        if strip.exists { strip.tap(); Thread.sleep(forTimeInterval: 1); snap("15d-day-strip"); dumpAll("day strip"); closeMenus() }
        // Weigh Frank.
        let weigh = app.buttons["Complete Weigh Frank"].firstMatch
        if weigh.waitForExistence(timeout: 2) { bringIntoView(weigh); weigh.tap(); Thread.sleep(forTimeInterval: 1); snap("15e-weighed"); }
        else { print("REVIEW: no Weigh Frank this Monday") }
        // Goal 8: a slip of the finger on the blood pressure.
        let bp = app.staticTexts["Check Frank's blood pressure"].firstMatch
        if bp.exists {
            bringIntoView(bp)
            snap("15f-bp-before")
            bp.swipeLeft()
            Thread.sleep(forTimeInterval: 1)
            snap("15g-bp-swiped")
            dumpAll("bp swiped")
            let del = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete' OR identifier == 'trash'")).firstMatch
            if del.exists && del.isHittable { print("REVIEW: tapping \(del.label)"); del.tap(); Thread.sleep(forTimeInterval: 0.8); snap("15h-bp-deleted"); dumpAll("bp deleted") }
            let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Undo'")).firstMatch
            if undo.exists && undo.isHittable { print("REVIEW: undo '\(undo.label)'"); undo.tap(); Thread.sleep(forTimeInterval: 1); snap("15i-bp-undone"); dumpAll("bp undone") }
            else { print("REVIEW: no Undo visible") }
        }
    }

    /// Goals 7–9a, Monday Jan 18: weigh Frank, the blood-pressure slip and its undo, and the refill pickup in the week of Feb 22.
    func test16_mondayCont() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1.5)
        let close = app.buttons["Close"].firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1) }
        openCard("Frank")
        let weigh = app.buttons["Complete Weigh Frank"].firstMatch
        if weigh.waitForExistence(timeout: 2) { bringIntoView(weigh); snap("16a-weigh-before"); weigh.tap(); Thread.sleep(forTimeInterval: 1); snap("16b-weighed") }
        else { print("REVIEW: no Weigh Frank") }
        let bp = app.staticTexts["Check Frank's blood pressure"].firstMatch
        if bp.waitForExistence(timeout: 2) {
            bringIntoView(bp)
            snap("16c-bp-before")
            bp.swipeLeft()
            Thread.sleep(forTimeInterval: 1)
            snap("16d-bp-swiped")
            dumpAll("bp swiped")
            let del = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete' OR identifier == 'trash'")).firstMatch
            if del.exists && del.isHittable { print("REVIEW: tapping \(del.label)"); del.tap(); Thread.sleep(forTimeInterval: 0.6); snap("16e-bp-deleted"); dumpAll("bp deleted") }
            else { print("REVIEW: no delete after swipe") }
            let undo = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Undo'")).firstMatch
            if undo.exists && undo.isHittable { print("REVIEW: undo '\(undo.label)'"); undo.tap(); Thread.sleep(forTimeInterval: 1); snap("16f-bp-undone"); dumpAll("bp undone") }
            else { print("REVIEW: no Undo visible") }
        }
        // Goal 9a: the week I come home.
        tapButton("Go to week")
        Thread.sleep(forTimeInterval: 1.2)
        snap("16g-go-to-week")
        dumpAll("go to week")
        let wk = app.buttons["Week"].firstMatch
        if wk.exists && wk.isHittable { wk.tap(); Thread.sleep(forTimeInterval: 1); snap("16h-go-to-week-weeks"); dumpAll("weeks tab") }
    }

    /// Goal 9a, Monday Jan 18: put "Pick up Frank's refill" in the week of Feb 22.
    func test17_refillPickup() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1.5)
        let close = app.buttons["Close"].firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1) }
        tapButton("Go to week")
        Thread.sleep(forTimeInterval: 1.2)
        let feb22 = app.buttons["Week of February 22, 2027"].firstMatch
        if feb22.waitForExistence(timeout: 3) {
            if !feb22.isHittable { app.swipeUp(velocity: .slow) }
            feb22.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("17a-feb22-picked")
            tapButton("Go")
            Thread.sleep(forTimeInterval: 1.5)
        }
        snap("17b-week-of-feb22")
        dumpAll("feb22 week")
        openCard("Frank")
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 3) {
            bringIntoView(add)
            add.tap()
            Thread.sleep(forTimeInterval: 0.8)
            dismissKeyboardTip()
            let field = app.textFields["Add task"].firstMatch
            snap("17c-add-field")
            print("REVIEW: placeholder '\(field.placeholderValue ?? "")'")
            field.typeText("Pick up Frank's refill\n")
            Thread.sleep(forTimeInterval: 1)
            snap("17d-refill-pickup-added")
            dumpAll("pickup added")
        }
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        bringIntoView(app.staticTexts["Frank"].firstMatch)
        snap("17e-feb22-frank-1")
        app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow)
        snap("17f-feb22-frank-2")
        app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow)
        snap("17g-feb22-frank-3")
        dumpAll("feb22 frank")
        tapButton("Back to This Week")
        Thread.sleep(forTimeInterval: 1)
        snap("17h-back-this-week")
    }

    /// Goal 9a again, Monday Jan 18: my tap missed the week, so the pickup landed in this week. Move it by deleting it here and adding it in Feb 22's week.
    func test18_refillPickupRetry() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1.5)
        let close = app.buttons["Close"].firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1) }
        openCard("Frank")
        let stray = app.staticTexts["Pick up Frank's refill"].firstMatch
        if stray.waitForExistence(timeout: 2) {
            bringIntoView(stray)
            stray.swipeLeft()
            Thread.sleep(forTimeInterval: 1)
            let del = app.buttons["Delete Pick up Frank's refill"].firstMatch
            if del.exists && del.isHittable { del.tap(); Thread.sleep(forTimeInterval: 1) }
            snap("18a-stray-removed")
        }
        tapButton("Go to week")
        Thread.sleep(forTimeInterval: 1.2)
        let feb22 = app.buttons["Week of February 22, 2027"].firstMatch
        let origin = app.coordinate(withNormalizedOffset: .zero)
        var tries = 0
        while feb22.exists && (!feb22.isHittable || feb22.frame.midY > 700) && tries < 8 {
            origin.withOffset(CGVector(dx: 200, dy: 640)).press(forDuration: 0.1, thenDragTo: origin.withOffset(CGVector(dx: 200, dy: 470)))
            Thread.sleep(forTimeInterval: 0.6); tries += 1
        }
        print("REVIEW: feb22 hittable=\(feb22.isHittable) y=\(feb22.frame.midY) tries=\(tries)")
        snap("18b-feb22-visible")
        if feb22.isHittable { feb22.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("18c-feb22-picked")
        let go = app.buttons["Go"].firstMatch
        if go.exists { print("REVIEW: Go hittable=\(go.isHittable) frame=\(go.frame)"); if go.isHittable { go.tap() } else { coordTap(go) } }
        Thread.sleep(forTimeInterval: 1.5)
        snap("18d-week-of-feb22")
        dumpAll("feb22 week")
        if app.staticTexts["Week of Feb 22, 2027"].exists {
            openCard("Frank")
            let add = app.buttons["Add task"].firstMatch
            if add.waitForExistence(timeout: 3) {
                bringIntoView(add)
                add.tap()
                Thread.sleep(forTimeInterval: 0.8)
                dismissKeyboardTip()
                let field = app.textFields["Add task"].firstMatch
                print("REVIEW: placeholder '\(field.placeholderValue ?? "")'")
                snap("18e-add-field")
                field.typeText("Pick up Frank's refill\n")
                Thread.sleep(forTimeInterval: 1)
                snap("18f-pickup-added")
            }
            let done = app.buttons["Done"].firstMatch
            if done.exists && done.isHittable { done.tap() }
            Thread.sleep(forTimeInterval: 0.8)
            bringIntoView(app.staticTexts["Frank"].firstMatch)
            snap("18g-feb22-frank-1")
            app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow)
            snap("18h-feb22-frank-2")
            dumpAll("feb22 frank")
        }
    }

    /// Goal 9b: home from Phoenix, Monday Feb 22.
    func test19_homeFromPhoenix() {
        launch(on: "2027-02-22")
        Thread.sleep(forTimeInterval: 2)
        snap("19a-home-open")
        dumpAll("home open")
        for tab in ["Done", "Goals", "Carried Over", "Left Behind"] {
            let b = app.buttons[tab].firstMatch
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 1); snap("19b-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))"); dumpAll("last week \(tab)") }
        }
        let close = app.buttons["Close"].firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("19c-home")
        let openAll = app.buttons["Open all cards"].firstMatch
        if openAll.exists && openAll.isHittable { openAll.tap(); Thread.sleep(forTimeInterval: 1) }
        app.scrollViews.element(boundBy: 1).swipeDown(velocity: .fast)
        snap("19d-all-1")
        for k in 2...7 { app.scrollViews.element(boundBy: 1).swipeUp(velocity: .slow); snap("19d-all-\(k)") }
        dumpAll("all cards")
        // The bake sale was last week.
        tapButton("Previous week")
        Thread.sleep(forTimeInterval: 1.2)
        app.scrollViews.element(boundBy: 1).swipeDown(velocity: .fast)
        snap("19e-week-feb15")
        dumpAll("week feb15")
        tapButton("Back to This Week")
        Thread.sleep(forTimeInterval: 1)
        let strip = app.buttons.matching(NSPredicate(format: "identifier == 'Week days'")).firstMatch
        if strip.exists { strip.tap(); Thread.sleep(forTimeInterval: 1); snap("19f-this-week-sheet"); dumpAll("this week sheet")
            let later = app.buttons["Later"].firstMatch
            if later.exists && later.isHittable { later.tap(); Thread.sleep(forTimeInterval: 1); snap("19g-later"); dumpAll("later") }
        }
    }

    /// Goal 9c, Feb 22: read the whole Last Week note, pulled up to full height.
    func test20_lastWeekFull() {
        launch(on: "2027-02-22")
        Thread.sleep(forTimeInterval: 1.5)
        if !app.staticTexts["Last Week"].exists {
            let strip = app.buttons.matching(NSPredicate(format: "identifier == 'Week days'")).firstMatch
            if strip.exists { strip.tap(); Thread.sleep(forTimeInterval: 1); tapButton("Last Week"); Thread.sleep(forTimeInterval: 1.2) }
        }
        let grab = app.buttons["Sheet Grabber"].firstMatch
        if grab.exists {
            let origin = app.coordinate(withNormalizedOffset: .zero)
            origin.withOffset(CGVector(dx: 201, dy: grab.frame.midY)).press(forDuration: 0.2, thenDragTo: origin.withOffset(CGVector(dx: 201, dy: 80)))
            Thread.sleep(forTimeInterval: 1)
        }
        for tab in ["Done", "Goals", "Carried Over", "Left Behind"] {
            let b = app.buttons[tab].firstMatch
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 1); snap("20-lastweek-full-\(tab.replacingOccurrences(of: " ", with: ""))"); dumpAll("full \(tab)") }
        }
    }
}
