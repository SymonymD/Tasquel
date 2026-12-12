//
//  CancelLinkTests.swift
//  TasquelTests
//
//  The user, 2026-12-06: "Cancel LinkedIn premium by Jan 5th" was dated and reminded, and
//  "might be helpful to add a link to something like 'cancel trial by' so the user can go
//  directly to the company's site to cancel". Tasquel ships the cancel or manage pages of
//  common services (`CancelLink`), attached to a task about ending one; for others the row
//  offers Add Cancel Link. Nothing goes online. The days are in 2099.
//

import Testing
import Foundation
@testable import Tasquel

/// Counts page-name lookups (none should happen for a cancel page).
private final class CountingNamer: LinkNaming, @unchecked Sendable {
    private(set) var asked: [URL] = []
    func name(for url: URL) async -> String? {
        asked.append(url)
        return "A page"
    }
}

struct CancelLinkTests {
    @Test("A service named in words about cancelling it, or about its trial, has its page",
          arguments: [
              ("Cancel Netflix trial by Jan 5th", "Netflix"),
              ("Cancel LinkedIn premium by Jan 5th", "LinkedIn Premium"),
              ("cancel disney+ before the 12th", "Disney+"),
              ("Cancel Disney Plus", "Disney+"),
              ("Cancel Disney trial", "Disney+"),
              ("Hulu trial ends Friday", "Hulu"),
              ("Unsubscribe from Spotify", "Spotify"),
              ("Turn off Audible auto-renew", "Audible"),
              ("Cancel my Max subscription", "HBO Max"),
              ("cancel HBO Max", "HBO Max"),
              ("Cancel Apple TV+ trial", "Apple subscriptions"),
              ("Cancel YouTube TV", "YouTube TV"),
              ("Cancel YouTube Premium", "YouTube Premium"),
              ("Cancel Amazon Prime", "Amazon Prime"),
              ("Cancel Prime membership", "Amazon Prime"),
              ("Cancel Kindle Unlimited", "Kindle+"),
              ("Cancel Kindle+ trial", "Kindle+"),
              ("Cancel Duolingo Max", "Duolingo"),
              ("Cancel LinkedIn", "LinkedIn Premium"),
              ("Cancel Peacock", "Peacock"),
              ("End Peacock free trial", "Peacock"),
              ("Cancel ChatGPT Plus", "ChatGPT"),
              ("Cancel the Calm subscription", "Calm"),
              ("Cancel Uber One", "Uber One"),
          ])
    func knownService(words: String, service: String) {
        #expect(CancelLink.service(in: words)?.name == service)
        #expect(CancelLink.page(for: words) != nil)
    }

    @Test("Words not about ending a subscription, or naming a service only in passing, have none",
          arguments: [
              "Watch Netflix", "Pay Netflix bill", "Netflix subscription due", "Start Peloton trial",
              "Sign up for Hulu trial", "Cancel Disney trip", "Cancel Amazon order", "Cancel Uber ride",
              "Cancel DoorDash order", "Max out the 401k", "Calm down before the talk", "Cancel dinner with Max",
              "Cancel prime rib order", "Cancel Max", "Unsubscribe from LinkedIn emails", "Get in the right headspace",
              "Cancel iCloud backup", "Cancel Prime Day order",
          ])
    func notCancelling(words: String) {
        #expect(CancelLink.service(in: words) == nil)
        #expect(CancelLink.page(for: words) == nil)
    }

    @Test("Ending a subscription or trial of a service it doesn't know: offer to add a link")
    func offersLink() {
        #expect(CancelLink.offersLink(for: "Cancel gym membership"))
        #expect(CancelLink.offersLink(for: "Cancel Mubi subscription"))
        #expect(CancelLink.offersLink(for: "Free trial ends Friday"))
        #expect(!CancelLink.offersLink(for: "Cancel dentist appointment"), "nothing to subscribe to")
        #expect(!CancelLink.offersLink(for: "Cancel Netflix trial"), "a known service has its page")
        #expect(!CancelLink.offersLink(for: "Start free trial"))
    }

    @Test("Smart Add reads the page from the words as typed, not the name it made (or its typo fixes)")
    func fromTypedWords() {
        var parsed = ParsedTask(title: "Cancel hula trial", mode: .carryOver)
        parsed.takeCancelPage(from: "cancel hulu trial")
        #expect(parsed.link == CancelLink.page(for: "Cancel Hulu trial"))
        var named = ParsedTask(title: "Cancel Hulu trial", mode: .carryOver)
        named.takeCancelPage()
        #expect(named.link == parsed.link, "without words, its name")
    }

    @Test("Every page is a web address, never looked up, shown as a subscription's page")
    func pages() {
        #expect(CancelLink.services.count >= 25)
        for service in CancelLink.services {
            #expect(service.page.scheme == "https", "\(service.name)")
            #expect(!TaskLink.isWorthAsking(service.page), "\(service.name): never asked for its name")
            #expect(TaskLink.kind(service.page) == .subscription, "\(service.name)")
        }
        #expect(LinkKind.subscription.noun == "subscription page")
    }
}

@MainActor
struct CancelLinkStoreTests {
    private let clock = TestClock(2099, 3, 4)  // a Wednesday
    private let store: ChecklistStore

    init() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "CancelLinkStoreTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let clock = clock
        store = ChecklistStore(directory: directory, defaults: UserDefaults(suiteName: directory.lastPathComponent)!,
                               now: { clock.now }, calendar: { clock.calendar })
    }

    private var cardID: UUID { store.selectedWeek!.categories[0].id }
    private func task(_ id: UUID?) -> ChecklistTask? { store.selectedWeek?.categories.flatMap(\.tasks).first { $0.id == id } }

    @Test("Added, a task about cancelling a service gets its page, and carries over until it's done")
    func attaches() throws {
        let id = store.addParsedTask(ParsedTask(title: "Cancel Hulu trial", mode: .oneTime), categoryID: cardID)
        let added = try #require(task(id))
        #expect(added.link == CancelLink.page(for: "Cancel Hulu trial"))
        #expect(added.mode == .carryOver)
    }

    @Test("A link typed with the words wins; lists and goals get none")
    func typedLinkWins() throws {
        var typed = ParsedTask(title: "Cancel Hulu trial", mode: .carryOver)
        let own = URL(string: "https://example.com/my-hulu")!
        typed.link = own
        #expect(task(store.addParsedTask(typed, categoryID: cardID))?.link == own)
        let list = store.addParsedTask(ParsedTask(title: "Cancel Netflix and Hulu", type: .list, mode: .carryOver), categoryID: cardID)
        #expect(task(list)?.link == nil)
        let goal = store.addParsedTask(ParsedTask(title: "Cancel 3 Netflix trials", type: .goal, mode: .carryOver), categoryID: cardID)
        #expect(task(goal)?.link == nil)
    }

    @Test("A cancel page's name is never asked for, even for a task named for its site")
    func neverOnline() throws {
        let namer = CountingNamer()
        store.linkNamer = namer
        let id = try #require(store.addParsedTask(ParsedTask(title: "Cancel Netflix", mode: .carryOver), categoryID: cardID))
        let page = try #require(task(id)?.link)
        store.lookUpPageName(taskID: id, link: page, title: TaskLink.siteName(page))
        #expect(store.pageNameLookup == nil)
        #expect(namer.asked.isEmpty)
    }

    @Test("No cancel link: the offer stops, also on next week's copy")
    func skipped() throws {
        let id = try #require(store.addParsedTask(ParsedTask(title: "Cancel gym membership", mode: .carryOver), categoryID: cardID))
        #expect(task(id)?.link == nil)
        #expect(task(id)?.offersCancelLink == true)
        store.skipCancelLink(categoryID: cardID, taskID: id)
        #expect(task(id)?.skipsCancelLink == true)
        #expect(task(id)?.offersCancelLink == false)
        store.navigateToDate(clock.calendar.date(from: DateComponents(year: 2099, month: 3, day: 11, hour: 12))!)
        let copy = try #require(store.selectedWeek?.categories[0].tasks.first { $0.title == "Cancel gym membership" })
        #expect(copy.skipsCancelLink)
    }

    @Test("The offer is for a checkbox still to do, with no link")
    func offerShows() throws {
        let id = try #require(store.addParsedTask(ParsedTask(title: "Cancel gym membership", mode: .carryOver), categoryID: cardID))
        store.setTaskLink(categoryID: cardID, taskID: id, link: URL(string: "https://example.com/cancel"))
        #expect(task(id)?.offersCancelLink == false, "it has one")
        let done = try #require(store.addParsedTask(ParsedTask(title: "Cancel yoga membership", mode: .carryOver), categoryID: cardID))
        store.toggleTask(categoryID: cardID, taskID: done)
        #expect(task(done)?.offersCancelLink == false, "done")
    }
}
