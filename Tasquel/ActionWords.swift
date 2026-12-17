import Foundation
import NaturalLanguage

// MARK: - Action Words

/// Whether words with an amount say something to do: a verb first, before the amount ("Read 90
/// pages", "Practice piano 2 hours", "Run 5 miles"). JB, 2026-12-14: an amount with no time
/// frame is a goal only with a verb; with none ("Chen 2 pies", "Diaz 40 cupcakes") it's part of
/// the name. "Both 'read' and 'practice' are verbs, there are no verbs in 'Chen 2 pies'." Only
/// the first word, a task's imperative, and read as a verb where it stands: "Clam bake 2 dozen"
/// is a name (JB: "we'd have to look out for something like 'clam bake on Saturday'"). A goal
/// also needs an amount of effort (`isEffort`): "Bake 40 cupcakes" is a name.
///
/// On the device, no network: NaturalLanguage's word classes (`NLTagger`, `.lexicalClass`) read
/// the words with "to " before them, so an imperative reads as one ("to bake 40 cupcakes"; alone,
/// "Bake", "Practice" and "Study" were nouns), and a list of everyday task verbs for the ones it
/// still misses ("meditate", "jog", "order" straight before the amount). A name isn't a verb
/// though the tagger may call it one ("to chen"): a word the tagger knows only capitalized (its
/// lemma "Chen"), or not at all ("kim"), or a person's name where it's typed, counts only from
/// the list. Apple-only (NaturalLanguage): an Android build needs its own tagger or the list.
///
/// The word classes are a system download that a device can lack (the iOS 26.3 simulator's never
/// came: `NLTagger.requestAssets` timed out, 2026-12-15). Without them an amount of effort stands
/// in for the verb (JB, 2026-12-15, "Use the unit alone": "Practice piano 2 hours" stays a goal,
/// "Buy 3 lemons" and "Chen 2 pies" stay plain; an odd one is put right in the preview). The app
/// asks for no download: no new network call.
enum ActionWords {
    /// Whether NaturalLanguage has English word classes here (`hasVerbBeforeAmount`).
    nonisolated static var hasWordModel: Bool {
        NLTagger.availableTagSchemes(for: .word, language: .english).contains(.lexicalClass)
    }

    /// An amount to build up to: a verb first and an amount of effort (`TaskTextHints.goalByWhen`,
    /// which makes it a goal with no time frame). `wordModel`: tests pass false for a device
    /// without the word classes.
    nonisolated static func isAmountToDo(_ words: String, kind: GoalUnitKind, unit: String,
                                         wordModel: Bool = ActionWords.hasWordModel) -> Bool {
        isEffort(kind: kind, unit: unit) && hasVerbBeforeAmount(words, wordModel: wordModel)
    }

    /// The first word a verb, before the first number (or "$"). Amount first ("2 pies for Chen"): none.
    /// Without the word model (`wordModel` false), an amount of effort read in the words after it.
    nonisolated static func hasVerbBeforeAmount(_ text: String, wordModel: Bool = ActionWords.hasWordModel) -> Bool {
        guard let amountAt = text.firstIndex(where: { $0.isNumber || $0 == "$" }) else { return false }
        let words = text[..<amountAt].split(whereSeparator: { !$0.isLetter && $0 != "-" && $0 != "'" && $0 != "’" })
        guard let first = words.first?.lowercased(), first.count > 1, !notActions.contains(first),
              !doneInOneGo.contains(first) else { return false }
        // The word straight before the amount: "Bake 40 cupcakes", "Jog 3hrs".
        let nextIsAmount = words.count == 1
        if taskVerbs.contains(first), nextIsAmount { return true }
        guard wordModel else { return amountIsEffort(text[amountAt...]) }
        let read = "to " + text[..<amountAt].lowercased() + String(text[amountAt...])
        guard leadsAsVerb(read) else { return false }
        if taskVerbs.contains(first) { return true }
        return isEverydayWord(first) && !isPersonsName(text)
    }

    /// The amount's unit, read from the words with no model: time ("2 hours", "30 min"), money
    /// ("$150") or an effort unit (`isEffort`: "90 pages", "5 miles", "50 push-ups").
    private nonisolated static func amountIsEffort(_ amount: Substring) -> Bool {
        if amount.hasPrefix("$") { return true }
        guard let match = amount.firstMatch(of: #/^\d+(?:[.,]\d+)?\s*-?\s*([A-Za-z][A-Za-z-]*)/#) else { return false }
        let unit = match.1.lowercased()
        if ["hours", "hour", "hrs", "hr", "h", "minutes", "minute", "mins", "min"].contains(unit) { return true }
        return isEffort(kind: .custom, unit: unit)
    }

    /// "to <words>": the first word after "to" is a verb.
    private nonisolated static func leadsAsVerb(_ read: String) -> Bool {
        let tagger = NLTagger(tagSchemes: [.lexicalClass])
        tagger.string = read
        var seen = 0, isVerb = false
        tagger.enumerateTags(in: read.startIndex..<read.endIndex, unit: .word, scheme: .lexicalClass,
                             options: [.omitWhitespace, .omitPunctuation]) { tag, _ in
            seen += 1
            if seen == 2 { isVerb = tag == .verb; return false }
            return true
        }
        return isVerb
    }

    /// A word the tagger knows in lower case (its lemma, "practice"), not only as a name ("Chen").
    private nonisolated static func isEverydayWord(_ word: String) -> Bool {
        let read = "to " + word + " it"
        let tagger = NLTagger(tagSchemes: [.lemma])
        tagger.string = read
        var lemma: String?
        tagger.enumerateTags(in: read.startIndex..<read.endIndex, unit: .word, scheme: .lemma,
                             options: [.omitWhitespace, .omitPunctuation]) { tag, range in
            if read[range] == word { lemma = tag?.rawValue; return false }
            return true
        }
        guard let lemma, let initial = lemma.first else { return false }
        return initial.isLowercase
    }

    /// The first word, as typed, is a person's name ("Mark 2 pies").
    private nonisolated static func isPersonsName(_ text: String) -> Bool {
        let tagger = NLTagger(tagSchemes: [.nameType])
        tagger.string = text
        var isName = false
        tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .nameType,
                             options: [.omitWhitespace, .omitPunctuation, .joinNames]) { tag, _ in
            isName = tag == .personalName
            return false
        }
        return isName
    }

    /// Being, having and might-do aren't doing ("Chen's 2 pies", "Mom has 3 boxes", "Will 3 cakes").
    private nonisolated static let notActions: Set<String> = [
        "is", "are", "was", "were", "be", "been", "am", "has", "have", "had",
        "will", "would", "can", "could", "should", "shall", "may", "might", "must",
    ]

    /// Whether an amount is effort, built up over sittings, not how many things are done in one
    /// go (JB, 2026-12-14, the general test in place of word lists: "Buy 3 lemons" is bought once,
    /// "Read 90 pages" read over days): time, money saved, distance, steps, laps, pages, chapters,
    /// words written, reps and sets, an exercise counted ("push-ups"), and the measures Smart Add
    /// reads (`unitAmount`: g, kg, ml, L, cal, glasses, cups). A count with no unit isn't.
    nonisolated static func isEffort(kind: GoalUnitKind, unit: String) -> Bool {
        if case .time = kind { return true }
        let words = unit.lowercased().split(separator: " ").map(String.init)
        guard let last = words.last else { return false }
        if unit == "dollars" { return true }
        let one = last.count > 3 && last.hasSuffix("s") ? String(last.dropLast()) : last
        return effortUnits.contains(last) || effortUnits.contains(one)
    }

    /// Effort's units (singular; a plural is read without its s).
    private nonisolated static let effortUnits: Set<String> = [
        // Distance and steps.
        "mile", "mi", "km", "k", "kilometer", "kilometre", "meter", "metre", "m", "yard", "step", "lap", "length",
        // Reading and writing.
        "page", "chapter", "book", "word", "verse", "lesson", "flashcard", "card", "problem", "question",
        // Exercise.
        "rep", "set", "push-up", "pushup", "pull-up", "pullup", "sit-up", "situp", "chin-up", "chinup",
        "squat", "burpee", "crunch", "crunche", "lunge", "plank", "dip", "jumping", "jack", "stair", "floor",
        // Measures.
        "g", "mg", "kg", "lb", "lbs", "oz", "ml", "cl", "l", "liter", "litre", "cal", "kcal", "calorie",
        "glass", "glasse", "cup", "bottle", "serving", "gram", "pound", "ounce",
    ]

    /// Paying, sending, buying: an amount handed over in one go, not built up ("Pay $40 to the
    /// cleaner", "Send $200 to mom", "Buy 2 lbs coffee", Kofi, the logic test of 2026-12-16: each was
    /// a goal named without its amount). A plain task, the amount in its name, as "Buy 3 lemons".
    /// Saving, raising and earning money still build up ("Save $500 for taxes").
    private nonisolated static let doneInOneGo: Set<String> = [
        "pay", "send", "buy", "order", "tip", "give", "spend", "transfer", "wire", "venmo", "zelle",
        "purchase", "lend", "loan", "owe", "repay", "refund", "return", "deposit", "withdraw", "pick",
    ]

    /// Everyday task verbs, for the tagger's misses at the start of a line.
    private nonisolated static let taskVerbs: Set<String> = [
        "apply", "bake", "bike", "build", "buy", "call", "clean", "climb", "code", "collect", "complete",
        "cook", "cycle", "dance", "do", "donate", "draw", "drink", "earn", "eat", "email", "file",
        "finish", "fix", "floss", "gain", "get", "hike", "jog", "journal", "knit", "learn", "lift",
        "listen", "lose", "make", "meditate", "memorize", "order", "pack", "paint", "pay", "plank",
        "plant", "play", "post", "practice", "practise", "raise", "read", "record", "research",
        "review", "ride", "row", "run", "save", "sell", "send", "sew", "sing", "skate", "ski",
        "sleep", "solve", "sort", "stretch", "study", "swim", "text", "train", "translate", "visit",
        "walk", "watch", "write",
    ]
}
