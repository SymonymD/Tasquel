import XCTest

/// A first-time user's session in Tasquel, for /switcher-study.
/// Every test launches with the same throwaway data, so each run continues where the
/// last one left off.
final class SwitcherTests: XCTestCase {
    static let dataID = "switcher-zoe-1207"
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

    /// Taps a button by label even when another frame overlaps it (taps its center).
    @discardableResult
    func tapAt(_ label: String, timeout: TimeInterval = 3) -> Bool {
        let b = app.buttons[label].firstMatch
        if b.waitForExistence(timeout: timeout) {
            if b.isHittable { b.tap() } else { b.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
            return true
        }
        print("REVIEW: no button '\(label)'")
        return false
    }

    func test00_firstLaunch() {
        app.launch()
        snap("00-first-launch")
        // Skim the tour: tap whatever moves it forward, a page at a time.
        for i in 1...8 {
            var tapped = false
            for label in ["Next", "Continue", "Get Started"] {
                let b = app.buttons[label].firstMatch
                if b.exists && b.isHittable { b.tap(); tapped = true; break }
            }
            if !tapped { break }
            snap("00-tour-\(i)")
        }
        dismissTour()
        snap("00-main")
    }

    func test01_cards() {
        app.launch()
        dismissTour()
        snap("01a-start")
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1)
        snap("01b-edit-mode")
        if tapAt("Add Category") {
            snap("01c-add-category-sheet")
            tapAt("Create New Category")
            snap("01d-create-new")
            let field = app.textFields.firstMatch
            if field.waitForExistence(timeout: 3) {
                field.tap()
                field.typeText("Bio 401")
                snap("01e-typed-bio")
            }
            for b in app.sheets.firstMatch.buttons.allElementsBoundByIndex { print("REVIEW: sheet button '\(b.label)' id '\(b.identifier)'") }
        }
    }

    /// Taps the first menu item whose label matches one of the candidates (case-insensitive contains).
    @discardableResult
    func pickMenuItem(_ candidates: [String]) -> String? {
        for c in candidates {
            let q = app.buttons.matching(NSPredicate(format: "label ==[c] %@", c))
            if q.count > 0 { let b = q.firstMatch; if b.isHittable { b.tap() } else { b.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }; return c }
        }
        for c in candidates {
            let q = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", c))
            if q.count > 0 { let b = q.firstMatch; let l = b.label; if b.isHittable { b.tap() } else { b.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }; return l }
        }
        return nil
    }

    func test01b_iconMenu() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1)
        tapAt("Add Category")
        tapAt("Create New Category")
        tapAt("Icon: Folder")
        snap("01f-icon-menu")
        for b in app.buttons.allElementsBoundByIndex { print("REVIEW: btn '\(b.label)' id '\(b.identifier)'") }
        app.swipeUp()
        snap("01g-icon-menu-scrolled")
        for b in app.buttons.allElementsBoundByIndex { print("REVIEW: btn2 '\(b.label)'") }
    }

    /// The sheet's own Add Category button (not the bottom bar's +).
    func tapSheetAddCategory() -> Bool {
        let q = app.buttons.matching(NSPredicate(format: "label == 'Add Category'"))
        for b in q.allElementsBoundByIndex where b.frame.width > 70 && b.frame.minY < 760 {
            b.tap(); return true
        }
        print("REVIEW: no sheet Add Category button")
        return false
    }

    func addCategory(_ name: String, emoji: String?, fallbackIcon: String, step: String) {
        let field = app.textFields["Category name"].firstMatch
        if !field.waitForExistence(timeout: 3) { print("REVIEW: no name field"); return }
        field.tap()
        field.typeText(name)
        let iconButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).firstMatch
        if iconButton.waitForExistence(timeout: 2) {
            iconButton.tap()
            Thread.sleep(forTimeInterval: 0.6)
            if let emoji = emoji, pickMenuItem(["Choose Emoji…"]) != nil {
                Thread.sleep(forTimeInterval: 1.2)
                snap("\(step)-emoji-picker")
                for t in app.textFields.allElementsBoundByIndex { print("REVIEW: tf '\(t.placeholderValue ?? "")' val '\(t.value ?? "")' focus? \(t.hasFocus)") }
                app.typeText(emoji)
                Thread.sleep(forTimeInterval: 1.0)
                snap("\(step)-emoji-typed")
            } else {
                _ = pickMenuItem([fallbackIcon])
            }
        }
        Thread.sleep(forTimeInterval: 0.6)
        snap("\(step)-before-add")
        print("REVIEW: icon now '\(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon:'")).firstMatch.label)'")
        _ = tapSheetAddCategory()
        Thread.sleep(forTimeInterval: 0.8)
        snap("\(step)-added")
    }

    func test02_buildCards() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1)
        tapAt("Add Category")
        tapAt("Create New Category")
        addCategory("Bio 401", emoji: "🧬", fallbackIcon: "Nature", step: "02a-bio")
    }

    func test02b_moreCards() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1)
        tapAt("Add Category")
        tapAt("Create New Category")
        addCategory("Organic Chem", emoji: "🧪", fallbackIcon: "Tools", step: "02b-orgo")
        addCategory("Stats", emoji: "📊", fallbackIcon: "Ideas", step: "02c-stats")
        addCategory("Life", emoji: "🌿", fallbackIcon: "Nature", step: "02d-life")
        tapAt("Done")  // the sheet's checkmark
        Thread.sleep(forTimeInterval: 1)
        snap("02e-cards-after-sheet")
        tapAt("Delete Errands")
        Thread.sleep(forTimeInterval: 0.8)
        snap("02f-delete-errands-dialog")
        for b in app.buttons.allElementsBoundByIndex where b.frame.minY > 0 { print("REVIEW: dlg '\(b.label)' \(b.frame)") }
        for t in app.staticTexts.allElementsBoundByIndex { print("REVIEW: txt '\(t.label)'") }
    }

    func deleteCard(_ name: String, snapName: String?) {
        tapAt("Delete \(name)")
        Thread.sleep(forTimeInterval: 0.8)
        if let n = snapName {
            snap(n)
            for b in app.buttons.allElementsBoundByIndex where b.identifier != "minus.circle.fill" && !b.label.hasPrefix("Pin ") { print("REVIEW: dlg '\(b.label)' \(b.frame)") }
            for t in app.staticTexts.allElementsBoundByIndex where t.label.count > 3 { print("REVIEW: txt '\(t.label)'") }
        }
        let confirm = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Delete' AND identifier != 'minus.circle.fill'"))
        for b in confirm.allElementsBoundByIndex where b.isHittable && b.identifier != "minus.circle.fill" {
            print("REVIEW: confirming with '\(b.label)'")
            b.tap(); break
        }
        Thread.sleep(forTimeInterval: 0.8)
    }

    func test02c_trimCards() {
        app.launch()
        dismissTour()
        tapButton("Edit")
        Thread.sleep(forTimeInterval: 1)
        deleteCard("Errands", snapName: "02g-delete-dialog")
        snap("02h-after-delete-errands")
        deleteCard("Fitness", snapName: nil)
        deleteCard("Study", snapName: nil)
        deleteCard("Appointments", snapName: nil)
        snap("02i-trimmed")
        tapAt("Done Editing")
        Thread.sleep(forTimeInterval: 1)
        snap("02j-my-cards")
    }

    /// The hierarchy is already saved by snap(); this is kept as a no-op.
    func dumpTexts(_ tag: String) {}

    func test03_settings() {
        app.launch()
        dismissTour()
        // Try changing Work's icon first: open the card and look around.
        tapAt("Open Work, no tasks yet")
        Thread.sleep(forTimeInterval: 1)
        snap("03a-work-open")
        dumpTexts("work")
        tapAt("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        snap("03b-settings-top")
        dumpTexts("set1")
        app.swipeUp()
        snap("03c-settings-2")
        dumpTexts("set2")
        app.swipeUp()
        snap("03d-settings-3")
        dumpTexts("set3")
        app.swipeUp()
        snap("03e-settings-4")
        dumpTexts("set4")
    }

    /// Taps an alert button wherever it shows (in the app or from SpringBoard).
    func tapAnyAlert(_ labels: [String] = ["OK", "Allow"]) -> String? {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for _ in 0..<4 {
            for l in labels {
                if app.alerts.buttons[l].exists { let t = app.alerts.firstMatch.label; app.alerts.buttons[l].tap(); return "app:\(t)" }
                if springboard.alerts.buttons[l].exists { let t = springboard.alerts.firstMatch.label; springboard.alerts.buttons[l].tap(); return "sb:\(t)" }
            }
            Thread.sleep(forTimeInterval: 0.5)
        }
        return nil
    }

    func showHomeScreen(_ name: String) {
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 1.5)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let icon = springboard.icons["Tasquel"]
        var tries = 0
        while tries < 3 && !(icon.exists && icon.isHittable) { springboard.swipeLeft(); Thread.sleep(forTimeInterval: 0.8); tries += 1 }
        Thread.sleep(forTimeInterval: 0.8)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(shotDir)/\(name).png"))
        if icon.exists { try? icon.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(shotDir)/\(name)-icon.png")) }
        app.activate()
        Thread.sleep(forTimeInterval: 1.5)
    }


    func tapAppearance(_ name: String) {
        let q = app.buttons.matching(NSPredicate(format: "(label == %@ OR label BEGINSWITH %@) AND NOT (identifier BEGINSWITH 'App Icon')", name, name + ","))
        let b = q.firstMatch
        if b.waitForExistence(timeout: 3) {
            if !b.isHittable { app.swipeDown(); Thread.sleep(forTimeInterval: 0.5) }
            b.tap()
        } else { print("REVIEW: no appearance \(name)") }
    }

    func test04_look() {
        app.launch()
        dismissTour()
        showHomeScreen("04a-home-before")
        tapAt("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        // See every icon in the carousel
        let carousel = app.otherElements["App Icon Carousel"].exists ? app.otherElements["App Icon Carousel"] : app.scrollViews["App Icon Carousel"]
        print("REVIEW: carousel exists \(carousel.exists)")
        if carousel.exists { carousel.swipeLeft(); Thread.sleep(forTimeInterval: 0.6) }
        else { app.buttons["App Icon Notepad"].firstMatch.swipeLeft() }
        snap("04b-icons-scrolled")
        dumpTexts("icons")
        // Retro look
        tapAppearance("Retro")
        Thread.sleep(forTimeInterval: 1.5)
        print("REVIEW: alert after Retro: \(tapAnyAlert() ?? "none")")
        Thread.sleep(forTimeInterval: 1)
        snap("04c-retro-settings")
        dumpTexts("retro")
        app.swipeUp()
        snap("04d-retro-settings-2")
        dumpTexts("retro2")
    }

    func openCard(_ name: String) {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(name)")).firstMatch
        if b.waitForExistence(timeout: 3) { b.tap(); Thread.sleep(forTimeInterval: 1) } else { print("REVIEW: can't open \(name)") }
    }


    /// The text input that has the keyboard (text view or field).
    func focusedField() -> XCUIElement {
        let pred = NSPredicate(format: "hasKeyboardFocus == true")
        for _ in 0..<8 {
            let tv = app.textViews.matching(pred).firstMatch
            if tv.exists { return tv }
            let tf = app.textFields.matching(pred).firstMatch
            if tf.exists { return tf }
            Thread.sleep(forTimeInterval: 0.5)
        }
        print("REVIEW: no focused field; using first text view")
        return app.textViews.firstMatch
    }

    func test05_dump() {
        app.launch()
        dismissTour()
        openCard("Life")
        snap("05a-life-open")
        tapAt("Add task")
        Thread.sleep(forTimeInterval: 1)
        snap("05b-add-field")
        let field = focusedField()
        let lines = ["Orgo problem set due Fri 11:59pm", "Bio lab report by Dec 15", "Stats final Dec 17 9am", "Shift Sat 7am", "Shift Sun 8am", "Email Prof Kim re: extension"]
        for (i, line) in lines.enumerated() {
            field.typeText(line + "\n")
            Thread.sleep(forTimeInterval: 3.0)
            snap("05c-line\(i+1)")
        }
        // Done typing: tap the keyboard-down button if present
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("05d-life-after-dump")
        app.swipeUp()
        snap("05e-life-after-dump-scrolled")
    }

    func closeSettings() {
        let done = app.buttons.matching(NSPredicate(format: "label ==[c] 'Done' OR label ==[c] '[DONE]'")).firstMatch
        if done.exists { done.tap() } else { print("REVIEW: no settings done") }
        Thread.sleep(forTimeInterval: 1.2)
    }

    func pickIcon(_ name: String) {
        let b = app.buttons["App Icon \(name)"].firstMatch
        if !b.waitForExistence(timeout: 3) { print("REVIEW: no icon \(name)"); return }
        var n = 0
        while !b.isHittable && n < 3 { app.scrollViews["App Icon Carousel"].swipeLeft(); n += 1; Thread.sleep(forTimeInterval: 0.5) }
        b.tap()
        Thread.sleep(forTimeInterval: 1.2)
        print("REVIEW: alert after icon \(name): \(tapAnyAlert() ?? "none")")
    }

    func test04b_lookFollows() {
        app.launch()
        dismissTour()
        snap("04e-main-retro")
        showHomeScreen("04f-home-retro")
        tapAt("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        tapAppearance("SEASONAL")
        tapAppearance("Seasonal")
        Thread.sleep(forTimeInterval: 1.5)
        print("REVIEW: alert after Seasonal: \(tapAnyAlert() ?? "none")")
        snap("04g-settings-seasonal")
        closeSettings()
        snap("04h-main-seasonal")
        showHomeScreen("04i-home-seasonal")
        // Back to Retro, then pick an icon by hand
        tapAt("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        tapAppearance("Retro")
        Thread.sleep(forTimeInterval: 1.5)
        print("REVIEW: alert after Retro again: \(tapAnyAlert() ?? "none")")
        pickIcon("Light")
        snap("04j-retro-light-icon")
        // Does a manual icon follow a look change? Try Dark, then Retro again.
        tapAppearance("DARK")
        Thread.sleep(forTimeInterval: 1.5)
        print("REVIEW: alert after Dark with manual icon: \(tapAnyAlert() ?? "none")")
        snap("04k-dark-manual-icon")
        tapAppearance("Retro")
        Thread.sleep(forTimeInterval: 1.5)
        print("REVIEW: alert after Retro with manual icon: \(tapAnyAlert() ?? "none")")
        snap("04l-retro-final-settings")
        closeSettings()
        showHomeScreen("04m-home-final")
        snap("04n-main-final")
    }

    func test04c_manualIcon() {
        app.launch()
        dismissTour()
        tapAt("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        // See the iOS confirmation once
        let b = app.buttons["App Icon Goal"].firstMatch
        if b.waitForExistence(timeout: 3) {
            var n = 0
            while !b.isHittable && n < 3 { app.scrollViews["App Icon Carousel"].swipeLeft(); n += 1; Thread.sleep(forTimeInterval: 0.5) }
            b.tap()
            Thread.sleep(forTimeInterval: 1.5)
            snap("04o-ios-icon-alert")
            print("REVIEW: goal alert: \(tapAnyAlert() ?? "none")")
        }
        pickIcon("Light")
        tapAppearance("Dark")
        Thread.sleep(forTimeInterval: 1.5)
        print("REVIEW: alert after Dark with manual icon: \(tapAnyAlert() ?? "none")")
        snap("04p-dark-manual-icon")
        closeSettings()
        showHomeScreen("04q-home-dark-manual")
        tapAt("Settings")
        Thread.sleep(forTimeInterval: 1.2)
        tapAppearance("Retro")
        Thread.sleep(forTimeInterval: 1.5)
        print("REVIEW: alert after Retro with manual icon: \(tapAnyAlert() ?? "none")")
        snap("04r-retro-final")
        closeSettings()
        snap("04s-main-final")
    }

    func scrollToHittable(_ e: XCUIElement, maxSwipes: Int = 4) {
        var n = 0
        while n < maxSwipes {
            if e.exists && e.isHittable && e.frame.midY > 180 && e.frame.midY < 700 { return }
            if e.exists && e.frame.midY >= 700 { app.swipeUp(velocity: .slow) } else { app.swipeDown(velocity: .slow) }
            n += 1
            Thread.sleep(forTimeInterval: 0.5)
        }
    }

    func test06_setDatesAndMove() {
        app.launch()
        dismissTour()
        openCard("Life")
        let bio = app.buttons["Set date to Tuesday, December 15"].firstMatch
        scrollToHittable(bio)
        bio.tap()
        Thread.sleep(forTimeInterval: 1.5)
        snap("06a-after-set-bio-date")
        let stats = app.buttons["Set date to Thursday, December 17"].firstMatch
        if stats.exists {
            scrollToHittable(stats)
            stats.tap()
            Thread.sleep(forTimeInterval: 1.5)
            snap("06b-after-set-stats-date")
        } else { print("REVIEW: stats set-date gone") }
        // If the screen went to another week, come back
        if app.staticTexts["Week of Dec 7"].exists == false {
            print("REVIEW: screen left this week")
            for b in app.buttons.allElementsBoundByIndex where b.frame.minY > 200 && b.frame.minY < 600 { print("REVIEW: popup btn '\(b.label)'") }
            if !tapButton("Back to This Week", timeout: 1) { tapAt("This Week") }
            Thread.sleep(forTimeInterval: 1.5)
        }
        snap("06c-life-after-dates")
        // Try to move "Orgo problem set" to Organic Chem
        let orgo = app.staticTexts["Orgo problem set"].firstMatch
        scrollToHittable(orgo)
        orgo.swipeLeft()
        Thread.sleep(forTimeInterval: 0.8)
        snap("06d-orgo-swipe-left")
        orgo.swipeRight()
        Thread.sleep(forTimeInterval: 0.8)
        snap("06e-orgo-swipe-right")
    }

    /// Swipes right on a task's name and uses Move, if there is one. Returns whether it moved.
    @discardableResult
    func moveTask(_ name: String, index: Int = 0, to card: String, snapPrefix: String?) -> Bool {
        let rows = app.staticTexts.matching(NSPredicate(format: "label == %@", name))
        if rows.count <= index { print("REVIEW: no row \(name)"); return false }
        let row = rows.element(boundBy: index)
        scrollToHittable(row)
        row.swipeRight()
        Thread.sleep(forTimeInterval: 0.8)
        if let p = snapPrefix { snap("\(p)-swiped-right") }
        let move = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] 'Move'")).firstMatch
        if !move.exists { print("REVIEW: no Move after swipe right on \(name)"); return false }
        print("REVIEW: move button '\(move.label)'")
        move.tap()
        Thread.sleep(forTimeInterval: 1)
        if let p = snapPrefix {
            snap("\(p)-move-menu")
            for b in app.buttons.allElementsBoundByIndex where b.frame.minY > 150 && b.frame.minY < 780 { print("REVIEW: movemenu '\(b.label)'") }
        }
        let target = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", card)).allElementsBoundByIndex.last
        if let t = target, t.exists { t.tap() } else { print("REVIEW: no target \(card)"); return false }
        Thread.sleep(forTimeInterval: 1.2)
        if let p = snapPrefix { snap("\(p)-moved") }
        return true
    }

    func test06b_move() {
        app.launch()
        dismissTour()
        openCard("Life")
        moveTask("Orgo problem set", to: "Organic Chem", snapPrefix: "06f-orgo")
    }

    func closeAll() {
        let b = app.buttons["Close all cards"].firstMatch
        if b.exists { b.tap(); Thread.sleep(forTimeInterval: 1) }
    }

    func test06c_moveRest() {
        app.launch()
        dismissTour()
        openCard("Life")
        moveTask("Bio lab report", to: "Bio 401", snapPrefix: nil)
        moveTask("Email Prof Kim re: extension", to: "Bio 401", snapPrefix: nil)
        moveTask("Shift", index: 0, to: "Work", snapPrefix: nil)
        moveTask("Shift", index: 0, to: "Work", snapPrefix: "06g-shift2")
        snap("06h-life-emptied")
        closeAll()
        snap("06i-this-week-closed")
        openCard("Work")
        snap("06j-work")
        closeAll()
        openCard("Bio 401")
        snap("06k-bio")
        closeAll()
        openCard("Organic Chem")
        snap("06l-orgo")
        closeAll()
        // Stats final went to next week
        tapAt("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        snap("06m-next-week")
        openCard("Life")
        moveTask("Stats final", to: "Stats", snapPrefix: "06n-stats")
        closeAll()
        openCard("Stats")
        snap("06o-next-week-stats")
        closeAll()
        snap("06p-next-week-closed")
        tapAt("This Week")
        Thread.sleep(forTimeInterval: 1.5)
    }

    func test07_reset() {
        app.launch()
        dismissTour()
        openCard("Life")
        tapAt("Add task")
        let field = focusedField()
        field.typeText("Sunday Reset every Sunday: laundry, meal prep, clean desk, plan the week, water plants, call grandma, budget check, change sheets")
        Thread.sleep(forTimeInterval: 0.6)
        snap("07a-reset-typed")
        for b in app.buttons.allElementsBoundByIndex where b.frame.minY > 150 && b.frame.minY < 600 { print("REVIEW: btn '\(b.label)' id '\(b.identifier)'") }
        let smart = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Smart' OR identifier CONTAINS[c] 'sparkles'")).firstMatch
        if smart.exists { smart.tap() } else { print("REVIEW: no smart add") }
        Thread.sleep(forTimeInterval: 4)
        snap("07b-reset-smart-added")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("07c-reset-result")
    }

    func peekNextWeekLife(_ name: String) {
        closeAll()
        tapAt("Next week")
        Thread.sleep(forTimeInterval: 1.5)
        openCard("Life")
        let r = app.staticTexts["Sunday Reset"].firstMatch
        if r.exists { scrollToHittable(r) }
        app.swipeUp(velocity: .slow)
        Thread.sleep(forTimeInterval: 0.5)
        snap(name)
        closeAll()
        tapAt("This Week")
        Thread.sleep(forTimeInterval: 1.5)
    }

    func tick(_ item: String) {
        let b = app.buttons["Complete \(item)"].firstMatch
        if !b.exists { print("REVIEW: no item \(item)"); return }
        scrollToHittable(b)
        b.tap()
        Thread.sleep(forTimeInterval: 0.5)
    }

    func test08_sunday() {
        launch(on: "2026-12-13")
        dismissTour()
        snap("08a-sunday-main")
        peekNextWeekLife("08b-next-week-reset-before")
        openCard("Life")
        snap("08c-life-sunday")
        tick("laundry")
        snap("08d-one-ticked")
        for i in ["meal prep", "clean desk", "plan the week", "water plants", "call grandma"] { tick(i) }
        let reset = app.staticTexts["Sunday Reset"].firstMatch
        scrollToHittable(reset)
        snap("08e-six-ticked")
        peekNextWeekLife("08f-next-week-after-ticks")
        openCard("Life")
        let reset2 = app.staticTexts["Sunday Reset"].firstMatch
        scrollToHittable(reset2)
        reset2.swipeRight()
        Thread.sleep(forTimeInterval: 0.8)
        snap("08g-reset-swiped-right")
        for b in app.buttons.allElementsBoundByIndex where b.frame.minY > 150 && b.frame.minY < 780 && b.label.contains("Sunday Reset") { print("REVIEW: resetbtn '\(b.label)'") }
        let uncheck = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Uncheck'")).firstMatch
        if uncheck.exists { uncheck.tap(); Thread.sleep(forTimeInterval: 1); snap("08h-after-uncheck-all") } else { print("REVIEW: no uncheck") }
        peekNextWeekLife("08i-next-week-after-uncheck")
        openCard("Life")
        tapAt("Close Life")
        Thread.sleep(forTimeInterval: 2)
        snap("08j-life-closed")
        openCard("Life")
        snap("08k-life-reopened")
    }

    func search(_ term: String, step: String) {
        let strip = app.buttons["Week days"].firstMatch
        strip.tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("\(step)-dropdown")
        let glass = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Search' OR identifier CONTAINS[c] 'magnifyingglass'")).firstMatch
        if !glass.exists { print("REVIEW: no search button"); return }
        print("REVIEW: search button '\(glass.label)'")
        glass.tap()
        Thread.sleep(forTimeInterval: 1)
        let f = focusedField()
        f.typeText(term)
        Thread.sleep(forTimeInterval: 1.2)
        snap("\(step)-results")
        let results = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", term))
        for b in results.allElementsBoundByIndex { print("REVIEW: result '\(b.label)' \(b.frame)") }
        let first = results.allElementsBoundByIndex.first { $0.frame.minY > 140 && $0.isHittable }
        if let r = first { r.tap(); Thread.sleep(forTimeInterval: 2); snap("\(step)-tapped") } else { print("REVIEW: no tappable result") }
    }

    func test09_search() {
        launch(on: "2026-12-13")
        dismissTour()
        closeAll()
        search("lab", step: "09a-lab")
        closeAll()
        search("grandma", step: "09b-grandma")
    }

    func test09b_grandmaTap() {
        launch(on: "2026-12-13")
        dismissTour()
        closeAll()
        app.buttons["Week days"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        app.buttons["Search"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        focusedField().typeText("grandma")
        Thread.sleep(forTimeInterval: 1.2)
        let r = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Sunday Reset'")).allElementsBoundByIndex.first { $0.frame.minY > 140 && $0.frame.minY < 300 }
        print("REVIEW: grandma result \(r?.label ?? "none")")
        r?.tap()
        Thread.sleep(forTimeInterval: 2)
        snap("09b-grandma-tapped")
    }

    func test10_monday() {
        launch(on: "2026-12-14")
        dismissTour()
        Thread.sleep(forTimeInterval: 2)
        snap("10a-monday-open")
        // Last week's sheet, if it opened: look at each group
        for g in ["Left Behind", "Left", "Carried Over", "Carried", "Goals", "Done"] {
            let b = app.buttons[g].firstMatch
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.8); snap("10b-rollup-\(g.replacingOccurrences(of: " ", with: ""))") }
        }
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close' OR label == 'Done' OR label == '[DONE]'")).firstMatch
        if close.exists { close.tap(); Thread.sleep(forTimeInterval: 1.2) }
        snap("10c-monday-cards")
        tapAt("Open all cards")
        Thread.sleep(forTimeInterval: 1.5)
        snap("10d-all-open-1")
        app.swipeUp()
        snap("10e-all-open-2")
        app.swipeUp()
        snap("10f-all-open-3")
        closeAll()
        openCard("Stats")
        let opts = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch
        opts.tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("10g-stats-options")
    }

    func test10b_reminder() {
        launch(on: "2026-12-14")
        dismissTour()
        closeAll()
        openCard("Stats")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Time:'")).firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        snap("10h-time-page")
        for b in app.buttons.allElementsBoundByIndex where b.frame.minY > 150 && b.frame.minY < 780 && !b.label.hasPrefix("Open ") { print("REVIEW: timebtn '\(b.label)' val '\(b.value ?? "")'") }
        for w in app.pickerWheels.allElementsBoundByIndex { print("REVIEW: wheel '\(w.value ?? "")'") }
        for d in app.datePickers.allElementsBoundByIndex { print("REVIEW: datepicker '\(d.label)'") }
        let hour = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] '1 hour' OR label CONTAINS[c] '60 min'")).firstMatch
        if hour.exists { hour.tap(); Thread.sleep(forTimeInterval: 0.8); snap("10i-one-hour-before") } else { print("REVIEW: no 1 hour option") }
    }

    func test10c_reminderAndShifts() {
        launch(on: "2026-12-14")
        dismissTour()
        closeAll()
        openCard("Stats")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Task options'")).firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Time:'")).firstMatch.tap()
        Thread.sleep(forTimeInterval: 1.2)
        app.buttons["Alert, At the time"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 1)
        snap("10i-alert-menu")
        for b in app.buttons.allElementsBoundByIndex where b.frame.minY > 150 && b.frame.minY < 780 && !b.label.hasPrefix("Open ") { print("REVIEW: alertopt '\(b.label)'") }
        let hour = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] '1 hour' OR label CONTAINS[c] '60 min' OR label CONTAINS[c] 'hour'")).firstMatch
        if hour.exists { hour.tap() } else { print("REVIEW: no hour option") }
        Thread.sleep(forTimeInterval: 0.8)
        snap("10j-alert-hour-before")
        tapAt("Set")
        Thread.sleep(forTimeInterval: 1)
        snap("10k-after-set")
        tapAt("Done")
        Thread.sleep(forTimeInterval: 1)
        snap("10l-stats-with-alert")
        closeAll()
        // Goal 8: this weekend's shifts, straight into Work
        openCard("Work")
        tapAt("Add task")
        let f = focusedField()
        f.typeText("Shift Sat 7am\n")
        Thread.sleep(forTimeInterval: 3.5)
        snap("11a-shift-sat-added")
        f.typeText("Shift Sun 8am\n")
        Thread.sleep(forTimeInterval: 3.5)
        snap("11b-shift-sun-added")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("11c-work-shifts")
    }

    func test12_newYear() {
        launch(on: "2027-01-01")
        dismissTour()
        Thread.sleep(forTimeInterval: 3)
        snap("12a-jan1-open")
        for g in ["Left Behind", "Carried Over", "Goals", "Done"] {
            let b = app.buttons[g].firstMatch
            if b.exists && b.isHittable { b.tap(); Thread.sleep(forTimeInterval: 0.8); snap("12b-rollup-\(g.replacingOccurrences(of: " ", with: ""))"); app.swipeUp(); snap("12b-rollup-\(g.replacingOccurrences(of: " ", with: ""))-more") }
        }
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
        if close.exists { close.tap(); Thread.sleep(forTimeInterval: 1.2) }
        Thread.sleep(forTimeInterval: 2)
        snap("12c-jan1-cards")
        showHomeScreen("12d-home-jan1")
        tapAt("Open all cards")
        Thread.sleep(forTimeInterval: 1.5)
        snap("12e-all-open-1")
        app.swipeUp()
        snap("12f-all-open-2")
        app.swipeUp()
        snap("12g-all-open-3")
        closeAll()
        // Goal 10: add an assignment with a due date to a class (count taps), then move it
        openCard("Bio 401")                       // tap 1
        tapAt("Add task")                          // tap 2
        let f = focusedField()
        f.typeText("Read chapter 12 due Jan 8\n") // typing + Return
        Thread.sleep(forTimeInterval: 3.5)
        snap("13a-assignment-added")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        Thread.sleep(forTimeInterval: 1)
        snap("13b-bio-after-add")
        let setDate = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Set date to'")).firstMatch
        if setDate.exists { print("REVIEW: offered \(setDate.label)"); setDate.tap(); Thread.sleep(forTimeInterval: 1.5); snap("13c-date-set") }
        if app.buttons["Back to This Week"].exists { tapButton("Back to This Week", timeout: 1); Thread.sleep(forTimeInterval: 1.5) }
        snap("13d-after-date")
        let rows = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Read chapter 12'"))
        print("REVIEW: read rows \(rows.count) \(rows.firstMatch.exists ? rows.firstMatch.label : "")")
        if rows.count > 0 { moveTask(rows.firstMatch.label, to: "Organic Chem", snapPrefix: "13e-move") }
        closeAll()
        snap("13f-final-closed")
    }

    func test14_workIcon() {
        launch(on: "2027-01-01")
        dismissTour()
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
        if close.waitForExistence(timeout: 2) { close.tap(); Thread.sleep(forTimeInterval: 1) }
        closeAll()
        openCard("Work")
        tapAt("Edit Work")
        Thread.sleep(forTimeInterval: 1)
        snap("14a-work-edit")
        let icon = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Icon' OR label CONTAINS[c] 'icon'")).firstMatch
        print("REVIEW: icon btn \(icon.exists ? icon.label : "none")")
        if icon.exists {
            icon.tap(); Thread.sleep(forTimeInterval: 0.8)
            if pickMenuItem(["Choose Emoji…"]) != nil { Thread.sleep(forTimeInterval: 1.2); app.typeText("☕"); Thread.sleep(forTimeInterval: 1.2) }
            snap("14b-work-icon-changed")
        } else {
            // Try the card's name
            let name = app.staticTexts["Work"].firstMatch
            if name.exists { name.tap(); Thread.sleep(forTimeInterval: 1); snap("14b-work-name-tapped") }
        }
        tapAt("Close Work")
        Thread.sleep(forTimeInterval: 1)
        snap("14c-final")
    }
}
