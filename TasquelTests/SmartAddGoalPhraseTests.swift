//
//  SmartAddGoalPhraseTests.swift
//  TasquelTests
//
//  Goal phrases the 2026-11-22 switcher study's testers typed, and what Smart Add's rules
//  should make of them (`reviews/switcher-study-2026-11-22/`, claims D4, D5, P1, P2, W2,
//  R1–R3, M4, M6, H3). Each was misread before.
//

import Testing
import Foundation
@testable import Tasquel

/// Smart Add without the model: the pipeline `RulesOnlyTaskParser` runs, with the model's
/// answer just the words as a checkbox's title.
@MainActor
private func rules(_ text: String) async throws -> ParsedTask {
    try await AppleIntelligenceTaskParser.parse(text) { ParsedTask(title: $0) }
}

@MainActor
struct SmartAddGoalPhraseTests {

    // MARK: An amount, then "a week" or "this week"

    @Test("An amount and then \"a week\" is the week's total, repeating, and \"a week\" leaves the name", arguments: [
        ("Run 20 km a week", "Run", 20.0, "km"),
        ("Read 50 pages a week for book club", "Read for book club", 50, "pages"),
        ("Swim 3 km per week", "Swim", 3, "km"),
    ] as [(String, String, Double, String)])
    func amountAWeek(text: String, title: String, target: Double, unit: String) async throws {
        let parsed = try await rules(text)
        #expect(parsed.type == .goal)
        #expect(parsed.goalTarget == target)
        #expect(parsed.goalUnit == unit)
        #expect(parsed.mode == .repeating)
        #expect(parsed.title == title)
    }

    @Test("An amount and then \"this week\": \"this week\" leaves the name, and it doesn't repeat", arguments: [
        ("Pharmacology 6 hours this week", "Pharmacology", 360.0),
        ("Practice guitar 1 hour 30 minutes this week", "Practice guitar", 90),
    ] as [(String, String, Double)])
    func amountThisWeek(text: String, title: String, minutes: Double) async throws {
        let parsed = try await rules(text)
        #expect(parsed.type == .goal)
        #expect(parsed.goalKind == .time)
        #expect(parsed.goalTarget == minutes)
        #expect(parsed.mode != .repeating)
        #expect(parsed.title == title)
    }

    // MARK: The name, then a number and how often

    @Test("\"No-spend days: 3 this week\": a goal of 3 days; \"this\" isn't a unit")
    func countAfterNameThisWeek() async throws {
        let parsed = try await rules("No-spend days: 3 this week")
        #expect(parsed.type == .goal)
        #expect(parsed.goalTarget == 3)
        #expect(parsed.goalUnit == "days")
        #expect(parsed.mode != .repeating)
        #expect(parsed.title == "No-spend days")
    }

    @Test("\"Billable hours 25 this week\": 25 hours, a time goal")
    func hoursAfterName() async throws {
        let parsed = try await rules("Billable hours 25 this week")
        #expect(parsed.type == .goal)
        #expect(parsed.goalKind == .time)
        #expect(parsed.goalTarget == 1500)
        #expect(parsed.title == "Billable hours")
    }

    @Test("\"Push-ups 50 a day\": a Day goal of 50 push-ups on 7 days, repeating")
    func countAfterNameADay() async throws {
        let parsed = try await rules("Push-ups 50 a day")
        #expect(parsed.type == .goal)
        #expect(parsed.goalTarget == 50)
        #expect(parsed.goalStep == nil)
        #expect(parsed.goalDays == 7)
        #expect(parsed.goalPeriod == .day)
        #expect(parsed.goalUnit == "push-ups")
        #expect(parsed.mode == .repeating)
        #expect(parsed.title == "Push-ups")
    }

    @Test("Without how often, a number after the name is still left to the model (\"pushups 100\")")
    func trailingNumberStillNotAnAmount() async throws {
        let parsed = try await rules("pushups 100")
        #expect(parsed.type == .checkbox)
        #expect(parsed.goalTarget == nil)
    }

    @Test("Words that end in s but aren't things counted are never a unit", arguments: [
        "Give 3 this week", "Do 2 plus 1", "Spend 20 less",
    ])
    func notUnits(text: String) async throws {
        let parsed = try await rules(text)
        #expect(!["this", "plus", "less"].contains(parsed.goalUnit))
    }

    // MARK: Money

    @Test("\"Save $150 a week for the trip\": 150 dollars, repeating")
    func dollarsAWeek() async throws {
        let parsed = try await rules("Save $150 a week for the trip")
        #expect(parsed.type == .goal)
        #expect(parsed.goalTarget == 150)
        #expect(parsed.goalKind == .custom)
        #expect(parsed.goalUnit == "dollars")
        #expect(parsed.mode == .repeating)
        #expect(parsed.title == "Save for the trip")
    }

    @Test("\"Trip fund $3,000 by June\": 3,000 dollars")
    func dollarsWithThousands() async throws {
        let parsed = try await rules("Trip fund $3,000 by June")
        #expect(parsed.type == .goal)
        #expect(parsed.goalTarget == 3000)
        #expect(parsed.goalUnit == "dollars")
        #expect(parsed.title == "Trip fund by June")
    }

    // MARK: Other phrases

    @Test("\"Morning and night\" is twice a day", arguments: [
        "blood pressure pills morning and night",
        "blood pressure pills every morning and evening",
    ])
    func morningAndNight(text: String) async throws {
        let parsed = try await rules(text)
        #expect(parsed.type == .goal)
        #expect(parsed.goalTarget == 2, "twice a day")
        #expect(parsed.goalPeriod == .day && parsed.goalDays == 7)
        #expect(parsed.mode == .repeating)
        #expect(parsed.title == "Blood pressure pills")
    }

    @Test("\"Due Monday\": the day, and \"due\" leaves the name")
    func dueWeekday() async throws {
        let parsed = try await rules("Care plan for clinical, due Monday")
        #expect(parsed.day == 2)
        #expect(parsed.title == "Care plan for clinical")
    }

    @Test("One word between the number and what's counted: \"Learn 2 new songs\"", arguments: [
        ("Learn 2 new songs", "Learn", 2.0, "new songs"),
        ("Do 3 long runs", "Long runs", 3, "long runs"),
    ] as [(String, String, Double, String)])
    func describedUnit(text: String, title: String, target: Double, unit: String) async throws {
        let parsed = try await rules(text)
        #expect(parsed.type == .goal)
        #expect(parsed.goalTarget == target)
        #expect(parsed.goalUnit == unit)
        #expect(parsed.title == title)
    }

    @Test("Numbers that name things still aren't amounts", arguments: [
        "Chapter 4 notes", "Room 101 cleanup", "Exam 3 review",
    ])
    func labelNumbersUnchanged(text: String) async throws {
        let parsed = try await rules(text)
        #expect(parsed.goalTarget == nil)
    }
}
