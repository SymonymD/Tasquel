import XCTest

/// A phrasing test (2026-12-06, cancel links): each phrase typed into a fresh app's Add Task
/// and added with Smart Add (`-smartAddRules`: the rules, no model), then what the screen
/// shows read back: the task's name, mode, date, link, Add Cancel Link, the note and any
/// pop-up. Skipped unless given a file of phrases, one JSON string array:
///   TEST_RUNNER_PHRASINGS_IN=/path/phrases.json TEST_RUNNER_PHRASINGS_OUT=/path/out.jsonl \
///   xcodebuild test … -only-testing:TasquelUITests/PhrasingProbeUITests
/// (a simulator's test runner reads and writes the Mac's files). Each phrase gets a fresh
/// launch, so the card holds only its task.
final class PhrasingProbeUITests: XCTestCase {
    @MainActor
    func testPhrasings() throws {
        let environment = ProcessInfo.processInfo.environment
        guard let input = environment["PHRASINGS_IN"], let output = environment["PHRASINGS_OUT"] else {
            throw XCTSkip("No phrases given (PHRASINGS_IN, PHRASINGS_OUT)")
        }
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        let phrases = try JSONDecoder().decode([String].self, from: Data(contentsOf: URL(fileURLWithPath: input)))
        FileManager.default.createFile(atPath: output, contents: nil)
        let file = try FileHandle(forWritingTo: URL(fileURLWithPath: output))
        defer { try? file.close() }
        for phrase in phrases {
            let result = probe(phrase)
            var line = try JSONSerialization.data(withJSONObject: result, options: [.sortedKeys])
            line.append(0x0A)
            file.write(line)
        }
    }

    @MainActor
    private func probe(_ phrase: String) -> [String: Any] {
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedData", "-smartAddRules", "-smartAddDelay", "0.3"]
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        guard app.buttons["Settings"].waitForExistence(timeout: 5) else { return ["typed": phrase, "error": "no screen"] }
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open Errands,")).firstMatch.tap()
        let field = app.addTaskField
        guard field.waitForExistence(timeout: 3) else { return ["typed": phrase, "error": "no field"] }
        field.typeText(phrase)
        let smartAdd = app.buttons["Smart Add"]
        guard smartAdd.waitForExistence(timeout: 3) else { return ["typed": phrase, "error": "no Smart Add"] }
        smartAdd.tap()
        // Added: its note (Undo), or a pop-up for a task that went into another week.
        let undo = app.buttons["Undo Smart Add"]
        let moved = app.buttons["Moved OK"]
        let deadline = Date().addingTimeInterval(8)
        while Date() < deadline && !undo.exists && !moved.exists { usleep(200_000) }
        // The screen stays on this week (2026-12-08): Show goes to where it went, as the
        // screen used to by itself, so what's read is the same.
        if moved.exists, app.buttons["Moved Show"].exists {
            app.buttons["Moved Show"].tap()
            usleep(1_000_000)
        }
        usleep(500_000)

        func labels(_ query: XCUIElementQuery, _ format: String, _ argument: String) -> [String] {
            query.matching(NSPredicate(format: format, argument)).allElementsBoundByIndex.map(\.label)
        }
        let checkboxes = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ OR label BEGINSWITH %@", "Complete ", "Mark "))
            .allElementsBoundByIndex
            .filter { !$0.label.hasPrefix("Mark all") }
        var result: [String: Any] = [
            "typed": phrase,
            "tasks": checkboxes.map { ["label": $0.label, "value": ($0.value as? String) ?? ""] },
            "options": labels(app.buttons, "label BEGINSWITH %@", "Task options:"),
            "links": app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "Open link ")).allElementsBoundByIndex
                .map { "\($0.identifier) | \($0.label)" },
            "offersCancelLink": app.buttons["Add cancel link"].exists,
            "dateOffers": labels(app.buttons, "label BEGINSWITH %@", "Set date to"),
            "marks": labels(app.buttons, "label BEGINSWITH %@", "Change d"),
            "note": labels(app.staticTexts, "label BEGINSWITH %@", "Added "),
            "popUp": labels(app.staticTexts, "label BEGINSWITH %@", "Added to").filter { _ in moved.exists }
                + labels(app.staticTexts, "label BEGINSWITH %@", "Moved to"),
            "week": labels(app.staticTexts, "label BEGINSWITH %@", "Week of").first ?? "",
        ]
        if !undo.exists && !moved.exists { result["error"] = "nothing added in 8 s" }
        app.terminate()
        return result
    }
}
