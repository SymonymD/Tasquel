import Testing
import Foundation
@testable import Tasquel

/// A store of its own (throwaway folder and defaults), on the test's clock.
private func makeLinkStore(clock: TestClock? = nil) -> ChecklistStore {
    let url = FileManager.default.temporaryDirectory.appending(path: "TaskLink-\(UUID().uuidString)")
    try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    let defaults = UserDefaults(suiteName: "TaskLink-\(UUID().uuidString)")!
    guard let clock else { return ChecklistStore(directory: url, defaults: defaults) }
    return ChecklistStore(directory: url, defaults: defaults, now: { clock.now }, calendar: { clock.calendar })
}

/// Answers every page-name lookup with `answer`, counting them.
private final class StubNamer: LinkNaming, @unchecked Sendable {
    let answer: String?
    private(set) var asked: [URL] = []
    init(_ answer: String?) { self.answer = answer }
    func name(for url: URL) async -> String? {
        asked.append(url)
        return answer
    }
}

/// Links in tasks (1.2 step 3): taken out of what's typed, named for their site, kept and
/// followed by copies like a name, and old files load without them.
struct TaskLinkTests {
    @Test("A pasted link is taken out of the words, which name the task; a link alone leaves none")
    func split() throws {
        let mix = try #require(TaskLink.split("Workout mix https://open.spotify.com/playlist/37i9dQZF1DX76Wlfdnj7AP"))
        #expect(mix.words == "Workout mix")
        #expect(mix.link.absoluteString == "https://open.spotify.com/playlist/37i9dQZF1DX76Wlfdnj7AP")
        #expect(TaskLink.split("Workout mix - https://open.spotify.com/x")?.words == "Workout mix", "the dash goes too")
        #expect(TaskLink.split("Recipe: https://cooking.nytimes.com/recipes/1")?.words == "Recipe")
        #expect(TaskLink.split("https://open.spotify.com/x")?.words == "")
        let later = try #require(TaskLink.split("Read www.nytimes.com/section later"))
        #expect(later.words == "Read later")
        #expect(later.link.absoluteString == "https://www.nytimes.com/section", "www. alone gets https")
        #expect(TaskLink.split("Old http://example.com/page")?.link.absoluteString == "http://example.com/page",
                "a link written with http keeps it")
    }

    @Test("Words that only look like links aren't taken for one")
    func notLinks() {
        for words in ["Read book.com", "Release v1.2", "Q4 planning deck", "e.g. call mom", "javascript:alert(1)",
                      "Email sam@example.com", "Bugs 1.0.3", "Gym 3x per week"] {
            #expect(TaskLink.split(words) == nil, "\(words)")
        }
    }

    @Test("A link typed on the rename's link line: a web address, with https added; nothing else")
    func typedLinks() {
        #expect(TaskLink.url(from: " open.spotify.com/x ")?.absoluteString == "https://open.spotify.com/x")
        #expect(TaskLink.url(from: "http://example.com")?.absoluteString == "http://example.com")
        #expect(TaskLink.url(from: "HTTPS://Example.com/A")?.host() == "Example.com")
        for typed in ["", "hello", "not a link", "https://", "javascript:alert(1)", "ftp://example.com", "file:///etc/hosts"] {
            #expect(TaskLink.url(from: typed) == nil, "\(typed)")
        }
    }

    @Test("A rename edits the link with the name: one pasted into the name replaces it, the line changes or removes it")
    func renameEditsTheLink() throws {
        let track = try #require(URL(string: "https://open.spotify.com/track/4uLU6hMCjMI75M1A2tKUQC"))
        let album = try #require(URL(string: "https://music.apple.com/us/album/1"))
        // Nothing changed: the name and link as they were.
        var edited = TaskLink.edited(name: "Spotify", linkLine: track.absoluteString, had: track)
        #expect(edited.title == "Spotify" && edited.link == track)
        // A new name, the link kept.
        edited = TaskLink.edited(name: "  Song for Friday ", linkLine: track.absoluteString, had: track)
        #expect(edited.title == "Song for Friday" && edited.link == track)
        // A link pasted into the name is the link now, whatever the line says; the words name it.
        edited = TaskLink.edited(name: "Album night \(album.absoluteString)", linkLine: track.absoluteString, had: track)
        #expect(edited.title == "Album night" && edited.link == album)
        // Pasted over the whole name: named for its site.
        edited = TaskLink.edited(name: album.absoluteString, linkLine: nil, had: nil)
        #expect(edited.title == "Apple Music" && edited.link == album)
        // A task with no link gets one the same way; with none pasted, it still has none.
        edited = TaskLink.edited(name: "Read", linkLine: nil, had: nil)
        #expect(edited.title == "Read" && edited.link == nil)
        // The line edited: the new address, https added.
        edited = TaskLink.edited(name: "Spotify", linkLine: "www.nytimes.com/section", had: track)
        #expect(edited.link?.absoluteString == "https://www.nytimes.com/section")
        // Emptied, or taken away by its ✕: no link.
        #expect(TaskLink.edited(name: "Spotify", linkLine: "  ", had: track).link == nil)
        #expect(TaskLink.edited(name: "Spotify", linkLine: nil, had: track).link == nil)
        // Not a web address: the old link stays.
        #expect(TaskLink.edited(name: "Spotify", linkLine: "not a link", had: track).link == track)
        // The line shows a link without https, and an unchanged line is the same link; http stays.
        #expect(TaskLink.shown(track) == "open.spotify.com/track/4uLU6hMCjMI75M1A2tKUQC")
        #expect(TaskLink.edited(name: "Spotify", linkLine: TaskLink.shown(track), had: track).link == track)
        let plain = try #require(URL(string: "http://example.com/a?b=1#c"))
        #expect(TaskLink.shown(plain) == "http://example.com/a?b=1#c")
        #expect(TaskLink.edited(name: "Page", linkLine: TaskLink.shown(plain), had: plain).link == plain)
        // An emptied name comes back empty (the field decides: Return deletes).
        #expect(TaskLink.edited(name: " ", linkLine: track.absoluteString, had: track).title.isEmpty)
    }

    @Test("A link is named for its site, else its host without www.")
    func siteNames() {
        let names = [
            "https://open.spotify.com/playlist/1": "Spotify",
            "https://youtu.be/abc": "YouTube",
            "https://www.youtube.com/watch?v=1": "YouTube",
            "https://music.youtube.com/x": "YouTube Music",
            "https://music.apple.com/us/album/1": "Apple Music",
            "https://www.google.com/maps/place/x": "Google Maps",
            "https://www.google.com/search?q=x": "google.com",
            "https://en.m.wikipedia.org/wiki/Raccoon": "Wikipedia",
            "https://www.nytimes.com/2026/11/19/x.html": "nytimes.com",
            "https://cooking.nytimes.com/recipes/1": "cooking.nytimes.com",
        ]
        for (link, name) in names { #expect(TaskLink.siteName(URL(string: link)!) == name, "\(link)") }
    }

    @Test("A task added with a link keeps it; next week's copies keep it and follow a new one; a copy's own change is its own")
    func copiesKeepTheLink() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeLinkStore(clock: clock)
        func view(_ day: Int) {
            store.navigateToDate(clock.calendar.date(from: DateComponents(year: 2099, month: 3, day: day, hour: 12))!)
        }
        func card() -> Tasquel.Category { store.selectedWeek!.categories[0] }
        let mix = URL(string: "https://open.spotify.com/playlist/1")!
        var parsed = ParsedTask(title: "Workout mix", mode: .repeating)
        parsed.link = mix
        let id = try #require(store.addParsedTask(parsed, categoryID: card().id))
        #expect(card().tasks.first { $0.id == id }?.link == mix)
        view(11)
        #expect(card().tasks.first { $0.repeatsFrom == id }?.link == mix, "next week's copy keeps it")

        view(4)
        let newMix = URL(string: "https://open.spotify.com/playlist/2")!
        store.setTaskLink(categoryID: card().id, taskID: id, link: newMix)
        #expect(card().tasks.first { $0.id == id }?.isUserEdited == true, "a new link is an edit")
        view(11)
        #expect(card().tasks.first { $0.repeatsFrom == id }?.link == newMix, "and follows a new one")

        let copy = try #require(card().tasks.first { $0.repeatsFrom == id })
        store.setTaskLink(categoryID: card().id, taskID: copy.id, link: nil)
        #expect(card().tasks.first { $0.id == copy.id }?.link == nil)
        view(4)
        #expect(card().tasks.first { $0.id == id }?.link == newMix, "this week's keeps its own")
        store.setTaskLink(categoryID: card().id, taskID: id, link: mix)
        view(11)
        #expect(card().tasks.first { $0.id == copy.id }?.link == nil, "a copy changed in its week doesn't follow")
    }

    @Test("A carry-over task's copy keeps its link")
    func carriedCopyKeepsTheLink() throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeLinkStore(clock: clock)
        let card = store.selectedWeek!.categories[0]
        var parsed = ParsedTask(title: "Read the article", mode: .carryOver)
        parsed.link = URL(string: "https://www.nytimes.com/x")
        let id = try #require(store.addParsedTask(parsed, categoryID: card.id))
        store.navigateToDate(clock.calendar.date(from: DateComponents(year: 2099, month: 3, day: 11, hour: 12))!)
        let copy = try #require(store.selectedWeek!.categories[0].tasks.first { $0.carriedFrom == id })
        #expect(copy.link == parsed.link)
    }

    @Test("Files from before links load without one; a link that can't be read is dropped, not the task")
    @MainActor func decoding() throws {
        let plain = try JSONDecoder().decode(ChecklistTask.self, from: Data(#"{"title":"Gym"}"#.utf8))
        #expect(plain.link == nil)
        let linked = try JSONDecoder().decode(ChecklistTask.self, from: Data(#"{"title":"Mix","link":"https://open.spotify.com/x"}"#.utf8))
        #expect(linked.link?.host() == "open.spotify.com")
        let odd = try JSONDecoder().decode(ChecklistTask.self, from: Data(#"{"title":"Mix","link":42}"#.utf8))
        #expect(odd.title == "Mix" && odd.link == nil)
        let again = try JSONDecoder().decode(ChecklistTask.self, from: JSONEncoder().encode(linked))
        #expect(again.link == linked.link, "saved and read back")
    }

    @Test("Setting the same link changes nothing (no edit, no card edit time)")
    func sameLinkIsNoEdit() throws {
        let store = makeLinkStore()
        let card = store.selectedWeek!.categories[0]
        let id = try #require(store.addTask(categoryID: card.id, title: "Mix"))
        let link = URL(string: "https://open.spotify.com/x")!
        store.setTaskLink(categoryID: card.id, taskID: id, link: link)
        let times = store.categoryEditTimes
        store.setTaskLink(categoryID: card.id, taskID: id, link: link)
        #expect(store.categoryEditTimes == times)
    }

    @Test("A page's name: og:title, else twitter:title, else its title; entities decoded; the site's name off")
    func pageNames() {
        let track = URL(string: "https://open.spotify.com/track/4PTG3Z6ehGkBFwjybzWkR8")!
        func named(_ html: String, _ url: URL = track) -> String? { TaskLink.pageName(fromHTML: html, for: url) }
        #expect(named(#"<head><title>Never Gonna Give You Up - Song, Lyrics, and Music Video by Rick Astley | Spotify</title><meta property="og:title" content="Never Gonna Give You Up"/>"#)
                == "Never Gonna Give You Up")
        #expect(named(#"<META content='Rock &amp; Roll &#39;87&#x27;' NAME="twitter:title">"#) == "Rock & Roll '87'", "either order, either quote, any case")
        #expect(named("<title>\n  Beast   Mode | Spotify Playlist\n</title>") == "Beast Mode")
        #expect(named(#"<meta property="og:title" content="Listen to Whenever You Need Somebody - Single by Rick Astley | Spotify">"#)
                == "Whenever You Need Somebody - Single by Rick Astley")
        let video = URL(string: "https://www.youtube.com/watch?v=dQw4w9WgXcQ")!
        #expect(named(#"<title>YouTube</title><body><meta property="og:title" content="Rick Astley - Never Gonna Give You Up (Official Video)">"#, video)
                == "Rick Astley - Never Gonna Give You Up (Official Video)", "the artist isn't taken for the site")
        #expect(named("<title>Big Pop Mix - YouTube</title>", video) == "Big Pop Mix")
        #expect(named("<title>Whenever You Need Somebody by Rick Astley on Apple Music</title>", URL(string: "https://music.apple.com/us/album/1")!)
                == "Whenever You Need Somebody by Rick Astley")
        #expect(named("<title>GitHub - swiftlang/swift: The Swift Programming Language</title>", URL(string: "https://github.com/apple/swift")!)
                == "swiftlang/swift: The Swift Programming Language", "the site's name in front")
        #expect(named("<title>Rick Astley - Never Gonna Give You Up</title>", video) == "Rick Astley - Never Gonna Give You Up")
        // A page that turns apps away names only its site: nothing to take.
        #expect(named("<title>nytimes.com</title>", URL(string: "https://www.nytimes.com/2026/x.html")!) == nil)
        #expect(named("<title>Amazon.com</title>", URL(string: "https://www.amazon.com/dp/1")!) == nil)
        #expect(named("<title>YouTube</title>", video) == nil)
        #expect(named("<p>No head</p>") == nil)
        #expect(named(#"<meta property="og:title" content="  ">"#) == nil)
        let long = String(repeating: "word ", count: 40)
        let cut = named("<title>\(long)</title>")
        #expect(cut?.hasSuffix("…") == true && (cut?.count ?? 0) <= 101, "long names cut at a word")
    }

    @Test("A task named for its link's site gets the page's name; one with words, or renamed meanwhile, keeps its own")
    @MainActor func lookedUpNames() async throws {
        let store = makeLinkStore()
        let namer = StubNamer("Never Gonna Give You Up")
        store.linkNamer = namer
        let card = try #require(store.selectedWeek?.categories.first)
        let track = URL(string: "https://open.spotify.com/track/4PTG3Z6ehGkBFwjybzWkR8")!
        func title(_ id: UUID) -> String? { store.selectedWeek?.categories.flatMap(\.tasks).first { $0.id == id }?.title }

        // A link alone: named "Spotify", then the track's name.
        var alone = ParsedTask(title: TaskLink.siteName(track), mode: .oneTime)
        alone.link = track
        let id = try #require(store.addParsedTask(alone, categoryID: card.id))
        await store.pageNameLookup?.value
        #expect(title(id) == "Never Gonna Give You Up")
        #expect(namer.asked == [track])

        // With words: no lookup.
        var worded = ParsedTask(title: "Workout mix", mode: .oneTime)
        worded.link = URL(string: "https://open.spotify.com/playlist/1")
        let wordedID = try #require(store.addParsedTask(worded, categoryID: card.id))
        #expect(namer.asked.count == 1 && title(wordedID) == "Workout mix")

        // Renamed, or given another link, before the name comes: kept.
        var second = ParsedTask(title: "Spotify", mode: .oneTime)
        second.link = URL(string: "https://open.spotify.com/track/2")
        let secondID = try #require(store.addParsedTask(second, categoryID: card.id))
        store.renameTask(categoryID: card.id, taskID: secondID, newTitle: "My song")
        await store.pageNameLookup?.value
        #expect(title(secondID) == "My song", "renamed meanwhile")

        // A new link on a task named for the old one's site: looked up again.
        let third = try #require(store.addTask(categoryID: card.id, title: "Spotify"))
        store.setTaskLink(categoryID: card.id, taskID: third, link: track)
        await store.pageNameLookup?.value
        #expect(title(third) == "Never Gonna Give You Up")
        store.takePageName("Other", taskID: third, link: URL(string: "https://open.spotify.com/track/9")!)
        #expect(title(third) == "Never Gonna Give You Up", "another link's name isn't taken")

        // No name found: the site's stays. No namer (unit tests, throwaway data): no lookup.
        store.linkNamer = StubNamer(nil)
        var quiet = ParsedTask(title: "Spotify", mode: .oneTime)
        quiet.link = URL(string: "https://open.spotify.com/track/3")
        let quietID = try #require(store.addParsedTask(quiet, categoryID: card.id))
        await store.pageNameLookup?.value
        #expect(title(quietID) == "Spotify")
        #expect(makeLinkStore().linkNamer == nil, "a store isn't online unless made so")
    }

    @Test("A list's items take links: added, named for the site and then the page, kept by copies, followed by an untouched copy")
    @MainActor func itemLinks() async throws {
        let clock = TestClock(2099, 3, 4)
        let store = makeLinkStore(clock: clock)
        let namer = StubNamer("Never Gonna Give You Up")
        store.linkNamer = namer
        func view(_ day: Int) {
            store.navigateToDate(clock.calendar.date(from: DateComponents(year: 2099, month: 3, day: day, hour: 12))!)
        }
        func card() -> Tasquel.Category { store.selectedWeek!.categories[0] }
        let list = try #require(store.addParsedTask(ParsedTask(title: "Spotify Tracks", type: .list, mode: .repeating), categoryID: card().id))
        func items(_ id: UUID) -> [SubTask] { card().tasks.first { $0.id == id || $0.repeatsFrom == id }?.subtasks ?? [] }

        let track = URL(string: "https://open.spotify.com/track/4PTG3Z6ehGkBFwjybzWkR8")!
        #expect(store.addSubtask(categoryID: card().id, taskID: list, title: "Spotify", link: track))
        await store.pageNameLookup?.value
        #expect(items(list).map(\.title) == ["Never Gonna Give You Up"], "named for its site, then the page")
        #expect(items(list).first?.link == track)
        let other = URL(string: "https://open.spotify.com/track/2")!
        #expect(store.addSubtask(categoryID: card().id, taskID: list, title: "Gym song", link: other))
        #expect(namer.asked == [track], "words given: no lookup")

        view(11)
        #expect(items(list).map(\.link) == [track, other], "next week's copy keeps them")
        view(4)
        let newer = URL(string: "https://open.spotify.com/track/3")!
        let item = try #require(items(list).last)
        store.setSubtaskLink(categoryID: card().id, taskID: list, subtaskID: item.id, link: newer)
        #expect(card().tasks.first { $0.id == list }?.isUserEdited == true, "a new link is an edit")
        view(11)
        #expect(items(list).last?.link == newer, "an untouched copy's item of its name follows")

        // Old files' items load without one.
        let old = try JSONDecoder().decode(SubTask.self, from: Data(#"{"title":"Milk"}"#.utf8))
        #expect(old.link == nil)
        let saved = try JSONDecoder().decode(SubTask.self, from: JSONEncoder().encode(SubTask(title: "Song", link: track)))
        #expect(saved.link == track)
    }

    @Test("A link's kind from its address alone: Spotify's songs and podcasts apart, videos, places, shopping…")
    func kinds() {
        let kinds: [String: LinkKind] = [
            "https://open.spotify.com/track/4PTG3Z": .song, "https://open.spotify.com/intl-de/album/1": .album,
            "https://open.spotify.com/playlist/37i9": .playlist, "https://open.spotify.com/artist/0gx": .artist,
            "https://open.spotify.com/episode/7mak": .episode, "https://open.spotify.com/show/2MAi": .podcast,
            "https://music.apple.com/us/album/x/1?i=2": .song, "https://music.apple.com/us/album/x/1": .album,
            "https://podcasts.apple.com/us/podcast/the-daily/id1?i=9": .episode, "https://podcasts.apple.com/us/podcast/the-daily/id1": .podcast,
            "https://music.youtube.com/watch?v=1": .song, "https://www.youtube.com/watch?v=1": .video, "https://youtu.be/1": .video,
            "https://www.netflix.com/title/8": .show, "https://www.google.com/maps/place/X": .place, "https://maps.apple.com/?q=x": .place,
            "https://www.amazon.com/dp/B0": .shopping, "https://en.wikipedia.org/wiki/X": .article,
            "https://docs.google.com/document/d/1/edit": .document, "https://example.com/menu.pdf": .document,
            "https://zoom.us/j/1": .meeting, "https://example.com/": .link,
        ]
        for (link, kind) in kinds { #expect(TaskLink.kind(URL(string: link)!) == kind, "\(link)") }
        #expect(LinkKind.shopping.noun == "item" && LinkKind.episode.noun == "episode")
    }

    @Test("A name from the address, without asking the site; none for an address that's only an ID")
    func addressNames() {
        let names: [String: String?] = [
            "https://en.wikipedia.org/wiki/Rick_Astley": "Rick Astley",
            "https://github.com/apple/swift": "apple/swift",
            "https://www.google.com/maps/place/Central+Park/@40.7,-73.9,15z": "Central Park",
            "https://maps.apple.com/?q=Blue+Bottle+Coffee": "Blue Bottle Coffee",
            "https://music.apple.com/us/album/whenever-you-need-somebody/1558533900": "Whenever You Need Somebody",
            "https://podcasts.apple.com/us/podcast/the-daily/id1200361736": "The Daily",
            "https://music.apple.com/us/album/whenever-you-need-somebody/1558533900?i=1558533902": nil,
            "https://www.amazon.com/Apple-AirPods-Pro-2nd-Generation/dp/B0BDHWDR12": "Apple AirPods Pro 2nd Generation",
            "https://www.allrecipes.com/recipe/20144/banana-banana-bread/": "Banana banana bread",
            "https://cooking.nytimes.com/recipes/1015819-chocolate-chip-cookies": "Chocolate chip cookies",
            "https://www.nytimes.com/2026/11/19/dining/thanksgiving-pie-recipes.html": "Thanksgiving pie recipes",
            "https://medium.com/@someone/how-i-plan-my-week-8f3a9b2c1d4e": "How i plan my week",
            "https://open.spotify.com/track/4PTG3Z6ehGkBFwjybzWkR8": nil,
            "https://www.youtube.com/watch?v=dQw4w9WgXcQ": nil,
            "https://docs.google.com/document/d/1abcDEF/edit": nil,
            "https://example.com/": nil, "https://example.com/about": nil, "https://example.com/p/8f3a9b2c1d": nil,
        ]
        for (link, name) in names { #expect(TaskLink.addressName(URL(string: link)!) == name, "\(link)") }
        #expect(TaskLink.name(for: URL(string: "https://open.spotify.com/track/1")!) == "Spotify", "else the site's")
    }

    @Test("Several links at once: all of them, and the words; their list's name")
    func severalLinks() {
        let all = TaskLink.splitAll("Road trip https://open.spotify.com/track/1 https://open.spotify.com/track/2, www.youtube.com/watch?v=3")
        #expect(all.words == "Road trip")
        #expect(all.links.map(\.absoluteString) == ["https://open.spotify.com/track/1", "https://open.spotify.com/track/2", "https://www.youtube.com/watch?v=3"])
        #expect(TaskLink.listName(Array(all.links.prefix(2))) == "Spotify")
        #expect(TaskLink.listName(all.links) == "Links")
        #expect(TaskLink.splitAll("No links here").links.isEmpty)
    }

    @Test("A site's small summary: its address, its name; none for a site without one; sites not worth asking")
    func summaries() throws {
        let video = URL(string: "https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=10s")!
        #expect(TaskLink.summaryAddress(for: video)?.absoluteString
                == "https://www.youtube.com/oembed?format=json&url=https%3A%2F%2Fwww.youtube.com%2Fwatch%3Fv%3DdQw4w9WgXcQ%26t%3D10s")
        #expect(TaskLink.summaryAddress(for: URL(string: "https://open.spotify.com/track/1")!)?.host() == "open.spotify.com")
        #expect(TaskLink.summaryAddress(for: URL(string: "https://www.nytimes.com/x")!) == nil)
        let json = Data(#"{"title":"Never Gonna Give You Up","type":"rich","provider_name":"Spotify"}"#.utf8)
        #expect(TaskLink.summaryName(fromJSON: json, for: URL(string: "https://open.spotify.com/track/1")!) == "Never Gonna Give You Up")
        #expect(TaskLink.summaryName(fromJSON: Data("not json".utf8), for: video) == nil)
        #expect(!TaskLink.isWorthAsking(URL(string: "https://docs.google.com/document/d/1/edit")!))
        #expect(!TaskLink.isWorthAsking(URL(string: "https://www.amazon.com/dp/1")!))
        #expect(TaskLink.isWorthAsking(URL(string: "https://open.spotify.com/track/1")!))
    }

    @Test("A task with a link carries over, unless a mode was picked or given, or its card is just this week's")
    @MainActor func linksCarryOver() throws {
        let store = makeLinkStore()
        let card = try #require(store.selectedWeek?.categories.first)
        func mode(_ id: UUID?) -> TaskMode? { store.selectedWeek?.categories.flatMap(\.tasks).first { $0.id == id }?.mode }
        var parsed = ParsedTask(title: "Workout mix", mode: .oneTime)
        parsed.link = URL(string: "https://open.spotify.com/playlist/1")
        #expect(mode(store.addParsedTask(parsed, categoryID: card.id)) == .carryOver)
        var picked = parsed
        picked.keepsMode = true
        #expect(mode(store.addParsedTask(picked, categoryID: card.id)) == .oneTime, "One-Time picked")
        var weekly = parsed
        weekly.mode = .repeating
        #expect(mode(store.addParsedTask(weekly, categoryID: card.id)) == .repeating, "every Monday")
        #expect(mode(store.addParsedTask(ParsedTask(title: "No link", mode: .oneTime), categoryID: card.id)) == .oneTime)
        store.setCategoryThisWeekOnly(card.id, true)
        #expect(mode(store.addParsedTask(parsed, categoryID: card.id)) == .oneTime, "just this week")
    }

    @Test("Several links make a list, an item a link, named and looked up as items; different links aren't Duplicates")
    @MainActor func listOfLinks() async throws {
        let store = makeLinkStore()
        let namer = StubNamer("A Song")
        store.linkNamer = namer
        let card = try #require(store.selectedWeek?.categories.first)
        let links = ["https://open.spotify.com/track/1", "https://open.spotify.com/track/2", "https://en.wikipedia.org/wiki/Road_trip"].map { URL(string: $0)! }
        var parsed = ParsedTask(title: "Road trip", type: .list, mode: .oneTime)
        parsed.items = links.map(TaskLink.name(for:))
        parsed.itemLinks = links
        let id = try #require(store.addParsedTask(parsed, categoryID: card.id))
        func task() -> ChecklistTask? { store.selectedWeek?.categories.flatMap(\.tasks).first { $0.id == id } }
        #expect(task()?.mode == .carryOver)
        #expect(task()?.subtasks.map(\.link) == links.map { Optional($0) })
        #expect(task()?.subtasks.map(\.title) == ["Spotify", "Spotify", "Road trip"])
        #expect(task()?.duplicateSubtaskIDs.isEmpty == true, "two songs named Spotify aren't Duplicates")
        await store.pageNameLookup?.value
        try await Task.sleep(for: .milliseconds(50))
        #expect(Set(namer.asked) == Set(links.prefix(2)), "the address named the article: no request")
        #expect(task()?.subtasks.map(\.title) == ["A Song", "A Song", "Road trip"])
        #expect(task()?.duplicateSubtaskIDs.isEmpty == true)
        // Not worth asking: no request.
        let doc = try #require(store.addTask(categoryID: card.id, title: "Google Docs"))
        store.setTaskLink(categoryID: card.id, taskID: doc, link: URL(string: "https://docs.google.com/document/d/1/edit")!)
        #expect(namer.asked.count == 2)
    }
}
