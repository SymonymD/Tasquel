import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-ruth-dates"
    var app: XCUIApplication!
    let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()

    /// The launch arguments, with the app's clock on `day` (yyyy-MM-dd).
    static func arguments(on day: String) -> [String] {
        ["-isolatedDataID", dataID, "-smartAddRules", "-fakeCalendar", "-fakeLinkNames", "-demoRollUp", "-demoToday", day]
    }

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

    /// Watch the tour all the way through, slowly, one page at a time.
    func test01_tour() {
        app.launch()
        snap("01a-tour-page1")
        for i in 2...6 {
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 3) && next.isHittable {
                Thread.sleep(forTimeInterval: 1.5)
                next.tap()
                snap("01a-tour-page\(i)")
            } else {
                // Last page: whatever the big button says
                let buttons = app.buttons.allElementsBoundByIndex.map { $0.label }
                print("REVIEW: last tour page buttons: \(buttons)")
                break
            }
        }
    }

    /// The tour comes back until it's finished: page through it to Let's Go!.
    func finishTour() {
        for _ in 0..<6 {
            let go = app.buttons["Let's Go!"]
            if go.exists && go.isHittable { go.tap(); Thread.sleep(forTimeInterval: 1); return }
            let next = app.buttons["Next"]
            if next.waitForExistence(timeout: 3) { next.tap(); Thread.sleep(forTimeInterval: 0.8) } else { return }
        }
    }

    func labels() -> [String] { app.buttons.allElementsBoundByIndex.map { $0.label } }

    /// Finish the tour, then look at the main screen and at Edit.
    func test02_mainAndEdit() {
        app.launch()
        finishTour()
        snap("01b-main-screen")
        let edit = app.buttons["Edit"]
        if edit.waitForExistence(timeout: 3) { edit.tap() }
        snap("01c-edit-mode")
        print("REVIEW: edit buttons \(labels())")
    }

    /// Goal 1: a place for Home things.
    func test03_addHome() {
        app.launch()
        finishTour()
        app.buttons["Edit"].tap()
        let add = app.buttons["Add Category"]
        XCTAssert(add.waitForExistence(timeout: 3))
        add.tap()
        snap("01d-add-category-sheet")
        app.buttons["Study, Added"].swipeUp()
        snap("01d2-saved-categories-scrolled")
        print("REVIEW: saved \(labels().filter { $0.contains(",") })")
        app.swipeDown(velocity: .slow)
        Thread.sleep(forTimeInterval: 0.5)
        let create = app.buttons["Create New Category"]
        if create.exists && create.isHittable { create.tap() }
        snap("01d3-create-new")
        print("REVIEW: create buttons \(labels())")
        print("REVIEW: fields \(app.textFields.allElementsBoundByIndex.map { $0.label + "|" + ($0.placeholderValue ?? "") })")
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 2) {
            field.tap()
            field.typeText("Home")
            snap("01e-typed-home")
        }
    }

    func dismissKeyboardTip() {
        let cont = app.buttons["Continue"]
        if cont.exists && cont.isHittable { cont.tap(); Thread.sleep(forTimeInterval: 0.5) }
    }

    /// Goal 1: Home and Health.
    func test04_homeAndHealth() {
        app.launch()
        finishTour()
        app.buttons["Edit"].tap()
        let add = app.buttons["Add Category"]
        XCTAssert(add.waitForExistence(timeout: 3))
        add.tap()
        for (i, name) in ["Health"].enumerated() {
            let create = app.buttons["Create New Category"]
            if create.waitForExistence(timeout: 3) { create.tap() }
            dismissKeyboardTip()
            let field = app.textFields["Category name"]
            XCTAssert(field.waitForExistence(timeout: 3))
            field.tap()
            field.typeText(name)
            snap("01f-typed-\(name)")
            let addButtons = app.buttons.matching(identifier: "Add Category")
            let formAdd = addButtons.element(boundBy: addButtons.count - 1)
            formAdd.tap()
            snap("01g-added-\(i)-\(name)")
        }
        let done = app.buttons["Done"].firstMatch
        if done.exists { done.tap() }
        Thread.sleep(forTimeInterval: 1)
        let doneEditing = app.buttons["Done Editing"]
        if doneEditing.exists && doneEditing.isHittable { doneEditing.tap() }
        snap("01h-main-with-home-health")
        print("REVIEW: main \(labels())")
    }

    func fields() -> [String] {
        app.textFields.allElementsBoundByIndex.map { "TF:" + $0.identifier + "|" + ($0.placeholderValue ?? "") + "|" + (($0.value as? String) ?? "") }
        + app.textViews.allElementsBoundByIndex.map { "TV:" + $0.identifier + "|" + ($0.placeholderValue ?? "") + "|" + (($0.value as? String) ?? "") }
    }

    /// Goal 2: open the Health card and look at how to add.
    func test05_openHealth() {
        app.launch()
        finishTour()
        snap("02a-main-before-adding")
        let health = app.buttons["Open Health, no tasks yet"]
        XCTAssert(health.waitForExistence(timeout: 3))
        health.tap()
        Thread.sleep(forTimeInterval: 1.5)
        snap("02b-health-open")
        print("REVIEW: open buttons \(labels())")
        print("REVIEW: fields \(fields())")
    }

    /// Types slowly, a few characters at a time, like a one-finger typist.
    func slowType(_ text: String, into el: XCUIElement) {
        var chunk = ""
        for ch in text {
            chunk.append(ch)
            if chunk.count >= 6 { el.typeText(chunk); chunk = ""; Thread.sleep(forTimeInterval: 0.15) }
        }
        if !chunk.isEmpty { el.typeText(chunk) }
    }

    func openCard(_ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name),")).firstMatch
        if card.waitForExistence(timeout: 3) { card.tap(); Thread.sleep(forTimeInterval: 1.5) }
    }

    /// Goal 2: tap Add Task in Health and look.
    func test06_addTaskLook() {
        app.launch()
        finishTour()
        openCard("Health")
        app.buttons["Add task"].tap()
        Thread.sleep(forTimeInterval: 1)
        dismissKeyboardTip()
        snap("02c-add-task-open")
        print("REVIEW: add buttons \(labels())")
        print("REVIEW: fields \(fields())")
        let field = app.textFields.count > 0 ? app.textFields.firstMatch : app.textViews.firstMatch
        slowType("Remind me to call the pharmacy on Wednesday", into: field)
        Thread.sleep(forTimeInterval: 1)
        snap("02d-phrase1-typed")
        print("REVIEW: typed buttons \(labels())")
        print("REVIEW: fields \(fields())")
    }

    /// Types a phrase into the card's Add Task field and taps the sparkles (Smart Add).
    func smartAdd(_ phrase: String, shot: String) {
        let field = app.textFields["Add task"]
        if !field.waitForExistence(timeout: 3) {
            let add = app.buttons["Add task"]
            if add.waitForExistence(timeout: 2) { add.tap(); Thread.sleep(forTimeInterval: 1) }
        }
        dismissKeyboardTip()
        field.tap()
        slowType(phrase, into: field)
        Thread.sleep(forTimeInterval: 0.6)
        snap("\(shot)-typed")
        let sparkles = app.buttons["Smart Add"]
        if sparkles.waitForExistence(timeout: 2) { sparkles.tap() } else { print("REVIEW: no Smart Add for \(phrase)") }
        Thread.sleep(forTimeInterval: 3.5)
        snap("\(shot)-added")
        print("REVIEW: after \(phrase): \(labels())")
        if goBackIfMoved {
            let back = app.buttons["Moved Back to This Week"]
            if back.exists && back.isHittable {
                back.tap()
                Thread.sleep(forTimeInterval: 1.5)
                snap("\(shot)-back-to-this-week")
            }
        }
    }
    var goBackIfMoved = false

    /// Goal 2: the first two phrases, with the sparkles, in Health.
    func test07_phrases1and2() {
        app.launch()
        finishTour()
        openCard("Health")
        app.buttons["Add task"].tap()
        Thread.sleep(forTimeInterval: 1)
        smartAdd("Remind me to call the pharmacy on Wednesday", shot: "02e-p01")
        smartAdd("Doctor appointment on the 14th at 10:30", shot: "02e-p02")
    }

    func closeAllCards() {
        let close = app.buttons["Close all cards"]
        if close.exists && close.isHittable { close.tap(); Thread.sleep(forTimeInterval: 1) }
    }

    /// Goal 2: phrases 3 to 10, with the sparkles, in Home.
    func test08_phrases3to10() {
        app.launch()
        finishTour()
        closeAllCards()
        openCard("Home")
        app.buttons["Add task"].tap()
        Thread.sleep(forTimeInterval: 1)
        let phrases = [
            "Bridge club every other Thursday",
            "Take out the recycling every Monday night",
            "Grandson's birthday December 19th",
            "Water the poinsettia every three days",
            "Pay the electric bill by the 20th",
            "Church bake sale next Saturday",
            "Get the car serviced in a month",
            "Call my sister the day after tomorrow",
        ]
        for (i, p) in phrases.enumerated() {
            smartAdd(p, shot: String(format: "02f-p%02d", i + 3))
        }
    }

    /// Goal 2: a few more of my own, the way I'd say them to Siri, and my usual slips.
    func test09_myOwnPhrases() {
        app.launch()
        finishTour()
        snap("02g-on-launch")
        goBackIfMoved = true
        closeAllCards()
        openCard("Home")
        snap("02g-home-this-week")
        app.buttons["Add task"].tap()
        Thread.sleep(forTimeInterval: 1)
        let phrases = [
            "Hair cut appointment Friday at 2",
            "Remind me to send the Christmas cards on December 10th",
            "Call the plumber on wensday",
            "Buy stamps tomorow",
            "Library books due thurs day",
        ]
        for (i, p) in phrases.enumerated() {
            smartAdd(p, shot: String(format: "02h-p%02d", i + 11))
        }
        closeAllCards()
        openCard("Health")
        app.buttons["Add task"].tap()
        Thread.sleep(forTimeInterval: 1)
        smartAdd("Remind me to pick up my prescription tomorrow at 3pm", shot: "02h-p16")
        closeAllCards()
        snap("02h-end")
    }

    /// Goal 3: "next week" and "next Monday".
    func test10_nextWeek() {
        app.launch()
        finishTour()
        closeAllCards()
        openCard("Home")
        app.buttons["Add task"].tap()
        Thread.sleep(forTimeInterval: 1)
        for (i, p) in ["Book the hair appointment next week", "Book the hair appointment next Monday"].enumerated() {
            let shot = "03\(["a", "b"][i])"
            smartAdd(p, shot: shot)
            let ok = app.buttons["Moved OK"]
            if ok.exists && ok.isHittable {
                ok.tap()
                Thread.sleep(forTimeInterval: 1.5)
                snap("\(shot)-after-ok")
                print("REVIEW: \(shot) after ok \(labels())")
                app.buttons["This Week"].tap()
                Thread.sleep(forTimeInterval: 1.5)
                snap("\(shot)-back-this-week")
                let field = app.textFields["Add task"]
                if !field.exists {
                    let add = app.buttons["Add task"]
                    if add.exists { add.tap(); Thread.sleep(forTimeInterval: 1) } else { openCard("Home"); app.buttons["Add task"].tap() }
                }
            }
        }
    }

    func relaunch() {
        app.terminate()
        app.launch()
        finishTour()
        closeAllCards()
    }

    func button(_ prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    /// Goal 4: what can I tap to fix things? Look at each control once.
    func test11_lookAtFixControls() {
        app.launch()
        finishTour()
        closeAllCards()
        openCard("Health")
        button("Change day of Call the pharmacy").tap()
        Thread.sleep(forTimeInterval: 1)
        snap("04a-change-day-pharmacy")
        print("REVIEW: 04a \(labels())")

        relaunch()
        openCard("Health")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'"))
        opts.element(boundBy: 1).tap()
        Thread.sleep(forTimeInterval: 1)
        snap("04b-options-doctor")
        print("REVIEW: 04b \(labels())")

        relaunch()
        openCard("Health")
        app.staticTexts["Doctor appointment on the 14th at 10:30"].press(forDuration: 1.2)
        Thread.sleep(forTimeInterval: 1)
        snap("04c-longpress-doctor")
        print("REVIEW: 04c \(labels())")

        relaunch()
        openCard("Health")
        app.staticTexts["Doctor appointment on the 14th at 10:30"].tap()
        Thread.sleep(forTimeInterval: 1)
        snap("04d-tap-doctor-name")
        print("REVIEW: 04d \(labels()) \(fields())")
    }

    /// Goal 4: the calendar button in the day row, and where Help is.
    func test12_addDateAndHelp() {
        app.launch()
        finishTour()
        closeAllCards()
        openCard("Health")
        button("Change day of Call the pharmacy").tap()
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Add a date"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("04e-add-a-date")
        print("REVIEW: 04e \(labels())")

        relaunch()
        app.buttons["Settings"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("04f-settings")
        print("REVIEW: 04f \(labels())")
        app.swipeUp()
        Thread.sleep(forTimeInterval: 0.8)
        snap("04f2-settings-scrolled")
        print("REVIEW: 04f2 \(labels())")
    }

    /// Help #1: I'm unsure what "Until" means for a date. Open How to Use Tasquel.
    func test13_help() {
        app.launch()
        finishTour()
        closeAllCards()
        app.buttons["Settings"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        let how = app.buttons["How to Use Tasquel"]
        for _ in 0..<4 where !how.isHittable { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5) }
        how.tap()
        Thread.sleep(forTimeInterval: 1.5)
        snap("04g-help-1")
        print("REVIEW: help \(labels())")
        for i in 2...12 {
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.6)
            snap("04g-help-\(i)")
        }
    }

    var taps = 0
    func tap(_ el: XCUIElement, _ what: String) {
        if el.waitForExistence(timeout: 3) {
            el.tap(); taps += 1
            Thread.sleep(forTimeInterval: 0.9)
        } else {
            print("REVIEW: MISSING \(what)")
        }
    }

    func rename(_ old: String, to new: String, shot: String) {
        tap(app.staticTexts[old], "name \(old)")
        let f = app.textFields["Task name"]
        if f.waitForExistence(timeout: 3) {
            f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count + 2))
            slowType(new, into: f)
            snap("\(shot)-renaming")
            f.typeText("\n")
            Thread.sleep(forTimeInterval: 1)
        } else { print("REVIEW: no Task name field for \(old)") }
    }

    /// Goal 4: fix the Health ones. Count taps.
    func test14_fixHealth() {
        app.launch()
        finishTour()
        closeAllCards()
        openCard("Health")
        // Pharmacy: I meant next Wednesday, the 9th.
        taps = 0
        tap(button("Change day of Call the pharmacy"), "change day")
        tap(app.buttons["Add a date"], "add a date")
        tap(app.buttons["Wednesday, December 9"], "Dec 9")
        snap("04h-pharmacy-dec9-picked")
        tap(app.buttons["Set"], "Set")
        snap("04h-pharmacy-set")
        print("REVIEW: pharmacy after Set \(labels())")
        let done = app.buttons["Done"]
        if done.exists && done.isHittable { tap(done, "Done") }
        snap("04h-pharmacy-done")
        print("REVIEW: pharmacy taps \(taps)")

        // Doctor: take the date words out of the name, then the 14th, One-Time.
        taps = 0
        rename("Doctor appointment on the 14th at 10:30", to: "Doctor appointment 10:30", shot: "04i-doctor")
        snap("04i-doctor-renamed")
        tap(button("Task options: Checkbox, Carry Over"), "doctor options")
        tap(app.buttons["One-Time"], "One-Time")
        tap(app.buttons["Add a date"], "add a date")
        tap(app.buttons["Monday, December 14"], "Dec 14")
        snap("04i-doctor-dec14-picked")
        let rep = button("Repeat")
        if rep.exists { rep.tap(); Thread.sleep(forTimeInterval: 0.8); snap("04i-repeat-menu"); print("REVIEW: repeat menu \(labels())")
            let never = app.buttons["Never"]; if never.exists { never.tap() } }
        tap(app.buttons["Set"], "Set")
        snap("04i-doctor-set")
        if done.exists && done.isHittable { tap(done, "Done") }
        snap("04i-doctor-done")
        print("REVIEW: doctor taps \(taps) \(labels())")
    }

    /// The options button (the icons at the end) on the same row as a task's name.
    func optionsButton(for name: String) -> XCUIElement {
        let t = app.staticTexts[name]
        guard t.waitForExistence(timeout: 3) else { print("REVIEW: no task \(name)"); return app.buttons["__none__"] }
        reveal(t)
        let y = t.frame.midY
        let all = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).allElementsBoundByIndex
        let best = all.min { abs($0.frame.midY - y) < abs($1.frame.midY - y) }
        return best ?? app.buttons["__none__"]
    }

    /// Scrolls a little at a time until the element is clear of the floating bottom bar.
    func reveal(_ el: XCUIElement) {
        for _ in 0..<6 where el.exists && el.frame.midY > 720 {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
            start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
            Thread.sleep(forTimeInterval: 0.6)
        }
    }

    func handleMoved(_ shot: String, back: Bool) {
        let ok = app.buttons["Moved OK"]
        if ok.waitForExistence(timeout: 1.5) {
            snap("\(shot)-moved")
            if back { tap(app.buttons["Moved Back to This Week"], "back") } else { tap(ok, "OK") }
        }
    }

    func pickDate(_ day: String, shot: String, oneTime: Bool = false, repeatEvery: String? = nil) {
        if oneTime { tap(app.buttons["One-Time"], "One-Time") }
        tap(app.buttons["Add a date"], "add a date")
        tap(app.buttons[day], day)
        if let r = repeatEvery { tap(button("Repeat"), "Repeat"); tap(app.buttons[r], r) }
        snap("\(shot)-picked")
        tap(app.buttons["Set"], "Set")
        snap("\(shot)-set")
    }

    func closePopover() {
        let done = app.buttons["Done"]
        if done.exists && done.isHittable { tap(done, "Done") }
    }

    /// Goal 4 and 6: fix the Home ones in this week, make a mistake and fix it.
    func test15_fixHomeThisWeek() {
        app.launch()
        finishTour()
        closeAllCards()
        openCard("Home")
        snap("04j-home-before")

        // Bridge club: every other Thursday. Look for a way.
        taps = 0
        tap(button("Change day of Bridge club"), "bridge day")
        tap(app.buttons["Repeating"], "Repeating")
        snap("04j-bridge-repeating")
        print("REVIEW: bridge options \(labels())")
        closePopover()
        snap("04j-bridge-done")
        print("REVIEW: bridge taps \(taps)")

        // Stamps: tomorrow, Thursday.
        taps = 0
        tap(optionsButton(for: "Buy stamps tomorrow"), "stamps options")
        tap(app.buttons["Thursday"], "Thursday")
        snap("04k-stamps-thursday")
        closePopover()
        print("REVIEW: stamps taps \(taps)")

        // Library books: a mistake, the 31st instead of the 3rd...
        taps = 0
        tap(optionsButton(for: "Library books due thurs day"), "library options")
        pickDate("Thursday, December 31", shot: "06a-library-wrong")
        closePopover()
        handleMoved("06a-library-wrong", back: true)
        snap("06a-library-wrong-done")
        print("REVIEW: library wrong taps \(taps) \(labels())")
        // ...and fixing it.
        taps = 0
        let change = button("Change date of Library books")
        tap(change, "library change date")
        snap("06b-library-change-tapped")
        print("REVIEW: change date shows \(labels())")
        if app.buttons["Add a date"].exists { tap(app.buttons["Add a date"], "add a date") }
        tap(app.buttons["Thursday, December 3"], "Dec 3")
        tap(app.buttons["Set"], "Set")
        closePopover()
        snap("06b-library-fixed")
        print("REVIEW: library fix taps \(taps)")

        // Plumber: next Wednesday, the 9th, on that day.
        taps = 0
        tap(optionsButton(for: "Call the plumber on Wednesday"), "plumber options")
        pickDate("Wednesday, December 9", shot: "04l-plumber", oneTime: true)
        closePopover()
        handleMoved("04l-plumber", back: true)
        snap("04l-plumber-done")
        print("REVIEW: plumber taps \(taps)")
    }

    /// Goal 4 and 6 in next week: my sister, the electric bill, the birthday; take a date off the car.
    func test16_fixNextWeek() {
        app.launch()
        finishTour()
        closeAllCards()
        // Library books: a mistake, the 31st instead of the 3rd...
        openCard("Home")
        taps = 0
        tap(optionsButton(for: "Library books due thurs day"), "library options")
        pickDate("Thursday, December 31", shot: "06a-library-wrong")
        closePopover()
        handleMoved("06a-library-wrong", back: true)
        snap("06a-library-wrong-done")
        print("REVIEW: library wrong taps \(taps)")
        // ...and fixing it.
        taps = 0
        let change = button("Change date of Library books")
        reveal(change)
        tap(change, "library change date")
        snap("06b-library-change-tapped")
        print("REVIEW: change date shows \(labels())")
        if app.buttons["Add a date"].exists { tap(app.buttons["Add a date"], "add a date") }
        tap(app.buttons["Thursday, December 3"], "Dec 3")
        tap(app.buttons["Set"], "Set")
        closePopover()
        snap("06b-library-fixed")
        print("REVIEW: library fix taps \(taps)")
        closeAllCards()

        tap(app.buttons["Next week"], "next week")
        snap("04m-next-week-main")
        openCard("Home")
        snap("04m-next-week-home")
        print("REVIEW: next week home \(labels())")

        // Sister: the day after tomorrow, Friday the 4th.
        taps = 0
        rename("Call my sister the day after", to: "Call my sister", shot: "04n-sister")
        tap(button("Change day of Call my sister"), "sister day")
        pickDate("Friday, December 4", shot: "04n-sister")
        closePopover()
        handleMoved("04n-sister", back: false)
        snap("04n-sister-done")
        print("REVIEW: sister taps \(taps) week \(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Week of'")).firstMatch.label)")
        if !app.staticTexts["Week of Dec 7"].exists {
            tap(app.buttons["This Week"], "this week"); tap(app.buttons["Next week"], "next week")
            if !app.buttons["Add task"].exists { openCard("Home") }
        }

        // Electric bill by the 20th.
        taps = 0
        tap(optionsButton(for: "Pay the electric bill by the 20th"), "bill options")
        pickDate("Sunday, December 20", shot: "04o-bill")
        closePopover()
        handleMoved("04o-bill", back: false)
        snap("04o-bill-done")
        print("REVIEW: bill taps \(taps)")

        // Grandson's birthday, every year.
        taps = 0
        tap(optionsButton(for: "Grandson's birthday December 19th"), "birthday options")
        pickDate("Saturday, December 19", shot: "04p-birthday", repeatEvery: "Every Year")
        closePopover()
        handleMoved("04p-birthday", back: false)
        snap("04p-birthday-done")
        print("REVIEW: birthday taps \(taps)")

        // Take the date off the car service entirely.
        taps = 0
        let car = button("Change date of Get the car serviced")
        if !car.exists { app.swipeUp(); Thread.sleep(forTimeInterval: 0.6) }
        tap(car, "car change date")
        snap("06c-car-change-date")
        print("REVIEW: car date \(labels())")
    }

    func cancelIfStuck() {
        let c = app.buttons["Cancel"]
        if c.exists && c.isHittable { c.tap(); Thread.sleep(forTimeInterval: 0.6) }
        closePopover()
    }

    /// Goal 4 continued (next week), my sister workaround, goal 5 (see my week), goal 8 (speed).
    func test17_nextWeekAndSeeWeek() {
        app.launch()
        finishTour()
        closeAllCards()
        tap(app.buttons["Next week"], "next week")
        openCard("Home")

        // Sister: the calendar here won't let me pick Friday the 4th. Delete it instead.
        let sister = app.staticTexts["Call my sister the day after"]
        reveal(sister)
        sister.swipeLeft()
        Thread.sleep(forTimeInterval: 1)
        snap("04q-sister-swiped")
        print("REVIEW: sister swipe \(labels().suffix(8))")
        let del = app.buttons["Delete"]
        if del.exists && del.isHittable { del.tap(); Thread.sleep(forTimeInterval: 1); snap("04q-sister-deleted") }

        // Electric bill by the 20th.
        taps = 0
        tap(optionsButton(for: "Pay the electric bill by the 20th"), "bill options")
        pickDate("Sunday, December 20", shot: "04o-bill")
        closePopover(); cancelIfStuck()
        handleMoved("04o-bill", back: false)
        snap("04o-bill-done")
        print("REVIEW: bill taps \(taps)")

        // Grandson's birthday, every year.
        taps = 0
        tap(optionsButton(for: "Grandson's birthday December 19th"), "birthday options")
        pickDate("Saturday, December 19", shot: "04p-birthday", repeatEvery: "Every Year")
        closePopover(); cancelIfStuck()
        handleMoved("04p-birthday", back: false)
        snap("04p-birthday-done")
        print("REVIEW: birthday taps \(taps)")

        // Goal 6: take the date off the car service entirely.
        let car = button("Change date of Get the car serviced")
        reveal(car)
        tap(car, "car change date")
        snap("06c-car-change-date")
        print("REVIEW: car date \(labels().suffix(12))")
        cancelIfStuck()
        tap(optionsButton(for: "Get the car serviced"), "car options")
        snap("06c-car-options")
        let anyDay = app.buttons["Any day"]
        if anyDay.exists && anyDay.isHittable { tap(anyDay, "Any day"); snap("06c-car-any-day") }
        closePopover()
        snap("06c-car-done")

        // Back to this week: my sister, the quick way (goal 8, count taps).
        closeAllCards()
        tap(app.buttons["This Week"], "This Week")
        taps = 0
        openCard("Home"); taps += 1
        tap(app.buttons["Add task"], "Add task")
        smartAdd("Call my sister Friday", shot: "08a-sister-friday"); taps += 1
        print("REVIEW: speed taps \(taps)")

        // Goal 5: see my week.
        closeAllCards()
        snap("05a-this-week-cards")
        tap(app.buttons["Week days"], "week drop-down")
        snap("05b-week-dropdown")
        print("REVIEW: dropdown \(labels())")
        app.swipeUp(); Thread.sleep(forTimeInterval: 0.6)
        snap("05b2-week-dropdown-scrolled")
    }

    func closeWhateverOpened(_ shot: String) {
        snap("\(shot)-opened")
        print("REVIEW: \(shot) opened \(labels())")
        for name in ["Done", "Close", "OK", "Not Now"] {
            let b = app.buttons[name]
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 1); break }
        }
        snap("\(shot)-main")
    }

    func lookAtWeek(_ shot: String) {
        Thread.sleep(forTimeInterval: 1.5)
        let days = app.buttons["Week days"]
        if days.waitForExistence(timeout: 3) { days.tap() }
        if !app.buttons["Dates"].waitForExistence(timeout: 3) { days.tap(); _ = app.buttons["Dates"].waitForExistence(timeout: 3) }
        Thread.sleep(forTimeInterval: 1)
        snap("\(shot)-dates")
        print("REVIEW: \(shot) dates \(labels())")
        if app.buttons["Dates"].exists { days.tap(); Thread.sleep(forTimeInterval: 1.2) }
    }

    /// Goal 7 again: Monday Dec 7 (the week list), Monday Dec 14, Saturday Dec 19.
    func test19_comingBackAgain() {
        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 2)
        closeWhateverOpened("07d-dec07")
        lookAtWeek("07d-dec07")
        openCard("Home"); snap("07d-dec07-home"); closeAllCards()
        app.terminate()

        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 2)
        closeWhateverOpened("07b-dec14")
        lookAtWeek("07b-dec14")
        openCard("Health"); snap("07b-dec14-health"); closeAllCards()
        openCard("Home"); snap("07b-dec14-home"); closeAllCards()
        app.terminate()

        launch(on: "2026-12-19")
        Thread.sleep(forTimeInterval: 2)
        closeWhateverOpened("07c-dec19")
        lookAtWeek("07c-dec19")
        openCard("Home"); snap("07c-dec19-home"); closeAllCards()
    }

    /// Goal 5 (next week in the drop-down) and goal 7 (coming back on later days).
    func test18_comingBack() {
        app.launch()
        finishTour()
        closeAllCards()
        let days = app.buttons["Week days"]
        days.tap(); Thread.sleep(forTimeInterval: 1.2)
        let list = app.staticTexts["Call my sister"]
        (list.exists ? list : app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'due this week'")).firstMatch).swipeLeft()
        Thread.sleep(forTimeInterval: 1.2)
        snap("05c-dropdown-next-week")
        print("REVIEW: 05c \(labels())")
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'due'")).firstMatch.swipeLeft()
        Thread.sleep(forTimeInterval: 1.2)
        snap("05d-dropdown-week-after")
        app.terminate()

        launch(on: "2026-12-07")
        Thread.sleep(forTimeInterval: 2)
        closeWhateverOpened("07a-dec07")
        lookAtWeek("07a-dec07")
        openCard("Home"); snap("07a-dec07-home"); closeAllCards()
        openCard("Health"); snap("07a-dec07-health"); closeAllCards()
        app.terminate()

        launch(on: "2026-12-14")
        Thread.sleep(forTimeInterval: 2)
        closeWhateverOpened("07b-dec14")
        lookAtWeek("07b-dec14")
        openCard("Health"); snap("07b-dec14-health"); closeAllCards()
        openCard("Home"); snap("07b-dec14-home"); closeAllCards()
        app.terminate()

        launch(on: "2026-12-19")
        Thread.sleep(forTimeInterval: 2)
        closeWhateverOpened("07c-dec19")
        lookAtWeek("07c-dec19")
        openCard("Home"); snap("07c-dec19-home"); closeAllCards()
    }
}
