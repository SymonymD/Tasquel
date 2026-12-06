import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-tom-1201"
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

    /// Taps a point in screen points.
    func tapAt(_ x: CGFloat, _ y: CGFloat) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0)).withOffset(CGVector(dx: x, dy: y)).tap()
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
        if !tapButton("Skip") { dismissTour() }
        snap("00b-after-first-look")
    }

    func test01_lookAtEdit() {
        app.launch()
        dismissTour()
        snap("01a-home")
        tapButton("Edit")
        snap("01b-edit-mode")
        // Long-press a card to see what it offers
        let work = app.buttons["Open Work, no tasks yet"].firstMatch
        if work.waitForExistence(timeout: 2) {
            work.press(forDuration: 1.2)
            snap("01c-longpress-work")
        }
    }

    func test01b_addCategoryForm() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1.5)
        let add = app.buttons["Add Category"].firstMatch
        print("REVIEW: add frame \(add.frame) hittable \(add.isHittable)")
        if add.isHittable { add.tap() } else { tapAt(272, 814) }
        snap("01d-add-category-form")
    }

    func openAddCategory() {
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1.0)
        let add = app.buttons["Add Category"].firstMatch
        if add.isHittable { add.tap() } else { tapAt(272, 814) }
        Thread.sleep(forTimeInterval: 0.8)
    }

    func test01c_savedAndCreate() {
        app.launch()
        dismissTour()
        openAddCategory()
        app.swipeUp()
        snap("01e-saved-categories-scrolled")
        tapButton("Create New Category")
        snap("01f-create-new-category")
    }

    func dismissKeyboardTip() {
        let c = app.buttons["Continue"].firstMatch
        if c.waitForExistence(timeout: 1) && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    func test01d_iconPicker() {
        app.launch()
        dismissTour()
        openAddCategory()
        tapButton("Create New Category")
        dismissKeyboardTip()
        let name = app.textFields["Category name"].firstMatch
        name.tap()
        name.typeText("Shifts")
        snap("01g-typed-shifts")
        tapButton("Icon: Folder")
        snap("01h-icon-picker")
    }

    func createCategory(_ title: String, icon: String, shot: String) {
        let name = app.textFields["Category name"].firstMatch
        if !name.exists { tapButton("Create New Category") }
        dismissKeyboardTip()
        if !name.waitForExistence(timeout: 2) { return }
        name.tap()
        name.typeText(title)
        let iconBtn = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).firstMatch
        if iconBtn.exists {
            iconBtn.tap(); Thread.sleep(forTimeInterval: 0.6)
            let target = app.buttons[icon].firstMatch
            var tries = 0
            while target.exists && !target.isHittable && tries < 4 {
                app.buttons["Work"].firstMatch.swipeUp(velocity: .slow); tries += 1
            }
            tapButton(icon)
        }
        snap(shot + "-filled")
        let add = app.buttons.matching(NSPredicate(format: "label == 'Add Category' AND enabled == true")).allElementsBoundByIndex.filter { $0.isHittable }
        print("REVIEW: add buttons hittable \(add.count)")
        if let a = add.last { a.tap() }
        snap(shot + "-added")
    }

    func test01e_setUpCategories() {
        app.launch()
        dismissTour()
        openAddCategory()
        createCategory("Shifts", icon: "Heart", shot: "01i-shifts")
        createCategory("Dog", icon: "Pets", shot: "01k-dog")
        tapButton("Done")
        snap("01l-after-adding")
        // Remove the starter cards I don't need
        tapButton("Delete Work")
        snap("01m-delete-work-confirm")
    }

    func test01f_finishCategories() {
        app.launch()
        dismissTour()
        openAddCategory()
        createCategory("Dog", icon: "Pets", shot: "01k-dog")
        let done = app.buttons.matching(identifier: "checkmark").firstMatch
        if done.exists { done.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("01l-after-adding")
        for c in ["Work", "Study", "Appointments"] {
            let d = app.buttons["Delete \(c)"].firstMatch
            if d.waitForExistence(timeout: 2) {
                if d.isHittable { d.tap() } else { d.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
                snap("01m-delete-\(c)")
                // confirm if asked
                for label in ["Delete", "Delete Category", "Remove"] {
                    let b = app.buttons[label].firstMatch
                    if b.waitForExistence(timeout: 1) && b.isHittable { b.tap(); break }
                }
                Thread.sleep(forTimeInterval: 0.8)
            }
        }
        snap("01n-after-deletes")
        tapButton("Done Editing")
        snap("01o-board-set-up")
    }

    func test01g_deleteStarters() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1)
        var first = true
        for c in ["Work", "Study", "Appointments"] {
            let d = app.buttons["Delete \(c)"].firstMatch
            if d.waitForExistence(timeout: 2) {
                if d.isHittable { d.tap() } else { d.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
                Thread.sleep(forTimeInterval: 0.6)
                if first { snap("01m-delete-confirm"); first = false }
                for label in ["Delete", "Delete Category", "Remove", "Delete \(c)"] {
                    let b = app.buttons.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex.filter { $0.isHittable }
                    if let x = b.last { x.tap(); break }
                }
                Thread.sleep(forTimeInterval: 0.8)
            }
        }
        snap("01n-after-deletes")
        let done = app.buttons["Done Editing"].firstMatch
        if done.exists { done.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.5)).tap() }
        snap("01o-board-set-up")
    }

    func openCard(_ name: String) {
        let c = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
        if c.waitForExistence(timeout: 3) { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
        else { print("REVIEW: no card \(name)") }
    }

    func test02a_openShifts() {
        app.launch()
        dismissTour()
        openCard("Shifts")
        snap("02a-shifts-open")
        let fields = app.textFields.allElementsBoundByIndex + app.textViews.allElementsBoundByIndex
        for f in fields { print("REVIEW: field \(f.identifier) ph=\(f.placeholderValue ?? "") frame=\(f.frame)") }
    }

    func focusedField() -> XCUIElement {
        let tf = app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        if tf.exists { return tf }
        let tv = app.textViews.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        if tv.exists { return tv }
        return app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
    }

    func test02b_addShifts() {
        app.launch()
        dismissTour()
        openCard("Shifts")
        tapButton("Add task")
        dismissKeyboardTip()
        Thread.sleep(forTimeInterval: 0.5)
        snap("02b-add-task-field")
        let f = focusedField()
        print("REVIEW: field \(f.elementType.rawValue) ph=\(f.placeholderValue ?? "")")
        f.typeText("Shift Wed 7p-7a")
        Thread.sleep(forTimeInterval: 2.5)
        snap("02c-typed-shift-wed")
        f.typeText("\n")
        Thread.sleep(forTimeInterval: 2.5)
        snap("02d-after-return-shift-wed")
    }

    func test02c_taskOptionsAndSmartAdd() {
        app.launch()
        dismissTour()
        openCard("Shifts")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opts.waitForExistence(timeout: 2) { opts.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("02e-task-options-menu")
        // close it
        tapAt(200, 75)
        Thread.sleep(forTimeInterval: 0.8)
        snap("02e2-after-closing-menu")
        let add = app.textFields["Add task"].firstMatch
        if !add.exists { tapButton("Add task") }
        let f = app.textFields["Add task"].firstMatch
        if f.waitForExistence(timeout: 2) { f.tap() }
        dismissKeyboardTip()
        f.typeText("Shift Thu 7p-7a")
        tapButton("Smart Add")
        Thread.sleep(forTimeInterval: 3.5)
        snap("02f-smart-add-shift-thu")
    }

    /// The options button on the same row as the task called `name`.
    func optionsButton(for name: String) -> XCUIElement? {
        let t = app.staticTexts.matching(NSPredicate(format: "label == %@", name)).firstMatch
        guard t.waitForExistence(timeout: 2) else { print("REVIEW: no task text \(name)"); return nil }
        let y = t.frame.midY
        let all = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        return all.min(by: { abs($0.frame.midY - y) < abs($1.frame.midY - y) })
    }

    func tapPopoverDone() {
        let dones = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.filter { $0.isHittable && $0.frame.width > 150 }
        if let d = dones.first { d.tap() } else { print("REVIEW: no popover Done") }
        Thread.sleep(forTimeInterval: 0.6)
    }

    func setOptions(_ name: String, tap labels: [String], shot: String) {
        guard let o = optionsButton(for: name) else { return }
        o.tap()
        Thread.sleep(forTimeInterval: 0.7)
        for l in labels { tapButton(l); Thread.sleep(forTimeInterval: 0.4) }
        snap(shot)
        tapPopoverDone()
    }

    func hideKeyboard() {
        let k = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if k.exists && k.isHittable { k.tap(); Thread.sleep(forTimeInterval: 0.6) }
    }

    func closeCard(_ name: String) {
        hideKeyboard()
        let c = app.buttons["Close \(name)"].firstMatch
        if c.exists { if c.isHittable { c.tap() } else { c.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() } }
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Adds tasks to a card. smart: tap Smart Add instead of Return.
    func addTasks(card: String, _ items: [(String, Bool)], shot: String) {
        openCard(card)
        let addBtn = app.buttons.matching(NSPredicate(format: "label == 'Add task'")).allElementsBoundByIndex.filter { $0.isHittable }
        if let b = addBtn.first { b.tap() }
        dismissKeyboardTip()
        var i = 0
        for (text, smart) in items {
            i += 1
            let f = app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
            guard f.waitForExistence(timeout: 3) else { print("REVIEW: no focused field for \(text)"); break }
            f.typeText(text)
            Thread.sleep(forTimeInterval: 0.4)
            if smart { tapButton("Smart Add"); Thread.sleep(forTimeInterval: 3.0) }
            else { f.typeText("\n"); Thread.sleep(forTimeInterval: 2.5) }
            snap("\(shot)-\(i)")
            let save = app.buttons["Save Goal"].firstMatch
            if save.exists && save.isHittable {
                save.tap(); Thread.sleep(forTimeInterval: 0.8)
                let add = app.buttons.matching(NSPredicate(format: "label == 'Add task'")).allElementsBoundByIndex.filter { $0.isHittable }
                if let b = add.first { b.tap(); Thread.sleep(forTimeInterval: 0.5) }
            }
        }
        closeCard(card)
    }

    func test02d_fillTheWeek() {
        app.launch()
        dismissTour()
        openCard("Shifts")
        setOptions("Shift Wed 7p-7a", tap: ["Wednesday", "One-Time"], shot: "02g-wed-options")
        setOptions("Shift Thu 7p-7a", tap: ["Thursday", "One-Time"], shot: "02h-thu-options")
        snap("02i-shifts-with-days")
        closeCard("Shifts")
        addTasks(card: "Shifts", [("Shift Saturday 7a-7p", true)], shot: "02j-smart-shift-sat")
        addTasks(card: "Home", [("Pay water bill by the 20th", true)], shot: "02k-smart-water-bill")
        addTasks(card: "Dog", [("Walk Biscuit twice a day", true), ("Call vet about Biscuit's rash", false)], shot: "02l-dog")
        addTasks(card: "Fitness", [("Drink 8 glasses of water every day", true), ("Stretch 10 min after each shift", true)], shot: "02m-fitness")
        snap("02n-board-after-goal2")
    }

    func test02e_restOfWeek() {
        app.launch()
        dismissTour()
        openCard("Home")
        snap("02o-home-open")
        if tapButton("Set Date", timeout: 2) { Thread.sleep(forTimeInterval: 0.8); snap("02o2-water-bill-set-date") }
        closeCard("Home")
        addTasks(card: "Dog", [("Call vet about Biscuit's rash", false)], shot: "02p-dog-vet")
        addTasks(card: "Fitness", [("Stretch 10 min after each shift", true)], shot: "02q-fitness-stretch")
        // Goal 3: meds at 7pm with an alert
        addTasks(card: "Dog", [("Biscuit's meds 7pm every day", true)], shot: "03a-smart-meds")
        openCard("Dog")
        snap("03b-dog-with-meds")
    }

    func test03_medsAlert() {
        app.launch()
        dismissTour()
        openCard("Home")
        let sd = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Set date to'")).firstMatch
        if sd.waitForExistence(timeout: 2) { sd.tap(); Thread.sleep(forTimeInterval: 1.0) }
        snap("02r-water-bill-after-set-date")
        closeCard("Home")
        openCard("Dog")
        setOptions("Biscuit's meds 7pm", tap: [], shot: "03c-meds-options")
        let t = app.staticTexts["Biscuit's meds 7pm"].firstMatch
        if t.exists {
            t.press(forDuration: 1.2)
            snap("03d-meds-longpress")
            // close anything that opened
            tapAt(200, 75)
            Thread.sleep(forTimeInterval: 0.6)
        }
        tapButton("Edit goal")
        snap("03e-meds-edit-goal")
        let cancel = app.buttons["Cancel"].firstMatch
        if cancel.exists && cancel.isHittable { cancel.tap() }
        closeCard("Dog")
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        snap("03f-settings")
        app.swipeUp()
        snap("03g-settings-2")
        app.swipeUp()
        snap("03h-settings-3")
    }

    func test04_swapAndMove() {
        app.launch()
        dismissTour()
        openCard("Shifts")
        setOptions("Shift Thu 7p-7a", tap: ["Friday"], shot: "04a-thu-to-friday-options")
        snap("04b-after-day-change")
        let t = app.staticTexts["Shift Thu 7p-7a"].firstMatch
        if t.exists { t.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("04c-tap-task-title")
        let f = app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        if f.exists {
            f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 22))
            f.typeText("Shift Fri 7p-7a\n")
            Thread.sleep(forTimeInterval: 0.8)
        } else {
            let tv = app.textViews.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
            if tv.exists {
                tv.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 22))
                tv.typeText("Shift Fri 7p-7a\n")
            } else { print("REVIEW: tapping the title did not open an editor") }
        }
        snap("04d-after-rename")
        closeCard("Shifts")
        addTasks(card: "Home", [("Buy dog food", false)], shot: "04e-dog-food-in-home")
        openCard("Home")
        let df = app.staticTexts["Buy dog food"].firstMatch
        if df.waitForExistence(timeout: 2) {
            df.press(forDuration: 1.2)
            snap("04f-dog-food-longpress")
        }
    }

    func test04b_moveDogFood() {
        app.launch()
        dismissTour()
        openCard("Home")
        let df = app.staticTexts["Buy dog food"].firstMatch
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Errands'")).firstMatch
        if df.waitForExistence(timeout: 2) && errands.exists {
            df.press(forDuration: 1.0, thenDragTo: errands)
            Thread.sleep(forTimeInterval: 1.0)
            snap("04g-after-drag-to-errands")
        }
        let df2 = app.staticTexts["Buy dog food"].firstMatch
        if df2.exists && df2.isHittable {
            df2.swipeLeft()
            snap("04h-swipe-left")
            tapAt(200, 75); Thread.sleep(forTimeInterval: 0.5)
            df2.swipeRight()
            snap("04i-swipe-right")
            tapAt(200, 75); Thread.sleep(forTimeInterval: 0.5)
        }
        tapButton("Edit Home")
        Thread.sleep(forTimeInterval: 0.8)
        snap("04j-edit-home")
    }

    func test04c_settingsAndHelp() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        snap("05s-settings-1")
        app.swipeUp()
        snap("05s-settings-2")
        app.swipeUp()
        snap("05s-settings-3")
        let help = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Help'")).firstMatch
        if help.exists {
            help.tap(); Thread.sleep(forTimeInterval: 1)
            snap("05h-help-1")
            app.swipeUp()
            snap("05h-help-2")
            app.swipeUp()
            snap("05h-help-3")
        } else { print("REVIEW: no help button") }
    }

    func test04d_readHelp() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        let h = app.buttons["How to Use Tasquel"].firstMatch
        var n = 0
        while !h.isHittable && n < 4 { app.swipeUp(); n += 1 }
        h.tap()
        Thread.sleep(forTimeInterval: 1.2)
        for i in 0..<10 {
            snap("05h-help-\(i)")
            app.swipeUp(velocity: .slow)
        }
    }

    func openHelp() {
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        let h = app.buttons["How to Use Tasquel"].firstMatch
        var n = 0
        while !h.isHittable && n < 4 { app.swipeUp(); n += 1 }
        h.tap()
        Thread.sleep(forTimeInterval: 1.2)
    }

    func test04e_helpTabs() {
        app.launch()
        dismissTour()
        openHelp()
        for tab in ["Tasks", "Cards", "Modes"] {
            let b = app.buttons[tab].firstMatch
            if b.exists { b.tap(); Thread.sleep(forTimeInterval: 0.8) }
            for i in 0..<4 {
                snap("05h-help-\(tab)-\(i)")
                app.swipeUp(velocity: .slow)
            }
        }
    }

    func test04f_dragHandleThenCopyPaste() {
        app.launch()
        dismissTour()
        openCard("Home")
        tapButton("Edit Home")
        Thread.sleep(forTimeInterval: 0.8)
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0)).withOffset(CGVector(dx: 348, dy: 447))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0)).withOffset(CGVector(dx: 98, dy: 195))
        start.press(forDuration: 0.8, thenDragTo: end)
        Thread.sleep(forTimeInterval: 1.0)
        snap("04k-drag-handle-to-errands")
        tapButton("Done editing Home")
        Thread.sleep(forTimeInterval: 0.6)
        snap("04l-after-handle-drag")
        // Workaround: copy the name, delete it here, paste it in Errands
        let t = app.staticTexts["Buy dog food"].firstMatch
        guard t.exists else { print("REVIEW: dog food gone from Home"); return }
        t.tap(); Thread.sleep(forTimeInterval: 0.6)
        let f = app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        if f.exists {
            f.press(forDuration: 1.0)
            Thread.sleep(forTimeInterval: 0.6)
            snap("04m-edit-menu")
            if app.menuItems["Select All"].exists { app.menuItems["Select All"].tap(); Thread.sleep(forTimeInterval: 0.5) }
            if app.menuItems["Copy"].waitForExistence(timeout: 1) { app.menuItems["Copy"].tap() }
            snap("04n-copied")
            f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 1))
            f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 15))
            f.typeText("\n")
            Thread.sleep(forTimeInterval: 0.8)
            snap("04o-cleared-name")
        }
        closeCard("Home")
        openCard("Errands")
        let addBtn = app.buttons.matching(NSPredicate(format: "label == 'Add task'")).allElementsBoundByIndex.filter { $0.isHittable }
        if let b = addBtn.first { b.tap() }
        let g = app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        if g.waitForExistence(timeout: 2) {
            g.press(forDuration: 1.0); Thread.sleep(forTimeInterval: 0.6)
            if app.menuItems["Paste"].waitForExistence(timeout: 1) { app.menuItems["Paste"].tap() }
            allowSystemAlert("Allow Paste")
            Thread.sleep(forTimeInterval: 0.8)
            snap("04p-pasted")
            g.typeText("\n")
            Thread.sleep(forTimeInterval: 0.8)
        }
        closeCard("Errands")
        snap("04q-board-after-move")
    }

    func tapAdd1(inRowOf name: String, times: Int) {
        let t = app.staticTexts[name].firstMatch
        guard t.waitForExistence(timeout: 2) else { print("REVIEW: no row \(name)"); return }
        let y = t.frame.midY
        for _ in 0..<times {
            let adds = app.buttons.matching(NSPredicate(format: "label == 'Add 1'")).allElementsBoundByIndex.filter { $0.frame.midY > y }
            guard let a = adds.min(by: { $0.frame.midY < $1.frame.midY }) else { print("REVIEW: no Add 1 for \(name)"); return }
            a.tap(); Thread.sleep(forTimeInterval: 0.4)
        }
    }

    func test04g_wednesdayEvening() {
        app.launch()
        dismissTour()
        openCard("Dog")
        tapAdd1(inRowOf: "Walk Biscuit", times: 2)
        tapAdd1(inRowOf: "Biscuit's meds 7pm", times: 1)
        snap("04r-wed-dog-logged")
        closeCard("Dog")
        openCard("Fitness")
        tapAdd1(inRowOf: "Drink water", times: 6)
        snap("04s-wed-water-logged")
        closeCard("Fitness")
        // speed check: a task for a day with Return
        addTasks(card: "Errands", [("Pick up scrubs fri", false)], shot: "10a-return-short-day")
        snap("04t-wed-end-of-day")
    }

    func tapDay(_ day: String, inRowOf name: String) {
        let t = app.staticTexts[name].firstMatch
        guard t.waitForExistence(timeout: 2) else { return }
        let y = t.frame.midY
        let ds = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", day)).allElementsBoundByIndex.filter { $0.frame.midY > y && $0.frame.midY < y + 80 }
        if let d = ds.first { d.tap(); Thread.sleep(forTimeInterval: 0.6) } else { print("REVIEW: no \(day) in \(name)") }
    }

    func closeAll() {
        let c = app.buttons["Close all cards"].firstMatch
        if c.exists { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
    }

    func test05_friday() {
        launch(on: "2027-01-15")
        dismissTour()
        snap("05a-fri-board")
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("05b-fri-dropdown")
        app.swipeUp(velocity: .slow)
        snap("05c-fri-dropdown-2")
        tapAt(200, 116)
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Open all cards")
        snap("05d-fri-all-open")
        app.swipeUp(velocity: .slow)
        snap("05e-fri-all-open-2")
        app.swipeUp(velocity: .slow)
        snap("05f-fri-all-open-3")
        closeAll()
        // search: pull down on the board
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)))
        Thread.sleep(forTimeInterval: 0.8)
        snap("06a-pull-down-for-search")
        print("REVIEW: searchFields \(app.searchFields.count)")
        // water for yesterday and today
        openCard("Fitness")
        snap("05g-fri-fitness")
        tapDay("Thursday", inRowOf: "Drink water")
        snap("05h-water-thursday-tapped")
        tapAdd1(inRowOf: "Drink water", times: 5)
        snap("05i-water-after-5")
        tapDay("Friday", inRowOf: "Drink water")
        tapAdd1(inRowOf: "Drink water", times: 4)
        snap("05j-water-friday")
        // goal 7: skip stretching today
        let st = app.staticTexts["Stretch after each shift"].firstMatch
        if st.exists {
            st.swipeLeft(); snap("07a-stretch-swipe-left")
            tapAt(200, 75); Thread.sleep(forTimeInterval: 0.5)
            st.press(forDuration: 1.2); snap("07b-stretch-longpress")
            tapAt(200, 75); Thread.sleep(forTimeInterval: 0.5)
        }
        setOptions("Stretch after each shift", tap: [], shot: "07c-stretch-options")
        let eg = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'")).allElementsBoundByIndex.filter { $0.frame.midY > st.frame.midY }.min(by: { $0.frame.midY < $1.frame.midY })
        if let e = eg { e.tap(); Thread.sleep(forTimeInterval: 0.8); snap("07d-stretch-edit-goal") }
        tapButton("Cancel editing goal", timeout: 1)
        closeAll()
        snap("05k-fri-end")
    }

    func test05b_fridayMore() {
        launch(on: "2027-01-15")
        dismissTour()
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        for tab in ["Carry", "Goals", "Once"] {
            let b = app.buttons[tab].firstMatch
            if b.exists { b.tap(); Thread.sleep(forTimeInterval: 0.8); snap("06b-dropdown-\(tab)") }
        }
        tapAt(200, 116)
        Thread.sleep(forTimeInterval: 0.8)
        openCard("Fitness")
        let st = app.staticTexts["Stretch after each shift"].firstMatch
        if st.waitForExistence(timeout: 2) { st.press(forDuration: 1.2); snap("07b-stretch-longpress") }
        if let o = optionsButton(for: "Stretch after each shift") { o.tap(); Thread.sleep(forTimeInterval: 0.7); snap("07c-stretch-options"); tapPopoverDone() }
        let eg = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'")).allElementsBoundByIndex.filter { $0.frame.midY > st.frame.midY }.min(by: { $0.frame.midY < $1.frame.midY })
        if let e = eg { e.tap(); Thread.sleep(forTimeInterval: 0.8); snap("07d-stretch-edit-goal") }
        tapButton("Cancel editing goal", timeout: 1)
        closeAll()
        openCard("Dog")
        tapAdd1(inRowOf: "Walk Biscuit", times: 2)
        snap("05m-fri-dog")
        closeAll()
        openCard("Shifts")
        let c = app.buttons["Complete Shift Wed 7p-7a"].firstMatch
        if c.exists { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("05n-fri-wed-shift-checked")
        closeAll()
        snap("05o-fri-end")
    }

    func test05c_fridayFinish() {
        launch(on: "2027-01-15")
        dismissTour()
        let wd = app.buttons["Week days"].firstMatch
        wd.tap()
        Thread.sleep(forTimeInterval: 1)
        for tab in ["One-Time", "Carry Over", "Later"] {
            let b = app.buttons[tab].firstMatch
            if b.exists { b.tap(); Thread.sleep(forTimeInterval: 0.8); snap("06b-dropdown-\(tab.replacingOccurrences(of: " ", with: ""))") }
        }
        wd.tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("06c-dropdown-closed")
        addTasks(card: "Fitness", [("Stretch 3x per week", true)], shot: "07e-restretch")
        openCard("Fitness")
        let st = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Stretch'")).firstMatch
        if st.waitForExistence(timeout: 2) {
            let y = st.frame.midY
            let eg = app.buttons.matching(NSPredicate(format: "label == 'Edit goal'")).allElementsBoundByIndex.filter { $0.frame.midY > y }.min(by: { $0.frame.midY < $1.frame.midY })
            if let e = eg { e.tap(); Thread.sleep(forTimeInterval: 0.8); snap("07f-stretch-goal-editor") }
            let days = app.buttons.matching(NSPredicate(format: "label == 'Days'")).firstMatch
            if days.exists && days.isHittable { days.tap(); Thread.sleep(forTimeInterval: 0.6); snap("07g-stretch-days-menu"); tapAt(200, 75); Thread.sleep(forTimeInterval: 0.5) }
            tapButton("Cancel editing goal", timeout: 1)
        }
        closeAll()
        openCard("Dog")
        tapAdd1(inRowOf: "Walk Biscuit", times: 2)
        snap("05m-fri-dog")
        closeAll()
        openCard("Shifts")
        let c = app.buttons["Complete Shift Wed 7p-7a"].firstMatch
        if c.exists { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("05n-fri-wed-shift-checked")
        closeAll()
        snap("05o-fri-end")
    }

    func test08_monday() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1.5)
        snap("08a-mon-first-open")
        app.swipeUp(velocity: .slow)
        snap("08b-mon-first-open-2")
        let btns = app.buttons.allElementsBoundByIndex.filter { $0.isHittable }.map { $0.label }
        print("REVIEW: hittable buttons \(btns)")
    }

    func test08b_mondayLook() {
        launch(on: "2027-01-18")
        Thread.sleep(forTimeInterval: 1.5)
        for tab in ["Goals", "Carried Over", "Done"] {
            let b = app.buttons[tab].firstMatch
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.8); snap("08c-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))") }
        }
        let close = app.buttons.matching(identifier: "checkmark").firstMatch
        if close.exists { close.tap() } else { tapButton("Close") }
        Thread.sleep(forTimeInterval: 1)
        snap("08d-mon-board")
        tapButton("Previous week")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Open all cards")
        snap("08e-last-week-open")
        app.swipeUp(velocity: .slow)
        snap("08f-last-week-open-2")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1)
        closeAll()
        openCard("Fitness")
        snap("08g-mon-fitness")
        closeAll()
    }

    func test09_sunday() {
        launch(on: "2027-01-24")
        Thread.sleep(forTimeInterval: 1.5)
        snap("09a-sun-first-open")
        let close = app.buttons.matching(identifier: "checkmark").firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 0.8) }
        tapButton("Open all cards")
        snap("09b-sun-all-open")
        app.swipeUp(velocity: .slow)
        snap("09c-sun-all-open-2")
        app.swipeUp(velocity: .slow)
        snap("09c2-sun-all-open-3")
        closeAll()
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1)
        snap("09d-next-week")
        addTasks(card: "Shifts", [("Shift Tue 7a-7p", false), ("Shift Wednesday 7a-7p", false), ("Shift Fri 7p-7a", true)], shot: "09e-next-shifts")
        openCard("Shifts")
        snap("09f-next-week-shifts")
        closeAll()
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("09g-next-week-dropdown")
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1)
        snap("09h-sun-final-board")
    }

    func test09b_fixNextWeekDays() {
        launch(on: "2027-01-24")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1)
        openCard("Shifts")
        setOptions("Shift Tue 7a-7p", tap: ["Tuesday", "One-Time"], shot: "09i-tue-options")
        setOptions("Shift Fri 7p-7a", tap: ["Friday", "One-Time"], shot: "09j-fri-options")
        snap("09k-next-week-shifts-fixed")
        closeAll()
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1)
        snap("09l-sun-final-board")
    }
}
