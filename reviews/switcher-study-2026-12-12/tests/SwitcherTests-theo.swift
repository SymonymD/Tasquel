import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-theo-1212"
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
    }

    /// First minute: launch, skip the tour at once, look at the main screen.
    func test01_firstLook() {
        app.launch()
        snap("01a-launch")
        if !tapButton("Skip", timeout: 4) { dismissTour() }
        snap("01b-after-skip")
        // If anything else is on top (a sheet, What's New), snap it.
        app.swipeUp()
        snap("01c-scrolled")
        app.swipeDown()
        snap("01d-back-top")
    }

    func printButtons(_ tag: String) {
        let labels = app.buttons.allElementsBoundByIndex.filter { $0.exists }.map { "\($0.label)|\($0.identifier)|\($0.isHittable)" }
        print("STUDY \(tag) buttons: \(labels.joined(separator: " ; "))")
    }

    /// Goal 1: places for station, home and training. Try Edit first.
    func test02_editLook() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        snap("02a-edit")
        let adds = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'add' OR label CONTAINS[c] 'new'")).allElementsBoundByIndex
        for b in adds { print("STUDY add-ish: \(b.label) hittable=\(b.isHittable)") }
        if let b = adds.first(where: { $0.isHittable }) {
            b.tap()
            snap("02b-add-tapped")
        }
    }

    func test03_addCategory() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        let add = app.buttons["Add Category"].firstMatch
        if add.waitForExistence(timeout: 3) { tapCenter(add) }
        snap("03a-add-category")
        printButtons("03a")
        let tfs = app.textFields.allElementsBoundByIndex
        for t in tfs { print("STUDY textfield: '\(t.label)' ph='\(t.placeholderValue ?? "")' val='\(t.value ?? "")'") }
        let tvs = app.textViews.allElementsBoundByIndex
        for t in tvs { print("STUDY textview: '\(t.label)' val='\(t.value ?? "")'") }
    }

    func printFields(_ tag: String) {
        for t in app.textFields.allElementsBoundByIndex { print("STUDY \(tag) textfield: '\(t.label)' id='\(t.identifier)' ph='\(t.placeholderValue ?? "")' val='\(t.value ?? "")' hit=\(t.isHittable)") }
        for t in app.textViews.allElementsBoundByIndex { print("STUDY \(tag) textview: '\(t.label)' id='\(t.identifier)' val='\(t.value ?? "")' hit=\(t.isHittable)") }
    }

    func test04_createStation() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        let add = app.buttons["Add Category"].firstMatch
        if add.waitForExistence(timeout: 3) { tapCenter(add) }
        tapButton("Create New Category")
        snap("04a-create-new")
        printButtons("04a")
        printFields("04a")
        if let tf = app.textFields.allElementsBoundByIndex.first(where: { $0.isHittable }) {
            tf.tap()
            tf.typeText("Station")
            snap("04b-typed-station")
            printButtons("04b")
        }
    }

    func dismissKeyboardTip() {
        let c = app.buttons["Continue"]
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    func createCategory(_ name: String, iconWords: [String], step: String) {
        tapButton("Create New Category")
        dismissKeyboardTip()
        guard let tf = app.textFields.allElementsBoundByIndex.first(where: { $0.isHittable }) else { print("STUDY no field"); return }
        tf.tap()
        dismissKeyboardTip()
        tf.typeText(name)
        let icon = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).firstMatch
        if icon.exists {
            icon.tap()
            snap("\(step)-icon-picker")
            let all = app.buttons.allElementsBoundByIndex.map { $0.label }
            print("STUDY \(step) icon labels: \(all.joined(separator: " ; "))")
            var picked = false
            for w in iconWords {
                let b = app.buttons.matching(NSPredicate(format: "label == %@", w)).allElementsBoundByIndex.first(where: { $0.isHittable })
                if let b = b { print("STUDY picked icon \(b.label)"); b.tap(); picked = true; break }
            }
            if !picked { print("STUDY no icon matched for \(name)") }
            Thread.sleep(forTimeInterval: 0.6)
            snap("\(step)-after-icon")
        }
        if let b = hittableButton("Add Category") { b.tap() } else { print("STUDY no Add Category button") }
        Thread.sleep(forTimeInterval: 0.6)
    }

    func test05_createPlaces() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        let add = app.buttons["Add Category"].firstMatch
        if add.waitForExistence(timeout: 3) { tapCenter(add) }
        createCategory("Station", iconWords: ["Tools", "Work"], step: "05a")
        snap("05b-station-added")
        createCategory("Home", iconWords: ["Home"], step: "05c")
        createCategory("Training", iconWords: ["Reading", "Ideas"], step: "05d")
        snap("05e-three-added")
        if let d = hittableButton("Done") { d.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("05f-board")
        tapButton("Done Editing")
        snap("05g-board-done")
    }

    func openCard(_ name: String) {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if b.waitForExistence(timeout: 3) { b.tap() } else { print("STUDY no card \(name)") }
        Thread.sleep(forTimeInterval: 0.8)
    }

    /// Goal 2a: open Station and look at how to add a task.
    func test06_openStation() {
        app.launch()
        dismissTour()
        openCard("Station")
        snap("06a-station-open")
        printButtons("06a")
        printFields("06a")
    }

    /// The field that has keyboard focus, or the first hittable text field/view.
    func activeField() -> XCUIElement? {
        let focused = app.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        if focused.exists { return focused }
        if let t = app.textFields.allElementsBoundByIndex.first(where: { $0.isHittable }) { return t }
        if let t = app.textViews.allElementsBoundByIndex.first(where: { $0.isHittable }) { return t }
        return nil
    }

    /// Goal 2b: type the rotation into Station.
    func test07_typeShift() {
        app.launch()
        dismissTour()
        openCard("Station")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 0.6)
        dismissKeyboardTip()
        printFields("07a")
        guard let f = activeField() else { snap("07a-nofield"); return }
        f.typeText("Shift every 3 days starting Thu Dec 17 7am")
        snap("07a-typed-shift")
        f.typeText("\n")
        Thread.sleep(forTimeInterval: 3)
        snap("07b-shift-entered")
        printButtons("07b")
        printFields("07b")
    }

    func printTexts(_ tag: String, matching words: [String]) {
        for e in app.descendants(matching: .any).allElementsBoundByIndex {
            let l = e.label
            let v = (e.value as? String) ?? ""
            if words.contains(where: { l.localizedCaseInsensitiveContains($0) || v.localizedCaseInsensitiveContains($0) }) {
                print("STUDY \(tag) [\(e.elementType.rawValue)] '\(l)' = '\(v)'")
            }
        }
    }

    func addTask(_ text: String, shot: String) {
        let f = app.textFields["Add task"].firstMatch
        if !f.waitForExistence(timeout: 3) { tapButton("Add task") }
        if !(f.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { f.tap() }
        dismissKeyboardTip()
        f.typeText(text)
        f.typeText("\n")
        Thread.sleep(forTimeInterval: 3)
        snap(shot)
    }

    /// Goal 2c: gear bag and union meeting in Station, furnace filter in Home.
    func test08_moreTasks() {
        app.launch()
        dismissTour()
        openCard("Station")
        tapButton("Add task")
        addTask("Pack gear bag every 3 days from Dec 16 at 8pm", shot: "08a-gearbag")
        printTexts("08a", matching: ["gear", "Added", "Shift"])
        addTask("Union meeting first Tuesday of every month 7pm", shot: "08b-union")
        printTexts("08b", matching: ["Union", "Added"])
        tapButton("Done")
        tapButton("Close Station")
        openCard("Home")
        tapButton("Add task")
        addTask("Change furnace filter every 90 days last done Nov 1", shot: "08c-furnace")
        printTexts("08c", matching: ["furnace", "Added"])
        tapButton("Done")
        snap("08d-home")
    }

    /// Goal 2d: union meeting in Station, furnace filter in Home.
    func test09_unionFurnace() {
        app.launch()
        dismissTour()
        openCard("Station")
        tapButton("Add task")
        addTask("Union meeting first Tuesday of every month 7pm", shot: "09a-union")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 0.5)
        snap("09b-station-all")
        tapButton("Close Station")
        openCard("Home")
        tapButton("Add task")
        addTask("Change furnace filter every 90 days last done Nov 1", shot: "09c-furnace")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 0.5)
        snap("09d-home")
    }

    /// Goal 2e: fix the furnace filter (wrong card, wrong date). Look at its menu.
    func test10_furnaceMenu() {
        app.launch()
        dismissTour()
        snap("10a-launch")
        if tapButton("Don't Hide", timeout: 2) { snap("10b-after-dont-hide") }
        let st = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Station'")).firstMatch
        if st.exists { st.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("10c-station")
        let row = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Change furnace'")).firstMatch
        if row.waitForExistence(timeout: 3) {
            row.press(forDuration: 1.2)
            Thread.sleep(forTimeInterval: 0.8)
            snap("10d-furnace-longpress")
            printButtons("10d")
        } else { print("STUDY no furnace row") }
    }

    func test11_furnaceOptions() {
        app.launch()
        dismissTour()
        openCard("Station")
        let opt = app.buttons.matching(NSPredicate(format: "label == 'Task options: Checkbox, Carry Over, every 90 days'")).firstMatch
        if opt.waitForExistence(timeout: 3) { opt.tap() } else { print("STUDY no options") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("11a-furnace-options")
        printButtons("11a")
    }

    func furnaceOptions() {
        let opt = app.buttons.matching(NSPredicate(format: "label == 'Task options: Checkbox, Carry Over, every 90 days'")).firstMatch
        if opt.waitForExistence(timeout: 3) { opt.tap() } else { print("STUDY no options") }
        Thread.sleep(forTimeInterval: 0.8)
    }

    func test12_furnaceMoveDate() {
        app.launch()
        dismissTour()
        openCard("Station")
        furnaceOptions()
        let mv = app.buttons["Move to another card"]
        if mv.exists { mv.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("12a-move")
        printButtons("12a")
        if let h = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Home'")).allElementsBoundByIndex.last(where: { $0.isHittable }) {
            print("STUDY tapping \(h.label)")
            h.tap()
            Thread.sleep(forTimeInterval: 1)
        }
        snap("12b-after-move")
        printButtons("12b")
    }

    func test13_furnaceDate() {
        app.launch()
        dismissTour()
        openCard("Home")
        snap("13a-home")
        let chip = app.buttons["Change date of Change furnace filter last done"]
        if chip.waitForExistence(timeout: 3) { chip.tap() } else { print("STUDY no chip") }
        Thread.sleep(forTimeInterval: 1)
        snap("13b-date-chip")
        printButtons("13b")
    }

    func test14_furnaceFix() {
        app.launch()
        dismissTour()
        openCard("Home")
        let chip = app.buttons["Change date of Change furnace filter last done"]
        if chip.waitForExistence(timeout: 3) { chip.tap() }
        Thread.sleep(forTimeInterval: 1)
        for _ in 0..<10 { tapButton("Previous month"); Thread.sleep(forTimeInterval: 0.3) }
        snap("14a-jan-2027")
        if !tapButton("Saturday, January 30") { printButtons("14a") }
        Thread.sleep(forTimeInterval: 0.5)
        snap("14b-jan30-picked")
        tapButton("Set")
        Thread.sleep(forTimeInterval: 1)
        snap("14c-after-set")
        // Rename: tap the title.
        let t = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Change furnace'")).firstMatch
        if t.exists { t.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("14d-title-tapped")
        printFields("14d")
        printButtons("14d")
    }

    func test15_renameAndPeek() {
        app.launch()
        dismissTour()
        openCard("Home")
        let t = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Change furnace'")).firstMatch
        if t.waitForExistence(timeout: 3) { t.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        let f = app.textFields["Task name"]
        if f.exists {
            dismissKeyboardTip()
            let cur = (f.value as? String) ?? ""
            // move to end and delete " last done"
            f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: max(0, cur.count - "Change furnace filter".count)))
            snap("15a-renamed-typing")
            tapButton("Save Name")
        }
        Thread.sleep(forTimeInterval: 0.8)
        snap("15b-renamed")
        tapButton("Close Home")
        openCard("Station")
        for name in ["Shift", "Pack gear bag", "Union meeting Tuesday"] {
            let chip = app.buttons["Change date of \(name)"]
            if chip.waitForExistence(timeout: 3) { chip.tap() } else { print("STUDY no chip \(name)"); continue }
            Thread.sleep(forTimeInterval: 1)
            let tag = name.prefix(5).replacingOccurrences(of: " ", with: "")
            snap("15c-\(tag)-picker")
            tapButton("Next month")
            Thread.sleep(forTimeInterval: 0.5)
            snap("15d-\(tag)-picker-next")
            tapButton("Cancel")
            Thread.sleep(forTimeInterval: 0.6)
        }
    }

    /// Goal 3 (gym) and goal 4 (coming weeks).
    func test16_gymAndWeeks() {
        app.launch()
        dismissTour()
        openCard("Fitness")
        tapButton("Add task")
        addTask("Gym 3 days a week", shot: "16a-gym-added")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 0.6)
        snap("16b-fitness")
        printButtons("16b")
        tapButton("Close Fitness")
        // Goal 4: the calendar button at the bottom.
        tapButton("Go to week")
        Thread.sleep(forTimeInterval: 1)
        snap("16c-go-to-week")
        printButtons("16c")
    }

    func printWeekValues(_ tag: String) {
        let q = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Week of' OR identifier BEGINSWITH 'Calendar chip'"))
        let n = q.count
        for i in 0..<n {
            let e = q.element(boundBy: i)
            guard e.exists else { continue }
            print("STUDY \(tag) \(e.label) => \((e.value as? String) ?? "")")
        }
    }

    func test17_weeksCalendar() {
        app.launch()
        dismissTour()
        tapButton("Go to week")
        Thread.sleep(forTimeInterval: 1)
        printWeekValues("17a")
        let sheet = app.otherElements.containing(.button, identifier: "Go").firstMatch
        app.swipeUp()
        Thread.sleep(forTimeInterval: 0.6)
        snap("17a-weeks-scrolled1")
        app.swipeUp()
        Thread.sleep(forTimeInterval: 0.6)
        snap("17b-weeks-scrolled2")
        printWeekValues("17b")
        _ = sheet
        let chip = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'Calendar chip'")).allElementsBoundByIndex.first(where: { $0.isHittable })
        if let c = chip {
            c.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("17c-chip-tapped")
            printButtons("17c")
        }
    }

    func test18_gymGoal() {
        app.launch()
        dismissTour()
        openCard("Fitness")
        let opt = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opt.waitForExistence(timeout: 3) { opt.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Goal")
        Thread.sleep(forTimeInterval: 0.8)
        snap("18a-gym-goal")
        printButtons("18a")
        printFields("18a")
    }

    func test19_gymGoalSetup() {
        app.launch()
        dismissTour()
        openCard("Fitness")
        snap("19a-fitness-now")
        let opt = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        if opt.waitForExistence(timeout: 3) { opt.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Repeating")
        Thread.sleep(forTimeInterval: 0.5)
        snap("19b-repeating")
        if let d = hittableButton("Done") { d.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("19c-goal-row")
        printButtons("19c")
        let unit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Goal unit'")).firstMatch
        if unit.exists && unit.isHittable {
            unit.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("19d-goal-units")
            printButtons("19d")
            let pick = ["Days", "Times", "Sessions", "Visits"].compactMap { w in app.buttons.matching(NSPredicate(format: "label ==[c] %@", w)).allElementsBoundByIndex.first(where: { $0.isHittable }) }.first
            if let p = pick { print("STUDY unit pick \(p.label)"); p.tap() } else { app.tap() }
            Thread.sleep(forTimeInterval: 0.6)
        }
        let target = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Target'")).firstMatch
        if target.exists {
            target.tap()
            dismissKeyboardTip()
            target.typeText("3")
            snap("19e-target-typed")
            if let s = hittableButton("Set") { s.tap() }
            Thread.sleep(forTimeInterval: 0.8)
        }
        snap("19f-gym-goal-set")
        printButtons("19f")
    }

    func dumpTasks(_ tag: String) {
        let q = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Complete '"))
        for i in 0..<q.count {
            let e = q.element(boundBy: i)
            guard e.exists else { continue }
            print("STUDY \(tag) \(e.label) => \((e.value as? String) ?? "")")
        }
        let s = app.staticTexts.matching(NSPredicate(format: "value CONTAINS 'repeat' OR value CONTAINS 'day' OR value CONTAINS 'date'"))
        for i in 0..<s.count {
            let e = s.element(boundBy: i)
            guard e.exists else { continue }
            print("STUDY \(tag) text \(e.label) => \((e.value as? String) ?? "")")
        }
    }

    func test20_weekStrip() {
        app.launch()
        dismissTour()
        let wd = app.buttons["Week days"]
        if wd.exists { wd.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("20a-week-dropdown")
        printButtons("20a")
        // close it again by tapping the strip
        if wd.exists && wd.isHittable { wd.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        for (i, wk) in ["dec21", "dec28", "jan04"].enumerated() {
            tapButton("Next week")
            Thread.sleep(forTimeInterval: 1.2)
            openCard("Station")
            snap("20\(["b","c","d"][i])-\(wk)-station")
            dumpTasks("20-\(wk)")
            tapButton("Close Station")
        }
    }

    /// Goal 5: Thursday Dec 17, shift day.
    func test21_thursday() {
        launch(on: "2026-12-17")
        dismissTour()
        snap("21a-thu-board")
        // Any banner or sheet about yesterday?
        printButtons("21a")
        openCard("Station")
        snap("21b-thu-station")
        dumpTasks("21b")
        let gear = app.buttons.matching(NSPredicate(format: "label == 'Complete Pack gear bag'")).firstMatch
        if gear.exists && gear.isHittable { gear.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("STUDY gear bag not hittable/exists=\(gear.exists)") }
        snap("21c-gear-ticked")
        dumpTasks("21c")
        let shift = app.buttons.matching(NSPredicate(format: "label == 'Complete Shift'")).firstMatch
        if shift.exists && shift.isHittable { shift.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("STUDY shift not hittable/exists=\(shift.exists)") }
        snap("21d-shift-ticked")
        dumpTasks("21d")
        tapButton("Close Station")
        openCard("Fitness")
        tapButton("Add 1")
        Thread.sleep(forTimeInterval: 1)
        snap("21e-gym-plus1")
        printButtons("21e")
        tapButton("Close Fitness")
        Thread.sleep(forTimeInterval: 0.6)
        snap("21f-thu-board-after")
    }

    func closeCard(_ name: String) {
        let c = app.buttons["Close \(name)"]
        guard c.exists else { return }
        let h = app.windows.firstMatch.frame.height
        var tries = 0
        while c.frame.midY > h * 0.75 && tries < 3 {
            app.swipeUp(velocity: .slow); tries += 1; Thread.sleep(forTimeInterval: 0.5)
        }
        if c.isHittable && c.frame.midY < h * 0.85 { c.tap() } else { print("STUDY close \(name) not reachable at \(c.frame)") }
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Goal 5 again: fix the wrong tick, tick last night's gear bag, record the gym.
    func test22_thursdayFix() {
        launch(on: "2026-12-17")
        dismissTour()
        if app.buttons["Done Editing"].exists { tapButton("Done Editing") }
        openCard("Station")
        let wrong = app.buttons.matching(NSPredicate(format: "label == 'Mark Pack gear bag incomplete'")).firstMatch
        if wrong.exists { wrong.tap(); Thread.sleep(forTimeInterval: 1) }
        let late = app.buttons.matching(NSPredicate(format: "label == 'Complete Pack gear bag' AND value CONTAINS 'late'")).firstMatch
        if late.exists && late.isHittable { late.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("STUDY late gear bag missing") }
        snap("22a-gear-late-ticked")
        dumpTasks("22a")
        closeCard("Station")
        snap("22b-station-closed")
        openCard("Fitness")
        tapButton("Add 1")
        Thread.sleep(forTimeInterval: 1)
        snap("22c-gym-plus1")
        printButtons("22c")
        closeCard("Fitness")
        snap("22d-thu-board")
    }

    /// Goal 6: Sunday Dec 20. What's there, then find the Dec 23 shift.
    func test23_sunday() {
        launch(on: "2026-12-20")
        dismissTour()
        snap("23a-sun-board")
        printButtons("23a")
        openCard("Station")
        snap("23b-sun-station")
        dumpTasks("23b")
        app.swipeUp(velocity: .slow)
        snap("23c-sun-station-lower")
        closeCard("Station")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        openCard("Station")
        snap("23d-nextweek-station")
        dumpTasks("23d")
        let shift23 = app.staticTexts.matching(NSPredicate(format: "label == 'Shift' AND value BEGINSWITH 'Wednesday'")).firstMatch
        if shift23.exists {
            shift23.swipeLeft()
            Thread.sleep(forTimeInterval: 1)
            snap("23e-shift23-swiped")
            printButtons("23e")
        } else { print("STUDY no Wednesday shift") }
    }

    /// Swipes a row left from near the screen's right edge, like a thumb.
    func swipeRowLeft(_ e: XCUIElement, distance: CGFloat = 160) {
        let win = app.windows.firstMatch
        let y = e.frame.midY
        let start = win.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: win.frame.width - 60, dy: y))
        let end = win.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: win.frame.width - 60 - distance, dy: y))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        Thread.sleep(forTimeInterval: 0.8)
    }

    func test24_skipLook() {
        launch(on: "2026-12-20")
        dismissTour()
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        openCard("Station")
        app.swipeUp(velocity: .slow)
        Thread.sleep(forTimeInterval: 0.6)
        snap("24a-dec21-station-lower")
        dumpTasks("24a")
        let shift23 = app.staticTexts.matching(NSPredicate(format: "label == 'Shift' AND value BEGINSWITH 'Wednesday'")).firstMatch
        if shift23.exists {
            let h = app.windows.firstMatch.frame.height
            if shift23.frame.midY > h * 0.7 { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5) }
            swipeRowLeft(shift23)
            snap("24b-shift23-swiped")
            printButtons("24b")
        } else { print("STUDY no Wednesday shift") }
    }

    func test25_previewRow() {
        launch(on: "2026-12-20")
        dismissTour()
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        openCard("Station")
        let row = app.buttons.matching(NSPredicate(format: "label == 'Shift'")).allElementsBoundByIndex
        print("STUDY shift preview rows: \(row.count) \(row.map { "\($0.frame)" })")
        // The Wednesday one is the second preview (Next Tue first); pick the one whose sibling text says Wednesday.
        let wedText = app.staticTexts.matching(NSPredicate(format: "label == 'Shift' AND value BEGINSWITH 'Wednesday'")).firstMatch
        let target = row.first(where: { abs($0.frame.midY - wedText.frame.midY) < 30 }) ?? row.last
        if let t = target {
            let h = app.windows.firstMatch.frame.height
            if t.frame.midY > h * 0.7 { app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5) }
            t.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("25a-preview-tapped")
            printButtons("25a")
        }
    }

    func test26_todayShiftSwipe() {
        launch(on: "2026-12-20")
        dismissTour()
        openCard("Station")
        let today = app.staticTexts.matching(NSPredicate(format: "label == 'Shift' AND value BEGINSWITH 'today'")).firstMatch
        if today.waitForExistence(timeout: 3) {
            let h = app.windows.firstMatch.frame.height
            var n = 0
            while today.frame.midY > h * 0.65 && n < 3 { app.swipeUp(velocity: .slow); n += 1; Thread.sleep(forTimeInterval: 0.5) }
            snap("26a-before-swipe")
            swipeRowLeft(today, distance: 120)
            snap("26b-today-shift-swiped")
            printButtons("26b")
        } else { print("STUDY no today shift") }
    }

    func test27_tickTodayThenSkip() {
        launch(on: "2026-12-20")
        dismissTour()
        openCard("Station")
        let late = app.buttons.matching(NSPredicate(format: "label == 'Complete Pack gear bag' AND value CONTAINS 'late'")).firstMatch
        if late.exists { if !late.isHittable { app.swipeUp(velocity: .slow) }; late.tap(); Thread.sleep(forTimeInterval: 1) }
        let sh = app.buttons.matching(NSPredicate(format: "label == 'Complete Shift'")).firstMatch
        if sh.exists { if !sh.isHittable { app.swipeUp(velocity: .slow) }; sh.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("27a-sun-ticked")
        dumpTasks("27a")
        closeCard("Station")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        openCard("Station")
        app.swipeUp(velocity: .slow)
        Thread.sleep(forTimeInterval: 0.6)
        snap("27b-dec21-after-tick")
        dumpTasks("27b")
        printButtons("27b")
    }

    /// Drags the board a little so the element sits in the middle band, then taps it.
    func bringToMiddle(_ e: XCUIElement) {
        let win = app.windows.firstMatch
        let h = win.frame.height
        var n = 0
        while e.exists && (e.frame.midY > h * 0.68 || e.frame.midY < h * 0.22) && n < 6 {
            let up = e.frame.midY > h * 0.68
            let s = win.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.6 : 0.35))
            let t = win.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.38 : 0.57))
            s.press(forDuration: 0.05, thenDragTo: t, withVelocity: .slow, thenHoldForDuration: 0.2)
            Thread.sleep(forTimeInterval: 0.5)
            n += 1
        }
    }

    func safeTap(_ e: XCUIElement) -> Bool {
        guard e.exists else { return false }
        bringToMiddle(e)
        if e.isHittable { e.tap(); Thread.sleep(forTimeInterval: 0.8); return true }
        print("STUDY safeTap: not hittable \(e.label) \(e.frame)")
        return false
    }

    func test28_tickTodayShift() {
        launch(on: "2026-12-20")
        dismissTour()
        if app.buttons["Done"].exists && app.staticTexts["Settings"].exists { tapButton("Done") }
        snap("28a-start")
        openCard("Station")
        let sh = app.buttons.matching(NSPredicate(format: "label == 'Complete Shift'")).firstMatch
        _ = safeTap(sh)
        Thread.sleep(forTimeInterval: 0.6)
        snap("28b-sun-shift-ticked")
        dumpTasks("28b")
        _ = safeTap(app.buttons["Close Station"])
        _ = safeTap(app.buttons["Next week"])
        Thread.sleep(forTimeInterval: 1.2)
        openCard("Station")
        snap("28c-dec21-station")
        bringToMiddle(app.staticTexts.matching(NSPredicate(format: "label == 'Shift' AND value BEGINSWITH 'Wednesday'")).firstMatch)
        snap("28d-dec21-station-lower")
        dumpTasks("28d")
    }

    func test29_settingsLook() {
        launch(on: "2026-12-20")
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        snap("29a-settings")
        app.swipeUp(velocity: .slow)
        Thread.sleep(forTimeInterval: 0.6)
        snap("29b-settings-2")
        app.swipeUp(velocity: .slow)
        Thread.sleep(forTimeInterval: 0.6)
        snap("29c-settings-3")
        printButtons("29c")
    }

    func test30_help() {
        launch(on: "2026-12-20")
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        let h = app.buttons["How to Use Tasquel"]
        var n = 0
        while !(h.exists && h.isHittable) && n < 4 { app.swipeUp(velocity: .slow); n += 1; Thread.sleep(forTimeInterval: 0.5) }
        if h.isHittable { h.tap() } else { print("STUDY help row not hittable") }
        Thread.sleep(forTimeInterval: 1)
        snap("30a-help")
        printButtons("30a")
        for i in 0..<8 {
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.5)
            snap("30b-help-\(i)")
        }
    }

    func openHelp() {
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        let h = app.buttons["How to Use Tasquel"]
        var n = 0
        while !(h.exists && h.isHittable) && n < 4 { app.swipeUp(velocity: .slow); n += 1; Thread.sleep(forTimeInterval: 0.5) }
        if h.isHittable { h.tap() } else { print("STUDY help row not hittable") }
        Thread.sleep(forTimeInterval: 1)
    }

    func searchHelp(_ q: String, shot: String) {
        let sf = app.searchFields.firstMatch
        let field: XCUIElement = sf.exists ? sf : app.textFields.matching(NSPredicate(format: "placeholderValue CONTAINS[c] 'search' OR label CONTAINS[c] 'search'")).firstMatch
        if !field.exists { if let b = hittableButton("Search Help") { b.tap(); Thread.sleep(forTimeInterval: 0.6) } }
        let f2 = app.searchFields.firstMatch.exists ? app.searchFields.firstMatch : app.textFields.matching(NSPredicate(format: "placeholderValue CONTAINS[c] 'search' OR label CONTAINS[c] 'search'")).firstMatch
        guard f2.exists else { print("STUDY no help search field"); printButtons("helpsearch"); printFields("helpsearch"); return }
        f2.tap()
        dismissKeyboardTip()
        // clear
        if let v = f2.value as? String, !v.isEmpty, v != f2.placeholderValue { f2.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count)) }
        f2.typeText(q)
        Thread.sleep(forTimeInterval: 1)
        snap(shot)
    }

    func test31_helpSearch() {
        launch(on: "2026-12-20")
        dismissTour()
        openHelp()
        searchHelp("skip", shot: "31a-help-skip")
        searchHelp("delete", shot: "31b-help-delete")
        searchHelp("remind", shot: "31c-help-remind")
    }

    func test32_repeatMenuAndFurnace() {
        launch(on: "2026-12-20")
        dismissTour()
        openCard("Station")
        let todayChip = app.buttons.matching(NSPredicate(format: "label == 'Change date of Shift'")).allElementsBoundByIndex
        // the first Shift row is today's
        if let c = todayChip.first {
            if safeTap(c) {
                Thread.sleep(forTimeInterval: 0.8)
                snap("32a-shift-date")
                let rep = app.buttons["Repeat"]
                if rep.exists && rep.isHittable { rep.tap(); Thread.sleep(forTimeInterval: 0.8); snap("32b-repeat-menu"); printButtons("32b") }
                // close the menu and the picker without changes
                app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.05)).tap()
                Thread.sleep(forTimeInterval: 0.5)
                if let cancel = hittableButton("Cancel") { cancel.tap() }
                Thread.sleep(forTimeInterval: 0.6)
            }
        }
        snap("32c-after-cancel")
        _ = safeTap(app.buttons["Close Station"])
        openCard("Home")
        let f = app.staticTexts.matching(NSPredicate(format: "label == 'Change furnace filter'")).firstMatch
        if f.waitForExistence(timeout: 3) {
            bringToMiddle(f)
            swipeRowLeft(f, distance: 120)
            snap("32d-furnace-swiped")
            printButtons("32d")
            if let del = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete Change furnace'")).allElementsBoundByIndex.first(where: { $0.isHittable }) {
                del.tap()
                Thread.sleep(forTimeInterval: 0.5)
                snap("32e-furnace-deleted")
                printButtons("32e")
            }
        }
    }

    func test33_furnaceDelete() {
        launch(on: "2026-12-20")
        dismissTour()
        snap("33a-start")
        openCard("Home")
        let f = app.staticTexts.matching(NSPredicate(format: "label == 'Change furnace filter'")).firstMatch
        if f.waitForExistence(timeout: 3) {
            bringToMiddle(f)
            swipeRowLeft(f, distance: 120)
            snap("33b-furnace-swiped")
            printButtons("33b")
            if let del = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete'")).allElementsBoundByIndex.first(where: { $0.isHittable && $0.identifier == "trash" }) {
                del.tap()
                Thread.sleep(forTimeInterval: 0.4)
                snap("33c-furnace-deleted")
                printButtons("33c")
            } else { print("STUDY no trash") }
        } else { print("STUDY no furnace row") }
    }

    func test34_furnaceBack() {
        launch(on: "2026-12-20")
        dismissTour()
        snap("34a-relaunch")
        printButtons("34a")
        tapButton("Search Tasks")
        Thread.sleep(forTimeInterval: 0.8)
        let sf = app.searchFields.firstMatch.exists ? app.searchFields.firstMatch : (activeField() ?? app.textFields.firstMatch)
        if sf.exists {
            if !(sf.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { sf.tap() }
            dismissKeyboardTip()
            sf.typeText("furnace")
            Thread.sleep(forTimeInterval: 1)
        }
        snap("34b-search-furnace")
        printButtons("34b")
    }

    func test35_furnaceRetype() {
        launch(on: "2026-12-20")
        dismissTour()
        openCard("Home")
        tapButton("Add task")
        addTask("Change furnace filter every 90 days starting Jan 30", shot: "35a-furnace-retyped")
        if tapButton("Don't Hide", timeout: 2) { snap("35b-dont-hide") }
        if let d = hittableButton("Done") { d.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("35c-home")
        dumpTasks("35c")
        // Delete by mistake again, and this time tap Undo at once.
        let f = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Change furnace filter'")).firstMatch
        if f.exists {
            bringToMiddle(f)
            swipeRowLeft(f, distance: 120)
            if let del = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete'")).allElementsBoundByIndex.first(where: { $0.isHittable && $0.identifier == "trash" }) {
                del.tap()
                let u = app.buttons["Undo delete"]
                if u.waitForExistence(timeout: 2) { u.tap() } else { print("STUDY no undo") }
                Thread.sleep(forTimeInterval: 0.8)
                snap("35d-after-undo")
                dumpTasks("35d")
            }
        }
    }

    func test36_reminderSettings() {
        launch(on: "2026-12-20")
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        let about = app.buttons["Reminders Help"]
        var n = 0
        while !(about.exists && about.isHittable && about.frame.midY < 600) && n < 3 { app.swipeUp(velocity: .slow); n += 1; Thread.sleep(forTimeInterval: 0.5) }
        snap("36a-settings-reminders")
        if about.isHittable { about.tap(); Thread.sleep(forTimeInterval: 1); snap("36b-about-reminders"); printButtons("36b")
            if let ok = hittableButton("OK") ?? hittableButton("Done") ?? hittableButton("Close") { ok.tap(); Thread.sleep(forTimeInterval: 0.6) }
        }
        let remind = app.buttons["Remind, 1 Day Before"]
        if remind.exists && remind.isHittable {
            remind.tap(); Thread.sleep(forTimeInterval: 0.8)
            snap("36c-remind-menu")
            printButtons("36c")
        }
    }

    func test37_shiftReminder() {
        launch(on: "2026-12-20")
        dismissTour()
        openCard("Station")
        let chips = app.buttons.matching(NSPredicate(format: "label == 'Change date of Shift'")).allElementsBoundByIndex
        guard let c = chips.first, safeTap(c) else { print("STUDY no shift chip"); return }
        Thread.sleep(forTimeInterval: 0.8)
        let r = app.buttons["Date Reminder"]
        if r.exists && r.isHittable {
            r.tap(); Thread.sleep(forTimeInterval: 1)
            snap("37a-shift-reminder")
            printButtons("37a")
            printFields("37a")
        } else { print("STUDY no reminder button") }
    }

    func test38_alertMenu() {
        launch(on: "2026-12-20")
        dismissTour()
        openCard("Station")
        let chips = app.buttons.matching(NSPredicate(format: "label == 'Change date of Shift'")).allElementsBoundByIndex
        guard let c = chips.first, safeTap(c) else { print("STUDY no shift chip"); return }
        Thread.sleep(forTimeInterval: 0.8)
        let r = app.buttons["Date Reminder"]
        if r.exists && r.isHittable { r.tap(); Thread.sleep(forTimeInterval: 1) }
        let a = app.buttons["Alert, At the time"]
        if a.exists && a.isHittable { a.tap(); Thread.sleep(forTimeInterval: 0.8); snap("38a-alert-menu"); printButtons("38a") }
    }

    func test39_customAlert() {
        launch(on: "2026-12-20")
        dismissTour()
        openCard("Station")
        let chips = app.buttons.matching(NSPredicate(format: "label == 'Change date of Shift'")).allElementsBoundByIndex
        guard let c = chips.first, safeTap(c) else { print("STUDY no shift chip"); return }
        Thread.sleep(forTimeInterval: 0.8)
        let r = app.buttons["Date Reminder"]
        if r.exists && r.isHittable { r.tap(); Thread.sleep(forTimeInterval: 1) }
        let a = app.buttons["Alert, At the time"]
        if a.exists && a.isHittable { a.tap(); Thread.sleep(forTimeInterval: 0.8) }
        tapButton("Custom…")
        Thread.sleep(forTimeInterval: 1)
        snap("39a-custom-alert")
        printButtons("39a")
        printFields("39a")
        let pickers = app.pickerWheels.allElementsBoundByIndex
        for p in pickers { print("STUDY wheel: \(p.value ?? "")") }
    }

    func test40_shiftAlertDayBefore() {
        launch(on: "2026-12-20")
        dismissTour()
        openCard("Station")
        let chips = app.buttons.matching(NSPredicate(format: "label == 'Change date of Shift'")).allElementsBoundByIndex
        guard let c = chips.first, safeTap(c) else { print("STUDY no shift chip"); return }
        Thread.sleep(forTimeInterval: 0.8)
        let r = app.buttons["Date Reminder"]
        if r.exists && r.isHittable { r.tap(); Thread.sleep(forTimeInterval: 1) }
        let a = app.buttons["Alert, At the time"]
        if a.exists && a.isHittable { a.tap(); Thread.sleep(forTimeInterval: 0.8) }
        tapButton("1 day before")
        Thread.sleep(forTimeInterval: 0.6)
        snap("40a-alert-1-day")
        if let s = hittableButton("Set") { s.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("40b-after-time-set")
        printButtons("40b")
        if let s = hittableButton("Set") { s.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("40c-row")
        dumpTasks("40c")
        let rows = app.buttons.matching(NSPredicate(format: "label == 'Change date of Shift'")).allElementsBoundByIndex
        for r in rows { print("STUDY chip \(r.label) = \((r.value as? String) ?? "")") }
    }

    /// Goal 8: Thursday Dec 31.
    func test41_dec31() {
        launch(on: "2026-12-31")
        Thread.sleep(forTimeInterval: 1.5)
        snap("41a-dec31-open")
        printButtons("41a")
        // Last Week sheet, if it opened by itself
        if app.staticTexts["Last Week"].exists {
            app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5); snap("41b-lastweek-2")
            app.swipeUp(velocity: .slow); Thread.sleep(forTimeInterval: 0.5); snap("41c-lastweek-3")
            if let d = hittableButton("Done") ?? hittableButton("Close") { d.tap(); Thread.sleep(forTimeInterval: 0.8) }
        }
        snap("41d-dec31-board")
        openCard("Station")
        snap("41e-dec31-station")
        dumpTasks("41e")
        bringToMiddle(app.buttons["Close Station"])
        snap("41f-dec31-station-lower")
        dumpTasks("41f")
    }

    func test42_dec31b() {
        launch(on: "2026-12-31")
        Thread.sleep(forTimeInterval: 1.5)
        snap("42a-dec31-open")
        for tab in ["Done", "Goals", "Left Behind"] {
            if let b = hittableButton(tab) { b.tap(); Thread.sleep(forTimeInterval: 0.8); snap("42b-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))") }
        }
        if let c = hittableButton("Close") { c.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("42c-dec31-board")
        openCard("Station")
        snap("42d-dec31-station")
        dumpTasks("42d")
        bringToMiddle(app.buttons["Close Station"])
        snap("42e-dec31-station-lower")
    }

    func test43_dec31recert() {
        launch(on: "2026-12-31")
        dismissTour()
        if let c = hittableButton("Close") { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
        openCard("Station")
        let chip = app.buttons.matching(NSPredicate(format: "label == 'Change date of Shift'")).firstMatch
        if safeTap(chip) {
            let r = app.buttons["Date Reminder"]
            print("STUDY jan1 shift reminder: \((r.value as? String) ?? "none")")
            snap("43a-jan1-shift-picker")
            if let c = hittableButton("Cancel") { c.tap(); Thread.sleep(forTimeInterval: 0.6) }
        }
        let late = app.buttons.matching(NSPredicate(format: "label == 'Complete Pack gear bag' AND value CONTAINS 'late'")).firstMatch
        _ = safeTap(late)
        snap("43b-late-ticked")
        _ = safeTap(app.buttons["Close Station"])
        openCard("Training")
        tapButton("Add task")
        addTask("Recert exam Friday February 5", shot: "43c-recert-added")
        printButtons("43c")
        if tapButton("1 Week Before", timeout: 2) { Thread.sleep(forTimeInterval: 0.8); snap("43d-recert-hidden") }
        if let d = hittableButton("Done") { d.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("43e-training")
        dumpTasks("43e")
    }

    /// Goal 9: Monday Feb 8 2027, after five weeks away.
    func test44_feb8() {
        launch(on: "2027-02-08")
        Thread.sleep(forTimeInterval: 1.5)
        snap("44a-feb8-open")
        printButtons("44a")
        for tab in ["Done", "Goals", "Carried Over", "Left Behind"] {
            if let b = hittableButton(tab) { b.tap(); Thread.sleep(forTimeInterval: 0.8); snap("44b-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))") }
        }
        if let c = hittableButton("Close") { c.tap(); Thread.sleep(forTimeInterval: 1) }
        snap("44c-feb8-board")
        openCard("Station")
        snap("44d-feb8-station")
        dumpTasks("44d")
        bringToMiddle(app.buttons["Close Station"])
        snap("44e-feb8-station-lower")
        _ = safeTap(app.buttons["Close Station"])
        openCard("Home")
        snap("44f-feb8-home")
        dumpTasks("44f")
        _ = safeTap(app.buttons["Close Home"])
        openCard("Training")
        snap("44g-feb8-training")
        dumpTasks("44g")
    }

    /// Goal 10: one-off swap, counting taps. Then the final look.
    func test45_swapAndFinal() {
        launch(on: "2027-02-08")
        dismissTour()
        if let c = hittableButton("Close") { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
        var taps = 0
        openCard("Station"); taps += 1
        tapButton("Add task"); taps += 1
        let f = app.textFields["Add task"].firstMatch
        dismissKeyboardTip()
        f.typeText("Swap shift with Dave Feb 12")
        snap("45a-swap-typed")
        f.typeText("\n"); taps += 1
        Thread.sleep(forTimeInterval: 3)
        snap("45b-swap-added")
        print("STUDY taps so far: \(taps)")
        if let ok = hittableButton("OK") { ok.tap(); taps += 1; Thread.sleep(forTimeInterval: 0.6) }
        if let d = hittableButton("Done") { d.tap(); taps += 1 }
        print("STUDY taps total: \(taps)")
        Thread.sleep(forTimeInterval: 0.8)
        snap("45c-station-with-swap")
        dumpTasks("45c")
        tapButton("Go to week")
        Thread.sleep(forTimeInterval: 1)
        snap("45d-final-weeks")
        printWeekValues("45d")
        if let c = hittableButton("Close") { c.tap(); Thread.sleep(forTimeInterval: 0.8) }
        let wd = app.buttons["Week days"]
        if wd.exists { wd.tap(); Thread.sleep(forTimeInterval: 1); snap("45e-final-dates-dropdown") }
    }
}
