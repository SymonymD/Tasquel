import Foundation

/// A task's link (1.2 step 3; the user: "if only for my own use", a Spotify playlist): one a
/// task, a list as a whole too. Pasted into Add Task it's taken out of the words, which name
/// the task ("Workout mix https://open.spotify.com/…" is "Workout mix"); a link on its own is
/// named for its site ("Spotify", else the host, "nytimes.com"). Changed or removed with the
/// name (`edited`), or from the link button's menu. A task named for its site gets the page's
/// own name when it's found (`pageName(fromHTML:for:)`; the request is `LinkNaming`'s, the
/// one Tasquel sends besides the survey: the user, 2026-11-19, will update the privacy policy
/// for 1.2). Platform-neutral, and nonisolated: a page is read off the main thread.
nonisolated enum TaskLink {
    /// The first web link in `text` and the words around it, tidied; nil when there's none.
    /// Only a link written as one, starting "http://", "https://" or "www.": a bare "book.com"
    /// or "v1.2" in a task's words isn't taken for one (when in doubt, no link).
    static func split(_ text: String) -> (words: String, link: URL)? {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else { return nil }
        let whole = text as NSString
        for match in detector.matches(in: text, range: NSRange(location: 0, length: whole.length)) {
            let written = whole.substring(with: match.range)
            guard isWrittenAsLink(written), var url = match.url.flatMap(webURL) else { continue }
            // "www.…" alone gets https (the detector writes http).
            if written.lowercased().hasPrefix("www."), var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) {
                parts.scheme = "https"
                url = parts.url ?? url
            }
            var words = whole.replacingCharacters(in: match.range, with: " ")
            words = words.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            // "Workout mix - https://…", "Playlist: https://…": the dash or colon goes too.
            words = words.trimmingCharacters(in: CharacterSet(charactersIn: " -–—:|·•,;"))
            return (words, url)
        }
        return nil
    }

    /// Every link written as one in `text` (`split`, again and again), in order, and the
    /// words left. Several pasted at once make a list, an item a link (the user, 2026-11-19).
    static func splitAll(_ text: String) -> (words: String, links: [URL]) {
        var words = text
        var links: [URL] = []
        while links.count < 50, let found = split(words) {
            links.append(found.link)
            words = found.words
        }
        return (words, links)
    }

    /// The name a link with no words gets at once, without asking its site: one its address
    /// gives (`addressName`), else its site's ("Spotify"), which the page's own name replaces
    /// once found (`ChecklistStore.lookUpPageName`).
    static func name(for url: URL) -> String {
        addressName(url) ?? siteName(url)
    }

    /// A list made of several links with no words: their site's name when they share one
    /// ("Spotify"), else "Links".
    static func listName(_ links: [URL]) -> String {
        let sites = Set(links.map(siteName))
        return sites.count == 1 ? sites.first! : "Links"
    }

    /// A name the address itself gives, read without asking the site (the user, 2026-11-19:
    /// "without pulling more than is necessary"): Wikipedia's article, a GitHub project, a
    /// Google Maps place or an Apple Maps search, an Apple Music album or a podcast's show, or
    /// the words of a page's address ("…/best-banana-bread", "…/Apple-AirPods-Pro/dp/…"). Nil
    /// for an address that's only an ID (Spotify, YouTube): its page is asked instead.
    static func addressName(_ url: URL) -> String? {
        let host = (url.host() ?? "").lowercased()
        let parts = url.pathComponents.filter { $0 != "/" }.map { $0.removingPercentEncoding ?? $0 }
        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func value(_ name: String) -> String? {
            query.first { $0.name == name }?.value.map(spaced).flatMap { $0.isEmpty ? nil : $0 }
        }
        func after(_ words: Set<String>) -> String? {
            parts.firstIndex { words.contains($0.lowercased()) }.flatMap { parts.indices.contains($0 + 1) ? parts[$0 + 1] : nil }
        }
        let name: String?
        if isOn(host, "wikipedia.org") {
            name = after(["wiki"]).map { $0.replacingOccurrences(of: "_", with: " ") }
        } else if isOn(host, "github.com") {
            name = parts.count >= 2 ? "\(parts[0])/\(parts[1])" : parts.first
        } else if isMaps(url) {
            name = after(["place"]).map(spaced) ?? value("q") ?? value("address") ?? value("name")
        } else if isOn(host, "music.apple.com") || isOn(host, "podcasts.apple.com") {
            // With ?i= it's a song or an episode, and the address names its album or show.
            name = query.contains { $0.name == "i" } ? nil
                : after(["album", "playlist", "artist", "podcast", "song", "station"]).flatMap { slugWords($0, minimum: 1) }.map(titleCased)
        } else if idOnlySites.contains(where: { isOn(host, $0) }) {
            name = nil
        } else {
            name = parts.reversed().lazy.compactMap { slugWords($0, minimum: 2) }.first
        }
        guard let name, name.contains(where: \.isLetter), name.lowercased() != siteName(url).lowercased() else { return nil }
        return cut(name)
    }

    /// Sites whose addresses hold only IDs or user names: the page names the task instead.
    private static let idOnlySites = ["spotify.com", "spotify.link", "youtube.com", "youtu.be", "docs.google.com", "drive.google.com",
                                      "a.co", "tiktok.com", "instagram.com", "facebook.com", "x.com", "twitter.com", "zoom.us", "bit.ly"]

    /// A part of an address as words, if it's words ("best-banana-bread", "how_to_knit",
    /// "Apple-AirPods-Pro"): the page's extension, numbers and an ID at either end left out
    /// ("1015819-chocolate-chip-cookies", "…-a1b2c3d4e5f6"); in lowercase, its first letter
    /// made a capital. Nil for an ID, a number or fewer than `minimum` words.
    private static func slugWords(_ part: String, minimum: Int) -> String? {
        var part = part
        for ext in [".html", ".htm", ".php", ".aspx", ".shtml"] where part.lowercased().hasSuffix(ext) {
            part = String(part.dropLast(ext.count))
        }
        var words = part.split(whereSeparator: { "-_+ ".contains($0) }).map(String.init)
        func isID(_ word: String) -> Bool {
            word.allSatisfy(\.isNumber) || (word.count >= 6 && word.contains(where: \.isNumber) && word.contains(where: \.isLetter))
        }
        while let first = words.first, isID(first) { words.removeFirst() }
        while let last = words.last, isID(last) { words.removeLast() }
        let real = words.filter { $0.count >= 2 && $0.allSatisfy(\.isLetter) }
        guard words.count >= minimum, real.count >= minimum, real.count * 2 >= words.count,
              words.allSatisfy({ $0.count <= 24 }) else { return nil }
        let joined = words.joined(separator: " ")
        return joined == joined.lowercased() ? joined.prefix(1).uppercased() + joined.dropFirst() : joined
    }

    /// An album's or a show's name in title case ("The Daily", "Whenever You Need Somebody"):
    /// its address has it in lowercase. Small words stay small after the first; a word with
    /// capitals of its own is kept.
    private static func titleCased(_ name: String) -> String {
        let small: Set<String> = ["a", "an", "the", "and", "or", "of", "in", "on", "to", "for", "at", "by", "with"]
        return name.split(separator: " ").enumerated().map { index, word in
            let word = String(word)
            if word != word.lowercased() || (index > 0 && small.contains(word)) { return word }
            return word.prefix(1).uppercased() + word.dropFirst()
        }.joined(separator: " ")
    }

    /// Whether the link's site is worth asking for a name: not one known to show apps only a
    /// sign-in page or a "no robots" page (Google Docs, Amazon, Instagram…), where the request
    /// would bring back nothing.
    static func isWorthAsking(_ url: URL) -> Bool {
        // A cancel page Tasquel ships (`CancelLink`) is named for its service already, and
        // shows apps only a sign-in page.
        if CancelLink.isPage(url) { return false }
        let host = (url.host() ?? "").lowercased()
        let closed = ["docs.google.com", "drive.google.com", "amazon.com", "a.co", "instagram.com", "facebook.com", "x.com",
                      "twitter.com", "nytimes.com", "zoom.us", "meet.google.com", "teams.microsoft.com", "webex.com", "icloud.com"]
        return !closed.contains { isOn(host, $0) }
    }

    private static func spaced(_ text: String) -> String {
        text.replacingOccurrences(of: "+", with: " ").split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// At most 100 characters, cut at a word.
    private static func cut(_ name: String) -> String {
        guard name.count > 100 else { return name }
        let start = name.prefix(100)
        return (start.lastIndex(of: " ").map { String(start[..<$0]) } ?? String(start)) + "…"
    }

    private static func isMaps(_ url: URL) -> Bool {
        let host = (url.host() ?? "").lowercased()
        return isOn(host, "maps.apple.com") || isOn(host, "maps.google.com") || isOn(host, "maps.app.goo.gl")
            || (isOn(host, "google.com") && url.path().lowercased().hasPrefix("/maps"))
    }

    /// What a link is, from its address alone (no request): a song, an episode, a video, a
    /// place… Its icon is the row's link button (`LinkKind.symbol`, in LinkViews.swift).
    static func kind(_ url: URL) -> LinkKind {
        if CancelLink.isPage(url) { return .subscription }
        let host = (url.host() ?? "").lowercased()
        let parts = url.pathComponents.map { $0.lowercased() }
        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func has(_ word: String) -> Bool { parts.contains(word) }
        func on(_ domains: [String]) -> Bool { domains.contains { isOn(host, $0) } }
        if isOn(host, "spotify.com") {
            if has("track") { return .song }
            if has("album") { return .album }
            if has("playlist") { return .playlist }
            if has("artist") { return .artist }
            if has("episode") { return .episode }
            if has("show") { return .podcast }
            if has("audiobook") || has("chapter") { return .audiobook }
            return .link
        }
        if isOn(host, "music.apple.com") {
            if query.contains(where: { $0.name == "i" }) || has("song") { return .song }
            if has("playlist") || has("station") { return .playlist }
            if has("artist") { return .artist }
            return .album
        }
        if isOn(host, "podcasts.apple.com") { return query.contains { $0.name == "i" } ? .episode : .podcast }
        if isOn(host, "music.youtube.com") {
            if has("playlist") || has("browse") { return .playlist }
            if has("channel") { return .artist }
            return .song
        }
        if isOn(host, "soundcloud.com") {
            let path = parts.filter { $0 != "/" }
            return path.count == 1 ? .artist : has("sets") ? .playlist : .song
        }
        if isOn(host, "books.apple.com") || isOn(host, "audible.com") { return .audiobook }
        if on(["youtube.com", "youtu.be", "vimeo.com", "tiktok.com", "twitch.tv"]) || (isOn(host, "instagram.com") && has("reel")) { return .video }
        if on(["netflix.com", "hulu.com", "disneyplus.com", "max.com", "tv.apple.com", "primevideo.com", "peacocktv.com", "paramountplus.com"])
            || (isOn(host, "amazon.com") && parts.contains("video")) { return .show }
        if isMaps(url) { return .place }
        if on(["amazon.com", "a.co", "etsy.com", "ebay.com", "target.com", "walmart.com", "bestbuy.com", "ikea.com"]) { return .shopping }
        if on(["docs.google.com", "drive.google.com", "notion.so", "notion.site", "figma.com", "dropbox.com", "icloud.com"])
            || url.path().lowercased().hasSuffix(".pdf") { return .document }
        if on(["zoom.us", "meet.google.com", "teams.microsoft.com", "webex.com"]) { return .meeting }
        if on(["wikipedia.org", "medium.com", "substack.com", "nytimes.com", "washingtonpost.com", "theguardian.com", "bbc.com", "bbc.co.uk",
               "cnn.com", "npr.org", "apnews.com", "reuters.com", "theatlantic.com", "newyorker.com", "allrecipes.com", "seriouseats.com",
               "bonappetit.com", "epicurious.com"]) { return .article }
        return .link
    }

    /// The small summary a site gives apps about a link (oEmbed), where it has one: Spotify,
    /// YouTube, Vimeo, SoundCloud. Under a kilobyte, where the page is hundreds (Spotify's
    /// 750 bytes against 300 KB, YouTube's 870 against 780 KB, 2026-11-19): the least that
    /// names it. From the link's own site.
    static func summaryAddress(for url: URL) -> URL? {
        let host = (url.host() ?? "").lowercased()
        let endpoint: String
        if isOn(host, "spotify.com") { endpoint = "https://open.spotify.com/oembed?url=" }
        else if isOn(host, "youtube.com") || isOn(host, "youtu.be") { endpoint = "https://www.youtube.com/oembed?format=json&url=" }
        else if isOn(host, "vimeo.com") { endpoint = "https://vimeo.com/api/oembed.json?url=" }
        else if isOn(host, "soundcloud.com") { endpoint = "https://soundcloud.com/oembed?format=json&url=" }
        else { return nil }
        var allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")
        allowed.insert(charactersIn: "-._~")
        guard let value = url.absoluteString.addingPercentEncoding(withAllowedCharacters: allowed) else { return nil }
        return URL(string: endpoint + value)
    }

    /// The name in a site's summary (`summaryAddress`): its `title`, tidied as a page's.
    static func summaryName(fromJSON data: Data, for url: URL) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let title = object["title"] as? String else { return nil }
        return tidiedPageName(title, for: url)
    }

    /// A task's name and link as its rename field leaves them. The link is edited with the
    /// name (the user, 2026-11-19: they went to the name to change it): `name` is the name
    /// field, `linkLine` the link's line under it (nil when there's none: the task had no
    /// link, or its ✕ took it away). A link pasted into the name is the link now, and the
    /// words name the task, as in Add Task (its site with none); else the line is the link:
    /// emptied, none; not a web address, the old one stays. The name may come back empty:
    /// the rename field decides (Return deletes, anything else keeps the old name).
    static func edited(name: String, linkLine: String?, had: URL?) -> (title: String, link: URL?) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let pasted = split(name) {
            return (pasted.words.isEmpty ? self.name(for: pasted.link) : pasted.words, pasted.link)
        }
        guard let line = linkLine?.trimmingCharacters(in: .whitespacesAndNewlines), !line.isEmpty else { return (name, nil) }
        return (name, url(from: line) ?? had)
    }

    /// A link as its line under the rename field shows it: without "https://", which takes
    /// the room and is put back as it's saved (`url(from:)`), so an unchanged line is the same
    /// link. "http://" stays: saved without it, the link would become https.
    static func shown(_ url: URL) -> String {
        let address = url.absoluteString
        return address.lowercased().hasPrefix("https://") ? String(address.dropFirst(8)) : address
    }

    /// A link typed or pasted on the rename field's link line: "https://…", or a bare address
    /// ("open.spotify.com/…"), which gets https. Nil for anything that isn't a web address.
    static func url(from typed: String) -> URL? {
        let typed = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !typed.isEmpty, !typed.contains(where: \.isWhitespace) else { return nil }
        let lower = typed.lowercased()
        let full = lower.hasPrefix("http://") || lower.hasPrefix("https://") ? typed : "https://" + typed
        return URL(string: full).flatMap(webURL)
    }

    /// The name a link shows: its site's ("Spotify"), else its host without "www."
    /// ("nytimes.com").
    static func siteName(_ url: URL) -> String {
        let host = (url.host() ?? "").lowercased()
        let path = url.path().lowercased()
        let bare = host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        if isOn(bare, "google.com"), path.hasPrefix("/maps") { return "Google Maps" }
        if let service = CancelLink.service(for: url) { return service.name }
        for (domain, name) in sites where isOn(bare, domain) { return name }
        return bare
    }

    /// The name a web page gives itself, for a task named for its link's site: its
    /// `og:title` (what share previews show: a Spotify track's name, a YouTube video's title),
    /// else `twitter:title`, else its `<title>`, tidied (`tidiedPageName`). Nil when there's
    /// none worth having.
    static func pageName(fromHTML html: String, for url: URL) -> String? {
        let raw = metaContent("og:title", in: html) ?? metaContent("twitter:title", in: html) ?? titleElement(in: html)
        return raw.flatMap { tidiedPageName($0, for: url) }
    }

    /// A page's name as a task's: entities decoded, spaces as one, "Listen to" off the front
    /// (Spotify's albums), the site's own name off the end ("Beast Mode | Spotify Playlist",
    /// "… - YouTube", "… on Apple Music") or the front, as all of the first part ("GitHub -
    /// …"), at most 100 characters. Nil when nothing's left, or
    /// only the site's name or address ("Amazon.com", "nytimes.com": a page that turns apps
    /// away says only that).
    static func tidiedPageName(_ raw: String, for url: URL) -> String? {
        var name = decodingEntities(raw).split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let marks = siteMarks(url)
        if name.hasPrefix("Listen to ") { name = String(name.dropFirst("Listen to ".count)) }
        for _ in 0..<2 {
            let cuts = [" | ", " - ", " – ", " — ", " · ", " on "].compactMap { name.range(of: $0, options: .backwards) }
            guard let cut = cuts.max(by: { $0.lowerBound < $1.lowerBound }) else { break }
            let after = name[cut.upperBound...].lowercased()
            guard marks.contains(where: { after.contains($0) }) else { break }
            name = String(name[..<cut.lowerBound])
        }
        // "GitHub - swiftlang/swift: …": the site's name in front.
        let leads = [" | ", " - ", " – ", " — ", " · ", ": "].compactMap { name.range(of: $0) }
        if let lead = leads.min(by: { $0.lowerBound < $1.lowerBound }), marks.contains(name[..<lead.lowerBound].lowercased()) {
            name = String(name[lead.upperBound...])
        }
        name = name.trimmingCharacters(in: CharacterSet(charactersIn: " -–—:|·•,;"))
        guard !name.isEmpty, !marks.contains(name.lowercased()) else { return nil }
        return cut(name)
    }

    /// How a page's name can say which site it's on: the site's name, its address without
    /// "www." and the address's main word ("spotify", "youtu"), in lowercase.
    private static func siteMarks(_ url: URL) -> [String] {
        let host = (url.host() ?? "").lowercased()
        let bare = host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        let labels = bare.split(separator: ".")
        let main = labels.count >= 2 ? String(labels[labels.count - 2]) : bare
        return Array(Set([siteName(url).lowercased(), bare, main].filter { $0.count >= 3 }))
    }

    /// A `<meta>` tag's content, by its property or name ("og:title").
    private static func metaContent(_ key: String, in html: String) -> String? {
        let whole = html as NSString
        for match in metaTag.matches(in: html, range: NSRange(location: 0, length: whole.length)) {
            let tag = whole.substring(with: match.range)
            guard let named = attribute("property", in: tag) ?? attribute("name", in: tag),
                  named.lowercased() == key, let content = attribute("content", in: tag) else { continue }
            return content
        }
        return nil
    }

    private static func titleElement(in html: String) -> String? {
        let whole = html as NSString
        guard let match = titleTag.firstMatch(in: html, range: NSRange(location: 0, length: whole.length)) else { return nil }
        return whole.substring(with: match.range(at: 1))
    }

    private static func attribute(_ name: String, in tag: String) -> String? {
        guard let pattern = try? NSRegularExpression(pattern: "\\b\(name)\\s*=\\s*([\"'])(.*?)\\1", options: [.caseInsensitive, .dotMatchesLineSeparators]) else { return nil }
        let whole = tag as NSString
        guard let match = pattern.firstMatch(in: tag, range: NSRange(location: 0, length: whole.length)) else { return nil }
        return whole.substring(with: match.range(at: 2))
    }

    private static let metaTag = try! NSRegularExpression(pattern: "<meta\\b[^>]*>", options: [.caseInsensitive])
    private static let titleTag = try! NSRegularExpression(pattern: "<title[^>]*>(.*?)</title>", options: [.caseInsensitive, .dotMatchesLineSeparators])
    private static let entity = try! NSRegularExpression(pattern: "&(#[0-9]{1,7}|#[xX][0-9a-fA-F]{1,6}|[a-zA-Z]{2,8});")
    private static let namedEntities: [String: String] = [
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": " ",
        "ndash": "–", "mdash": "—", "hellip": "…", "lsquo": "‘", "rsquo": "’", "ldquo": "“", "rdquo": "”", "middot": "·",
    ]

    /// "&amp;", "&#39;", "&#x27;" and the like as the characters they stand for; others left.
    private static func decodingEntities(_ text: String) -> String {
        let whole = text as NSString
        var result = ""
        var last = 0
        for match in entity.matches(in: text, range: NSRange(location: 0, length: whole.length)) {
            result += whole.substring(with: NSRange(location: last, length: match.range.location - last))
            let body = whole.substring(with: match.range(at: 1))
            var decoded: String?
            if body.hasPrefix("#x") || body.hasPrefix("#X") {
                decoded = UInt32(body.dropFirst(2), radix: 16).flatMap(Unicode.Scalar.init).map { String(Character($0)) }
            } else if body.hasPrefix("#") {
                decoded = UInt32(body.dropFirst()).flatMap(Unicode.Scalar.init).map { String(Character($0)) }
            } else {
                decoded = namedEntities[body.lowercased()]
            }
            result += decoded ?? whole.substring(with: match.range)
            last = match.range.location + match.range.length
        }
        return result + whole.substring(from: last)
    }

    /// Known sites, most specific first (music.apple.com before apple.com).
    private static let sites: [(String, String)] = [
        ("spotify.com", "Spotify"), ("spotify.link", "Spotify"),
        ("music.youtube.com", "YouTube Music"), ("youtube.com", "YouTube"), ("youtu.be", "YouTube"),
        ("music.apple.com", "Apple Music"), ("podcasts.apple.com", "Apple Podcasts"),
        ("maps.apple.com", "Apple Maps"), ("maps.google.com", "Google Maps"), ("maps.app.goo.gl", "Google Maps"),
        ("docs.google.com", "Google Docs"), ("drive.google.com", "Google Drive"),
        ("amazon.com", "Amazon"), ("a.co", "Amazon"), ("netflix.com", "Netflix"),
        ("instagram.com", "Instagram"), ("facebook.com", "Facebook"), ("tiktok.com", "TikTok"),
        ("pinterest.com", "Pinterest"), ("reddit.com", "Reddit"), ("github.com", "GitHub"),
        ("wikipedia.org", "Wikipedia"), ("soundcloud.com", "SoundCloud"), ("etsy.com", "Etsy"),
        ("notion.so", "Notion"), ("figma.com", "Figma"), ("zoom.us", "Zoom"),
    ]

    private static func isOn(_ host: String, _ domain: String) -> Bool {
        host == domain || host.hasSuffix("." + domain)
    }

    private static func isWrittenAsLink(_ written: String) -> Bool {
        let lower = written.lowercased()
        return lower.hasPrefix("http://") || lower.hasPrefix("https://") || lower.hasPrefix("www.")
    }

    /// Only web links (never "javascript:" or a file), with a host that has a dot.
    private static func webURL(_ url: URL) -> URL? {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = url.host(), host.contains("."), !host.hasPrefix("."), !host.hasSuffix(".") else { return nil }
        return url
    }
}

/// What a link is, from its address (`TaskLink.kind`). Platform-neutral: its icon is the
/// view layer's (`symbol`).
nonisolated enum LinkKind: String, CaseIterable {
    case song, album, playlist, artist, podcast, episode, audiobook, video, show, place, shopping, article, document, meeting, subscription, link

    /// For VoiceOver: "Open song, Spotify".
    var noun: String {
        switch self {
        case .shopping: "item"
        case .subscription: "subscription page"
        default: rawValue
        }
    }
}
