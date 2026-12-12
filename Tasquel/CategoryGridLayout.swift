import SwiftUI

// MARK: - Category Grid Layout

/// Card grid (two columns on iPhone, four on iPad) where expanded cards take a full-width row,
/// or on iPad two columns (`halfWidthOpen`, `middleFrames`).
///
/// Every card is a direct subview, so each keeps a stable identity and SwiftUI
/// animates its position and size when cards expand, collapse, or reflow.
/// Mark full-width subviews with `.categoryGridFullWidth(true)`.
struct CategoryGridLayout: Layout {
    var spacing: CGFloat = 8
    var columns = 2
    /// An open card takes half the width (two of four columns, iPad), and the closed cards
    /// fill in beside it (the user, 2026-11-15; `middleFrames` since 2026-12-10).
    var halfWidthOpen = false
    /// Each open card's first column, by card name, shared by every week's page: a page built
    /// again (two weeks away and back) or cards reopened after Edit start with an empty cache,
    /// and placed afresh, open cards swapped sides (the 2026-11-15 review). Owned by
    /// ContentView, which forgets a card's column when it's closed and all of them when the
    /// columns change. (Named for the lanes it held until 2026-12-10.)
    var laneMemory: CategoryLaneMemory? = nil

    /// Groups subview indices into rows of up to `columns`. A full-width item gets its
    /// own row; a partly filled row ends early if a full-width item follows.
    nonisolated static func rows(fullWidth: [Bool], columns: Int = 2) -> [[Int]] {
        var rows: [[Int]] = []
        var pending: [Int] = []
        for (index, isFull) in fullWidth.enumerated() {
            if isFull {
                if !pending.isEmpty { rows.append(pending); pending = [] }
                rows.append([index])
            } else {
                pending.append(index)
                if pending.count == max(columns, 1) { rows.append(pending); pending = [] }
            }
        }
        if !pending.isEmpty { rows.append(pending) }
        return rows
    }

    private func columnWidth(in width: CGFloat) -> CGFloat {
        (width - spacing * CGFloat(columns - 1)) / CGFloat(columns)
    }

    /// Row grouping and heights for one width, so a layout pass measures each card once.
    struct Cache {
        var width: CGFloat?
        var rows: [[Int]] = []
        var heights: [CGFloat] = []
        var frames: [CGRect] = []
        var total: CGFloat = 0
        /// Each open card's first column (0…2) on the last pass, by card: kept from pass to
        /// pass, so an open card stays where it opened (`halfWidthOpen`, `middleFrames`).
        var lanes: [UUID: Int] = [:]
        /// Each card's frame on the last pass, by card, for the column a card opening sat in
        /// (`middleFrames`).
        var lastFrames: [UUID: CGRect] = [:]
    }

    func makeCache(subviews: Subviews) -> Cache { Cache() }

    /// Measured again; the lanes carry on while open cards take half the width.
    func updateCache(_ cache: inout Cache, subviews: Subviews) {
        cache = Cache(lanes: halfWidthOpen ? cache.lanes : [:], lastFrames: halfWidthOpen ? cache.lastFrames : [:])
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        if halfWidthOpen {
            frames(subviews: subviews, width: width, cache: &cache)
            return CGSize(width: width, height: cache.total)
        }
        measure(subviews: subviews, width: width, cache: &cache)
        let total = cache.heights.reduce(0, +) + spacing * CGFloat(max(cache.heights.count - 1, 0))
        return CGSize(width: width, height: total)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        if halfWidthOpen {
            frames(subviews: subviews, width: bounds.width, cache: &cache)
            for (index, frame) in cache.frames.enumerated() {
                subviews[index].place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), anchor: .topLeading,
                                      proposal: ProposedViewSize(width: frame.width, height: frame.height))
            }
            return
        }
        measure(subviews: subviews, width: bounds.width, cache: &cache)
        let rows = cache.rows
        let heights = cache.heights
        let columnWidth = columnWidth(in: bounds.width)
        var y = bounds.minY
        for (row, height) in zip(rows, heights) {
            for (column, index) in row.enumerated() {
                let isFull = subviews[index][CategoryGridFullWidthKey.self]
                let width = isFull ? bounds.width : columnWidth
                subviews[index].place(
                    at: CGPoint(x: bounds.minX + CGFloat(column) * (columnWidth + spacing), y: y),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(width: width, height: height)
                )
            }
            y += height + spacing
        }
    }

    /// No alignment guides come out of the grid. Left to the default, which merges the guides
    /// of every card, the scroll view's sizing measured every card (and every task row in it)
    /// again on each frame of a card opening or closing (2026-11-12).
    func explicitAlignment(of guide: HorizontalAlignment, in bounds: CGRect, proposal: ProposedViewSize,
                           subviews: Subviews, cache: inout Cache) -> CGFloat? { nil }
    func explicitAlignment(of guide: VerticalAlignment, in bounds: CGRect, proposal: ProposedViewSize,
                           subviews: Subviews, cache: inout Cache) -> CGFloat? { nil }

    /// Cards in the same row share the taller card's height.
    private func measure(subviews: Subviews, width: CGFloat, cache: inout Cache) {
        guard cache.width != width else { return }
        let rows = Self.rows(fullWidth: subviews.map { $0[CategoryGridFullWidthKey.self] }, columns: columns)
        let columnWidth = columnWidth(in: width)
        cache.width = width
        cache.rows = rows
        cache.heights = rows.map { row in
            row.map { index in
                let isFull = subviews[index][CategoryGridFullWidthKey.self]
                return subviews[index].sizeThatFits(
                    ProposedViewSize(width: isFull ? width : columnWidth, height: nil)
                ).height
            }.max() ?? 0
        }
    }
}

extension CategoryGridLayout {
    /// Every card's frame with open cards two columns wide, from the subviews (see `middleFrames`).
    fileprivate func frames(subviews: Subviews, width: CGFloat, cache: inout Cache) {
        guard cache.width != width || cache.frames.count != subviews.count else { return }
        // A pass at no width (SwiftUI measuring) decides nothing: at width 0 every card "sat" in
        // the last column, and a card opening took columns 3–4 (2026-12-10).
        let measuring = columnWidth(in: width) <= 1
        var starts = cache.lanes, last = cache.lastFrames
        let laid = middleFrames(open: subviews.map { $0[CategoryGridFullWidthKey.self] },
                                cards: subviews.map { $0[CategoryGridCardKey.self] },
                                names: subviews.map { $0[CategoryGridCardNameKey.self] }, memory: measuring ? nil : laneMemory,
                                width: width, starts: &starts, last: &last) { index, width in
            subviews[index].sizeThatFits(ProposedViewSize(width: width, height: nil)).height
        }
        if !measuring { cache.lanes = starts; cache.lastFrames = last }
        cache.width = width
        cache.frames = laid.frames
        cache.total = laid.total
    }
}

extension CategoryGridLayout {
    /// The user's four-column logic from the website's "Tasquel-ify" page (tried 2026-12-10,
    /// kept 2026-12-11; it replaced two lanes, the left one two columns wide, that a card opened
    /// into, the shorter first):
    /// an open card is two columns wide and grows from the column it sat in toward the middle
    /// (the first into 1–2, the second or third into 2–3, the fourth into 3–4), unless an open
    /// card beside it already has that column: then a middle card takes its other side, and an
    /// edge card moves a middle one over to the other half. An open card comes first among the
    /// closed cards of its row of four, and the closed cards fill in beside the open ones
    /// (dense: each at the highest free place, then the leftmost), one height for all while a
    /// card is open. With none open, the usual rows. `starts` (by card) and `memory` (by name)
    /// keep an open card's first column while it's open; `last` is each card's last frame.
    func middleFrames(open: [Bool], cards: [UUID?], names: [String?], memory: CategoryLaneMemory?,
                      width: CGFloat, starts remembered: inout [UUID: Int], last: inout [UUID: CGRect],
                      height: (Int, CGFloat) -> CGFloat) -> (frames: [CGRect], total: CGFloat) {
        let count = open.count
        let column = columnWidth(in: width)
        let step = column + spacing
        let wide = column * 2 + spacing
        var frames = Array(repeating: CGRect.zero, count: count)
        let name = { (index: Int) in names.indices.contains(index) ? names[index] : nil }
        func remember() {
            last = [:]
            for (index, frame) in frames.enumerated() { if let card = cards[index] { last[card] = frame } }
        }
        guard count > 0 else { remembered = [:]; last = [:]; return (frames, 0) }
        // No card open: the usual rows.
        guard open.contains(true) else {
            var y: CGFloat = 0
            for first in stride(from: 0, to: count, by: columns) {
                let row = Array(first..<min(first + columns, count))
                let h = row.map { height($0, column) }.max() ?? 0
                for (k, index) in row.enumerated() { frames[index] = CGRect(x: CGFloat(k) * step, y: y, width: column, height: h) }
                y += h + spacing
            }
            remembered = [:]
            remember()
            return (frames, max(y - spacing, 0))
        }
        // Each open card's first column (0, 1 or 2).
        let lastStart = columns - 2
        var start: [Int: Int] = [:]
        var opening: [Int] = []
        // The shared memory first: every week's page lays out the same cards, and a page beside
        // this one (off screen) kept its own lanes and wrote them back over this page's choice
        // (2026-12-10: Fitness went back under Work).
        for index in 0..<count where open[index] {
            if let key = name(index), let kept = memory?.lanes[key], (0...lastStart).contains(kept) { start[index] = kept }
            else if let card = cards[index], let kept = remembered[card], (0...lastStart).contains(kept) { start[index] = kept }
            else { opening.append(index) }
        }
        let startBefore = start
        // Heights, measured once: every trial below packs with them.
        let closedHeight = (0..<count).filter { !open[$0] }.map { height($0, column) }.max() ?? 0
        var openHeight: [Int: CGFloat] = [:]
        for index in 0..<count where open[index] { openHeight[index] = height(index, wide) }
        // An open card first among the closed cards of its row of four.
        var order: [Int] = []
        var row: [Int] = []
        for index in 0..<count {
            if open[index] { order.append(index) } else {
                row.append(index)
                if row.count == columns { order += row; row = [] }
            }
        }
        order += row
        // Open cards already open go before one opening, in the order they were last laid out
        // (top, then left), each in an open card's place: an opening card that came first on
        // screen took the top and pushed open cards down (2026-12-10: Errands across the
        // middle, Study and Work under it).
        let openSlots = order.indices.filter { open[order[$0]] }
        let isOpening = Set(opening)
        let byLastPlace = openSlots.map { order[$0] }.sorted { a, b in
            if isOpening.contains(a) != isOpening.contains(b) { return !isOpening.contains(a) }
            if let ca = cards[a], let cb = cards[b], let ra = last[ca], let rb = last[cb] {
                if abs(ra.minY - rb.minY) > 0.5 { return ra.minY < rb.minY }
                if abs(ra.minX - rb.minX) > 0.5 { return ra.minX < rb.minX }
            }
            return a < b
        }
        for (slot, index) in zip(openSlots, byLastPlace) { order[slot] = index }
        // Dense: each card at the highest free place, then the leftmost.
        func pack(_ start: [Int: Int]) -> [CGRect] {
            var frames = Array(repeating: CGRect.zero, count: count)
            var placed: [CGRect] = []
            var tops: [CGFloat] = [0]
            func fits(_ r: CGRect) -> Bool {
                let room = r.insetBy(dx: -spacing + 0.5, dy: -spacing + 0.5)
                return !placed.contains { $0.intersects(room) }
            }
            for index in order {
                let isOpen = open[index]
                let h = isOpen ? openHeight[index] ?? 0 : closedHeight
                let w = isOpen ? wide : column
                let firsts = isOpen ? [start[index] ?? 0] : Array(0..<columns)
                search: for y in tops.sorted() {
                    for first in firsts {
                        let r = CGRect(x: CGFloat(first) * step, y: y, width: w, height: h)
                        if fits(r) {
                            frames[index] = r
                            placed.append(r)
                            tops.append(r.maxY + spacing)
                            break search
                        }
                    }
                }
            }
            return frames
        }
        // Where an opening card goes. Its own place first: a middle card across columns 2–3,
        // an edge card its edge's half (the website's rule). But of the places it could open,
        // and with one open card in the way moved to the far half (never moving an open card lower),
        // it takes the one that puts its top highest; a tie keeps the card in the way where it
        // is, then its own place (the user, 2026-12-10: Fitness opened in 2–3 under a long
        // Work card, while 3–4 beside Work was free).
        var halves = 0
        var deciding: [(index: Int, sat: Int)] = []
        for index in opening {
            // Not on screen before (a page built again, or the columns changed): halves in turn.
            guard let card = cards[index], let was = last[card] else {
                start[index] = halves % 2 == 0 ? 0 : lastStart
                halves += 1
                continue
            }
            let sat = max(0, min(columns - 1, Int((was.minX / step).rounded())))
            start[index] = sat == 0 ? 0 : sat == columns - 1 ? lastStart : 1
            deciding.append((index, sat))
        }
        for (index, sat) in deciding {
            let want = sat == 0 ? 0 : sat == columns - 1 ? lastStart : 1
            let other: Int? = sat == 1 ? 0 : sat == 2 ? lastStart : nil
            var preference = [want] + (other.map { [$0] } ?? [])
            preference += (0...lastStart).filter { !preference.contains($0) }
            var best: (start: [Int: Int], top: CGFloat, moved: Bool)?
            for first in preference {
                var plain = start
                plain[index] = first
                let plainFrames = pack(plain)
                var trials: [(start: [Int: Int], frames: [CGRect], moved: Bool)] = [(plain, plainFrames, false)]
                let inWay = start.keys.filter { j in
                    j != index && (start[j].map { $0 < first + 2 && first < $0 + 2 } ?? false)
                }
                if inWay.count == 1, first != 1 {
                    var moved = plain
                    moved[inWay[0]] = first == 0 ? lastStart : 0
                    let movedFrames = pack(moved)
                    // No open card lower than it was, the one moved aside included.
                    let staysUp = start.keys.allSatisfy { j in
                        j == index || (cards[j].flatMap { last[$0] }.map { movedFrames[j].minY <= $0.minY + 0.5 } ?? true)
                    }
                    if staysUp {
                        trials.append((moved, movedFrames, true))
                    }
                }
                for trial in trials {
                    let top = trial.frames[index].minY
                    guard let current = best else { best = (trial.start, top, trial.moved); continue }
                    if top < current.top - 0.5 || (abs(top - current.top) <= 0.5 && current.moved && !trial.moved) {
                        best = (trial.start, top, trial.moved)
                    }
                }
            }
            if let best { start = best.start }
        }
        frames = pack(start)
        let placed = frames
        var kept: [UUID: Int] = [:]
        for (index, first) in start {
            if let card = cards[index] { kept[card] = first }
            // Only what this pass decided or moved: pages beside it follow (see above).
            if let key = name(index), startBefore[index] != first || isOpening.contains(index) { memory?.lanes[key] = first }
        }
        remembered = kept
        remember()
        return (frames, max((placed.map(\.maxY).max() ?? 0), 0))
    }
}

nonisolated private struct CategoryGridFullWidthKey: LayoutValueKey {
    static let defaultValue = false
}

/// The card a subview is (its category's ID), so the grid can keep an open card in its lane.
nonisolated private struct CategoryGridCardKey: LayoutValueKey {
    static let defaultValue: UUID? = nil
}

/// The card's name (and which of that name), the same in every week, for `CategoryLaneMemory`.
nonisolated private struct CategoryGridCardNameKey: LayoutValueKey {
    static let defaultValue: String? = nil
}

/// Open cards' lanes by card name, shared by the grid's pages (see `laneMemory`). A plain
/// class, not observed: the grid reads and writes it while laying out.
final class CategoryLaneMemory {
    var lanes: [String: Int] = [:]
}

extension View {
    /// Places this view on its own full-width row in a `CategoryGridLayout`.
    func categoryGridFullWidth(_ isFullWidth: Bool) -> some View {
        layoutValue(key: CategoryGridFullWidthKey.self, value: isFullWidth)
    }

    /// Names this view's card to a `CategoryGridLayout`, which keeps an open card in the
    /// columns it opened in (four columns) by it.
    func categoryGridCard(_ id: UUID, name: String? = nil) -> some View {
        layoutValue(key: CategoryGridCardKey.self, value: id)
            .layoutValue(key: CategoryGridCardNameKey.self, value: name)
    }
}

