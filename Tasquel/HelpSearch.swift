import Foundation

/// Search in Help (the user, 2026-12-08: "a help helper"; plain search, not Apple
/// Intelligence): every entry of every tab (`HelpSheet.sections`) holding each word typed, in
/// its title or its text, capitals and accents aside, in any order. An everyday word also finds
/// the words Help uses for it (`everydayWords`: "remove" finds Delete, "notification" Alert).
/// Entries whose title holds a word come first, then in Help's own order.
enum HelpSearch {
    struct Entry: Identifiable, Hashable {
        let tab: String
        let symbol: String
        let title: String
        let detail: String
        var id: String { tab + "|" + title }
    }

    /// Everyday words and the words Help uses for them. Typed in full, or from four letters
    /// as the start of one ("notif"), each also finds those.
    static let everydayWords: [String: [String]] = [
        "remove": ["delete", "trash"], "erase": ["delete"], "get rid": ["delete"], "bin": ["trash"],
        "garbage": ["trash"], "notification": ["alert", "reminder"], "notify": ["alert", "reminder"],
        "alarm": ["alert", "time"], "remind": ["alert", "reminder"], "ping": ["alert"],
        "daily": ["every day"], "everyday": ["every day"], "weekly": ["every week", "repeating"],
        "recurring": ["repeat"], "recur": ["repeat"], "again": ["repeat"], "find": ["search"],
        "look up": ["search"], "lookup": ["search"], "due": ["date"], "deadline": ["date"],
        "todo": ["task"], "to-do": ["task"], "chore": ["task"], "category": ["card"],
        "categories": ["card"], "folder": ["card"], "section": ["card"], "project": ["card"],
        "edit": ["rename", "change"], "reorder": ["move", "drag"], "rearrange": ["move", "drag"],
        "sort": ["move", "order"], "tick": ["check"], "complete": ["check"], "finish": ["check", "done"],
        "priority": ["pin"], "favorite": ["pin"], "top": ["pin"], "subtask": ["sub-task"],
        "grocery": ["list"], "groceries": ["list"], "shopping": ["list"], "checklist": ["list"],
        "habit": ["goal", "repeating"], "target": ["goal"], "streak": ["goal"], "track": ["goal"],
        "collapse": ["close", "fold"], "minimize": ["close", "fold"], "hide": ["fold", "close"],
        "expand": ["open"], "dark": ["appearance", "theme"], "color": ["appearance", "theme"],
        "colour": ["appearance", "theme"], "sync": ["share"], "ipad": ["share"],
        "monday": ["week start"], "sunday": ["week start"], "calendar": ["calendar", "events"],
        "event": ["calendar"], "postpone": ["carry over", "skip"], "later": ["carry over", "date"],
        "history": ["past week", "last week"], "previous": ["past week", "last week"],
        "ring": ["circle"], "rings": ["circle"], "highlight": ["circle"], "mark": ["circle"],
    ]

    /// Every entry, in Help's order.
    static var all: [Entry] {
        HelpSheet.sections.flatMap { section in
            section.items.map { Entry(tab: section.tab, symbol: $0.symbol, title: $0.title, detail: $0.detail) }
        }
    }

    /// The words typed, each with the words it also finds.
    static func terms(_ words: String) -> [[String]] {
        words.lowercased().split(whereSeparator: { $0.isWhitespace }).map(String.init).map { word in
            [word] + everydayWords.filter { key, _ in key == word || (word.count >= 4 && key.hasPrefix(word)) }
                .sorted { $0.key < $1.key }.flatMap(\.value)
        }
    }

    static func entries(matching words: String) -> [Entry] {
        let terms = terms(words)
        guard !terms.isEmpty else { return [] }
        let found = all.filter { entry in
            terms.allSatisfy { term in term.contains { entry.title.localizedStandardContains($0) || entry.detail.localizedStandardContains($0) } }
        }
        let inTitle = found.filter { entry in terms.joined().contains { entry.title.localizedStandardContains($0) } }
        return inTitle + found.filter { !inTitle.contains($0) }
    }

    /// Where `words` are in `text`, capitals and accents aside, to mark them.
    static func ranges(of words: [String], in text: String) -> [Range<String.Index>] {
        var ranges: [Range<String.Index>] = []
        for word in words where !word.isEmpty {
            var from = text.startIndex
            while from < text.endIndex,
                  let found = text.range(of: word, options: [.caseInsensitive, .diacriticInsensitive], range: from..<text.endIndex) {
                ranges.append(found)
                from = found.upperBound
            }
        }
        return ranges.sorted { $0.lowerBound < $1.lowerBound }
    }

    /// `text` with what the words found marked (`mark` applied to each).
    static func marked(_ text: String, words: String, mark: (inout AttributedSubstring) -> Void) -> AttributedString {
        var shown = AttributedString(text)
        for range in ranges(of: terms(words).flatMap { $0 }, in: text) {
            guard let lower = AttributedString.Index(range.lowerBound, within: shown),
                  let upper = AttributedString.Index(range.upperBound, within: shown) else { continue }
            mark(&shown[lower..<upper])
        }
        return shown
    }
}
