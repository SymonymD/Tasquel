# Tasquel 1.3 logic test, 2026-12-14 (run the night of Dec 13)

**Build:** release-1.3 at 07e3f59 plus the uncommitted working tree: the Dec 13 logic test's fixes and JB's evening changes (a day is a date, Remind Me Tomorrow past a date, the Reminder switch, Smart Add keeps typed words, one pop-up). Unit suite 1,087 pass.

**Testers:** Nora (bakery owner, Portland: days typed, changed, Sunday weeks, old data), Owen (paramedic, Phoenix: snoozes, the Reminder switch, a week away), Priya (grad student, Boston: data saved before tonight, deadlines, Every Week seminar, home over the year end). Invariants 1–33 plus tonight's 34–36 (`LogicTestDec14Harness.swift`).

**Counts:** 30 tests, 46 failed checks, re-run together in a fresh copy (Nora 8, Owen 15, Priya 23: the same as reported). 9 causes: 3 bugs, 5 decisions, 1 harness false failure (fixed). Plus one decision from the baseline.

## Fix before submitting (bugs)
1. **Bring from Last Week leaves "dated by its day" on a task with no date** (22 checks; Owen A, Priya F1). New tonight. `bringIntoCurrentWeek`'s gone-by branch (ChecklistStore.swift ~4973) clears date and day but not `dateIsDay`; carried copies keep it. No visible effect today, stale state. Fix: clear it there (and anywhere the date is cleared).
2. **An Every Week task's gone-by date is noted missed and left behind, and reads "late"** (4 checks; Nora F1, Priya F2). New with the Dec 13 pick 16a. Pick 13a says an Every Week Repeating task is never noted missed or left behind, but once the next one is placed, the gone-by copy has lost its repeat, so the `!isEveryWeekRepeating` guard (ChecklistStore.swift:2074, 2518) no longer sees it. On the week's first day the week's only row is next week's date, read as late. Fix: judge by the line (`comesEveryWeek`), and keep the date's own copy as the week's row until the week ends.
3. **Smart Add's name loses a typed word when the model renames** (4 checks; Nora F3, baseline OldRef A4). New tonight. "farmers market every saturday", answered "Saturday market visit", is "Saturday market": "visit" goes but "farmers" is lost and the day word stays; a kept name can also lose its capital ("invoice acme"). Fix: if the model's name, after dropping, misses a typed word that no field took, use the typed words less the parsed ones; capitalize the first letter.

## Decisions
4. **A carried deadline keeps its weekday in weeks after its date** (3 checks; all three testers). Older for dates, now every Carry Over day task. "Clean fridge" picked Sunday Apr 4, not done, reads Sunday again in later weeks and is listed under Dates for that Sunday while late since Apr 4. Rules: "a day and a date are one choice" vs carried copies keep their day (`takeExpiry`). (a) drop the day outside its date's week (as load already does; recommended), (b) keep it as "the day it was due".
5. **A Custom… alert after a day task's date** (2 checks; Owen B). "Call mom" Monday (now dated Monday) with a Custom… alert Tuesday 6 PM: the spec says none past the last day; the code schedules it. Rules: H1 (a day is a last day) vs Time alerts. (a) drop it, (b) let it come, as Remind Me Tomorrow now does (recommended).
6. **A later saved copy with its own name vanishes when its task gets a date** (7 checks; Priya F3). Older for dates; H1 extends it to every Carry Over day and to old data on load. A deadline copy leaves later weeks until its date passes, and its own name or edits are lost for good. (a) keep a copy that has its own name or edits, (b) remember its name on the line so it comes back with it (recommended), (c) accept.
7. **"paper due friday" isn't a day's date but "paper friday" is** (1 check; Priya F5). New tonight. Made Repeating, one keeps Dec 3, the other drops it. (a) a date read from a weekday word counts as a day's (recommended), (b) keep: "due" makes it a real deadline date.
8. **Clear Date on a timed day task alerts every day** (baseline: Felix's repro, OldRef F5; Owen's probe). With tonight's rule the 15a give-back went: Clear Date clears the day too, and any day plus a time is every day until done. (a) Clear Date also takes the time off (recommended), (b) keep every-day alerts.

## Known, or not the app's
- Invariant 12b ("has its time today but no alert") didn't know the Reminder switch (3 checks): fixed in `LogicTest13Harness.swift`.
- Nora's clock started on a Sunday, not the Monday the brief said; she kept it.

## Spec silent (defaults in brackets)
- A holiday in the words beats a typed day: "valentines cookies order friday" is Sun Feb 14 (older) [take the weekday when both are there].
- Switching reminders off and back on brings back a snooze pending from before [leave].
- Reminders off this week leaves next week's *edited* copy ringing [leave: edited copies are their own].
- A snooze is dropped when a new day sends a One-Time task to next week [leave].
- A typed weekday makes a task One-Time in a Carry Over card ("restock bag sunday") [leave: the spec's rule].
- A weekly Carry Over errand by day ("Read ch. 4" Wednesdays) is now a deadline late since November [that's what a day as a date means; Repeating is the weekly kind].

## Baseline
Earlier persona files (Dec 12 and Dec 13 runs, 168 tests) on tonight's code: 58 failed checks, against 58 after the Dec 13 fixes. Three more fail now, all from tonight's rules: Desmond's sink for a gone-by Tuesday goes to next week (expected under H1), OldRef A4's capital (bug 3), and Felix's Remove Date repro (decision 8). Three that failed before pass now.

## Coverage
Reached: T1–T10 except T7's Hide Until on day tasks; H1 × Sunday weeks, carry over, Last Week, mode toggles, saved later weeks, old data; H2 across the week's end, a flight and DST; H3 across copies, next dates, Undo, Move to…, Settings. Not reached: the Reminder wheel (view only), H4 with many model shapes.

## Limits
AI testers playing people through the data layer, not the screen; a fake clock for the store only; model answers stubbed, not recorded on a device.
