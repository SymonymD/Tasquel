//
//  PhoneStack.swift
//  Tasquel
//
//  A phone gives the main thread 1 MB of stack; a simulator, 8 MB. A screen whose layout and
//  view types need more than 1 MB crashes a phone while every simulator test passes: a card
//  with a goal on 2026-11-27 and 2026-12-01, a task's type and mode popup on 2026-12-15 (JB:
//  "Thought we set a rule for testing that it wouldn't use more memory in the sim than the
//  phone can handle"). In a Debug build on a simulator the main thread is held to the phone's
//  1 MB: the stack past it is made unreadable at launch, so going past it crashes there as on
//  the phone, in every UI test, screenshot round and run. `peakBytes` says how much of the
//  1 MB has been used so far (the stack is filled with a pattern at launch, read back).
//  Nothing in a Release build or on a device. `-fullStack` turns it off for a run.
//

import Foundation

#if DEBUG && targetEnvironment(simulator)
import Darwin

enum PhoneStack {
    /// A phone's main-thread stack.
    static let phoneBytes = 1 << 20
    /// How much below the 1 MB is made unreadable: more than any one frame takes, so a
    /// frame can't step over it.
    static let guardBytes = 2 << 20
    private static let pattern: UInt64 = 0x5441_5351_5545_4C21
    private static var top: UInt = 0
    private static var limit: UInt = 0
    private(set) static var isInstalled = false

    /// Called first thing at launch, on the main thread.
    static func install() {
        guard Thread.isMainThread, !ProcessInfo.processInfo.arguments.contains("-fullStack") else { return }
        let thread = pthread_self()
        top = UInt(bitPattern: pthread_get_stackaddr_np(thread))
        let size = UInt(pthread_get_stacksize_np(thread))
        let page = UInt(getpagesize())
        limit = (top - UInt(phoneBytes)) & ~(page - 1)
        let guardStart = limit - UInt(guardBytes)
        guard guardStart > top - size + page else {
            print("PHONE-STACK not installed: the stack is \(size) bytes")
            return
        }
        // Fill what's unused of the 1 MB with the pattern (16 KB clear of where we are).
        var here = 0
        let current = withUnsafeMutablePointer(to: &here) { UInt(bitPattern: $0) }
        let fillEnd = (current - 16 * 1024) & ~UInt(7)
        if fillEnd > limit {
            let words = UnsafeMutablePointer<UInt64>(bitPattern: limit)!
            for index in 0..<Int((fillEnd - limit) / 8) { words[index] = pattern }
        }
        if mprotect(UnsafeMutableRawPointer(bitPattern: guardStart), Int(guardBytes), PROT_NONE) == 0 {
            isInstalled = true
            print("PHONE-STACK held to \(phoneBytes / 1024) KB, as on a phone")
            // Each new high, for screenshot rounds and tests reading the log.
            var reported = 0
            Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                let peak = peakBytes
                if peak > reported + 4 * 1024 {
                    reported = peak
                    print("PHONE-STACK peak \(peak / 1024) KB of \(phoneBytes / 1024) KB")
                }
            }
        } else {
            print("PHONE-STACK not installed: mprotect failed, errno \(errno)")
        }
    }

    /// The most of the main thread's 1 MB used since launch.
    static var peakBytes: Int {
        guard isInstalled else { return 0 }
        let words = UnsafePointer<UInt64>(bitPattern: limit)!
        var index = 0
        let count = phoneBytes / 8
        while index < count, words[index] == pattern { index += 1 }
        return Int(top - (limit + UInt(index * 8)))
    }
}
#endif
