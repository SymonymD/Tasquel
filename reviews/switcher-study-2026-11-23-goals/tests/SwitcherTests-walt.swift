import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-walt-goals2"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    /// The launch arguments, with the app's clock on `day` (yyyy-MM-dd).
    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-demoToday", day]
            + (bigText ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"] : [])
    }

    /// From goal 4 on, Walt's phone has Text Size turned all the way up (iPhone Settings, stood in for by a launch argument).
    static var bigText = true

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = Self.arguments(on: "2026-12-02")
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

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
    }

    /// Walt reads every page of the tour, then looks at the main screen.
    func test01_tour() {
        app.launch()
        for i in 1...6 {
            snap("01-tour-page-\(i)")
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 2) && next.isHittable {
                next.tap()
                continue
            }
            // last page may have another button
            let labels = app.buttons.allElementsBoundByIndex.map { $0.label }
            print("WALT: buttons on tour page \(i): \(labels)")
            break
        }
        snap("01-tour-last")
        // Tap whatever ends the tour
        for name in ["Get Started", "Done", "Start", "Let's Go", "Continue"] {
            let b = app.buttons[name]
            if b.exists && b.isHittable { b.tap(); break }
        }
        snap("01-main-after-tour")
    }

    /// The tour restarts if it wasn't finished: page through it (already read in test01) and tap Let's Go!.
    func finishTour() {
        for _ in 0..<6 {
            let go = app.buttons["Let's Go!"]
            if go.exists && go.isHittable { go.tap(); return }
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 2) && next.isHittable { next.tap() } else { return }
        }
    }

    func buttonLabels() -> [String] {
        app.buttons.allElementsBoundByIndex.filter { $0.exists && $0.isHittable }.map { $0.label }
    }

    /// First minute looking, then goal 1: where do health things go?
    func test02_lookAround() {
        app.launch()
        finishTour()
        snap("02a-main-first-look")
        // Fitness looks closest to walking and PT. Open it.
        app.buttons["Open Fitness, no tasks yet"].tap()
        snap("02b-fitness-open")
        print("WALT: fitness open buttons: \(buttonLabels())")
        print("WALT: textfields: \(app.textFields.allElementsBoundByIndex.map { $0.placeholderValue ?? $0.label })")
    }


    func dumpFields(_ tag: String) {
        // Read from the tree text: iterating live elements fails when the screen changes mid-query.
        let lines = app.debugDescription.split(separator: "\n").filter { $0.contains("TextField") || $0.contains("TextView") }
        for l in lines { print("WALT: \(tag) field: \(l.trimmingCharacters(in: .whitespaces))") }
    }

    /// Goal 1: the tour said "Tap Edit at the bottom to add or delete categories." Pills and water aren't Fitness.
    func test03_editCategories() {
        app.launch()
        finishTour()
        snap("03a-start")
        app.buttons["Edit"].tap()
        snap("03b-edit-mode")
        dumpFields("edit")
    }

    /// Goal 1: add a "Health" category for the doctor's routine.
    func test04_addHealth() {
        app.launch()
        finishTour()
        app.buttons["Edit"].tap()
        app.buttons["Add Category"].tap()
        snap("04a-add-category-sheet")
        app.buttons["Create New Category"].tap()
        snap("04a2-create-new")
        dumpFields("addcat")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 3) {
            field.tap()
            field.typeText("Health")
            snap("04b-typed-health")
            let cont = app.buttons["Continue"]
            if cont.exists && cont.isHittable { cont.tap() }
            // A heart icon would suit it: tap the folder icon
            app.buttons["Icon: Folder"].tap()
            snap("04c-icon-picker")
            dumpFields("icons")
            let heart = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'heart'")).firstMatch
            if heart.waitForExistence(timeout: 2) {
                print("WALT: heart icon: \(heart.label)")
                heart.tap()
                snap("04d-heart-picked")
            }
            let addInSheet = app.buttons.matching(NSPredicate(format: "label == 'Add Category'")).allElementsBoundByIndex.first { $0.frame.minY < 600 }
            addInSheet?.tap()
            snap("04e-category-added")
            dumpFields("added")
            let done = app.buttons["Done"]
            if done.exists && done.isHittable { done.tap() }
            snap("04f-sheet-closed")
            let doneEditing = app.buttons["Done Editing"]
            if doneEditing.waitForExistence(timeout: 2) && doneEditing.isHittable { doneEditing.tap() }
            snap("04g-main-with-health")
            dumpFields("main")
        }
    }

    func tapIfThere(_ label: String) {
        let b = app.buttons[label]
        if b.exists && b.isHittable { b.tap() }
    }

    /// Goal 2 start: open Health and tap Add Task.
    func test05_openHealth() {
        app.launch()
        finishTour()
        snap("05a-start")
        tapIfThere("Done Editing")
        app.buttons["Open Health, no tasks yet"].tap()
        snap("05b-health-open")
        app.buttons["Add task"].tap()
        snap("05c-add-task")
        dumpFields("addtask")
    }

    /// The Add Task row is a button until tapped, then a text field.
    func addTaskField() -> XCUIElement {
        let field = app.textFields["Add task"]
        if field.exists && field.isHittable { field.tap(); return field }
        let b = app.buttons["Add task"]
        if b.waitForExistence(timeout: 2) { b.tap() }
        _ = field.waitForExistence(timeout: 3)
        return field
    }

    func openHealth() {
        tapIfThere("Done Editing")
        let closed = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open Health'")).firstMatch
        if closed.waitForExistence(timeout: 2) && closed.isHittable { closed.tap() }
        Thread.sleep(forTimeInterval: 0.8)
    }

    /// Goal 2, phrase 1: "walk 30 minutes every day".
    func test06_phrase1() {
        app.launch()
        finishTour()
        openHealth()
        let field = addTaskField()
        field.typeText("walk 30 minutes every day")
        snap("06a-walk-typed")
        dumpFields("typed")
        let sparkle = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'sparkle' OR label CONTAINS[c] 'smart' OR identifier CONTAINS[c] 'sparkles'")).firstMatch
        if sparkle.waitForExistence(timeout: 2) {
            print("WALT: sparkle button: \(sparkle.label) / \(sparkle.identifier)")
            sparkle.tap()
            Thread.sleep(forTimeInterval: 3)
            snap("06b-walk-sparkled")
            dumpFields("sparkled")
        }
    }

    /// Types a phrase in Add Task, taps the sparkles (as the tour said), and records what it made.
    func smartAdd(_ phrase: String, _ tag: String) {
        let field = addTaskField()
        field.typeText(phrase)
        snap("\(tag)-typed")
        let sparkle = app.buttons["Smart Add"]
        if sparkle.waitForExistence(timeout: 2) && sparkle.isHittable {
            sparkle.tap()
            Thread.sleep(forTimeInterval: 3)
        } else {
            print("WALT: no Smart Add for \(phrase)")
            field.typeText("\n")
        }
        snap("\(tag)-result")
        dumpFields(tag)
        let save = app.buttons["Save Goal"]
        if save.exists && save.isHittable {
            save.tap()
            snap("\(tag)-saved")
        }
    }

    /// Goal 2, phrases 2-4, after saving the walk goal.
    func test07_phrases234() {
        app.launch()
        finishTour()
        openHealth()
        snap("07a-health-after-relaunch")
        dumpFields("relaunch")
        if !app.otherElements["Water progress"].exists {
            smartAdd("8 glasses of water a day", "07b-water")
        }
        smartAdd("blood pressure pills morning and night", "07c-pills")
        smartAdd("PT exercises 3 times a week", "07d-pt")
        let done = app.buttons["Done"]
        if done.exists && done.isHittable { done.tap() }
        snap("07e-health-all-four")
    }

    /// Goal 3: walked 20 + 15. The walk row has "+30" and a "+" for typing an amount.
    func test08_walkAmounts() {
        app.launch()
        finishTour()
        openHealth()
        snap("08a-health")
        let typeAmount = app.buttons.matching(NSPredicate(format: "label == 'Type an amount'")).element(boundBy: 0)
        if !typeAmount.isHittable { app.swipeDown() }
        typeAmount.tap()
        snap("08b-walk-type-amount")
        dumpFields("amount")
    }

    func nth(_ label: String, _ i: Int) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@", label)).element(boundBy: i)
    }

    func progress(_ tag: String) {
        for name in ["Walk", "Water", "Blood pressure pills", "PT exercises"] {
            let e = app.otherElements["\(name) progress"]
            print("WALT: \(tag) \(name): \(e.exists ? ((e.value as? String) ?? "?") : "missing")")
        }
    }

    /// Scrolls with short vertical drags until the element sits clear of the header and the floating bottom bar.
    func reveal(_ e: XCUIElement) {
        for _ in 0..<8 {
            guard e.exists else { return }
            let f = e.frame
            if f.minY > 160 && f.maxY < 740 { return }
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
            let dy: CGFloat = f.maxY >= 740 ? -0.25 : 0.25
            from.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55 + dy)))
            Thread.sleep(forTimeInterval: 0.5)
        }
    }

    func backToWeek(_ title: String = "Week of Nov 30") {
        if !app.staticTexts[title].exists { tapIfThere("This Week"); Thread.sleep(forTimeInterval: 1) }
    }

    /// Goal 3: 20 + 15 minutes walked, 5 glasses, morning pill.
    func test09_wednesdayEntries() {
        app.launch()
        finishTour()
        openHealth()
        // Walk: no "+" key on the number pad, so 20 first, then 15.
        nth("Type an amount", 0).tap()
        app.textFields["Amount minutes"].typeText("20")
        snap("09a-walk-20-typed")
        app.buttons["Add amount"].tap()
        snap("09b-walk-20-added")
        nth("Type an amount", 0).tap()
        app.textFields["Amount minutes"].typeText("15")
        app.buttons["Add amount"].tap()
        snap("09c-walk-15-added")
        progress("after walk")
        tapIfThere("Done")
        // Water: "+8" would put in all eight. The editor said "Step ... One step does a day: 8". Make a step one glass.
        let waterEdit = nth("Edit goal", 1)
        reveal(waterEdit)
        waterEdit.tap()
        snap("09d-water-editor")
        let step = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Auto'")).firstMatch
        if step.waitForExistence(timeout: 2) {
            step.tap()
            step.typeText("1")
            snap("09e-water-step-1")
            let save = app.buttons["Save Goal"]
            if save.exists { save.tap() }
        }
        snap("09f-water-saved")
        // Five glasses, one tap each, like tally marks.
        let addOne = nth("Add 1", 0)
        reveal(addOne)
        for _ in 0..<5 { addOne.tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("09g-water-5")
        progress("after water")
        // Morning pill: "+2" would be both. Type 1.
        let pillsAmount = nth("Type an amount", 2)
        reveal(pillsAmount)
        pillsAmount.tap()
        snap("09h-pills-type")
        dumpFields("pills")
        let amt = app.textFields.matching(NSPredicate(format: "label BEGINSWITH 'Amount'")).firstMatch
        if amt.waitForExistence(timeout: 2) { amt.typeText("1") }
        app.buttons["Add amount"].tap()
        tapIfThere("Done")
        snap("09i-pills-1")
        progress("after pills")
    }

    /// Goal 3 (cont.): the morning pill, then poke the walk's W to see the 20 + 15. Then goal 4: Settings for bigger print.
    func test10_pillAndLook() {
        app.launch()
        finishTour()
        snap("10-start")
        backToWeek()
        openHealth()
        let pillsAmount = nth("Type an amount", 2)
        reveal(pillsAmount)
        pillsAmount.tap()
        let amt = app.textFields.matching(NSPredicate(format: "placeholderValue == 'Amount'")).firstMatch
        if amt.waitForExistence(timeout: 2) { amt.typeText("1") }
        snap("10a-pill-1-typed")
        app.buttons["Add amount"].tap()
        tapIfThere("Done")
        snap("10b-pill-1-added")
        progress("after pill")
        // Where is my 20 + 15? Tap the walk's W.
        let walkWed = app.buttons.matching(NSPredicate(format: "label == 'Wednesday'")).element(boundBy: 0)
        print("WALT: walk W before: \(walkWed.value ?? "")")
        walkWed.tap()
        snap("10c-walk-W-tapped")
        print("WALT: walk W after: \(walkWed.value ?? "")")
        progress("after W tap")
    }

    /// Goal 3 (cont.): the W tap wiped the walk. Tap it again; then look for the 35 minutes (tap the name, hold the row).
    /// Then goal 4: Settings for bigger print.
    func test11_walkBackAndSettings() {
        app.launch()
        finishTour()
        backToWeek()
        openHealth()
        let walkWed = app.buttons.matching(NSPredicate(format: "label == 'Wednesday'")).element(boundBy: 0)
        reveal(walkWed)
        walkWed.tap()
        snap("11a-walk-W-tapped-again")
        print("WALT: walk W after 2nd tap: \(walkWed.value ?? "")")
        // Try 2: tap the word Walk
        let walkName = app.staticTexts["Walk"]
        walkName.tap()
        snap("11b-walk-name-tapped")
        tapIfThere("Done")
        // Try 3: hold the walk row
        let walkRing = app.otherElements["Walk progress"]
        walkRing.press(forDuration: 1.2)
        snap("11c-walk-ring-held")
        print("WALT: walk ring after hold: \(walkRing.value ?? "")")
        let back = app.buttons["Cancel"]
        if back.exists && back.isHittable { back.tap() }
        snap("11d-after-tries")
        progress("after tries")
    }

    /// Goal 4: the print is small. Look in Settings (the gear).
    func test12_settings() {
        app.launch()
        finishTour()
        backToWeek()
        app.buttons["Settings"].tap()
        snap("12a-settings")
        app.swipeUp(velocity: .slow)
        snap("12b-settings-scrolled")
        app.swipeUp(velocity: .slow)
        snap("12c-settings-scrolled-more")
    }

    /// Goal 4: no text size in Settings. Open Help ("How to Use Tasquel") and read it all.
    func test13_help() {
        app.launch()
        finishTour()
        backToWeek()
        app.buttons["Settings"].tap()
        app.swipeUp(velocity: .slow)
        app.swipeUp(velocity: .slow)
        let help = app.buttons["How to Use Tasquel"]
        if !help.isHittable { app.swipeUp(velocity: .slow) }
        help.tap()
        Thread.sleep(forTimeInterval: 1)
        for i in 1...12 {
            snap("13-help-\(i)")
            app.swipeUp(velocity: .slow)
        }
        // pinch to zoom, as on a photo
        tapIfThere("Done")
        tapIfThere("Done")
    }

    func openHelp() {
        app.buttons["Settings"].tap()
        let help = app.buttons["How to Use Tasquel"]
        for _ in 0..<4 where !help.isHittable { app.swipeUp(velocity: .slow) }
        help.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    /// Reads every Help tab top to bottom, saving its words to help-<tab>.txt.
    func readAllHelp() {
        for tab in ["Q&A", "Weeks", "Cards", "Tasks", "Types", "Modes", "Dates", "Questions"] {
            let b = app.buttons[tab]
            guard b.exists else { print("WALT: no help tab \(tab)"); continue }
            b.tap()
            Thread.sleep(forTimeInterval: 0.8)
            var seen: [String] = []
            for _ in 0..<10 {
                for line in app.debugDescription.split(separator: "\n") where line.contains("StaticText") {
                    if let r = line.range(of: "label: '") {
                        let t = String(line[r.upperBound...].dropLast())
                        if !seen.contains(t) { seen.append(t) }
                    }
                }
                app.swipeUp(velocity: .slow)
            }
            try? seen.joined(separator: "\n").write(toFile: "\(shotDir)/help-\(tab.replacingOccurrences(of: "&", with: "and")).txt", atomically: true, encoding: .utf8)
            snap("14-help-tab-\(tab.replacingOccurrences(of: "&", with: "and"))")
        }
    }

    /// Goal 4: read the rest of Help for "bigger"; pinch the screen; then the phone's own text size (stand-in: launch argument).
    func test14_biggerPrint() {
        app.launch()
        finishTour()
        backToWeek()
        openHelp()
        readAllHelp()
        tapIfThere("Done")
        Thread.sleep(forTimeInterval: 0.8)
        tapIfThere("Done")
        // Pinch out on the cards, as on a photo of the grandkids
        app.pinch(withScale: 2.0, velocity: 1.0)
        snap("14a-after-pinch")
        // The phone's own Settings > Display & Brightness > Text Size, slider all the way up.
        app.terminate()
        app.launchArguments = Self.arguments(on: "2026-12-02") + ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"]
        app.launch()
        finishTour()
        snap("14b-main-xxxl")
        openHealth()
        snap("14c-health-xxxl")
        app.swipeUp(velocity: .slow)
        snap("14d-health-xxxl-scrolled")
    }

    /// Help, all tabs (word for word); then goal 5: one glass too many, and fix it.
    func test15_helpTabsAndOneTooMany() {
        app.launch()
        finishTour()
        backToWeek()
        openHelp()
        readAllHelp()
        tapIfThere("Done")
        Thread.sleep(forTimeInterval: 0.8)
        tapIfThere("Done")
        openHealth()
        let waterPlus = nth("Add 1", 0)
        reveal(waterPlus)
        waterPlus.tap()
        snap("15a-water-one-too-many")
        progressDay("15a")
        let waterMinus = nth("Remove 1", 0)
        waterMinus.tap()
        snap("15b-water-fixed")
        progressDay("15b")
    }

    /// Goal 5 on its own: one glass too many, then fix it.
    func test15b_oneTooMany() {
        app.launch()
        finishTour()
        backToWeek()
        openHealth()
        snap("15-health-start")
        let waterPlus = nth("Add 1", 0)
        reveal(waterPlus)
        waterPlus.tap()
        snap("15a-water-one-too-many")
        progressDay("15a")
        let waterMinus = nth("Remove 1", 0)
        waterMinus.tap()
        snap("15b-water-fixed")
        progressDay("15b")
    }

    func progressDay(_ tag: String) {
        let weds = app.buttons.matching(NSPredicate(format: "label == 'Wednesday'"))
        for i in 0..<weds.count { print("WALT: \(tag) Wednesday[\(i)] = \(weds.element(boundBy: i).value ?? "")") }
    }

    func dayValues(_ tag: String, _ day: String) {
        let d = app.buttons.matching(NSPredicate(format: "label == %@", day))
        for i in 0..<d.count { print("WALT: \(tag) \(day)[\(i)] = \(d.element(boundBy: i).value ?? "")") }
        let o = app.otherElements.matching(NSPredicate(format: "label == %@", day))
        for i in 0..<o.count { print("WALT: \(tag) \(day)(other)[\(i)] = \(o.element(boundBy: i).value ?? "")") }
    }

    func tapTimes(_ e: XCUIElement, _ n: Int) {
        for _ in 0..<n { e.tap(); Thread.sleep(forTimeInterval: 0.6) }
    }

    /// Goal 6, Thursday: walked 30, 8 glasses, both pills.
    func test16_thursday() {
        launch(on: "2026-12-03")
        finishTour()
        snap("16a-thursday-open")
        backToWeek()
        openHealth()
        snap("16b-thursday-health")
        let walkPlus = nth("Add 30 minutes", 0)
        reveal(walkPlus)
        walkPlus.tap()
        snap("16c-walk-30")
        let waterPlus = nth("Add 1", 0)
        reveal(waterPlus)
        tapTimes(waterPlus, 8)
        snap("16d-water-8")
        let pills = nth("Add 2", 0)
        reveal(pills)
        pills.tap()
        snap("16e-pills-both")
        progress("thu")
        dayValues("thu", "Wednesday")
        dayValues("thu", "Thursday")
    }

    /// Goal 6, Friday: walked 10 (rain), 6 glasses, both pills, PT. Then: how many days did I get my 30 minutes?
    func test17_friday() {
        launch(on: "2026-12-04")
        finishTour()
        snap("17a-friday-open")
        backToWeek()
        openHealth()
        let walkType = nth("Type an amount", 0)
        reveal(walkType)
        walkType.tap()
        app.textFields["Amount minutes"].typeText("10")
        app.buttons["Add amount"].tap()
        tapIfThere("Done")
        snap("17b-walk-10")
        let waterPlus = nth("Add 1", 0)
        reveal(waterPlus)
        tapTimes(waterPlus, 6)
        snap("17c-water-6")
        let pills = nth("Add 2", 0)
        reveal(pills)
        pills.tap()
        snap("17d-pills-both")
        let pt = nth("Add 1", 1)
        reveal(pt)
        pt.tap()
        snap("17e-pt-1")
        progress("fri")
        for d in ["Wednesday", "Thursday", "Friday"] { dayValues("fri", d) }
        // The daughter's question: look at the walk row.
        let walkRow = app.otherElements["Walk progress"]
        reveal(walkRow)
        snap("17f-walk-row-for-daughter")
        // Help said: tap the days under the week's name for Goals.
        app.buttons["Week days"].tap()
        snap("17g-week-dropdown")
        app.buttons["Week days"].tap()
        snap("17h-dropdown-closed")
    }

    /// Goal 7 (Friday): the doctor says 5 days a week, not every day. Walk's sliders, then Days.
    func test18_fiveDays() {
        launch(on: "2026-12-04")
        finishTour()
        backToWeek()
        openHealth()
        let walkEdit = nth("Edit goal", 0)
        reveal(walkEdit)
        walkEdit.tap()
        snap("18a-walk-editor")
        let days = app.buttons["Days"]
        reveal(days)
        days.tap()
        snap("18b-days-menu")
        let labels = app.debugDescription.split(separator: "\n").filter { $0.contains("Button") || $0.contains("MenuItem") }.map { String($0).trimmingCharacters(in: .whitespaces) }
        for l in labels.suffix(25) { print("WALT: menu \(l)") }
        app.buttons["5 Days"].tap()
        snap("18c-5-days-picked")
        Thread.sleep(forTimeInterval: 1)
        let save = app.buttons["Save Goal"]
        reveal(save)
        save.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        snap("18d-walk-saved")
        progress("after 5 days")
        for d in ["Wednesday", "Thursday", "Friday"] { dayValues("5days", d) }
    }

    /// Goal 8 (Friday): somewhere to keep the blood pressure reading, 128/82, like the chart's margin.
    func test19_bpReading() {
        launch(on: "2026-12-04")
        finishTour()
        backToWeek()
        openHealth()
        // Try 1: hold the pills row's name, for a note
        let pillsName = app.staticTexts["Blood pressure pills"]
        reveal(pillsName)
        pillsName.press(forDuration: 1.2)
        snap("19a-pills-name-held")
        tapIfThere("Done")
        // Try 2: the icons at the end of the pills row
        let opts = nth("Task options: Goal, Repeating", 2)
        reveal(opts)
        opts.tap()
        snap("19b-pills-options")
        let lines = app.debugDescription.split(separator: "\n").filter { $0.contains("Button") || $0.contains("StaticText") }.map { String($0).trimmingCharacters(in: .whitespaces) }
        for l in lines.suffix(30) { print("WALT: opts \(l)") }
    }

    /// Goal 8 try 3: no note anywhere, so write it down as a task, like the margin.
    func test20_bpAsTask() {
        launch(on: "2026-12-04")
        finishTour()
        backToWeek()
        openHealth()
        let add = app.buttons["Add task"]
        reveal(add)
        let field = addTaskField()
        snap("20a-add-field")
        dumpFields("20a")
        field.typeText("Blood pressure 128/82")
        snap("20b-bp-typed")
        field.typeText("\n")
        Thread.sleep(forTimeInterval: 1.5)
        snap("20c-bp-added")
        dumpFields("20c")
        tapIfThere("Done")
        snap("20d-bp-row")
    }

    /// Goal 9, Sunday: look over the week, as before taking the chart down.
    func test21_sunday() {
        launch(on: "2026-12-06")
        finishTour()
        snap("21a-sunday-open")
        backToWeek()
        openHealth()
        let top = app.staticTexts["Health"]
        reveal(top)
        snap("21b-sunday-health-top")
        let pt = app.otherElements["PT exercises progress"]
        reveal(pt)
        snap("21c-sunday-health-bottom")
        progress("sun")
        app.buttons["Week days"].tap()
        snap("21d-week-dropdown")
        let goals = app.buttons["Goals"]
        if goals.waitForExistence(timeout: 2) { goals.tap(); snap("21e-dropdown-goals") }
        app.buttons["Week days"].tap()
        tapIfThere("Close all cards")
        snap("21f-all-cards-closed")
    }

    /// Goal 9, Monday: the new week. What did the app do with the old sheet?
    func test22_monday() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 2)
        snap("22a-monday-open")
        let lines = app.debugDescription.split(separator: "\n").filter { $0.contains("Button") || $0.contains("StaticText") }.map { String($0).trimmingCharacters(in: .whitespaces) }
        for l in lines { print("WALT: mon \(l)") }
    }

    func treeLines(_ tag: String) {
        let lines = app.debugDescription.split(separator: "\n").filter { ($0.contains("Button") || $0.contains("StaticText")) && !$0.contains("Open ") }.map { String($0).trimmingCharacters(in: .whitespaces) }
        for l in lines { print("WALT: \(tag) \(l)") }
    }

    /// Goal 9, Monday (cont.): read each part of Last Week, then the new week's Health card.
    func test23_mondayReview() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 2)
        // It opened by itself the first time; Help says the drop-down's Last Week opens it again.
        if !app.staticTexts["Last Week · Week of Nov 30"].exists {
            app.buttons["Week days"].tap()
            snap("23a0-dropdown")
            treeLines("dropdown")
            let lw = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Last Week'")).firstMatch
            if lw.waitForExistence(timeout: 2) { lw.tap() }
            Thread.sleep(forTimeInterval: 1)
        }
        snap("23a-last-week")
        let doneTab = app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.first { $0.frame.minY > 560 && $0.frame.minY < 700 }
        doneTab?.tap()
        snap("23b-last-week-done-part")
        treeLines("donepart")
        app.buttons["Left Behind"].tap()
        snap("23c-last-week-left-behind")
        treeLines("leftbehind")
        // Pull the sheet up to read it all
        let grab = app.buttons["Sheet Grabber"]
        if grab.exists { grab.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1))); snap("23c2-last-week-full") }
        app.buttons["Done"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("23d-monday-main")
        openHealth()
        snap("23e-monday-health")
        progress("mon")
        let bp = app.staticTexts["Blood pressure 128/82"]
        reveal(bp)
        snap("23f-monday-health-bottom")
    }

    /// Goal 9 (cont.): on paper the old sheet goes in a drawer. Can I still see last week's chart?
    func test24_lookBack() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Previous week"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("24a-last-week-view")
        openHealth()
        snap("24b-last-week-health")
        progress("past")
        for d in ["Wednesday", "Thursday", "Friday"] { dayValues("past", d) }
        let pt = app.otherElements["PT exercises progress"]
        reveal(pt)
        snap("24c-last-week-health-bottom")
        tapIfThere("This Week")
        Thread.sleep(forTimeInterval: 1)
        tapIfThere("Close all cards")
        snap("24d-end-of-day-view")
    }
}
