# Verification notes: Tasquel 1.2 logic test, 2026-11-29

**The combined run:** all three persona files (Rosa, Theo, Grace) ran together in one fresh copy of `release-1.2` at 8fd396f (the `Verify` copy).
- 31 tests ran, with 26 issues: Rosa 12, Theo 9, Grace 5. These are exactly the counts each tester reported, so every one came back.
- Of the 26, 6 are harness invariant failures. All 6 are invariants 6 and 9 in Rosa's S6 and repro D; see C10.
- The other 20 are the testers' own checks and repro expectations.
- About 300 `check()` steps ran in all.

**Three severity probes** (`tests/PersonaProbeTests.swift`, `SeverityProbes`) all pass:
- two different Google Docs pasted alone both carry over at an ordinary week change;
- both reach a later week that was saved ahead;
- two tasks of one name kept with Keep Both both carry over.

So C2 needs a later week that already holds its own same-named link.

**New or live:** I couldn't run the repros on 1.1.1, because they use 1.2's store API (`weekRollUp`, `placeParsedTask`, `offerDate`). So each cause's code was looked up in `release-1.1.1` with `git grep` / `git show`:
- `placeNextDates`, `isNamesake`, `keepDuplicates(of:in:)` and `dismissOfferedDate` don't exist there.
- `duplicateTaskIDs` grouping by `dayOfWeek`, Smart Add's `TypedDate.find(earliest: store.earliestExpiry)` and `hasOwnTitle` do.

## C1: a bill paid, then a cycle without opening the app: the next one never comes
- **Checks:** 2 failed, both Rosa repros: `reproSkippedBillAfterAGap` (the bill's dates are [2099-12-18, 2100-02-18]) and `reproNoReminderForNextOneWhileAway` (reminders: []). S4 saw the same thing on a payday.
- **Repro:** fails on the build tested. It's a UI path: a date and Every Month picked in the add row, checked off on its day, the app opened 33 days later.
- **Cause:**
  - `ChecklistStore.swift:1681`: `placeNextDates` places the next date `nextRepeatDate(onOrAfter: today)`, so every date between the last one and today is skipped ("dates the app wasn't opened for are skipped").
  - `markUnpaidBills` (1726) only marks the latest copy late, and that copy was paid.
  - The next one is placed only once the date before it has gone by and the app is opened. Until then it's shown (`withNextDates`) but not saved, so `expiryReminders` has no reminder for it.
- **Grade:** COLLISION. "Dates the app wasn't opened for are skipped" (`placeNextDates`' doc comment) against "an unpaid bill carries over, late, until it's checked off" (`isPastDue`, the conflicts study: a bill that ran out was a dealbreaker).
- **New in 1.2:** yes. Dates that repeat are 1.2 step 4.
- **Also affects:**
  - every date that repeats: a yearly birthday skipped after a year away (fine); Every 2 Weeks paydays after two weeks away;
  - Last Week's "back Jan 15";
  - Later.

## C2: a link alone carried into a later week that already holds a link alone from the same site is swallowed
- **Checks:** 2 failed in `reproNamesakeIgnoresLink` and 2 in Theo's S1 (steps 10 and 11).
- **Repro:** fails. It's a UI path: Return on a link alone this week, after Return on another doc alone in next week's page.
- **Cause:**
  - `ChecklistTask.isNamesake(of:as:)` (TaskLines.swift:22) matches by name, day and mode, and `Week.copy(of:comingAs:card:from:lines:)` takes a namesake as the copy.
  - A link alone is named for its site ("Google Docs"). Sites not worth asking (`TaskLink.isWorthAsking`), and any site while offline, keep that name.
  - The Duplicate mark groups by link (`duplicateTaskIDs`, Models.swift:1084).
  - Invariant 7 lets a namesake take a task's place, so it didn't catch this.
- **Grade:** BUG. The two "rules for one task" disagree: the Duplicate mark says two tasks with different links aren't the same, and the copy rule says they are. Last Week lists the swallowed task as neither carried over nor left behind, so it goes without a word.
- **New in 1.2:** yes. TaskLines is step 1 and links are step 3.
- **Also affects:** every sync path that asks "does this week already have it" (`Week.copy`): carry-over, repeating, following a saved later week, Bring.

## C3: a list's items with one name and different links: a saved later week's copy gets the first link for all
- **Checks:** 1 failed in `reproItemLinksFollowedByName` and 2 in Theo's S1.
- **Repro:** fails. It's a UI path: Return on a name and two Instagram links, Return on a task in next week, then paging back to it.
- **Cause:** `ChecklistStore.keepDuplicates(of:in:)` (2328–2338) builds the links by item title, so the first one wins, and writes them onto every item of that title. It runs from `following` and `followingRepeating`. The week-to-week `carriedCopy` keeps them right.
- **Grade:** BUG. A copy keeps each item's link (Models: `link`, "Copies keep it and follow it, like the name").
- **New in 1.2:** yes.
- **Also affects:**
  - Theo suspects `following` also drops items checked in the source by title, so checking one "Instagram" item would drop both from the later copy. Not tested.
  - Repeating lists of links (`followingRepeating`).

## C4: an ✕ on an offered date during a delete's Undo is taken back by that Undo
- **Checks:** 1 failed in `reproDismissOfferUndone` and 1 in Theo's S2 (step 8).
- **Repro:** fails.
- **Cause:** `dismissOfferedDate` (ChecklistStore.swift:1570) saves with `keepsUndo: true` but doesn't make the change in `weeksBeforeDelete` too, as a rename does (`changeInUndo`).
- **Grade:** BUG. CLAUDE.md, Undo: a change made while Undo shows either ends it or is made in its snapshot too.
- **New in 1.2:** yes.
- **Also affects:** `offerDate`, which has the same pattern but always comes right after an add, which ends the Undo.

## C5: Smart Add's "daily" in a Just this week card makes a repeating goal and turns Just this week off
- **Checks:** 2 failed in `reproSmartAddDailyGoalEndsJustThisWeek` and 1 in Grace's S5.
- **Repro:** fails. It's a UI path: Smart Add "Meditate 10 min daily" in a Just this week card.
- **Cause:** `finishSmartAdd` (TaskRowCard.swift:4161) uses the card's default mode (One-Time there) only when the words say no mode. "Daily" and "a day" say Repeating (`TaskTextHints.saysMode`). Adding a repeating task turns Just this week off (`keepCategory`, ChecklistStore.swift:2461). The note says "repeating goal" but nothing about the card.
- **Grade:** COLLISION. "A task in a Just this week card is One-Time" (Help) against "a goal from 'daily' repeats" (the goals studies, 2026-11-23/24) and "a repeating task turns Just this week off".
- **New in 1.2:** reached through 1.2's Day goals. `keepCategory` is from 1.1.
- **Also affects:** any Smart Add words that say Repeating or Carry Over in a Just this week card ("every Monday", "until done").

## C6: Last Week after a break: a week never opened counts a limit kept, and a carry-over goal is partway once per week
- **Checks:** 2 failed in `reproLastWeekAfterLeaveCountsUnopenedWeek`: "2 goals partway · 2 limits kept" for one goal and one limit.
- **Repro:** fails.
- **Cause:**
  - `weekRollUp` (WeekOverview.swift:290) adds every covered week's goals separately, and `LastWeekSheet.summary` counts the rows.
  - `goalIsKept` (Models.swift:517) counts a Week limit at 0 as kept.
  - The week was saved only because a dated task went there, so it holds copies of every repeating goal.
- **Grade:** COLLISION. "After a break Last Week covers every saved week since the last open" (the release study, 2026-11-26) against "a carry-over goal is one total across weeks" and "a limit not gone over is kept".
- **New in 1.2:** yes.
- **Also affects:** the summary's counts and the Goals rows after any break of two weeks or more.

## C7: a repeating list with every item ticked comes back checked off, and Last Week counts it done
- **Checks:** none failed. It's Grace's `probeFullyTickedRepeatingList`, which passes.
- **Grade:** SPEC SILENT. It may be intended under the user's rule (2026-11-26: a repeating list comes back with its checks). It also shows up as done in a week nobody touched.

## C8: a renamed later copy loses its name after its source is checked, the later week viewed, and unchecked
- **Checks:** 1 failed in the Rosa repro and 1 in Rosa's S3 (step 10).
- **Repro:** fails. Without the look at the later week in between, the name survives.
- **Cause:** `syncTasks` takes the untouched copy away when its source is done, then adds a fresh `carriedCopy` with the source's name when it's unchecked (ChecklistStore.swift:~2237).
- **Grade:** BUG, minor. "A copy renamed in its own week keeps that name" (`hasOwnTitle`).
- **New in 1.2:** probably not. `hasOwnTitle` and this sync are in 1.1.1.

## C9: a written date before the later week on screen isn't read
- **Checks:** 1 failed in the Rosa repro and 1 in Rosa's S3.
- **Cause:**
  - Smart Add reads written dates only from `store.earliestExpiry`, the viewed week's first day (ChecklistStore.swift:2021), as 1.1.1 did.
  - "Order gifts by Dec 15" typed on January's page is added to January with the words in its name and no date. The calendar picker can date it back.
- **Grade:** COLLISION, minor. "A one-time task's date goes back as well as ahead" (1.2) against Smart Add's earliest day (1.1). Nothing is lost: the words stay.
- **New in 1.2:** no. The bound is live.

## C10: two Rents due the same day aren't marked Duplicate (and invariants 6 and 9)
- **Checks:** 3 failed in `reproSameDayRentsNotMarked` and 4 in Rosa's S6. All 6 harness invariant failures are here.
- **Cause:** a dated copy carried into its date's week keeps no day (`dayOfWeek` nil), while the rent typed with that date gets its weekday. `duplicateTaskIDs` groups by day (Models.swift:1084), so they aren't marked, and Keep Both can't be reached on screen.
- **Grade:**
  - The missing mark is a BUG, minor and live (duplicates by day since 1.1).
  - Invariants 6 and 9 failing is a TEST ARTIFACT: the invariants allow no deliberate second line, and Rosa typed Rent twice on purpose. With two real tasks, listing both in Later is right.
- **New in 1.2:** no. Every Month in 1.2 makes the pair repeat.
