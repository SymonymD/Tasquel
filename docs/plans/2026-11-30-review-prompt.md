# Ask for ratings: proposed for 1.3

Written 2026-11-30 from the marketing roadmap. **For the user to approve into the 1.3 plan.**
It has to be solid by Fri Dec 11 to make 1.3 (submit Dec 18); otherwise it moves to 1.4.

Why: ratings and reviews affect App Store search ranking (developer.apple.com/app-store/search),
and Tasquel has no rating prompt and no Rate or Share rows. Adapted from the Nov 10 prompt to
fit 1.2, which already has Last Week.

Follow App Review guideline 5.6.1: in-app requests use only SwiftUI's `requestReview` (no custom
"Enjoying Tasquel?" prompt, no gating on sentiment). Buttons the user taps may open the review
page directly.

## 1. Settings
In the section with Feature Ideas, add:
- "Rate Tasquel": opens https://apps.apple.com/app/id6822969878?action=write-review
- "Share Tasquel": a ShareLink with https://apps.apple.com/app/id6822969878
- Retro rows to match the others. Keep the app ID in `AppInfo` beside the Support and Privacy URLs.

## 2. When to ask
Call `requestReview` about 1 s after one of these moments, only if the gate below passes:
a) Last Week is closed, and that week had 8 or more tasks with at least 75% done.
b) The Feature Ideas survey was sent (after its thanks shows).
c) A goal reaches its target, or every task in a card is done.

## 3. The gate (one small `ReviewPrompter`, kept in UserDefaults)
- activeDays: distinct calendar days the app was opened and something changed (a task added,
  ticked, edited or deleted). Each day counted once.
- completedWeeks: past weeks with at least 1 task done, each counted once.
- lastPromptedVersion: never ask twice in one app version.
- (a) and (c) need 7+ active days and 2+ completed weeks. (b) needs 7+ active days.
- Never while a sheet or popover is open, the keyboard is up, Smart Add is working, a card is
  in edit mode, within 60 s of any Undo, on the first launch of a version, or on a past week.
- Debug only: a `-reviewPromptAlways` launch argument that skips the gate, to check timing
  (`requestReview` never shows in TestFlight).

## 4. Tests
- One task added and ticked, then next week: never asks.
- 6 active days: no. 7 with 2 completed weeks: yes.
- (a) with 7 tasks all done: no. 8 tasks with 6 done: yes.
- A second request in the same version: no.
- Within 60 s of an Undo: no.
- The survey moment with 7 active days and 0 completed weeks: yes.

## 5. Docs
- Help: a line under Settings for Rate and Share Tasquel. Nothing about the prompt itself.
- CLAUDE.md / AGENTS.md: ReviewPrompter and the launch argument.
- Privacy: nothing new leaves the device; the counts are local UserDefaults.
