import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-dev-release"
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

    /// The first text field or text view that can be typed in.
    func firstInput() -> XCUIElement? {
        for q in [app.textFields, app.textViews] {
            let n = q.count
            for i in 0..<n { let e = q.element(boundBy: i); if e.exists && e.isHittable { return e } }
        }
        return nil
    }

    /// Opens a card by name if it's closed.
    func openCard(_ name: String) {
        if app.buttons["Close \(name)"].exists { return }
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if b.waitForExistence(timeout: 3) { b.tap(); Thread.sleep(forTimeInterval: 1) }
    }

    func test01_run() {
        app.launch()
        dismissTour()
        openCard("Fitness")
        snap("01b-fitness-open")
        tapButton("Add task")
        snap("01c-add-tapped")
        guard let f = firstInput() else { print("REVIEW: no input after Add task"); return }
        f.typeText("Run")
        snap("01d-typed-run")
        f.typeText("\n")
        snap("01e-run-added")
        let run = app.staticTexts["Run"].firstMatch
        if run.waitForExistence(timeout: 2) {
            run.tap()
            snap("01f-tap-run")
        }
    }

    /// Dismisses the keyboard's own slide-to-type tip, then the keyboard.
    func closeKeyboard() {
        let c = app.buttons["Continue"]
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.5) }
        let d = app.buttons["Done"].firstMatch
        if d.exists && d.isHittable { d.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    func test01b_runOptions() {
        app.launch()
        dismissTour()
        openCard("Fitness")
        closeKeyboard()
        snap("01g-fitness")
        let opt = app.buttons["Task options: Checkbox, Carry Over"].firstMatch
        if opt.waitForExistence(timeout: 3) { opt.tap() }
        snap("01h-run-options")
    }

    func test01c_runGoal() {
        app.launch()
        dismissTour()
        openCard("Fitness")
        let opt = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options")).firstMatch
        if opt.waitForExistence(timeout: 3) { opt.tap() }
        tapButton("Goal")
        snap("01i-goal-picked")
        tapButton("Repeating")
        snap("01j-repeating-picked")
        tapButton("Done")
        snap("01k-run-goal-row")
    }

    func test01d_runTarget() {
        app.launch()
        dismissTour()
        openCard("Fitness")
        let unit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Goal unit")).firstMatch
        if unit.waitForExistence(timeout: 3) { unit.tap() }
        snap("01l-unit-menu")
        // Look for a "times"-like unit; otherwise keep Quantity.
        var picked = false
        for name in ["Times", "times", "Sessions", "Count", "Quantity"] {
            let b = app.buttons[name].firstMatch
            if b.exists && b.isHittable { b.tap(); picked = true; print("REVIEW: picked unit \(name)"); break }
        }
        if !picked { app.tap() }
        snap("01m-unit-picked")
        let target = app.textFields["Target"].firstMatch
        if target.waitForExistence(timeout: 3) { target.tap(); target.typeText("3") }
        snap("01n-target-typed")
        tapButton("Set")
        closeKeyboard()
        snap("01o-target-set")
    }

    func test01e_logRun() {
        app.launch()
        dismissTour()
        openCard("Fitness")
        tapButton("Add 1")
        snap("01p-run-logged")
        tapButton("Edit goal")
        snap("01q-edit-goal")
    }

    func test02a_read() {
        app.launch()
        dismissTour()
        if app.buttons["Cancel editing goal"].exists { app.buttons["Cancel editing goal"].tap() }
        if app.buttons["Close Fitness"].exists { app.buttons["Close Fitness"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        openCard("Study")
        snap("02a-study-open")
        tapButton("Add task")
        guard let f = firstInput() else { print("REVIEW: no input in Study"); return }
        f.typeText("Read 20 minutes a day")
        snap("02b-read-typed")
        tapButton("Smart Add")
        Thread.sleep(forTimeInterval: 3)
        snap("02c-smart-add")
        Thread.sleep(forTimeInterval: 2)
        snap("02d-smart-add-later")
    }

    func test02b_readLog() {
        app.launch()
        dismissTour()
        openCard("Study")
        snap("02e-study-relaunch")
        if app.buttons["Save Goal"].exists { app.buttons["Save Goal"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        closeKeyboard()
        snap("02f-read-saved")
    }

    func test02c_readLog() {
        app.launch()
        dismissTour()
        openCard("Study")
        tapButton("Add 20 minutes")
        snap("02g-read-logged")
        tapButton("Close Study")
        snap("02h-home-after-read")
        // Goal 3 prep: Dev wants a Habits card. Try Edit at the bottom.
        tapButton("Edit")
        snap("03a-edit-mode")
    }

    func test03a_habitsCard() {
        app.launch()
        dismissTour()
        if !app.buttons["Done Editing"].exists { tapButton("Edit") }
        if !app.buttons["Create New Category"].exists { tapButton("Add Category") }
        tapButton("Create New Category")
        snap("03c-create-new")
        if let f = firstInput() {
            f.tap()
            f.typeText("Habits")
            snap("03d-habits-typed")
        }
    }

    func test03b_water() {
        app.launch()
        dismissTour()
        // Finish the category sheet if it's still up (data typed last run may be gone).
        if !app.buttons["Done Editing"].exists { tapButton("Edit") }
        if !app.textFields["Category name"].exists {
            if !app.buttons["Create New Category"].exists { tapButton("Add Category") }
            tapButton("Create New Category")
        }
        let name = app.textFields["Category name"]
        if name.waitForExistence(timeout: 3) {
            if (name.value as? String ?? "") != "Habits" { name.tap(); name.typeText("Habits") }
        }
        let adds = app.buttons.matching(identifier: "Add Category")
        var tapped = false
        for i in 0..<adds.count {
            let b = adds.element(boundBy: i)
            if b.frame.minY < 700 && b.isHittable { b.tap(); tapped = true; break }
        }
        if !tapped { app.buttons.matching(NSPredicate(format: "label == 'Add Category'")).element(boundBy: 1).tap() }
        snap("03e-category-added")
        if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8) }
        tapButton("Done Editing")
        snap("03f-home-with-habits")
        openCard("Habits")
        tapButton("Add task")
        guard let f = firstInput() else { print("REVIEW: no input in Habits"); return }
        f.typeText("Water 8 glasses a day")
        tapButton("Smart Add")
        Thread.sleep(forTimeInterval: 3)
        snap("03g-water-smart-add")
        if app.buttons["Save Goal"].exists { app.buttons["Save Goal"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        closeKeyboard()
        snap("03h-water-saved")
    }

    func test03c_water() {
        app.launch()
        dismissTour()
        let check = app.buttons.matching(identifier: "checkmark").firstMatch
        if check.exists && check.isHittable { check.tap(); Thread.sleep(forTimeInterval: 0.8) }
        if app.buttons["Done Editing"].exists { tapButton("Done Editing") }
        snap("03f-home-with-habits")
        openCard("Habits")
        snap("03f2-habits-open")
        tapButton("Add task")
        guard let f = firstInput() else { print("REVIEW: no input in Habits"); return }
        f.typeText("Water 8 glasses a day")
        tapButton("Smart Add")
        Thread.sleep(forTimeInterval: 3)
        snap("03g-water-smart-add")
        if app.buttons["Save Goal"].exists { app.buttons["Save Goal"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        closeKeyboard()
        snap("03h-water-saved")
    }

    /// The n-th hittable button with this label inside the screen (0-based), or nil.
    func button(_ label: String, _ n: Int = 0) -> XCUIElement? {
        let q = app.buttons.matching(NSPredicate(format: "label == %@", label))
        var k = 0
        for i in 0..<q.count {
            let b = q.element(boundBy: i)
            if b.isHittable { if k == n { return b }; k += 1 }
        }
        return nil
    }

    func test04a_waterLogAndMeditate() {
        app.launch()
        dismissTour()
        openCard("Habits")
        for i in 1...3 {
            if let b = button("Add 1") { b.tap() } else { print("REVIEW: no Add 1 for water") }
            Thread.sleep(forTimeInterval: 0.6)
            snap("03i-water-\(i)")
        }
        tapButton("Add task")
        guard let f = firstInput() else { print("REVIEW: no input in Habits"); return }
        f.typeText("Meditate every day at 7 AM")
        snap("04a-meditate-typed")
        tapButton("Smart Add")
        Thread.sleep(forTimeInterval: 3)
        snap("04b-meditate-smart-add")
        if app.buttons["Save Goal"].exists { app.buttons["Save Goal"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        closeKeyboard()
        snap("04c-meditate-saved")
    }

    /// Clears a text field and types new text.
    func replaceText(_ e: XCUIElement, with text: String) {
        e.tap()
        let current = (e.value as? String) ?? ""
        if !current.isEmpty && current != e.placeholderValue {
            e.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count + 2))
        }
        e.typeText(text)
    }

    func test04b_meditateDaily() {
        app.launch()
        dismissTour()
        openCard("Habits")
        // The Meditate row's goal editor is the second "Edit goal" on screen.
        if let b = button("Edit goal", 1) { b.tap() } else { print("REVIEW: no 2nd Edit goal") }
        snap("04d-meditate-edit")
        if let d = button("Day") { d.tap() }
        snap("04e-meditate-per-day")
        let t = app.textFields["Target"].firstMatch
        if t.exists { print("REVIEW: target after Day = \(t.value ?? "")"); replaceText(t, with: "1") }
        snap("04f-meditate-target-1")
        tapButton("Save Goal")
        closeKeyboard()
        snap("04g-meditate-saved")
        let title = app.staticTexts["Meditate at 7 AM"].firstMatch
        if title.exists { title.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("04h-meditate-title-tap")
        let tf = app.textFields.matching(NSPredicate(format: "value == %@", "Meditate at 7 AM")).firstMatch
        if tf.exists {
            replaceText(tf, with: "Meditate")
            tf.typeText("\n")
            snap("04i-meditate-renamed")
        } else { print("REVIEW: no editable title after tap") }
        closeKeyboard()
        let t2 = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Meditate")).firstMatch
        if t2.exists { t2.press(forDuration: 1.2) }
        snap("04j-meditate-longpress")
    }

    func test04c_meditateRenameAndSettings() {
        app.launch()
        dismissTour()
        openCard("Habits")
        let tf = app.textFields["Task name"].firstMatch
        if !tf.exists {
            let title = app.staticTexts["Meditate at 7 AM"].firstMatch
            if title.exists { title.tap(); Thread.sleep(forTimeInterval: 0.8) }
        }
        if tf.waitForExistence(timeout: 2) {
            replaceText(tf, with: "Meditate")
            tf.typeText("\n")
        }
        closeKeyboard()
        snap("04i-meditate-renamed")
        let t2 = app.staticTexts["Meditate"].firstMatch
        if t2.exists { t2.press(forDuration: 1.2) }
        snap("04j-meditate-longpress")
        if app.buttons["Settings"].isHittable == false { app.tap() }
        tapButton("Settings")
        snap("04k-settings")
        app.swipeUp()
        snap("04l-settings-2")
        app.swipeUp()
        snap("04m-settings-3")
    }

    func test04d_helpReminder() {
        app.launch()
        dismissTour()
        if !app.staticTexts["Settings"].exists { tapButton("Settings") }
        let how = app.buttons["How to Use Tasquel"].firstMatch
        for _ in 0..<4 where !(how.exists && how.isHittable) { app.swipeUp() }
        how.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("04n-help")
        for i in 1...6 {
            app.swipeUp()
            snap("04o-help-\(i)")
        }
    }

    /// Closes Help and Settings if they're open.
    func closeSheets() {
        for _ in 0..<3 {
            let d = app.buttons.matching(NSPredicate(format: "label == 'Done' AND identifier != 'keyboard.chevron.compact.down'")).firstMatch
            let c = app.buttons.matching(identifier: "checkmark").firstMatch
            if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.8); continue }
            if app.staticTexts["How to Use Tasquel"].exists && d.exists && d.isHittable { d.tap(); Thread.sleep(forTimeInterval: 0.8); continue }
            break
        }
    }

    /// The last hittable button with this label (the newest row is lowest).
    func lastButton(_ label: String) -> XCUIElement? {
        let q = app.buttons.matching(NSPredicate(format: "label == %@", label))
        var found: XCUIElement? = nil
        for i in 0..<q.count { let b = q.element(boundBy: i); if b.isHittable { found = b } }
        return found
    }

    func test05_gymAndScreen() {
        app.launch()
        dismissTour()
        closeSheets()
        snap("05a-home")
        if app.buttons["Close Habits"].exists { app.buttons["Close Habits"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        openCard("Fitness")
        tapButton("Add task")
        if let f = firstInput() {
            f.typeText("Gym Mon, Wed, Fri")
            tapButton("Smart Add")
            Thread.sleep(forTimeInterval: 3)
            snap("05b-gym-smart-add")
            if app.buttons["Save Goal"].exists { app.buttons["Save Goal"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        }
        closeKeyboard()
        snap("05c-gym-saved")
        if app.buttons["Close Fitness"].exists { app.buttons["Close Fitness"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        openCard("Habits")
        tapButton("Add task")
        if let f = firstInput() {
            f.typeText("Screen time under 2 hours a day")
            tapButton("Smart Add")
            Thread.sleep(forTimeInterval: 3)
            snap("06a-screen-smart-add")
            if app.buttons["Save Goal"].exists { app.buttons["Save Goal"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        }
        closeKeyboard()
        snap("06b-screen-saved")
        if let b = lastButton("Type an amount") { b.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("06c-type-amount")
    }

    func test06b_screenLogAndMistakes() {
        app.launch()
        dismissTour()
        closeSheets()
        if app.buttons["Close Fitness"].exists { app.buttons["Close Fitness"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        openCard("Habits")
        if !app.textFields["Amount hours"].exists, let b = lastButton("Type an amount") { b.tap(); Thread.sleep(forTimeInterval: 0.8) }
        let h = app.textFields["Amount hours"].firstMatch
        let m = app.textFields["Amount minutes"].firstMatch
        if h.waitForExistence(timeout: 3) {
            h.tap(); h.typeText("1")
            m.tap(); m.typeText("30")
            snap("06d-screen-typed")
            tapButton("Add amount")
        } else { print("REVIEW: no amount fields") }
        closeKeyboard()
        snap("06e-screen-logged")
        // Goal 7a: a glass I didn't drink, then undo it.
        if let b = button("Add 1", 0) { b.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("07a-water-extra")
        if let b = button("Remove 1", 0) { b.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("07b-water-undone")
    }

    /// A short drag up from the middle of the screen, as a person scrolls.
    func nudgeUp(_ amount: CGFloat = 0.2) {
        let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65))
        let b = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65 - amount))
        a.press(forDuration: 0.05, thenDragTo: b)
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// The lowest button with this label anywhere (hittable or not).
    func lowestButton(_ label: String) -> XCUIElement? {
        let q = app.buttons.matching(NSPredicate(format: "label == %@", label))
        var found: XCUIElement? = nil
        var y: CGFloat = -1
        for i in 0..<q.count { let b = q.element(boundBy: i); if b.frame.minY > y { y = b.frame.minY; found = b } }
        return found
    }

    func test06c_screenLog() {
        app.launch()
        dismissTour()
        closeSheets()
        openCard("Habits")
        if let b = lowestButton("Type an amount") {
            if !b.isHittable { nudgeUp() }
            print("REVIEW: amount button y=\(b.frame.minY) hittable=\(b.isHittable)")
            b.tap(); Thread.sleep(forTimeInterval: 0.8)
        }
        let h = app.textFields["Amount hours"].firstMatch
        let m = app.textFields["Amount minutes"].firstMatch
        if h.waitForExistence(timeout: 3) {
            h.tap(); h.typeText("1")
            m.tap(); m.typeText("30")
            snap("06d-screen-typed")
            tapButton("Add amount")
        } else { print("REVIEW: no amount fields"); snap("06d-no-fields") }
        closeKeyboard()
        snap("06e-screen-logged")
    }

    func test07c_readYesterday() {
        app.launch()
        dismissTour()
        closeSheets()
        if app.buttons["Close Habits"].exists { app.buttons["Close Habits"].tap(); Thread.sleep(forTimeInterval: 0.8) }
        openCard("Study")
        snap("07c-study")
        let tue = app.buttons["Tuesday"].firstMatch
        if tue.exists && tue.isHittable { tue.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: Tuesday dot not hittable") }
        snap("07d-tuesday-tapped")
        let add = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add 20'")).firstMatch
        if add.exists && add.isHittable { add.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("07e-tuesday-logged")
    }

    func test08_glance() {
        app.launch()
        dismissTour()
        closeSheets()
        snap("08a-launch")
        if app.buttons["Close all cards"].exists { tapButton("Close all cards") }
        for c in ["Study", "Habits", "Fitness"] where app.buttons["Close \(c)"].exists { app.buttons["Close \(c)"].tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("08b-home-closed")
        tapButton("Open all cards")
        snap("08c-all-open")
        nudgeUp(0.4)
        snap("08d-all-open-2")
        nudgeUp(0.4)
        snap("08e-all-open-3")
        tapButton("Close all cards")
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("08f-week-dropdown")
        let goals = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Goals'")).firstMatch
        if goals.exists && goals.isHittable { goals.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("08g-dropdown-goals")
    }

    func closeAllOpenCards() {
        if app.buttons["Close all cards"].exists { app.buttons["Close all cards"].tap(); Thread.sleep(forTimeInterval: 0.6) }
        for c in ["Study", "Habits", "Fitness", "Errands", "Work", "Appointments"] where app.buttons["Close \(c)"].exists {
            app.buttons["Close \(c)"].tap(); Thread.sleep(forTimeInterval: 0.6)
        }
    }

    func test09a_thursday() {
        launch(on: "2026-12-10")
        dismissTour()
        snap("09a-thu-launch")
        closeSheets()
        let close = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Close' OR label BEGINSWITH 'Bring' OR label BEGINSWITH 'Got'")).firstMatch
        _ = close
        snap("09b-thu-home")
        openCard("Study")
        snap("09c-thu-study")
        let add = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add 20'")).firstMatch
        if add.exists && add.isHittable { add.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("09d-thu-read-logged")
        if app.buttons["Close Study"].exists { app.buttons["Close Study"].tap(); Thread.sleep(forTimeInterval: 0.6) }
        openCard("Habits")
        snap("09e-thu-habits")
        for _ in 1...8 {
            if let b = button("Add 1", 0) { b.tap() }
            Thread.sleep(forTimeInterval: 0.4)
        }
        snap("09f-thu-water-8")
        if let b = button("Add 1", 1) { b.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("09g-thu-meditate")
        closeAllOpenCards()
        snap("09h-thu-home-end")
    }

    func test09b_friday() {
        launch(on: "2026-12-11")
        dismissTour()
        closeSheets()
        snap("09i-fri-launch")
        openCard("Fitness")
        snap("09j-fri-fitness")
        if let b = button("Add 1", 1) { b.tap() } else { print("REVIEW: no gym Add 1") }
        Thread.sleep(forTimeInterval: 0.6)
        snap("09k-fri-gym-logged")
        closeAllOpenCards()
        openCard("Study")
        let add = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add 20'")).firstMatch
        if add.exists && add.isHittable { add.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("09l-fri-read")
        closeAllOpenCards()
        openCard("Habits")
        for _ in 1...8 {
            if let b = button("Add 1", 0) { b.tap() }
            Thread.sleep(forTimeInterval: 0.4)
        }
        if let b = button("Add 1", 1) { b.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("09m-fri-water-meditate")
        if let b = lowestButton("Type an amount") {
            if !b.isHittable { nudgeUp() }
            b.tap(); Thread.sleep(forTimeInterval: 0.8)
        }
        let h = app.textFields["Amount hours"].firstMatch
        let m = app.textFields["Amount minutes"].firstMatch
        if h.waitForExistence(timeout: 3) {
            h.tap(); h.typeText("2")
            m.tap(); m.typeText("30")
            snap("09n-fri-screen-typed")
            tapButton("Add amount")
        } else { print("REVIEW: no amount fields"); snap("09n-no-fields") }
        closeKeyboard()
        snap("09o-fri-screen-logged")
        closeAllOpenCards()
        snap("09p-fri-home")
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        let goals = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Goals'")).firstMatch
        if goals.exists && goals.isHittable { goals.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("09q-fri-goals")
    }

    func test09c_monday() {
        launch(on: "2026-12-14")
        dismissTour()
        Thread.sleep(forTimeInterval: 1.5)
        snap("09r-mon-launch")
        nudgeUp(0.3)
        snap("09s-mon-launch-scrolled")
        nudgeUp(0.3)
        snap("09t-mon-launch-scrolled-2")
    }

    func test10_history() {
        launch(on: "2026-12-14")
        dismissTour()
        Thread.sleep(forTimeInterval: 1.5)
        if app.staticTexts["Last Week"].exists {
            for tab in ["Done", "Carried Over", "Left Behind"] {
                let b = app.buttons[tab].firstMatch
                if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.6) }
                snap("09u-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))")
            }
            let close = app.buttons["Close"].firstMatch
            if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 0.8) }
        }
        snap("09v-mon-home")
        openCard("Habits")
        snap("09w-mon-habits")
        closeAllOpenCards()
        // Goal 10: any streak or history? Look back a week.
        tapButton("Previous week")
        Thread.sleep(forTimeInterval: 1)
        snap("10a-prev-week")
        openCard("Habits")
        snap("10b-prev-week-habits")
        closeAllOpenCards()
        openCard("Study")
        snap("10c-prev-week-study")
        // Try tapping a day dot in the past week
        let mon = app.buttons["Monday"].firstMatch
        if mon.exists && mon.isHittable { mon.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("10d-prev-week-tap-dot")
        closeAllOpenCards()
        tapButton("Previous week")
        Thread.sleep(forTimeInterval: 1)
        snap("10e-two-weeks-back")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1)
        snap("10f-back-this-week")
    }

    func test11_todos() {
        launch(on: "2026-12-14")
        dismissTour()
        closeSheets()
        closeAllOpenCards()
        openCard("Habits")
        // Streaks habit: tap the round button to log.
        let ring = app.otherElements["Meditate progress"].firstMatch
        if ring.exists && ring.isHittable { ring.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: ring not hittable") }
        snap("11a-tap-meditate-ring")
        print("REVIEW: after ring tap: \(app.otherElements["Meditate progress"].firstMatch.value ?? "")")
        closeAllOpenCards()
        openCard("Fitness")
        tapButton("Add task")
        if let f = firstInput() {
            typeLines(["Sign up for the 10K", "Buy running shoes"], into: f)
        }
        snap("11b-todos-typed")
        closeKeyboard()
        snap("11c-todos-added")
        let c = app.buttons["Complete Sign up for the 10K"].firstMatch
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.8) } else { print("REVIEW: no complete button for 10K") }
        snap("11d-10k-checked")
        closeAllOpenCards()
        snap("11e-home-final")
        tapButton("Open all cards")
        snap("11f-all-open-1")
        nudgeUp(0.45)
        snap("11g-all-open-2")
        nudgeUp(0.45)
        snap("11h-all-open-3")
        nudgeUp(0.45)
        snap("11i-all-open-4")
    }

    func test12_recheck() {
        launch(on: "2026-12-14")
        dismissTour()
        closeSheets()
        closeAllOpenCards()
        snap("12a-home")
        // Re-check: close cards after scrolling down inside an open card.
        openCard("Fitness")
        nudgeUp(0.35)
        snap("12b-fitness-scrolled")
        tapButton("Close all cards")
        Thread.sleep(forTimeInterval: 1)
        snap("12c-after-close-all")
        // The week drop-down: is Last Week's review still there?
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("12d-dropdown")
        let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Last Week'")).firstMatch
        if lw.exists { if !lw.isHittable { nudgeUp(0.3) }; lw.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: no Last Week button in drop-down") }
        snap("12e-last-week-again")
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00a-first-launch")
        // Dev taps Skip at once on any tour.
        if app.buttons["Skip"].waitForExistence(timeout: 3) { app.buttons["Skip"].firstMatch.tap() }
        snap("00b-after-skip")
        // Just looking: scroll down a bit to see what's below.
        app.swipeUp()
        snap("00c-scrolled")
        app.swipeDown()
        snap("00d-back-top")
    }
}
