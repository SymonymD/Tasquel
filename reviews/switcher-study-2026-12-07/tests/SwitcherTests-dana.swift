import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-dana-1207"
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

    /// Taps at an element's centre, for one that's on screen but not "hittable".
    func tapCenter(_ e: XCUIElement) {
        e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
        // Skim the tour: tap whatever moves it on, a page at a time.
        for i in 1...8 {
            var moved = false
            for label in ["Next", "Continue", "Let's Go!", "Get Started", "Done"] {
                let b = app.buttons[label].firstMatch
                if b.exists && b.isHittable { b.tap(); moved = true; break }
            }
            if !moved { break }
            snap("00-tour-\(i)")
        }
        snap("00-main")
    }

    /// The last hittable button with this label (sheets sit on top, so later matches win).
    func hittableButton(_ label: String) -> XCUIElement? {
        let all = app.buttons.matching(identifier: label).allElementsBoundByIndex
        for b in all.reversed() where b.exists && b.isHittable { return b }
        let byLabel = app.buttons.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex
        for b in byLabel.reversed() where b.exists && b.isHittable { return b }
        return nil
    }

    // Goal 1: set up Money, Subscriptions and Home.
    func test01_setUpCards() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        if !tapButton("Add Category") {
            let plus = app.buttons["Add Category"].firstMatch
            if plus.exists { tapCenter(plus) }
        }
        tapButton("Create New Category")
        snap("01f-create-new")
        for (i, name) in ["Money", "Subscriptions", "Home"].enumerated() {
            let field = app.textFields.firstMatch
            guard field.waitForExistence(timeout: 3) else { print("REVIEW: no field for \(name)"); break }
            if !field.hasKeyboardFocusSafe { field.tap() }
            field.typeText(name)
            snap("01g-\(i)-typed-\(name)")
            if let add = hittableButton("Add Category") { add.tap() } else { print("REVIEW: no Add Category button in sheet") }
            snap("01h-\(i)-added-\(name)")
        }
        tapButton("Done")
        snap("01i-sheet-closed")
        if app.buttons["Done Editing"].exists { tapButton("Done Editing") }
        snap("01j-main-after-setup")
    }

    /// The element that has the keyboard, if any.
    var focused: XCUIElement {
        app.descendants(matching: .any).element(matching: NSPredicate(format: "hasKeyboardFocus == true"))
    }

    /// Clears the keyboard's one-time tip if iOS shows it.
    func clearKeyboardTip() {
        let c = app.buttons["Continue"].firstMatch
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    /// Opens a card from the main screen by name.
    @discardableResult
    func openCard(_ name: String) -> Bool {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if b.waitForExistence(timeout: 3) {
            if b.isHittable { b.tap() } else { tapCenter(b) }
            Thread.sleep(forTimeInterval: 0.8); return true
        }
        print("REVIEW: no card \(name)"); return false
    }

    /// Opens the Add task field of the open card and types lines, one Return each, slowly.
    func addTasks(_ lines: [String], shotPrefix: String) {
        for (i, line) in lines.enumerated() {
            if !focused.exists {
                if let add = hittableButton("Add task") { add.tap() } else {
                    let a = app.buttons["Add task"].firstMatch
                    if a.exists { tapCenter(a) } else { print("REVIEW: no Add task button") }
                }
                Thread.sleep(forTimeInterval: 1.0)
                clearKeyboardTip()
            }
            let f = focused
            guard f.exists else { print("REVIEW: nothing focused for \(line)"); return }
            f.typeText(line)
            snap("\(shotPrefix)-\(i)a-typed")
            f.typeText("\n")
            Thread.sleep(forTimeInterval: 3.0)
            snap("\(shotPrefix)-\(i)b-added")
        }
    }

    // Goal 2: jot the cancel tasks into Subscriptions; LinkedIn into Home by mistake.
    func test02_addCancelTasks() {
        app.launch()
        dismissTour()
        snap("02a-main")
        openCard("Subscriptions")
        snap("02b-subs-open")
        addTasks(["Cancel Paramount+ trial by Dec 15"], shotPrefix: "02c")
        addTasks(["Peacock - cancel by Friday", "Cancel Crunchyroll before Jan 2", "Audible: stop before Dec 30",
                  "Cancel Planet Fitness membership", "Netflix bill Dec 18", "Spotify renews on the 22nd"], shotPrefix: "02d")
        app.swipeDown(velocity: .fast)  // drop the keyboard
        snap("02e-subs-after")
    }

    /// Drags the screen gently so the element sits in the middle band, as a person scrolls.
    func bringIntoView(_ e: XCUIElement, tries: Int = 8) {
        let win = app.windows.firstMatch.frame
        for _ in 0..<tries {
            guard e.exists else { return }
            let y = e.frame.midY
            if y > win.height * 0.22 && y < win.height * 0.72 { return }
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.6))
            let dy: CGFloat = y > win.height * 0.72 ? -0.25 : 0.25
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.6 + dy))
            start.press(forDuration: 0.05, thenDragTo: end)
            Thread.sleep(forTimeInterval: 0.6)
        }
    }

    /// Puts the keyboard away with the app's own keyboard-down button, else by dragging it down.
    func dropKeyboard() {
        guard app.keyboards.firstMatch.exists else { return }
        if let d = hittableButton("Done") { d.tap() } else {
            app.keyboards.firstMatch.swipeDown()
        }
        Thread.sleep(forTimeInterval: 0.8)
    }

    func firstButton(beginningWith prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    /// Taps a button found by label prefix, scrolling it into view first.
    @discardableResult
    func tapPrefixed(_ prefix: String) -> Bool {
        let b = firstButton(beginningWith: prefix)
        guard b.waitForExistence(timeout: 3) else { print("REVIEW: none '\(prefix)'"); return false }
        bringIntoView(b)
        if b.isHittable { b.tap() } else { tapCenter(b) }
        Thread.sleep(forTimeInterval: 0.8)
        return true
    }

    // Goal 2, continued: LinkedIn into Home by mistake; set the dates offered; look closer.
    func test03_homeAndDates() {
        app.launch()
        dismissTour()
        openCard("Home")
        addTasks(["Cancel LinkedIn Premium before it renews Dec 20"], shotPrefix: "03a")
        dropKeyboard()
        snap("03b-home")
        tapPrefixed("Set date to")   // habit: take the date offered
        snap("03c-home-date-set")
        tapPrefixed("Close Home")
        openCard("Subscriptions")
        snap("03d-subs")
        for i in 0..<6 {
            guard tapPrefixed("Set date to") else { break }
            snap("03e-\(i)-date-set")
        }
        // Look at the whole card, top to bottom.
        let title = app.staticTexts["Subscriptions"].firstMatch
        bringIntoView(title)
        snap("03f-subs-top")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.75)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.3)))
        snap("03g-subs-middle")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.75)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.3)))
        snap("03h-subs-bottom")
    }

    var weekTitle: String {
        let t = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Week of'")).firstMatch
        return t.exists ? t.label : "?"
    }

    /// Answers a "Moved to …" pop-up with OK, then makes sure the screen is on this week.
    func backToThisWeekIfMoved(_ shot: String) {
        if app.buttons["OK"].exists {
            snap(shot)
            tapButton("OK")
        }
    }

    // Goal 2, continued: back on this week; dates again; look at the options and the link.
    func test04_thisWeekDatesAndLink() {
        app.launch()
        dismissTour()
        print("REVIEW: opened on \(weekTitle)")
        snap("04a-main")
        openCard("Subscriptions")
        snap("04b-subs-this-week")
        for i in 0..<6 {
            guard firstButton(beginningWith: "Set date to").exists else { break }
            let label = firstButton(beginningWith: "Set date to").label
            print("REVIEW: setting \(label) on \(weekTitle)")
            tapPrefixed("Set date to")
            snap("04c-\(i)-date-set")
            backToThisWeekIfMoved("04c-\(i)-moved-popup")
            print("REVIEW: now on \(weekTitle)")
        }
        let title = app.staticTexts["Subscriptions"].firstMatch
        bringIntoView(title)
        snap("04d-subs-top")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.75)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.3)))
        snap("04e-subs-bottom")
        // Paramount's options: what does the app say it'll do?
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        print("REVIEW: options buttons \(opts.count)")
        let paraName = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Paramount'")).firstMatch
        bringIntoView(paraName)
        // the options button on Paramount's row: same row (closest y)
        if paraName.exists {
            let y = paraName.frame.minY
            if let b = opts.min(by: { abs($0.frame.minY - y) < abs($1.frame.minY - y) }) {
                b.tap()
                snap("04f-paramount-options")
                if !tapButton("Done") { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap() }
                Thread.sleep(forTimeInterval: 0.8)
            }
        }
        // Hold Paramount's cancel-page button for its menu (never tap it).
        let link = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'Open link' AND identifier CONTAINS 'Paramount'")).firstMatch
        if link.exists {
            bringIntoView(link)
            link.press(forDuration: 1.2)
            snap("04g-paramount-link-menu")
            if app.buttons["Edit Link"].waitForExistence(timeout: 2) {
                app.buttons["Edit Link"].tap()
                Thread.sleep(forTimeInterval: 1.0)
                snap("04h-paramount-edit-link")
                dropKeyboard()
                snap("04i-after-edit-link")
            } else {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
            }
        } else { print("REVIEW: no Paramount link button") }
        // And next week, where I'd set dates by accident.
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        print("REVIEW: next is \(weekTitle)")
        let t2 = app.staticTexts["Subscriptions"].firstMatch
        if t2.exists { bringIntoView(t2) }
        snap("04j-next-week-subs")
        tapButton("Previous week")
        Thread.sleep(forTimeInterval: 1.0)
        snap("04k-back")
    }

    /// Gives a task without a cancel page one, by whatever the screen offers.
    func addLinkByRename(task: String, url: String, shot: String) {
        let name = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", task)).firstMatch
        guard name.waitForExistence(timeout: 3) else { print("REVIEW: no task \(task)"); return }
        bringIntoView(name)
        name.tap()
        Thread.sleep(forTimeInterval: 1.0)
        clearKeyboardTip()
        snap("\(shot)-1-rename")
        let linkLine = app.textFields["Task link"]
        if linkLine.exists {
            print("REVIEW: \(task): rename shows a link line")
            linkLine.tap()
            linkLine.typeText(url)
            snap("\(shot)-2-typed")
            linkLine.typeText("\n")
        } else {
            print("REVIEW: \(task): no link line in rename; pasting the address into the name")
            let f = focused
            f.typeText(" " + url)
            snap("\(shot)-2-typed")
            f.typeText("\n")
        }
        Thread.sleep(forTimeInterval: 1.5)
        dropKeyboard()
        snap("\(shot)-3-after")
    }

    // Goal 3: give the cancel tasks with no way to their page one.
    func test05_addCancelLinks() {
        app.launch()
        dismissTour()
        openCard("Subscriptions")
        // Planet Fitness: the row offers "Add Cancel Link".
        tapPrefixed("Add cancel link")
        clearKeyboardTip()
        snap("05a-1-planet-add-link")
        let f = focused
        if f.exists {
            print("REVIEW: focused after Add cancel link: \(f.identifier) / \(f.label) / \(f.placeholderValue ?? "")")
            f.typeText("https://www.planetfitness.com/my-account")
            snap("05a-2-planet-typed")
            f.typeText("\n")
            Thread.sleep(forTimeInterval: 1.5)
        }
        dropKeyboard()
        snap("05a-3-planet-after")
        // Crunchyroll: nothing offered. Try its name first.
        addLinkByRename(task: "Cancel Crunchyroll", url: "https://www.crunchyroll.com/account/membership", shot: "05b-crunchy")
        // Audible: same.
        addLinkByRename(task: "Audible", url: "https://www.audible.com/account/overview", shot: "05c-audible")
        let title = app.staticTexts["Subscriptions"].firstMatch
        bringIntoView(title)
        snap("05d-subs-top")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.75)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.3)))
        snap("05e-subs-bottom")
    }

    /// Taps the options button on the row of the task whose name starts with `task`.
    @discardableResult
    func openOptions(of task: String) -> Bool {
        let name = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", task)).firstMatch
        guard name.waitForExistence(timeout: 3) else { print("REVIEW: no task \(task)"); return false }
        bringIntoView(name)
        let y = name.frame.minY
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        guard let b = opts.min(by: { abs($0.frame.minY - y) < abs($1.frame.minY - y) }) else { return false }
        b.tap(); Thread.sleep(forTimeInterval: 1.0); return true
    }

    func dragUp(_ amount: CGFloat = 0.4) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.75)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.75 - amount)))
        Thread.sleep(forTimeInterval: 0.6)
    }

    // Goal 4: a nudge at 7 PM the evening before the Paramount+ trial ends. Look first.
    func test06_lookForReminder() {
        app.launch()
        dismissTour()
        openCard("Subscriptions")
        openOptions(of: "Cancel Paramount")
        snap("06a-options")
        tapButton("Add a time")
        Thread.sleep(forTimeInterval: 1.0)
        snap("06b-time-page")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.06)).tap()
        Thread.sleep(forTimeInterval: 1.0)
        snap("06c-after-dismiss")
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.0)
        snap("06d-settings-1")
        for i in 2...6 { dragUp(0.45); snap("06d-settings-\(i)") }
    }

    // Goal 4: try a 7 PM nudge on the task itself, then Settings.
    func test07_setReminder() {
        app.launch()
        dismissTour()
        openCard("Subscriptions")
        openOptions(of: "Cancel Paramount")
        tapButton("Add a time")
        Thread.sleep(forTimeInterval: 1.0)
        let wheels = app.pickerWheels.allElementsBoundByIndex
        print("REVIEW: wheels \(wheels.map { $0.value as? String ?? "" })")
        if wheels.count >= 3 {
            wheels[0].adjust(toPickerWheelValue: "7")
            wheels[2].adjust(toPickerWheelValue: "PM")
        }
        Thread.sleep(forTimeInterval: 0.6)
        snap("07a-time-7pm")
        let alertMenu = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Alert'")).firstMatch
        if alertMenu.exists {
            alertMenu.tap()
            Thread.sleep(forTimeInterval: 0.8)
            snap("07b-alert-menu")
            let longest = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'hour before'")).firstMatch
            if longest.exists { longest.tap() } else {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.06)).tap()
            }
            Thread.sleep(forTimeInterval: 0.6)
            snap("07c-alert-picked")
        }
        tapButton("Set")
        Thread.sleep(forTimeInterval: 1.0)
        allowSystemAlert()
        snap("07d-after-set")
        if tapButton("Done") { Thread.sleep(forTimeInterval: 0.8) }
        allowSystemAlert()
        let para = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Cancel Paramount'")).firstMatch
        bringIntoView(para)
        snap("07e-row")
        // Settings
        if !tapButton("Settings") { tapCenter(app.buttons["Settings"].firstMatch) }
        Thread.sleep(forTimeInterval: 1.2)
        snap("07f-settings-1")
        for i in 2...5 { dragUp(0.45); snap("07f-settings-\(i)") }
    }

    /// Prints every text on screen that mentions one of the words, for the report.
    func logTexts(matching words: [String], tag: String) {
        for t in app.staticTexts.allElementsBoundByIndex {
            let l = t.label
            if words.contains(where: { l.localizedCaseInsensitiveContains($0) }) { print("REVIEW: [\(tag)] \(l)") }
        }
    }

    // Goal 4, continued: the reminder time in Settings, then Help.
    func test08_reminderSettingsAndHelp() {
        app.launch()
        dismissTour()
        if !tapButton("Settings") { tapCenter(app.buttons["Settings"].firstMatch) }
        Thread.sleep(forTimeInterval: 1.2)
        let at = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'At, '")).firstMatch
        for _ in 0..<4 where !(at.exists && at.isHittable) { dragUp(0.4) }
        snap("08a-reminders")
        if at.exists {
            at.tap(); Thread.sleep(forTimeInterval: 0.8)
            snap("08b-at-menu")
            let seven = app.buttons["7:00 PM"].firstMatch
            if seven.exists { if seven.isHittable { seven.tap() } else { tapCenter(seven) } } else { print("REVIEW: no 7:00 PM choice") }
            Thread.sleep(forTimeInterval: 0.8)
            allowSystemAlert()
            snap("08c-at-7pm")
        }
        let remind = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Remind, '")).firstMatch
        if remind.exists { remind.tap(); Thread.sleep(forTimeInterval: 0.8); snap("08d-remind-menu"); app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.05)).tap(); Thread.sleep(forTimeInterval: 0.6) }
        logTexts(matching: ["Expiration", "notification", "Alerts"], tag: "settings")
        // Help
        let help = app.buttons["How to Use Tasquel"].firstMatch
        for _ in 0..<4 where !(help.exists && help.isHittable) { dragUp(0.4) }
        help.tap()
        Thread.sleep(forTimeInterval: 1.5)
        snap("08e-help")
        for tab in ["Tasks", "Dates", "Q&A"] {
            let b = app.buttons[tab].firstMatch
            if b.exists { if b.isHittable { b.tap() } else { tapCenter(b) } } else { print("REVIEW: no Help tab \(tab)"); continue }
            Thread.sleep(forTimeInterval: 1.0)
            snap("08f-help-\(tab)-1")
            logTexts(matching: ["cancel", "alert", "remind", "Mark Done", "subscription", "snooze", "notif", "trial", "bill"], tag: "help \(tab)")
            for i in 2...5 {
                dragUp(0.5)
                snap("08f-help-\(tab)-\(i)")
                logTexts(matching: ["cancel", "alert", "remind", "Mark Done", "subscription", "snooze", "notif", "trial", "bill"], tag: "help \(tab)")
            }
        }
    }

    /// Opens the week's drop-down from the day strip and searches for `text`.
    func searchWeek(_ text: String, shot: String) {
        let strip = app.buttons["Week days"].firstMatch
        if strip.exists { strip.tap() } else { print("REVIEW: no day strip") }
        Thread.sleep(forTimeInterval: 1.2)
        snap("\(shot)-1-dropdown")
        let search = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'search'")).firstMatch
        guard search.exists else { print("REVIEW: no search button in drop-down"); return }
        search.tap()
        Thread.sleep(forTimeInterval: 1.0)
        clearKeyboardTip()
        let f = focused
        guard f.exists else { print("REVIEW: search field has no keyboard"); return }
        f.typeText(text)
        Thread.sleep(forTimeInterval: 1.2)
        snap("\(shot)-2-results")
    }

    // Goal 5: Friday. Tick Peacock; move the Home task into Subscriptions; search "trial".
    func test09_friday() {
        launch(on: "2026-12-11")
        dismissTour()
        Thread.sleep(forTimeInterval: 1.0)
        print("REVIEW: Friday opens on \(weekTitle)")
        snap("09a-friday-main")
        openCard("Subscriptions")
        snap("09b-subs")
        let peacock = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Complete Peacock'")).firstMatch
        if peacock.exists { bringIntoView(peacock); peacock.tap(); Thread.sleep(forTimeInterval: 1.0) } else { print("REVIEW: no Peacock checkbox") }
        snap("09c-peacock-ticked")
        tapPrefixed("Close Subscriptions")
        openCard("Home")
        snap("09d-home-this-week")
        tapPrefixed("Close Home")
        // Where did LinkedIn go? Search for it.
        searchWeek("LinkedIn", shot: "09e-search-linkedin")
        let hit = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'LinkedIn'")).firstMatch
        if hit.exists { hit.tap(); Thread.sleep(forTimeInterval: 1.5) } else { print("REVIEW: no LinkedIn result") }
        print("REVIEW: after LinkedIn result: \(weekTitle)")
        snap("09f-linkedin-shown")
        if openOptions(of: "Cancel LinkedIn") {
            snap("09g-linkedin-options")
            if tapButton("Move to another card") {
                Thread.sleep(forTimeInterval: 1.0)
                snap("09h-move-choices")
                let target = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Subscriptions'")).allElementsBoundByIndex.last
                if let t = target { if t.isHittable { t.tap() } else { tapCenter(t) } } else { print("REVIEW: no Subscriptions choice") }
                Thread.sleep(forTimeInterval: 1.5)
                snap("09i-after-move")
                if app.buttons["OK"].exists { tapButton("OK") }
            }
        }
        print("REVIEW: after move: \(weekTitle)")
        let li = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'LinkedIn'")).firstMatch
        if li.exists { bringIntoView(li) }
        snap("09j-linkedin-in-subs")
        logTexts(matching: ["LinkedIn"], tag: "after move")
        for b in app.buttons.matching(NSPredicate(format: "label CONTAINS 'LinkedIn'")).allElementsBoundByIndex { print("REVIEW: button \(b.identifier) / \(b.label)") }
        // Search "trial".
        searchWeek("trial", shot: "09k-search-trial")
        logTexts(matching: ["trial", "Trial", "week", "Week"], tag: "trial results")
        let r = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'trial'")).allElementsBoundByIndex
        for b in r { print("REVIEW: trial result button: \(b.label)") }
        if let first = r.first(where: { $0.isHittable }) { first.tap(); Thread.sleep(forTimeInterval: 1.5) }
        print("REVIEW: after trial tap: \(weekTitle)")
        snap("09l-trial-tapped")
    }

    // Goal 4, again: 7 PM in Settings (the last run's tap landed on 4 PM); Help on cancel links.
    func test08b_sevenPMAndCancelHelp() {
        app.launch()
        dismissTour()
        if !tapButton("Settings") { tapCenter(app.buttons["Settings"].firstMatch) }
        Thread.sleep(forTimeInterval: 1.2)
        let at = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'At, '")).firstMatch
        for _ in 0..<4 where !(at.exists && at.isHittable) { dragUp(0.4) }
        at.tap(); Thread.sleep(forTimeInterval: 1.0)
        let seven = app.buttons.matching(NSPredicate(format: "label == '7:00 PM'")).firstMatch
        if seven.waitForExistence(timeout: 3) { if seven.isHittable { seven.tap() } else { tapCenter(seven) } } else { print("REVIEW: still no 7:00 PM") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("08g-at-7pm")
        print("REVIEW: now \(at.label)")
        logTexts(matching: ["Expiration Reminders:"], tag: "settings")
        let help = app.buttons["How to Use Tasquel"].firstMatch
        for _ in 0..<4 where !(help.exists && help.isHittable) { dragUp(0.4) }
        help.tap()
        Thread.sleep(forTimeInterval: 1.5)
        let tasks = app.buttons["Tasks"].firstMatch
        if tasks.exists { if tasks.isHittable { tasks.tap() } else { tapCenter(tasks) } }
        Thread.sleep(forTimeInterval: 1.0)
        for i in 1...9 {
            dragUp(0.55)
            let c = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'cancel'")).firstMatch
            if c.exists && c.frame.minY > 100 && c.frame.minY < 800 {
                snap("08h-help-cancel-\(i)")
                logTexts(matching: ["cancel"], tag: "help cancel")
                break
            }
        }
    }

    // Goal 4, once more: the menu's times use a narrow space before PM.
    func test08c_sevenPM() {
        app.launch()
        dismissTour()
        if !tapButton("Settings") { tapCenter(app.buttons["Settings"].firstMatch) }
        Thread.sleep(forTimeInterval: 1.2)
        let at = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'At, '")).firstMatch
        for _ in 0..<4 where !(at.exists && at.isHittable) { dragUp(0.4) }
        at.tap(); Thread.sleep(forTimeInterval: 1.0)
        let seven = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '7:00' AND label ENDSWITH 'PM'")).firstMatch
        if seven.waitForExistence(timeout: 3) { if seven.isHittable { seven.tap() } else { tapCenter(seven) } } else { print("REVIEW: still no 7:00 PM") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("08i-at-7pm")
        print("REVIEW: now \(at.label)")
    }

    /// Prints each task row's checkbox label and value in the open cards.
    func logRows(_ tag: String) {
        for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Complete '")).allElementsBoundByIndex {
            print("REVIEW: [\(tag)] \(b.label) | \(b.value as? String ?? "")")
        }
        for t in app.staticTexts.allElementsBoundByIndex where (t.value as? String)?.isEmpty == false {
            print("REVIEW: [\(tag)] text \(t.label) = \(t.value as? String ?? "")")
        }
        for b in app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'Open link'")).allElementsBoundByIndex {
            print("REVIEW: [\(tag)] link \(b.identifier) -> \(b.label)")
        }
        for b in app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Set date to' OR label BEGINSWITH 'Task options'")).allElementsBoundByIndex {
            print("REVIEW: [\(tag)] \(b.label)")
        }
    }

    // Goal 6: Friday still. The money to-dos Rocket Money can't hold, in Money.
    func test10_moneyTodos() {
        launch(on: "2026-12-11")
        dismissTour()
        // Goal 5 left over: the search tap didn't open Home. Try the search again, slower.
        searchWeek("LinkedIn", shot: "10x-search-again")
        let hit = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'Search result'")).firstMatch
        if hit.exists { hit.tap() }
        Thread.sleep(forTimeInterval: 3.0)
        print("REVIEW: search tap took me to \(weekTitle)")
        snap("10y-search-tap-wait")
        if !app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Cancel LinkedIn'")).firstMatch.exists {
            print("REVIEW: Home still closed after search tap; opening it myself")
            openCard("Home")
        }
        if openOptions(of: "Cancel LinkedIn") {
            snap("10z-1-linkedin-options")
            if tapButton("Move to another card") {
                Thread.sleep(forTimeInterval: 1.0)
                snap("10z-2-move-choices")
                logTexts(matching: ["Move", "move", "Subscriptions", "Money"], tag: "move sheet")
                let target = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Subscriptions'")).allElementsBoundByIndex.last
                if let t = target { if t.isHittable { t.tap() } else { tapCenter(t) } } else { print("REVIEW: no Subscriptions choice") }
                Thread.sleep(forTimeInterval: 1.5)
                snap("10z-3-after-move")
                logTexts(matching: ["Moved", "moved", "LinkedIn"], tag: "after move")
                if app.buttons["OK"].exists { tapButton("OK") }
            }
        }
        print("REVIEW: after move on \(weekTitle)")
        let li = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Cancel LinkedIn'")).firstMatch
        if li.exists { bringIntoView(li) }
        snap("10z-4-linkedin-where")
        for b in app.buttons.matching(NSPredicate(format: "label CONTAINS 'LinkedIn'")).allElementsBoundByIndex { print("REVIEW: button \(b.identifier) / \(b.label) / \(b.value as? String ?? "")") }
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1.5)
        print("REVIEW: back on \(weekTitle)")
        tapButton("Close all cards", timeout: 1)
        openCard("Money")
        addTasks(["Pay credit card on the 20th every month", "Call State Farm about the car insurance quote", "Pay babysitter $60 Saturday"], shotPrefix: "10a")
        dropKeyboard()
        snap("10b-money")
        logRows("money before dates")
        for i in 0..<3 {
            let b = firstButton(beginningWith: "Set date to")
            guard b.exists else { break }
            print("REVIEW: setting \(b.label)")
            tapPrefixed("Set date to")
            snap("10c-\(i)-date-set")
            if app.buttons["OK"].exists { snap("10c-\(i)-popup"); logTexts(matching: ["week", "Week", "moved", "Moved"], tag: "popup"); tapButton("OK") }
            print("REVIEW: now on \(weekTitle)")
        }
        let t = app.staticTexts["Money"].firstMatch
        if t.exists { bringIntoView(t) }
        snap("10d-money-after")
        logRows("money after dates")
        openOptions(of: "Pay babysitter")
        snap("10e-babysitter-options")
        logTexts(matching: ["until", "Until", "Gone", "Carries", "Moves", "Comes back"], tag: "babysitter hint")
        tapButton("Done")
        openOptions(of: "Pay credit card")
        snap("10f-card-options")
        logTexts(matching: ["until", "Until", "Gone", "Carries", "Moves", "Comes back", "every"], tag: "credit card hint")
        tapButton("Done")
    }

    /// Prints every button and text in a sheet or popup that's up, for the report.
    func logAll(_ tag: String, limit: Int = 80) {
        var n = 0
        for t in app.staticTexts.allElementsBoundByIndex where n < limit {
            let l = t.label
            if l.count > 1 && !l.hasPrefix("Week of") { print("REVIEW: [\(tag)] \(l)"); n += 1 }
        }
    }

    // Goal 7: Tuesday Dec 15, the Paramount+ trial ends today.
    func test11_tuesday() {
        launch(on: "2026-12-15")
        Thread.sleep(forTimeInterval: 2.0)
        print("REVIEW: Tuesday opens on \(weekTitle)")
        snap("11a-tuesday-open")
        logAll("on open")
        // Close whatever opened by itself, if anything.
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close' OR label == 'Done'")).firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1.0); print("REVIEW: closed a sheet") }
        snap("11b-main")
        logAll("main")
        openCard("Subscriptions")
        snap("11c-subs")
        logRows("tuesday subs")
        let para = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Cancel Paramount'")).firstMatch
        if para.exists { bringIntoView(para) }
        snap("11d-paramount")
        // Remind me again tonight: change the time on the task to 9 PM, at the time.
        let timeButton = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] '7:00' OR label CONTAINS[c] 'time'")).allElementsBoundByIndex
        for b in timeButton { print("REVIEW: time-ish button: \(b.label)") }
        if openOptions(of: "Cancel Paramount") {
            snap("11e-options")
            logAll("options", limit: 40)
            let t = app.buttons.matching(NSPredicate(format: "label CONTAINS 'PM' OR label BEGINSWITH 'Time'")).firstMatch
            if t.exists { print("REVIEW: tapping \(t.label)"); t.tap(); Thread.sleep(forTimeInterval: 1.0) }
            snap("11f-time-page")
            let wheels = app.pickerWheels.allElementsBoundByIndex
            if wheels.count >= 3 {
                wheels[0].adjust(toPickerWheelValue: "9")
                wheels[2].adjust(toPickerWheelValue: "PM")
                let alertMenu = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Alert'")).firstMatch
                if alertMenu.exists { alertMenu.tap(); Thread.sleep(forTimeInterval: 0.8)
                    let atTime = app.buttons.matching(NSPredicate(format: "label == 'At the time'")).firstMatch
                    if atTime.exists { atTime.tap() } }
                Thread.sleep(forTimeInterval: 0.6)
                snap("11g-9pm")
                logAll("time page", limit: 30)
                tapButton("Set")
                Thread.sleep(forTimeInterval: 1.0)
            }
            tapButton("Done")
        }
        if para.exists { bringIntoView(para) }
        snap("11h-paramount-after")
        logRows("after 9pm")
        // The week's drop-down: what does it say about today?
        tapButton("Close all cards", timeout: 1)
        let strip = app.buttons["Week days"].firstMatch
        if strip.exists { strip.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("11i-dropdown-dates")
        logAll("dropdown dates", limit: 40)
    }

    // Goals 7 and 8, Tuesday: get to Paramount from the drop-down, remind tonight, look ahead, keep Audible.
    // (My first try tapped the drop-down's checkbox, whose label is the task's name, and ticked Paramount;
    // this run unticks it first.)
    func test12_tuesdayAgain() {
        launch(on: "2026-12-15")
        Thread.sleep(forTimeInterval: 2.0)
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1.0); print("REVIEW: closed Last Week again") }
        snap("12a-open")
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        let check = app.buttons["Check Cancel Paramount+ trial"].firstMatch
        if check.exists && (check.value as? String) == "Done" { check.tap(); Thread.sleep(forTimeInterval: 1.0); print("REVIEW: unticked Paramount (my test's mistake)") }
        snap("12a2-unticked")
        let row = app.buttons["Show Cancel Paramount+ trial"].firstMatch
        if row.exists { print("REVIEW: dates row: \(row.label) / \(row.value as? String ?? "")"); row.tap() }
        Thread.sleep(forTimeInterval: 2.5)
        snap("12b-after-dates-tap")
        let link = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'Open link Cancel Paramount'")).firstMatch
        print("REVIEW: Paramount link button visible after the tap: \(link.exists && link.isHittable)")
        // Remind me again tonight: a time on the task.
        if !app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Cancel Paramount'")).firstMatch.exists { openCard("Subscriptions") }
        if openOptions(of: "Cancel Paramount") {
            snap("12c-options")
            if tapButton("Add a time") {
                Thread.sleep(forTimeInterval: 1.0)
                let wheels = app.pickerWheels.allElementsBoundByIndex
                if wheels.count >= 3 {
                    wheels[0].adjust(toPickerWheelValue: "9")
                    wheels[2].adjust(toPickerWheelValue: "PM")
                }
                Thread.sleep(forTimeInterval: 0.6)
                snap("12d-9pm")
                logTexts(matching: ["Alert at", "Alert"], tag: "time page")
                tapButton("Set")
                Thread.sleep(forTimeInterval: 1.0)
                allowSystemAlert()
                snap("12e-options-after-time")
                logTexts(matching: ["until", "Until", "Carries"], tag: "hint after time")
            }
            tapButton("Done")
        }
        let para = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Cancel Paramount'")).firstMatch
        if para.exists { bringIntoView(para) }
        snap("12f-paramount-9pm")
        // Goal 8: look ahead.
        if app.buttons["Close all cards"].exists { tapCenter(app.buttons["Close all cards"].firstMatch); Thread.sleep(forTimeInterval: 1.0) }
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("12g0-dropdown")
        let later = app.buttons["Later"].firstMatch
        if later.exists { later.tap() } else { print("REVIEW: no Later group") }
        Thread.sleep(forTimeInterval: 1.0)
        snap("12g-later")
        logAll("later", limit: 60)
        for g in ["Carry", "Once"] {
            let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", g)).firstMatch
            if b.exists { b.tap(); Thread.sleep(forTimeInterval: 0.8); snap("12h-group-\(g)"); logAll("group \(g)", limit: 40) }
        }
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.0)
        // Audible: actually keep it. Rename it, keeping the note, and tick it.
        openCard("Subscriptions")
        let aud = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Audible'")).firstMatch
        if aud.exists {
            bringIntoView(aud)
            aud.tap()
            Thread.sleep(forTimeInterval: 1.0)
            let f = focused
            if f.exists {
                f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4))
                f.typeText("keep it (decided Dec 15)")
                snap("12i-audible-rename")
                f.typeText("\n")
                Thread.sleep(forTimeInterval: 1.0)
            }
            snap("12j-audible-renamed")
            let box = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Complete Audible'")).firstMatch
            if box.exists { bringIntoView(box); box.tap(); Thread.sleep(forTimeInterval: 1.0) }
            snap("12k-audible-ticked")
            logRows("after audible")
        }
    }

    // Goal 7 again: untick Paramount (my test ticked it), count the taps to its page, remind me tonight.
    func test13_paramountTonight() {
        launch(on: "2026-12-15")
        Thread.sleep(forTimeInterval: 2.0)
        openCard("Subscriptions")
        let done = app.buttons["Mark Cancel Paramount+ trial incomplete"].firstMatch
        if done.exists { bringIntoView(done); done.tap(); Thread.sleep(forTimeInterval: 1.0); print("REVIEW: unticked Paramount") }
        snap("13a-unticked")
        let ca = app.buttons["Close all cards"].firstMatch
        if ca.exists { tapCenter(ca); Thread.sleep(forTimeInterval: 1.0) }
        snap("13b-all-closed")
        // Path a person would take: strip, then the task's row.
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("13c-dropdown")
        let row = app.buttons["Show Cancel Paramount+ trial"].firstMatch
        if row.exists { row.tap() } else { print("REVIEW: no Show row") }
        Thread.sleep(forTimeInterval: 3.0)
        snap("13d-after-row-tap")
        let link = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'Open link Cancel Paramount'")).firstMatch
        print("REVIEW: link on screen after the drop-down tap: \(link.exists && link.isHittable), y=\(link.exists ? link.frame.midY : -1)")
        if !app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Cancel Paramount'")).firstMatch.exists { openCard("Subscriptions") }
        if openOptions(of: "Cancel Paramount") {
            if tapButton("Add a time") {
                Thread.sleep(forTimeInterval: 1.0)
                let wheels = app.pickerWheels.allElementsBoundByIndex
                if wheels.count >= 3 { wheels[0].adjust(toPickerWheelValue: "9"); wheels[2].adjust(toPickerWheelValue: "PM") }
                Thread.sleep(forTimeInterval: 0.6)
                snap("13e-9pm")
                logTexts(matching: ["Alert at"], tag: "time page")
                tapButton("Set")
                Thread.sleep(forTimeInterval: 1.0)
                allowSystemAlert()
                snap("13f-options-after")
            }
            tapButton("Done")
            allowSystemAlert()
        }
        let para = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Cancel Paramount'")).firstMatch
        if para.exists { bringIntoView(para) }
        snap("13g-paramount-9pm")
        logRows("tonight")
    }

    // Goal 9: Thursday Dec 31, after two weeks away.
    func test14_newYearsEve() {
        launch(on: "2026-12-31")
        Thread.sleep(forTimeInterval: 2.5)
        print("REVIEW: Dec 31 opens on \(weekTitle)")
        snap("14a-open")
        logAll("on open", limit: 80)
        for g in ["Done", "Goals", "Carried", "Left"] {
            let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", g)).allElementsBoundByIndex.first(where: { $0.isHittable })
            if let b = b { b.tap(); Thread.sleep(forTimeInterval: 0.8); snap("14b-rollup-\(g)"); logAll("rollup \(g)", limit: 60) }
        }
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1.0) }
        snap("14c-main")
        logAll("main", limit: 60)
        let openAll = app.buttons["Open all cards"].firstMatch
        if openAll.exists { tapCenter(openAll); Thread.sleep(forTimeInterval: 1.5) }
        snap("14d-all-open-1")
        logRows("dec31")
        for i in 2...5 { dragUp(0.5); snap("14d-all-open-\(i)") }
        let ca = app.buttons["Close all cards"].firstMatch
        if ca.exists { tapCenter(ca); Thread.sleep(forTimeInterval: 1.0) }
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("14e-dropdown-dates")
        logAll("dates", limit: 40)
        let later = app.buttons["Later"].firstMatch
        if later.exists { later.tap(); Thread.sleep(forTimeInterval: 0.8); snap("14f-later"); logAll("later", limit: 40) }
        let search = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'search'")).firstMatch
        if search.exists {
            search.tap(); Thread.sleep(forTimeInterval: 1.0)
            let f = focused
            if f.exists { f.typeText("cancel"); Thread.sleep(forTimeInterval: 1.2); snap("14g-search-cancel"); logAll("search cancel", limit: 60) }
        }
    }
}

extension XCUIElement {
    var hasKeyboardFocusSafe: Bool { (value(forKey: "hasKeyboardFocus") as? Bool) ?? false }
}
