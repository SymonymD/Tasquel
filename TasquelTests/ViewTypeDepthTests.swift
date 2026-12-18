//
//  ViewTypeDepthTests.swift
//  TasquelTests
//
//  A phone gives the main thread 1 MB of stack; a simulator, 8 MB. Working out a view's type
//  takes a frame or two of stack for each level it's nested, on top of the layout already under
//  way, so a deep enough view type crashes a phone while every simulator test passes: a card
//  with a goal crashed as it opened on 2026-11-27 and again on 2026-12-01. These tests keep the
//  task row's view type under a depth a phone has room for, so a simulator run catches it.
//  Since 2026-12-15 a Debug simulator's main thread is held to the phone's 1 MB as well
//  (`PhoneStack`), so going past it crashes there too.
//

import Testing
import Foundation
import SwiftUI
@testable import Tasquel

/// The deepest generic nesting in a type's name: "A<B<C>, D>" is 2.
func genericDepth(of type: Any.Type) -> Int {
    var depth = 0, deepest = 0
    for character in String(reflecting: type) {
        if character == "<" { depth += 1; deepest = max(deepest, depth) }
        if character == ">" { depth -= 1 }
    }
    return deepest
}

@MainActor
struct ViewTypeDepthTests {
    /// The most a part of the row worked out on its own may nest. On 2026-12-01 the parts that
    /// crashed a phone measured 24 (the steps row) and 38 (the goal editor; the set-goal form,
    /// 38 too, hadn't crashed yet); fixed, they measured 8 to 14.
    static let budget = 20
    /// The most the row's own type may nest, its parts apart: what it measured once they were
    /// (2026-12-01), so it doesn't grow without a look. Raise it only after a check on a phone.
    static let rowBudget = 64

    @Test("A task row with a goal: its view type stays shallow enough for a phone")
    func goalRowDepth() throws {
        let clock = TestClock(2099, 3, 4)
        let directory = FileManager.default.temporaryDirectory.appending(path: "ViewTypeDepthTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent)!,
                                   now: { clock.now }, calendar: { clock.calendar })
        let card = try #require(store.selectedWeek?.categories.first?.id)
        let id = try #require(store.addTask(categoryID: card, title: "Water", mode: .repeating, type: .goal))
        let task = try #require(store.viewedTask(card, id))
        let row = TaskRowCard(task: task, categoryID: card, store: store, isEditing: false)
        let depth = genericDepth(of: type(of: row.body))
        print("VIEW-TYPE-DEPTH TaskRowCard.body: \(depth)")
        for (name, part) in TaskRowCard.typeBoundaries(task: task, categoryID: card, store: store) {
            print("VIEW-TYPE-DEPTH \(name): \(genericDepth(of: part))")
            #expect(genericDepth(of: part) <= Self.budget, "\(name) nests \(genericDepth(of: part)) deep")
        }
        #expect(depth <= Self.rowBudget, "TaskRowCard nests \(depth) deep")
    }

    /// A task's type and mode popup, worked out as it opens (JB, on the phone, 2026-12-15 8:45
    /// PM: tapping a task's type and mode button crashed the app once Reminder · Weekly · Time
    /// became a ladder of nine layouts). With a time, a date that repeats, a day and Weekly, so
    /// every row it can have is there; and in the add row's panel.
    @Test("A task's options popup: its view type stays shallow enough for a phone", arguments: [false, true])
    func optionsPickerDepth(inPanel: Bool) {
        let picker = TaskOptionsPicker(
            type: .checkbox, mode: .carryOver, theme: .system, rc: .green,
            onSelectType: { _ in }, onSelectMode: { _ in }, onAdd: inPanel ? {} : nil, onDone: inPanel ? nil : {},
            day: 5, onSelectDay: { _ in }, date: DayKey(year: 2026, month: 12, day: 18), dateRepeat: .everyTwoWeeks,
            onSelectDate: { _, _, _, _ in }, time: 600, onSelectTime: { _, _, _ in }, datesRemind: true, inPanel: inPanel)
        let depth = genericDepth(of: type(of: picker.body))
        print("VIEW-TYPE-DEPTH TaskOptionsPicker.body (panel \(inPanel)): \(depth)")
        #expect(depth <= Self.pickerBudget, "TaskOptionsPicker nests \(depth) deep")
    }

    /// The new task field's bar (JB, 2026-12-15 8:50 PM: Smart Add right of the type and mode
    /// button, growing when lit): one custom layout, no ladder of layouts.
    @Test("The new task field's bar stays shallow")
    func addRowBarDepth() {
        let bar = AddRowBar(options: AnyView(Text("Options")), done: AnyView(Text("Done")), lit: true,
                            smartAdd: { AnyView(Text($0 ? "Smart Add" : "✨")) })
        let depth = genericDepth(of: type(of: bar.body))
        print("VIEW-TYPE-DEPTH AddRowBar.body: \(depth)")
        #expect(depth <= Self.budget, "AddRowBar nests \(depth) deep")
    }

    /// The tour's Smart Add drawing with its keyboard bar (1.3), also Help ▸ Tasks' graphic.
    @Test("The Smart Add drawing stays shallow")
    func smartAddDrawingDepth() {
        let depth = genericDepth(of: type(of: SmartAddAnimation().content(.finished)))
        print("VIEW-TYPE-DEPTH SmartAddAnimation.content: \(depth)")
        #expect(depth <= Self.budget, "SmartAddAnimation nests \(depth) deep")
    }

    /// What the popup measured once its row's ladder was erased (2026-12-15), so it doesn't
    /// grow without a look. Raise it only after the popup has opened in a simulator held to
    /// the phone's stack (`PhoneStack`) and on a phone.
    static let pickerBudget = 46

    #if targetEnvironment(simulator)
    /// The simulator's main thread is held to a phone's 1 MB (`PhoneStack`, Debug only), so a
    /// screen that would run a phone's stack out crashes in every test run and screenshot round
    /// too (2026-12-15: a task's popup crashed the phone and passed every simulator test).
    @Test("The simulator's main thread has a phone's stack")
    func simulatorHasAPhonesStack() {
        #expect(PhoneStack.isInstalled)
        #expect(PhoneStack.peakBytes > 0 && PhoneStack.peakBytes < PhoneStack.phoneBytes)
    }
    #endif
}
