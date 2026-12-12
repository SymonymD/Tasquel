import XCTest

/// 1.3, less clutter in a card (docs/plans/2026-12-04-less-clutter.md; the user, 2026-12-04):
/// Add Task at the top with new tasks under it, a card's lists folded once it's closed, and
/// the field being typed in larger while it has the keyboard.
final class LessClutterUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor
    private func launch(_ card: String, _ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoFirstCard", card] + extra
        app.launch()
        return app
    }

    @MainActor
    private func open(_ card: String, in app: XCUIApplication) {
        let button = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(card),")).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        button.tap()
        XCTAssertTrue(app.buttons["Edit \(card)"].waitForExistence(timeout: 3))
    }

    /// By pulling the cards down (the header's Close All made way for search, 2026-12-08): an
    /// open Errands, with Groceries, is taller than the screen, its close arrow under it.
    @MainActor
    private func close(_ card: String, in app: XCUIApplication) {
        app.closeAllCards()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open \(card),")).firstMatch
            .waitForExistence(timeout: 3))
    }

    /// The margin left of the cards, level with `element`: a tap there ends typing.
    @MainActor
    private func tapBeside(_ element: XCUIElement, in app: XCUIApplication) {
        app.windows.firstMatch.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: 6, dy: element.frame.midY)).tap()
    }

    // MARK: Add Task at the top

    @MainActor
    func testAddTaskIsAtTheTop() throws {
        let app = launch("Fitness")
        open("Fitness", in: app)
        let plus = app.buttons["Add task"].firstMatch
        XCTAssertTrue(plus.waitForExistence(timeout: 3))
        let run = app.staticTexts["Run"]
        XCTAssertTrue(run.exists)
        XCTAssertLessThan(plus.frame.maxY, run.frame.minY, "above the card's tasks")
    }

    /// Nothing typed, nothing to set: the add row's type and mode button is dimmed and does
    /// nothing, the keyboard staying (the user, 2026-12-09: "should not be able to enter into
    /// type/mode select when task is empty"). Typed, it opens the options.
    @MainActor
    func testOptionsWaitForWords() throws {
        let app = launch("Fitness")
        open("Fitness", in: app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch
        XCTAssertTrue(options.waitForExistence(timeout: 3))
        XCTAssertFalse(options.isEnabled, "nothing typed")
        options.tap()
        XCTAssertFalse(app.staticTexts["DAY"].waitForExistence(timeout: 2), "the options don't open")
        XCTAssertTrue(app.keyboards.firstMatch.exists, "and the keyboard stays")
        field.typeText("Stretch")
        XCTAssertTrue(options.isEnabled, "typed")
        options.tap()
        XCTAssertTrue(app.staticTexts["DAY"].waitForExistence(timeout: 3), "the options open")
    }

    @MainActor
    func testNewTaskShowsUnderTheField() throws {
        let app = launch("Fitness")
        open("Fitness", in: app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Buy stamps\n")
        let added = app.staticTexts["Buy stamps"]
        XCTAssertTrue(added.waitForExistence(timeout: 3))
        XCTAssertGreaterThan(added.frame.minY, field.frame.maxY, "under the field")
        for name in ["Run", "Yoga", "Meal prep"] where app.staticTexts[name].exists {
            XCTAssertLessThan(added.frame.minY, app.staticTexts[name].frame.minY, "above \(name)")
        }
    }

    /// Smart Add's note sits under the task it added, not under the field: in Errands, with
    /// Groceries pinned, "Added … · Undo" was by the field, away from the new task (the user,
    /// on the phone, 2026-12-05: "Go to doctor today").
    @MainActor
    func testSmartAddNoteSitsUnderTheNewTask() throws {
        let app = launch("Errands", ["-smartAddRules"])
        open("Errands", in: app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Go to doctor today")
        app.buttons["Smart Add"].tap()
        let undo = app.buttons["Undo Smart Add"]
        XCTAssertTrue(undo.waitForExistence(timeout: 10))
        let added = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "go to doctor")).firstMatch
        XCTAssertTrue(added.exists)
        XCTAssertLessThan(field.frame.midY, added.frame.midY, "the task under the field")
        XCTAssertLessThan(added.frame.midY, undo.frame.midY, "the note under the task")
        XCTAssertLessThan(undo.frame.minY - added.frame.maxY, 40, "right under it")
    }

    // MARK: Closing a card folds its lists

    @MainActor
    func testClosingACardFoldsItsLists() throws {
        let app = launch("Errands")
        open("Errands", in: app)
        XCTAssertTrue(app.staticTexts["Oat milk"].waitForExistence(timeout: 3), "Groceries starts open")
        close("Errands", in: app)
        sleep(1)  // folded 0.1 s on
        open("Errands", in: app)
        XCTAssertFalse(app.staticTexts["Oat milk"].exists, "folded")
        XCTAssertTrue(app.buttons["Expand list"].exists)
    }

    @MainActor
    func testTypedItemIsKeptWhenTheCardCloses() throws {
        let app = launch("Errands")
        open("Errands", in: app)
        let addItem = app.buttons["Add item to Groceries"]
        XCTAssertTrue(addItem.waitForExistence(timeout: 3))
        addItem.tap()
        let field = app.textFields["Add item"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Butter")
        app.closeAllCards()
        sleep(3)
        open("Errands", in: app)
        app.buttons["Expand list"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Butter"].waitForExistence(timeout: 3), "the typed item was added")
    }

    /// Closed and opened again at once, the card's lists are folded: they fold 0.1 s after
    /// the close (1.5 s before, and a quick reopen found them open; the user, 2026-12-05).
    @MainActor
    func testQuickReopenFindsTheListFolded() throws {
        let app = launch("Errands")
        open("Errands", in: app)
        XCTAssertTrue(app.staticTexts["Oat milk"].waitForExistence(timeout: 3))
        // A tap on the open card's name closes it, and at once one at the same spot (the
        // closed card, first in the grid) opens it again. (Open/Close All, which did this,
        // made way for search, 2026-12-08.)
        let name = app.staticTexts.matching(NSPredicate(format: "label == %@", "Errands")).firstMatch
        XCTAssertTrue(name.exists)
        let frame = name.frame
        let spot = app.windows.firstMatch.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.midX, dy: frame.midY))
        let closed = Date()
        spot.tap()
        spot.tap()
        let took = Date().timeIntervalSince(closed)
        try XCTSkipIf(took > 1.4, "reopened \(took) s later: too slow to tell 0.1 s from the old 1.5 s")
        sleep(2)
        XCTAssertFalse(app.staticTexts["Oat milk"].exists, "reopened at once: folded")
        XCTAssertTrue(app.buttons["Expand list"].exists)
    }

    @MainActor
    func testSearchOpensAFoldedList() throws {
        let app = launch("Errands")
        open("Errands", in: app)
        close("Errands", in: app)
        sleep(3)  // Groceries is folded now
        app.buttons["Week days"].tap()
        let search = app.buttons["Search"]
        XCTAssertTrue(search.waitForExistence(timeout: 3))
        search.tap()
        let field = app.textFields["Search field"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Oat")
        let result = app.buttons["Search result Groceries"]
        XCTAssertTrue(result.waitForExistence(timeout: 3))
        result.tap()
        XCTAssertTrue(app.staticTexts["Oat milk"].waitForExistence(timeout: 4), "the list opens to show it")
    }

    // MARK: What you're typing in grows

    /// The add row's words and buttons are larger while its field has the keyboard: taller
    /// than a task's name beside it (it was shorter: 21 against 22). (Not measured against
    /// itself after: its text box keeps its height when only its font shrinks, though the
    /// words do shrink; it shows only with a single letter left in it.)
    @MainActor
    func testAddFieldGrowsWhileTyping() throws {
        let app = launch("Fitness", ["-smartAddRules"])
        open("Fitness", in: app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("B")  // one letter: kept in the field when the typing ends
        sleep(1)
        let name = app.staticTexts["Run"]
        XCTAssertTrue(name.exists)
        XCTAssertGreaterThan(field.frame.height, name.frame.height * 1.05, "larger while typing")
    }

    @MainActor
    func testRenameGrowsWhileTyping() throws {
        let app = launch("Fitness")
        open("Fitness", in: app)
        let name = app.staticTexts["Yoga"]
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        let shown = name.frame.height
        name.tap()
        let field = app.textFields["Task name"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        sleep(1)
        XCTAssertGreaterThan(field.frame.height, shown * 1.12, "larger while typing")
    }

    /// A list's item being renamed grows like a task's name (the user, 2026-12-05).
    @MainActor
    func testItemRenameGrowsWhileTyping() throws {
        let app = launch("Errands")
        open("Errands", in: app)
        let name = app.staticTexts["Oat milk"]
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        let shown = name.frame.height
        name.tap()
        let field = app.textFields["Item"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        sleep(1)
        XCTAssertGreaterThan(field.frame.height, shown * 1.12, "larger while typing")
    }

    /// And so does a list's Add Item field: taller than an item's name beside it.
    @MainActor
    func testAddItemFieldGrowsWhileTyping() throws {
        let app = launch("Errands")
        open("Errands", in: app)
        let addItem = app.buttons["Add item to Groceries"]
        XCTAssertTrue(addItem.waitForExistence(timeout: 3))
        addItem.tap()
        let field = app.textFields["Add item"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("B")
        sleep(1)
        let name = app.staticTexts["Oat milk"]
        XCTAssertTrue(name.exists)
        XCTAssertGreaterThan(field.frame.height, name.frame.height * 1.08, "larger while typing")
    }

    @MainActor
    func testNoGrowthAtAccessibilitySizes() throws {
        let app = launch("Fitness", ["-smartAddRules", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        open("Fitness", in: app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("B")
        sleep(1)
        let typing = field.frame.height
        tapBeside(field, in: app)
        sleep(1)
        XCTAssertEqual(typing, field.frame.height, accuracy: 2, "the same size")
    }
}
