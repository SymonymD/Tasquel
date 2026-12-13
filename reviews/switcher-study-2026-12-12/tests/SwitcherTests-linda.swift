import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-linda-1212"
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

    /// Prints the labels of hittable-looking buttons on screen (from one snapshot, so nothing
    /// vanishes mid-read).
    func dump(_ tag: String) {
        guard let snap = try? app.snapshot() else { return }
        var out: [String] = []
        let screen = app.frame
        func walk(_ e: XCUIElementSnapshot) {
            if e.elementType == .button && !e.frame.isEmpty && screen.intersects(e.frame) { out.append(e.label) }
            for c in e.children { walk(c) }
        }
        walk(snap)
        print("STUDY \(tag) buttons: \(out)")
    }

    func test01_tourAndFirstLook() {
        app.launch()
        snap("01a-first-launch")
        for i in 1...16 {
            let go = app.buttons["Let's Go!"]
            if go.exists && go.isHittable {
                snap(String(format: "01b-tour-%02d-last", i))
                go.tap()
                break
            }
            snap(String(format: "01b-tour-%02d", i))
            dump("tour \(i)")
            var tapped = false
            for l in ["Next", "Continue", "Next Page", "Forward"] {
                let b = app.buttons[l].firstMatch
                if b.exists && b.isHittable { b.tap(); tapped = true; break }
            }
            if !tapped { app.swipeLeft() }
            Thread.sleep(forTimeInterval: 2.0)
        }
        Thread.sleep(forTimeInterval: 1.5)
        snap("01c-main-first-look")
        dump("main")
        app.swipeUp()
        snap("01d-main-scrolled")
    }

    func test02_editCategories() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        snap("02a-edit-mode")
        dump("edit")
        for i in 1...4 { app.swipeUp(); snap("02b-edit-scrolled-\(i)"); dump("edit scrolled \(i)") }
    }

    func dumpAll(_ tag: String) {
        dump(tag)
        guard let snap = try? app.snapshot() else { return }
        var out: [String] = []
        func walk(_ e: XCUIElementSnapshot) {
            if e.elementType == .textField || e.elementType == .textView {
                out.append("\(e.identifier)|\(e.placeholderValue ?? "")|\((e.value as? String) ?? "")")
            }
            for c in e.children { walk(c) }
        }
        walk(snap)
        print("STUDY \(tag) fields: \(out)")
    }

    func test03_addCategory() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        let add = app.buttons["Add Category"]
        if add.waitForExistence(timeout: 3) { tapCenter(add) }
        Thread.sleep(forTimeInterval: 1)
        snap("03a-add-category")
        dumpAll("add category")
    }

    func test04_createFrank() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        let add = app.buttons["Add Category"]
        if add.waitForExistence(timeout: 3) { tapCenter(add) }
        Thread.sleep(forTimeInterval: 1)
        tapButton("Create New Category")
        Thread.sleep(forTimeInterval: 1)
        snap("04a-create-new-category")
        dumpAll("create new")
        let tf = app.textFields.firstMatch
        if tf.waitForExistence(timeout: 3) {
            if !tf.hasFocus { tf.tap() }
            tf.typeText("Frank")
            snap("04b-typed-frank")
            dumpAll("typed frank")
        }
    }

    func test05_createThree() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        let add = app.buttons["Add Category"]
        if add.waitForExistence(timeout: 3) { tapCenter(add) }
        Thread.sleep(forTimeInterval: 1)
        for (n, name) in ["Frank", "House", "Church"].enumerated() {
            tapButton("Create New Category")
            Thread.sleep(forTimeInterval: 1)
            let cont = app.buttons["Continue"]
            if cont.exists && cont.isHittable { cont.tap() }
            let tf = app.textFields.firstMatch
            guard tf.waitForExistence(timeout: 3) else { snap("05-no-field-\(name)"); continue }
            if !tf.hasFocus { tf.tap() }
            tf.typeText(name)
            if n == 0 {
                let icon = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).firstMatch
                if icon.exists { icon.tap() }
                Thread.sleep(forTimeInterval: 1)
                snap("05a-icon-picker")
                dumpAll("icon picker")
                let heart = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'heart'")).firstMatch
                if heart.exists && heart.isHittable { heart.tap() } else {
                    print("STUDY no heart icon hittable")
                }
                Thread.sleep(forTimeInterval: 1)
                snap("05b-after-icon")
                dumpAll("after icon")
            }
            let addBtn = app.buttons.matching(NSPredicate(format: "label == 'Add Category'")).allElementsBoundByIndex.last { $0.isHittable }
            if let b = addBtn { b.tap() } else { print("STUDY no hittable Add Category for \(name)") }
            Thread.sleep(forTimeInterval: 1)
            snap("05c-added-\(name)")
        }
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("05d-after-done")
        tapButton("Done Editing")
        snap("05e-main")
        app.swipeUp(); app.swipeUp()
        snap("05f-main-bottom")
    }

    func test06_tidyCategories() {
        app.launch()
        dismissTour()
        snap("06a-main-after-create")
        tapButton("Edit")
        for name in ["Work", "Study"] {
            let d = app.buttons["Delete \(name)"]
            if d.waitForExistence(timeout: 2) {
                if !d.isHittable { app.swipeUp() }
                tapCenter(d)
                Thread.sleep(forTimeInterval: 1)
                snap("06b-delete-\(name)")
                dumpAll("delete \(name)")
                // confirm if asked
                let conf = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete'")).allElementsBoundByIndex.filter { $0.isHittable && $0.label != "Delete \(name)" && !$0.label.hasPrefix("Delete ") || $0.label == "Delete" }
                if let c = conf.last { c.tap() }
                Thread.sleep(forTimeInterval: 1)
                snap("06c-deleted-\(name)")
            }
        }
        let de = app.buttons["Done Editing"]
        if de.exists { tapCenter(de) }
        Thread.sleep(forTimeInterval: 1)
        snap("06d-main")
        dumpAll("main")
        app.swipeUp()
        snap("06e-main-bottom")
        dumpAll("main bottom")
    }

    func openCard(_ name: String) -> Bool {
        if app.buttons["Edit \(name)"].exists { return true }
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        for _ in 0..<6 {
            if card.exists && card.isHittable && card.frame.midY < app.frame.height * 0.75 && card.frame.minY > 140 { break }
            if card.exists && card.frame.midY < 200 { app.swipeDown() } else { app.swipeUp() }
        }
        guard card.exists else { print("STUDY no card \(name)"); return false }
        card.tap()
        Thread.sleep(forTimeInterval: 1)
        return true
    }

    func test07_deleteAndOpenFrank() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        for name in ["Work", "Study"] {
            let d = app.buttons["Delete \(name)"]
            if d.waitForExistence(timeout: 2) {
                if !d.isHittable { app.swipeUp() }
                tapCenter(d)
                Thread.sleep(forTimeInterval: 1)
                tapButton("Delete Category")
                Thread.sleep(forTimeInterval: 1.5)
            }
        }
        snap("07a-after-deletes")
        let de = app.buttons["Done Editing"]
        if de.exists { tapCenter(de) }
        Thread.sleep(forTimeInterval: 1)
        snap("07b-main")
        dumpAll("main")
        if openCard("Frank") {
            snap("07c-frank-open")
            dumpAll("frank open")
            if tapButton("Add Task") {
                Thread.sleep(forTimeInterval: 1)
                snap("07d-add-task")
                dumpAll("add task")
            }
        }
    }

    func test08_firstTaskTyping() {
        app.launch()
        dismissTour()
        guard openCard("Frank") else { return }
        let add = app.buttons["Add task"].firstMatch
        if add.waitForExistence(timeout: 3) { add.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("08a-add-task-open")
        dumpAll("add task")
        let field = app.textViews.firstMatch.exists ? app.textViews.firstMatch : app.textFields.firstMatch
        if field.waitForExistence(timeout: 3) {
            let cont = app.buttons["Continue"]
            if cont.exists && cont.isHittable { cont.tap() }
            field.typeText("Pills 8 AM and 8 PM every day")
            Thread.sleep(forTimeInterval: 1)
            snap("08b-typed-pills")
            dumpAll("typed pills")
        }
    }

    /// Opens the card, taps Add Task, types a line, taps the sparkles, snaps what comes back.
    func smartAdd(_ text: String, card: String, shot: String, useSparkles: Bool = true) {
        let done = app.buttons["Done"].firstMatch
        if app.keyboards.count > 0 && done.exists && done.isHittable { done.tap(); Thread.sleep(forTimeInterval: 0.8) }
        var add = app.buttons["Add task"].firstMatch
        if !add.exists { _ = openCard(card); add = app.buttons["Add task"].firstMatch }
        guard add.waitForExistence(timeout: 3) else { print("STUDY no Add task"); return }
        scrollIntoView(add)
        add.tap()
        Thread.sleep(forTimeInterval: 1)
        let field = app.textFields["Add task"].firstMatch
        guard field.waitForExistence(timeout: 3) else { print("STUDY no add field"); return }
        let cont = app.buttons["Continue"]
        if cont.exists && cont.isHittable { cont.tap() }
        field.typeText(text)
        Thread.sleep(forTimeInterval: 0.6)
        snap("\(shot)-typed")
        guard useSparkles else { return }
        let sp = app.buttons["Smart Add"].firstMatch
        if sp.exists && !sp.isHittable { scrollIntoView(sp) }
        if sp.exists && sp.isHittable {
            sp.tap()
            Thread.sleep(forTimeInterval: 3.5)
            snap("\(shot)-smart")
            dumpAll("\(shot) smart")
        } else { print("STUDY Smart Add not hittable for \(text)") }
    }

    func test09_smartAddPills() {
        app.launch()
        dismissTour()
        guard openCard("Frank") else { return }
        smartAdd("Pills 8 AM and 8 PM every day", card: "Frank", shot: "09a-pills")
        app.swipeUp()
        snap("09b-pills-smart-scrolled")
        dumpAll("scrolled")
    }

    func test10_routineSmartAdd() {
        app.launch()
        dismissTour()
        guard openCard("Frank") else { return }
        snap("10a-frank-on-relaunch")
        dumpAll("frank relaunch")
        let undo = app.buttons["Undo Smart Add"]
        if undo.exists && undo.isHittable {
            undo.tap()
        } else {
            // delete the wrong one: swipe left on its row
            let t = app.staticTexts["Pills and 8 PM"].firstMatch
            if t.exists {
                t.swipeLeft()
                Thread.sleep(forTimeInterval: 1)
                snap("10b-swiped-wrong-task")
                dumpAll("swiped")
                let del = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete'")).allElementsBoundByIndex.last { $0.isHittable }
                del?.tap()
                Thread.sleep(forTimeInterval: 1)
            }
        }
        snap("10c-after-removing-wrong")
        let notes = [
            ("10d-am-pills", "Pills 8 AM every day"),
            ("10e-pm-pills", "Pills 8 PM every day"),
            ("10f-bp", "Blood pressure 7:30 AM every morning"),
            ("10g-weight", "Weigh Frank every Monday"),
            ("10h-pt", "PT exercises Mon Wed Fri"),
        ]
        for (shot, text) in notes {
            smartAdd(text, card: "Frank", shot: shot)
        }
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("10i-frank-done")
        dumpAll("frank done")
    }

    /// Short drags from the middle until the element sits in the middle band of the screen.
    @discardableResult
    func scrollIntoView(_ e: XCUIElement, tries: Int = 10) -> Bool {
        let h = app.frame.height
        for _ in 0..<tries {
            guard e.exists else { return false }
            let y = e.frame.midY
            if y > h * 0.22 && y < h * 0.72 { return true }
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y > h * 0.72 ? 0.3 : 0.9))
            start.press(forDuration: 0.05, thenDragTo: end)
            Thread.sleep(forTimeInterval: 0.6)
        }
        return e.exists && e.frame.midY > h * 0.22 && e.frame.midY < h * 0.72
    }

    func deleteTask(startingWith prefix: String, shot: String? = nil) {
        let t = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
        guard t.exists else { print("STUDY no task \(prefix)"); return }
        guard scrollIntoView(t) else { print("STUDY can't bring \(prefix) into view"); return }
        t.swipeLeft()
        Thread.sleep(forTimeInterval: 1)
        if let s = shot { snap(s) }
        let del = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete'")).allElementsBoundByIndex.last { $0.isHittable }
        del?.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    func test12_routineRest() {
        app.launch()
        dismissTour()
        guard openCard("Frank") else { return }
        let notes = [
            ("11d-weight", "Weigh Frank every Monday"),
            ("11e-pt", "PT exercises Mon Wed Fri"),
        ]
        for (shot, text) in notes {
            smartAdd(text, card: "Frank", shot: shot)
        }
        tapButton("Done")
        Thread.sleep(forTimeInterval: 1)
        let frank = app.staticTexts["Frank"].firstMatch
        if frank.exists && frank.frame.minY < 140 { app.swipeDown() }
        snap("11f-frank-1")
        dumpAll("frank 1")
        app.swipeUp()
        snap("11g-frank-2")
        app.swipeUp()
        snap("11h-frank-3")
        app.swipeUp()
        snap("11i-frank-4")
    }

    func test13_ptAndLook() {
        app.launch()
        dismissTour()
        snap("13a-relaunch")
        guard openCard("Frank") else { return }
        smartAdd("PT exercises Mon Wed Fri", card: "Frank", shot: "13b-pt")
        let ok = app.buttons["Moved OK"]
        if ok.exists && ok.isHittable { snap("13b2-pt-alert"); ok.tap() }
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1)
        let title = app.staticTexts["Frank"].firstMatch
        scrollIntoView(title)
        for i in 1...6 {
            snap("13c-frank-\(i)")
            if i == 1 { dumpAll("frank 1") }
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
            Thread.sleep(forTimeInterval: 0.6)
        }
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        snap("13d-next-week")
        dumpAll("next week")
        let t2 = app.staticTexts["Frank"].firstMatch
        if t2.exists { scrollIntoView(t2) }
        for i in 1...5 {
            snap("13e-next-week-frank-\(i)")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
            Thread.sleep(forTimeInterval: 0.6)
        }
        tapButton("This Week")
    }

    func test14_pillsDetails() {
        app.launch()
        dismissTour()
        guard openCard("Frank") else { return }
        let dup = app.staticTexts.matching(NSPredicate(format: "label == 'Duplicate'")).firstMatch
        let dupB = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Duplicate'")).firstMatch
        let target = dupB.exists ? dupB : dup
        if target.exists {
            scrollIntoView(target)
            snap("14a-before-dup-tap")
            target.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("14b-dup-tapped")
            dumpAll("dup tapped")
            for l in ["Cancel", "OK", "Close", "Done"] { if tapButton(l, timeout: 1) { break } }
        } else { print("STUDY no Duplicate marker") }
        let change = app.buttons.matching(NSPredicate(format: "label == 'Change day of Pills'")).firstMatch
        if change.exists {
            scrollIntoView(change)
            change.tap()
            Thread.sleep(forTimeInterval: 1.2)
            snap("14c-change-day-pills")
            dumpAll("change day")
            app.swipeUp()
            snap("14d-change-day-scrolled")
            dumpAll("change day scrolled")
        }
    }

    func test15_reminderAndRename() {
        app.launch()
        dismissTour()
        guard openCard("Frank") else { return }
        let change = app.buttons.matching(NSPredicate(format: "label == 'Change day of Pills'")).firstMatch
        if change.exists {
            scrollIntoView(change)
            change.tap()
            Thread.sleep(forTimeInterval: 1.2)
            let time = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Time:'")).firstMatch
            if time.exists { time.tap(); Thread.sleep(forTimeInterval: 1.2) }
            snap("15a-time-tapped")
            dumpAll("time tapped")
            app.swipeUp()
            snap("15b-time-scrolled")
            dumpAll("time scrolled")
            for l in ["Done", "Cancel"] { if let b = hittableButton(l) { b.tap(); Thread.sleep(forTimeInterval: 1); break } }
            snap("15c-after-time-done")
            if let b = hittableButton("Done") { b.tap(); Thread.sleep(forTimeInterval: 1) }
        }
        // rename the two Pills
        for newName in ["Evening pills", "Morning pills"] {
            let t = app.staticTexts.matching(NSPredicate(format: "label == 'Pills'")).firstMatch
            guard t.exists else { print("STUDY no Pills text"); break }
            scrollIntoView(t)
            t.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("15d-tap-title-\(newName)")
            dumpAll("tap title")
            let f = app.textFields.matching(NSPredicate(format: "value == 'Pills'")).firstMatch
            let tv = app.textViews.matching(NSPredicate(format: "value == 'Pills'")).firstMatch
            let field = f.exists ? f : tv
            if field.exists {
                if !field.hasFocus { field.tap() }
                field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6))
                field.typeText(newName)
                snap("15e-typed-\(newName)")
                field.typeText("\n")
                Thread.sleep(forTimeInterval: 1)
            } else { print("STUDY no title field"); break }
        }
        if let b = hittableButton("Done") { b.tap() }
        Thread.sleep(forTimeInterval: 1)
        let title = app.staticTexts["Frank"].firstMatch
        scrollIntoView(title)
        for i in 1...4 {
            snap("15f-frank-\(i)")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
            Thread.sleep(forTimeInterval: 0.6)
        }
    }

    func test16_keepBothAndRename() {
        app.launch()
        dismissTour()
        guard openCard("Frank") else { return }
        for i in 0..<2 {
            let t = app.staticTexts.matching(NSPredicate(format: "label == 'Pills'")).element(boundBy: i)
            guard t.exists else { continue }
            scrollIntoView(t)
            t.tap()
            Thread.sleep(forTimeInterval: 1)
            if !tapButton("Keep Both", timeout: 2) { snap("16a-no-keep-both-\(i)") }
            Thread.sleep(forTimeInterval: 1)
        }
        snap("16b-after-keep-both")
        let t = app.staticTexts.matching(NSPredicate(format: "label == 'Pills'")).firstMatch
        if t.exists {
            scrollIntoView(t)
            t.tap()
            Thread.sleep(forTimeInterval: 1)
            snap("16c-title-tap-again")
            dumpAll("title tap again")
            let field = app.textFields.matching(NSPredicate(format: "value == 'Pills'")).firstMatch
            if !field.exists {
                t.press(forDuration: 1.2)
                Thread.sleep(forTimeInterval: 1)
                snap("16d-title-long-press")
                dumpAll("title long press")
            }
        }
    }

    func renameFirst(_ old: String, to new: String, shot: String) {
        let t = app.staticTexts.matching(NSPredicate(format: "label == %@", old)).firstMatch
        guard t.exists else { print("STUDY no \(old) text"); return }
        scrollIntoView(t)
        t.tap()
        Thread.sleep(forTimeInterval: 1)
        let field = app.textFields["Task name"].firstMatch
        guard field.waitForExistence(timeout: 2) else { snap("\(shot)-no-field"); return }
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count + 2))
        field.typeText(new)
        snap(shot)
        if !tapButton("Save Name", timeout: 1) { field.typeText("\n") }
        Thread.sleep(forTimeInterval: 1)
    }

    func test17_renameAndAppointments() {
        app.launch()
        dismissTour()
        guard openCard("Frank") else { return }
        renameFirst("Pills", to: "Evening pills", shot: "17a-rename-evening")
        renameFirst("Pills", to: "Morning pills", shot: "17b-rename-morning")
        if let b = hittableButton("Done") { b.tap(); Thread.sleep(forTimeInterval: 0.8) }
        let title = app.staticTexts["Frank"].firstMatch
        scrollIntoView(title)
        for i in 1...4 {
            snap("17c-frank-\(i)")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
            Thread.sleep(forTimeInterval: 0.6)
        }
        dumpAll("frank after rename")
        smartAdd("Cardiologist Thursday January 14 at 10:30 AM, every 3 months", card: "Frank", shot: "17d-cardio")
        for l in ["Moved OK"] { if let b = hittableButton(l) { snap("17d2-cardio-alert"); b.tap() } }
        smartAdd("Refill prescription every 30 days, last refill December 4", card: "Frank", shot: "17e-refill")
        for l in ["Moved OK"] { if let b = hittableButton(l) { snap("17e2-refill-alert"); b.tap() } }
        if let b = hittableButton("Done") { b.tap(); Thread.sleep(forTimeInterval: 0.8) }
        scrollIntoView(app.staticTexts["Frank"].firstMatch)
        for i in 1...3 {
            snap("17f-frank-\(i)")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
            Thread.sleep(forTimeInterval: 0.6)
        }
    }

    func scrollCard(_ name: String, shot: String, pages: Int) {
        scrollIntoView(app.staticTexts[name].firstMatch)
        for i in 1...pages {
            snap("\(shot)-\(i)")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
            Thread.sleep(forTimeInterval: 0.6)
        }
    }

    func test18_cardioState() {
        app.launch()
        dismissTour()
        guard openCard("Frank") else { return }
        let c = app.staticTexts["Cardiologist"].firstMatch
        if c.exists {
            scrollIntoView(c)
            snap("18a-cardio-row")
            dumpAll("cardio row")
            let ch = app.buttons["Change day of Cardiologist"].firstMatch
            if ch.exists { ch.tap(); Thread.sleep(forTimeInterval: 1.2); snap("18b-cardio-editor"); dumpAll("cardio editor")
                app.swipeUp(); snap("18c-cardio-editor-2"); dumpAll("cardio editor 2")
            }
        } else { print("STUDY no Cardiologist row"); snap("18a-no-cardio") }
    }

    func test19_refillAndSettings() {
        app.launch()
        dismissTour()
        guard openCard("Frank") else { return }
        smartAdd("Refill prescription every 30 days, last refill December 4", card: "Frank", shot: "19a-refill")
        if let b = hittableButton("Don't Hide") { b.tap(); Thread.sleep(forTimeInterval: 1) }
        if let b = hittableButton("Moved OK") { snap("19a2-refill-alert"); b.tap() }
        if let b = hittableButton("Done") { b.tap(); Thread.sleep(forTimeInterval: 0.8) }
        let r = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'refill'")).firstMatch
        if r.exists { scrollIntoView(r); snap("19b-refill-row"); dumpAll("refill row") } else { print("STUDY no refill row"); snap("19b-no-refill") }
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        for i in 1...8 {
            snap("19c-settings-\(i)")
            dumpAll("settings \(i)")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
            Thread.sleep(forTimeInterval: 0.6)
        }
    }

    func dragUp() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
        Thread.sleep(forTimeInterval: 0.6)
    }

    func test20_remindersHelpAndRefillDate() {
        app.launch()
        dismissTour()
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        let help = app.buttons["Reminders Help"]
        for _ in 0..<6 where !(help.exists && help.isHittable) { dragUp() }
        scrollIntoView(help)
        help.tap()
        Thread.sleep(forTimeInterval: 1.2)
        for i in 1...4 { snap("20a-reminders-help-\(i)"); if i == 1 { dumpAll("rem help") }; dragUp() }
        for l in ["Done", "Close", "OK"] { if let b = hittableButton(l) { b.tap(); break } }
        Thread.sleep(forTimeInterval: 1)
        snap("20b-after-help")
        if let b = hittableButton("Done") { b.tap(); Thread.sleep(forTimeInterval: 1) }
        guard openCard("Frank") else { return }
        let ch = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Change date of Refill'")).firstMatch
        if ch.exists {
            scrollIntoView(ch)
            ch.tap()
            Thread.sleep(forTimeInterval: 1.2)
            snap("20c-refill-date-editor")
            dumpAll("refill editor")
            dragUp()
            snap("20d-refill-date-editor-2")
            dumpAll("refill editor 2")
        }
    }

    func test21_fixRefill() {
        app.launch()
        dismissTour()
        guard openCard("Frank") else { return }
        let ch = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Change date of Refill'")).firstMatch
        guard ch.exists else { print("STUDY no refill"); return }
        scrollIntoView(ch)
        ch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        let prev = app.buttons["Previous month"]
        var n = 0
        while !app.buttons["Sunday, January 3"].exists && n < 14 { prev.tap(); n += 1; Thread.sleep(forTimeInterval: 0.3) }
        print("STUDY tapped previous month \(n) times")
        snap("21a-january-2027")
        let jan3 = app.buttons["Sunday, January 3"].firstMatch
        if jan3.exists { jan3.tap(); Thread.sleep(forTimeInterval: 0.6) }
        snap("21b-jan3-picked")
        let rep = app.buttons["Repeat"].firstMatch
        if rep.exists { rep.tap(); Thread.sleep(forTimeInterval: 1); snap("21c-repeat-menu"); dumpAll("repeat menu") }
        let monthly = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Every Month'")).firstMatch
        if monthly.exists && monthly.isHittable { monthly.tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap() }
        Thread.sleep(forTimeInterval: 0.8)
        let rem = app.buttons["Reminder"].firstMatch
        if rem.exists { tapCenter(rem); Thread.sleep(forTimeInterval: 1); snap("21d-reminder-tapped"); dumpAll("reminder tapped")
            for l in ["Cancel"] { if let b = hittableButton(l) { b.tap(); Thread.sleep(forTimeInterval: 0.8) } }
        }
        snap("21e-before-set")
        dumpAll("before set")
        if let b = hittableButton("Set") { b.tap() }
        Thread.sleep(forTimeInterval: 1)
        renameFirst("Refill prescription , last refill", to: "Refill Frank's prescription", shot: "21f-rename-refill")
        if let b = hittableButton("Done") { b.tap(); Thread.sleep(forTimeInterval: 0.8) }
        let r = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'refill'")).firstMatch
        scrollIntoView(r)
        snap("21g-refill-fixed")
        dumpAll("refill fixed")
    }

    func test22_refillRepeatFix() {
        app.launch()
        dismissTour()
        guard openCard("Frank") else { return }
        let ch = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Change date of Refill'")).firstMatch
        guard ch.exists else { print("STUDY no refill"); return }
        scrollIntoView(ch)
        ch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        let rep = app.buttons["Repeat"].firstMatch
        if rep.exists { rep.tap(); Thread.sleep(forTimeInterval: 1) }
        let third = app.buttons["Every Month (on the 3rd)"].firstMatch
        if third.exists { third.tap() } else { print("STUDY no on-the-3rd") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("22a-refill-editor-fixed")
        if let b = hittableButton("Set") { b.tap() }
        Thread.sleep(forTimeInterval: 1)
        scrollCard("Frank", shot: "22b-frank-wed", pages: 6)
        dumpAll("frank wed end")
    }

    /// The day-dot button for `day` that sits under the row titled `row` (nearest below it).
    func dayDot(row: String, day: String) -> XCUIElement? {
        let t = app.staticTexts[row].firstMatch
        guard t.exists else { return nil }
        scrollIntoView(t)
        let y0 = t.frame.minY
        let dots = app.buttons.matching(NSPredicate(format: "label == %@", day)).allElementsBoundByIndex
        var best: XCUIElement? = nil
        var bestY = CGFloat.greatestFiniteMagnitude
        for d in dots where d.exists {
            let y = d.frame.minY
            if y > y0 && y < bestY { bestY = y; best = d }
        }
        if let b = best, bestY - y0 > 400 { print("STUDY dot for \(row) too far (\(bestY - y0))"); return nil }
        return best
    }

    func test23_thursdayTicks() {
        launch(on: "2026-12-17")
        dismissTour()
        snap("23a-thu-main")
        guard openCard("Frank") else { return }
        scrollCard("Frank", shot: "23b-thu-frank", pages: 5)
        for (row, day, shot) in [("Morning pills", "Thursday", "23c-tick-morning-pills"), ("Blood pressure", "Thursday", "23d-tick-bp"), ("PT exercises", "Wednesday", "23e-tick-pt-wed")] {
            if let d = dayDot(row: row, day: day) {
                print("STUDY \(row) \(day) dot value before: \(d.value ?? "")")
                d.tap()
                Thread.sleep(forTimeInterval: 1)
                print("STUDY \(row) \(day) dot value after: \(d.exists ? (d.value as? String ?? "") : "gone")")
                snap(shot)
            } else {
                print("STUDY no \(day) dot button for \(row)")
                let t = app.staticTexts[row].firstMatch
                if t.exists { scrollIntoView(t); snap("\(shot)-no-button") }
                // try tapping the letter itself
                let letters = app.staticTexts.matching(NSPredicate(format: "label == %@", String(day.prefix(1)))).allElementsBoundByIndex
                let y0 = t.frame.minY
                if let l = letters.filter({ $0.frame.minY > y0 && $0.frame.minY - y0 < 400 }).sorted(by: { $0.frame.minX < $1.frame.minX }).dropFirst(day == "Wednesday" ? 0 : 1).first {
                    tapCenter(l)
                    Thread.sleep(forTimeInterval: 1)
                    snap("\(shot)-letter-tapped")
                    l.press(forDuration: 1.2)
                    Thread.sleep(forTimeInterval: 1)
                    snap("\(shot)-letter-held")
                    dumpAll("held letter")
                    for c in ["Cancel"] { if let b = hittableButton(c) { b.tap() } }
                }
            }
        }
        scrollCard("Frank", shot: "23f-thu-after", pages: 5)
        dumpAll("thu after")
    }

    func test24_looks() {
        launch(on: "2026-12-17")
        dismissTour()
        _ = openCard("Frank")
        for look in ["Dark", "Retro", "Seasonal, now Fall", "Light"] {
            tapButton("Settings")
            Thread.sleep(forTimeInterval: 1.2)
            let b = app.buttons[look].firstMatch
            if b.waitForExistence(timeout: 2) { b.tap(); Thread.sleep(forTimeInterval: 1.2) } else { print("STUDY no look \(look)") }
            let name = look.components(separatedBy: ",")[0]
            snap("24-\(name)-settings")
            if let d = hittableButton("Done") { d.tap() } else { tapCenter(app.buttons["Done"].firstMatch) }
            Thread.sleep(forTimeInterval: 1.2)
            let t = app.staticTexts["Blood pressure"].firstMatch
            if t.exists { scrollIntoView(t) }
            snap("24-\(name)-frank")
        }
    }

    func test26_mondayLook() {
        launch(on: "2026-12-21")
        Thread.sleep(forTimeInterval: 1.5)
        snap("25a-monday-open")
        dumpAll("monday open")
        for tab in ["Goals", "Done", "Left Behind"] {
            let b = app.buttons[tab].firstMatch
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.8); snap("25a-lastweek-\(tab)") }
        }
        if let d = hittableButton("Done") { d.tap(); Thread.sleep(forTimeInterval: 1) }
        dismissTour()
        snap("25b-monday-main")
        dragUp()
        snap("25c-monday-main-2")
        dumpAll("monday main 2")
        if openCard("Frank") {
            scrollCard("Frank", shot: "25d-monday-frank", pages: 6)
        }
        // Help search for reading
        tapButton("Settings")
        Thread.sleep(forTimeInterval: 1)
        let how = app.buttons["How to Use Tasquel"]
        for _ in 0..<8 where !(how.exists && how.isHittable) { dragUp() }
        if how.exists { how.tap(); Thread.sleep(forTimeInterval: 1.2) }
        let search = app.buttons["Search Help"].firstMatch
        if search.exists { search.tap(); Thread.sleep(forTimeInterval: 1) }
        let sf = app.searchFields.firstMatch.exists ? app.searchFields.firstMatch : app.textFields.firstMatch
        if sf.waitForExistence(timeout: 2) {
            sf.typeText("text size")
            Thread.sleep(forTimeInterval: 1)
            snap("25e-help-search-textsize")
            dumpAll("help text size")
            sf.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 10))
            sf.typeText("dark")
            Thread.sleep(forTimeInterval: 1)
            snap("25f-help-search-dark")
        } else { snap("25e-help-no-search") }
    }

    func frankRows(_ tag: String) {
        guard let sn = try? app.snapshot() else { return }
        var out: [String] = []
        func walk(_ e: XCUIElementSnapshot) {
            let l = e.label
            if l.hasPrefix("Change day of") || l.hasPrefix("Change date of") || l.hasSuffix("progress") || l.hasPrefix("Complete ") || l.hasPrefix("Week of") || l.hasPrefix("Open Church") || l.hasPrefix("Open Frank") {
                out.append("\(l)=\((e.value as? String) ?? "")")
            }
            for c in e.children { walk(c) }
        }
        walk(sn)
        print("STUDY ROWS \(tag): \(out)")
    }

    func test27_planAhead() {
        launch(on: "2026-12-21")
        dismissTour()
        if let d = hittableButton("Done") { d.tap() }
        tapButton("Go to week")
        Thread.sleep(forTimeInterval: 1.2)
        snap("27a-go-to-week")
        dumpAll("go to week")
        for l in ["Done", "Close", "Cancel"] { if let b = hittableButton(l) { b.tap(); break } }
        Thread.sleep(forTimeInterval: 0.8)
        for i in 1...3 {
            tapButton("Next week")
            Thread.sleep(forTimeInterval: 1.2)
            _ = openCard("Frank")
            frankRows("ahead \(i)")
            scrollCard("Frank", shot: "27b-ahead-\(i)", pages: 2)
        }
        tapButton("This Week")
        Thread.sleep(forTimeInterval: 1.2)
        // potluck
        _ = openCard("Church")
        smartAdd("Church potluck Sunday January 10, bring a casserole", card: "Church", shot: "27c-potluck")
        for l in ["Moved OK"] { if let b = hittableButton(l) { snap("27c2-potluck-alert"); b.tap() } }
        if let b = hittableButton("Don't Hide") { snap("27c3-potluck-hide"); b.tap() }
        if let b = hittableButton("Done") { b.tap(); Thread.sleep(forTimeInterval: 0.8) }
        snap("27d-church")
        // skip PT this week
        _ = openCard("Frank")
        let pt = app.staticTexts["PT exercises"].firstMatch
        if pt.exists && scrollIntoView(pt) {
            pt.swipeLeft()
            Thread.sleep(forTimeInterval: 1)
            snap("27e-pt-swiped")
            dumpAll("pt swiped")
            let skip = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Skip PT'")).firstMatch
            if skip.exists && skip.isHittable { skip.tap(); Thread.sleep(forTimeInterval: 1.2); snap("27f-pt-skipped"); dumpAll("pt skipped") }
        }
        frankRows("this week after skip")
        scrollCard("Frank", shot: "27g-frank-after-skip", pages: 4)
        tapButton("Next week")
        Thread.sleep(forTimeInterval: 1.2)
        frankRows("next week after skip")
        scrollCard("Frank", shot: "27h-next-week-after-skip", pages: 3)
        tapButton("This Week")
    }

    func test28_fixPotluckConfirmSkip() {
        launch(on: "2026-12-21")
        dismissTour()
        if let d = hittableButton("Done") { d.tap() }
        _ = openCard("Frank")
        let pt = app.staticTexts["PT exercises"].firstMatch
        if pt.exists { scrollIntoView(pt) }
        snap("28a-pt-on-relaunch")
        frankRows("pt relaunch")
        if let c = hittableButton("Confirm skipping PT exercises") { c.tap(); Thread.sleep(forTimeInterval: 1); snap("28b-pt-confirmed") }
        else if !app.buttons["Undo skipping PT exercises"].exists && !app.staticTexts["Skipping this week"].exists {
            print("STUDY skip not kept; skipping again")
            if pt.exists && scrollIntoView(pt) {
                pt.swipeLeft(); Thread.sleep(forTimeInterval: 1)
                if let sk = hittableButton("Skip PT exercises This Week") { sk.tap(); Thread.sleep(forTimeInterval: 1.2) }
                if let c = hittableButton("Confirm skipping PT exercises") { c.tap(); Thread.sleep(forTimeInterval: 1) }
                snap("28b-pt-skipped-again")
            }
        }
        if pt.exists { scrollIntoView(pt) }
        snap("28c-pt-after-confirm")
        frankRows("pt after confirm")
        // close Frank, then put the potluck in Church
        let close = app.buttons["Close Frank"].firstMatch
        if close.exists { scrollIntoView(close); close.tap(); Thread.sleep(forTimeInterval: 1) }
        _ = openCard("Church")
        smartAdd("Church potluck Sunday January 10, bring a casserole", card: "Church", shot: "28d-potluck-church")
        if let b = hittableButton("Moved OK") { snap("28d2-potluck-alert"); b.tap() }
        if let b = hittableButton("Done") { b.tap(); Thread.sleep(forTimeInterval: 0.8) }
        let cc = app.buttons["Close Church"].firstMatch
        if cc.exists { scrollIntoView(cc); cc.tap(); Thread.sleep(forTimeInterval: 1) }
        // remove the one that went into Frank by mistake (week of Jan 4)
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1)
        tapButton("Next week"); Thread.sleep(forTimeInterval: 1.2)
        _ = openCard("Frank")
        deleteTask(startingWith: "Church potluck", shot: "28e-delete-stray-potluck")
        snap("28f-jan4-after-delete")
        frankRows("jan4 after delete")
        _ = openCard("Church")
        let pl = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Church potluck'")).firstMatch
        if pl.exists { scrollIntoView(pl) }
        snap("28g-jan4-church")
        dumpAll("jan4 church")
        tapButton("This Week")
    }

    func test29_backJan11() {
        launch(on: "2027-01-11")
        Thread.sleep(forTimeInterval: 2)
        snap("29a-jan11-open")
        dumpAll("jan11 open")
        for tab in ["Done", "Goals", "Carried Over", "Left Behind"] {
            let b = app.buttons[tab].firstMatch
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.8); snap("29b-lastweek-\(tab)"); dumpAll("lastweek \(tab)")
                dragUp(); snap("29b-lastweek-\(tab)-2") }
        }
        if let d = hittableButton("Done") { d.tap(); Thread.sleep(forTimeInterval: 1) }
        dismissTour()
        snap("29c-jan11-main")
        _ = openCard("Frank")
        frankRows("jan11 frank")
        scrollCard("Frank", shot: "29d-jan11-frank", pages: 7)
        let close = app.buttons["Close Frank"].firstMatch
        if close.exists { scrollIntoView(close); close.tap(); Thread.sleep(forTimeInterval: 1) }
        _ = openCard("Church")
        snap("29e-jan11-church")
        dumpAll("jan11 church")
        tapButton("Previous week"); Thread.sleep(forTimeInterval: 1.2)
        snap("29f-week-jan4")
        frankRows("week jan4")
        _ = openCard("Church")
        let pl = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Church potluck'")).firstMatch
        if pl.exists { scrollIntoView(pl) }
        snap("29g-week-jan4-church")
        tapButton("Previous week"); Thread.sleep(forTimeInterval: 1.2)
        _ = openCard("Frank")
        frankRows("week dec28")
        let rf = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Refill'")).firstMatch
        if rf.exists { scrollIntoView(rf) }
        snap("29h-week-dec28-frank")
        tapButton("This Week"); Thread.sleep(forTimeInterval: 1)
        tapButton("Go to week"); Thread.sleep(forTimeInterval: 1.2)
        snap("29i-go-to-week")
        dumpAll("go to week jan")
    }
    func test30_jan11Rest() {
        launch(on: "2027-01-11")
        Thread.sleep(forTimeInterval: 2)
        snap("30a-jan11-open")
        if let c = hittableButton("Close") { c.tap(); Thread.sleep(forTimeInterval: 1) }
        dismissTour()
        snap("30c-jan11-main")
        _ = openCard("Frank")
        frankRows("jan11 frank")
        scrollCard("Frank", shot: "30d-jan11-frank", pages: 7)
        let close = app.buttons["Close Frank"].firstMatch
        if close.exists { scrollIntoView(close); close.tap(); Thread.sleep(forTimeInterval: 1) }
        _ = openCard("Church")
        snap("30e-jan11-church")
        dumpAll("jan11 church")
        tapButton("Previous week"); Thread.sleep(forTimeInterval: 1.2)
        snap("30f-week-jan4")
        frankRows("week jan4")
        _ = openCard("Church")
        let pl = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Church potluck'")).firstMatch
        if pl.exists { scrollIntoView(pl) }
        snap("30g-week-jan4-church")
        tapButton("Previous week"); Thread.sleep(forTimeInterval: 1.2)
        _ = openCard("Frank")
        frankRows("week dec28")
        let rf = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Refill'")).firstMatch
        if rf.exists { scrollIntoView(rf) }
        snap("30h-week-dec28-frank")
        tapButton("This Week"); Thread.sleep(forTimeInterval: 1)
        tapButton("Go to week"); Thread.sleep(forTimeInterval: 1.2)
        snap("30i-go-to-week")
        dumpAll("go to week jan")
        for l in ["Close"] { if let b = hittableButton(l) { b.tap(); Thread.sleep(forTimeInterval: 1) } }
        // goal 10: the icon
        tapButton("Settings"); Thread.sleep(forTimeInterval: 1.2)
        snap("30j-settings-icon")
        let tq = app.buttons["Tasquel"].firstMatch
        if tq.exists { tq.tap(); Thread.sleep(forTimeInterval: 1.5); snap("30k-icon-tasquel-tapped"); dumpAll("icon tapped")
            allowSystemAlert("OK"); Thread.sleep(forTimeInterval: 1); snap("30l-after-icon-alert") }
        dragUp()
        snap("30m-settings-icon-2")
        if let d = app.buttons.matching(identifier: "checkmark").allElementsBoundByIndex.last(where: { $0.isHittable }) { d.tap() }
        Thread.sleep(forTimeInterval: 1)
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 2)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(shotDir)/30n-home-screen.png"))
        app.activate()
        Thread.sleep(forTimeInterval: 1.5)
        snap("30o-final-main")
    }
}
