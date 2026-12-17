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
    var titleWithoutDate: String
    /// A holiday named in the words, not a date written out (the user, 2026-11-16:
    /// "thanksgiving groceries" was a one-time list with no date).
    var isHoliday = false
    /// Every Month or Every Year, from the words (`withRepeat`): Set Date gives it with the
    /// date (1.2 step 4).
    var repeats: DateRepeat? = nil

    // MARK: Every month, every year

    /// `found` (the words' date, if any) with the repeat the words say (`repeatIn`), the repeat
    /// words out of the name ("Pay rent every month" is "Pay rent"; a birthday keeps its name).
    /// With no date written out, "every month" with a day of the month ("rent on the 1st of
    /// every month", "monthly on the 15th") is that day's next date from `earliest` on.
    static func withRepeat(_ found: TypedDate?, in text: String, earliest: DayKey, today: DayKey) -> TypedDate? {
        let repeats = repeatIn(text)
        if let found {
            guard let repeats, !found.isHoliday else { return found }
            // A date gone by is the repeat's next one, not next year's ("Netflix nov 12" on Dec 6
            // is Dec 12: the phrasing test, 2026-12-06), and "next", "last paid" leave the name
            // (`besideRepeat`, `first`).
            let beside = besideRepeat(found, in: text)
            return TypedDate(day: first(found, lead: beside.lead, repeats: repeats, today: today, earliest: earliest).day,
                             phrase: found.phrase, titleWithoutDate: withoutRepeatWords(beside.title) ?? beside.title,
                             repeats: repeats)
        }
        guard repeats == .monthly, let (range, number) = monthlyDay(in: text) else { return nil }
        var day = DateRepeat.clamped(year: today.year, month: today.month, day: number)
        if day < earliest { day = DateRepeat.monthly.next(after: day, day: number, onOrAfter: earliest) }
        // "the 1st and 15th of every month": both days stay in the name (`anotherDayOfMonth`).
        let named = anotherDayOfMonth(after: range, in: text) ? text : title(text, without: range)
        guard let title = named.flatMap(withoutRepeatWords) else { return nil }
        return TypedDate(day: day, phrase: String(text[range]).trimmingCharacters(in: .whitespaces),
                         titleWithoutDate: title, repeats: .monthly)
    }

    /// A day of the month with "every month": "the 1st", or in words before "of every month"
    /// or "of the month" ("first of every month", "the fifteenth day of each month"; the user,
    /// on the phone, 2026-11-28: "first" wasn't read). A word alone isn't one ("First aid kit").
    private static func monthlyDay(in text: String) -> (Range<String.Index>, Int)? {
        if let range = text.range(of: #"(?i)\b(?:on\s+)?(?:the\s+)?([1-9]|[12]\d|3[01])(?:st|nd|rd|th)\b"#, options: .regularExpression),
           let number = Int(text[range].filter(\.isNumber)) {
            return (range, number)
        }
        // Longest first, so "twenty first" isn't read as "first"; a hyphen or spaces between.
        let words = ordinalDays.keys.sorted { $0.count > $1.count }
            .map { $0.replacingOccurrences(of: " ", with: #"[\s-]+"#) }.joined(separator: "|")
        let pattern = #"\b(?:on\s+)?(?:the\s+)?("# + words + #")(?:\s+day)?(?=\s+of\s+(?:every|each|the)\s+month\b)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range, in: text), let word = Range(match.range(at: 1), in: text),
              let number = ordinalDays[text[word].lowercased().replacingOccurrences(of: #"[\s-]+"#, with: " ", options: .regularExpression)]
        else { return nil }
        return (range, number)
    }

    /// Whether another day of the month follows `range` ("on the 1st and 15th", "the 1st & the
    /// 15th", "on the 15th, 30th"). Twice a month by date isn't a repeat (yet), so the first day
    /// is the date and the name keeps the words as typed, not half of them ("Pay my contractor
    /// and 15th": Dana, the switcher study of 2026-12-12).
    private static func anotherDayOfMonth(after range: Range<String.Index>, in text: String) -> Bool {
        text[range.upperBound...].range(of: #"(?i)^\s*(?:,|&|\+|\band\b|\bor\b)\s*(?:the\s+)?(?:[1-9]|[12]\d|3[01])(?:st|nd|rd|th)\b"#,
                                        options: .regularExpression) != nil
    }

    // MARK: Beside a repeat

    /// The word just before a date written beside a repeat: "starting", "beginning" or "from"
    /// (its first date), "next" or "next one" (the one to come), "last", "last done", "last
    /// refill was" (when it was last done).
    enum Lead: Equatable { case none, start, next, last }

    /// The word leading `found` in `text`, the words it was read in, and the name without the
    /// date and that word, and a comma before them: "Refill prescription, last refill December 4"
    /// is "Refill prescription", "Quarterly estimated taxes, next January 15" "Quarterly estimated
    /// taxes" (", last refill" and ", next" stayed in names: Linda and Dana, the switcher study of
    /// 2026-12-12). "Last" with one word of its own, not "last week", "last month" or "last year",
    /// nor after "the", "my"…: "Pay the last bill Dec 4" keeps its words.
    static func besideRepeat(_ found: TypedDate, in text: String) -> (lead: Lead, title: String) {
        guard !found.isHoliday, let range = text.range(of: found.phrase) else { return (.none, found.titleWithoutDate) }
        let leads: [(Lead, String)] = [
            (.start, #"(?:starting|beginning|from)(?:\s+(?:on|from))?"#),
            (.next, #"next(?:\s+one)?(?:\s+(?:is|on|due))?"#),
            (.last, #"(?<!\b(?:the|my|our|your|his|her|their|its|a|this|that)\s)last(?:\s+(?!(?:week|month|year|weekend|night)\b)[a-z'’-]+)?(?:\s+(?:was|on))?"#),
        ]
        for (lead, words) in leads {
            // In the date's own words ("starting Jan 30": Apple's detector reads some with it).
            if found.phrase.range(of: "(?i)^" + words + #"\b"#, options: .regularExpression) != nil {
                return (lead, found.titleWithoutDate)
            }
            if let at = text[..<range.lowerBound].range(of: #"(?i)(?:\s*[,;])?\s*\b"# + words + #"\s*[,:]?\s*$"#, options: .regularExpression) {
                return (lead, title(text, without: at.lowerBound..<range.upperBound) ?? found.titleWithoutDate)
            }
        }
        return (.none, found.titleWithoutDate)
    }

    /// The date `found` means beside a repeat, before any step on. With its year typed, that
    /// date. With none (`find` reads it as its next time), its last time after "last" (today's
    /// own), its next after "next", or whichever of the two is nearer today: on Dec 16 "December
    /// 4" is the 4th gone by and "January 15" the one to come. Its last time is a year before, or
    /// a month for a day of the month alone ("the 4th").
    static func meant(_ found: TypedDate, lead: Lead, today: DayKey) -> DayKey {
        let next = found.day
        guard next > today, lead != .next, !hasYear(found.phrase),
              found.phrase.range(of: #"'\d{2}\b"#, options: .regularExpression) == nil else { return next }
        let last = isWrittenOutDate(found.phrase)
            ? DateRepeat.clamped(year: next.year - 1, month: next.month, day: next.day)
            : DateRepeat.clamped(year: next.month == 1 ? next.year - 1 : next.year, month: next.month == 1 ? 12 : next.month - 1, day: next.day)
        return lead == .last || last.days(to: today) < today.days(to: next) ? last : next
    }

    /// A date written beside a repeat as the task's date: the date meant (`meant`), or, gone by
    /// or after "last" (when it was last done), the repeat's first date from `earliest` on, at
    /// least one on after "last". "Every 30 days, last refill December 4" on Dec 16 is Jan 4 (28
    /// to 31 days are Every Month) and "every 90 days, last done Nov 1" Jan 30; they were Dec 4
    /// and Nov 1 a year on (Linda and Theo, the switcher study of 2026-12-12). With a weekday
    /// ("every other Tuesday starting Dec 22"), the first such day from the date meant on. Also
    /// the day of the month it repeats by.
    static func first(_ found: TypedDate, lead: Lead, repeats: DateRepeat, number: Int? = nil, weekday: Int? = nil,
                      today: DayKey, earliest: DayKey) -> (day: DayKey, dayOfMonth: Int) {
        var day = meant(found, lead: lead, today: today)
        if let weekday {
            let utc = Calendar.weekDates(in: TimeZone(identifier: "UTC")!)
            day = day.adding(days: (weekday - utc.component(.weekday, from: day.date(in: utc)) + 7) % 7)
        }
        let dayOfMonth = day.day
        if lead == .last || day < earliest {
            day = repeats.next(after: day, day: dayOfMonth, week: number, onOrAfter: earliest)
        }
        return (day, dayOfMonth)
    }

    /// The days of a month in words, "first" to "thirty first" (a hyphen reads as a space).
    private static let ordinalDays: [String: Int] = {
        let ones = ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth"]
        let teens = ["tenth", "eleventh", "twelfth", "thirteenth", "fourteenth", "fifteenth", "sixteenth",
                     "seventeenth", "eighteenth", "nineteenth"]
        var days: [String: Int] = [:]
        for (i, word) in ones.enumerated() { days[word] = i + 1; days["twenty " + word] = 21 + i }
        for (i, word) in teens.enumerated() { days[word] = 10 + i }
        days["twentieth"] = 20
        days["thirtieth"] = 30
        days["thirty first"] = 31
        return days
    }()

    /// Every Month for "every month", "each month", "monthly", "of every month"; Every Year
    /// for "every year", "yearly", "annually", "annual", or a birthday or anniversary (not its
    /// party, dinner or gift: those are once). A bill (`isBill`) with no other schedule said is
    /// Every Month, as a birthday is Every Year. Nil otherwise.
    static func repeatIn(_ text: String) -> DateRepeat? {
        // "Of the Month" with a capital is a name ("Fruit of the Month box": the phrasing test,
        // 2026-12-06), not every month.
        let lower = text.replacingOccurrences(of: #"\b[Oo]f\s+[Tt]he\s+Month\b"#, with: " ", options: .regularExpression)
            .lowercased()
        if lower.range(of: #"\b(every|each)\s+month\b|\bmonthly\b|\bof\s+(every|each|the)\s+month\b"#, options: .regularExpression) != nil {
            return .monthly
        }
        if lower.range(of: #"\b(every|each)\s+year\b|\byearly\b|\bannual(ly)?\b"#, options: .regularExpression) != nil
            || lower.range(of: #"\b(birthday|bday|b-day|anniversary)\b(?!\s+(party|parties|dinner|cake|gifts?|presents?|shopping|plans?|card))"#, options: .regularExpression) != nil {
            return .yearly
        }
        if isBill(lower), lower.range(of: #"\b(once|one[\s-]?time|just\s+this|weekly|biweekly|every\s+(other|\d+|two|three|four)?\s*(day|week)s?|each\s+week|daily|quarterly)\b"#,
                                     options: .regularExpression) == nil {
            return .monthly
        }
        return nil
    }

    /// A bill: something paid again each month ("pay electric bill dec 29th", "Rent on the 1st",
    /// "Car payment Jan 20", "Netflix Dec 3"). Smart Add offers its date every month, and as a
    /// deadline (it stays in front of you until it's paid; a bill whose date has gone by
    /// unpaid carries over, `ChecklistTask.isPastDue`). Rosa, the conflicts study, 2026-11-25:
    /// bills were the one thing she'd keep Reminders for. Not "rent a kayak", "pay the plumber"
    /// or an invoice: those are once, as is cancelling, a trial, signing up or a gift
    /// ("Cancel Netflix trial Dec 29").
    static func isBill(_ text: String) -> Bool {
        let lower = text.lowercased()
        let once = #"\b(cancel\w*|trials?|unsubscribe|sign\s+up|gift\w*)\b"#
        if lower.range(of: once, options: .regularExpression) != nil { return false }
        // Not paying it: checking or changing a subscription, ending it or getting it back
        // ("check netflix subscription nov 12", "kill disney+ before it renews feb 2", "get
        // disney+ back for winter break"; the phrasing test, 2026-12-06). "Check" as what's
        // done, not paying by check.
        let notPaying = #"^\s*(double[\s-]?)?check\b|\b(to|and|then)\s+check\b|\b(review|re-?verify|verify|switch|change|skip|pause|compare|kill|stop|downgrade|upgrade|unsub|resubscribe|restart|reactivate)\b|\bget\b.*\bback\b"#
        if lower.range(of: notPaying, options: .regularExpression) != nil { return false }
        // Putting money by for it: a savings goal, not the bill ("Save $1,200 for rent by dec 1",
        // Kofi, the logic test of 2026-12-16: it was a monthly rent bill with nowhere to log what
        // was saved). `isPriceOrTimeSpan` says the same of a deal's price.
        let saving = #"\b(save|saving|raise|earn|put\s+(aside|away|by)|set\s+aside)\b"#
        if lower.range(of: saving, options: .regularExpression) != nil { return false }
        let bill = #"\b(bills?|mortgage|premiums?|subscriptions?|tuition|utilities|car\s+(payment|note)|loan\s+payment|student\s+loans?|credit\s+card(\s+payment)?|membership\s+(fee|dues)|hoa|netflix|spotify|hulu|disney\+?|hbo|icloud|phone\s+plan)\b"#
        let rent = #"\brent\b(?!\s+(a|an|the|out|some|two|one|our|my|bikes?|cars?|kayaks?|movies?|skis?)\b)(?!al)"#
        let paid = #"\bpay\s+(the\s+|my\s+|our\s+)?(electric(ity)?|water|gas|internet|cable|phone|cell|insurance|car|loan|rent|utilities|mortgage|card)\b"#
        return [bill, rent, paid].contains { lower.range(of: $0, options: .regularExpression) != nil }
    }

    /// The words without "every month", "monthly", "every year", "yearly", "annually" (not
    /// "annual": "Annual review" is a name). Nil when nothing's left.
    nonisolated static func withoutRepeatWords(_ text: String) -> String? {
        let cleaned = text
            .replacingOccurrences(of: #"(?i)\s*\b(?:of\s+)?(?:every|each)\s+(?:month|year)\b|\s*\bof\s+the\s+month\b|\s*\b(?:monthly|yearly|annually)\b"#,
                                  with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "-–—,:")))
        return cleaned.isEmpty ? nil : cleaned
    }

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
            let read = blankingSpanWords(blankingDaySlips(text))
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
                // A time read with the date stays in the name, as one after a day does
                // ("Dentist 3 PM"): there's no time field. "Cardiologist Thursday Jan 21 at 10:30"
                // was "Cardiologist" after Set Date (Linda, the 2026-12-01 study).
                range = withoutTime(range, in: text)
                // A number before a month with another after it is a name's and the date's
                // ("test 2 january 9" is "test 2", Jan 9: the detector read Jan 2 and "test 9").
                if let monthFirst = monthThenDay(after: range, in: text, year: today.year) {
                    found.append((monthFirst.range, DayKey(year: today.year, month: monthFirst.month, day: monthFirst.day), false))
                    continue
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
        // A typed weekday beats a holiday's name (JB, 2026-12-14: "valentines cookies order
        // friday" on Wed Feb 10 was Sun Feb 14; the holiday says what it's for, the day when).
        let namesWeekday = text.range(of: #"\b(sun|mon|tues?|wed|thu|thurs|fri|sat)(day|nesday|sday|rsday|urday)?\b"#,
                                      options: [.regularExpression, .caseInsensitive]) != nil
        return dayOfMonth(in: text, earliest: earliest, today: today, calendar: calendar)
            ?? (namesWeekday ? nil : holiday(in: text, from: earliest > today ? earliest : today, today: today, region: region))
    }

    /// For a date read as "2 january" with a number after it ("test 2 january 9", or "room 12 dec
    /// 20", which the detector reads with 20 as its year): the month and that number instead, the
    /// range from the month's name through it. Nil otherwise, for a day the month doesn't have, or
    /// where the number is this year's or next year's two digits ("5 jan 27").
    private static func monthThenDay(after range: Range<String.Index>, in text: String, year: Int) -> (range: Range<String.Index>, month: Int, day: Int)? {
        let months = ["jan": 1, "feb": 2, "mar": 3, "apr": 4, "may": 5, "jun": 6, "jul": 7, "aug": 8, "sep": 9, "oct": 10, "nov": 11, "dec": 12]
        let phrase = String(text[range])
        guard let regex = try? NSRegularExpression(pattern: #"^\s*\d{1,2}(?:st|nd|rd|th)?\s+([a-z]{3})[a-z]*\.?(?:\s+(\d{1,2}))?\s*$"#, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: phrase, range: NSRange(phrase.startIndex..., in: phrase)),
              let nameRange = Range(match.range(at: 1), in: phrase),
              let month = months[phrase[nameRange].lowercased()] else { return nil }
        let offset = phrase.distance(from: phrase.startIndex, to: nameRange.lowerBound)
        let start = text.index(range.lowerBound, offsetBy: offset)
        let fits = { (day: Int) in (1...31).contains(day) && DateRepeat.clamped(year: 2028, month: month, day: day).day == day }
        if let inside = Range(match.range(at: 2), in: phrase), let day = Int(phrase[inside]) {
            guard day != year % 100, day != (year + 1) % 100, fits(day) else { return nil }
            return (start..<range.upperBound, month, day)
        }
        let rest = text[range.upperBound...]
        guard let after = rest.range(of: #"^\s+(\d{1,2})(?:st|nd|rd|th)?\b"#, options: .regularExpression),
              let day = Int(rest[after].filter(\.isNumber)), fits(day) else { return nil }
        return (start..<after.upperBound, month, day)
    }

    /// A day of the month with no month: "on the 14th", "by the 20th", "before the 10th", or
    /// "the 20th" ending the words, on its next date from `earliest` (this month's, or a later
    /// month's once gone by or where the month has none). Not "the 3rd chapter", and not "the
    /// 1st of every month" (`withRepeat`). All four testers typed one, 2026-11-23.
    private static func dayOfMonth(in text: String, earliest: DayKey, today: DayKey, calendar: Calendar) -> TypedDate? {
        let pattern = #"(?i)(?:\b(?:on|by|before|until|till|due)\s+the\s+|\bthe\s+(?=\d{1,2}(?:st|nd|rd|th)\s*$))([1-9]|[12]\d|3[01])(?:st|nd|rd|th)\b(?!\s+of\b)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range, in: text),
              let number = Range(match.range(at: 1), in: text).flatMap({ Int(text[$0]) }) else { return nil }
        let from = max(earliest, today)
        for ahead in 0..<13 {
            let months = from.month - 1 + ahead
            let candidate = DayKey(year: from.year + months / 12, month: months % 12 + 1, day: number)
            // Only a day the month has (not Nov 31).
            guard DayKey(candidate.date(in: calendar), in: calendar) == candidate, candidate >= from else { continue }
            guard let title = anotherDayOfMonth(after: range, in: text) ? text.trimmingCharacters(in: .whitespaces)
                    : title(text, without: range) else { return nil }
            return TypedDate(day: candidate, phrase: String(text[range]).trimmingCharacters(in: .whitespaces), titleWithoutDate: title)
        }
        return nil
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
            // "Conference deadline Jan 8" went One-Time into January, out of sight (2026-11-23).
            || text.range(of: #"\bdeadline\b"#, options: [.regularExpression, .caseInsensitive]) != nil
            // A bill is due by its date (`isBill`).
            || Self.isBill(text)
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
    /// "due Dec 10", "until Dec 10", "till …", "before …": after such a word the detector reads a
    /// span from the real now to the date, and finds nothing once that day has gone by in the
    /// real calendar, whatever the store's clock says (Desmond's "property tax due dec 10 every
    /// year", read on Dec 10 and not from Dec 11: the logic test of 2026-12-12). The word is
    /// blanked (the same length, so the ranges found are the text's) and the date read alone;
    /// `title(_:without:)` takes the word out of the name. Not after "from", a range read by its
    /// end ("from dec 1 until dec 15").
    static func blankingSpanWords(_ text: String) -> String {
        guard text.range(of: #"(?i)\bfrom\b"#, options: .regularExpression) == nil,
              let regex = try? NSRegularExpression(pattern: #"(?i)\b(?:due|until|till|before)(?=\s+[a-z0-9])"#) else { return text }
        let blanked = NSMutableString(string: text)
        for match in regex.matches(in: text, range: NSRange(location: 0, length: blanked.length)).reversed() {
            blanked.replaceCharacters(in: match.range, with: String(repeating: " ", count: match.range.length))
        }
        return blanked as String
    }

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
        // Not a clock's minutes beside a dash ("13:00-21:00": the regression review, 2026-12-16,
        // read as a date from the real now, the times gone from the name).
        if phrase.range(of: #"(?<![:\d])\d{1,4}\s*[/.\-]\s*\d{1,2}(?![:\d])"#, options: .regularExpression) != nil { return true }
        let month = #"(?i)\b(jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*\.?"#
        return phrase.range(of: month, options: .regularExpression) != nil
            && phrase.range(of: #"\d"#, options: .regularExpression) != nil
    }

    private static func hasYear(_ phrase: String) -> Bool {
        phrase.range(of: #"\d{4}|[/.\-]\s*\d{1,2}\s*[/.\-]\s*\d{2}\b"#, options: .regularExpression) != nil
    }

    /// The date's range without a time of day at its end or start ("Jan 21 at 10:30", "Dec 3
    /// 3pm", "at 9am on Jan 4"): one with a colon, am or pm, or "at". A year stays the date's.
    private static func withoutTime(_ range: Range<String.Index>, in text: String) -> Range<String.Index> {
        let meridiem = #"(?:am|pm|a\.m\.|p\.m\.)"#
        let time = #"(?:(?:at|@)\s*\d{1,2}(?::\d{2})?(?:\s*"# + meridiem + #")?|\d{1,2}:\d{2}(?:\s*"# + meridiem + #")?|\d{1,2}\s*"# + meridiem + ")"
        let phrase = text[range]
        if let end = phrase.range(of: #"[\s,]+"# + time + #"\s*$"#, options: [.regularExpression, .caseInsensitive]),
           end.lowerBound > phrase.startIndex {
            return range.lowerBound..<end.lowerBound
        }
        if let start = phrase.range(of: "^" + time + #"[\s,]+(?:on\s+)?"#, options: [.regularExpression, .caseInsensitive]),
           start.upperBound < phrase.endIndex {
            return start.upperBound..<range.upperBound
        }
        return range
    }

    /// The words around the date, the date and a joining word before it taken out.
    private static func title(_ text: String, without range: Range<String.Index>) -> String? {
        var before = String(text[..<range.lowerBound])
        let after = String(text[range.upperBound...])
        // ("b4", "before" and "around" too: "…student b4 jan 9" left "b4", the phrasing corpus,
        // 2026-12-10.)
        before = before.replacingOccurrences(of: #"(?i)\s*\b(on|by|due|until|till|for|b4|before|around)\s*$"#, with: "", options: .regularExpression)
        // Punctuation after the date goes with the word before it: "Bake sale, bring 2 pies"
        // (it was "Bake sale , bring", Linda, the 2026-12-01 study).
        if let first = after.first, ",.;:!?)".contains(first) {
            before = before.replacingOccurrences(of: #"\s+$"#, with: "", options: .regularExpression)
        }
        let joined = (before + (after.first.map { ",.;:!?)".contains($0) } == true ? "" : " ") + after)
            // Brackets the date was in, empty now ("winter break (dec 19)").
            .replacingOccurrences(of: #"\(\s*\)|\[\s*\]"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "-–—,:")))
        return joined.isEmpty ? nil : joined
    }
}

// MARK: - Relative Dates

/// A date said from this week ("next Thursday", "Thursday after next", "next week", "the week
/// after next"), from today ("in two weeks", "in 3 days", "within a month", a deadline's day:
/// "due Friday", "by Thursday") or as a weekday of a month ("last Thursday of December", "the
/// first Monday in March"), or every month on a weekday or in a week of it ("the 2nd Thursday
/// of the month", "every last Friday", "first week of the month"). Smart Add gives it to the
/// task at once, as it does a day ("Friday"), and the task
/// carries over until then unless the words say otherwise, so it stays in this week with its
/// date beside it (the user, 2026-11-23: "test 2 next thursday" went into next week and was
/// gone from this one). A week is a whole week's date (its last day, `isWholeWeek`).
struct RelativeDate: Equatable {
    let day: DayKey
    let isWholeWeek: Bool
    /// The words as typed: "next thursday".
    let phrase: String
    /// The words without it (and without an "on", "by", "for", "due", "until", "till" or
    /// "before", and "the", just before it). Words that are only a date have none.
    let titleWithoutDate: String
    /// "Every other Tuesday", "biweekly": the date repeats every 2 weeks.
    var repeats: DateRepeat? = nil
    /// With `.monthlyWeekday`, the weekday's place in the month ("the 2nd Thursday": 2; 1…4,
    /// -1 the last): the task's `dateRepeatWeek`.
    var repeatWeek: Int? = nil
    /// With `.monthly`, the day of the month it repeats on: 31 for "last week of the month", so
    /// Nov 30 is followed by Dec 31, or a day the words name ("on the 5th"). Nil: `day`'s own.
    var repeatDay: Int? = nil
    /// With `.monthlyWeekday`, the weekday it's on, for the task's name (`named`).
    var weekday: Int? = nil

    /// The task's name with the weekday a month's place is on: "cut hair Saturday" for "cut hair
    /// first saturday every month", "Scouts Monday" for "Scouts on the 2nd and 4th Monday" (the
    /// user, 2026-12-11: the task should be "Cut hair Saturday", with just "Jan 2 · in 3 weeks"
    /// under it; the date mark no longer says the repeat). Unchanged where the name already says
    /// the day, or for any other date. Added after the name is read, so nothing takes it for a
    /// day of this week.
    func named(_ title: String) -> String {
        guard let weekday, (1...7).contains(weekday) else { return title }
        // "Saturday", "sat", "saturdays".
        let said = title.lowercased().split(whereSeparator: { !$0.isLetter }).contains { word in
            Self.weekdays[String(word)] == weekday || (word.hasSuffix("s") && Self.weekdays[String(word.dropLast())] == weekday)
        }
        guard !said else { return title }
        let name = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][weekday - 1]
        return title.isEmpty ? name : title + " " + name
    }

    private static let weekdays = ["sunday": 1, "monday": 2, "tuesday": 3, "wednesday": 4, "thursday": 5, "friday": 6,
                                   "saturday": 7, "sun": 1, "mon": 2, "tue": 3, "tues": 3, "wed": 4, "thu": 5,
                                   "thur": 5, "thurs": 5, "fri": 6, "sat": 7]
    private static let months = ["jan": 1, "feb": 2, "mar": 3, "apr": 4, "may": 5, "jun": 6, "jul": 7, "aug": 8,
                                 "sep": 9, "oct": 10, "nov": 11, "dec": 12]
    private static let ordinals = ["first": 1, "1st": 1, "second": 2, "2nd": 2, "third": 3, "3rd": 3,
                                   "fourth": 4, "4th": 4, "fifth": 5, "5th": 5, "last": -1]

    private static let day = "(sunday|monday|tuesday|wednesday|thursday|friday|saturday|sun|mon|tues|tue|wed|thurs|thur|thu|fri|sat)"
    private static let month = #"(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|sept?(?:ember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)\.?"#
    /// An "on", "by", "for", "due", "until", "till" or "before", "the", and "end of" ("by end
    /// of next week" left "by end of" in the name, 2026-11-23), just before it.
    private static let lead = #"(?:\b(?:on|by|for|due|until|till|before)\s+)?(?:the\s+)?(?:end\s+of\s+(?:the\s+)?)?\b"#
    /// A part of the day after a day's name: it goes with it ("by Sunday night").
    private static let partOfDay = #"(?:\s+(?:night|morning|evening|afternoon))?"#
    /// "a", "one" … "ten", "a couple of", or digits: how many days, weeks or months.
    private static let count = #"(a\s+couple\s+of|couple\s+of|an?|one|two|three|four|five|six|seven|eight|nine|ten|\d{1,2})"#
    private static let counts = ["a": 1, "an": 1, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7,
                                 "eight": 8, "nine": 9, "ten": 10, "a couple of": 2, "couple of": 2]
    private static let end = #"(?![a-z'’])"#
    /// A weekday after how often, with or without "on" ("every 2 weeks on Friday", "every 2 weeks
    /// Fridays", "every 3 weeks Monday"); "sun" and "sat" only after "on" ("every 2 weeks SAT
    /// prep" is no Saturday). Its one group is the day.
    private static let onADay = #"(?:,?\s+(?:on\s+|(?!(?:sun|sat)s?(?![a-z'’])))"# + day + #"s?(?![a-z'’]))?"#

    /// "every 40 days", "every 6 weeks", "every 3 months", "every 2 years", "quarterly", "every
    /// quarter": the days (`.everyDays`) or months (`.everyMonths`) between, and a weekday named
    /// with days or weeks ("every 3 weeks on Monday"). Counts with a repeat of their own (1, 2
    /// and 4 weeks, 7, 14 and 28–31 days, 1 and 12 months) aren't one.
    private static func everyN(in text: String) -> (range: Range<String.Index>, repeats: DateRepeat, number: Int, weekday: Int?)? {
        let numberWords = ["two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10,
                           "eleven": 11, "twelve": 12, "eighteen": 18, "twenty": 20, "thirty": 30, "forty": 40, "fifty": 50,
                           "sixty": 60, "ninety": 90]
        // "Quarterly" ending the words, as "monthly" does ("the quarterly report" is a name).
        let quarterly = #"\b(?:every|each)\s+quarter\b|\bquarterly\s*[.!]?\s*$"#
        if let range = text.range(of: quarterly, options: [.regularExpression, .caseInsensitive]) {
            return (range, .everyMonths, 3, nil)
        }
        let pattern = #"\bevery\s+(\d{1,4}|"# + numberWords.keys.joined(separator: "|") + #")\s+(days?|weeks?|wks?|months?|years?|yrs?)\b"# + onADay
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              var range = Range(match.range, in: text),
              let countRange = Range(match.range(at: 1), in: text),
              let unitRange = Range(match.range(at: 2), in: text) else { return nil }
        let word = text[countRange].lowercased()
        guard let n = Int(word) ?? numberWords[word], n > 0 else { return nil }
        let unit = text[unitRange].lowercased()
        let weekday = Range(match.range(at: 3), in: text).flatMap { weekdays[text[$0].lowercased()] }
        // Months and years have no weekday: "on Monday" after them goes, as before, but a bare
        // one stays in the words ("every 3 months Friday" kept it before "on" was optional).
        if !unit.hasPrefix("d"), !unit.hasPrefix("w"), let day = Range(match.range(at: 3), in: text),
           text[unitRange.upperBound..<day.lowerBound].range(of: #"(?i)\bon\s+$"#, options: .regularExpression) == nil {
            range = range.lowerBound..<unitRange.upperBound
        }
        if unit.hasPrefix("d") {
            guard ![1, 7, 14, 28, 29, 30, 31].contains(n), n <= 3650 else { return nil }
            return (range, .everyDays, n, weekday)
        }
        if unit.hasPrefix("w") {
            guard ![1, 2, 4].contains(n), n <= 520 else { return nil }
            return (range, .everyDays, n * 7, weekday)
        }
        if unit.hasPrefix("m") {
            guard n >= 2, n != 12, n <= 120 else { return nil }
            return (range, .everyMonths, n, nil)
        }
        guard n >= 2, n <= 10 else { return nil }
        return (range, .everyMonths, n * 12, nil)
    }

    /// The first one in `text`, from the week `today` is in (weeks starting on
    /// `firstWeekday`). Nil without one, or with nothing else in the words.
    static func find(in text: String, today: DayKey, firstWeekday: Int, calendar: Calendar) -> RelativeDate? {
        let todayWeekday = calendar.component(.weekday, from: today.date(in: calendar))
        let thisWeek = today.adding(days: -Weekday.offset(todayWeekday, firstWeekday: firstWeekday))
        func onDay(_ weekday: Int, inWeekStarting start: DayKey) -> DayKey {
            start.adding(days: Weekday.offset(weekday, firstWeekday: firstWeekday))
        }
        // The next `weekday` from today (today's own).
        func nextOn(_ weekday: Int) -> DayKey {
            let todayWeekday = calendar.component(.weekday, from: today.date(in: calendar))
            return today.adding(days: (weekday - todayWeekday + 7) % 7)
        }
        // A date written out beside how often (not a holiday's name), with the word leading it
        // and the name without both (`TypedDate.besideRepeat`); read from a year back, so one
        // typed with its year gone by ("last done 11/1/2026") is read too (`TypedDate.first`
        // steps it on).
        func writtenDate(in words: String) -> (found: TypedDate, lead: TypedDate.Lead, title: String)? {
            guard let found = TypedDate.find(in: words, earliest: today.adding(days: -366), today: today, calendar: calendar),
                  !found.isHoliday else { return nil }
            let beside = TypedDate.besideRepeat(found, in: words)
            return (found, beside.lead, beside.title)
        }
        // Every month on a weekday ("cut hair first saturday of every month", "every last
        // friday") or in a week of the month ("pay rent first week of the month"): the user,
        // 2026-12-09, "smart add should be able to figure out the future weeks and dates of the
        // task" (docs/plans/2026-12-09-monthly-weekday-design.md). Before the every-other rules,
        // so "every 2nd friday of the month" is the month's; without month words it's still
        // every two weeks. Words that are only one have none, as below.
        if var found = weekdayOfTheMonth(in: text, today: today, calendar: calendar) ?? weekOfTheMonth(in: text, today: today) {
            guard !found.titleWithoutDate.isEmpty else { return nil }
            // On a weekday, a date written beside it after "starting", "from", "next" or "last" is
            // when it starts: its first place from that date on (after "last", from the day after),
            // or from today once gone by; the words leave the name, as for the repeats below.
            if found.repeats == .monthlyWeekday, let weekday = found.weekday, let places = DateRepeat.places(found.repeatWeek),
               let date = writtenDate(in: found.titleWithoutDate), date.lead != .none {
                func firstPlace(from start: DayKey) -> DayKey? {
                    (0..<3).flatMap { ahead -> [DayKey] in
                        let months = start.month - 1 + ahead
                        return places.compactMap { weekdayOfMonth($0, weekday: weekday, month: months % 12 + 1, year: start.year + months / 12, calendar: calendar) }
                    }.filter { $0 >= start }.min()
                }
                let meant = TypedDate.meant(date.found, lead: date.lead, today: today)
                var start = firstPlace(from: date.lead == .last ? meant.adding(days: 1) : meant)
                if let gone = start, gone < today { start = firstPlace(from: today) }
                if let start {
                    found = RelativeDate(day: start, isWholeWeek: false, phrase: found.phrase + " " + date.found.phrase,
                                         titleWithoutDate: date.title, repeats: .monthlyWeekday, repeatWeek: found.repeatWeek,
                                         weekday: weekday)
                }
            }
            return found
        }
        // Every 2 weeks: "every other Tuesday", "every 2nd Friday", "Tuesdays every other week",
        // "every two weeks (on Thursday)", "every 14 days", "biweekly", "fortnightly", from its
        // next day (today without one). All four testers asked (2026-11-23). Every month: "every
        // 30 days", "every 4 weeks" (the user, 2026-12-09: "cut hair every 30 days" was a plain
        // Carry Over, "I was hoping it would at least default to monthly"); a date repeats by
        // its day of the month, so 28 to 31 days are a month. Other counts have no repeat to be.
        // With no day named, the first is one period on: from today, it was due the day it was
        // typed and late the next, a late one beside each next one (the user's pick 9a, the 1.3
        // logic test of 2026-12-10: Lena had three piano lessons by Dec 7). Checked before the rest.
        // The day with or without "on" ("every 2 weeks Friday" lost Friday and started 14 days on:
        // Marcus, the switcher study of 2026-12-12), but "sun" and "sat" only after "on" ("every
        // 2 weeks SAT prep").
        let onADay = Self.onADay
        let everyOther: [(pattern: String, weekday: (String) -> Int?, repeats: DateRepeat)] = [
            (#"every\s+(?:other|2nd|second)\s+"# + day + partOfDay, { weekdays[$0] }, .everyTwoWeeks),
            (day + #"s?\s+every\s+(?:other|2nd|second|2|two)\s+weeks?"#, { weekdays[$0] }, .everyTwoWeeks),
            (#"(?:every\s+(?:other|2nd|second)\s+week|every\s+(?:2|two)\s+weeks|every\s+(?:14|fourteen)\s+days|bi-?weekly|fortnightly)"# + onADay,
             { weekdays[$0] ?? 0 }, .everyTwoWeeks),
            (#"every\s+(?:(?:28|29|30|31|thirty)\s+days|(?:4|four)\s+weeks)"# + onADay, { weekdays[$0] ?? 0 }, .monthly),
        ]
        for rule in everyOther {
            guard let regex = try? NSRegularExpression(pattern: lead + rule.pattern + end, options: [.caseInsensitive]),
                  let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
                  let range = Range(match.range, in: text) else { continue }
            let group = Range(match.range(at: 1), in: text).map { String(text[$0]).lowercased() } ?? ""
            guard let weekday = rule.weekday(group) else { continue }
            let title = words(text, without: range)
            guard !title.isEmpty else { return nil }
            let phrase = String(text[range]).trimmingCharacters(in: .whitespaces)
            // A date written beside it is its first (`TypedDate.first`: gone by, or after "last",
            // the repeat's first date from today on); with a day named, only after "starting",
            // "from", "next" or "last", the first such day from it on ("every other Tuesday
            // starting December 22" kept "starting December 22" in its name: Jordan, the switcher
            // study of 2026-12-12).
            if let date = writtenDate(in: title), weekday == 0 || date.lead != .none {
                let first = TypedDate.first(date.found, lead: date.lead, repeats: rule.repeats, weekday: weekday == 0 ? nil : weekday,
                                            today: today, earliest: today)
                return RelativeDate(day: first.day, isWholeWeek: false, phrase: phrase + " " + date.found.phrase,
                                    titleWithoutDate: date.title, repeats: rule.repeats,
                                    repeatDay: rule.repeats == .monthly ? first.dayOfMonth : nil)
            }
            // With no day named, one period on: 14 days for every 2 weeks too ("submit timesheet
            // every 14 days" was due the day it was typed, a late one beside each next one: Priya,
            // the logic test of 2026-12-12).
            var first = weekday == 0 ? today.adding(days: 14) : nextOn(weekday)
            if weekday == 0, rule.repeats == .monthly {
                let days = phrase.range(of: "week", options: .caseInsensitive) != nil ? 28
                    : phrase.range(of: #"\d+"#, options: .regularExpression).flatMap { Int(phrase[$0]) } ?? 30
                first = today.adding(days: days)
            }
            return RelativeDate(day: first, isWholeWeek: false, phrase: phrase, titleWithoutDate: title,
                                repeats: rule.repeats)
        }
        // Every so many days, weeks, months or years ("cut hair every 40 days", "wash the car every
        // 6 weeks", "change the filter every 3 months", "quarterly", "every 2 years"): the user,
        // 2026-12-10, "every 40 days" was a goal of 40. One period on, as above (a weekday named
        // with days or weeks: its next one); the counts above (14 days, 2 and 4 weeks, 28 to 31
        // days) were matched first. Every 1 week or month, and 12 months, are the usual repeats.
        if let every = everyN(in: text) {
            let title = words(text, without: every.range)
            guard !title.isEmpty else { return nil }
            // A date written beside it is the first ("pay water bill jan 20 every 3 months" was
            // Apr 7, one period from today, named "pay water bill jan 20": Ruth, the logic test of
            // 2026-12-12), stepped on when gone by or after "last" (`TypedDate.first`); with a day
            // named, only after "starting", "from", "next" or "last", as above.
            if let date = writtenDate(in: title), every.weekday == nil || date.lead != .none {
                let first = TypedDate.first(date.found, lead: date.lead, repeats: every.repeats, number: every.number,
                                            weekday: every.weekday, today: today, earliest: today)
                return RelativeDate(day: first.day, isWholeWeek: false,
                                    phrase: String(text[every.range]).trimmingCharacters(in: .whitespaces) + " " + date.found.phrase,
                                    titleWithoutDate: date.title, repeats: every.repeats, repeatWeek: every.number,
                                    repeatDay: every.repeats == .everyMonths ? first.dayOfMonth : nil)
            }
            let first: DayKey
            if every.repeats == .everyDays {
                first = every.weekday.map(nextOn).map { $0 == today ? $0.adding(days: 7) : $0 } ?? today.adding(days: every.number)
            } else {
                first = DateRepeat.everyMonths.next(after: today, day: today.day, week: every.number)
            }
            return RelativeDate(day: first, isWholeWeek: false, phrase: String(text[every.range]).trimmingCharacters(in: .whitespaces),
                                titleWithoutDate: title, repeats: every.repeats, repeatWeek: every.number,
                                repeatDay: every.repeats == .everyMonths ? today.day : nil)
        }
        // Every month, no day said: "cut hair monthly", "water the plants every month", "once a
        // month", from today (the user, 2026-12-09: "'cut hair monthly' should repeat every
        // month"; it was left to the model, which made it weekly). Not with a date or a day of
        // the month (`TypedDate`'s: "rent on the 1st of every month"), an amount ("Run 100 km
        // every month" isn't due today), "monthly" before what it describes ("the monthly
        // report"), a name ("Fruit of the Month") or a plan ended ("cancel my monthly …").
        let monthly = #"(?:\b(?:every|each)\s+month(?![a-z'’])|\bonce\s+(?:a|per|every|each)\s+month(?![a-z'’])|\bmonthly\s*[.!]?\s*$)"#
        if text.rangeOfCharacter(from: .decimalDigits) == nil,
           text.range(of: #"\b(cancel\w*|unsubscribe|trials?)\b"#, options: [.regularExpression, .caseInsensitive]) == nil,
           TypedDate.withRepeat(TypedDate.find(in: text, earliest: today, today: today, calendar: calendar),
                                in: text, earliest: today, today: today) == nil,
           let regex = try? NSRegularExpression(pattern: monthly, options: [.caseInsensitive]),
           let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(match.range, in: text) {
            let title = (String(text[..<range.lowerBound]) + " " + String(text[range.upperBound...]))
                .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
                .trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "-–—,:")))
            guard !title.isEmpty else { return nil }
            // A month on (the user, 2026-12-10: "cut hair monthly" was due today, so 1 Week Before
            // left it in this week), on today's day of the month.
            return RelativeDate(day: DateRepeat.monthly.next(after: today, day: today.day), isWholeWeek: false,
                                phrase: String(text[range]).trimmingCharacters(in: .whitespaces),
                                titleWithoutDate: title, repeats: .monthly, repeatDay: today.day)
        }
        // Longer phrases first: "week after next" before "next week".
        let rules: [(pattern: String, date: ([String]) -> (DayKey, Bool)?)] = [
            // "2 weeks from friday", "3 days after monday": that many on from the weekday's next
            // one (today's own). The weekday alone was read, and the rest kept in the name:
            // "Invoice acme 2 weeks from" on Dec 4 (Amara, the logic test of 2026-12-13).
            (count + #"\s*(days?|weeks?|wks?)\s+(?:from|after)\s+(?:this\s+|next\s+)?"# + day + partOfDay, { g in
                guard let n = counts[g[1].trimmingCharacters(in: .whitespaces)] ?? Int(g[1].trimmingCharacters(in: .whitespaces)),
                      n > 0, n <= 52, let weekday = weekdays[g[3]] else { return nil }
                var from = nextOn(weekday)
                if g[0].range(of: #"\bnext\s"#, options: .regularExpression) != nil, from < thisWeek.adding(days: 7) {
                    from = onDay(weekday, inWeekStarting: thisWeek.adding(days: 7))
                }
                return (from.adding(days: g[2].hasPrefix("d") ? n : 7 * n), false)
            }),
            // "Test 5 in two weeks" was a goal of 5 (the user, 2026-11-23).
            (#"(?:in|within)\s+"# + count + #"\s*(days?|weeks?|wks?|months?|fortnight)(?:['’]?\s+time)?"#, { g in
                guard let n = counts[g[1].trimmingCharacters(in: .whitespaces)] ?? Int(g[1].trimmingCharacters(in: .whitespaces)),
                      n > 0, n <= 52 else { return nil }
                let unit = g[2]
                if unit.hasPrefix("day") { return (today.adding(days: n), false) }
                if unit.hasPrefix("w") { return (today.adding(days: 7 * n), false) }
                if unit == "fortnight" { return (today.adding(days: 14 * n), false) }
                let months = today.month - 1 + n
                return (DateRepeat.clamped(year: today.year + months / 12, month: months % 12 + 1, day: today.day), false)
            }),
            (#"week\s+after\s+next"#, { _ in (thisWeek.adding(days: 20), true) }),
            (day + #"\s+after\s+next"#, { g in weekdays[g[1]].map { (onDay($0, inWeekStarting: thisWeek.adding(days: 14)), false) } }),
            (#"next\s+week"#, { _ in (thisWeek.adding(days: 13), true) }),
            (#"next\s+"# + day + partOfDay, { g in weekdays[g[1]].map { (onDay($0, inWeekStarting: thisWeek.adding(days: 7)), false) } }),
            (#"(first|second|third|fourth|fifth|last|1st|2nd|3rd|4th|5th)\s+"# + day + #"\s+(?:of|in)\s+"# + month, { g in
                guard let nth = ordinals[g[1]], let weekday = weekdays[g[2]], let month = months[String(g[3].prefix(3))] else { return nil }
                for year in [today.year, today.year + 1] {
                    if let date = weekdayOfMonth(nth, weekday: weekday, month: month, year: year, calendar: calendar), date >= today {
                        return (date, false)
                    }
                }
                return nil
            }),
            // A deadline: "due Friday", "by Thursday", "before Sunday night" is the next such day
            // from today (today's own), carrying over until then like "due next Fri" (the user,
            // 2026-11-23: a tester's "Grant report due Friday" was One-Time, then left behind).
            (#"(?:by|due|before|until|till)\s+(?:this\s+)?"# + day + partOfDay, { g in
                weekdays[g[1]].map { (nextOn($0), false) }
            }),
        ]
        for rule in rules {
            guard let regex = try? NSRegularExpression(pattern: lead + rule.pattern + end, options: [.caseInsensitive]),
                  let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
                  let range = Range(match.range, in: text) else { continue }
            let groups = (0..<match.numberOfRanges).map { index in
                Range(match.range(at: index), in: text).map { String(text[$0]).lowercased() } ?? ""
            }
            guard let (date, isWeek) = rule.date(groups) else { continue }
            let title = (String(text[..<range.lowerBound]) + " " + String(text[range.upperBound...]))
                .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
                .trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "-–—,:")))
            guard !title.isEmpty else { return nil }
            return RelativeDate(day: date, isWholeWeek: isWeek, phrase: String(text[range]).trimmingCharacters(in: .whitespaces),
                                titleWithoutDate: title)
        }
        return nil
    }

    // MARK: Every month on a weekday, or in a week of the month

    /// A weekday's or a week's place in the month: first to fourth, 1st to 4th, or the last.
    /// Not the fifth: not every month has one.
    private static let place = "(first|second|third|fourth|last|1st|2nd|3rd|4th)"
    /// "of every month", "of each month", "of the month", "monthly", "every month", "each month".
    private static let eachMonth = #"(?:of\s+(?:every|each|the)\s+month|monthly|(?:every|each)\s+month)"#

    /// "first saturday of every month", "every 2nd thursday of the month", "2nd thursday
    /// monthly", "monthly on the last friday", or "every first / third / fourth / last
    /// saturday" with no month words (only a month has a first Saturday; "every 2nd friday" is
    /// every two weeks): its next date from today (today's own), repeating Every Month on its
    /// weekday (`.monthlyWeekday`, `repeatWeek`). Not two a month ("every first and third
    /// monday", "every first friday and third friday of the month": `isTwoAMonth`), nor a bare
    /// "on the first thursday".
    private static func weekdayOfTheMonth(in text: String, today: DayKey, calendar: Calendar) -> RelativeDate? {
        if let two = twoAMonth(in: text, today: today, calendar: calendar) { return two }
        let patterns = [
            #"(?:every\s+)?"# + place + #"\s+"# + day + partOfDay + #"\s+"# + eachMonth,
            #"(?:monthly|(?:every|each)\s+month)\s+on\s+(?:the\s+)?"# + place + #"\s+"# + day + partOfDay,
            #"every\s+(first|third|fourth|last|1st|3rd|4th)\s+"# + day + partOfDay + #"(?!\s+(?:of|in)\s+"# + month + ")",
        ]
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: lead + pattern + end, options: [.caseInsensitive]),
                  let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
                  let range = Range(match.range, in: text),
                  let placeRange = Range(match.range(at: 1), in: text), let dayRange = Range(match.range(at: 2), in: text),
                  let nth = ordinals[text[placeRange].lowercased()],
                  let weekday = weekdays[text[dayRange].lowercased()] else { continue }
            // Two a month ("every first and third monday", "the 1st & 3rd saturday"): no one repeat.
            if isTwoAMonth(text, around: range) { return nil }
            // 1st to 4th and the last are in every month: this one's or the next.
            for ahead in 0..<3 {
                let months = today.month - 1 + ahead
                guard let date = weekdayOfMonth(nth, weekday: weekday, month: months % 12 + 1, year: today.year + months / 12,
                                                calendar: calendar), date >= today else { continue }
                return RelativeDate(day: date, isWholeWeek: false, phrase: String(text[range]).trimmingCharacters(in: .whitespaces),
                                    titleWithoutDate: words(text, without: range), repeats: .monthlyWeekday, repeatWeek: nth,
                                    weekday: weekday)
            }
            return nil
        }
        return nil
    }

    /// Two places a month on one weekday, "scouts on the 2nd and 4th monday", "every first and
    /// third tuesday of the month", "1st friday & 3rd friday monthly": one task repeating on both
    /// (`.monthlyWeekday`, both places in `repeatWeek`, `DateRepeat.places`), dated the sooner
    /// of the two from today (the user, 2026-12-11: it was dated "the 2nd", Jan 2, with "4th
    /// Monday" made a list item). Two places joined by "and" before a weekday can only be places
    /// in a month, so no month words are needed. Two weekdays ("1st monday and 3rd friday") are
    /// no one repeat: nil, and `isTwoAMonth` keeps the one-place rules away too.
    private static func twoAMonth(in text: String, today: DayKey, calendar: Calendar) -> RelativeDate? {
        let pattern = lead + #"(?:every\s+)?"# + place + #"(?:\s+"# + day + #"s?)?\s*(?:,|\band\b|&|\+)\s*(?:the\s+)?"#
            + place + #"\s+"# + day + #"s?"# + partOfDay + #"(?:\s+"# + eachMonth + ")?" + end
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range, in: text),
              let first = Range(match.range(at: 1), in: text).flatMap({ ordinals[text[$0].lowercased()] }),
              let second = Range(match.range(at: 3), in: text).flatMap({ ordinals[text[$0].lowercased()] }),
              let weekday = Range(match.range(at: 4), in: text).flatMap({ weekdays[text[$0].lowercased()] }) else { return nil }
        let firstDay = Range(match.range(at: 2), in: text).flatMap { weekdays[text[$0].lowercased()] }
        guard firstDay == nil || firstDay == weekday, let week = DateRepeat.twoAMonth(first, second) else { return nil }
        let dates = (0..<3).flatMap { ahead -> [DayKey] in
            let months = today.month - 1 + ahead
            return [first, second].compactMap {
                weekdayOfMonth($0, weekday: weekday, month: months % 12 + 1, year: today.year + months / 12, calendar: calendar)
            }
        }
        guard let date = dates.filter({ $0 >= today }).min() else { return nil }
        return RelativeDate(day: date, isWholeWeek: false, phrase: String(text[range]).trimmingCharacters(in: .whitespaces),
                            titleWithoutDate: words(text, without: range), repeats: .monthlyWeekday, repeatWeek: week,
                            weekday: weekday)
    }

    /// Two a month: another place in the month beside the one matched at `range`, anywhere in
    /// its clause (up to a sentence's end or a new line), so no one weekday repeat. Before it, a
    /// place with a weekday, or a place and "and", "&", "or", "," or "+" either way round
    /// ("every first and third monday", "every first friday and third friday of the month",
    /// "1st thursday and 3rd thursday monthly"); after it, a place with a weekday ("every 1st
    /// monday and 3rd monday"). The final review, 2026-12-10: the first of these was saved as
    /// the 3rd Friday, the check looking only just before the match.
    private static func isTwoAMonth(_ text: String, around range: Range<String.Index>) -> Bool {
        let boundary = try? NSRegularExpression(pattern: #"[.;!?](?=\s|$)|\n"#)
        let start = boundary?.matches(in: text, range: NSRange(text.startIndex..<range.lowerBound, in: text)).last
            .flatMap { Range($0.range, in: text)?.upperBound } ?? text.startIndex
        let end = boundary?.firstMatch(in: text, range: NSRange(range.upperBound..<text.endIndex, in: text))
            .flatMap { Range($0.range, in: text)?.lowerBound } ?? text.endIndex
        let before = String(text[start..<range.lowerBound]), after = String(text[range.upperBound..<end])
        let placeWord = #"\b"# + place + #"\b"#
        let connector = #"(?:,|\band\b|&|\bor\b|\+)"#
        let placeAndDay = placeWord + #"\s+"# + day + #"\b"#
        func holds(_ words: String, _ pattern: String) -> Bool {
            words.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
        }
        return holds(before, placeAndDay) || holds(before, placeWord + #"\s*"# + connector)
            || holds(before, connector + #"\s*(?:the\s+)?"# + placeWord) || holds(after, placeAndDay)
    }

    /// "first week of the month", "last week of every month", "the first week monthly": Every
    /// Month by date (`.monthly`) at the end of the week named, the 7th, 14th, 21st or 28th, or
    /// the month's last day for the last week (`repeatDay` 31); the 1st for a bill said with
    /// "first week" (the user: rent "should assume that 'rent' is due on the 1st"). A day of the
    /// month in the words wins ("pay rent on the 5th first week of the month"). Its next date
    /// from today.
    private static func weekOfTheMonth(in text: String, today: DayKey) -> RelativeDate? {
        let pattern = lead + #"(?:(?:in|during)\s+(?:the\s+)?|every\s+)?"# + place + #"\s+week\s+"# + eachMonth + end
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range, in: text), let placeRange = Range(match.range(at: 1), in: text),
              let nth = ordinals[text[placeRange].lowercased()] else { return nil }
        var title = words(text, without: range)
        let number: Int
        var repeatDay: Int? = nil
        // "on the 5th", "by the 20th", or "the 5th" ending the rest (as `TypedDate`'s day of the month).
        let named = #"(?i)(?:\b(?:on|by|before|until|till|due)\s+(?:the\s+)?|\bthe\s+(?=\d{1,2}(?:st|nd|rd|th)\s*$))([1-9]|[12]\d|3[01])(?:st|nd|rd|th)\b"#
        if let dayRegex = try? NSRegularExpression(pattern: named),
           let found = dayRegex.firstMatch(in: title, range: NSRange(title.startIndex..., in: title)),
           let foundRange = Range(found.range, in: title),
           let day = Range(found.range(at: 1), in: title).flatMap({ Int(title[$0]) }) {
            number = day
            repeatDay = day
            title = words(title, without: foundRange)
        } else if nth == -1 {
            number = 31
            repeatDay = 31
        } else if nth == 1, TypedDate.isBill(text) {
            number = 1
        } else {
            number = 7 * nth
        }
        var date = DateRepeat.clamped(year: today.year, month: today.month, day: number)
        if date < today { date = DateRepeat.monthly.next(after: date, day: number, onOrAfter: today) }
        return RelativeDate(day: date, isWholeWeek: false, phrase: String(text[range]).trimmingCharacters(in: .whitespaces),
                            titleWithoutDate: title, repeats: .monthly, repeatDay: repeatDay)
    }

    /// The words without `range`, spaces tidied: the name a date's words leave. A comma after
    /// them goes with the word before ("Refill prescription , last refill" was a name).
    private static func words(_ text: String, without range: Range<String.Index>) -> String {
        (String(text[..<range.lowerBound]) + " " + String(text[range.upperBound...]))
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: #" ([,;])"#, with: "$1", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "-–—,:")))
    }

    /// The `nth` (1 to 5, or -1 for the last) `weekday` of a month; nil where there's no fifth.
    static func weekdayOfMonth(_ nth: Int, weekday: Int, month: Int, year: Int, calendar: Calendar) -> DayKey? {
        let first = DayKey(year: year, month: month, day: 1)
        guard let days = calendar.range(of: .day, in: .month, for: first.date(in: calendar))?.count else { return nil }
        if nth < 0 {
            let last = DayKey(year: year, month: month, day: days)
            let lastWeekday = calendar.component(.weekday, from: last.date(in: calendar))
            return last.adding(days: -((lastWeekday - weekday + 7) % 7))
        }
        let firstWeekday = calendar.component(.weekday, from: first.date(in: calendar))
        let date = 1 + (weekday - firstWeekday + 7) % 7 + 7 * (nth - 1)
        return date <= days ? DayKey(year: year, month: month, day: date) : nil
    }
}
