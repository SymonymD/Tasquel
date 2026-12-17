//
//  ReviewCodeNotificationPromptUITests.swift
//  TasquelUITests
//
//  Pre-ship code review of 1.3, 2026-12-16: the notification permission is asked "the first
//  time a reminder or an alert is set". A date typed in the new task field (Return's Smart Add)
//  gives the task Settings' date reminder, so it should ask too.
//
//  These run WITHOUT throwaway data (throwaway data never asks), so each needs a fresh install:
//  `xcrun simctl uninstall <UDID> com.symonym.Tasquel` before each test.
//

import XCTest

final class ReviewCodeNotificationPromptUITests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    @MainActor
    private func launchReal() -> XCUIApplication {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = []
        app.launch()
        if app.staticTexts["Welcome to Tasquel"].waitForExistence(timeout: 5) {
            for _ in 0..<4 { app.buttons["Next"].tap() }
            app.buttons["Let's Go!"].tap()
        }
        return app
    }

    @MainActor
    private func openFirstCard(_ app: XCUIApplication) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open ")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    @MainActor
    private func notificationPrompt() -> XCUIElement {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        return springboard.alerts.matching(NSPredicate(format: "label CONTAINS %@", "Notifications")).firstMatch
    }

    /// Finding: a date typed with the task ("Dentist Dec 22") is the task's date at once, with
    /// its reminder, but nothing asks for permission, so the reminder is never scheduled.
    @MainActor
    func testTypedDateAsksForNotificationPermission() throws {
        let app = launchReal()
        openFirstCard(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Dentist Dec 22")
        Thread.sleep(forTimeInterval: 0.6)
        field.typeText("\n")
        Thread.sleep(forTimeInterval: 1.5)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "typed-date-after-return"; shot.lifetime = .keepAlways; add(shot)
        print("REVIEW dentist row exists: \(app.staticTexts["Dentist"].exists)")
        let asked = notificationPrompt().waitForExistence(timeout: 4)
        print("REVIEW notification prompt after typed date: \(asked)")
        XCTAssertTrue(asked, "No notification permission prompt after adding a task with a typed date")
    }

    /// Checked: a typed time with its alert asks.
    @MainActor
    func testTypedTimeAsksForNotificationPermission() throws {
        let app = launchReal()
        openFirstCard(app)
        let field = app.addTaskField
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("Call Mom at 7pm")
        Thread.sleep(forTimeInterval: 0.6)
        field.typeText("\n")
        let asked = notificationPrompt().waitForExistence(timeout: 5)
        print("REVIEW notification prompt after typed time: \(asked)")
        XCTAssertTrue(asked, "No notification permission prompt after adding a task with a typed time")
    }
}
