import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-jordan-release"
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

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
        // Skim the tour: swipe through it, a page at a time.
        for i in 1...6 {
            app.swipeLeft()
            snap("00-tour-\(i)")
        }
        dismissTour()
        snap("00-main")
    }

    /// Closes the keyboard's one-time "slide to type" tip if it shows.
    func keyboardTip() {
        let c = app.buttons["Continue"]
        if c.waitForExistence(timeout: 1) && c.isHittable { c.tap() }
    }

    /// Opens the card for a category if it's closed.
    func openCard(_ name: String) {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if b.waitForExistence(timeout: 2) && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 1) }
    }

    /// Starts a new task in the open card and types its name (no Return).
    func startTask(_ text: String) -> XCUIElement {
        let field = app.textFields["Add task"].firstMatch
        if !field.exists { app.buttons["Add task"].firstMatch.tap() }
        _ = field.waitForExistence(timeout: 3)
        keyboardTip()
        field.typeText(text)
        return field
    }

    // Goal 1: Take out the trash, every Tuesday. No Family/Home card, so try Errands.
    func test01_trash() {
        app.launch()
        dismissTour()
        openCard("Errands")
        snap("01a-errands-open")
        _ = startTask("Take out the trash")
        snap("01c-typed")
        // In Reminders I'd look for the (i) / repeat. Here: the icons at the end of the row.
        guard tapButton("New task options: Checkbox, Carry Over") else { return }
        snap("01d-task-options")
        tapButton("Repeating")
        snap("01e-repeating")
        tapButton("Tuesday")
        snap("01f-tuesday")
        tapButton("Add Task")
        snap("01g-added")
        tapButton("Done")
        snap("01h-card")
    }

    /// Taps an empty spot near the top, to close a popover or menu.
    func tapAway() {
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.045)).tap() }
        Thread.sleep(forTimeInterval: 0.8)
    }

    func button(_ prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    // Goal 2: Dentist this Thursday at 3 PM, with a reminder. Appointments card.
    func test02_dentist() {
        app.launch()
        dismissTour()
        openCard("Appointments")
        snap("02e-start")
        // Now: where's the time and the alert? Try each thing on the row.
        button("Task options: Checkbox").tap()
        snap("02f-task-options")
        tapAway()
        button("Change day of Dentist").tap()
        snap("02g-change-day")
        tapAway()
        app.staticTexts["Dentist Thursday 3 PM"].press(forDuration: 1.2)
        snap("02h-long-press")
        tapAway()
        app.staticTexts["Dentist Thursday 3 PM"].tap()
        snap("02i-tap-title")
    }

    // Goal 2, try 3: the calendar icon in the day row, then Settings, then Help.
    func test02b_dentistReminder() {
        app.launch()
        dismissTour()
        tapButton("Cancel", timeout: 1)
        tapAway()
        snap("02k-after-date")
        tapButton("Settings")
        snap("02l-settings")
        app.swipeUp()
        snap("02m-settings-2")
        app.swipeUp()
        snap("02n-settings-3")
    }

    // Help #1: no time or alert on a task. Settings > Help > How to Use Tasquel.
    func test02c_help() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        app.swipeUp()
        tapButton("How to Use Tasquel")
        snap("02o-help")
        for i in 1...6 {
            app.swipeUp()
            snap("02o-help-\(i)")
        }
    }

    // Goal 2 settle: Help says the only reminder is 9 AM the day before a task's date.
    // So give the dentist the date Thursday Dec 10. Then goal 3: passport by Dec 26.
    func test03_dentistDateAndPassport() {
        app.launch()
        dismissTour()
        openCard("Appointments")
        button("Task options: Checkbox").tap()
        tapButton("Add a date")
        app.buttons["Thursday, December 10"].tap()
        snap("02p-picked-10")
        tapButton("Set")
        allowSystemAlert()
        snap("02q-set")
        tapAway()
        snap("02r-dentist-row")
        // Goal 3: Errands card, typed like Reminders would take it; Help says Return reads "by ...".
        tapButton("Close Appointments", timeout: 1)
        openCard("Errands")
        let f = startTask("Renew passport by Dec 26")
        snap("03a-typed")
        f.typeText("\n")
        Thread.sleep(forTimeInterval: 1.5)
        allowSystemAlert()
        snap("03b-added")
        tapButton("Done", timeout: 1)
        snap("03c-card")
        button("Task options: Checkbox, Carry Over").firstMatch.tap()
        snap("03d-passport-options")
        tapAway()
    }

    // Goal 3 finish: tap "Set Date" on the suggestion. Then goal 4 starts: a Family card via Edit.
    func test04_setDateAndFamily() {
        app.launch()
        dismissTour()
        tapButton("Done Editing", timeout: 1)
        openCard("Errands")
        snap("03e-relaunch")
        button("Set date to").tap()
        Thread.sleep(forTimeInterval: 1)
        allowSystemAlert()
        snap("03f-date-set")
        button("Task options: Checkbox, Carry Over").firstMatch.tap()
        snap("03g-passport-options")
        tapAway()
        tapButton("Close Errands", timeout: 1)
        tapButton("Edit")
        tapButton("Add Category")
        snap("04b-add-category")
    }

    // Goal 4: make a Family card, then the party with its steps and two chores.
    func test04b_familyCard() {
        app.launch()
        dismissTour()
        tapButton("Done Editing", timeout: 2)
        snap("04f-board")
        let fam = button("Open Family")
        if !fam.isHittable { app.swipeUp() }
        openCard("Family")
        snap("04f2-family-open")
        let f = startTask("Plan Ava's party")
        f.typeText("\n")
        Thread.sleep(forTimeInterval: 1)
        snap("04g-party-added")
        button("Add sub-task to Plan").tap()
        Thread.sleep(forTimeInterval: 0.8)
        snap("04h-subtask-field")
        let sub = app.textFields.element(matching: NSPredicate(format: "hasKeyboardFocus == true"))
        if sub.waitForExistence(timeout: 2) {
            typeLines(["Send invites", "Order cake", "Buy balloons"], into: sub)
        }
        snap("04i-subtasks")
        tapButton("Done", timeout: 1)
        snap("04j-party-done")
    }

    // Goal 4 chores + goal 5: "Sign permission slip", flag it as important.
    func test05_choresAndFlag() {
        app.launch()
        dismissTour()
        openCard("Family")
        let f = startTask("Clean the bathroom")
        f.typeText("\n")
        Thread.sleep(forTimeInterval: 0.6)
        typeLines(["Fold laundry", "Sign permission slip"], into: app.textFields["Add task"].firstMatch)
        snap("04k-chores")
        tapButton("Done", timeout: 1)
        snap("05a-family")
        // Look for a flag / important marker. Try 1: its options.
        button("Task options: Checkbox, Carry Over").firstMatch.tap()
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'"))
        print("REVIEW: options buttons \(opts.count)")
        tapAway()
        let slipOpts = app.buttons["Task options: Checkbox, Carry Over"].firstMatch
        _ = slipOpts
        let slip = app.staticTexts["Sign permission slip"]
        // Its own options button: the one on the same row.
        for b in opts.allElementsBoundByIndex where abs(b.frame.midY - slip.frame.midY) < 20 { b.tap(); break }
        snap("05b-slip-options")
        tapAway()
        // Try 2: hold the task.
        slip.press(forDuration: 1.5)
        snap("05c-slip-hold")
        tapAway()
        // Try 3: swipe the row each way.
        slip.swipeRight()
        snap("05d-slip-swipe-right")
        tapAway()
        slip.swipeLeft()
        snap("05e-slip-swipe-left")
        tapAway()
        snap("05f-after")
    }

    // Goal 5 continued: swipe left, the card's pencil, then Help (Tasks tab).
    func test05b_flagMore() {
        app.launch()
        dismissTour()
        snap("05g-relaunch")
        tapButton("Back to This Week", timeout: 1)
        openCard("Family")
        let slip = app.staticTexts["Sign permission slip"]
        if !slip.isHittable { app.swipeUp() }
        slip.swipeLeft()
        snap("05h-slip-swipe-left")
        tapAway()
        tapButton("Edit Family")
        snap("05i-card-edit")
        print(app.debugDescription)
        tapAway()
        snap("05j-after-edit")
        tapButton("Settings")
        app.swipeUp()
        tapButton("How to Use Tasquel")
        tapButton("Tasks")
        snap("05k-help-tasks")
        app.swipeUp()
        snap("05k-help-tasks-2")
        app.swipeUp()
        snap("05k-help-tasks-3")
    }

    // Goal 5 finish: the card's pencil shows a pin per task. Pin the slip.
    // Goal 6: what's today, and this week by day? Try the day strip.
    func test06_pinAndToday() {
        app.launch()
        dismissTour()
        tapButton("Done", timeout: 1)
        openCard("Family")
        tapButton("Edit Family")
        Thread.sleep(forTimeInterval: 1)
        let pin = app.buttons["Pin Sign permission slip to the top"]
        // It sits behind the bottom bar: scroll it up a little first, as a person would.
        if pin.frame.midY > 700 {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.6))
            start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.35)))
            Thread.sleep(forTimeInterval: 1)
        }
        snap("05l-before-pin")
        print("REVIEW: pin at \(pin.frame)")
        pin.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("05l-pinned")
        tapButton("Done editing Family")
        snap("05m-family-after-pin")
        tapButton("Close Family", timeout: 1)
        snap("06a-board")
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1)
        for tab in ["Goals", "One-Time", "Carry Over", "Later"] {
            tapButton(tab)
            snap("06b-week-\(tab)")
        }
        app.buttons["Week days"].tap()
        tapButton("Go to week")
        snap("06d-calendar-button")
    }

    /// Drags the board down a bit so the top cards come into view.
    func scrollBoardToTop() {
        let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        a.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)))
        Thread.sleep(forTimeInterval: 1)
    }

    // Goal 8: Groceries fast, six items, then get rid of two.
    func test08_groceries() {
        app.launch()
        dismissTour()
        tapButton("Close Family", timeout: 1)
        if !button("Open Errands").isHittable { scrollBoardToTop() }
        // Help said "Groceries: milk, eggs" with the sparkles makes a list.
        openCard("Errands")
        _ = startTask("Groceries: milk, eggs, bread, apples, cereal, juice")
        tapButton("Smart Add")
        Thread.sleep(forTimeInterval: 3.5)
        snap("08a-smart-groceries")
        tapButton("Done", timeout: 1)
        snap("08b-errands")
        print(app.debugDescription)
    }

    // Goal 8 part 2: don't need cereal or juice after all. Swipe them away like in Reminders.
    func test08b_removeTwo() {
        app.launch()
        dismissTour()
        tapButton("Done", timeout: 1)
        if !button("Open Errands").exists && !app.staticTexts["cereal"].exists { scrollBoardToTop() }
        openCard("Errands")
        snap("08c-errands")
        for item in ["cereal", "juice"] {
            let t = app.staticTexts[item]
            if !t.isHittable { app.swipeUp() }
            t.swipeLeft()
            Thread.sleep(forTimeInterval: 0.6)
            snap("08d-swipe-\(item)")
            tapButton("Delete")
            Thread.sleep(forTimeInterval: 0.6)
            snap("08e-deleted-\(item)")
        }
    }

    // Goal 9: it's Monday Dec 14. Expect: party still in Family, trash on Tuesday,
    // dentist gone (one-time), passport still there, some word about last week.
    func test09_monday() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1.5)
        snap("09a-monday-open")
        app.swipeUp()
        snap("09b-monday-scrolled")
    }

    // Goal 9 continued: read the summary, close it, look at the cards.
    func test09b_mondayLook() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1.5)
        if app.buttons["Carried Over"].waitForExistence(timeout: 3) {
            tapButton("Carried Over")
            snap("09c-carried-over")
            app.swipeUp()
            snap("09c-carried-over-2")
            tapButton("Close")
        }
        snap("09d-board")
        openCard("Errands")
        snap("09e-errands")
        tapButton("Close Errands", timeout: 1)
        openCard("Family")
        snap("09f-family")
        tapButton("Close Family", timeout: 1)
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("09g-week-dates")
        tapButton("Later")
        snap("09h-week-later")
    }

    // Goal 10: Christmas week, Tuesday Dec 22. Expect: passport still in Errands, due in 4 days;
    // trash today; party and chores still there; a word about last week.
    func test10_christmasWeek() {
        launch(on: "2026-12-22")
        Thread.sleep(forTimeInterval: 2)
        snap("10a-open")
        if app.buttons["Left Behind"].waitForExistence(timeout: 3) {
            for tab in ["Done", "Carried Over", "Left Behind"] {
                tapButton(tab)
                snap("10b-lastweek-\(tab.replacingOccurrences(of: " ", with: ""))")
            }
            tapButton("Close")
        }
        Thread.sleep(forTimeInterval: 1)
        snap("10c-board")
        openCard("Errands")
        snap("10d-errands")
        tapButton("Close Errands", timeout: 1)
        app.buttons["Week days"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("10e-week-dates")
        app.buttons["Week days"].tap()
        tapButton("Settings")
        snap("10f-settings")
    }

    // Last day: everything open, as I'd see it. Then: will the passport reminder actually reach me?
    // Check the phone's Settings > Notifications for Tasquel.
    func test11_lastLook() {
        launch(on: "2026-12-22")
        Thread.sleep(forTimeInterval: 1.5)
        tapButton("Close", timeout: 1)
        tapButton("Open all cards")
        Thread.sleep(forTimeInterval: 1.2)
        snap("11a-all-open")
        app.swipeUp()
        snap("11b-all-open-2")
        app.swipeUp()
        snap("11c-all-open-3")
        tapButton("Close all cards", timeout: 1)
        let prefs = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        prefs.launch()
        let notif = prefs.staticTexts["Notifications"].firstMatch
        if notif.waitForExistence(timeout: 5) {
            notif.tap()
            Thread.sleep(forTimeInterval: 1.5)
            prefs.swipeUp()
            Thread.sleep(forTimeInterval: 0.8)
            try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(shotDir)/11d-ios-notifications.png"))
            try? prefs.debugDescription.write(toFile: "\(shotDir)/11d-ios-notifications.txt", atomically: true, encoding: .utf8)
            print("REVIEW: Tasquel in Notifications list: \(prefs.staticTexts["Tasquel"].exists || prefs.buttons["Tasquel"].exists)")
        }
        prefs.terminate()
    }
}
