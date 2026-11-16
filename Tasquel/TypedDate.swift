import Foundation

/// A calendar date in typed words ("Exam 12/15", "Dentist on Dec 3", "Party December 15th"),
/// which Smart Add offers as the task's date (its last day) and asks before setting. Only
/// written-out dates count: numbers with / - or . between, or a month's name with a number;
/// or, with none, a holiday's name ("Thanksgiving groceries", `holiday(in:…)`). Not "today"
/// or "Friday": a weekday is already the task's day. Found by Foundation's date detector
/// (Apple-only, like Smart Add; elsewhere the words stay as typed).
struct TypedDate: Equatable {
    let day: DayKey
    /// The date as typed: "12/15".
    let phrase: String
    /// The words without it (and without an "on", "by", "due", "until" or "for" just before
    /// it): "Exam". Words that are only a date aren't offered one. For a holiday, the words
    /// as typed: the name keeps it.
    let titleWithoutDate: String
    /// A holiday named in the words, not a date written out (the user, 2026-11-16:
    /// "thanksgiving groceries" was a one-time list with no date).
    var isHoliday = false

    /// The first written-out date in `text` from `earliest` on (the viewed week's first day,
    /// or today), at most a year after `today`. A date typed without a year is this year's,
    /// as the store's clock has it, or next year's once it has gone by (judged against
    /// today, not the viewed week). Foundation's detector passes over short slash dates
    /// ("2/3", "1/5": fractions to it, unless "on" comes first), so those are read here,
    /// the month first or the day first as `locale` writes dates. Dots and dashes aren't:
    /// "2.5 miles", "3-5 times". A range ("until 12/15", "due 12/15": from now) counts by
    /// its end. With no date written out, a holiday named (`holiday(in:…)`), by `region`.
    static func find(in text: String, earliest: DayKey, today: DayKey, calendar: Calendar,
                     locale: Locale = .current, region: String? = Locale.current.region?.identifier) -> TypedDate? {
        var found: [(range: Range<String.Index>, day: DayKey, hasYear: Bool)] = []
        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue) {
            // Read with a slip after the day blanked out ("December 15tg"); the same length,
            // so the ranges found are the text's too.
            let read = blankingDaySlips(text)
            for match in detector.matches(in: read, range: NSRange(read.startIndex..., in: read)) {
                // Slash dates are all read below, one way: the detector rolls "2/30" over to March 2.
                guard let start = match.date, var range = Range(match.range, in: text),
                      isWrittenOutDate(String(text[range])),
                      String(text[range]).range(of: #"^\s*\d{1,2}/\d{1,2}(/\d{2,4})?\s*$"#, options: .regularExpression) == nil
                else { continue }
                // The slip after the day is part of the date, so it leaves the name with it.
                if range.upperBound < text.endIndex, text[range.upperBound].isLetter,
                   text[text.index(before: range.upperBound)].isNumber {
                    var end = range.upperBound
                    while end < text.endIndex, text[end].isLetter { end = text.index(after: end) }
                    range = range.lowerBound..<end
                }
                // "until 12/15" is read as from now until then: the date is its end.
                let date = match.duration > 0 ? start.addingTimeInterval(match.duration) : start
                found.append((range, DayKey(date, in: calendar), hasYear(String(text[range]))))
            }
        }
        for slash in slashDates(in: text, year: today.year, calendar: calendar, locale: locale)
        where !found.contains(where: { $0.range.overlaps(slash.range) }) {
            found.append(slash)
        }
        for candidate in found.sorted(by: { $0.range.lowerBound < $1.range.lowerBound }) {
            var day = candidate.day
            if !candidate.hasYear {
                // The next time that day comes, by the store's clock: this year's, or a later
                // one's once it has gone by (Feb 29 waits for a year that has one).
                let (month, date) = (day.month, day.day)
                guard let next = (0...4).lazy.map({ DayKey(year: today.year + $0, month: month, day: date) })
                    .first(where: { $0 >= today && DayKey($0.date(in: calendar), in: calendar) == $0 }) else { continue }
                day = next
            }
            let phrase = String(text[candidate.range]).trimmingCharacters(in: .whitespaces)
            guard day >= earliest, today.days(to: day) <= 366,
                  let title = title(text, without: candidate.range) else { continue }
            return TypedDate(day: day, phrase: phrase, titleWithoutDate: title)
        }
        return holiday(in: text, from: earliest > today ? earliest : today, today: today, region: region)
    }

    /// Whether the words make the date a deadline, to have the task done by, so it carries
    /// over until then, not the day to do it: "by Dec 12", "due 12/12", "until", "till",
    /// "before" (2026-11-15). A holiday named is one too, unless "on" comes just before it:
    /// "Thanksgiving groceries" are to get done for it, "call grandma on Thanksgiving" is
    /// that day's (the user, 2026-11-16). The word is before the date, or in it: Foundation's
    /// detector reads "due 12/15" or "until 12/15" as one phrase.
    func isDeadline(in text: String) -> Bool {
        let escaped = NSRegularExpression.escapedPattern(for: phrase)
        if isHoliday {
            return text.range(of: #"\bon\s+(the\s+)?"# + escaped, options: [.regularExpression, .caseInsensitive]) == nil
        }
        let word = #"\b(by|due|until|till|before)(\s+on)?\s+"#
        return phrase.range(of: "^" + word, options: [.regularExpression, .caseInsensitive]) != nil
            || text.range(of: word + escaped, options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// The holidays Smart Add knows by name, each with its day in a year (nil where it isn't
    /// kept: Thanksgiving outside the US and Canada, as for the turkey). The longer names come
    /// first, so "Christmas Eve" isn't read as Christmas. Apostrophes straight or curly (the
    /// keyboard's).
    private static func holidays(region: String?) -> [(pattern: String, day: (Int) -> DayKey?)] {
        let s = "['’]?s"
        return [
            ("thanksgiving", { Thanksgiving.day(in: $0, region: region) }),
            (#"(christmas|xmas)\s+eve"#, { DayKey(year: $0, month: 12, day: 24) }),
            (#"new\s+year"# + s + #"\s+eve|nye"#, { DayKey(year: $0, month: 12, day: 31) }),
            (#"new\s+year"# + s + #"(\s+day)?"#, { DayKey(year: $0, month: 1, day: 1) }),
            (#"(christmas|xmas)(\s+day)?"#, { DayKey(year: $0, month: 12, day: 25) }),
            ("halloween", { DayKey(year: $0, month: 10, day: 31) }),
            ("valentine" + s + #"(\s+day)?"#, { DayKey(year: $0, month: 2, day: 14) }),
        ]
    }

    /// The first holiday named in `text`, on its next day from `earliest` on (this year's, or
    /// next year's once it has gone by), at most a year after `today`.
    private static func holiday(in text: String, from earliest: DayKey, today: DayKey, region: String?) -> TypedDate? {
        var named: [(range: Range<String.Index>, day: (Int) -> DayKey?)] = []
        for holiday in holidays(region: region) {
            guard let range = text.range(of: #"\b(?:"# + holiday.pattern + #")\b"#, options: [.regularExpression, .caseInsensitive]),
                  !named.contains(where: { $0.range.overlaps(range) }) else { continue }
            named.append((range, holiday.day))
        }
        for found in named.sorted(by: { $0.range.lowerBound < $1.range.lowerBound }) {
            guard let day = [earliest.year, earliest.year + 1].lazy.compactMap(found.day).first(where: { $0 >= earliest }),
                  today.days(to: day) <= 366 else { continue }
            return TypedDate(day: day, phrase: String(text[found.range]),
                             titleWithoutDate: text.trimmingCharacters(in: .whitespaces), isHoliday: true)
        }
        return nil
    }

    /// The text with a slip after a day that follows a month's name blanked out with spaces,
    /// so the detector finds the date: "go to the park december 15tg" (2026-11-15). Not st,
    /// nd, rd or th, and not a count or a unit ("Mar 3x", "May 5k", "Dec 2pm").
    static func blankingDaySlips(_ text: String) -> String {
        let pattern = #"(?i)\b((?:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\.?\s+\d{1,2})([a-z]{1,3})\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        let kept: Set<String> = ["st", "nd", "rd", "th", "x", "am", "pm", "k", "km", "mi", "h", "hr", "m", "min"]
        let blanked = NSMutableString(string: text)
        for match in regex.matches(in: text, range: NSRange(location: 0, length: blanked.length)).reversed() {
            let slip = match.range(at: 2)
            guard !kept.contains(blanked.substring(with: slip).lowercased()) else { continue }
            blanked.replaceCharacters(in: slip, with: String(repeating: " ", count: slip.length))
        }
        return blanked as String
    }

    /// "2/3", "12/15", "2/3/27", "2/3/2027": a real date, read month first or day first as
    /// `locale` does. Without a year, this year's (moved to next year by `find` if gone by).
    /// Not a fraction of something: "3/4 mile", "1/2 cup", "2/3 of the book".
    private static let units = "of|mi|mile|miles|km|k|m|cup|cups|tsp|tbsp|teaspoons?|tablespoons?|oz|ounces?|lbs?|pounds?|g|kg|ml|l|liters?|litres?|gallons?|inch|inches|in|ft|feet|hrs?|hours?|mins?|minutes?|laps?|pages?|servings?|slices?|scoops?|glass(es)?|reps?|sets?"

    private static func slashDates(in text: String, year thisYear: Int, calendar: Calendar, locale: Locale)
        -> [(range: Range<String.Index>, day: DayKey, hasYear: Bool)] {
        let pattern = #"(?<![\d/])(\d{1,2})/(\d{1,2})(?:/(\d{4}|\d{2}))?(?![\d/])(?!\s*(?i:"# + units + #")\b)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let order = DateFormatter.dateFormat(fromTemplate: "Md", options: 0, locale: locale) ?? "M/d"
        let monthFirst = (order.firstIndex(of: "M") ?? order.startIndex) < (order.firstIndex(of: "d") ?? order.endIndex)
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { match in
            guard let range = Range(match.range, in: text),
                  let first = Range(match.range(at: 1), in: text).flatMap({ Int(text[$0]) }),
                  let second = Range(match.range(at: 2), in: text).flatMap({ Int(text[$0]) }) else { return nil }
            let (month, day) = monthFirst ? (first, second) : (second, first)
            // With no year typed, checked in a leap year: `find` picks the year (2/29 typed in
            // 2027 is Feb 29 2028; built in 2027 first, it was never offered).
            var year = 2028
            let yearRange = Range(match.range(at: 3), in: text)
            if let yearRange, let typed = Int(text[yearRange]) { year = typed < 100 ? 2000 + typed : typed }
            // Only a day the calendar has (not 2/30).
            guard (1...12).contains(month), let date = calendar.date(from: DateComponents(year: year, month: month, day: day)),
                  calendar.component(.month, from: date) == month else { return nil }
            return (range, DayKey(date, in: calendar), yearRange != nil)
        }
    }

    /// "12/15", "12-15-2026", "15.12.", "Dec 3", "December 15th": not a time, a weekday or
    /// a word like "tomorrow".
    static func isWrittenOutDate(_ phrase: String) -> Bool {
        if phrase.range(of: #"\d{1,4}\s*[/.\-]\s*\d{1,2}"#, options: .regularExpression) != nil { return true }
        let month = #"(?i)\b(jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*\.?"#
        return phrase.range(of: month, options: .regularExpression) != nil
            && phrase.range(of: #"\d"#, options: .regularExpression) != nil
    }

    private static func hasYear(_ phrase: String) -> Bool {
        phrase.range(of: #"\d{4}|[/.\-]\s*\d{1,2}\s*[/.\-]\s*\d{2}\b"#, options: .regularExpression) != nil
    }

    /// The words around the date, the date and a joining word before it taken out.
    private static func title(_ text: String, without range: Range<String.Index>) -> String? {
        var before = String(text[..<range.lowerBound])
        let after = String(text[range.upperBound...])
        before = before.replacingOccurrences(of: #"(?i)\s*\b(on|by|due|until|for)\s*$"#, with: "", options: .regularExpression)
        let joined = (before + " " + after)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "-–—,:")))
        return joined.isEmpty ? nil : joined
    }
}
