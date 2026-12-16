import XCTest

/// 1.3 steps 4, 7 and 8 on screen: a list's Uncheck All (a swipe right), Search from the week's drop-down and
/// the header, a repeating task's Skip, and Settings ▸ Support's Rate and Share rows (only looked at: a link's
/// button is never tapped).
final class Release13UITests: XCTestCase {
    var app: XCUIApplication!

    @MainActor
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-isolatedData"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func addList(_ name: String, items: [String]) {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText(name)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        app.buttons["List"].firstMatch.tap()
        app.buttons["Add Task"].tap()
        let item = app.textFields["Add item"]
        XCTAssertTrue(item.waitForExistence(timeout: 3))
        for name in items { item.typeText(name + "\n") }
        app.buttons["Done"].firstMatch.tap()  // the keyboard
    }

    /// A swipe right on a list shows Uncheck All beside Move, the same size (the user's design,
    /// 2026-12-03); dimmed while nothing is checked, and gone from the options popup.
    @MainActor
    func testUncheckAll() throws {
        addList("Groceries", items: ["Eggs", "Milk"])
        let list = app.staticTexts["Groceries"]
        let uncheck = app.buttons["Uncheck All"]
        list.swipeRight()
        XCTAssertTrue(uncheck.waitForExistence(timeout: 3), "on a list, checked or not")
        XCTAssertFalse(uncheck.isEnabled, "nothing checked: dimmed")
        let move = app.buttons["Move Groceries"]
        XCTAssertTrue(move.exists)
        XCTAssertEqual(uncheck.frame.width, move.frame.width, accuracy: 1, "Move's size")
        XCTAssertEqual(uncheck.frame.height, move.frame.height, accuracy: 1)
        XCTAssertGreaterThan(uncheck.frame.minX, move.frame.maxX, "beside Move")
        list.tap()  // closes it
        XCTAssertTrue(uncheck.waitForNonExistence(timeout: 3))

        app.buttons["Complete Eggs"].tap()
        app.buttons["Complete Milk"].tap()
        XCTAssertTrue(app.buttons["Mark Milk incomplete"].waitForExistence(timeout: 3))
        list.swipeRight()
        XCTAssertTrue(uncheck.waitForExistence(timeout: 3))
        XCTAssertTrue(uncheck.isEnabled)
        uncheck.tap()
        XCTAssertTrue(app.buttons["Complete Eggs"].waitForExistence(timeout: 3), "unchecked")
        XCTAssertTrue(app.buttons["Complete Milk"].exists)
        XCTAssertTrue(uncheck.waitForNonExistence(timeout: 3), "the swipe closes")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Unchecked")).firstMatch.waitForExistence(timeout: 3),
                      "with Undo")

        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Task options:")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Done"].firstMatch.waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Uncheck All"].exists, "not in the options")
    }

    /// While a swipe right is open, the name stays on one line, ending in "…" if it no longer
    /// fits (2026-12-03: on an iPhone SE in Retro, Move and Uncheck All squeezed a list's
    /// "Groceries" into "Groceri / es"). A word long enough to do that on this phone.
    @MainActor
    func testNameKeepsOneLineWhileTheSwipeIsOpen() throws {
        let name = "Supercalifragilistic"
        addList(name, items: ["Eggs"])
        let list = app.staticTexts[name]
        XCTAssertTrue(list.waitForExistence(timeout: 3))
        let closed = list.frame
        XCTAssertLessThan(closed.height, 30, "one line while closed: \(closed)")
        list.swipeRight()
        XCTAssertTrue(app.buttons["Uncheck All"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.6)  // the swipe's bounce settles
        let open = list.frame
        XCTAssertLessThan(open.width, closed.width - 10, "it no longer fits: \(open) against \(closed)")
        XCTAssertEqual(open.height, closed.height, accuracy: 1, "still one line: \(open) against \(closed)")
    }

    /// A name on two lines keeps both while the swipe is open: the row keeps its height, rather
    /// than growing a line or shrinking to one.
    @MainActor
    func testNameKeepsItsLinesWhileTheSwipeIsOpen() throws {
        let name = "Weekend groceries for the cabin trip"
        addList(name, items: ["Ice"])
        let list = app.staticTexts[name]
        XCTAssertTrue(list.waitForExistence(timeout: 3))
        let closed = list.frame
        XCTAssertTrue((30...55).contains(closed.height), "two lines while closed: \(closed)")
        list.swipeRight()
        XCTAssertTrue(app.buttons["Uncheck All"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.6)  // the swipe's bounce settles
        let open = list.frame
        XCTAssertEqual(open.height, closed.height, accuracy: 1, "still two lines: \(open) against \(closed)")
    }

    @MainActor
    func testSearchFindsAnItemAndShowsItsList() throws {
        addList("Groceries", items: ["Oat milk"])
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Close Errands")).firstMatch.tap()
        app.buttons["Week days"].tap()
        let search = app.buttons["Search"]
        XCTAssertTrue(search.waitForExistence(timeout: 3))
        search.tap()
        let field = app.textFields["Search field"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("milk")  // the keyboard comes with it
        let result = app.buttons["Search result Groceries"]
        XCTAssertTrue(result.waitForExistence(timeout: 3))
        XCTAssertTrue(result.value.map { "\($0)" }?.contains("has Oat milk") == true, "\(String(describing: result.value))")
        result.tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 3), "the drop-down goes")
        XCTAssertTrue(app.staticTexts["Oat milk"].waitForExistence(timeout: 4), "its card opens on it")
    }

    /// Search is in the drop-down itself (the user, 2026-12-03: a sheet flashed its ✓ screen,
    /// and its ✕ left that screen to close): the magnifying glass, at the end of the groups'
    /// row, turns the row into a field with ✕ after it; results in the list's place; ✕ puts the
    /// groups back, the drop-down staying down.
    @MainActor
    func testSearchInTheDropDown() throws {
        app.buttons["Week days"].tap()
        let panel = app.descendants(matching: .any)["Week panel"]
        let search = app.buttons["Search"]
        XCTAssertTrue(search.waitForExistence(timeout: 3))
        let dates = app.buttons["Dates"].firstMatch
        XCTAssertTrue(dates.exists)
        // The groups' last, Skipped since cad118d (Later before).
        let skipped = app.buttons["Skipped"].firstMatch
        XCTAssertGreaterThan(search.frame.minX, skipped.frame.maxX, "at the row's end")
        search.tap()
        let field = app.textFields["Search field"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        XCTAssertTrue(panel.exists, "in the drop-down")
        XCTAssertFalse(app.navigationBars.firstMatch.exists, "no sheet")
        XCTAssertTrue(dates.waitForNonExistence(timeout: 3), "the field takes the groups' place")
        let close = app.buttons["Close Search"]
        XCTAssertTrue(close.exists)
        XCTAssertGreaterThanOrEqual(close.frame.minX, field.frame.maxX, "✕ after the field")
        field.typeText("zzz")
        XCTAssertTrue(app.staticTexts["Nothing matches “zzz”"].waitForExistence(timeout: 3))
        close.tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 3), "one tap")
        XCTAssertTrue(dates.waitForExistence(timeout: 3), "the groups again")
        XCTAssertTrue(panel.exists, "the drop-down stays down")
    }

    /// The header's magnifying glass, in Open/Close All's place (the user, 2026-12-08): the
    /// drop-down, searching, the keyboard with it; tapped again, it goes.
    @MainActor
    func testSearchFromTheHeader() throws {
        XCTAssertFalse(app.buttons["Close all cards"].exists, "Open/Close All made way")
        XCTAssertFalse(app.buttons["Open all cards"].exists)
        let search = app.buttons["Header Search"]
        XCTAssertTrue(search.exists)
        XCTAssertGreaterThan(search.frame.minX, app.windows.firstMatch.frame.midX, "at the top right")
        search.tap()
        let field = app.textFields["Search field"]
        XCTAssertTrue(field.waitForExistence(timeout: 3), "the drop-down, searching")
        XCTAssertTrue(app.descendants(matching: .any)["Week panel"].exists)
        field.typeText("zzz")  // the keyboard came with it
        XCTAssertTrue(app.staticTexts["Nothing matches “zzz”"].waitForExistence(timeout: 3))
        search.tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 3), "tapped again, it goes")
        // From the strip, the groups as before.
        app.buttons["Week days"].tap()
        XCTAssertTrue(app.buttons["Dates"].firstMatch.waitForExistence(timeout: 3))
        XCTAssertFalse(field.exists)
    }

    /// Skip beside the trash, a repeating task's only, the two the same size (the user,
    /// 2026-12-08). The task stays while "Skipping this week" counts down under it, with Undo and
    /// Confirm (the user, 2026-12-12: the bottom message's Undo "is not obvious enough"): Undo
    /// keeps it, the countdown ends it, and next week has it back, where Confirm skips at once.
    @MainActor
    func testSkipThisWeek() throws {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Alpha\n")
        addTask.typeText("Water plants")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        app.buttons["Repeating"].firstMatch.tap()
        app.buttons["Add Task"].tap()
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        let plants = app.staticTexts["Water plants"]
        XCTAssertTrue(plants.waitForExistence(timeout: 3))
        sleep(1)

        // A carry-over task: the trash alone.
        app.staticTexts["Alpha"].swipeLeft()
        XCTAssertTrue(app.buttons["Delete Alpha"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Skip This Week"].exists, "not for a carry-over task")
        app.staticTexts["Alpha"].swipeRight()
        XCTAssertTrue(app.buttons["Delete Alpha"].waitForNonExistence(timeout: 3))

        plants.swipeLeft()
        let skip = app.buttons["Skip This Week"]
        let trash = app.buttons["Delete Water plants"]
        XCTAssertTrue(skip.waitForExistence(timeout: 3))
        XCTAssertTrue(trash.exists)
        sleep(1)  // settled
        XCTAssertEqual(skip.frame.width, trash.frame.width, accuracy: 1, "the same size")
        XCTAssertLessThan(skip.frame.maxX, trash.frame.minX, "Skip, then the trash")
        XCTAssertEqual(skip.label, "Skip Water plants This Week")
        skip.tap()
        let skipping = app.staticTexts["Skipping Water plants"]
        XCTAssertTrue(skipping.waitForExistence(timeout: 3), "counting down under it")
        XCTAssertTrue(plants.exists, "still there meanwhile")
        XCTAssertGreaterThan(skipping.frame.minY, plants.frame.maxY, "under the task")
        XCTAssertFalse(app.buttons["Undo delete"].exists, "no message at the bottom")
        let undo = app.buttons["Undo skipping Water plants"]
        XCTAssertTrue(undo.exists && app.buttons["Confirm skipping Water plants"].exists)
        undo.tap()
        XCTAssertTrue(skipping.waitForNonExistence(timeout: 3))
        sleep(6)  // past the countdown
        XCTAssertTrue(plants.exists, "Undo kept it")

        // Again, and the countdown ends it.
        plants.swipeLeft()
        XCTAssertTrue(skip.waitForExistence(timeout: 3))
        sleep(1)
        skip.tap()
        XCTAssertTrue(skipping.waitForExistence(timeout: 3))
        XCTAssertTrue(plants.waitForNonExistence(timeout: 8), "gone this week once it counted down")
        XCTAssertFalse(skipping.exists)

        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        let thisWeek = title.label
        app.buttons["Next week"].tap()
        let deadline = Date().addingTimeInterval(5)
        while title.label == thisWeek && Date() < deadline { usleep(200_000) }
        XCTAssertTrue(plants.waitForExistence(timeout: 3), "back next week")

        // Confirm: at once.
        sleep(1)
        plants.swipeLeft()
        XCTAssertTrue(skip.waitForExistence(timeout: 3))
        sleep(1)
        skip.tap()
        let confirm = app.buttons["Confirm skipping Water plants"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 3))
        confirm.tap()
        XCTAssertTrue(plants.waitForNonExistence(timeout: 2), "Confirm skipped it at once")
    }

    @MainActor
    func testRateAndShareRows() throws {
        app.buttons["Settings"].tap()
        // A Link, as Support and Privacy Policy are: a link on iOS 27, a button on iOS 26.
        let rate = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND (elementType == %d OR elementType == %d)",
                                                                        "Rate Tasquel", XCUIElement.ElementType.link.rawValue,
                                                                        XCUIElement.ElementType.button.rawValue)).firstMatch
        let share = app.buttons["Share Tasquel"]
        // To Share, the row under Rate: on an iPad's shorter sheet, Share's row isn't loaded
        // yet while Rate is the last one showing. iOS 26's slow swipes go less far: 14.
        for _ in 0..<14 where !share.waitForExistence(timeout: 1) || !share.isHittable {
            app.collectionViews.firstMatch.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(rate.exists)
        XCTAssertTrue(share.exists)
    }
}
