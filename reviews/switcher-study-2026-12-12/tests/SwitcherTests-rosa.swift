import XCTest

extension XCUIElement {
    func clearText() {
        guard let v = value as? String, !v.isEmpty else { return }
        tap()
        typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count))
    }
}

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-rosa-1212"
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
        // Skim the tour: page through it if there's a next-style button.
        for i in 1...8 {
            var tapped = false
            for label in ["Next", "Continue", "Got It", "OK"] {
                let b = app.buttons[label].firstMatch
                if b.exists && b.isHittable { b.tap(); tapped = true; break }
            }
            if !tapped { break }
            snap("00-tour-\(i)")
        }
        dismissTour()
        snap("00-main")
    }

    func relaunch() {
        app.terminate()
        app.launch()
        dismissTour()
    }

    func test01_lookAround() {
        app.launch()
        dismissTour()
        // The drop-down on the day strip
        let strip = app.buttons["Week days"]
        if strip.waitForExistence(timeout: 3) { strip.tap() }
        snap("01a-daystrip-tap")
        relaunch()
        // The calendar button between the arrows
        tapButton("Go to week")
        snap("01b-go-to-week")
        relaunch()
        // Edit at the bottom
        tapButton("Edit")
        snap("01c-edit")
    }

    func test02_addCategory() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1.5)
        if !tapButton("Add Category") { tapCenter(app.buttons["Add Category"]) }
        snap("02a-add-category")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) {
            tf.tap()
            tf.typeText("Kids")
            snap("02b-typed-kids")
        }
    }

    func openAddCategory() {
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1.5)
        if !tapButton("Add Category") { tapCenter(app.buttons["Add Category"]) }
        Thread.sleep(forTimeInterval: 1.0)
    }

    func test03_createKids() {
        app.launch()
        dismissTour()
        openAddCategory()
        tapButton("Create New Category")
        snap("03a-create-new")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) {
            tf.tap()
            tf.typeText("Kids")
            snap("03b-typed-kids")
        }
    }

    func dismissKeyboardTip() {
        let c = app.buttons["Continue"]
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    func createCategory(_ name: String, shot: String) {
        tapButton("Create New Category")
        Thread.sleep(forTimeInterval: 0.6)
        dismissKeyboardTip()
        let tf = app.textFields["Category name"].firstMatch
        if tf.waitForExistence(timeout: 3) {
            if !(tf.value as? String ?? "").isEmpty && (tf.value as? String) != "Category name" { tf.clearText() }
            tf.tap()
            tf.typeText(name)
        }
        snap(shot + "-typed")
        if let b = hittableButton("Add Category") { b.tap() } else { print("STUDY: no inner Add Category") }
        Thread.sleep(forTimeInterval: 0.8)
        snap(shot + "-added")
    }

    func test04_setupPlaces() {
        app.launch()
        dismissTour()
        openAddCategory()
        createCategory("Kids", shot: "04a-kids")
        createCategory("House", shot: "04b-house")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 0.8)
        snap("04c-after-done")
        for name in ["Fitness", "Study"] {
            if let b = hittableButton("Delete \(name)") { b.tap() } else { print("STUDY: no delete \(name)") }
            Thread.sleep(forTimeInterval: 0.8)
            snap("04d-delete-\(name)")
            for label in ["Delete", "Delete Category", "Remove"] {
                if let d = hittableButton(label) { d.tap(); break }
            }
            Thread.sleep(forTimeInterval: 0.8)
        }
        snap("04e-after-deletes")
        if let b = hittableButton("Done Editing") { b.tap() } else { tapButton("Done") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("04f-main")
    }

    func openCard(_ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if card.waitForExistence(timeout: 3) { card.tap() } else { print("STUDY: no card \(name)") }
        Thread.sleep(forTimeInterval: 0.8)
    }

    func test05_deleteExtrasAndHandoff() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1.5)
        for name in ["Fitness", "Study"] {
            if let b = hittableButton("Delete \(name)") { b.tap() } else { print("STUDY: no delete \(name)") }
            Thread.sleep(forTimeInterval: 0.8)
            snap("05a-delete-\(name)")
            for label in ["Delete", "Delete Category", "Remove"] {
                if let d = hittableButton(label) { d.tap(); break }
            }
            Thread.sleep(forTimeInterval: 0.8)
        }
        snap("05b-after-deletes")
        if let b = hittableButton("Done Editing") { b.tap() } else { tapCenter(app.buttons["Done Editing"]) }
        Thread.sleep(forTimeInterval: 0.8)
        snap("05c-main")
        openCard("Kids")
        snap("05d-kids-open")
        if let b = hittableButton("Add Task") { b.tap() } else { print("STUDY: no Add Task") }
        Thread.sleep(forTimeInterval: 0.8)
        dismissKeyboardTip()
        snap("05e-add-task")
    }

    func ensureOpen(_ name: String) {
        Thread.sleep(forTimeInterval: 0.6)
        for _ in 0..<3 {
            if app.buttons["Close \(name)"].exists && !app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch.exists { return }
            openCard(name)
            Thread.sleep(forTimeInterval: 0.8)
        }
        print("STUDY: could not open \(name)")
    }

    func sparkleButton() -> XCUIElement? {
        let pred = NSPredicate(format: "identifier CONTAINS[c] 'sparkle' OR label CONTAINS[c] 'sparkle' OR label CONTAINS[c] 'Smart' OR label CONTAINS[c] 'Set up'")
        let all = app.buttons.matching(pred).allElementsBoundByIndex
        for b in all.reversed() where b.exists && b.isHittable { return b }
        return nil
    }

    func test06_handoffTyped() {
        app.launch()
        dismissTour()
        ensureOpen("Kids")
        if let b = hittableButton("Add task") { b.tap() } else { print("STUDY: no Add task") }
        Thread.sleep(forTimeInterval: 0.8)
        dismissKeyboardTip()
        snap("06a-add-task-open")
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        field.typeText("Kids go to Dad's 2nd and 4th Friday of every month at 6 PM")
        Thread.sleep(forTimeInterval: 0.5)
        snap("06b-handoff-typed")
        if let sp = sparkleButton() {
            print("STUDY: sparkle = \(sp.label)")
            sp.tap()
            Thread.sleep(forTimeInterval: 3.5)
            snap("06c-after-sparkle")
        } else { print("STUDY: no sparkle button") }
    }

    func buttonStarting(_ prefix: String) -> XCUIElement? {
        let all = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).allElementsBoundByIndex
        for b in all.reversed() where b.exists && b.isHittable { return b }
        return nil
    }

    func closeSheet() {
        for label in ["Cancel", "Close", "Done"] {
            if let b = hittableButton(label) { b.tap(); Thread.sleep(forTimeInterval: 0.8); return }
        }
        app.swipeDown()
        Thread.sleep(forTimeInterval: 0.8)
    }

    func addTask(in card: String, _ text: String, shot: String, smart: Bool = true) {
        ensureOpen(card)
        if let b = hittableButton("Add task") { b.tap() } else if let f = app.textFields["Add Task"].firstMatch as XCUIElement?, f.exists { f.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        dismissKeyboardTip()
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        field.typeText(text)
        Thread.sleep(forTimeInterval: 0.5)
        snap(shot + "-typed")
        if smart, let sp = sparkleButton() {
            sp.tap()
            Thread.sleep(forTimeInterval: 3.5)
        } else if !smart {
            field.typeText("\n")
            Thread.sleep(forTimeInterval: 0.8)
        }
        snap(shot + "-added")
    }

    func test07_handoffDetailsAndBags() {
        app.launch()
        dismissTour()
        ensureOpen("Kids")
        if let b = buttonStarting("Change date of Kids go to") { b.tap() } else { print("STUDY: no change date") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("07a-handoff-date")
        closeSheet()
        snap("07b-after-close-date")
        if let b = buttonStarting("Task options") { b.tap() } else { print("STUDY: no task options") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("07c-handoff-options")
        closeSheet()
        addTask(in: "Kids", "Pack the kids' bags the night before each handoff", shot: "07d-bags")
    }

    /// Prints every task row's label and full value, for the report.
    func dumpTasks(_ tag: String) {
        for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Complete ' OR label BEGINSWITH 'Uncomplete ' OR label BEGINSWITH 'Task options' OR label BEGINSWITH 'Change date'")).allElementsBoundByIndex where b.exists {
            print("STUDY[\(tag)]: \(b.label) || \(b.value as? String ?? "")")
        }
        for t in app.staticTexts.matching(NSPredicate(format: "value != nil AND value != ''")).allElementsBoundByIndex where t.exists {
            print("STUDY[\(tag)] text: \(t.label) || \(t.value as? String ?? "")")
        }
    }

    func test08_bagsRetry() {
        app.launch()
        dismissTour()
        ensureOpen("Kids")
        let row = app.staticTexts["Pack the kids' bags the night before each handoff"]
        if row.waitForExistence(timeout: 3) { row.swipeLeft() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("08a-bags-swiped")
        let del = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete' OR identifier == 'trash' OR label CONTAINS 'trash'")).allElementsBoundByIndex.last { $0.isHittable }
        if let d = del { print("STUDY: delete = \(d.label)"); d.tap() } else { print("STUDY: no delete after swipe") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("08b-bags-deleted")
        addTask(in: "Kids", "Pack the kids' bags every month on the Thursday before the 2nd and 4th Friday at 7 PM", shot: "08c-bags2")
        dumpTasks("08c")
        // the handoff's repeat choices
        if let b = buttonStarting("Change date of Kids go to") { b.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        let rep = app.buttons["Repeat"].firstMatch
        if rep.exists { rep.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("08d-repeat-menu")
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.frame.minY > 100 { if b.label.lowercased().contains("every") || b.label.lowercased().contains("never") || b.label.lowercased().contains("repeat") || b.label.lowercased().contains("week") || b.label.lowercased().contains("month") { print("STUDY menu: \(b.label)") } }
    }

    func test09_bagsFix() {
        app.launch()
        dismissTour()
        snap("09a-launch")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.0)
        ensureOpen("Kids")
        snap("09b-next-week-kids")
        dumpTasks("09b")
        if let b = buttonStarting("Change date of Pack") { b.tap() } else { print("STUDY: no bags date button") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("09c-bags-date")
        // pick Thursday Dec 24 and look at the repeat choices
        if let d = hittableButton("Thursday, December 24") { d.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        let rep = app.buttons["Repeat"].firstMatch
        if rep.exists { rep.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("09d-bags-repeat-menu")
        for b in app.buttons.allElementsBoundByIndex where b.exists { let l = b.label; if l.hasPrefix("Every") || l == "Never" { print("STUDY menu: \(l)") } }
        // close the menu without choosing
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.05)).tap()
        Thread.sleep(forTimeInterval: 0.6)
        snap("09e-after-menu")
        // the reminder choices
        let rem = app.buttons["Date Reminder"].firstMatch
        if rem.exists && rem.isHittable { rem.tap() } else { print("STUDY: reminder not hittable") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("09f-reminder-choices")
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.frame.minY > 150 && b.frame.minY < 780 { print("STUDY btn: \(b.label) | \(b.value as? String ?? "")") }
    }

    func okPopup() {
        for l in ["OK", "Got It", "Don't Hide"] { if let b = hittableButton(l) { b.tap(); Thread.sleep(forTimeInterval: 0.6); return } }
    }

    func goThisWeek() {
        if let b = hittableButton("This Week") { b.tap() }
        Thread.sleep(forTimeInterval: 1.0)
    }

    func test10_bagsFixAndGoal3() {
        app.launch()
        dismissTour()
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.0)
        ensureOpen("Kids")
        if let b = buttonStarting("Change date of Pack") { b.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        if let d = hittableButton("Thursday, December 24") { d.tap() }
        Thread.sleep(forTimeInterval: 0.6)
        snap("10a-bags-thu-picked")
        if let b = hittableButton("Set") { b.tap() } else { print("STUDY: Set not hittable") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("10b-bags-set")
        // rename by tapping the title
        let title = app.staticTexts["Pack the kids' bags every month on the Friday"]
        if title.exists { title.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("10c-bags-title-tapped")
        let editField = app.textFields.matching(NSPredicate(format: "value BEGINSWITH 'Pack'")).firstMatch
        let editView = app.textViews.matching(NSPredicate(format: "value BEGINSWITH 'Pack'")).firstMatch
        let f = editField.exists ? editField : editView
        if f.exists {
            f.clearText()
            f.typeText("Pack the kids' bags\n")
            Thread.sleep(forTimeInterval: 0.8)
        } else { print("STUDY: no edit field for title") }
        snap("10d-bags-renamed")
        dumpTasks("10d")
        goThisWeek()
        snap("10e-this-week")
        addTask(in: "Appointments", "Mateo orthodontist every 6 weeks, next one Tuesday January 5 at 3:30 PM", shot: "10f-ortho")
        dumpTasks("10f")
        okPopup()
        addTask(in: "Kids", "Sofi feed the cat every Monday, Wednesday and Friday", shot: "10g-cat")
        okPopup()
        addTask(in: "Kids", "Sofi make her bed every Monday, Wednesday and Friday", shot: "10h-bed")
        okPopup()
        addTask(in: "Kids", "Swim lessons every Saturday at 9 AM", shot: "10i-swim")
        okPopup()
        dumpTasks("10i")
    }

    /// Replaces the text of a field: cursor to the end, delete everything, type the new text.
    func replaceText(_ f: XCUIElement, with text: String) {
        let old = (f.value as? String) ?? ""
        f.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.9)).tap()
        Thread.sleep(forTimeInterval: 0.3)
        f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count + 3))
        f.typeText(text)
    }

    func test11_renameAndGoal3() {
        app.launch()
        dismissTour()
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.0)
        ensureOpen("Kids")
        let title = app.staticTexts["Pack the kids' bags every month on the Friday"]
        if title.exists { title.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        let f = app.textFields["Task name"].firstMatch
        if f.waitForExistence(timeout: 2) {
            replaceText(f, with: "Pack the kids' bags\n")
            Thread.sleep(forTimeInterval: 0.8)
        } else { print("STUDY: no edit field for title") }
        snap("11a-bags-renamed")
        dumpTasks("11a")
        goThisWeek()
        snap("11b-this-week")
        addTask(in: "Appointments", "Mateo orthodontist every 6 weeks, next one Tuesday January 5 at 3:30 PM", shot: "11c-ortho")
        dumpTasks("11c")
        okPopup()
        addTask(in: "Kids", "Sofi feed the cat every Monday, Wednesday and Friday", shot: "11d-cat")
        okPopup()
        addTask(in: "Kids", "Sofi make her bed every Monday, Wednesday and Friday", shot: "11e-bed")
        okPopup()
        addTask(in: "Kids", "Swim lessons every Saturday at 9 AM", shot: "11f-swim")
        okPopup()
        dumpTasks("11f")
    }

    func closeOtherCards(except name: String) {
        for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Close '")).allElementsBoundByIndex where b.exists && b.label != "Close \(name)" && b.isHittable {
            b.tap(); Thread.sleep(forTimeInterval: 1.5)
        }
    }

    /// The button with this prefix nearest (vertically) to a row title.
    func nearest(_ prefix: String, to title: XCUIElement) -> XCUIElement? {
        let all = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).allElementsBoundByIndex.filter { $0.exists }
        return all.min { abs($0.frame.midY - title.frame.midY) < abs($1.frame.midY - title.frame.midY) }
    }

    func rename(_ old: String, to new: String) {
        let t = app.staticTexts[old]
        if t.waitForExistence(timeout: 2) { t.tap() } else { print("STUDY: no title \(old)"); return }
        Thread.sleep(forTimeInterval: 0.8)
        let f = app.textFields["Task name"].firstMatch
        if f.waitForExistence(timeout: 2) { replaceText(f, with: new + "\n"); Thread.sleep(forTimeInterval: 0.8) } else { print("STUDY: no Task name field") }
    }

    func test12_fixAndFinishGoal3() {
        app.launch()
        dismissTour()
        closeOtherCards(except: "Appointments")
        ensureOpen("Appointments")
        rename("TSofi feed the cat", to: "Sofi feed the cat")
        rename("Mateo orthodontist , next one", to: "Mateo orthodontist")
        snap("12a-renamed")
        let cat = app.staticTexts["Sofi feed the cat"]
        if cat.exists, let opt = nearest("Task options", to: cat) { print("STUDY: cat options = \(opt.label)"); opt.tap() } else { print("STUDY: no cat options") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("12b-cat-options")
        if let m = hittableButton("Move to another card") { m.tap() } else { print("STUDY: no Move") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("12c-move-choices")
        if let k = hittableButton("Kids") { k.tap() } else if let k = buttonStarting("Kids") { k.tap() } else { print("STUDY: no Kids target") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("12d-after-move")
        okPopup()
        closeOtherCards(except: "Kids")
        ensureOpen("Kids")
        snap("12e-kids")
        addTask(in: "Kids", "Sofi make her bed every Monday, Wednesday and Friday", shot: "12f-bed")
        okPopup()
        addTask(in: "Kids", "Swim lessons every Saturday at 9 AM", shot: "12g-swim")
        okPopup()
        snap("12h-kids-done")
        dumpTasks("12h")
    }

    func test13_seeComingWeeks() {
        app.launch()
        dismissTour()
        closeOtherCards(except: "none")
        let strip = app.buttons["Week days"]
        if strip.waitForExistence(timeout: 3) { strip.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("13a-dropdown-dates")
        if let b = hittableButton("Later") { b.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("13b-dropdown-later")
        if let b = hittableButton("Carry Over") { b.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("13c-dropdown-carry")
        strip.tap()
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Go to week")
        Thread.sleep(forTimeInterval: 1.0)
        app.swipeUp()
        Thread.sleep(forTimeInterval: 0.8)
        snap("13d-goto-january")
        closeSheet()
        for i in 1...6 {
            tapButton("Next week")
            Thread.sleep(forTimeInterval: 1.0)
            snap("13e-week-plus\(i)")
        }
        goThisWeek()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.0)
        snap("13f-settings")
        for b in app.buttons.allElementsBoundByIndex where b.exists { print("STUDY settings: \(b.label)") }
        for t in app.staticTexts.allElementsBoundByIndex where t.exists { print("STUDY settings text: \(t.label)") }
    }

    func test14_weeksDetail() {
        app.launch()
        dismissTour()
        closeOtherCards(except: "none")
        tapButton("Go to week")
        Thread.sleep(forTimeInterval: 1.0)
        snap("14a-goto-dec")
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
        start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)))
        Thread.sleep(forTimeInterval: 0.8)
        snap("14b-goto-jan")
        for b in app.buttons.allElementsBoundByIndex where b.exists && (b.label.contains("January") || b.label.contains("December")) && b.label.contains(",") {
            let v = (b.value as? String) ?? ""
            if !v.isEmpty || b.isSelected { print("STUDY cal: \(b.label) | \(v)") }
        }
        closeSheet()
        for i in 1...6 {
            tapButton("Next week")
            Thread.sleep(forTimeInterval: 1.0)
            ensureOpen("Kids")
            let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Week of'")).firstMatch.label
            print("STUDY week: \(title)")
            dumpTasks("14w\(i)")
            if i == 1 || i == 3 { snap("14c-kids-week-plus\(i)") }
            app.buttons["Close Kids"].firstMatch.tap()
            Thread.sleep(forTimeInterval: 0.5)
        }
        goThisWeek()
    }

    func printButtons(_ tag: String, minY: CGFloat = 140, maxY: CGFloat = 785) {
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.frame.minY > minY && b.frame.minY < maxY {
            let l = b.label
            if l.hasPrefix("Monday,") || l.hasPrefix("Tuesday,") || l.hasPrefix("Wednesday,") || l.hasPrefix("Thursday,") || l.hasPrefix("Friday,") || l.hasPrefix("Saturday,") || l.hasPrefix("Sunday,") || l.hasPrefix("Open ") { continue }
            print("STUDY[\(tag)] btn: \(l) | \(b.value as? String ?? "")")
        }
    }

    func test15_skipChristmas() {
        app.launch()
        dismissTour()
        closeOtherCards(except: "none")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.0)
        ensureOpen("Kids")
        let row = app.staticTexts["Kids go to Dad's Friday"]
        if row.waitForExistence(timeout: 3) { row.swipeLeft() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("15a-handoff-swiped")
        printButtons("15a")
        let skip = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Skip'")).allElementsBoundByIndex.last { $0.isHittable }
        if let sk = skip { print("STUDY: skip = \(sk.label)"); sk.tap() } else { print("STUDY: no skip button") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("15b-after-skip")
        printButtons("15b")
        dumpTasks("15b")
    }

    func test16_skipTries() {
        app.launch()
        dismissTour()
        closeOtherCards(except: "none")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.0)
        ensureOpen("Kids")
        if let b = buttonStarting("Change date of Kids go to") { b.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("16a-handoff-date-popover")
        printButtons("16a", minY: 400, maxY: 700)
        let rem = app.buttons["Date Reminder"].firstMatch
        if rem.exists { tapCenter(rem) }
        Thread.sleep(forTimeInterval: 1.0)
        snap("16b-reminder-choices")
        printButtons("16b", minY: 100, maxY: 800)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.03)).tap()
        Thread.sleep(forTimeInterval: 0.6)
        if let c = hittableButton("Cancel") { c.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("16c-closed")
        let row = app.staticTexts["Kids go to Dad's Friday"]
        if row.exists { row.press(forDuration: 1.2) }
        Thread.sleep(forTimeInterval: 1.0)
        snap("16d-longpress")
        printButtons("16d", minY: 100, maxY: 800)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.03)).tap()
        Thread.sleep(forTimeInterval: 0.8)
        if app.textFields["Task name"].exists { app.textFields["Task name"].typeText("\n") }
        goThisWeek()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.0)
        app.swipeUp(); app.swipeUp()
        Thread.sleep(forTimeInterval: 0.8)
        snap("16e-settings-bottom")
        for b in app.buttons.allElementsBoundByIndex where b.exists { print("STUDY settings2: \(b.label)") }
    }

    /// Scrolls with short drags until the element sits in the middle of the screen.
    func bringToMiddle(_ e: XCUIElement) {
        for _ in 0..<6 {
            guard e.exists else { return }
            let y = e.frame.midY
            if y > 250 && y < 600 { return }
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.6))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: y > 600 ? 0.35 : 0.85))
            from.press(forDuration: 0.05, thenDragTo: to)
            Thread.sleep(forTimeInterval: 0.6)
        }
    }

    func test17_skipTries2() {
        app.launch()
        dismissTour()
        closeOtherCards(except: "none")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.0)
        ensureOpen("Kids")
        let row = app.staticTexts["Kids go to Dad's Friday"]
        bringToMiddle(row)
        if let b = buttonStarting("Change date of Kids go to") { b.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("17a-handoff-date-popover")
        printButtons("17a", minY: 100, maxY: 785)
        let rem = app.buttons["Date Reminder"].firstMatch
        if rem.exists { tapCenter(rem) }
        Thread.sleep(forTimeInterval: 1.0)
        snap("17b-reminder-choices")
        printButtons("17b", minY: 100, maxY: 800)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.03)).tap()
        Thread.sleep(forTimeInterval: 0.6)
        if let c = hittableButton("Cancel") { c.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        bringToMiddle(row)
        let opts = nearest("Task options", to: row)
        opts?.press(forDuration: 1.2)
        Thread.sleep(forTimeInterval: 1.0)
        snap("17c-longpress-options")
        printButtons("17c", minY: 100, maxY: 800)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.03)).tap()
        Thread.sleep(forTimeInterval: 0.8)
        goThisWeek()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.0)
        app.swipeUp(); app.swipeUp()
        Thread.sleep(forTimeInterval: 0.6)
        if let h = hittableButton("How to Use Tasquel") { h.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("17d-help")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists { print("STUDY help: \(t.label)") }
        for b in app.buttons.allElementsBoundByIndex where b.exists { print("STUDY helpbtn: \(b.label)") }
    }

    func test18_help() {
        app.launch()
        dismissTour()
        closeOtherCards(except: "none")
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.0)
        app.swipeUp(); app.swipeUp()
        Thread.sleep(forTimeInterval: 0.6)
        if let h = hittableButton("How to Use Tasquel") { h.tap() } else { print("STUDY: no help row") }
        Thread.sleep(forTimeInterval: 1.2)
        snap("18a-help")
        var seen = Set<String>()
        for _ in 0..<14 {
            for t in app.staticTexts.allElementsBoundByIndex where t.exists && !seen.contains(t.label) {
                seen.insert(t.label)
                print("STUDY help: \(t.label)")
            }
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.4)
        }
        for b in app.buttons.allElementsBoundByIndex where b.exists { print("STUDY helpbtn: \(b.label)") }
        snap("18b-help-end")
    }

    func openHelp() {
        closeOtherCards(except: "none")
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.0)
        app.swipeUp(); app.swipeUp()
        Thread.sleep(forTimeInterval: 0.6)
        if let h = hittableButton("How to Use Tasquel") { h.tap() } else { print("STUDY: no help row") }
        Thread.sleep(forTimeInterval: 1.2)
    }

    func helpSearch(_ q: String, shot: String) {
        if let s = hittableButton("Search Help") { s.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        let f = app.searchFields.firstMatch.exists ? app.searchFields.firstMatch : app.textFields.firstMatch
        if f.exists { f.tap(); f.typeText(q) }
        Thread.sleep(forTimeInterval: 1.0)
        snap(shot)
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minY > 140 { print("STUDY \(shot): \(t.label)") }
    }

    func test19_helpSkip() {
        app.launch()
        dismissTour()
        openHelp()
        helpSearch("skip", shot: "19a-help-skip")
    }

    func calendarMarks(_ tag: String) {
        tapButton("Go to week")
        Thread.sleep(forTimeInterval: 1.0)
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.label.hasPrefix("Week of") {
            let v = (b.value as? String) ?? ""
            if !v.isEmpty { print("STUDY cal[\(tag)]: \(b.label) | \(v)") }
        }
        closeSheet()
    }

    func test20_skipViaRepeating() {
        app.launch()
        dismissTour()
        closeOtherCards(except: "none")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.0)
        ensureOpen("Kids")
        let row = app.staticTexts["Kids go to Dad's Friday"]
        bringToMiddle(row)
        nearest("Task options", to: row)?.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("20a-options")
        if let r = hittableButton("Repeating") { r.tap() } else { print("STUDY: no Repeating") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("20b-repeating-picked")
        if let d = hittableButton("Done") { d.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("20c-after-done")
        dumpTasks("20c")
        bringToMiddle(row)
        row.swipeLeft()
        Thread.sleep(forTimeInterval: 0.8)
        snap("20d-swiped")
        printButtons("20d", minY: 100, maxY: 785)
        let skip = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Skip'")).allElementsBoundByIndex.last { $0.isHittable }
        if let sk = skip {
            print("STUDY: skip = \(sk.label)")
            sk.tap()
            Thread.sleep(forTimeInterval: 0.6)
            snap("20e-after-skip")
            printButtons("20e", minY: 100, maxY: 785)
            dumpTasks("20e")
            let undo = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Undo'")).allElementsBoundByIndex.last { $0.isHittable }
            if let u = undo { print("STUDY: undo = \(u.label)"); u.tap() } else { print("STUDY: no undo after skip") }
            Thread.sleep(forTimeInterval: 0.8)
            snap("20f-after-undo")
            dumpTasks("20f")
        } else { print("STUDY: no skip button") }
        calendarMarks("20")
    }

    func test21_undoSkipLate() {
        app.launch()
        dismissTour()
        closeOtherCards(except: "none")
        ensureOpen("Kids")
        snap("21a-this-week-kids")
        dumpTasks("21a")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.0)
        ensureOpen("Kids")
        let row = app.staticTexts["Swim lessons"]
        bringToMiddle(row)
        snap("21b-next-week-kids")
        dumpTasks("21b")
        printButtons("21b", minY: 100, maxY: 785)
        // search for it
        tapButton("Search Tasks")
        Thread.sleep(forTimeInterval: 0.8)
        let f = app.searchFields.firstMatch.exists ? app.searchFields.firstMatch : app.textFields.firstMatch
        if f.exists { f.typeText("Dad") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("21c-search-dad")
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.frame.minY > 130 && b.frame.minY < 700 { print("STUDY search: \(b.label) | \(b.value as? String ?? "")") }
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minY > 130 && t.frame.minY < 700 { print("STUDY searchtext: \(t.label)") }
    }

    func test22_restoreThenSaturday() {
        app.launch()
        dismissTour()
        closeOtherCards(except: "none")
        ensureOpen("Kids")
        let row = app.staticTexts["Kids go to Dad's Friday"]
        bringToMiddle(row)
        nearest("Change date", to: row)?.tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("22a-thisweek-handoff-date")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.label.contains(",") { print("STUDY 22a: \(t.label)") }
        if let n = hittableButton("Next month") { n.tap(); Thread.sleep(forTimeInterval: 0.5) }
        if let j = hittableButton("Friday, January 8") { j.tap(); Thread.sleep(forTimeInterval: 0.5) }
        if let pm = hittableButton("Previous month") { pm.tap(); Thread.sleep(forTimeInterval: 0.5) }
        if let d = hittableButton("Friday, December 25") { d.tap(); Thread.sleep(forTimeInterval: 0.5) }
        snap("22b-dec25-repicked")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.label.contains(",") { print("STUDY 22b: \(t.label)") }
        if let s = hittableButton("Set") { s.tap() } else { print("STUDY: Set disabled"); if let c = hittableButton("Cancel") { c.tap() } }
        Thread.sleep(forTimeInterval: 1.0)
        okPopup()
        snap("22c-after-set")
        dumpTasks("22c")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.0)
        ensureOpen("Kids")
        dumpTasks("22d")
        snap("22d-next-week")
        calendarMarks("22")
        // ---- Saturday, December 19 ----
        launch(on: "2026-12-19")
        dismissTour()
        closeOtherCards(except: "none")
        snap("22e-saturday-launch")
        ensureOpen("Kids")
        snap("22f-saturday-kids")
        dumpTasks("22f")
        for name in ["Sofi make her bed", "Sofi feed the cat"] {
            let t = app.staticTexts[name]
            bringToMiddle(t)
            for day in ["Monday", "Friday"] {
                let dots = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", day)).allElementsBoundByIndex.filter { $0.exists && abs($0.frame.midY - t.frame.midY) < 80 && $0.frame.minY > t.frame.minY }
                if let d = dots.first { print("STUDY dot \(name) \(day): type=\(d.elementType.rawValue) value=\(d.value as? String ?? "")"); tapCenter(d); Thread.sleep(forTimeInterval: 0.8) } else { print("STUDY: no dot \(day) for \(name)") }
            }
            snap("22g-\(name.replacingOccurrences(of: " ", with: "-"))-dots")
        }
        dumpTasks("22g")
        if let sw = buttonStarting("Complete Swim lessons") { sw.tap() } else { print("STUDY: swim checkbox not hittable") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("22h-swim-ticked")
        closeOtherCards(except: "none")
        if app.buttons["Close Kids"].exists { app.buttons["Close Kids"].tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("22i-saturday-glance")
        for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open '")).allElementsBoundByIndex where b.exists { print("STUDY glance: \(b.label)") }
    }

    func dot(_ day: String, of name: String) -> XCUIElement? {
        let t = app.staticTexts[name]
        guard t.exists else { return nil }
        let all = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", day)).allElementsBoundByIndex.filter { $0.exists && $0.frame.minY > t.frame.minY && $0.frame.minY - t.frame.minY < 70 }
        return all.first
    }

    func test23_saturdayAndGoal7() {
        launch(on: "2026-12-19")
        dismissTour()
        Thread.sleep(forTimeInterval: 1.5)
        snap("23-debug0")
        ensureOpen("Kids")
        snap("23-debug1")
        print("STUDY dbg: close=\(app.buttons["Close Kids"].exists) open=\(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Kids'")).firstMatch.exists)")
        if let d = visibleDot("Friday", of: "Sofi feed the cat") { tapCenter(d) } else { print("STUDY: no cat Friday dot") }
        Thread.sleep(forTimeInterval: 0.8)
        if let sw = visibleText("Swim lessons"), let c = visibleButton("Complete Swim", near: sw) { tapCenter(c) } else { print("STUDY: no swim checkbox") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("23a-kids-ticked")
        dumpTasks("23a")
        for e in app.descendants(matching: .any).matching(NSPredicate(format: "label IN {'Monday','Wednesday','Friday'}")).allElementsBoundByIndex where e.exists { print("STUDY dots: \(e.label) = \(e.value as? String ?? "")") }
        if let ck = hittableButton("Close Kids") { ck.tap() }
        Thread.sleep(forTimeInterval: 1.2)
        snap("23b-glance")
        for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open '")).allElementsBoundByIndex where b.exists { print("STUDY glance: \(b.label)") }
        calendarMarks("23")
        // goal 7: the saved names list
        openAddCategory()
        snap("23c-add-category")
        if let e = hittableButton("Edit Saved Categories") { e.tap() } else { print("STUDY: no edit saved") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("23d-edit-saved")
        printButtons("23d", minY: 80, maxY: 860)
    }

    /// The copy of a text that's on the visible week (other weeks' pages sit off to the sides).
    func visibleText(_ label: String) -> XCUIElement? {
        app.staticTexts.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex.first { $0.exists && $0.frame.minX >= 0 && $0.frame.maxX <= 402 && $0.frame.minY > 130 && $0.frame.maxY < 790 }
    }

    func visibleButton(_ prefix: String, near t: XCUIElement) -> XCUIElement? {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).allElementsBoundByIndex
            .filter { $0.exists && $0.frame.minX >= 0 && $0.frame.maxX <= 402 }
            .min { abs($0.frame.midY - t.frame.midY) < abs($1.frame.midY - t.frame.midY) }
    }

    func visibleDot(_ day: String, of name: String) -> XCUIElement? {
        guard let t = visibleText(name) else { return nil }
        return app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", day)).allElementsBoundByIndex
            .first { $0.exists && $0.frame.minX >= 0 && $0.frame.maxX <= 402 && $0.frame.minY > t.frame.minY && $0.frame.minY - t.frame.minY < 70 }
    }

    func test24_goal7() {
        launch(on: "2026-12-19")
        dismissTour()
        Thread.sleep(forTimeInterval: 1.0)
        openAddCategory()
        if let e = hittableButton("Edit Saved Categories") { e.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        if let r = hittableButton("Remove Study") { r.tap() } else { print("STUDY: no Remove Study") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("24a-removed-study")
        printButtons("24a", minY: 380, maxY: 860)
        if let c = hittableButton("Remove Saved Category") { c.tap() } else { print("STUDY: no confirm remove") }
        Thread.sleep(forTimeInterval: 0.8)
        if let d = hittableButton("Done Editing Saved Categories") { d.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("24b-saved-list")
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.frame.minY > 380 { print("STUDY saved: \(b.label) | \(b.value as? String ?? "")") }
        if let d = app.buttons.matching(identifier: "checkmark").allElementsBoundByIndex.last(where: { $0.isHittable }) { d.tap() } else if let d = hittableButton("Done") { d.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        if let d = hittableButton("Done Editing") { d.tap() } else { tapCenter(app.buttons["Done Editing"]) }
        Thread.sleep(forTimeInterval: 1.2)
        snap("24c-main")
        ensureOpen("Kids")
        if let sw = visibleText("Swim lessons") { sw.swipeLeft() } else { print("STUDY: no swim row") }
        Thread.sleep(forTimeInterval: 0.6)
        snap("24d-swim-swiped")
        if let del = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete Swim'")).allElementsBoundByIndex.last(where: { $0.isHittable }) { del.tap() } else { print("STUDY: no delete swim") }
        Thread.sleep(forTimeInterval: 0.3)
        snap("24e-swim-deleted")
        let undo = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Undo'")).allElementsBoundByIndex.last { $0.exists && $0.isHittable }
        if let u = undo { print("STUDY: undo = \(u.label)"); u.tap() } else { print("STUDY: no undo found") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("24f-after-undo")
        dumpTasks("24f")
    }

    func test25_christmasAfter() {
        launch(on: "2026-12-28")
        Thread.sleep(forTimeInterval: 1.5)
        snap("25a-dec28-launch")
        printButtons("25a", minY: 60, maxY: 860)
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minX >= 0 && t.frame.maxX <= 402 { print("STUDY 25a text: \(t.label)") }
        // close whatever came up, the way a person would
        for l in ["Done", "Close", "OK", "Got It", "Not Now"] { if let b = hittableButton(l) { print("STUDY: closing with \(l)"); b.tap(); break } }
        Thread.sleep(forTimeInterval: 1.0)
        snap("25b-main")
        for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open '")).allElementsBoundByIndex where b.exists && b.frame.minX >= 0 && b.frame.maxX <= 402 { print("STUDY 25b card: \(b.label)") }
        ensureOpen("Kids")
        snap("25c-kids")
        dumpTasks("25c")
        let strip = app.buttons["Week days"]
        if strip.exists { strip.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("25d-dropdown-dates")
        if let b = hittableButton("Later") { b.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("25e-dropdown-later")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minY > 140 && t.frame.minY < 500 { print("STUDY 25e: \(t.label)") }
        strip.tap()
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Previous week")
        Thread.sleep(forTimeInterval: 1.2)
        snap("25f-last-week")
        for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open '")).allElementsBoundByIndex where b.exists && b.frame.minX >= 0 && b.frame.maxX <= 402 { print("STUDY 25f card: \(b.label)") }
        printButtons("25f", minY: 60, maxY: 200)
        goThisWeek()
        calendarMarks("25")
        // goal 9: count the taps
        print("STUDY taps: start school play")
        ensureOpen("Kids")                              // tap 1 (if closed)
        if let b = hittableButton("Add task") { b.tap() } // tap 2
        Thread.sleep(forTimeInterval: 0.6)
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        field.typeText("Sofi's school play Thursday January 21 at 6 PM")
        snap("25g-play-typed")
        if let sp = sparkleButton() { sp.tap() }         // tap 3
        Thread.sleep(forTimeInterval: 3.5)
        snap("25h-play-added")
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && (t.label.contains("play") || t.label.contains("Added")) { print("STUDY 25h: \(t.label) | \(t.value as? String ?? "")") }
        printButtons("25h", minY: 140, maxY: 785)
    }

    func visibleTexts(_ tag: String, minY: CGFloat = 60, maxY: CGFloat = 870) {
        for t in app.staticTexts.allElementsBoundByIndex where t.exists && t.frame.minX >= 0 && t.frame.maxX <= 402 && t.frame.minY > minY && t.frame.minY < maxY {
            if t.label.count > 2 { print("STUDY \(tag): \(t.label)\((t.value as? String).map { " | " + $0 } ?? "")") }
        }
    }

    func test26_jan22() {
        launch(on: "2027-01-22")
        Thread.sleep(forTimeInterval: 1.5)
        snap("26a-jan22-launch")
        visibleTexts("26a", minY: 380)
        printButtons("26a", minY: 380, maxY: 860)
        for (i, tab) in ["Done", "Goals", "Carried", "Carried Over", "Left", "Left Behind"].enumerated() {
            if let b = app.buttons.matching(NSPredicate(format: "label == %@", tab)).allElementsBoundByIndex.last(where: { $0.isHittable && $0.frame.minY > 380 }) {
                b.tap(); Thread.sleep(forTimeInterval: 0.8)
                snap("26b-rollup-\(i)-\(tab.replacingOccurrences(of: " ", with: ""))")
                visibleTexts("26b-\(tab)", minY: 380)
            }
        }
        if let d = app.buttons.matching(identifier: "checkmark").allElementsBoundByIndex.last(where: { $0.isHittable }) { d.tap() } else if let d = hittableButton("Done") { d.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        snap("26c-main")
        for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open '")).allElementsBoundByIndex where b.exists && b.frame.minX >= 0 && b.frame.maxX <= 402 { print("STUDY 26c card: \(b.label)") }
        ensureOpen("Kids")
        snap("26d-kids")
        dumpTasks("26d")
        closeOtherCards(except: "Appointments")
        ensureOpen("Appointments")
        snap("26e-appointments")
        dumpTasks("26e")
        let strip = app.buttons["Week days"]
        if strip.exists { strip.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("26f-dropdown-dates")
        visibleTexts("26f", minY: 130, maxY: 500)
        if let b = hittableButton("Later") { b.tap() }
        Thread.sleep(forTimeInterval: 0.8)
        snap("26g-dropdown-later")
        visibleTexts("26g", minY: 130, maxY: 500)
        strip.tap()
        Thread.sleep(forTimeInterval: 0.8)
        calendarMarks("26")
        tapButton("Previous week")
        Thread.sleep(forTimeInterval: 1.2)
        ensureOpen("Kids")
        snap("26h-week-jan11-kids")
        visibleTexts("26h", minY: 130, maxY: 790)
        goThisWeek()
        closeOtherCards(except: "none")
        snap("26i-final-look")
    }

    func test27_jan22Appointments() {
        launch(on: "2027-01-22")
        Thread.sleep(forTimeInterval: 1.5)
        if let d = app.buttons.matching(identifier: "checkmark").allElementsBoundByIndex.last(where: { $0.isHittable }) { d.tap() }
        Thread.sleep(forTimeInterval: 1.0)
        if let ck = hittableButton("Close Kids") { ck.tap(); Thread.sleep(forTimeInterval: 1.5) }
        ensureOpen("Appointments")
        snap("27a-appointments")
        dumpTasks("27a")
        visibleTexts("27a", minY: 130, maxY: 790)
        for _ in 0..<2 { tapButton("Previous week"); Thread.sleep(forTimeInterval: 1.0) }
        ensureOpen("Kids")
        snap("27b-week-jan4-kids")
        visibleTexts("27b", minY: 130, maxY: 790)
        goThisWeek()
    }
}
