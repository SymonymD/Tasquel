//
//  HelpSearchTests.swift
//  TasquelTests
//
//  Search in Help (the user, 2026-12-08: "a help helper", plain search, its magnifying glass
//  left of the tabs): every entry of every tab that holds each word typed, in its title or its
//  text, capitals and accents aside; an everyday word also finds Help's own ("remove" finds
//  Delete). Entries whose title holds a word come first, then by tab.
//

import Testing
import Foundation
@testable import Tasquel

@MainActor
struct HelpSearchTests {
    private func titles(_ words: String) -> [String] { HelpSearch.entries(matching: words).map(\.title) }

    @Test("Nothing typed finds nothing")
    func empty() {
        #expect(HelpSearch.entries(matching: "").isEmpty)
        #expect(HelpSearch.entries(matching: "   ").isEmpty)
    }

    @Test("A word in an entry's text finds it, capitals aside, from any tab")
    func wordInText() {
        let found = HelpSearch.entries(matching: "SOMEDAY")
        #expect(found.contains { $0.title == "Is there a Someday list?" && $0.tab == "Q&A" })
    }

    @Test("Every word must be there")
    func everyWord() {
        #expect(titles("skip trash").contains("Rename, Reorder and Delete"))
        #expect(!titles("skip zebra").contains("Rename, Reorder and Delete"))
    }

    @Test("Skipping a date and a missed date are in Help, in Dates (the switcher study of 2026-12-12: picks (a) and (b))")
    func skipAndMissedDates() {
        let entry = HelpSearch.entries(matching: "missed").first { $0.title == "Skip or Miss a Date" }
        #expect(entry?.tab == "Dates")
        #expect(titles("skip date").first == "Skip or Miss a Date", "its title first")
        #expect(titles("bring back").contains("Skip or Miss a Date"))
        #expect(titles("bill paid").contains("Skip or Miss a Date"), "bills stay until paid")
        #expect(titles("skip repeating").contains("Rename, Reorder and Delete"), "the swipe's Skip, for any repeat")
    }

    @Test("The calendar's circles are found by circle, ring or the colors (the user, 2026-12-09: a green circle read as today, and nothing in Help said what it was)")
    func calendarCircles() {
        #expect(titles("circle").first == "Circles in the Calendar", "its title first")
        #expect(titles("ring").contains("Circles in the Calendar"), "ring → circle")
        #expect(titles("green circle").contains("Circles in the Calendar"))
        #expect(titles("purple").contains("Circles in the Calendar"))
    }

    @Test("Every Month on a weekday and Hide Until have entries of their own in Dates (2026-12-10)")
    func monthlyWeekday() {
        #expect(HelpSearch.entries(matching: "weekday").contains { $0.title == "Repeat on a Weekday" && $0.tab == "Dates" })
        #expect(HelpSearch.entries(matching: "hide").contains { $0.title == "Hide Until" && $0.tab == "Dates" })
        #expect(titles("2nd saturday").contains("Repeat on a Weekday"))
    }

    @Test("An everyday word finds Help's own")
    func everydayWords() {
        #expect(titles("remove").contains("Rename, Reorder and Delete"), "remove → delete")
        #expect(!titles("notification").isEmpty, "notification → alert")
    }

    @Test("Entries whose title holds the word come first")
    func titlesFirst() throws {
        let found = HelpSearch.entries(matching: "delete")
        let first = try #require(found.first)
        #expect(first.title.localizedStandardContains("delete"))
        let firstWithout = found.firstIndex { !$0.title.localizedStandardContains("delete") } ?? found.count
        #expect(found[firstWithout...].allSatisfy { !$0.title.localizedStandardContains("delete") })
    }

    @Test("The words found are marked in the text, whatever their capitals")
    func marks() {
        let ranges = HelpSearch.ranges(of: ["trash"], in: "Tap the Trash, then trash it.")
        #expect(ranges.count == 2)
    }
}
