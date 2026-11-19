import SwiftUI

/// Christmas's week: the week holding December 25, by the week-start setting (the string
/// lights' second week, `HolidayMark`). Everywhere: a raccoon making off with presents
/// belongs to no one tradition.
enum Christmas {
    static func isWeek(of today: DayKey, firstWeekday: Int, calendar: Calendar) -> Bool {
        let weekStart = { (day: DayKey) in
            DayKey(Week.startOfWeek(containing: day.date(in: calendar), firstWeekday: firstWeekday, calendar: calendar), in: calendar)
        }
        // (A week holding December 25 ends by the 31st, so only this year's Christmas counts.)
        return weekStart(today) == weekStart(DayKey(year: today.year, month: 12, day: 25))
    }
}

/// A very small raccoon that, in Christmas week, tiptoes out from behind the Tasquel mark with a
/// sack of presents over its shoulder, freezes when it sees you (wide eyes behind its mask, a
/// "!"), and scurries back behind it (the user's idea, 2026-11-18: a thief making off with the
/// presents who hides when noticed; a raccoon, the natural bandit, rather than a borrowed
/// character). Run like the turkey (`HolidayCameo`), from `t` seconds in:
/// - 0–0.45: tiptoes out facing right, hunched under the sack;
/// - 0.45–0.7: stops for a sneaky moment, a glance back;
/// - 0.7–1.1: creeps on to its place;
/// - 1.1–1.25: freezes mid-step;
/// - 1.25–1.34: turns to face you;
/// - 1.38–2.05: caught: eyes wide, ears up, a little tremble, "!";
/// - 2.05–2.21: turns to go;
/// - then one of three ways out, picked at random each time (`Run`, the user's idea, 2026-11-18).
struct RaccoonDrawing {
    /// Its way out once it's been seen.
    enum Run: String, CaseIterable {
        /// 2.21–2.7: scurries back behind the mark, the sack bouncing.
        case back
        /// 2.21–2.62: dashes on and ducks behind the week's title; 2.95–3.62 its head peeks
        /// out from the title's leading edge, looks, and ducks back.
        case title
        /// 2.21–2.32: crouches; 2.32–3.05: runs all the way across, off the screen's far side.
        case dash

        var duration: Double {
            switch self {
            case .back: 2.7
            case .title: 3.7
            case .dash: 3.1
            }
        }
    }

    /// The longest of its runs (What's New waits this long).
    static let duration = Run.allCases.map(\.duration).max()!

    let t: Double
    let retro: Bool
    let tint: Color
    let hideX: CGFloat
    let outX: CGFloat
    var run: Run = .back
    /// Where the week's title begins, from the strip's leading edge (for `.title`).
    var titleStart: CGFloat = 0

    /// How far `.title` hides behind the title's start: all of it, tail to snout (about 17pt
    /// behind its middle and 16 ahead), is past it. And where it stops to peek, facing back:
    /// its head (about 3 to 15pt ahead of its middle) and a shoulder out; at 9 only the nose was.
    static let behindTitle: CGFloat = 18
    static let peekOut: CGFloat = 4
    /// `.title` needs the title clear of it while it's out, so the title can hide it.
    static func hasRoom(titleStart: CGFloat, outX: CGFloat) -> Bool { titleStart >= outX + 30 }

    // Colors: a gray raccoon with a black mask and banded tail, a red sack and a green gift
    // with a gold ribbon; Retro's in its one color.
    private var fur: Color { retro ? tint : Color(red: 0.55, green: 0.55, blue: 0.58) }
    private var furDark: Color { retro ? tint.opacity(0.55) : Color(red: 0.30, green: 0.30, blue: 0.33) }
    private var furLight: Color { retro ? tint.opacity(0.35) : Color(red: 0.90, green: 0.89, blue: 0.87) }
    private var mask: Color { retro ? .black : Color(red: 0.11, green: 0.11, blue: 0.13) }
    private var eyeWhite: Color { retro ? tint : .white }
    private var sack: Color { retro ? tint.opacity(0.75) : Color(red: 0.76, green: 0.13, blue: 0.16) }
    private var sackShade: Color { retro ? tint.opacity(0.5) : Color(red: 0.55, green: 0.08, blue: 0.11) }
    private var gift: Color { retro ? tint.opacity(0.6) : Color(red: 0.12, green: 0.52, blue: 0.31) }
    private var ribbon: Color { retro ? tint : Color(red: 0.97, green: 0.78, blue: 0.27) }
    private var alarm: Color { retro ? tint : Color(red: 0.84, green: 0.15, blue: 0.24) }

    private static func easeOut(_ x: Double) -> Double { 1 - pow(1 - min(max(x, 0), 1), 3) }
    private static func easeIn(_ x: Double) -> Double { pow(min(max(x, 0), 1), 2.2) }
    private static func smooth(_ x: Double) -> Double { let c = min(max(x, 0), 1); return c * c * (3 - 2 * c) }

    /// How far out, 0 (hidden) to 1, until it goes (and all the way back for `.back`).
    private var progress: Double {
        switch t {
        case ..<0.45: Self.easeOut(t / 0.45) * 0.45
        case ..<0.7: 0.45
        case ..<1.1: 0.45 + Self.easeOut((t - 0.7) / 0.4) * 0.55
        case ..<2.21: 1
        default: run == .back ? 1 - Self.easeIn((t - 2.21) / 0.45) : 1
        }
    }

    /// Where its middle is, across a strip `width` wide.
    private func x(width: CGFloat) -> CGFloat {
        let out = hideX + (outX - hideX) * progress
        switch run {
        case .back:
            return out
        case .title:
            let hidden = titleStart + Self.behindTitle, peek = titleStart + Self.peekOut
            switch t {
            case ..<2.21: return out
            case ..<2.62: return outX + (hidden - outX) * Self.easeIn((t - 2.21) / 0.41)
            case ..<2.95: return hidden
            case ..<3.12: return hidden + (peek - hidden) * Self.easeOut((t - 2.95) / 0.17)
            case ..<3.5: return peek
            case ..<3.62: return peek + (hidden - peek) * Self.easeIn((t - 3.5) / 0.12)
            default: return hidden
            }
        case .dash:
            guard t >= 2.32 else { return out }
            let u = min(max((t - 2.32) / 0.73, 0), 1)
            return outX + (width + 24 - outX) * pow(u, 1.7)
        }
    }

    /// Running away: legs going fast, sack bouncing, leaning into it.
    private var isRunning: Bool {
        switch run {
        case .back: t > 2.21
        case .title: t > 2.21 && t < 2.62
        case .dash: t > 2.32
        }
    }

    /// `.dash` gathers itself before it goes: a little lower, 0 to 1.
    private var crouch: Double {
        guard run == .dash, t >= 2.21, t < 2.36 else { return 0 }
        return sin((t - 2.21) / 0.15 * .pi)
    }

    /// Side or front, and the horizontal squash of a turn: right (1), front (0), left (-1).
    /// It goes left for `.back`, right otherwise; `.title` turns round, unseen, to peek.
    private var pose: (front: Bool, facing: CGFloat, squash: CGFloat) {
        let away: CGFloat = run == .back ? -1 : 1
        switch t {
        case ..<1.25: return (false, 1, 1)
        case ..<1.3: return (false, 1, CGFloat(1 - Self.smooth((t - 1.25) / 0.05)))
        case ..<1.34: return (true, 1, CGFloat(Self.smooth((t - 1.3) / 0.04)))
        case ..<2.05: return (true, 1, 1)
        case ..<2.13: return (true, 1, CGFloat(1 - Self.smooth((t - 2.05) / 0.08)))
        case ..<2.21: return (false, away, CGFloat(Self.smooth((t - 2.13) / 0.08)))
        default: return (false, run == .title && t >= 2.62 ? -1 : away, 1)
        }
    }

    /// 0 to 1 while it's caught looking at you.
    private var caught: Double {
        guard t >= 1.34, t < 2.05 else { return 0 }
        let u = (t - 1.34) / 0.71
        return min(1, u / 0.08) * min(1, (1 - u) / 0.12)
    }

    /// 0 to 1 for the "!" over its head, popping in just after it turns.
    private var alarmShown: Double {
        guard t >= 1.38, t < 2.05 else { return 0 }
        let u = (t - 1.38) / 0.67
        return min(1, u / 0.12) * min(1, (1 - u) / 0.12)
    }

    /// The legs' swing: tiptoeing out, quick scurrying back, still otherwise (frozen mid-step
    /// when it's caught).
    private var stride: Double {
        if isRunning { return run == .dash ? sin(t * 56) * 2.4 : sin(t * 48) * 2.2 }
        switch t {
        case ..<0.45, 0.7..<1.1: return sin(t * 16) * 1.4
        case 1.1..<1.25: return sin(1.1 * 16) * 1.4
        default: return 0
        }
    }

    /// The glance back during the pause: the head turns toward the mark and back.
    private var glance: Double {
        guard t >= 0.48, t < 0.68 else { return 0 }
        return sin((t - 0.48) / 0.2 * .pi)
    }

    func draw(in context: inout GraphicsContext, size: CGSize) {
        let s = size.height / 44  // drawn for a 44pt-tall strip
        let tremble = caught > 0 ? sin(t * 80) * 0.7 * caught : 0
        let x = x(width: size.width) + tremble
        let ground = size.height - 6 * s
        let pose = pose
        var c = context
        c.translateBy(x: x, y: ground)
        c.scaleBy(x: s, y: s * (1 - 0.1 * crouch))
        // Leaning into it, nose down, as it runs.
        if isRunning { c.rotate(by: .degrees(-7 * Double(pose.facing))) }
        var figure = c
        figure.scaleBy(x: pose.facing * max(pose.squash, 0.02), y: 1)
        if pose.front {
            drawFront(in: &figure)
        } else {
            drawSide(in: &figure)
        }
        if alarmShown > 0 { drawAlarm(in: &c) }
    }

    // Origin at the feet's ground point, the body above it; side view faces +x.

    private func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: cx - w / 2, y: cy - h / 2, width: w, height: h))
    }

    /// The sack: a bag round at the bottom, gathered and tied at its neck, a gift poking out of
    /// its mouth. Centered on `center`, `size` tall, tilted `tilt` degrees (its neck toward the
    /// head); `bounce` lifts it as it runs.
    private func drawSack(in c: inout GraphicsContext, at center: CGPoint, size: CGFloat, tilt: Double, bounce: CGFloat) {
        var bag = c
        bag.translateBy(x: center.x, y: center.y - bounce)
        bag.rotate(by: .degrees(tilt))
        let w = size * 0.95, h = size
        // The gift first, so the bag's mouth covers its bottom.
        let box = CGRect(x: -w * 0.21, y: -h * 0.86, width: w * 0.42, height: h * 0.34)
        bag.fill(Path(roundedRect: box, cornerRadius: 0.5), with: .color(gift))
        bag.fill(Path(CGRect(x: box.midX - 0.45, y: box.minY, width: 0.9, height: box.height)), with: .color(ribbon))
        bag.fill(Path(CGRect(x: box.minX, y: box.midY - 0.45, width: box.width, height: 0.9)), with: .color(ribbon))
        bag.fill(ellipse(box.midX - 0.9, box.minY - 0.5, 1.8, 1.1), with: .color(ribbon))
        bag.fill(ellipse(box.midX + 0.9, box.minY - 0.5, 1.8, 1.1), with: .color(ribbon))
        // The bag: narrow at the neck, round below.
        var body = Path()
        body.move(to: CGPoint(x: -w * 0.16, y: -h * 0.4))
        body.addCurve(to: CGPoint(x: 0, y: h * 0.5), control1: CGPoint(x: -w * 0.62, y: -h * 0.2), control2: CGPoint(x: -w * 0.62, y: h * 0.5))
        body.addCurve(to: CGPoint(x: w * 0.16, y: -h * 0.4), control1: CGPoint(x: w * 0.62, y: h * 0.5), control2: CGPoint(x: w * 0.62, y: -h * 0.2))
        body.closeSubpath()
        bag.fill(body, with: .color(sack))
        // A shade at its bottom, the flared mouth, and the tie round the neck.
        bag.fill(ellipse(w * 0.06, h * 0.3, w * 0.62, h * 0.28), with: .color(sackShade))
        bag.fill(ellipse(0, -h * 0.5, w * 0.46, h * 0.14), with: .color(sack))
        bag.fill(Path(roundedRect: CGRect(x: -w * 0.2, y: -h * 0.44, width: w * 0.4, height: h * 0.1), cornerRadius: h * 0.05),
                 with: .color(ribbon))
    }

    private func drawSide(in c: inout GraphicsContext) {
        let bounce = isRunning ? CGFloat(abs(sin(t * (run == .dash ? 28 : 24)))) * 1.6 : 0
        drawLegs(in: &c, front: false)
        // Bushy banded tail, low and out behind.
        let tail: [(CGFloat, CGFloat, CGFloat)] = [(-7, -7, 5.2), (-9.6, -8.4, 5), (-12, -10, 4.6), (-14, -11.8, 3.8)]
        for (i, seg) in tail.enumerated() {
            c.fill(ellipse(seg.0, seg.1, seg.2 + 1.2, seg.2), with: .color(i % 2 == 0 ? furDark : furLight))
        }
        c.fill(ellipse(-15.4, -12.8, 2.6, 2.4), with: .color(furDark))
        // Body, hunched.
        c.fill(ellipse(0, -8.6, 15, 9.6), with: .color(fur))
        c.fill(ellipse(1, -6.2, 9, 4), with: .color(furLight))
        // The sack on its back, tilted so its neck points ahead, at the shoulders.
        drawSack(in: &c, at: CGPoint(x: -3.4, y: -15.6), size: 12, tilt: 55, bounce: bounce)
        // Head, glancing back toward the mark during the pause.
        let look = CGFloat(glance)
        var head = c
        head.translateBy(x: 7.5, y: -11.5)
        head.scaleBy(x: 1 - 0.35 * look, y: 1)
        head.fill(ellipse(0, 0, 9, 8.2), with: .color(fur))
        // Ear.
        var ear = Path()
        ear.move(to: CGPoint(x: -2.4, y: -2.8))
        ear.addLine(to: CGPoint(x: -1.4, y: -6.4))
        ear.addLine(to: CGPoint(x: 0.6, y: -3.4))
        ear.closeSubpath()
        head.fill(ear, with: .color(furDark))
        // Snout, pointed ahead, its tip the nose.
        head.fill(ellipse(4.2, 1.0, 5.4, 3.6), with: .color(furLight))
        head.fill(ellipse(6.7, 0.6, 1.8, 1.5), with: .color(mask))
        // The bandit mask across the eye, and the eye in it.
        head.fill(Path(roundedRect: CGRect(x: -1.2, y: -2.1, width: 6.0, height: 2.6), cornerRadius: 1.3), with: .color(mask))
        head.fill(ellipse(2.4, -0.8, 1.6, 1.6), with: .color(eyeWhite))
        head.fill(ellipse(2.7, -0.8, 0.8, 0.8), with: .color(mask))
    }

    private func drawFront(in c: inout GraphicsContext) {
        let wide = CGFloat(caught)
        // The sack behind, over one shoulder.
        drawSack(in: &c, at: CGPoint(x: -5.8, y: -16.4), size: 11.5, tilt: -22, bounce: 0)
        drawLegs(in: &c, front: true)
        // The tail peeking out at the other side.
        c.fill(ellipse(7.6, -6, 4.4, 3.6), with: .color(furDark))
        c.fill(ellipse(9.6, -7.2, 3.2, 3), with: .color(furLight))
        // Body and belly.
        c.fill(ellipse(0, -8.6, 12, 11), with: .color(fur))
        c.fill(ellipse(0, -7.6, 7, 7), with: .color(furLight))
        // Ears, up straighter when it's caught.
        for side: CGFloat in [-1, 1] {
            var ear = Path()
            ear.move(to: CGPoint(x: side * 2.4, y: -22.4))
            ear.addLine(to: CGPoint(x: side * (4.2 + 0.4 * wide), y: -26.6 - 0.8 * wide))
            ear.addLine(to: CGPoint(x: side * 5.2, y: -21.2))
            ear.closeSubpath()
            c.fill(ear, with: .color(furDark))
        }
        // Head, white brows, the mask across both eyes, wide eyes in it.
        c.fill(ellipse(0, -18.6, 10.6, 9.6), with: .color(fur))
        c.fill(ellipse(-2.6, -21.4, 3.4, 1.6), with: .color(furLight))
        c.fill(ellipse(2.6, -21.4, 3.4, 1.6), with: .color(furLight))
        c.fill(Path(roundedRect: CGRect(x: -5.1, y: -20.6, width: 10.2, height: 3.4), cornerRadius: 1.7), with: .color(mask))
        let eye = 1.9 + 0.7 * wide
        for side: CGFloat in [-1, 1] {
            c.fill(ellipse(side * 2.3, -18.9, eye, eye), with: .color(eyeWhite))
            c.fill(ellipse(side * 2.3, -18.9, eye * 0.42, eye * 0.42), with: .color(mask))
        }
        // Muzzle, nose, and a small gasp.
        c.fill(ellipse(0, -15.6, 4.8, 3.2), with: .color(furLight))
        c.fill(ellipse(0, -16.4, 1.7, 1.2), with: .color(mask))
        if wide > 0.1 { c.fill(ellipse(0, -14.6, 1.2, 1.3 * wide), with: .color(mask)) }
    }

    private func drawLegs(in c: inout GraphicsContext, front: Bool) {
        let swing = CGFloat(stride)
        let hips: [CGFloat] = front ? [-2.6, 2.6] : [-4.4, -2.2, 3.0, 5.2]
        for (i, hip) in hips.enumerated() {
            let step = front ? 0 : (i % 2 == 0 ? swing : -swing)
            var leg = Path()
            leg.move(to: CGPoint(x: hip, y: -4.6))
            leg.addLine(to: CGPoint(x: hip + step, y: 0))
            c.stroke(leg, with: .color(furDark), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        }
    }

    private func drawAlarm(in c: inout GraphicsContext) {
        let pop = 0.6 + 0.4 * alarmShown
        // Over its head, inside the header (above it, the top was cut off).
        var text = c
        text.opacity = alarmShown
        text.translateBy(x: 5.6, y: -27.6)
        text.scaleBy(x: pop, y: pop)
        text.rotate(by: .degrees(8))
        text.draw(Text("!").font(.system(size: 10, weight: .black, design: retro ? .monospaced : .rounded))
                      .foregroundStyle(alarm),
                  at: .zero, anchor: .bottom)
    }
}
