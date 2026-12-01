import Foundation

/// Finds a link's page name, for a task named for its link's site ("Spotify" becomes
/// "Never Gonna Give You Up"; the user, 2026-11-19: "pulling in the track name"). The store
/// asks (`ChecklistStore.lookUpPageName`); nil from either means the task keeps its name.
nonisolated protocol LinkNaming: Sendable {
    func name(for url: URL) async -> String?
}

/// Asks the link's site for the least that names it: its small summary for apps where it
/// has one (Spotify, YouTube, Vimeo, SoundCloud: under a kilobyte, `TaskLink.summaryAddress`),
/// else its page, read for the name it gives itself (`TaskLink.pageName(fromHTML:for:)`).
/// Only for a link whose address doesn't name it (`TaskLink.addressName`). The one request
/// Tasquel makes besides the Feature Ideas survey, and it goes only to the link's own site,
/// as opening the link would: no cookies, nothing cached, nothing of the task's but its
/// address, and no redirect to another site is followed (a short link's: the 1.2 review's
/// 21). The privacy policy says so (updated for 1.2, 2026-11-29); any other request would need
/// it updated first.
nonisolated struct WebPageLinkNamer: LinkNaming {
    /// YouTube's `og:title` is ~670 KB into its page (when its summary can't be had).
    static let maxBytes = 2_000_000

    func name(for url: URL) async -> String? { await Self.fetchName(url) }

    @concurrent private static func fetchName(_ url: URL) async -> String? {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 10
        configuration.timeoutIntervalForResource = 20
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        configuration.urlCache = nil
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }
        if let summary = TaskLink.summaryAddress(for: url),
           let (data, _) = await read(summary, accepting: "json", maxBytes: 64_000, in: session),
           let name = TaskLink.summaryName(fromJSON: data, for: url) {
            return name
        }
        // A page on the link's own site: not one it sent the request on to (an App Store
        // page for a short link, a sign-in page).
        guard let (data, http) = await read(url, accepting: "html", maxBytes: maxBytes, in: session),
              let landed = http.url, TaskLink.siteName(landed) == TaskLink.siteName(url) else { return nil }
        let latin = ["iso-8859-1", "latin1", "windows-1252"].contains(http.textEncodingName?.lowercased() ?? "")
        let html = latin ? (String(data: data, encoding: .windowsCP1252) ?? "") : String(decoding: data, as: UTF8.self)
        return TaskLink.pageName(fromHTML: html, for: url)
    }

    /// Up to `maxBytes` of a successful answer of that type ("html", "json").
    private static func read(_ url: URL, accepting type: String, maxBytes: Int, in session: URLSession) async -> (Data, HTTPURLResponse)? {
        var request = URLRequest(url: url)
        request.setValue(type == "json" ? "application/json" : "text/html", forHTTPHeaderField: "Accept")
        do {
            let (bytes, response) = try await session.bytes(for: request, delegate: SameSiteRedirects(site: TaskLink.siteName(url)))
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
                  http.mimeType?.lowercased().contains(type) == true else { return nil }
            var data = Data()
            data.reserveCapacity(min(maxBytes, 256_000))
            for try await byte in bytes {
                data.append(byte)
                if data.count >= maxBytes { break }
            }
            return (data, http)
        } catch {
            return nil
        }
    }
}

/// Follows a redirect only within the site asked: one to another site (a short link's, a
/// sign-in page's) ends the request there, unread.
nonisolated final class SameSiteRedirects: NSObject, URLSessionTaskDelegate, Sendable {
    let site: String

    init(site: String) { self.site = site }

    // (The completion handler's form: the async one crashed Xcode 27.2's compiler.)
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        let sameSite = request.url.map { TaskLink.siteName($0) == site } ?? false
        completionHandler(sameSite ? request : nil)
    }
}

#if DEBUG
/// Debug `-fakeLinkNames` (UI tests, which never go online): "Page <the link's last part>",
/// 3 seconds later (long enough for a UI test to see the site's name first).
nonisolated struct FakeLinkNamer: LinkNaming {
    func name(for url: URL) async -> String? {
        try? await Task.sleep(for: .seconds(3))
        return "Page \(url.lastPathComponent)"
    }
}
#endif
