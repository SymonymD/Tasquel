import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-riley-release"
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
    }

    /// Shared runner script helper: dump visible static texts and buttons as REVIEW lines.
    func note(_ s: String) { print("REVIEW: \(s)") }

    func test01_tourAndLook() {
        app.launch()
        for i in 1...6 {
            snap(String(format: "01a-tour-%d", i))
            if app.buttons["Next"].exists && app.buttons["Next"].isHittable {
                app.buttons["Next"].tap(); Thread.sleep(forTimeInterval: 0.8)
            } else { break }
        }
        snap("01b-tour-last")
        // Finish the tour with whatever the last button is
        for label in ["Let's Go!", "Get Started", "Done", "Start", "Continue"] {
            let b = app.buttons[label]
            if b.exists && b.isHittable { note("tour end button: \(label)"); b.tap(); break }
        }
        Thread.sleep(forTimeInterval: 1)
        snap("01c-main")
        app.swipeUp()
        snap("01d-main-scrolled")
        app.swipeDown()
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Errands'")).firstMatch
        if errands.waitForExistence(timeout: 3) { errands.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("01e-errands-open")
    }

    func openCard(_ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if card.waitForExistence(timeout: 3) { card.tap(); Thread.sleep(forTimeInterval: 1.2) }
        else { note("no card \(name)") }
    }

    func test02_groceryAddLook() {
        app.launch()
        dismissTour()
        // Errands still open from last time?
        snap("02a-start")
        if !app.buttons["Add task"].exists { openCard("Errands") }
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 1)
        snap("02b-add-task-tapped")
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        field.typeText("Groceries")
        snap("02c-typed-groceries")
    }

    func keyboardTipAway() {
        let c = app.buttons["Continue"]
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    func test03_groceryList() {
        app.launch()
        dismissTour()
        if !app.buttons["Add task"].exists { openCard("Errands") }
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 0.8)
        keyboardTipAway()
        let field = app.textFields["Add task"]
        field.typeText("Groceries")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch
        opts.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("03a-task-options")
        // A list kind, as the tour said ("fill a list like Groceries")
        var picked = false
        for label in ["List", "Checklist", "List of items"] {
            let b = app.buttons[label].firstMatch
            if b.exists && b.isHittable { b.tap(); picked = true; note("picked kind \(label)"); break }
        }
        Thread.sleep(forTimeInterval: 1)
        snap("03b-after-pick-list")
        if !picked { note("no List button found") }
    }

    func test04_groceryListCreate() {
        app.launch()
        dismissTour()
        if !app.buttons["Add task"].exists { openCard("Errands") }
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 0.8)
        keyboardTipAway()
        let field = app.textFields["Add task"]
        field.typeText("Groceries")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        app.buttons["List"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        field.typeText("\n")
        Thread.sleep(forTimeInterval: 1.5)
        snap("04a-groceries-list-created")
    }

    func test05_groceryItems() {
        app.launch()
        dismissTour()
        openCard("Errands")
        snap("05a-errands-reopened")
        tapButton("Add item to Groceries")
        Thread.sleep(forTimeInterval: 0.8)
        let addItem = app.textFields["Add item"]
        keyboardTipAway()
        typeLines(["Milk", "Eggs", "Bread", "Bananas", "Chicken", "Rice", "Coffee", "Spinach"], into: addItem)
        snap("05b-eight-items-typed")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 0.8)
        snap("05c-keyboard-down")
    }

    func test06_shopAndLookForUntick() {
        app.launch()
        dismissTour()
        openCard("Errands")
        for item in ["Milk", "Eggs", "Bread", "Bananas", "Coffee"] {
            let b = app.buttons["Complete \(item)"].firstMatch
            if b.waitForExistence(timeout: 2) { b.tap(); Thread.sleep(forTimeInterval: 0.6) }
            else { note("no Complete \(item)") }
        }
        snap("06a-five-checked")
        tapButton("Close Errands")
        Thread.sleep(forTimeInterval: 1)
        snap("06b-card-closed-whats-left")
        openCard("Errands")
        snap("06c-reopened")
        // Goal 2 exploring: hold the list's name, as in Notes
        app.staticTexts["Groceries"].firstMatch.press(forDuration: 1.2)
        Thread.sleep(forTimeInterval: 1)
        snap("06d-hold-groceries")
    }

    func test07_untickForNextWeek() {
        app.launch()
        dismissTour()
        openCard("Errands")
        // First look at what's coming next week as things stand
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        snap("07a-next-week-as-is")
        let errNext = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Errands'")).firstMatch
        if errNext.exists && errNext.isHittable { errNext.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("07b-next-week-errands")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1.2)
        if !app.buttons["Task options: List, Carry Over"].exists { openCard("Errands") }
        // The icons at the end of the list
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("07c-list-options")
        tapButton("Repeating")
        Thread.sleep(forTimeInterval: 1)
        snap("07d-picked-repeating")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("07e-after-done")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        let errNext2 = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Errands'")).firstMatch
        if errNext2.exists && errNext2.isHittable { errNext2.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("07f-next-week-after-repeating")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1.2)
        snap("07g-back-this-week")
    }

    func hintText() -> String {
        let hints = app.staticTexts.allElementsBoundByIndex.map { $0.label }.filter {
            $0.contains("week") || $0.contains("check") || $0.contains("month") || $0.contains("Comes") || $0.contains("Moves") || $0.contains("Stays")
        }
        return hints.joined(separator: " | ")
    }

    func test08_repeatingTapAgainAndHelp() {
        app.launch()
        dismissTour()
        openCard("Errands")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        note("hint start: \(hintText())")
        var found = false
        for i in 1...4 {
            tapButton("Repeating")
            Thread.sleep(forTimeInterval: 0.8)
            let h = hintText()
            note("hint after Repeating tap \(i): \(h)")
            snap("08a-repeating-tap-\(i)")
            if h.lowercased().contains("uncheck") || h.lowercased().contains("cleared") || h.lowercased().contains("reset") { found = true; break }
        }
        note("found unticking mode: \(found)")
        if !found {
            // put it back to plain weekly Repeating if cycling moved it elsewhere
            for _ in 1...4 {
                if hintText().contains("Comes back every week") { break }
                tapButton("Repeating"); Thread.sleep(forTimeInterval: 0.8)
            }
        }
        note("hint final: \(hintText())")
        snap("08b-options-final")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 0.8)
        // Stuck: look for Help
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        snap("08c-settings")
    }

    func allTexts() -> [String] {
        labels("StaticText") + labels("Button").map { "[btn] " + $0 }
    }

    func test09_findHelp() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        for i in 1...6 {
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.6)
            snap("09a-settings-scroll-\(i)")
        }
        var opened = false
        for label in ["Help", "How Tasquel Works", "Help & Tips", "Tips"] {
            let b = app.buttons[label].firstMatch
            if b.exists && b.isHittable { b.tap(); opened = true; note("opened help via \(label)"); break }
            let t = app.staticTexts[label].firstMatch
            if t.exists && t.isHittable { t.tap(); opened = true; note("opened help via text \(label)"); break }
        }
        Thread.sleep(forTimeInterval: 1.2)
        snap("09b-help")
        if opened {
            var seen = Set<String>()
            for i in 1...10 {
                for t in allTexts() where !seen.contains(t) { seen.insert(t); note("HELP: \(t)") }
                app.swipeUp(); Thread.sleep(forTimeInterval: 0.5)
                if i == 3 { snap("09c-help-3") }
            }
        }
    }

    func openHelp() -> Bool {
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        for _ in 1...4 {
            let b = app.buttons["How to Use Tasquel"].firstMatch
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 1.2); return true }
            app.swipeUp(); Thread.sleep(forTimeInterval: 0.6)
        }
        note("Help not reached")
        return false
    }

    func dumpScrolling(_ prefix: String, swipes: Int = 12) {
        var seen = Set<String>()
        for i in 0..<swipes {
            for t in allTexts() where !seen.contains(t) { seen.insert(t); note("\(prefix): \(t)") }
            if i % 3 == 0 { snap("\(prefix)-\(i)") }
            app.swipeUp(); Thread.sleep(forTimeInterval: 0.5)
        }
    }

    func test10_readHelp() {
        app.launch()
        dismissTour()
        if openHelp() {
            snap("10a-help-top")
            dumpScrolling("10b-help")
        }
    }

    func test11_helpTypesModes() {
        app.launch()
        dismissTour()
        if openHelp() {
            for tab in ["Types", "Modes", "Tasks"] {
                tapButton(tab)
                Thread.sleep(forTimeInterval: 1)
                snap("11-help-\(tab)")
                var seen = Set<String>()
                for _ in 0..<5 {
                    for t in app.staticTexts.allElementsBoundByIndex.map({ $0.label }) where !seen.contains(t) && t.count > 25 { seen.insert(t); note("\(tab): \(t)") }
                    app.swipeUp(); Thread.sleep(forTimeInterval: 0.5)
                }
                app.swipeDown(); app.swipeDown(); app.swipeDown(); app.swipeDown()
            }
        }
    }

    /// Labels of one element type, from a single snapshot of the tree (safe while the UI animates).
    func labels(_ type: String) -> [String] {
        let d = app.debugDescription
        var out: [String] = []
        for line in d.components(separatedBy: "\n") {
            let t = line.trimmingCharacters(in: .whitespaces)
            guard t.hasPrefix(type + ",") else { continue }
            if let r = t.range(of: "label: '") {
                let rest = t[r.upperBound...]
                if let end = rest.range(of: "'", options: .backwards) { out.append(String(rest[..<end.lowerBound])) }
            }
        }
        return out
    }

    func groceryState() -> String {
        labels("Button").filter { $0.hasPrefix("Complete ") || $0.hasPrefix("Mark ") || $0.hasPrefix("Uncheck") }.joined(separator: ", ")
    }

    func openErrandsHere() {
        let e = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Errands'")).firstMatch
        if e.exists && e.isHittable { e.tap(); Thread.sleep(forTimeInterval: 1.2) }
    }

    func test12_untickNextWeek() {
        app.launch()
        dismissTour()
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        openErrandsHere()
        note("next week start: \(groceryState())")
        snap("12a-next-week-groceries")
        // Try 3: the list's own circle, twice
        tapButton("Complete Groceries")
        Thread.sleep(forTimeInterval: 1.2)
        note("after list circle tap 1: \(groceryState())")
        snap("12b-list-circle-1")
        let again = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Groceries' AND (label BEGINSWITH 'Mark' OR label BEGINSWITH 'Uncheck' OR label BEGINSWITH 'Complete')")).firstMatch
        if again.exists { note("list circle now: \(again.label)"); again.tap() }
        Thread.sleep(forTimeInterval: 1.2)
        note("after list circle tap 2: \(groceryState())")
        snap("12c-list-circle-2")
        // Then untick whatever is still ticked, one by one
        for item in ["Milk", "Eggs", "Bread", "Bananas", "Coffee", "Chicken", "Rice", "Spinach"] {
            let b = app.buttons["Mark \(item) incomplete"].firstMatch
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.6) }
        }
        Thread.sleep(forTimeInterval: 1)
        note("after manual untick: \(groceryState())")
        snap("12d-next-week-all-unticked")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1.2)
        openErrandsHere()
        note("this week now: \(groceryState())")
        snap("12e-this-week-after")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        openErrandsHere()
        note("next week again: \(groceryState())")
        snap("12f-next-week-again")
        tapButton("This Week")
    }

    func cardTexts() -> String {
        labels("StaticText").filter { $0.count > 2 }.joined(separator: " | ")
    }

    func test13_workAndHome() {
        app.launch()
        dismissTour()
        openCard("Work")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 0.8)
        keyboardTipAway()
        let field = app.textFields["Add task"]
        typeLines(["Order printer toner", "Send monthly expense report", "Book conference room Friday"], into: field)
        Thread.sleep(forTimeInterval: 1)
        snap("13a-work-three-typed")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        note("work: \(cardTexts())")
        snap("13b-work-done")
        tapButton("Close Work")
        Thread.sleep(forTimeInterval: 1)
        // No Home card: the tour said Edit at the bottom adds categories
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1.2)
        snap("13c-edit-mode")
        var added = false
        for label in ["Add Category", "New Category", "Add category", "Add Card", "New Card"] {
            let b = app.buttons[label].firstMatch
            if b.exists && b.isHittable { b.tap(); added = true; note("tapped \(label)"); break }
        }
        Thread.sleep(forTimeInterval: 1.2)
        snap("13d-after-add-category")
        note("added: \(added)")
    }

    func test14_homeCategory() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1.2)
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1.2)
        app.swipeUp()
        Thread.sleep(forTimeInterval: 0.8)
        snap("14a-saved-categories-scrolled")
        note("sheet: \(allTexts().joined(separator: " | "))")
        let home = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Home'")).firstMatch
        if home.exists && home.isHittable {
            note("saved Home found"); home.tap()
        } else {
            app.swipeDown()
            Thread.sleep(forTimeInterval: 0.6)
            tapButton("Create New Category")
            Thread.sleep(forTimeInterval: 1.2)
            snap("14b-create-new")
            note("create: \(allTexts().joined(separator: " | "))")
            let tf = app.textFields.firstMatch
            if tf.exists {
                if !tf.hasFocus { tf.tap() }
                keyboardTipAway()
                tf.typeText("Home")
                Thread.sleep(forTimeInterval: 0.8)
                snap("14c-typed-home")
            }
        }
    }

    func test15_homeCreateAndTasks() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1.2)
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1.2)
        tapButton("Create New Category")
        Thread.sleep(forTimeInterval: 1.2)
        let tf = app.textFields.firstMatch
        if !tf.hasFocus { tf.tap() }
        keyboardTipAway()
        tf.typeText("Home")
        Thread.sleep(forTimeInterval: 0.5)
        // the blue Add Category in the sheet (the last one with that label)
        let adds = app.buttons.matching(identifier: "Add Category").allElementsBoundByIndex.filter { $0.isHittable }
        note("hittable Add Category buttons: \(adds.count)")
        adds.last?.tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("15a-home-added-sheet")
        let done = app.buttons.matching(NSPredicate(format: "label == 'Done' AND identifier == 'checkmark'")).firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1)
        tapButton("Done Editing")
        Thread.sleep(forTimeInterval: 1)
        snap("15b-main-with-home")
        openCard("Home")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 0.8)
        keyboardTipAway()
        typeLines(["Fix leaky faucet", "Change smoke detector batteries", "Clean out the fridge"], into: app.textFields["Add task"])
        Thread.sleep(forTimeInterval: 1)
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        note("home: \(cardTexts())")
        snap("15c-home-three")
    }

    func createCategory(_ name: String) {
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1.2)
        tapButton("Add Category")
        Thread.sleep(forTimeInterval: 1.2)
        tapButton("Create New Category")
        Thread.sleep(forTimeInterval: 1.2)
        let tf = app.textFields.firstMatch
        if !tf.hasFocus { tf.tap() }
        keyboardTipAway()
        tf.typeText(name)
        Thread.sleep(forTimeInterval: 0.5)
        app.buttons.matching(identifier: "Add Category").allElementsBoundByIndex.filter { $0.isHittable }.last?.tap()
        Thread.sleep(forTimeInterval: 1.2)
        let done = app.buttons.matching(NSPredicate(format: "label == 'Done' AND identifier == 'checkmark'")).firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1)
        let de = app.buttons["Done Editing"]
        if de.exists && de.isHittable { de.tap(); Thread.sleep(forTimeInterval: 0.8) }
    }

    func test16_waterBill() {
        app.launch()
        dismissTour()
        createCategory("Bills")
        snap("16a-bills-card")
        openCard("Bills")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 0.8)
        keyboardTipAway()
        app.textFields["Add task"].typeText("Water bill due the 28th\n")
        Thread.sleep(forTimeInterval: 0.6)
        snap("16b-water-bill-entered")
        Thread.sleep(forTimeInterval: 2)
        note("bills: \(cardTexts())")
        note("bills btns: \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty }.joined(separator: " | "))")
        snap("16c-water-bill-after-2s")
    }

    func test17_waterBillSetDateAndReminder() {
        app.launch()
        dismissTour()
        openCard("Bills")
        snap("17a-bills-reopened")
        let set = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Set date to'")).firstMatch
        if set.waitForExistence(timeout: 2) { note("offer still there: \(set.label)"); set.tap() } else { note("offer gone after relaunch") }
        Thread.sleep(forTimeInterval: 1.2)
        note("bills: \(cardTexts())")
        note("bills btns: \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("Water") || $0.contains("options") || $0.contains("date") }.joined(separator: " | "))")
        snap("17b-date-set")
        tapButton("Close Bills")
        Thread.sleep(forTimeInterval: 1)
        snap("17c-bills-closed")
        // A reminder, since I pay late
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        let sw = app.switches.matching(NSPredicate(format: "label CONTAINS 'Expiration Reminders'")).firstMatch
        if sw.exists {
            note("reminder switch value before: \(String(describing: sw.value))")
            if (sw.value as? String) != "1" { sw.switches.firstMatch.exists ? sw.switches.firstMatch.tap() : sw.tap() }
            allowSystemAlert()
            Thread.sleep(forTimeInterval: 1)
            note("reminder switch value after: \(String(describing: sw.value))")
        } else { note("no reminders switch") }
        snap("17d-reminders-on")
        let done = app.buttons.matching(NSPredicate(format: "label == 'Done'")).firstMatch
        if done.exists && done.isHittable { done.tap() }
    }

    func test18_packingList() {
        app.launch()
        dismissTour()
        for _ in 1...3 { tapButton("Next week"); Thread.sleep(forTimeInterval: 1.0) }
        note("week: \(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Week of'")).firstMatch.label)")
        snap("18a-week-of-dec28")
        openCard("Home")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 0.8)
        keyboardTipAway()
        let field = app.textFields["Add task"]
        field.typeText("Packing for trip")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'New task options'")).firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        tapButton("List")
        Thread.sleep(forTimeInterval: 0.6)
        snap("18b-packing-options")
        note("options hint: \(hintText())")
        // the popover's Add Task button
        let addInPopover = app.buttons.matching(NSPredicate(format: "label == 'Add Task' OR label == 'Add List'")).allElementsBoundByIndex.filter { $0.isHittable }
        note("popover add buttons: \(addInPopover.map { $0.label })")
        if let b = addInPopover.last { b.tap() } else { field.typeText("\n") }
        Thread.sleep(forTimeInterval: 1.2)
        snap("18c-packing-created")
        let addItem = app.textFields["Add item"]
        if !addItem.exists { tapButton("Add item to Packing for trip"); Thread.sleep(forTimeInterval: 0.8) }
        if app.textFields["Add item"].exists {
            typeLines(["Passport", "Charger", "Sunscreen", "Swimsuit"], into: app.textFields["Add item"])
        } else { note("no Add item field") }
        Thread.sleep(forTimeInterval: 0.8)
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        note("home dec28: \(cardTexts())")
        snap("18d-packing-items")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1.2)
        snap("18e-back-this-week")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        snap("18f-week-dec14-home")
        note("dec14 cards: \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.hasPrefix("Open ") }.joined(separator: " | "))")
        tapButton("This Week")
    }

    func pasteInto(_ field: XCUIElement) {
        field.press(forDuration: 1.2)
        Thread.sleep(forTimeInterval: 0.8)
        let paste = app.menuItems["Paste"].firstMatch
        if paste.waitForExistence(timeout: 2) { paste.tap() }
        else if app.buttons["Paste"].firstMatch.exists { app.buttons["Paste"].firstMatch.tap() }
        else { note("no Paste in menu"); snap("paste-menu-missing") }
        allowSystemAlert("Allow Paste")
        Thread.sleep(forTimeInterval: 1.5)
    }

    func test19_pasteFromNotes() {
        UIPasteboard.general.string = "Call the landlord\nReturn library books\nBook haircut"
        app.launch()
        dismissTour()
        if !app.buttons["Close Home"].exists { openCard("Home") }
        note("home field: \(app.textFields.allElementsBoundByIndex.map { $0.label + "/" + ($0.placeholderValue ?? "") }.joined(separator: ", "))")
        note("home btns: \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("Add") || $0.contains("options") }.joined(separator: " | "))")
        snap("19a-home-before-paste")
        tapButton("Add task")
        Thread.sleep(forTimeInterval: 0.8)
        keyboardTipAway()
        let field = app.textFields["Add task"]
        note("field label now: \(field.label) placeholder: \(field.placeholderValue ?? "")")
        pasteInto(field)
        snap("19b-after-paste")
        Thread.sleep(forTimeInterval: 2)
        note("home after paste: \(cardTexts())")
        snap("19c-after-paste-2s")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("19d-home-final")
    }

    func swipeLeftOn(_ el: XCUIElement) {
        let start = el.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5))
        let end = el.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: end)
        Thread.sleep(forTimeInterval: 0.8)
    }

    func deleteButtons() -> [String] {
        app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.lowercased().contains("delete") || $0.lowercased().contains("trash") || $0.lowercased().contains("remove") }
    }

    func test20_recipeAndRemoveTwo() {
        app.launch()
        dismissTour()
        if !app.buttons["Close Errands"].exists { openCard("Errands") }
        tapButton("Add item to Groceries")
        Thread.sleep(forTimeInterval: 0.8)
        keyboardTipAway()
        app.textFields["Add item"].typeText("Lasagna recipe https://www.example.com/recipes/lasagna\n")
        Thread.sleep(forTimeInterval: 3)
        snap("20a-recipe-added")
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        note("errands: \(cardTexts())")
        note("errands btns: \(app.buttons.allElementsBoundByIndex.map { $0.label }.filter { $0.contains("Lasagna") || $0.contains("link") || $0.contains("Link") }.joined(separator: " | "))")
        snap("20b-recipe-in-list")
        // Later in the day I bought chicken too
        tapButton("Complete Chicken")
        Thread.sleep(forTimeInterval: 1.2)
        note("after chicken: \(groceryState())")
        // Goal 8: two items I don't need: Rice and Spinach
        let t0 = Date()
        for item in ["Rice", "Spinach"] {
            let row = app.staticTexts[item].firstMatch
            swipeLeftOn(row)
            note("after swipe on \(item): delete-ish buttons: \(deleteButtons())")
            snap("20c-swiped-\(item)")
            let del = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'delete' AND label CONTAINS %@", item)).firstMatch
            if del.exists && del.isHittable { del.tap() }
            else if let any = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'delete'")).allElementsBoundByIndex.first(where: { $0.isHittable }) { note("tapping \(any.label)"); any.tap() }
            Thread.sleep(forTimeInterval: 1)
            snap("20d-deleted-\(item)")
        }
        note("two deletes took \(Int(Date().timeIntervalSince(t0)))s incl. snaps")
        note("after deletes: \(groceryState()) | \(cardTexts())")
        snap("20e-after-two-deletes")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        openErrandsHere()
        note("next week groceries: \(groceryState()) | \(cardTexts())")
        snap("20f-next-week-groceries")
        tapButton("This Week")
    }

    func test21_removeTwo() {
        app.launch()
        dismissTour()
        if !app.buttons["Close Errands"].exists { openCard("Errands") }
        note("start: \(groceryState())")
        snap("21a-start")
        for item in ["Rice", "Spinach"] {
            let row = app.staticTexts[item].firstMatch
            guard row.exists else { note("\(item) already gone"); continue }
            swipeLeftOn(row)
            snap("21b-swiped-\(item)")
            let del = app.buttons["Delete"].firstMatch
            if del.waitForExistence(timeout: 2) {
                let f = del.frame
                note("Delete frame \(f)")
                app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)).tap()
            } else { note("no Delete after swipe on \(item)") }
            Thread.sleep(forTimeInterval: 1)
            note("after deleting \(item): \(groceryState()) | \(cardTexts())")
            snap("21c-deleted-\(item)")
        }
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        openErrandsHere()
        note("next week groceries: \(groceryState()) | \(cardTexts())")
        snap("21d-next-week-groceries")
        tapButton("This Week")
    }

    func test22_checkAfterDeletes() {
        app.launch()
        dismissTour()
        if !app.buttons["Close Errands"].exists { openCard("Errands") }
        note("this week: \(groceryState())")
        snap("22a-this-week-groceries")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        openErrandsHere()
        note("next week groceries: \(groceryState()) | \(cardTexts())")
        snap("22b-next-week-groceries")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Close all cards")
        Thread.sleep(forTimeInterval: 1)
        snap("22c-day-one-end")
    }

    func test23_wedDoneSomeAndDropDown() {
        app.launch()
        dismissTour()
        openCard("Work")
        tapButton("Complete Order printer toner")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Close Work")
        Thread.sleep(forTimeInterval: 1)
        openCard("Home")
        tapButton("Complete Call the landlord")
        Thread.sleep(forTimeInterval: 1)
        tapButton("Close Home")
        Thread.sleep(forTimeInterval: 1)
        snap("23a-wed-two-done")
        // What's due? The days under the week name
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.5)
        note("dropdown: \(allTexts().joined(separator: " | "))")
        snap("23b-week-dropdown")
        let later = app.buttons["Later"].firstMatch
        if later.exists && later.isHittable { later.tap(); Thread.sleep(forTimeInterval: 1); note("later: \(cardTexts())"); snap("23c-dropdown-later") }
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    func test24_monday() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 2)
        snap("24a-monday-open")
        note("monday open: \(allTexts().joined(separator: " | "))")
    }

    func test25_mondayLook() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 2)
        for tab in ["Done", "Carried Over"] {
            let b = app.buttons[tab].firstMatch
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 1); note("rollup \(tab): \(cardTexts())"); snap("25a-rollup-\(tab.replacingOccurrences(of: " ", with: ""))") }
            else { note("no tab \(tab) (roll-up shown only once?)") }
        }
        let close = app.buttons.matching(NSPredicate(format: "label == 'Done' AND identifier == 'checkmark'")).firstMatch
        if close.exists && close.isHittable { close.tap() } else { tapButton("Close") }
        Thread.sleep(forTimeInterval: 1)
        snap("25b-monday-cards")
        openCard("Errands")
        note("errands monday: \(groceryState()) | \(cardTexts())")
        snap("25c-monday-errands")
        tapButton("Close Errands")
        Thread.sleep(forTimeInterval: 0.8)
        openCard("Work")
        note("work monday: \(cardTexts())")
        snap("25d-monday-work")
        tapButton("Close Work")
        Thread.sleep(forTimeInterval: 0.8)
        openCard("Home")
        note("home monday: \(cardTexts())")
        snap("25e-monday-home")
        app.swipeUp()
        Thread.sleep(forTimeInterval: 0.6)
        tapButton("Close Home")
        Thread.sleep(forTimeInterval: 0.8)
        openCard("Bills")
        note("bills monday: \(cardTexts())")
        snap("25f-monday-bills")
    }

    func test26_mondayShopAgain() {
        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 1.5)
        if !app.buttons["Close Errands"].exists { openCard("Errands") }
        for item in ["Milk", "Eggs", "Bread", "Coffee"] {
            let b = app.buttons["Complete \(item)"].firstMatch
            if b.waitForExistence(timeout: 2) { b.tap(); Thread.sleep(forTimeInterval: 0.6) }
        }
        Thread.sleep(forTimeInterval: 1)
        note("monday after shop: \(groceryState())")
        snap("26a-monday-shopped")
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        openErrandsHere()
        note("dec21 groceries: \(groceryState())")
        snap("26b-dec21-groceries")
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1)
    }

    func test27_tuesdayDec29() {
        launch(on: "2026-12-29")
        Thread.sleep(forTimeInterval: 2)
        note("tue open: \(allTexts().joined(separator: " | "))")
        snap("27a-tue-open")
        for tab in ["Done", "Carried Over", "Left Behind"] {
            let b = app.buttons[tab].firstMatch
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 1); note("rollup \(tab): \(cardTexts())"); snap("27b-rollup-\(tab.replacingOccurrences(of: " ", with: ""))") }
        }
        let close = app.buttons.matching(NSPredicate(format: "label == 'Done' AND identifier == 'checkmark'")).firstMatch
        if close.exists && close.isHittable { close.tap() }
        Thread.sleep(forTimeInterval: 1)
        note("cards: \(labels("Button").filter { $0.hasPrefix("Open ") }.joined(separator: " | "))")
        note("cards text: \(cardTexts())")
        snap("27c-tue-cards")
        openCard("Bills")
        note("bills: \(cardTexts())")
        note("bills btns: \(labels("Button").filter { $0.contains("Water") || $0.contains("options") }.joined(separator: " | "))")
        snap("27d-tue-bills")
        tapButton("Close Bills")
        Thread.sleep(forTimeInterval: 0.8)
        openCard("Home")
        note("home: \(cardTexts())")
        snap("27e-tue-home-packing")
        app.swipeDown()
        Thread.sleep(forTimeInterval: 0.5)
    }

    func closeRollUpIfShown() {
        let c = app.buttons.matching(NSPredicate(format: "label == 'Close' AND identifier == 'checkmark'")).firstMatch
        if c.waitForExistence(timeout: 1.5) && c.isHittable { note("roll-up was showing; closing"); c.tap(); Thread.sleep(forTimeInterval: 1) }
    }

    func test28_tuesdayBillsAndPacking() {
        launch(on: "2026-12-29")
        Thread.sleep(forTimeInterval: 1.5)
        closeRollUpIfShown()
        snap("28a-tue-cards")
        note("cards text: \(cardTexts())")
        openCard("Bills")
        note("bills: \(cardTexts())")
        note("bills btns: \(labels("Button").filter { $0.contains("Water") || $0.contains("options") }.joined(separator: " | "))")
        snap("28b-tue-bills")
        tapButton("Close Bills")
        Thread.sleep(forTimeInterval: 0.8)
        openCard("Home")
        note("home: \(cardTexts())")
        snap("28c-tue-home-packing")
        app.swipeDown()
        Thread.sleep(forTimeInterval: 0.5)
        // What's due: the days under the week name
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.5)
        note("dropdown dates: \(cardTexts())")
        snap("28d-tue-dropdown-dates")
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    func test29_tuesdayCheckRepeatThenLater() {
        launch(on: "2026-12-29")
        Thread.sleep(forTimeInterval: 1.5)
        closeRollUpIfShown()
        openCard("Bills")
        // Is it still every month? Tap its date
        tapButton("Change date of Water bill")
        Thread.sleep(forTimeInterval: 1.5)
        note("date sheet: \(allTexts().joined(separator: " | "))")
        snap("29a-water-bill-date")
        app.swipeUp()
        Thread.sleep(forTimeInterval: 0.6)
        snap("29b-water-bill-date-scrolled")
        note("date sheet scrolled: \(cardTexts())")
    }

    func dropDownTab(_ tab: String, _ shot: String) {
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.5)
        let b = app.buttons[tab].firstMatch
        if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 1) }
        note("dropdown \(tab) [\(shot)]: \(cardTexts())")
        snap(shot)
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    func test30_tuesdayPayAndJanuary() {
        launch(on: "2026-12-29")
        Thread.sleep(forTimeInterval: 1.5)
        closeRollUpIfShown()
        dropDownTab("Later", "30a-later-before-paying")
        openCard("Bills")
        tapButton("Complete Water bill")
        Thread.sleep(forTimeInterval: 1.5)
        note("bills after pay: \(cardTexts())")
        note("bills btns after pay: \(labels("Button").filter { $0.contains("Water") || $0.contains("options") }.joined(separator: " | "))")
        snap("30b-water-bill-paid")
        dropDownTab("Later", "30c-later-after-paying")
        for i in 1...4 {
            tapButton("Next week")
            Thread.sleep(forTimeInterval: 1.2)
            let wk = labels("StaticText").first { $0.hasPrefix("Week of") } ?? "?"
            let bills = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Bills'")).firstMatch
            if bills.exists && bills.isHittable { bills.tap(); Thread.sleep(forTimeInterval: 1.2) }
            note("\(wk) bills: \(cardTexts()) || \(labels("Button").filter { $0.contains("Water") || $0.contains("Bills") }.joined(separator: " | "))")
            snap("30d-ahead-\(i)")
        }
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1.2)
        note("back this week: \(cardTexts())")
        snap("30e-back-this-week")
    }

    func test31_lastDayLook() {
        launch(on: "2026-12-29")
        Thread.sleep(forTimeInterval: 1.5)
        closeRollUpIfShown()
        tapButton("Close all cards")
        Thread.sleep(forTimeInterval: 1)
        snap("31a-last-day-cards")
        openCard("Errands")
        note("dec29 groceries: \(groceryState())")
        snap("31b-last-day-groceries")
    }

    func test32_lookBackGroceries() {
        launch(on: "2026-12-29")
        Thread.sleep(forTimeInterval: 1.5)
        closeRollUpIfShown()
        if !app.buttons["Close Errands"].exists { openCard("Errands") }
        note("dec28 week: \(groceryState())")
        for i in 1...2 {
            tapButton("Previous week")
            Thread.sleep(forTimeInterval: 1.2)
            openErrandsHere()
            let wk = labels("StaticText").first { $0.hasPrefix("Week of") } ?? "?"
            note("\(wk): \(groceryState())")
            snap("32-back-\(i)")
        }
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1)
        let wide = app.buttons["Close all cards"].firstMatch
        if wide.exists { app.swipeDown(); Thread.sleep(forTimeInterval: 0.5); if wide.isHittable { wide.tap() } }
        Thread.sleep(forTimeInterval: 1)
        snap("32-last-day-cards")
    }
}
