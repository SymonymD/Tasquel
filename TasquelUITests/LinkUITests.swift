import XCTest

/// Links in tasks (1.2 step 3): pasted into Add Task, the words name the task and the link
/// goes on a button after its name (never tapped here: it would leave the app); a link alone
/// is named for its site; the rename shows it on a line under the name, to change or remove,
/// a link pasted into a name replaces it, and the button's hold menu edits or removes it
/// (2026-11-19: the options popup's Link row went); Smart Add leaves it alone, so its
/// numbers aren't a goal.
final class LinkUITests: XCTestCase {
    private var app: XCUIApplication!

    @MainActor
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-isolatedData", "-smartAddRules"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 5))
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
    }

    @MainActor
    func testPastedLinkAndEditingIt() throws {
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Workout mix https://open.spotify.com/playlist/37i9dQZF1DX76Wlfdnj7AP\n")
        let open = app.buttons["Open link Workout mix"]
        XCTAssertTrue(open.waitForExistence(timeout: 3), "the link's button after the name")
        XCTAssertEqual(open.label, "Open playlist, Spotify")
        XCTAssertTrue(app.staticTexts["Workout mix"].exists, "the words name the task")
        XCTAssertTrue(app.buttons["Task options: Checkbox, Carry Over"].exists, "a link carries over until it's checked")
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "spotify.com")).firstMatch.exists,
                       "the link isn't in the name")

        // A link alone is named for its site.
        addTask.typeText("https://music.apple.com/us/album/1\n")
        XCTAssertTrue(app.buttons["Open link Apple Music"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Apple Music"].exists)
        app.buttons["Done"].firstMatch.tap()  // the keyboard

        // The rename shows the link on a line under the name; its ✕ takes it away.
        app.staticTexts["Workout mix"].tap()
        let line = app.textFields["Task link"]
        XCTAssertTrue(line.waitForExistence(timeout: 3), "the link's line under the name")
        XCTAssertTrue((line.value as? String ?? "").hasPrefix("open.spotify.com/playlist"), "without https")
        app.buttons["Remove link"].tap()
        XCTAssertFalse(line.exists, "the ✕ takes the line away")
        app.buttons["Done"].firstMatch.tap()  // the keyboard
        XCTAssertTrue(app.buttons["Open link Workout mix"].waitForNonExistence(timeout: 3), "the link is gone")
        XCTAssertTrue(app.staticTexts["Workout mix"].exists, "the name stays")

        // A link pasted into a name gives the task one; the words stay its name.
        app.staticTexts["Workout mix"].tap()
        let name = app.textFields["Task name"]
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        XCTAssertFalse(app.textFields["Task link"].exists, "no line without a link")
        name.typeText(" www.nytimes.com/section\n")
        XCTAssertTrue(app.buttons["Open link Workout mix"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.buttons["Open link Workout mix"].label, "Open article, nytimes.com")

        // Held, the link button's menu: Edit Link opens the rename on the link's line.
        let open2 = app.buttons["Open link Workout mix"]
        open2.press(forDuration: 1.2)
        XCTAssertTrue(app.buttons["Copy Link"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Remove Link"].exists)
        app.buttons["Edit Link"].tap()
        XCTAssertTrue(line.waitForExistence(timeout: 3))
        sleep(1)
        XCTAssertTrue(line.value(forKey: "hasKeyboardFocus") as? Bool ?? false, "the keyboard is on the link")
        let old = line.value as? String ?? ""
        line.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
        line.typeText("open.spotify.com/track/1\n")
        XCTAssertTrue(line.waitForNonExistence(timeout: 3), "Return on the line saves")
        XCTAssertEqual(app.buttons["Open link Workout mix"].label, "Open song, Spotify")
        XCTAssertTrue(app.staticTexts["Workout mix"].exists)

        // Remove Link from the menu.
        app.buttons["Open link Workout mix"].press(forDuration: 1.2)
        let remove = app.buttons["Remove Link"]
        XCTAssertTrue(remove.waitForExistence(timeout: 3))
        remove.tap()
        XCTAssertTrue(app.buttons["Open link Workout mix"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Open link Apple Music"].exists, "the other task's link stays")
    }

    /// Smart Add reads the words without the link: "every Monday" repeats it on Mondays, and
    /// the link's numbers don't make it a goal.
    @MainActor
    func testSmartAddLeavesTheLinkAlone() throws {
        // On a Monday: later in the week Monday has gone by, and the task goes to next week, its
        // row counting down, with no Smart Add note here (since 2026-12-08).
        app.terminate()
        app.launchArguments += ["-demoToday", "2026-12-07"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Workout mix https://open.spotify.com/playlist/12345 every Monday")
        app.buttons["Smart Add"].tap()
        XCTAssertTrue(app.buttons["Undo Smart Add"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Open link Workout mix"].waitForExistence(timeout: 3), "named by its words, with the link")
        XCTAssertEqual(app.buttons["Open link Workout mix"].label, "Open playlist, Spotify")
        XCTAssertTrue(app.buttons["Task options: Checkbox, Repeating"].exists, "a repeating checkbox, not a goal of 12345")
        let field = app.textFields["Add task"]
        if field.exists { XCTAssertFalse((field.value as? String ?? "").contains("spotify"), "the field is cleared") }
    }

    /// A link alone is named for its site until the page's own name is found, then takes it
    /// (`-fakeLinkNames`: made up 3 seconds later, as UI tests never go online).
    @MainActor
    func testALinkAloneTakesThePagesName() throws {
        app.terminate()
        app.launchArguments += ["-fakeLinkNames"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("https://open.spotify.com/track/4PTG3Z\n")
        XCTAssertTrue(app.buttons["Open link Spotify"].waitForExistence(timeout: 3), "named for its site first")
        XCTAssertTrue(app.buttons["Open link Page 4PTG3Z"].waitForExistence(timeout: 8), "then the page's name")
        XCTAssertTrue(app.staticTexts["Page 4PTG3Z"].exists)

        // With words, the words stay.
        addTask.typeText("Workout mix https://open.spotify.com/playlist/9\n")
        XCTAssertTrue(app.buttons["Open link Workout mix"].waitForExistence(timeout: 3))
        sleep(2)
        XCTAssertTrue(app.buttons["Open link Workout mix"].exists, "not renamed")
    }

    /// A Spotify Tracks list (the user, 2026-11-19): a link pasted into Add Item goes on the
    /// item, named for its site and then its page's name; the item's rename shows the link's
    /// line, and its button's hold menu removes it.
    @MainActor
    func testListItemsTakeLinks() throws {
        app.terminate()
        app.launchArguments += ["-fakeLinkNames"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Spotify Tracks")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New task options")).firstMatch.tap()
        app.buttons["List"].firstMatch.tap()
        app.buttons["Add Task"].tap()
        let item = app.textFields["Add item"]
        XCTAssertTrue(item.waitForExistence(timeout: 3))
        item.typeText("https://open.spotify.com/track/4PTG3Z\n")
        XCTAssertTrue(app.buttons["Open link Spotify"].waitForExistence(timeout: 3), "the item, named for its site first")
        XCTAssertTrue(app.buttons["Open link Page 4PTG3Z"].waitForExistence(timeout: 8), "then the page's name")
        item.typeText("Warm-up https://open.spotify.com/track/77\n")
        XCTAssertTrue(app.buttons["Open link Warm-up"].waitForExistence(timeout: 3), "words name it")
        XCTAssertEqual(app.buttons["Open link Warm-up"].label, "Open song, Spotify")
        app.buttons["Done"].firstMatch.tap()  // the keyboard

        // The item's rename: its link's line under the name.
        app.staticTexts["Warm-up"].tap()
        let line = app.textFields["Task link"]
        XCTAssertTrue(line.waitForExistence(timeout: 3))
        XCTAssertEqual(line.value as? String, "open.spotify.com/track/77")
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(line.waitForNonExistence(timeout: 3))

        // Remove Link from its button's menu.
        app.buttons["Open link Warm-up"].press(forDuration: 1.2)
        let remove = app.buttons["Remove Link"]
        XCTAssertTrue(remove.waitForExistence(timeout: 3))
        remove.tap()
        XCTAssertTrue(app.buttons["Open link Warm-up"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Warm-up"].exists, "the item stays")
        XCTAssertTrue(app.buttons["Open link Page 4PTG3Z"].exists)
    }

    /// Several links at once make a list, an item a link, each named for its site until
    /// its page's name comes (the words name the list); a link whose address names it is
    /// named at once.
    @MainActor
    func testSeveralLinksMakeAList() throws {
        app.terminate()
        app.launchArguments += ["-fakeLinkNames"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let addTask = app.addTaskField
        XCTAssertTrue(addTask.waitForExistence(timeout: 3))
        addTask.typeText("Road trip https://open.spotify.com/track/A1 https://open.spotify.com/track/B2 https://en.wikipedia.org/wiki/Route_66\n")
        XCTAssertTrue(app.staticTexts["Road trip"].waitForExistence(timeout: 3), "the words name the list")
        XCTAssertTrue(app.buttons["Task options: List, Carry Over"].exists)
        XCTAssertTrue(app.buttons["Open link Route 66"].exists, "named by its address at once")
        XCTAssertEqual(app.buttons["Open link Route 66"].label, "Open article, Wikipedia")
        XCTAssertTrue(app.buttons["Open link Page A1"].waitForExistence(timeout: 8), "the songs get their names")
        XCTAssertTrue(app.buttons["Open link Page B2"].exists)
        XCTAssertEqual(app.buttons["Open link Page B2"].label, "Open song, Spotify")
    }
}
