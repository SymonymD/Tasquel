import SwiftUI

// MARK: - Week Day Strip

/// The viewed week's seven days, as pills under its title, so it's clear where today
/// falls: each shows its date, days gone by are blue, today is green (like Save Goal) with
/// its date's ending ("7th"), days to come are plain. In a past week every day is green; in a future week none is. The
/// whole strip is one button (1.2 step 5, the user's direction, 2026-11-15): it drops the
/// week's drop-down (`WeekPanel`) down from under it, and puts it away again; a chevron in a
/// circle after the pills says so, turning up while it's open. Its text size is capped where
/// it's placed, and lower where the row wouldn't fit (`fitted`).
struct WeekDayStrip: View {
    let weekStart: DayKey
    let today: DayKey
    /// Today, for VoiceOver.
    let todayDate: Date
    let theme: AppearanceMode
    let rc: RetroColor
    var firstWeekday = 2
    /// The drop-down is open.
    var isOpen = false
    /// Opens (or closes) the week's drop-down.
    var onOpen: (() -> Void)? = nil

    @Environment(\.colorScheme) private var colorScheme

    private var days: [DayKey] { (0..<7).map { weekStart.adding(days: $0) } }

    var body: some View {
        if let onOpen {
            Button(action: onOpen) {
                // 44pt tall (the pills are small) without changing the layout, inside the
                // label: a plain button takes taps only there (`touchTarget`).
                fitted(showsChevron: true)
                    .contentShape(Rectangle())
                    .background { Color.clear.frame(height: 44).contentShape(Rectangle()) }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(accessibilityText)
            .accessibilityValue(isOpen ? "Open" : "")
            .accessibilityHint(isOpen ? "Closes the week's tasks" : "Shows this week's dates, goals and tasks to do")
            .accessibilityIdentifier("Week days")
        } else {
            fitted(showsChevron: false)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(accessibilityText)
                .accessibilityIdentifier("Week days")
        }
    }

    /// At the largest text size it fits at: the pills grew 20% (the user, 2026-11-23), and
    /// at the largest sizes the row was wider than a 375pt phone. (Each its own `Row`, whose
    /// `@ScaledMetric` sizes read the size it's given.)
    private func fitted(showsChevron: Bool) -> some View {
        ViewThatFits(in: .horizontal) {
            row(showsChevron).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            row(showsChevron).dynamicTypeSize(...DynamicTypeSize.xLarge)
            row(showsChevron).dynamicTypeSize(...DynamicTypeSize.large)
            row(showsChevron).dynamicTypeSize(...DynamicTypeSize.small)
        }
    }

    private func row(_ showsChevron: Bool) -> some View {
        Row(days: days, today: today, theme: theme, rc: rc, firstWeekday: firstWeekday,
            isOpen: isOpen, showsChevron: showsChevron, isDark: colorScheme == .dark)
    }

    /// The pills, and the chevron in its circle after them.
    private struct Row: View {
        let days: [DayKey]
        let today: DayKey
        let theme: AppearanceMode
        let rc: RetroColor
        let firstWeekday: Int
        let isOpen: Bool
        let showsChevron: Bool
        let isDark: Bool

        /// About half the size the days first had (26pt-tall boxes), then 5% larger, then 20%
        /// (the user, 2026-11-23).
        @ScaledMetric(relativeTo: .caption2) private var height: CGFloat = 16.38
        @ScaledMetric(relativeTo: .caption2) private var width: CGFloat = 28.98
        /// The other days' dates, a little smaller than today's: at today's size they were too
        /// big for the pills (the user, 2026-11-15).
        @ScaledMetric(relativeTo: .caption2) private var dateSize: CGFloat = 10.8
        /// Today's date (`.caption2`'s 11pt, 20% larger).
        @ScaledMetric(relativeTo: .caption2) private var todaySize: CGFloat = 13.2
        /// The chevron's circle, a little taller than a pill.
        @ScaledMetric(relativeTo: .caption2) private var circle: CGFloat = 19

        private var retro: Bool { Theme.isRetro(theme) }

        var body: some View {
            // The chevron after the pills, and as much room before them, so they stay
            // centered under the title.
            HStack(spacing: 7) {
                if showsChevron { Color.clear.frame(width: circle, height: 1) }
                HStack(spacing: 8) {
                    ForEach(Array(days.enumerated()), id: \.element) { index, day in
                        pill(day, weekday: Weekday.ordered(firstWeekday: firstWeekday)[index])
                    }
                }
                if showsChevron { chevron }
            }
            .fixedSize()
        }

        /// Wasn't as obvious as it should be (the user, 2026-11-23): 20% larger with the pills,
        /// in a circle (a square in Retro, as its pills), white on the dark looks; on light
        /// ones white wouldn't show, so the text's color there.
        private var chevron: some View {
            let color = retro ? Theme.textPrimary(theme, rc: rc) : isDark ? Color.white : Theme.textPrimary(theme, rc: rc)
            return Image(systemName: "chevron.down")
                .font(.system(size: dateSize, weight: .bold))
                .foregroundStyle(color)
                .rotationEffect(.degrees(isOpen ? 180 : 0))
                .animation(.snappy(duration: 0.25), value: isOpen)
                .frame(width: circle, height: circle)
                .overlay {
                    if retro {
                        RoundedRectangle(cornerRadius: 2).stroke(color, lineWidth: 1.5)
                    } else {
                        Circle().stroke(color, lineWidth: 1.5)
                    }
                }
                .accessibilityHidden(true)
        }

        private func pill(_ day: DayKey, weekday: Int) -> some View {
            let shape = retro ? AnyShape(RoundedRectangle(cornerRadius: 2)) : AnyShape(Capsule())
            let isToday = day == today
            let isPast = day < today
            let accent = Theme.accent(theme, rc: rc)
            // Today is green (Save Goal's, or the season's), days gone by blue, a soft fill inside a
            // full-color border (the user, 2026-11-15: swapped; two testers read green past days
            // as "done").
            let todayGreen = Theme.dotComplete(theme, rc: rc)
            // In Seasonal a past day's whole pill takes the season's past-day color: its accent is
            // green in Spring, which made past days read as done again (the 2026-11-15 review).
            let pastColor = Theme.isSeasonal(theme) ? Theme.pastDayDate(theme, rc: rc) : accent
            return Group {
                if isToday {
                    // As wide as its date needs ("22nd").
                    Text(WeekDayStrip.ordinal(day.day))
                        .font(.system(size: todaySize, weight: .bold, design: retro ? .monospaced : .default))
                        .foregroundStyle(Theme.expirySetText(theme, rc: rc))
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, 8.4)
                        .padding(.vertical, 1.2)
                        .frame(minWidth: width, minHeight: height)
                        .fixedSize()
                } else {
                    // Its date, so each day can be told apart at a glance (the user, 2026-11-15);
                    // only today's has its ending ("15th"). Days gone by in blue, days to come gray.
                    Text(verbatim: "\(day.day)")
                        .font(.system(size: dateSize, weight: .semibold, design: retro ? .monospaced : .default))
                        .monospacedDigit()
                        .foregroundStyle(isPast ? Theme.pastDayDate(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.2)
                        .frame(minWidth: width, minHeight: height)
                        .fixedSize()
                }
            }
            .background {
                shape.fill(isPast ? pastColor.opacity(0.14) : Color.clear)
                shape.stroke(isToday ? todayGreen : isPast ? pastColor : Theme.textTertiary(theme, rc: rc).opacity(0.8),
                             lineWidth: isToday ? 1.5 : 1)
            }
        }
    }

    /// "7th", "2nd", "22nd" in English; each language's own form elsewhere ("7.").
    static func ordinal(_ number: Int, locale: Locale = .current) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .ordinal
        return formatter.string(from: number as NSNumber) ?? "\(number)"
    }

    /// Today's full date in this week, or whether the week is over or still to come.
    private var accessibilityText: String {
        if let index = days.firstIndex(of: today) {
            return "Today, \(todayDate.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(.gregorian))), day \(index + 1) of 7"
        }
        return today < weekStart ? "This week hasn't started" : "This week is over"
    }
}
