#if DEBUG
import QuartzCore
import Foundation
import os
import UIKit

/// Throwaway (2026-11-18, the user: "jerky between weeks" on the phone, where Instruments can't
/// attach): Debug `-frameProbe` logs every frame that came late (a display link's gap over 1.5
/// frames) and the week change's moments to tmp/frame-probe.txt, copied off the phone with
/// `devicectl device copy from --domain-type appDataContainer --source tmp/frame-probe.txt`.
final class FrameProbe: NSObject {
    static let shared = FrameProbe()
    static let isOn = ProcessInfo.processInfo.arguments.contains("-frameProbe")

    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private var lines: [String] = []
    private var flushTimer: Timer?
    private let url = FileManager.default.temporaryDirectory.appending(path: "frame-probe.txt")

    func start() {
        guard Self.isOn, link == nil else { return }
        try? "start \(CACurrentMediaTime())\n".write(to: url, atomically: true, encoding: .utf8)
        link = CADisplayLink(target: self, selector: #selector(tick(_:)))
        link?.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link?.add(to: .main, forMode: .common)
        flushTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.flush() }
        // Every touch, whoever gets it (a swipe that moved nothing never reached the week swipe).
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            let window = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
                .flatMap(\.windows).first { $0.isKeyWindow }
            window?.addGestureRecognizer(TouchProbe())
            Self.mark("touch-probe \(window == nil ? "no window" : "on")")
        }
    }

    @objc private func tick(_ link: CADisplayLink) {
        let now = link.timestamp
        let frame = link.targetTimestamp - link.timestamp
        if last > 0, now - last > max(frame, 1.0 / 120) * 1.5 {
            lines.append(String(format: "GAP %.1f ms ending %.3f (frame %.1f ms)", (now - last) * 1000, now, frame * 1000))
        }
        last = now
    }

    /// Points of Interest in Instruments, so a profile's samples can be lined up with them.
    private static let signposter = OSSignposter(subsystem: "tasquel.probe", category: .pointsOfInterest)

    static func mark(_ what: String) {
        guard isOn else { return }
        shared.lines.append(String(format: "MARK %@ %.3f", what, CACurrentMediaTime()))
        signposter.emitEvent("mark", "\(what, privacy: .public)")
    }

    static func note(_ line: String) {
        guard isOn else { return }
        shared.lines.append(line)
    }

    private func flush() {
        guard !lines.isEmpty, let handle = try? FileHandle(forWritingTo: url) else { return }
        handle.seekToEndOfFile()
        handle.write(Data((lines.joined(separator: "\n") + "\n").utf8))
        try? handle.close()
        lines.removeAll()
    }
}

/// Watches every touch in the window and never takes one: at its end, how far and how fast it
/// went and every gesture recognizer that had it, with its state then.
private final class TouchProbe: UIGestureRecognizer, UIGestureRecognizerDelegate {
    private var start: (point: CGPoint, time: CFTimeInterval)?

    init() {
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
        delegate = self
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let touch = touches.first, start == nil else { return }
        start = (touch.location(in: view), CACurrentMediaTime())
        FrameProbe.note(String(format: "TOUCH-BEGAN at %.0f,%.0f %.3f", start!.point.x, start!.point.y, start!.time))
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) { finish(touches, how: "ended") }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { finish(touches, how: "cancelled") }

    private func finish(_ touches: Set<UITouch>, how: String) {
        guard let touch = touches.first, let start else { state = .failed; return }
        let end = touch.location(in: view), now = CACurrentMediaTime()
        let states = ["possible", "began", "changed", "ended", "cancelled", "failed"]
        let others = (touch.gestureRecognizers ?? []).filter { $0 !== self }.map { g in
            "\(type(of: g))[\(g.name ?? "")]=\(states[min(g.state.rawValue, 5)])"
        }
        FrameProbe.note(String(format: "TOUCH-%@ dx=%.0f dy=%.0f %.0fms %.3f | ", how, end.x - start.point.x, end.y - start.point.y,
                               (now - start.time) * 1000, now) + others.joined(separator: " "))
        self.start = nil
        state = .failed
    }

    override func reset() { start = nil }
}
#endif
