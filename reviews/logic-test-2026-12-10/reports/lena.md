## Lena's logic test: report (Tasquel 1.3, 2026-12-10)

The shared invariants never failed in any of my four scenarios. Every failure came from my own expectations or from the repros. I found 6 problems with repro tests (4 of them come from Skip This Week, new in 1.3) and 2 more from Smart Add.

### 1. Per scenario

Lena's scenarios overlap in time, so her life is one timeline with each event tagged by scenario. A test runs every event up to its scenario in date order, and runs checks only on its own scenario's events. Earlier scenarios' events are replayed with checks off, so nothing is counted twice.

- **S1, the family's week (Sep 30 → Oct 19).**
  - What she did:
    - A Repeating grocery list, checked in shopping order (the checked order is correct).
    - Soccer Tue and Thu, Repeating, 4:30 with a 15-minute alert. Tuesday had gone by, so it went to next week.
    - Mark Done from the Thursday alert.
    - Last Week each Monday; the list came back with its checks; Uncheck All; closing the card folds it.
    - Skipped soccer Tue (Skip, Undo, Skip). The alert went away and came back with Undo.
    - Snoozed Thursday's alert, then skipped: the snooze went too.
    - Saved next week ahead and skipped the list there, then added Butter to this week's list.
  - Failures: 2, both finding 1. At "S1 Oct 5, the week after the skip" and "S1 Oct 19", the list came back without Butter.
  - Last Week never listed a skipped task. The rating ask never came: no week reached 8 or more tasks.
- **S2, monthly kid things (Oct 1 → Oct 21).**
  - She typed PTA, scouts and piano, answered PTA's Hide Until with 1 Week Before (it stayed), and left piano unanswered.
  - She made Kids Just this week and turned it off the same day: PTA got Carry Over, its 1st-Tuesday repeat and its Hide Until choice back. She moved PTA to Home and back: intact.
  - PTA's next one, Nov 3, showed in Later and came back in the week of Oct 26.
  - Failures: 2, both the known "question goes away when its week rolls over" (piano).
  - Scouts: see finding 6.
  - Surprise: "piano lesson every 4 weeks" is dated today (Oct 1), Every Month on the 1st. Not checked off that day, it stays late forever beside each month's next one. By Dec 7, Kids holds three piano lessons (Oct 1, Nov 1, Dec 1).
- **S3, clients and Denver (Oct 22 → Nov 8).** No failures.
  - "Okafor logo draft by friday" became a Carry Over deadline on Fri Oct 23. It went late and carried over until checked.
  - Patel, dated with no mode picked, stayed here ("by then").
  - Reyes, One-Time and dated next week, moved there with a leaving row. Undo on that row removed it, and a week swipe ended the row (invariant 22 held).
  - The invoice's Custom… alert (Nov 2, 8:00) stayed correct through Denver and back, the Nov 1 DST change and the week rolling over. Switching it to 1 Day Before gave Nov 6 at 9:00. Soccer's Nov 3 alert stayed at 16:15 local.
  - Remove Date took the task's day.
- **S4, Thanksgiving ahead, Sunday weeks, away (Nov 10 → Dec 20).**
  - Failures: 1, finding 4.
  - Switched to Sunday weeks on Sunday Nov 15. Away Nov 24 → Dec 7 in one jump, then relaunched.
  - Last Week covered Nov 22–29. The December PTA (Dec 1, late) was there. The relaunch check passed.
  - The rename and new item on this week's list reached the Thanksgiving week's copy, even with an item checked there.
- **Typed lines** (11 lines × 7 model answers, by Return and by ✨): 16 failures.
  - 8 are finding 5.
  - 8 are a harness false positive: in "piano every **four** weeks", the word "four" was read into the repeat, but `checkKept` only counts digits as numbers (section 4).

### 2. Findings

**F1. An item added (or a rename, or a delete) after the list was skipped in a week saved ahead never reaches the weeks after the skip.**
- What happens: Butter, added Oct 5, is missing from the Oct 19 list and every list after it.
  - A rename this week comes back under the old name the week after the skip.
  - A list deleted this week (which should stop it repeating) comes back the week after the skip.
- Expected (spec): untouched copies follow their source; "a delete stops it repeating"; Skip only "takes the task out of this week".
- Repros:
  - `skipFreezesItems()` – Repro: an item added to this week's list after it was skipped in a week saved ahead is missing the week after the skip
  - `skipFreezesName()` – Repro: a list renamed this week comes back under its old name the week after a skip in a week saved ahead
  - `skipBringsBackDeleted()` – Repro: a repeating list deleted this week still comes back the week after a skip in a week saved ahead
- Cause:
  - In a later week, `skipThisWeek` (ChecklistStore.swift:3505–3523) records the skip as a dismissal of the source and stores a snapshot of the task.
  - The week after is built from `Week.withSkippedTasks` (Models.swift:1735), used at ChecklistStore.swift:1378 and :2724. That inserts the snapshot as it was when skipped, and nothing ever updates it.
  - Moving the source to another card has the same effect: the week after gets it back in the old card.
  - New in 1.3.
- Collision: Skip This Week ("as if it were here") against sync's "untouched copies follow or leave with their source".
- Confidence: high. Every step is a UI call.

**F2. A Repeating task with an Every Month date, skipped in the week of its date, ends for good: there's no next month.**
- Example: "Bring PTA snacks", Repeating on Tue, dated the 1st Tuesday, Every Month, skipped in the week of Oct 5. It never comes back, and Nov 3 is never placed.
- The control without the skip gets Nov 3 and Dec 1. Invariant 20 fails 3 times ("isn't back the week after").
- Repros:
  - `skipRepeatingMonthly()` – Repro: a Repeating task with an Every Month date, skipped in its date's week, never comes back: no next month
  - control: `repeatingMonthlyControl()`
- Cause:
  - The snapshot's date (Oct 6) is before the next week, so the expiry cutoff in `rollForwardCategories` drops it.
  - `placeNextDates` and `nextDateHeads` read only the cards, not `skippedTasks`, so the line has no head.
  - New in 1.3.
- Collision: Skip against Next dates ("one next one … from the latest copy"). Two options:
  - Count a skipped task as its line's latest copy: Lena gets next month's.
  - Leave it: a skip silently cancels a monthly line.
- Confidence: high, though Repeating with an Every Month date is a less common setup.

**F3. A card made Just this week loses a task dated after the week before its date, and the monthly repeat ends with it.**
- Example: PTA (Nov 3, Show Always, in Kids during the week of Oct 26). Turning Kids to Just this week makes PTA One-Time, still dated Nov 3, which is after its week.
- On Nov 3, no Kids card and no PTA anywhere; no December meeting either.
- Repro: `justThisWeekDropsLaterDate()` – Repro: a card made Just this week with a monthly task dated next week loses the task before its date, and the month's repeat with it
- Cause:
  - `setCategoryThisWeekOnly` → `madeOneTime` (ChecklistStore.swift:3167, :3206) doesn't check dates.
  - Setting such a date in a Just this week card keeps the task Carry Over and the card coming back: `ChecklistTask.dateMode` (Models.swift:1195) and `thisWeekOnlyNote` (TaskOptionsPicker.swift:318), "this card will come back every week".
  - This is an older path, but 1.3's Every Month lines now reach it.
- Collision: Just this week ON ("nothing in it comes back") against a dated task "carries over until then, so this card will come back". Two options:
  - The switch keeps later-dated tasks Carry Over (or turns itself off): Lena keeps PTA.
  - Leave it: the task and its line vanish silently.
- Confidence: high.

**F4. On a Sunday, switching to Sunday weeks moves a skip in a week saved ahead six days later.**
- Example: soccer Tue Nov 24 was skipped for Thanksgiving week. After the switch, Thanksgiving week (Nov 22) has practice again, and Tue Dec 1's practice is skipped instead.
  - The day-pinned "Brine the turkey" correctly kept Wed Nov 25.
  - The saved week's items and checks ride along with it too.
  - Seen in the S4 log, no separate repro: PTA's and piano's Dec 1 next ones (Hide Until a week before) sat in the shifted week (Nov 29–Dec 5), so they showed only 2 days ahead instead of 7. Invariant 23 only checks "never earlier".
- Repro: `skipMovesWithSundayWeeks()` – Repro: soccer skipped in Thanksgiving week (saved ahead) is skipped the week after instead, once weeks start on Sunday (switched on a Sunday)
- Cause: `setWeekStartsOnSunday` (ChecklistStore.swift:784) shifts each week by +6 as the spec says. `keepDatesAfterWeekShift` re-dates tasks with a day or a date, but not `skippedTasks` or the source dismissal that goes with them. Skip is new in 1.3.
- Collision: the week-start change (whole weeks move by 6; dated and day tasks keep their real day) against a skip as a record of one week.
- Confidence: high. Invariant 20 can't see this, since the record moves consistently with the week.

**F5. Smart Add drops the days when a time follows them.**
- "soccer practice tues thurs 4:30pm" becomes "Soccer practice": One-Time, 16:30, no day and no planned days. The days are in no field.
- Without the time it works: "soccer practice tues thurs" is a Day goal on Tue/Thu.
- Same with:
  - "tue thu 4:30pm"
  - "gym mon wed fri 6am" → "Gym mon"
  - "Tue, Thu 4:30pm" → "Soccer practice Tue"
  - "tues and thurs at 4:30" → "Soccer practice tues and"
- It happens with every model answer.
- Repro: `soccerDaysLost()` – Repro: “soccer practice tues thurs 4:30pm” loses Tuesday and Thursday
- Cause:
  - The list rule needs the days to end the words (`weekdayListPatterns`, ParsedTask.swift:1021, `weekdayList + \s*$`).
  - The one-day rule allows a time after the day (`endOrTime`, ParsedTask.swift:866).
  - The list rule is older; reading the time out of the name is new in 1.3 (`timeOfDayFound`).
  - This is not the known "Practice 3:30pm weekdays", where the time comes before the days.
- Confidence: high.

**F6. "scouts 2nd and 4th monday" lands on the 1st Monday, once.**
- She gets "Scouts 2nd and 4th": One-Time, Monday, put in the week of Oct 5 (the 1st Monday, as Monday had gone by), and gone after it.
- "Scouts every 2nd monday and 4th monday" becomes "Scouts and 4th", Every 2 Weeks from Oct 5. That gives Oct 5, 19, Nov 2…, never the 12th or the 26th.
- The spec deliberately leaves two-a-month phrases to "the other rules", and those give wrong dates with no word to the user.
- Repro: `scoutsWrongMonday()` – Repro: “scouts 2nd and 4th monday” is dated the 1st Monday, once
- Confidence: high that it happens. Whether it's a bug or follows the spec is the developer's call.

**Smaller:**
- `Week.displayTitle` defaults to `Date()` (Models.swift:1772, used by ContentView.swift:2196 and :2764). With the store in 2099 the current week reads "Week of Oct 5, 2099". This only matters with `-demoToday` in another year.
- Harness gap: `showAddedElsewhere()` does nothing for new tasks. Only the add row sets `store.addedElsewhere` (TaskRowCard.swift:5009); the store never does.

### 3. Spec silent
- A skip takes the task out of the week's count, so skipping unfinished tasks raises the done share the rating ask reads. Should it?
- Should "every 4 weeks" mean today, then the same day each month? Or 4 weeks from today, every 4 weeks?
- A late Every Month lesson piles up month after month ("piano lesson" ×3 in Dec 7's Last Week). Is that intended for things that aren't bills?

### 4. Invariants
- `checkKept` should count number words ("four", "two") as numbers when the task has a repeat or a goal. This one heuristic caused 8 false failures.
- Invariant 20 is too strict for a skipped task whose date is in its own week: it would rightly not come back. It should instead require the line's next date, which would catch F2 directly.
- Add: "a skip stays on the calendar day it was made for across a week-start change" (F4).
- Add: "in a Just this week card, no task is dated after its week" (F3).
- None of the coordinator's two invariant-12 false failures came up in my runs.

### 5. Coverage
- Reached:
  - Skip This Week with: a week saved ahead and sync, Undo, alerts, snooze, Mark Done, Last Week, the rating ask, Uncheck All and checked order, the Sunday-week switch, Every Month.
  - Every Month on its weekday with: Hide Until, Just this week, Move to….
  - Other pairs: "by then" with One-Time moves, Undo, the leaving row and a week swipe; deadlines with flying to Denver; Custom… and 1 Day Before alerts with DST, the week rolling over and Sunday weeks; Remove Date with a day; a gap of more than one week with Last Week and the December next one; relaunch.
- Not reached: Hide Until's move into a Just this week card's week; Skip with Hide Until's question; Search beyond what the invariant checks; cancel links; goals beyond the typed lines.
- Suspected collisions from the brief:
  - (a) Happened (F1).
  - (b) A skipped task isn't counted; the rating ask never came, so it was never tipped.
  - (c) Held.
  - (d) Held.
  - (e) Happened (F3) when PTA's date was after the week; on and off in the same week held.
  - (f) Held: the copy in the Custom… alert's week decides, through the rollover and Sunday weeks.

### 6. Test file and last run
`/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Lena/project/TasquelTests/PersonaLenaTests.swift`, in two suites:
- `PersonaLenaTests`: 4 scenarios and the typed lines.
- `PersonaLenaRepros`: 8 repros and 3 probes, one of them a control.

Last full run: **16 tests, 37 issues, 12 tests failed.**

| Test | Issues |
|---|---|
| S1 | 2 |
| S2 | 2 (known) |
| S3 | 0 (passed) |
| S4 | 1 |
| Typed lines | 16 (8 F5, 8 harness false positives) |
| Repros (all failing on the bug) | 16 |

The probes and the control passed. The run's .xcresult bundles were deleted.
