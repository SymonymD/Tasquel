import XCTest

extension XCUIApplication {
    /// The Add task field. In a card it waits behind a + until that's tapped, so asking for
    /// it opens it (and it takes the keyboard).
    var addTaskField: XCUIElement { openAddTaskField() }

    @discardableResult
    func openAddTaskField(timeout: TimeInterval = 3) -> XCUIElement {
        let field = textFields["Add task"]
        if field.exists { return field }
        let plus = buttons["Add task"].firstMatch
        if plus.waitForExistence(timeout: timeout) {
            plus.tap()
            _ = field.waitForExistence(timeout: timeout)
        }
        return field
    }

    /// Smart Add on the words typed in the Add task field, as a person would since the new
    /// task field (JB, 2026-12-14): the bar's ✨ Smart Add, right of the type and mode
    /// button (JB, 2026-12-15 8:50 PM; at the bar's left from 7:18 PM, in the preview before), there for any words where Apple Intelligence is; else Return, which
    /// runs Smart Add whenever the rules read anything and adds plain words as typed.
    func smartAdd() {
        let button = buttons["Smart Add"]
        if button.waitForExistence(timeout: 1) {
            // Still first: the preview fades in and the field's row settles as the words come
            // in, and a tap where the button was a moment before renamed the task below.
            button.waitUntilStill()
            button.tap()
        } else {
            textFields["Add task"].typeText("\n")
        }
    }

    /// A row in Settings, scrolled into view first: the list builds only the rows on screen,
    /// and one more Appearance row (Seasonal) put Saved Categories below an iPhone's first screen.
    func settingsButton(_ label: String) -> XCUIElement {
        let button = buttons[label]
        _ = buttons["System"].waitForExistence(timeout: 3)  // Settings is open
        let list = collectionViews.firstMatch.exists ? collectionViews.firstMatch : self
        for _ in 0..<6 where !(button.exists && button.isHittable) {
            list.swipeUp(velocity: .slow)
        }
        return button
    }

    /// Starts a card's own edit mode and waits for its task icons (clock, pin, trash, handle)
    /// to run out to their places: until then they're stacked on the handle and hidden, and
    /// a tap on one misses (an invisible button takes no taps).
    func editCard(_ name: String) {
        buttons["Edit \(name)"].tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// The type/mode button on the row named `title` (each row's reads "Task options: …"):
    /// since cad118d the one way into a task's settings, its day, date and time marks being
    /// plain text (JB, 2026-12-13).
    func taskOptions(for title: String) -> XCUIElement {
        let name = staticTexts[title].firstMatch
        _ = name.waitForExistence(timeout: 3)
        let buttons = self.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).allElementsBoundByIndex
        let row = name.frame.midY
        return buttons.min { abs($0.frame.midY - row) < abs($1.frame.midY - row) } ?? self.buttons["Task options:"]
    }

    /// The options' calendar button: "Date: Fri, Jan 9" with a date, else "Add a date".
    var optionsDateButton: XCUIElement {
        buttons.matching(NSPredicate(format: "label BEGINSWITH %@ OR label == %@", "Date: ", "Add a date")).firstMatch
    }

    /// The task's date calendar, opened through its options (its date mark opened it straight
    /// away until cad118d). Its Set and Cancel come back to the options; Done closes them.
    func openDateCalendar(of title: String) {
        taskOptions(for: title).tap()
        let date = optionsDateButton
        _ = date.waitForExistence(timeout: 3)
        date.tap()
        _ = staticTexts["Until"].waitForExistence(timeout: 3)
    }

    /// The checkbox of a task with a date, which says it ("due in 20 days, on …", "due today",
    /// "until next week ends", "late, due …"): the date mark beside the name is no button now.
    func datedCheckbox(_ title: String) -> XCUIElement {
        buttons.matching(NSPredicate(format: "label == %@ AND (value BEGINSWITH %@ OR value BEGINSWITH %@ OR value BEGINSWITH %@ OR value BEGINSWITH %@)",
                                     "Complete \(title)", "due ", "until ", "late", "was ")).firstMatch
    }

    /// The name of a task as VoiceOver hears it, its value saying its day, a days task's days and
    /// time ("Every day, 4:00 PM"): what its day mark's button said until cad118d.
    func taskName(_ title: String) -> XCUIElement {
        staticTexts.matching(NSPredicate(format: "label ==[c] %@", title)).firstMatch
    }

    /// A card's Add task row, open (the field) or not (its +): the card is open and can be
    /// added to.
    var addTaskRow: XCUIElement {
        descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ OR (elementType == %d AND label == %@)",
                                  "Add task", XCUIElement.ElementType.button.rawValue, "Add task"))
            .firstMatch
    }
}
