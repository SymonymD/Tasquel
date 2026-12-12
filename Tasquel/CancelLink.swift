import Foundation

// MARK: - Cancel Links

/// The cancel or manage pages of common subscriptions (1.3; the user, 2026-12-06, after
/// "Cancel LinkedIn premium by Jan 5th": "add a link to something like 'cancel trial by' so
/// the user can go directly to the company's site to cancel"). A task about ending a
/// subscription or a trial that names one of these gets its page as its link as it's added
/// (`page(for:)`, `ParsedTask.takeCancelPage`); one about another service's offers Add Cancel
/// Link on its row (`offersLink(for:)`, `ChecklistTask.offersCancelLink`). Shipped with the
/// app, each page checked by hand (`docs/plans/2026-11-29-release-1.3.md`): nothing is
/// fetched, and a page's name is never looked up (`TaskLink.isWorthAsking`). Platform-neutral.
nonisolated enum CancelLink {
    struct Service: Sendable {
        /// What it's called on the link button ("Netflix"; VoiceOver: "Open subscription
        /// page, Netflix").
        let name: String
        let page: URL
        /// How it's written (`Name`).
        let names: [Name]
    }

    /// A way a service is written, as words (`words(_:)`: "Disney+" is "disney plus"), and
    /// where it counts.
    struct Name: Sendable {
        let words: [String]
        let rule: Rule
    }

    enum Rule: Sendable {
        /// Anywhere in words about ending a subscription ("Netflix").
        case anywhere
        /// Only just after a cancel word ("Cancel my Max") with nothing more to it after
        /// (the end, a date, a plan word), or just before a plan word ("Max subscription"):
        /// it's an everyday word too ("Max out the 401k", "Calm down", "Cancel prime rib").
        case nextToCancel
        /// Only just before a plan word ("Disney trial", "Amazon membership"): the brand is
        /// more than its subscription ("Cancel Disney trip", "Cancel Amazon order").
        case beforePlan
    }

    /// The service the words are about ending, if they're about ending one and it's here; or
    /// one stopped by name ("stop Audible", "kill disney+": the phrasing test, 2026-12-06).
    static func service(in text: String) -> Service? {
        let words = words(text)
        if isAboutEnding(words), let found = services.first(where: { $0.names.contains { matches($0, in: words) } }) {
            return found
        }
        return services.first { service in service.names.contains { stopped($0, in: words) } }
    }

    /// Its cancel or manage page (`service(in:)`).
    static func page(for text: String) -> URL? { service(in: text)?.page }

    /// Words about ending a subscription or a trial of a service not here: the row offers to
    /// add a link to its cancel page ("Cancel gym membership", "Free trial ends Friday"; not
    /// "Cancel dentist appointment").
    static func offersLink(for text: String) -> Bool {
        let words = words(text)
        // Renewing counts with a cancel word ("cancel crunchyroll today its renewing"), not
        // alone ("renew passport").
        let renewing = words.contains(where: cancelWords.contains) && words.contains(where: renewWords.contains)
        guard isAboutEnding(words), renewing || words.indices.contains(where: { isPlanWord(words, at: $0) }) else { return false }
        return service(in: text) == nil
    }

    /// Whether this is one of the pages here (its link button says "subscription page").
    static func isPage(_ url: URL) -> Bool { service(for: url) != nil }

    /// The service whose page this is.
    static func service(for url: URL) -> Service? {
        services.first { $0.page == url }
    }

    // MARK: Reading the words

    /// Lowercased words; "+" reads as "plus" ("Disney+" is "disney plus").
    static func words(_ text: String) -> [String] {
        text.lowercased()
            .replacingOccurrences(of: "+", with: " plus ")
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
    }

    /// Downgrading is always a plan's ("downgrade dropbox to basic"); "cancle" is how it's
    /// often typed (the phrasing test, 2026-12-06).
    private static let cancelWords: Set<String> = [
        "cancel", "cancels", "canceled", "cancelled", "canceling", "cancelling", "cancellation", "unsubscribe", "unsub",
        "cancle", "cancled", "cancell", "downgrade", "downgrading",
    ]
    /// With a plan word, about ending it: "End Peacock free trial", "Turn off Audible auto-renew".
    private static let endWords: Set<String> = ["end", "stop", "quit", "drop", "off"]
    /// Just before a service's own name, ending it without a plan word: "stop Audible", "kill
    /// disney+" (not "drop", which is also "drop off").
    private static let stopWords: Set<String> = ["stop", "kill", "end", "quit"]
    private static let renewWords: Set<String> = ["renew", "renews", "renewing", "renewed", "renewals"]
    /// A trial with one of these is ending: "trial ends Friday", "before trial expires".
    private static let trialEndWords: Set<String> = [
        "end", "ends", "ending", "ended", "expire", "expires", "expiring", "expired", "finishes", "finished",
    ]
    private static let planWords: Set<String> = [
        "trial", "trials", "subscription", "subscriptions", "sub", "subs", "membership", "memberships", "premium",
        "plan", "renewal", "autorenew", "autoship", "tier", "tiers",
    ]
    /// A trial with one of these is one being started, not ended ("Sign up for Hulu trial").
    private static let startWords: Set<String> = [
        "start", "starts", "starting", "sign", "signup", "begin", "try", "activate", "redeem", "join", "subscribe",
        "get", "claim", "buy", "gift", "use",
    ]
    /// Between a cancel word and a service: "Cancel my Max", "unsubscribe from Calm".
    private static let fillers: Set<String> = ["my", "the", "our", "a", "an", "his", "her", "their", "your", "from"]
    /// After a service's name, what ends it rather than going on with it ("Cancel Max by
    /// Jan 5", not "Cancel prime rib").
    private static let boundaryWords: Set<String> = [
        "by", "before", "until", "till", "til", "on", "due", "today", "tonight", "tomorrow", "tmrw", "this", "next",
        "and", "or", "but", "asap", "now", "at", "in", "after", "ends", "ending", "renews", "expires", "soon", "please",
        "free", "account",
        "jan", "january", "feb", "february", "mar", "march", "apr", "april", "may", "jun", "june", "jul", "july",
        "aug", "august", "sep", "sept", "september", "oct", "october", "nov", "november", "dec", "december",
        "mon", "monday", "tue", "tues", "tuesday", "wed", "wednesday", "thu", "thur", "thurs", "thursday",
        "fri", "friday", "sat", "saturday", "sun", "sunday",
    ]

    /// "Cancel …", "Unsubscribe …"; ending a plan ("Stop Spotify subscription"); a trial
    /// ending ("Hulu trial ends Friday", "trial is up", "trial runs out"), not being started.
    /// A trial alone isn't one ending: "small claims trial vs henderson jan 12", "paramount+
    /// trial b4 sunday game" (the phrasing test, 2026-12-06).
    private static func isAboutEnding(_ words: [String]) -> Bool {
        if words.contains(where: cancelWords.contains) { return true }
        let hasPlan = words.indices.contains { isPlanWord(words, at: $0) }
        if hasPlan, words.contains(where: endWords.contains) { return true }
        guard words.contains(where: { $0 == "trial" || $0 == "trials" }), !words.contains(where: startWords.contains) else {
            return false
        }
        return words.indices.contains { index in
            let word = words[index], before = index > 0 ? words[index - 1] : ""
            return trialEndWords.contains(word)
                || (["up", "over"].contains(word) && ["is", "s", "was"].contains(before))
                || (word == "out" && ["runs", "run", "running", "ran"].contains(before))
        }
    }

    /// "Auto-renew" and "auto-ship" are two words.
    private static func isPlanWord(_ words: [String], at index: Int) -> Bool {
        planWords.contains(words[index])
            || (["renew", "ship"].contains(words[index]) && index > 0 && words[index - 1] == "auto")
    }

    private static func matches(_ name: Name, in words: [String]) -> Bool {
        let count = name.words.count
        guard count <= words.count else { return false }
        for start in 0...(words.count - count) where Array(words[start..<start + count]) == name.words {
            let end = start + count
            // The word after it, past "free" ("Disney free trial").
            var next = end
            while next < words.count, words[next] == "free" { next += 1 }
            let beforePlan = next < words.count && isPlanWord(words, at: next)
            switch name.rule {
            case .anywhere:
                return true
            case .beforePlan:
                if beforePlan { return true }
            case .nextToCancel:
                if beforePlan { return true }
                // Its name before a cancel word: "peacock - cancel by friday".
                if end < words.count, cancelWords.contains(words[end]) { return true }
                var before = start - 1
                while before >= 0, fillers.contains(words[before]) { before -= 1 }
                let afterCancel = before >= 0 && (cancelWords.contains(words[before]) || endWords.contains(words[before]))
                if afterCancel && endsThere(at: end, in: words) { return true }
            }
        }
        return false
    }

    /// The name at `end` ends there: the words' end, a word that ends it, or a number.
    private static func endsThere(at end: Int, in words: [String]) -> Bool {
        end == words.count || boundaryWords.contains(words[end]) || words[end].first?.isNumber == true
    }

    /// A stop word just before the service's own name (`stopWords`, fillers between: "stop my
    /// Audible"), the name ending there ("stop Audible but keep my books"; not "stop netflix
    /// binge", "stop calm down"). Never a brand that's more than its subscription ("stop at
    /// Walmart" isn't Walmart+).
    private static func stopped(_ name: Name, in words: [String]) -> Bool {
        guard name.rule != .beforePlan, name.words.count <= words.count else { return false }
        for start in 0...(words.count - name.words.count) where Array(words[start..<start + name.words.count]) == name.words {
            var before = start - 1
            while before >= 0, fillers.contains(words[before]) { before -= 1 }
            guard before >= 0, stopWords.contains(words[before]) else { continue }
            if endsThere(at: start + name.words.count, in: words) { return true }
        }
        return false
    }

    // MARK: The services

    /// One service: its page, and how it's written: plain names count anywhere, "~" only
    /// next to a cancel or plan word (`Rule.nextToCancel`), "^" only before a plan word
    /// (`Rule.beforePlan`). In order: the first that matches is the one (YouTube TV before
    /// YouTube Premium's "youtube"; Apple's App Store subscriptions, for "app", last).
    private static func service(_ name: String, _ page: String, _ names: String...) -> Service {
        Service(name: name, page: URL(string: page)!, names: names.map { written in
            let rule: Rule = written.hasPrefix("~") ? .nextToCancel : written.hasPrefix("^") ? .beforePlan : .anywhere
            return Name(words: words(String(written.drop { $0 == "~" || $0 == "^" })), rule: rule)
        })
    }

    /// Checked 2026-12-06 (the 1.3 plan's Cancel links table): each page fetched where the site
    /// allows it, and named by the company's own help or terms. An account page where one leads
    /// to cancelling; the company's own help article where there's none on the web (Uber One,
    /// DashPass, Walmart+, ChatGPT…).
    static let services: [Service] = [
        service("Netflix", "https://www.netflix.com/cancelplan", "netflix"),
        service("Spotify", "https://www.spotify.com/account/subscription/manage/", "spotify"),
        service("Hulu", "https://www.hulu.com/account", "hulu"),
        service("Disney+", "https://www.disneyplus.com/account/cancel-subscription", "disney+", "disneyplus", "^disney"),
        service("HBO Max", "https://www.hbomax.com/subscription", "hbo max", "hbomax", "hbo", "^max"),
        service("Paramount+", "https://www.paramountplus.com/account/", "paramount+", "paramountplus", "^paramount"),
        service("Peacock", "https://www.peacocktv.com/account/plans", "~peacock"),
        service("YouTube TV", "https://tv.youtube.com/cancel", "youtube tv", "youtubetv", "yttv", "yt tv"),
        service("YouTube Premium", "https://www.youtube.com/paid_memberships?noapp=1",
                "youtube premium", "youtube music", "yt premium", "^youtube"),
        service("Amazon Prime", "https://www.amazon.com/mm/pipeline/cancellation", "amazon prime", "~prime", "^amazon"),
        service("Audible", "https://www.audible.com/account/overview", "audible"),
        service("Kindle+", "https://www.amazon.com/kindle-dbs/hz/cancel", "kindle unlimited", "kindle+", "^kindle"),
        service("LinkedIn Premium", "https://www.linkedin.com/psettings/premium-subscription",
                "linkedin premium", "linkedin career", "~linkedin"),
        service("Adobe", "https://account.adobe.com/plans", "adobe", "creative cloud", "photoshop", "lightroom", "acrobat"),
        // Before Microsoft 365: one Microsoft account page lists every subscription.
        service("Xbox Game Pass", "https://account.microsoft.com/services",
                "xbox game pass", "gamepass", "xgp", "pc game pass", "game pass ultimate", "game pass essential",
                "game pass core", "xbox live", "~game pass", "^xbox"),
        service("Microsoft 365", "https://account.microsoft.com/services/microsoft365",
                "microsoft 365", "office 365", "ms 365", "m365", "o365", "^microsoft"),
        service("Dropbox", "https://www.dropbox.com/account/plan", "dropbox"),
        service("Google One", "https://one.google.com/settings",
                "google one", "google ai pro", "google ai premium", "google ai ultra", "google storage", "^google"),
        service("SiriusXM", "https://www.siriusxm.com/myaccount", "siriusxm", "sirius xm", "sxm", "xm radio", "~sirius"),
        service("ESPN", "https://secure.web.plus.espn.com/commerce/account",
                "espn+", "espnplus", "espn select", "espn unlimited", "^espn"),
        service("Peloton", "https://www.onepeloton.com/mymembership", "peloton"),
        service("HelloFresh", "https://www.hellofresh.com/about/how-to-cancel-hellofresh-subscription", "hellofresh", "hello fresh"),
        service("DashPass", "https://help.doordash.com/en-us/consumers/article/how-do-i-cancel-my-dashpass-subscription",
                "dashpass", "dash pass", "^doordash"),
        service("Uber One", "https://help.uber.com/en/riders/article/how-do-i-cancel-my-uber-one-membership?nodeId=2748c138-d8b9-49a7-b6ee-3e2bb07bae28",
                "uber one", "eats pass", "^uber"),
        service("Instacart+", "https://www.instacart.com/store/account/instacart-plus", "instacart+", "^instacart"),
        service("Walmart+", "https://www.walmart.com/help/article/manage-walmart-membership/126c9a990a944c3abd8531de52a87440",
                "walmart+", "^walmart"),
        service("Duolingo", "https://www.duolingo.com/settings/super", "duolingo"),
        service("Headspace", "https://help.headspace.com/hc/en-us/articles/115008364988", "~headspace"),
        service("Calm", "https://support.calm.com/hc/en-us/articles/115002473607", "calm app", "~calm"),
        service("ChatGPT", "https://help.openai.com/en/articles/7232927", "chatgpt", "chat gpt", "openai"),
        service("Canva", "https://www.canva.com/help/cancel-canva-plan/", "canva"),
        service("Grammarly", "https://account.grammarly.com/subscription", "grammarly"),
        service("New York Times", "https://www.nytimes.com/account/cancel", "new york times", "nytimes", "nyt", "ny times"),
        // Checked 2026-12-06, from the phrasing test's personas (the 1.3 plan's second table).
        service("PlayStation Plus", "https://www.playstation.com/acct/management",
                "playstation plus", "ps plus", "psplus", "psn plus", "playstation now", "~psn", "^playstation"),
        service("ClassPass", "https://help.classpass.com/hc/en-us/articles/204578119", "classpass", "~class pass"),
        service("Noom", "https://account.noom.com/login", "noom"),
        service("Hims & Hers", "https://support.hims.com/hc/en-us/articles/360000962263", "hims", "forhims", "forhers", "^hers"),
        service("Patreon", "https://www.patreon.com/settings/memberships", "patreon"),
        service("Substack", "https://substack.com/settings", "substack", "substacks"),
        service("IPSY", "https://help.ipsy.com/hc/en-us/articles/4405740810007",
                "ipsy", "glam bag", "glambag", "boxycharm", "boxy charm"),
        service("Blue Apron", "https://blueapronsupport.zendesk.com/hc/en-us/articles/39741870692116", "blue apron", "blueapron"),
        service("Factor", "https://www.factor75.com/about/how-to-cancel-factor-subscription",
                "factor75", "factor 75", "factormeals", "factor meals", "factor meal", "~factor"),
        service("BarkBox", "https://faq.barkbox.com/hc/en-us/articles/360034125713", "barkbox", "bark box", "super chewer", "superchewer"),
        service("ButcherBox", "https://support.butcherbox.com/hc/en-us/articles/115012116548", "butcherbox", "butcher box"),
        service("Stitch Fix", "https://support.stitchfix.com/support/solutions/articles/153000250589-how-to-stop-receiving-automatic-fix-deliveries",
                "stitch fix", "stitchfix", "stitch fixes"),
        service("Chewy Autoship", "https://www.chewy.com/customer-care/autoship/creating-or-updating-autoship/cancel-an-autoship",
                "chewy autoship", "chewy auto ship", "~chewy"),
        service("Apple subscriptions", "https://apps.apple.com/account/subscriptions",
                "apple tv+", "~apple tv", "apple music", "apple arcade", "apple one", "apple news", "apple fitness",
                "icloud+", "~icloud", "app store", "^apple", "^app"),
    ]
}
