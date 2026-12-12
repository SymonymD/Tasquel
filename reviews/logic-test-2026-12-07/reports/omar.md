## Omar logic test report: Tasquel 1.3, Nov 30, 2099 → Jan 25, 2100

**Before you share the starter file with other testers:** my copy of `PersonaOmarTests.swift` didn't compile. In `dump` and `dumpAlerts`, every `$0` had been replaced by `/bin/bash` (`"\(/bin/bash)"`, `"\(/bin/bash.day)"`), probably by the shell when the file was written. I fixed my copy. Other testers' copies may have the same damage.

**Last full run:** 13 tests, 8 failed expectations, and every one of those 8 is a finding below. **No `checkAll` invariant failed** at any of the 78 scenario steps, the 138 typed-line adds, or the 5 end-of-scenario relaunch checks.

### 1. Per scenario
I changed the date ranges to keep time moving forward only. S2 runs Dec 7–9. S3 runs Dec 9–15 instead of to Dec 27, because S4 needs the app left unopened from Dec 18 to Jan 11.

- **S1, packing lists (Nov 30 → Dec 6).** Two tasks pinned in Move, four lines pasted, a single add, a second paste that repeats "tape", Keep Both. Kitchen box made a list; items checked in an order; Uncheck All, Undo; Sort Checked Items off, one check, on again; whole list checked; card closed.
  - All held:
    - pasted lines come first among the unpinned, in pasted order;
    - a later single add goes above them;
    - both Tapes are marked Duplicate, and Keep Both clears the mark;
    - checked items show latest first;
    - Uncheck All, its Undo, and a check made while sorting was off all keep the right order;
    - the list stays folded after the card is closed and reopened.
  - Not a bug: two pinned tasks show newest first. Pins keep the "new on top" order.
- **S2, Move to… (Dec 7 → 9).** Next week saved ahead, with the copy of "Email landlord about deposit" renamed there. Then moves: that task; a pinned task into a card with two pins; tasks into and out of the Just this week "Moving day" card; a list with checks; "Call movers" with a 10:00 alert set 15 minutes before. Then a move undone after a fold and a rename.
  - **Failed at step 10 (Finding A).**
  - Held:
    - the renamed copy next week moves with its task and keeps its name (a rename isn't an edit, so it doesn't stay behind as the brief guessed);
    - the pinned task arrives unpinned;
    - the moved list keeps its checks and their numbers;
    - the alerts stay, and their text names the new card;
    - Undo puts the list back in Errands and keeps the fold and rename made after the move.
- **S3, cancelling services (Dec 9 → 15).**
  - Which lines got what:
    - Spotify and Hulu got their cancel pages.
    - Planet Fitness and "gym membership" got the Add Cancel Link offer.
    - Comcast got neither.
  - Held:
    - after ✕, next week's saved copy stops offering too;
    - the moved Spotify task keeps its link;
    - two Spotify cancels in one card are marked Duplicate;
    - search found everything;
    - movers' alert snoozed an hour, then Mark Done; tapping the U-Haul alert found the task;
    - Hulu and the gym task ran out and appeared in Last Week's Left Behind on Dec 14; Bring brought Hulu with its link and without its date.
  - **Failed at step 14c (Finding C).**
- **S4, January ahead, then the break (Dec 15 → Jan 11).** Lease signings, January's weeks saved, a move whose copies are in those weeks, Move closed, holiday looks checked ahead and behind, gone Dec 18 → Jan 11.
  - **Failed at step 5b (Finding B).**
  - Held:
    - the January copies moved;
    - Bathroom bag folded in every saved week ahead;
    - Christmas week ahead shows its look and the raccoon; New Year's week shows confetti; once over, neither past week shows a look;
    - Last Week covered Dec 14 to Jan 4, marked as after a break;
    - a search for a task found only in a past week returns that week's copy; one found only in a later week returns the nearest;
    - tapping a past-week result goes to that week; Move to… and closing cards there change nothing.
- **S5, two Leases (Jan 11 → 25).** "Lease" in both Move and Errands; next week's Move copy renamed; Move's Lease moved into Errands, which already has one; a search for "lease"; a delete, two search taps, Undo; a relaunch; the app icon picked; two more weeks. Nothing failed:
  - the renamed copy follows its task into Errands;
  - each line appears once in search;
  - the list a search tap opened stays open after Undo;
  - the icon choice survives a theme change and a relaunch.
- **Typed lines.** 23 spellings of Omar's five lines, each by Return, by ✨, and with four Apple Intelligence answer shapes. `checkKept` and `checkAll` passed on all 138. **Finding D** came out of this sweep.

### 2. Findings

**A. A carry-over task moved into a Just this week card stays One-Time for good.**
- What Omar sees: "I moved Return router into Moving day, turned Just this week off, and it still won't carry over." On Dec 14 it was in Last Week's Left Behind.
- Expected: when the switch goes off, "the tasks get their modes back exactly as before", which is what the card's own task ("Confirm movers") got. The router stayed One-Time.
- Repro: `reproMovedIntoJustThisWeek`.
- Likely cause: `placeMoved`, ChecklistStore.swift:3169, sets `task.mode = .oneTime` directly. It doesn't go through `madeOneTime`, so the old mode isn't remembered. Tasks that arrive by sync do go through it (`arriving`). New in 1.3.
- **Collision:** "Move to…: into a Just this week card it's One-Time, as anything added there is" against "Off: the tasks get their modes back".
  - Remembering the mode would make a moved task behave like the card's own tasks and like tasks arriving by sync.
  - Leaving it as is means one move silently ends a carry-over.
- Confidence: high. I used the same store calls as the UI.

**B. Move to… in a saved later week doesn't stick.**
- What Omar sees: in the week of Jan 4 he moved "Book freight elevator" from Move to Errands. When he came back to that week it was in no card at all. On the visit after that, it was back in Move.
- Expected: it stays where he moved it.
- Repro: `reproMoveInSavedLaterWeek` (result: `[]`, then `["Errands"]`).
- Likely cause: `moveTask` leaves the moved copy untouched and still linked to its source. Then `syncTasks` (ChecklistStore.swift around 2478–2503) looks for a copy's source only in the source week's card of the same name. It doesn't find it there, treats the source as finished, and removes the copy (line 2499). The next sync adds a fresh copy in the source's card. While the task is missing, its alerts, reminders and search results for that week go too. New in 1.3.
- **Collision:** Move to… ("its untouched copies … move too") against sync ("untouched copies follow or leave with their source", worked out card by card).
  - Either sync finds a copy's source by its line in any card and leaves the copy where it is,
  - or a move in a later week makes the copy Omar's own.
- Confidence: high.

**C. Remind Me Tomorrow on a Sunday one-time task's alert never comes.**
- What Omar sees: "Drop keys at old place 9pm", Sunday Dec 13. He pressed Remind Me Tomorrow and nothing came Monday.
- What I saw: the snooze is saved, but `timeAlerts` never lists it.
- Repro: `reproSnoozeAcrossWeekEnd`.
- Likely cause: ChecklistStore.swift:2229–2236 looks for the task in the week of the snooze time, using `weekAsItWillBe` for next week. A one-time task has no copy there. "Remind Me in 1 Hour" late on a Sunday should hit the same gap; I didn't test that separately. New in 1.3.
- **Collision:** a snooze "comes once more then … only while that week's copy still has its alert" against one-time tasks not existing in the next week.
  - Either check the week the alert came from,
  - or don't offer Tomorrow, or say it won't come.
- Confidence: high. The harness's `snooze` makes the same calls as the notification.

**D. With Apple Intelligence, "return U-Haul by Sunday 6pm" becomes a goal of 6.**
- What happens: if the model answers with a goal of 6 (from "6pm"), the task is a One-Time goal of 6 with an 18:00 time, instead of a checkbox carrying over until Sunday. All four U-Haul spellings do this.
- The same model answer for "Movers arrive Saturday 8am" (no deadline) is correctly turned into a checkbox.
- Repro: `reproDeadlineKeepsTimeAsGoal`.
- Likely cause: `TaskTextHints.goalByWhen`, ParsedTask.swift:892–897, keeps any goal when the words say a deadline, without excluding an amount that is a time of day. `dropInvented` (line 670) accepts 6 because "6" appears in "6pm". New in 1.3.
- **Collision:** "a goal by a deadline" against "a time of day is never an amount" (`withoutTimesOfDay`).
- Confidence: medium. The rules alone get it right, so this needs the model to give that answer, which is plausible: the spec records it turning "310 copeland" into 310.

**E. A task moved out of a Just this week card stays One-Time and keeps a stale saved mode.**
- What happens: "Confirm movers" was carry-over, became One-Time when its card went Just this week, then was moved to Errands. It stays One-Time and still remembers Carry Over. If Omar later turns Errands' Just this week on and then off, it becomes Carry Over, so the round trip isn't "exactly as before".
- Repro: `reproMovedOutOfJustThisWeek`.
- Likely cause: `placeMoved`, ChecklistStore.swift:3167–3172. New in 1.3.
- The spec says nothing about moving a task out of such a card. Should it get its old mode back?
- Confidence: high on what happens; the expected behavior is a judgment call.

### 3. Spec silent: questions
- "Cancel Comcast internet before the 15th" gets neither a cancel page nor the offer, because it has no plan word. Should internet and utility cancellations offer Add Cancel Link?
- Its offered date (Dec 15) stays on every carried copy and is only hidden once it has passed. The name keeps "before the 15th" forever. Is that intended?
- "return U-Haul Sunday by 6pm" (a different word order) becomes "return U-Haul Sunday by": day Sunday, One-Time, no deadline.
- A model answer that makes a cancel line a list loses its cancel page, because `takeCancelPage` only applies to checkboxes. My list shape was artificial, so this is low priority.
- The rating ask never came in Omar's nine weeks (he checks little off), so invariant 16 was never tested in a week where the ask was due.
- Moving a task into a card the saved next week doesn't have is fine (`Check:` test): ordinary syncs of a saved week add the missing card.
- My probe of "Remind Me Tomorrow" computed with another time zone's calendar landed on the same moment. Hour and minute are read in the same calendar, so a mismatch isn't reachable, except possibly across a daylight-saving change, which I didn't test.

### 4. Invariants I'd add
- **12c:** every saved snooze in the future, whose task isn't done in the week it was snoozed from, is listed. This would have caught C.
- **Saved later weeks:** a task's line in a saved later week doesn't disappear on a sync unless its source was finished, deleted or changed mode. Invariant 7 only checks the current week, so it couldn't catch B.
- **Just this week:** turning it on and then off leaves every task's mode as it was (E).

None of the existing invariants look wrong to me.

### 5. Coverage
Pairs reached:
- **Move to… against:** saved later weeks, renamed copies, pins, Just this week (in and out), checked order, time alerts, Undo with fold and rename, namesakes and Duplicate, cancel links, past weeks.
- **New tasks on top against:** pins, paste order, Duplicate and Keep Both.
- **Checked order against:** Uncheck All, its Undo, the setting, a whole-list check, a move.
- **Fold against:** card close, saved weeks ahead, past weeks, a search tap, Undo.
- **Cancel links against:** ✕ with a saved next week, a move, running out, Last Week's Bring, Duplicate, search.
- **Time alerts against:** snooze (hour and tomorrow), Mark Done, a tap, a move, a week's end.
- **Search against:** past-only and later-only tasks, a long gap over year end, renamed copies, namesakes.
- **Holiday looks:** ahead and behind.
- **App icon:** against the theme and a relaunch.

Not reached: the rating ask actually firing, flights and daylight saving, a week-start change, bills and repeating dates combined with Move, a goal moved, Uncheck All on a repeating list across weeks, ✕ with Undo, Mark Done while another week is on screen, Settings ▸ Reminders' day and time.

### 6. Test file
`/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Omar/project/TasquelTests/PersonaOmarTests.swift`

13 tests: 5 scenarios, 1 typed-lines sweep, 5 repros, 1 check, 1 probe. Last full run: 13 ran; S2, S3, S4 and the five repros failed with 8 issues in total, all intended (findings A–E); S1, S5, the typed-lines sweep, the check and the probe passed.
