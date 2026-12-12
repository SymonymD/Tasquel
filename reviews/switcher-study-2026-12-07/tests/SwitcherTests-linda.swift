import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-linda-1207"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    /// The launch arguments, with the app's clock on `day` (yyyy-MM-dd).
    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL", "-demoToday", day]
    }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = Self.arguments(on: "2026-12-09")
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
    }

    /// Prints every static text on screen, for the log.
    func dumpTexts(_ tag: String) {
        for t in app.staticTexts.allElementsBoundByIndex where t.exists {
            print("TEXT[\(tag)]: \(t.label)")
        }
    }

    func test01_tour() {
        app.launch()
        for i in 1...8 {
            snap("01-tour-\(i)a")
            dumpTexts("tour\(i)")
            // read the rest of the page
            let sv = app.collectionViews.firstMatch
            if sv.exists { sv.swipeUp(); snap("01-tour-\(i)b") }
            if app.buttons["Next"].exists && app.buttons["Next"].isHittable {
                app.buttons["Next"].tap()
                Thread.sleep(forTimeInterval: 1.5)
            } else {
                for b in app.buttons.allElementsBoundByIndex where b.exists { print("BTN[tour\(i)]: \(b.label)") }
                break
            }
        }
    }

    func dumpButtons(_ tag: String) {
        for b in app.buttons.allElementsBoundByIndex where b.exists {
            let f = b.frame
            let on = f.width > 0 && f.minX >= -1 && f.maxX <= 404 && f.minY >= 0 && f.maxY <= 875
            print("BTN[\(tag)]: \(b.label) | id=\(b.identifier) | hit=\(on)")
        }
    }

    func test02_places() {
        app.launch()
        // the tour again from page 1; I've read it all, so through to the end
        for _ in 0..<6 { if app.buttons["Next"].exists && app.buttons["Next"].isHittable { app.buttons["Next"].tap(); Thread.sleep(forTimeInterval: 0.8) } }
        tapButton("Let's Go!")
        Thread.sleep(forTimeInterval: 1)
        snap("02a-home")
        tapButton("Edit")
        snap("02b-edit")
        dumpButtons("edit")
        if tapButton("Add Category") {
            snap("02c-add-category")
            dumpButtons("addcat")
            dumpTexts("addcat")
        }
    }

    func test03_addCategorySheet() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1.5)
        let plus = app.buttons["Add Category"].firstMatch
        print("REVIEW: plus hittable \(plus.isHittable) frame \(plus.frame)")
        if plus.isHittable { plus.tap() } else { plus.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("03a-add-category")
        dumpButtons("addcat"); dumpTexts("addcat")
        for f in app.textFields.allElementsBoundByIndex { print("FIELD[addcat]: \(f.label) | \(f.placeholderValue ?? "") | \(f.identifier)") }
        app.swipeUp()
        snap("03b-add-category-scrolled")
    }

    /// Taps the first hittable element among buttons with this label (the bar's own may be hidden).
    @discardableResult
    func tapHittable(_ label: String, timeout: TimeInterval = 3) -> Bool {
        let q = app.buttons.matching(identifier: label)
        _ = q.firstMatch.waitForExistence(timeout: timeout)
        for b in q.allElementsBoundByIndex where b.exists && b.isHittable { b.tap(); return true }
        let q2 = app.buttons.matching(NSPredicate(format: "label == %@", label))
        for b in q2.allElementsBoundByIndex where b.exists && b.isHittable { b.tap(); return true }
        print("REVIEW: nothing hittable labelled '\(label)'")
        return false
    }

    func openAddCategory() {
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1.5)
        let plus = app.buttons["Add Category"].firstMatch
        if plus.isHittable { plus.tap() } else { plus.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
        Thread.sleep(forTimeInterval: 1)
    }

    func test04_createFrank() {
        app.launch()
        dismissTour()
        openAddCategory()
        tapHittable("Create New Category")
        Thread.sleep(forTimeInterval: 1)
        snap("04a-create-new")
        dumpButtons("create"); dumpTexts("create")
        for f in app.textFields.allElementsBoundByIndex { print("FIELD[create]: \(f.label) | \(f.placeholderValue ?? "") | \(f.identifier) | hit=\(f.isHittable)") }
        for f in app.switches.allElementsBoundByIndex { print("SWITCH[create]: \(f.label) | \(f.value ?? "")") }
        let field = app.textFields.firstMatch
        if field.exists {
            if !field.hasFocus { field.tap() }
            field.typeText("Frank")
            snap("04b-typed-frank")
            dumpButtons("typed")
        }
    }

    /// Picks an icon from the category icon menu whose label contains one of these words.
    func pickIcon(_ words: [String], tag: String) -> Bool {
        let iconBtn = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).firstMatch
        guard iconBtn.waitForExistence(timeout: 2) else { return false }
        iconBtn.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("05-icon-menu-\(tag)")
        let all = app.buttons.allElementsBoundByIndex.filter { $0.exists }
        print("ICONS[\(tag)]: " + all.map { $0.label }.joined(separator: ", "))
        for w in words {
            if let b = all.first(where: { $0.label.localizedCaseInsensitiveContains(w) && $0.isHittable }) {
                b.tap(); Thread.sleep(forTimeInterval: 0.8); return true
            }
        }
        // close the menu
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap()
        return false
    }

    func test05_createPlaces() {
        app.launch()
        dismissTour()
        openAddCategory()
        tapHittable("Create New Category")
        Thread.sleep(forTimeInterval: 1)
        if app.buttons["Continue"].exists { app.buttons["Continue"].tap(); Thread.sleep(forTimeInterval: 0.5) }
        let places: [(String, [String])] = [("Frank", ["Heart", "Pill", "Medical", "Cross"]), ("House", ["House", "Home"]), ("Church", ["Church", "Building", "Bell", "Star"])]
        for (name, words) in places {
            let field = app.textFields["Category name"].exists ? app.textFields["Category name"] : app.textFields.firstMatch
            _ = field.waitForExistence(timeout: 3)
            let picked = pickIcon(words, tag: name)
            print("REVIEW: icon for \(name) picked=\(picked)")
            if !field.hasFocus { field.tap() }
            field.typeText(name)
            snap("05-\(name)-ready")
            tapHittable("Add Category")
            Thread.sleep(forTimeInterval: 1)
            snap("05-\(name)-added")
            dumpTexts("after-\(name)")
        }
        tapHittable("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("05z-home-after")
        dumpButtons("home")
    }

    /// Scrolls the cards until the element is in the middle part of the screen.
    func bringIntoView(_ e: XCUIElement, maxSwipes: Int = 8) {
        let h = app.windows.firstMatch.frame.height
        for _ in 0..<maxSwipes {
            if e.exists && e.isHittable && e.frame.midY > h * 0.2 && e.frame.midY < h * 0.75 { return }
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
            if e.exists && e.frame.midY < h * 0.2 {
                start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)))
            } else {
                start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
            }
            Thread.sleep(forTimeInterval: 0.5)
        }
    }

    func openCard(_ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        _ = card.waitForExistence(timeout: 3)
        bringIntoView(card)
        card.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    func test06_frankCard() {
        app.launch()
        dismissTour()
        snap("06a-home")
        openCard("Frank")
        snap("06b-frank-open")
        dumpButtons("frank"); dumpTexts("frank")
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 2) {
            bringIntoView(add)
            add.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("06c-add-task-open")
            dumpButtons("addtask")
            for f in app.textViews.allElementsBoundByIndex { print("TV[addtask]: \(f.label) | \(f.placeholderValue ?? "") | \(f.identifier) | \(f.value ?? "")") }
        } else { print("REVIEW: no Add task button") }
    }

    func addTaskField() -> XCUIElement {
        let f = app.textFields["Add task"].firstMatch
        if f.exists && f.isHittable { return f }
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 2) { bringIntoView(add); add.tap(); Thread.sleep(forTimeInterval: 1) }
        return app.textFields["Add task"].firstMatch
    }

    func test07_lookForTime() {
        app.launch()
        dismissTour()
        openCard("Frank")
        let f = addTaskField()
        f.typeText("Morning pills 8 AM every day")
        Thread.sleep(forTimeInterval: 0.5)
        snap("07a-typed-morning-pills")
        dumpButtons("typed")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch
        if opts.exists { opts.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("07b-options")
        dumpButtons("opts"); dumpTexts("opts")
        app.popovers.firstMatch.swipeUp()
        snap("07c-options-scrolled")
        dumpButtons("opts2"); dumpTexts("opts2")
    }

    func test08_smartAddMorningPills() {
        app.launch()
        dismissTour()
        openCard("Frank")
        let f = addTaskField()
        f.typeText("Morning pills 8 AM every day")
        tapButton("Smart Add")
        Thread.sleep(forTimeInterval: 4)
        snap("08a-after-smart-add")
        dumpButtons("sa"); dumpTexts("sa")
        // put the keyboard away to see the card
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap(); Thread.sleep(forTimeInterval: 1) }
        snap("08b-card")
        dumpButtons("sa2"); dumpTexts("sa2")
    }

    func test09_lookAtMorningPills() {
        app.launch()
        dismissTour()
        openCard("Frank")
        let t = app.staticTexts["Morning pills"].firstMatch
        if t.waitForExistence(timeout: 2) { bringIntoView(t) }
        snap("09a-frank-card")
        dumpButtons("row"); dumpTexts("row")
        for e in app.otherElements.allElementsBoundByIndex where e.exists && !e.label.isEmpty { print("OTHER[row]: \(e.label) | \(e.value ?? "")") }
    }

    func dumpAll(_ tag: String) {
        dumpButtons(tag); dumpTexts(tag)
        for e in app.otherElements.allElementsBoundByIndex where e.exists && !e.label.isEmpty && !e.label.contains("scroll bar") { print("OTHER[\(tag)]: \(e.label) | \(e.value ?? "")") }
        for e in app.switches.allElementsBoundByIndex where e.exists { print("SWITCH[\(tag)]: \(e.label) | \(e.value ?? "")") }
        for e in app.pickerWheels.allElementsBoundByIndex where e.exists { print("WHEEL[\(tag)]: \(e.label) | \(e.value ?? "")") }
        for e in app.datePickers.allElementsBoundByIndex where e.exists { print("DATEPICKER[\(tag)]: \(e.label) | \(e.value ?? "")") }
    }

    func test10_morningToCheckbox() {
        app.launch()
        dismissTour()
        openCard("Frank")
        let opts = app.buttons["Task options: Goal, Repeating"].firstMatch
        bringIntoView(opts)
        opts.tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("10a-row-options")
        dumpAll("ropts")
        tapButton("Checkbox")
        Thread.sleep(forTimeInterval: 1.2)
        snap("10b-after-checkbox")
        dumpAll("afterchk")
    }

    func test11_changeTypeAndTimePage() {
        app.launch()
        dismissTour()
        openCard("Frank")
        let opts = app.buttons["Task options: Goal, Repeating"].firstMatch
        bringIntoView(opts)
        opts.tap()
        Thread.sleep(forTimeInterval: 1.2)
        tapButton("Checkbox")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Change Type")
        Thread.sleep(forTimeInterval: 1.2)
        snap("11a-after-change-type")
        dumpAll("chg")
        // close the popup if still open
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap(); Thread.sleep(forTimeInterval: 1) }
        snap("11b-row-checkbox")
        dumpAll("rowchk")
        let opts2 = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opts2.exists { bringIntoView(opts2); opts2.tap(); Thread.sleep(forTimeInterval: 1.2) }
        let time = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Time'")).firstMatch
        if time.exists { time.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("11c-time-page")
        dumpAll("timepage")
    }

    /// Sets the time wheels on the Time page.
    func setWheels(hour: String, minute: String, ampm: String) {
        let wheels = app.pickerWheels.allElementsBoundByIndex
        if wheels.count >= 3 {
            wheels[0].adjust(toPickerWheelValue: hour)
            wheels[1].adjust(toPickerWheelValue: minute)
            wheels[2].adjust(toPickerWheelValue: ampm)
        } else { print("REVIEW: only \(wheels.count) wheels") }
        Thread.sleep(forTimeInterval: 0.5)
    }

    /// Types a task and sets it up with the options popup: mode, day, time.
    func addWithOptions(_ name: String, mode: String, day: String?, hour: String?, minute: String = "00", ampm: String = "AM", alertMenuShot: Bool = false, tag: String) {
        let f = addTaskField()
        f.typeText(name)
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch
        opts.tap(); Thread.sleep(forTimeInterval: 1.2)
        tapButton(mode); Thread.sleep(forTimeInterval: 0.5)
        if let day = day { tapButton(day); Thread.sleep(forTimeInterval: 0.5) }
        snap("\(tag)-1-options")
        dumpAll("\(tag)-opts")
        if let hour = hour {
            tapButton("Add a time"); Thread.sleep(forTimeInterval: 1.2)
            setWheels(hour: hour, minute: minute, ampm: ampm)
            snap("\(tag)-2-time")
            if alertMenuShot {
                let alert = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Alert'")).firstMatch
                alert.tap(); Thread.sleep(forTimeInterval: 1)
                snap("\(tag)-3-alert-menu")
                dumpAll("\(tag)-alertmenu")
                tapButton("At the time"); Thread.sleep(forTimeInterval: 0.8)
            }
            tapButton("Set"); Thread.sleep(forTimeInterval: 1.2)
            snap("\(tag)-4-after-set")
            dumpAll("\(tag)-afterset")
        }
        let addBtn = app.buttons["Add Task"].firstMatch
        if !(addBtn.exists && addBtn.isHittable) {
            print("REVIEW: [\(tag)] Add Task under the keyboard; trying to scroll the popup")
            app.staticTexts["TYPE"].firstMatch.swipeUp()
            Thread.sleep(forTimeInterval: 0.8)
            snap("\(tag)-4b-scrolled")
        }
        if addBtn.exists && addBtn.isHittable { addBtn.tap() } else {
            print("REVIEW: [\(tag)] still no Add Task; pressing the keyboard's return")
            app.typeText("\n")
        }
        Thread.sleep(forTimeInterval: 1.5)
        snap("\(tag)-5-added")
        dumpAll("\(tag)-added")
    }

    func test12_eveningPills() {
        app.launch()
        dismissTour()
        openCard("Frank")
        addWithOptions("Evening pills", mode: "Repeating", day: nil, hour: "8", minute: "00", ampm: "PM", alertMenuShot: true, tag: "12")
    }

    func test13_eveningPillsAgain() {
        app.launch()
        dismissTour()
        openCard("Frank")
        addWithOptions("Evening pills", mode: "Repeating", day: nil, hour: "8", minute: "00", ampm: "PM", tag: "13")
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap(); Thread.sleep(forTimeInterval: 1) }
        snap("13-6-card")
        dumpAll("13-card")
    }

    func closeKeyboard() {
        let kb = app.buttons.matching(identifier: "keyboard.chevron.compact.down").firstMatch
        if kb.exists && kb.isHittable { kb.tap(); Thread.sleep(forTimeInterval: 1) }
    }

    func test14_bpAndWeight() {
        app.launch()
        dismissTour()
        openCard("Frank")
        addWithOptions("Blood pressure", mode: "Repeating", day: nil, hour: "7", minute: "30", ampm: "AM", tag: "14bp")
        closeKeyboard()
        addWithOptions("Weigh Frank", mode: "Repeating", day: "Monday", hour: "7", minute: "30", ampm: "AM", tag: "14wt")
        closeKeyboard()
        let t = app.staticTexts["Frank"].firstMatch
        bringIntoView(t)
        snap("14z-card-top")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
        Thread.sleep(forTimeInterval: 0.6)
        snap("14z-card-bottom")
        dumpAll("14-card")
        tapButton("Close Frank")
        Thread.sleep(forTimeInterval: 1)
        snap("14z-closed")
        dumpAll("14-closed")
    }

    func test15_appointmentAndBakeSale() {
        app.launch()
        dismissTour()
        snap("15a-launch")
        openCard("Frank")
        let f = addTaskField()
        f.typeText("Cardiology appointment Thursday December 17 at 10:30")
        snap("15b-typed-appt")
        tapButton("Smart Add")
        Thread.sleep(forTimeInterval: 4)
        snap("15c-after-smart-add")
        dumpAll("15appt")
        closeKeyboard()
        if app.buttons["OK"].exists && app.buttons["OK"].isHittable { snap("15c2-popup"); app.buttons["OK"].tap(); Thread.sleep(forTimeInterval: 1) }
        let t = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Cardiology'")).firstMatch
        if t.exists { bringIntoView(t) }
        snap("15d-appt-row")
        dumpAll("15apptrow")
        // the bake sale, in Church
        openCard("Church")
        let f2 = addTaskField()
        f2.typeText("Bake sale Saturday December 19, bring 3 dozen cookies")
        tapButton("Smart Add")
        Thread.sleep(forTimeInterval: 4)
        snap("15e-after-smart-add-bake")
        dumpAll("15bake")
        closeKeyboard()
        if app.buttons["OK"].exists && app.buttons["OK"].isHittable { snap("15e2-popup"); app.buttons["OK"].tap(); Thread.sleep(forTimeInterval: 1) }
        let t2 = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Bake'")).firstMatch
        if t2.exists { bringIntoView(t2) }
        snap("15f-bake-row")
        dumpAll("15bakerow")
    }

    func tapFirst(_ pred: String, _ tag: String) -> Bool {
        let b = app.buttons.matching(NSPredicate(format: pred)).firstMatch
        if b.waitForExistence(timeout: 2) { bringIntoView(b); if b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 1.2); return true } }
        print("REVIEW: [\(tag)] nothing for \(pred)")
        return false
    }

    func openRowOptions(_ name: String, _ tag: String) -> Bool {
        // the options button follows the task's name in the tree: find the one after the row's Complete button
        let all = app.buttons.allElementsBoundByIndex
        var seen = false
        for b in all where b.exists {
            if b.label == "Complete \(name)" || b.label.hasPrefix("Complete \(name)") { seen = true; continue }
            if seen && b.label.hasPrefix("Task options") { bringIntoView(b); b.tap(); Thread.sleep(forTimeInterval: 1.2); return true }
        }
        print("REVIEW: [\(tag)] no options for \(name)")
        return false
    }

    func test16_setDatesAndAlert() {
        app.launch()
        dismissTour()
        openCard("Frank")
        _ = tapFirst("label == 'Set date to Thursday, December 17'", "16")
        snap("16a-after-set-date-appt")
        dumpAll("16a")
        if app.buttons["OK"].exists && app.buttons["OK"].isHittable { app.buttons["OK"].tap(); Thread.sleep(forTimeInterval: 1) }
        let t = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Cardiology'")).firstMatch
        if !t.exists { openCard("Frank") }
        if t.exists { bringIntoView(t) }
        snap("16b-appt-in-its-week")
        dumpAll("16b")
        if openRowOptions("Cardiology appointment", "16") {
            snap("16c-appt-options")
            if tapFirst("label BEGINSWITH 'Time'", "16") {
                let alert = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Alert'")).firstMatch
                alert.tap(); Thread.sleep(forTimeInterval: 1)
                snap("16d-alert-menu")
                dumpAll("16d")
                let hour = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'hour'")).firstMatch
                if hour.exists && !hour.isHittable { app.buttons["15 min before"].firstMatch.swipeUp(); Thread.sleep(forTimeInterval: 0.6) }
                if hour.exists && hour.isHittable { hour.tap() } else { print("REVIEW: no hittable hour option") }
                Thread.sleep(forTimeInterval: 0.8)
                snap("16e-alert-hour")
                dumpAll("16e")
                tapButton("Set"); Thread.sleep(forTimeInterval: 1)
                snap("16f-after-set")
                dumpAll("16f")
                tapButton("Done"); Thread.sleep(forTimeInterval: 1)
            }
        }
        snap("16g-appt-row-final")
        dumpAll("16g")
    }

    func test17_bakeDateAndSettings() {
        app.launch()
        dismissTour()
        openCard("Frank")
        _ = tapFirst("label == 'Set date to Saturday, December 19'", "17")
        snap("17a-after-set-date-bake")
        dumpAll("17a")
        if app.buttons["OK"].exists && app.buttons["OK"].isHittable { app.buttons["OK"].tap(); Thread.sleep(forTimeInterval: 1) }
        let t = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Bake'")).firstMatch
        if t.exists { bringIntoView(t) }
        snap("17b-bake-in-its-week")
        dumpAll("17b")
        // Settings
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.5)
        for i in 0..<8 {
            snap("17c-settings-\(i)")
            dumpTexts("17set\(i)")
            dumpButtons("17setb\(i)")
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.8)
        }
    }

    func test18_helpAboutReminders() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.5)
        let help = app.buttons.matching(NSPredicate(format: "label CONTAINS 'How to Use Tasquel'")).firstMatch
        for _ in 0..<8 { if help.exists && help.isHittable { break }; app.swipeUp(); Thread.sleep(forTimeInterval: 0.6) }
        help.tap()
        Thread.sleep(forTimeInterval: 1.5)
        snap("18a-help-open")
        dumpButtons("18help")
        let tabs = ["Q&A", "Weeks", "Cards", "Tasks", "Types", "Modes", "Dates"]
        for tab in tabs {
            let b = app.buttons[tab].firstMatch
            if !b.exists { print("REVIEW: no tab \(tab)"); continue }
            let fr = b.frame
            if fr.minX < 0 || fr.maxX > 402 {
                // scroll the pill row toward it
                let row = app.buttons["Q&A"].firstMatch
                let y = (row.exists ? row.frame.midY : fr.midY) / 874
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: y)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: y)))
                Thread.sleep(forTimeInterval: 0.8)
            }
            b.tap()
            Thread.sleep(forTimeInterval: 1.2)
            for i in 0..<14 {
                var hit = false
                for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minY > 0 && t.frame.minY < 874 {
                    print("HELPTEXT[\(tab)]: \(t.label)")
                    let l = t.label.lowercased()
                    if l.contains("remind") || l.contains("alert") || l.contains("snooze") || l.contains("notification") || l.contains("mark done") { hit = true }
                }
                if hit || i == 0 { snap("18-help-\(tab.replacingOccurrences(of: "&", with: "and"))-\(i)") }
                let before = app.staticTexts.allElementsBoundByIndex.filter { $0.exists && $0.frame.minY > 0 && $0.frame.minY < 874 }.map { $0.label }.joined()
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
                Thread.sleep(forTimeInterval: 0.6)
                let after = app.staticTexts.allElementsBoundByIndex.filter { $0.exists && $0.frame.minY > 0 && $0.frame.minY < 874 }.map { $0.label }.joined()
                if before == after { break }
            }
        }
    }

    func tapComplete(_ name: String) {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Complete \(name)")).firstMatch
        if b.waitForExistence(timeout: 2) { bringIntoView(b); b.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: no Complete \(name)") }
    }

    func test19_thursday() {
        launch(on: "2026-12-10")
        dismissTour()
        snap("19a-thu-home")
        dumpAll("19a")
        if app.buttons["OK"].exists { snap("19a2-popup") }
        openCard("Frank")
        snap("19b-thu-frank")
        dumpAll("19b")
        tapComplete("Morning pills")
        snap("19c-ticked-morning")
        tapComplete("Blood pressure")
        snap("19d-ticked-bp")
        dumpAll("19d")
        let t = app.staticTexts["Frank"].firstMatch
        bringIntoView(t)
        snap("19e-frank-top")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
        Thread.sleep(forTimeInterval: 0.6)
        snap("19f-frank-lower")
        dumpAll("19f")
    }

    func test20_helpTasksDates() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.5)
        let help = app.buttons.matching(NSPredicate(format: "label CONTAINS 'How to Use Tasquel'")).firstMatch
        for _ in 0..<8 { if help.exists && help.isHittable { break }; app.swipeUp(); Thread.sleep(forTimeInterval: 0.6) }
        help.tap()
        Thread.sleep(forTimeInterval: 1.5)
        for tab in ["Tasks", "Dates"] {
            let row = app.buttons["Q&A"].firstMatch
            let b = app.buttons[tab].firstMatch
            var tries = 0
            while (b.frame.maxX > 402 || b.frame.minX < 0) && tries < 4 {
                let y = row.frame.midY / 874
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: y)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: y)))
                Thread.sleep(forTimeInterval: 0.6); tries += 1
            }
            b.tap()
            Thread.sleep(forTimeInterval: 1.2)
            var last = ""
            for i in 0..<16 {
                let tree = app.debugDescription
                if tree == last { break }
                last = tree
                snap("20-help-\(tab)-\(i)")
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)))
                Thread.sleep(forTimeInterval: 0.5)
            }
        }
    }

    func test21_thursdayTickAndMove() {
        launch(on: "2026-12-10")
        dismissTour()
        snap("21a-thu-home")
        dumpAll("21a")
        openCard("Frank")
        snap("21b-thu-frank")
        tapComplete("Morning pills")
        tapComplete("Blood pressure")
        let t = app.staticTexts["Frank"].firstMatch
        bringIntoView(t)
        snap("21c-ticked-top")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
        Thread.sleep(forTimeInterval: 0.6)
        snap("21d-ticked-lower")
        dumpAll("21d")
        // the bake sale is with Frank next week: move it to Church
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        let bake = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Bake sale'")).firstMatch
        if !bake.exists { openCard("Frank") }
        if bake.waitForExistence(timeout: 2) { bringIntoView(bake) }
        snap("21e-next-week-bake")
        if openRowOptions("Bake sale", "21") {
            snap("21f-bake-options")
            if tapFirst("label == 'Move to another card'", "21") {
                snap("21g-move-picker")
                dumpAll("21g")
                if !tapFirst("label CONTAINS 'Church'", "21") { print("REVIEW: no Church in picker") }
                snap("21h-after-move")
                dumpAll("21h")
            }
        }
        openCard("Church")
        let bake2 = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Bake sale'")).firstMatch
        if bake2.exists { bringIntoView(bake2) }
        snap("21i-church-card")
        dumpAll("21i")
    }

    func test22_searchAndFriday() {
        launch(on: "2026-12-10")
        dismissTour()
        let strip = app.buttons["Week days"].firstMatch
        strip.tap()
        Thread.sleep(forTimeInterval: 1.5)
        snap("22a-dropdown")
        dumpAll("22a")
        let search = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Search'")).firstMatch
        if search.exists {
            search.tap(); Thread.sleep(forTimeInterval: 1.2)
            snap("22b-search-open")
            app.typeText("cardio")
            Thread.sleep(forTimeInterval: 1.5)
            snap("22c-search-typed")
            dumpAll("22c")
            let res = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Cardiology'")).firstMatch
            if res.exists { res.tap(); Thread.sleep(forTimeInterval: 2); snap("22d-search-result-tapped"); dumpAll("22d") } else { print("REVIEW: no result button") }
        } else { print("REVIEW: no search in drop-down") }
        // Friday
        app.terminate()
        launch(on: "2026-12-11")
        dismissTour()
        openCard("Frank")
        let t = app.staticTexts["Frank"].firstMatch
        bringIntoView(t)
        snap("22e-friday-frank")
        dumpAll("22e")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
        Thread.sleep(forTimeInterval: 0.6)
        snap("22f-friday-frank-lower")
    }

    func test23_moveToChurchSearchFriday() {
        launch(on: "2026-12-10")
        dismissTour()
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        openCard("Work")
        let bake = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Bake sale'")).firstMatch
        if bake.waitForExistence(timeout: 2) { bringIntoView(bake) }
        snap("23a-bake-in-work")
        if openRowOptions("Bake sale", "23") {
            if tapFirst("label == 'Move to another card'", "23") {
                let church = app.buttons["Church"].firstMatch
                print("REVIEW: church frame \(church.frame) hittable \(church.isHittable)")
                if church.isHittable { church.tap() } else { church.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)).tap() }
                Thread.sleep(forTimeInterval: 1.5)
                snap("23b-after-move")
                dumpTexts("23b")
            }
        }
        if app.buttons["Done"].exists && app.buttons["Done"].isHittable { app.buttons["Done"].tap(); Thread.sleep(forTimeInterval: 1) }
        openCard("Church")
        let bake2 = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Bake sale'")).firstMatch
        if bake2.exists { bringIntoView(bake2) }
        snap("23c-church-card")
        dumpAll("23c")
        // goal 6: find the cardiology appointment by typing
        tapButton("Back to This Week")
        Thread.sleep(forTimeInterval: 1.5)
        let strip = app.buttons["Week days"].firstMatch
        strip.tap()
        Thread.sleep(forTimeInterval: 1.5)
        snap("23d-dropdown")
        dumpAll("23d")
        let search = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Search'")).firstMatch
        if search.exists {
            search.tap(); Thread.sleep(forTimeInterval: 1.2)
            snap("23e-search-open")
            app.typeText("cardio")
            Thread.sleep(forTimeInterval: 1.5)
            snap("23f-search-typed")
            dumpAll("23f")
            let res = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Cardiology'")).firstMatch
            if res.exists { res.tap(); Thread.sleep(forTimeInterval: 2); snap("23g-search-result-tapped"); dumpAll("23g") } else { print("REVIEW: no result button") }
        } else { print("REVIEW: no search in drop-down") }
        // Friday
        app.terminate()
        launch(on: "2026-12-11")
        dismissTour()
        openCard("Frank")
        let t = app.staticTexts["Frank"].firstMatch
        bringIntoView(t)
        snap("23h-friday-frank")
        dumpAll("23h")
    }

    func closeRollUpIfShown(_ tag: String) {
        Thread.sleep(forTimeInterval: 1.5)
        snap("\(tag)-launch")
        dumpTexts("\(tag)-launch")
        let close = app.buttons["Close"].firstMatch
        if close.exists && close.isHittable {
            app.swipeUp(); Thread.sleep(forTimeInterval: 0.6)
            snap("\(tag)-rollup-scrolled")
            dumpAll("\(tag)-rollup")
            close.tap(); Thread.sleep(forTimeInterval: 1.2)
        }
    }

    func test24_mondayAndJanuary() {
        launch(on: "2026-12-14")
        dismissTour()
        closeRollUpIfShown("24a")
        snap("24b-monday-home")
        openCard("Frank")
        let t = app.staticTexts["Frank"].firstMatch
        bringIntoView(t)
        snap("24c-monday-frank-top")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
        Thread.sleep(forTimeInterval: 0.6)
        snap("24d-monday-frank-lower")
        dumpAll("24d")
        // goal 8: January appointment
        let f = addTaskField()
        f.typeText("Frank's doctor appointment Tuesday January 12 at 9 AM")
        tapButton("Smart Add")
        Thread.sleep(forTimeInterval: 4)
        snap("24e-jan-appt-added")
        dumpTexts("24e")
        closeKeyboard()
        if tapFirst("label BEGINSWITH 'Set date to'", "24e") {
            snap("24f-jan-appt-moved")
            dumpTexts("24f")
            if app.buttons["OK"].exists && app.buttons["OK"].isHittable { app.buttons["OK"].tap(); Thread.sleep(forTimeInterval: 1) }
        }
        if openRowOptions("Frank's doctor appointment", "24") {
            snap("24g-jan-options")
            dumpTexts("24g")
            if tapFirst("label BEGINSWITH 'Time'", "24") {
                let alert = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Alert'")).firstMatch
                alert.tap(); Thread.sleep(forTimeInterval: 1)
                snap("24h-jan-alert-menu")
                dumpAll("24h")
                tapButton("At the time"); Thread.sleep(forTimeInterval: 0.6)
                tapButton("Cancel"); Thread.sleep(forTimeInterval: 0.8)
            }
            tapButton("Done"); Thread.sleep(forTimeInterval: 1)
        }
        let row = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH \"Frank's doctor\"")).firstMatch
        if row.exists { bringIntoView(row) }
        snap("24i-jan-appt-row")
        dumpTexts("24i")
        // the refill
        tapButton("Back to This Week")
        Thread.sleep(forTimeInterval: 1.5)
        let f2 = addTaskField()
        f2.typeText("Refill Frank's prescription by January 8")
        tapButton("Smart Add")
        Thread.sleep(forTimeInterval: 4)
        snap("24j-refill-added")
        dumpTexts("24j")
        closeKeyboard()
        if tapFirst("label BEGINSWITH 'Set date to'", "24j") {
            snap("24k-refill-date-set")
            dumpTexts("24k")
            if app.buttons["OK"].exists && app.buttons["OK"].isHittable { app.buttons["OK"].tap(); Thread.sleep(forTimeInterval: 1) }
        }
        let r2 = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Refill'")).firstMatch
        if r2.exists { bringIntoView(r2) }
        snap("24l-refill-row")
        dumpAll("24l")
    }

    func test25_january11() {
        launch(on: "2027-01-11")
        dismissTour()
        closeRollUpIfShown("25a")
        snap("25b-jan-home")
        dumpAll("25b")
        openCard("Frank")
        let t = app.staticTexts["Frank"].firstMatch
        bringIntoView(t)
        snap("25c-jan-frank-top")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
        Thread.sleep(forTimeInterval: 0.6)
        snap("25d-jan-frank-lower")
        dumpAll("25d")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
        Thread.sleep(forTimeInterval: 0.6)
        snap("25e-jan-frank-lower2")
        dumpAll("25e")
        // the week's drop-down
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.5)
        snap("25f-jan-dropdown")
        dumpAll("25f")
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        // goal 10: the app icon
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.5)
        snap("25g-settings-icon")
        dumpAll("25g")
        let carousel = app.otherElements["App Icon Carousel"].firstMatch
        let c = carousel.exists ? carousel : app.scrollViews["App Icon Carousel"].firstMatch
        if c.exists { c.swipeLeft(); Thread.sleep(forTimeInterval: 0.8) }
        snap("25h-icon-carousel-swiped")
        dumpButtons("25h")
        let pick = app.buttons["App Icon Notepad"].firstMatch
        if pick.exists { if pick.isHittable { pick.tap() } else { pick.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() } ; Thread.sleep(forTimeInterval: 2) } else { print("REVIEW: no Notepad icon") }
        snap("25i-icon-picked")
        dumpAll("25i")
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for label in ["OK", "Ok"] { if app.alerts.buttons[label].exists { app.alerts.buttons[label].tap(); break }; if sb.alerts.buttons[label].exists { sb.alerts.buttons[label].tap(); break } }
        Thread.sleep(forTimeInterval: 1)
        snap("25j-after-icon-alert")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Close all cards")
        Thread.sleep(forTimeInterval: 1)
        snap("25k-final-home")
        app.swipeUp(); Thread.sleep(forTimeInterval: 0.8)
        snap("25l-final-home-lower")
        dumpAll("25l")
    }
}
