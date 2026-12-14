import Foundation
import FoundationModels
import UIKit

// MARK: - Apple Intelligence Task Parser

/// Works out a task from plain words with the on-device Apple Intelligence model: free,
/// private and offline, on devices that have Apple Intelligence turned on. The only file
/// that uses Foundation Models; everything else sees a `TaskTextParser` and a `ParsedTask`.
final class AppleIntelligenceTaskParser: TaskTextParser {
    static let shared = AppleIntelligenceTaskParser()

    /// A session made ahead of time (see `prepare`). Each parse uses a fresh one, so the
    /// transcript never grows.
    private var preparedSession: LanguageModelSession?

    var isAvailable: Bool {
        let model = SystemLanguageModel.default
        guard case .available = model.availability else { return false }
        let language = Locale.current.language.languageCode
        return model.supportedLanguages.contains { $0.languageCode == language }
    }

    func prepare() {
        guard isAvailable, preparedSession == nil else { return }
        let session = Self.makeSession()
        session.prewarm()
        preparedSession = session
    }

    func parse(_ text: String) async throws -> ParsedTask? {
        guard isAvailable else { return nil }
        return try await Self.parse(text) { text in
            let session = preparedSession ?? Self.makeSession()
            preparedSession = nil
            // Greedy sampling: the same words give the same task.
            let response = try await session.respond(
                to: "Note: \(text)",
                generating: TaskDraft.self,
                options: GenerationOptions(samplingMode: .greedy)
            )
            return response.content.parsedTask(fallbackTitle: text)
        }
    }

    /// What `model` makes of the words, checked by the rules. Words with no real word and no
    /// digit ("asldkjlkd") don't go to the model, which gave them a made-up schedule: it
    /// throws `TaskTextParserError.noRealWords`, and they're added as typed.
    static func parse(_ text: String, model: (String) async throws -> ParsedTask) async throws -> ParsedTask {
        guard hasRealWords(text) else { throw TaskTextParserError.noRealWords }
        let parsed = TaskTextHints.dropInvented(try await model(text), from: text)
        return keepingTypedWords(fixingTypos(TaskTextHints.refine(parsed, from: text), typed: text), typed: text)
    }

    /// A word typed into the name never goes (the logic test of 2026-12-14, bug 3: "farmers
    /// market every saturday" came back "Saturday market"): where the model's name misses a
    /// word the rules' name keeps, and no item or unit took it, the rules' name it is.
    static func keepingTypedWords(_ parsed: ParsedTask, typed text: String) -> ParsedTask {
        var task = parsed
        let plain = fixingTypos(TaskTextHints.refine(TaskTextHints.dropInvented(ParsedTask(title: text), from: text), from: text), typed: text)
        let words = { (text: String) in
            Set(TaskTextHints.loose(text.lowercased()).split { !$0.isLetter && !$0.isNumber }.map(String.init))
        }
        let taken = words(task.title).union(words(task.goalUnit)).union(task.items.flatMap { words($0) })
        // Small words and, on a list, its list word may go ("Go to zoo", "Packing").
        var spare: Set<String> = ["a", "an", "the", "to", "of", "on", "at", "in", "for", "and", "or", "my", "with",
                                  "by", "from", "then", "also", "up", "some", "is", "be"]
        if task.type == .list { spare.formUnion(["list", "checklist", "lists"]) }
        if !words(plain.title).subtracting(spare).isSubset(of: taken) { task.title = plain.title }
        return task
    }

    /// A digit, or a word the system spell checker knows.
    static func hasRealWords(_ text: String) -> Bool {
        if text.contains(where: \.isNumber) { return true }
        let checker = UITextChecker()
        let language = spellingLanguage
        let words = text as NSString
        var found = false
        words.enumerateSubstrings(in: NSRange(location: 0, length: words.length), options: .byWords) { _, range, _, stop in
            let miss = checker.rangeOfMisspelledWord(in: text, range: range, startingAt: range.location, wrap: false, language: language)
            if miss.location == NSNotFound {
                found = true
                stop.pointee = true
            }
        }
        return found
    }

    // MARK: Spelling

    /// The words with close typos of day and date words corrected ("on wensday" → "on
    /// Wednesday", "tomorow" → "tomorrow"): Smart Add reads the days and dates in them after
    /// this, so a misspelled day is still a day (it was corrected in the name with no day set,
    /// the dates study, 2026-11-23). Only those: any other word stays as typed, as the checker
    /// takes a brand or a name for a typo of a word and its guesses differ by device ("hulu"
    /// was "hull" on one simulator and "hula" on another, "jake" "jade" and "joke"; the
    /// phrasing test, 2026-12-06). Words typed with a capital are left as typed. "Everyday" said
    /// for "every day" is split first (`everydaySplit`).
    static func correctingTypos(_ text: String) -> String {
        everydaySplit(text).split(separator: " ", omittingEmptySubsequences: false).map { word -> String in
            let word = String(word)
            guard word.first?.isUppercase != true else { return word }
            let fixed = corrected(word)
            return isDateWord(fixed) ? fixed : word
        }.joined(separator: " ")
    }

    /// "Everyday" where it means "every day", as two words, so Smart Add reads it as "daily"
    /// (the user, 2026-12-12: "study for CFP everyday at 4pm" was a checkbox named with it):
    /// first in the words, last, or before a time, a number, punctuation or a word that isn't
    /// a thing ("at", "for", "until", "morning"…). Not before a thing it describes ("buy
    /// everyday essentials").
    static func everydaySplit(_ text: String) -> String {
        guard text.range(of: "everyday", options: .caseInsensitive) != nil,
              let regex = try? NSRegularExpression(pattern: everydayAsDays, options: .caseInsensitive) else { return text }
        var result = text
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).reversed() {
            let first = match.range(withName: "word")
            guard let range = Range(first.location != NSNotFound ? first : match.range(withName: "later"), in: result) else { continue }
            result.replaceSubrange(range, with: result[range].first?.isUppercase == true ? "Every day" : "every day")
        }
        return result
    }

    private static let everydayAsDays = #"(?:^\s*(?<word>everyday)\b|\b(?<later>everyday)\b(?=\s*(?:$|[,.;:!?)\-–—@]|\d|(?:at|from|for|until|till|by|before|after|in|on|around|starting|this|next|and|then|to|morning|mornings|evening|evenings|night|nights|afternoon|afternoons|am|pm)\b)))"#

    private static func isDateWord(_ word: String) -> Bool {
        dateWords.contains(word.trimmingCharacters(in: .punctuationCharacters).lowercased())
    }

    /// A backstop for the model: the system spell checker corrects a close typo in what Smart
    /// Add reads, a goal's unit ("pishups" → "pushups", in the name too) and day and date
    /// words. Every other word of the name stays as typed (see `correctingTypos`: a brand,
    /// "hulu", was "hull"). Words the user capitalised (names) and short words are left alone.
    static func fixingTypos(_ parsed: ParsedTask, typed: String) -> ParsedTask {
        var task = parsed
        // Words typed with a capital (names, or the first word) are kept as typed.
        let capitalised = Set(typed.split(separator: " ").filter { $0.first?.isUppercase == true }
            .map { $0.trimmingCharacters(in: .punctuationCharacters).lowercased() })
        let unitWords = Set(task.goalUnit.lowercased().split(separator: " ").map(String.init))
        let fix = { (text: String, everyWord: Bool) in
            text.split(separator: " ", omittingEmptySubsequences: false).map { word -> String in
                let word = String(word)
                let key = word.trimmingCharacters(in: .punctuationCharacters).lowercased()
                guard !capitalised.contains(key) else { return word }
                let fixed = corrected(word)
                return everyWord || unitWords.contains(key) || isDateWord(fixed) ? fixed : word
            }.joined(separator: " ")
        }
        task.title = fix(task.title, false)
        task.goalUnit = fix(task.goalUnit, true)
        return task
    }

    /// A typo is a letter off ("pishups", "tomorow"), or two from a day or date word ("wensday").
    /// Two from any word changed what was meant: a street typed in lowercase, "copeland", was
    /// "cropland" (the user, on the phone, 2026-11-28).
    private static let dateWords: Set<String> = [
        "monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday",
        "january", "february", "march", "april", "june", "july", "august", "september", "october", "november", "december",
        "today", "tonight", "tomorrow", "weekend", "every", "month", "monthly", "week", "weekly", "year", "yearly", "daily",
        "annually",
    ]

    /// Shorthand that's never a typo: days, "tmrw", and the like.
    private static let shorthand: Set<String> = ["tues", "thur", "thurs", "weds", "tmrw", "tmrow", "wknd", "sept"]

    private static func corrected(_ word: String) -> String {
        let letters = word.trimmingCharacters(in: .punctuationCharacters)
        guard letters.count >= 4, letters.allSatisfy(\.isLetter) else { return word }
        // Shorthand: no vowel ("sqft" became "sift", "wknd"), or a short form of a day.
        let lower = letters.lowercased()
        guard lower.contains(where: { "aeiouy".contains($0) }), !shorthand.contains(lower) else { return word }
        let checker = UITextChecker()
        let language = spellingLanguage
        let range = NSRange(location: 0, length: (letters as NSString).length)
        let miss = checker.rangeOfMisspelledWord(in: letters, range: range, startingAt: 0, wrap: false, language: language)
        guard miss.location != NSNotFound,
              let guesses = checker.guesses(forWordRange: miss, in: letters, language: language) else { return word }
        // A word, not a split ("cope-land", "wens-day": the checker's first guess on some
        // simulators, so "wensday" stayed one now and then) or a name ("Copland" for a street
        // typed "copeland"), starting as typed; a date word first (days and months are names
        // too), else the first that's a letter off.
        let words = guesses.filter {
            $0.allSatisfy(\.isLetter) && $0.lowercased().first == lower.first
                && ($0.first?.isLowercase == true || dateWords.contains($0.lowercased()))
        }
        let distance = { (guess: String) in editDistance(guess.lowercased(), lower) }
        guard let guess = words.first(where: { dateWords.contains($0.lowercased()) && distance($0) <= 2 })
                ?? words.first(where: { distance($0) <= 1 }) else { return word }
        // Keep the typed capitalisation of the first letter.
        let fixed = letters.first?.isUppercase == true ? guess.prefix(1).uppercased() + guess.dropFirst() : guess
        return word.replacingOccurrences(of: letters, with: fixed)
    }

    /// The spell checker's language for the user's.
    private static var spellingLanguage: String {
        UITextChecker.availableLanguages.first { $0.hasPrefix(Locale.current.language.languageCode?.identifier ?? "en") } ?? "en_US"
    }

    private static func editDistance(_ a: String, _ b: String) -> Int {
        let a = Array(a), b = Array(b)
        var row = Array(0...b.count)
        for i in 1...max(a.count, 1) where !a.isEmpty {
            var previous = row[0]
            row[0] = i
            for j in 1...max(b.count, 1) where !b.isEmpty {
                let current = row[j]
                row[j] = min(row[j] + 1, row[j - 1] + 1, previous + (a[i - 1] == b[j - 1] ? 0 : 1))
                previous = current
            }
        }
        return row[b.count]
    }

    private static func makeSession() -> LanguageModelSession {
        // Kept plain and everyday: the system safety check reads these too, and an
        // example like "call the bank" got every request refused as regulated content.
        LanguageModelSession(instructions: """
            Turn a short note into one task for a weekly checklist.
            Title: short, in the note's own words, without the schedule, amount or items.
            Kind: checkbox for one thing to do; goal for an amount to reach; list when several items are named.
            Recurrence: repeating when the note says how often, like "3x per week", "weekly", "every Monday" or "on weekends"; \
            carryOver when it should stay until done or has no set time, like "sometime" or "no rush"; \
            otherwise oneTime, as for one day, like "tomorrow" or "on Friday".
            Never add amounts or items that aren't in the note.
            Fix obvious spelling mistakes in the title and unit, but keep names as written.
            Examples:
            "gym 3x per week" -> Gym, goal, repeating, amount 3, unit count.
            "Read 20 pages" -> Read, goal, oneTime, amount 20, unit named, unitName pages.
            "Practice piano 2 hours" -> Practice piano, goal, oneTime, amount 120, unit minutes.
            "Groceries: milk, eggs" -> Groceries, list, oneTime, items milk and eggs.
            "Water plants weekly" -> Water plants, checkbox, repeating.
            "Meditate daily" -> Meditate, goal, repeating, amount 7, unit count.
            "Meditate 10 min daily" -> Meditate, goal, repeating, amount 70, unit minutes.
            "Stretch every weekday" -> Stretch, goal, repeating, amount 5, unit count.
            "Yoga 3 days a week" -> Yoga, goal, repeating, amount 3, unit count.
            "Swim Mondays and Thursdays" -> Swim, goal, repeating, amount 2, unit count.
            "Hike on weekends" -> Hike, goal, repeating, amount 2, unit count.
            "Yoga each Monday" -> Yoga, checkbox, repeating.
            "Lunch with Ana on Friday" -> Lunch with Ana, checkbox, oneTime.
            "Paint the fence until done" -> Paint the fence, checkbox, carryOver.
            "Fix the bike sometime" -> Fix the bike, checkbox, carryOver.
            """)
    }
}

// MARK: - Generated Draft

/// What the model fills in; turned into a `ParsedTask` and checked before use.
@Generable
struct TaskDraft {
    @Guide(description: "The task's short name, without the schedule, amount or items")
    var title: String
    @Guide(description: "checkbox: one thing to do. goal: an amount to reach. list: several named items.")
    var kind: Kind
    @Guide(description: "repeating: every week. carryOver: until it's done. oneTime: otherwise.")
    var recurrence: Recurrence
    @Guide(description: "For a goal, the amount to reach; minutes for time. 0 when it isn't a goal.")
    var amount: Double
    @Guide(description: "For a goal: count for a plain number, minutes for time, named for a named unit.")
    var unit: Unit
    @Guide(description: "For a goal with a named unit, like pages or push-ups, that word. Otherwise empty.")
    var unitName: String
    @Guide(description: "For a list, each item named in the note. Otherwise empty.", .maximumCount(30))
    var items: [String]

    @Generable
    enum Kind { case checkbox, goal, list }

    @Generable
    enum Recurrence { case oneTime, carryOver, repeating }

    @Generable
    enum Unit { case count, minutes, named }

    func parsedTask(fallbackTitle: String) -> ParsedTask {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        var task = ParsedTask(title: cleanTitle.isEmpty ? fallbackTitle : cleanTitle)
        task.mode = switch recurrence {
        case .oneTime: .oneTime
        case .carryOver: .carryOver
        case .repeating: .repeating
        }
        switch kind {
        case .checkbox:
            task.type = .checkbox
        case .list:
            task.type = .list
            task.items = items
        case .goal:
            task.type = .goal
            if amount.isFinite, amount > 0 { task.goalTarget = min(amount, GoalUnitKind.maxValue) }
            let name = unitName.trimmingCharacters(in: .whitespacesAndNewlines)
            switch unit {
            case .minutes: task.goalKind = .time
            case .named where !name.isEmpty:
                task.goalKind = .custom
                task.goalUnit = name
            default: task.goalKind = .quantity
            }
        }
        return task
    }
}

// MARK: - Parser Choice

/// The parser Smart Add uses: Apple Intelligence or, in debug builds launched with
/// `-smartAddRules`, the plain rules after a 2-second pause like the model's, so Smart Add
/// can be tested in a simulator (which has no model). `-smartAddDelay 6` makes the pause
/// longer, for a test that does something else meanwhile.
enum SmartAddParser {
    static let current: TaskTextParser = {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-smartAddRules") {
            let delay = arguments.firstIndex(of: "-smartAddDelay")
                .flatMap { arguments.indices.contains($0 + 1) ? Double(arguments[$0 + 1]) : nil }
            return RulesOnlyTaskParser(delay: delay ?? 2)
        }
        #endif
        return AppleIntelligenceTaskParser.shared
    }()
}

#if DEBUG
/// Smart Add without a model, for simulators: the rules Smart Add applies after the model.
struct RulesOnlyTaskParser: TaskTextParser {
    /// Seconds, like the model's pause.
    var delay: Double = 2
    var isAvailable: Bool { true }
    func prepare() {}
    func parse(_ text: String) async throws -> ParsedTask? {
        try await Task.sleep(for: .seconds(delay))
        return try await AppleIntelligenceTaskParser.parse(text) { ParsedTask(title: $0) }
    }
}
#endif
