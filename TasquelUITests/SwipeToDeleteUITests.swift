import XCTest

/// Swipe to delete (the user, 2026-11-24: "if we do it right it'll work"): a swipe left on a
/// task's line shows a trash button at its end, a fifth of the screen at most, the line
/// staying put; nothing deletes but the button (with Undo); a swipe right hides it; an item's
/// swipe deletes the item alone; a line takes only the swipe that opens or closes its trash,
/// the other way changing the week (right to the week before, left with the trash showing
/// to the week after); the week still swipes from the card's header.
final class SwipeToDeleteUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testSwipeToDelete() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedData", "-smartAddRules", "-demoToday", "2026-12-02"]
        app.launch()
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 3) { skip.tap() }
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 5))
        errands.tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Alpha\n")
        field.typeText("Bravo\n")
        field.typeText("Groceries: milk, eggs")
        app.smartAdd()
        XCTAssertTrue(app.staticTexts["eggs"].waitForExistence(timeout: 10))
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        sleep(1)
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        let week = title.label

        // A flick shows Delete; nothing's deleted, and the week stays.
        let alpha = app.staticTexts["Alpha"]
        alpha.swipeLeft()
        // The trash says what it deletes (the 1.2 review's 17).
        let delete = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Delete ")).firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 3), "Delete shows")
        XCTAssertTrue(alpha.exists, "a flick doesn't delete")
        XCTAssertEqual(title.label, week, "a swipe on a line isn't the week's")
        delete.tap()
        XCTAssertTrue(alpha.waitForNonExistence(timeout: 3), "Delete deletes")
        XCTAssertTrue(app.buttons["Undo delete"].waitForExistence(timeout: 3), "with Undo")

        // A pull past the trash only shows it, at a fifth of the screen at most, and the line
        // stays where it is (the user, 2026-11-24: no full swipe to delete). (Further, the week
        // takes over: `testLongSwipeGoesOnToTheNextWeek`.)
        let bravo = app.staticTexts["Bravo"]
        let screen = app.windows.firstMatch.frame
        let bravoX = bravo.frame.minX
        let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: screen.maxX - 40, dy: bravo.frame.midY))
        let end = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: screen.maxX - 150, dy: bravo.frame.midY))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        XCTAssertTrue(delete.waitForExistence(timeout: 3))
        sleep(1)
        XCTAssertTrue(bravo.exists, "a pull doesn't delete")
        XCTAssertEqual(bravo.frame.minX, bravoX, accuracy: 1, "the name stays in place")
        XCTAssertLessThanOrEqual(delete.frame.width, screen.width / 5 + 1, "a fifth of the screen at most")
        XCTAssertGreaterThan(delete.frame.width, 60, "a task's trash stays wider than an item's")
        XCTAssertEqual(title.label, week)
        // Swiped back to the right, it hides.
        let back = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: screen.maxX - 120, dy: bravo.frame.midY))
        back.press(forDuration: 0.05, thenDragTo: back.withOffset(CGVector(dx: 100, dy: 0)))
        XCTAssertTrue(delete.waitForNonExistence(timeout: 3), "a swipe right hides it")
        XCTAssertEqual(title.label, week, "and doesn't change the week")

        // An item's swipe deletes the item alone. (A drag across the line: XCUITest's swipe on a
        // short word is about the word's width.)
        let milk = app.staticTexts["milk"]
        let from = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: screen.maxX - 60, dy: milk.frame.midY))
        let to = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: screen.maxX - 190, dy: milk.frame.midY))
        from.press(forDuration: 0.05, thenDragTo: to)
        XCTAssertTrue(delete.waitForExistence(timeout: 3), "Delete shows for the item")
        XCTAssertTrue(milk.exists)
        // An item's trash is a 44pt tap, not a task's fifth of the screen (the user, 2026-12-06:
        // "at the very least I think we could halve the width of it"; "44pt works").
        sleep(1)
        XCTAssertEqual(delete.frame.width, 44, accuracy: 1, "an item's trash is 44pt wide")
        delete.tap()
        XCTAssertTrue(app.staticTexts["milk"].waitForNonExistence(timeout: 3), "the item goes")
        XCTAssertTrue(app.staticTexts["eggs"].exists, "the rest of the list stays")
        XCTAssertTrue(app.staticTexts["Groceries"].exists)

        // Again and again: each flick shows Delete and leaves the week (the user, 2026-11-24:
        // after the first, swipes showed Delete and then changed the week).
        app.openAddTaskField()
        for name in ["One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight"] { field.typeText("\(name)\n") }
        if app.keyboards.firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        sleep(1)
        for name in ["Two", "Three", "Four"] {
            let line = app.staticTexts[name]
            line.swipeLeft()
            XCTAssertTrue(delete.waitForExistence(timeout: 3), "Delete shows for \(name)")
            XCTAssertEqual(title.label, week, "\(name)'s swipe didn't change the week")
            line.tap()  // closes it
            XCTAssertTrue(delete.waitForNonExistence(timeout: 3), "a tap closes it")
        }
        // With its trash showing, a swipe left is the week's: the week after, the trash
        // closing as it goes (the user, 2026-11-25). Then back.
        let four = app.staticTexts["Four"]
        four.swipeLeft()
        XCTAssertTrue(delete.waitForExistence(timeout: 3))
        four.swipeLeft()
        let later = NSPredicate { _, _ in title.label != week }
        wait(for: [XCTNSPredicateExpectation(predicate: later, object: nil)], timeout: 5)
        XCTAssertTrue(delete.waitForNonExistence(timeout: 3), "the trash closes")
        app.buttons["Bar Back to This Week"].tap()
        let home = NSPredicate { _, _ in title.label == week }
        wait(for: [XCTNSPredicateExpectation(predicate: home, object: nil)], timeout: 5)
        sleep(1)

        // A swipe right on a task shows Move at its start, the trash's mirror (1.3 step 3, the
        // user's design, 2026-12-02); a second is the week's: the week before, Move closing as
        // it goes. Then back.
        let five = app.staticTexts["Five"]
        five.swipeRight()
        let move = app.buttons["Move Five"]
        XCTAssertTrue(move.waitForExistence(timeout: 3), "Move shows")
        XCTAssertEqual(title.label, week, "still this week")
        five.swipeRight()
        let earlier = NSPredicate { _, _ in title.label != week }
        wait(for: [XCTNSPredicateExpectation(predicate: earlier, object: nil)], timeout: 5)
        XCTAssertTrue(move.waitForNonExistence(timeout: 3), "Move closes")
        app.buttons["Bar Back to This Week"].tap()
        let returned = NSPredicate { _, _ in title.label == week }
        wait(for: [XCTNSPredicateExpectation(predicate: returned, object: nil)], timeout: 5)
        sleep(1)

        // A drag up from a line scrolls the card (it took a few tries).
        // (A drag from the line: XCUITest's swipe on a line 22pt tall moves about that much, a tap.)
        let three = app.staticTexts["Three"]
        let before = three.frame.minY
        let up = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 200, dy: three.frame.midY))
        up.press(forDuration: 0.05, thenDragTo: up.withOffset(CGVector(dx: 0, dy: -250)), withVelocity: .fast, thenHoldForDuration: 0)
        sleep(1)
        XCTAssertTrue(three.exists, "a drag isn't a tap: no rename")
        XCTAssertLessThan(three.frame.minY, before - 50, "the card scrolled")

        // The card's header still swipes the week.
        app.swipeDown()
        sleep(1)
        app.staticTexts["Errands"].firstMatch.swipeLeft()
        let moved = NSPredicate { _, _ in title.label != week }
        wait(for: [XCTNSPredicateExpectation(predicate: moved, object: nil)], timeout: 5)
    }

    /// A swipe left on a line that goes on past half the line goes on to the next week (the
    /// user, 2026-12-08: "a longer swipe that opens the trash button and swipes to the next
    /// week"): one swipe, nothing deleted, the trash closed. Let go just past that point, it
    /// still goes on (at first it needed more after it: on the user's phone the thumb was at
    /// the edge by then, and the next week only nudged in and went back).
    @MainActor
    func testLongSwipeGoesOnToTheNextWeek() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedData", "-demoToday", "2026-12-02"]
        app.launch()
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 3) { skip.tap() }
        let errands = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch
        XCTAssertTrue(errands.waitForExistence(timeout: 5))
        errands.tap()
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Alpha\n")
        // The keyboard's bar's Done (its identifier is the old round button's): on an SE it can
        // come a moment after the keys (the full SE suite, 2026-12-16: "Done" found no match).
        let done = app.buttons["keyboard.chevron.compact.down"].firstMatch
        if done.waitForExistence(timeout: 3) { done.tap() }
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3), "the keyboard put away")
        sleep(1)
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Week of")).firstMatch
        let week = title.label

        let alpha = app.staticTexts["Alpha"]
        let screen = app.windows.firstMatch.frame
        let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: screen.maxX - 40, dy: alpha.frame.midY))
        // Half the line (338pt) is 169, the least 170: 215 goes 45 past it, then stops.
        let end = start.withOffset(CGVector(dx: -215, dy: 0))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
        let later = NSPredicate { _, _ in title.label != week }
        wait(for: [XCTNSPredicateExpectation(predicate: later, object: nil)], timeout: 5)
        XCTAssertEqual(title.label, "Week of Dec 7", "the next week")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Delete ")).firstMatch.exists,
                       "no trash showing")

        app.buttons["Bar Back to This Week"].tap()
        let home = NSPredicate { _, _ in title.label == week }
        wait(for: [XCTNSPredicateExpectation(predicate: home, object: nil)], timeout: 5)
        XCTAssertTrue(app.staticTexts["Alpha"].waitForExistence(timeout: 3), "nothing deleted")
        XCTAssertFalse(app.buttons["Undo delete"].exists)
    }
}
