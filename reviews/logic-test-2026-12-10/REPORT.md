# Tasquel 1.3 logic test: 2026-12-10

**What was tested:** 1.3's newest rules against each other and against the older ones:
- Every Month on its weekday, with Hide Until;
- Skip This Week;
- "by then" dates and Carry Over deadlines;
- alerts a day or a week before, Custom… alerts, and an own alert replacing Settings' reminder;
- the screen staying put, and Remove Date taking its day;
- "every 30 days".

**Build:** `release-1.3` at f52ac0e plus the uncommitted 1.3 work through today.

**Why:** 1.3 is the last update for a while, and the logic should be right before the New Year's resolution crowd arrives.

## How it was tested
- **3 persona testers.** Each wrote scenario tests of the data layer (`ChecklistStore`) with a fake clock, playing three to four months:
  - **Ines**, a product manager with New Year's resolutions, from Dec 30 to March. She types the same lines every way people do, is away Feb 10 → Mar 3, and lives through the spring DST change.
  - **Desmond**, a small landlord paying a duplex's bills, from Nov 18 to March. He pays early, late and not at all, flies to Phoenix, and is away over New Year's.
  - **Lena**, a freelance designer and parent, from Sep 30 to December. She has a repeating grocery list, soccer and PTA, skips weeks, flies to Denver, lives through the fall DST change, and is away over Thanksgiving.
- **The invariants**, checked after every step on every saved week, the week on screen and the page beside it:
  - IDs unique; caps (pins);
  - one next one per line of a date that repeats, never before its Hide Until week;
  - a place in the month only with Every Month on its weekday, and the date really is that place;
  - Hide Until choices only where the repeat offers them; the question never on a copy;
  - a skipped task out of its week and back the week after;
  - no Settings reminder for a task with its own alert;
  - leaving rows on the week on screen;
  - alerts and reminders as the spec says;
  - typed words kept (the Diaz check: every word ends up in the name or a field, by Return, by ✨ and with each shape of model answer);
  - everything the same after a relaunch.
- **I re-ran all three testers' tests together** in one fresh copy: 41 tests, 284 failed checks. Those are the same counts the testers reported (Ines 220, Desmond 27, Lena 37), so every finding below came back.
- **New or live:** settled by running the same store calls on `release-1.2` (8fd396f), and by reading 1.2's code.
- **Baseline:** the Dec 7 and Nov 29 persona tests (66 tests) re-ran against today's code. **Nothing came back.** 13 checks fail on purpose: they expect the old rules from before the deadline and own-alert changes of Dec 8.

**Tests:** `tests/` holds the harness (`LogicTestHarness.swift`, `LogicTest13Harness.swift`, `LogicTest13LateHarness.swift`), the persona files (`PersonaInesTests.swift`, `PersonaDesmondTests.swift`, `PersonaLenaTests.swift`) and `ZZLiveCheckTests.swift` (the 1.2 comparison). The persona files include repro tests for every finding. The plan, invariants and matrix are in `plan.md`; the cause-by-cause checks are in `verification-notes.md`.

## Fix before submitting
1. **A date that repeats can end without a next one, or with the wrong one, when a later week was saved before the change.** (older: live since 1.2, likelier in 1.3)
   - What triggers it, when a later week is already saved:
     - a date changed or moved in the month (Desmond's water bill moved to the 4th Friday);
     - a weekly task given a monthly date (Ines's meditate goal);
     - a bill moved into a card that week doesn't have (Ines's card payment, moved to a new Money card).
   - What happens: the next one never comes, the later saved copies repeat with no date, and Settings reminds of a date that's gone.
   - Hide Until makes this likelier: its moves save weeks from one week to a year ahead.
   - Cause: `ChecklistStore.swift:1996` (`placeNextDates`) and `:2144` (`nextDateHeads`) pick each line's latest copy from the weeks as they were saved, not as they'll be once caught up.
     - `setDateRepeat` (`:1872`) writes the repeat onto later copies but not the date.
     - `addTask(_:toWeekStarting:categoryNamed:)` (`:2048`) fails when the saved week lacks the card.
   - Fix: read later weeks as they will be (`caughtUp`, which `previewWeek` already uses), and add a missing card as a final sync does.
   - Also affects: Later in the drop-down, the calendar's rings, reminders ahead, and Last Week ("ran out").
   - Repros:
     - `PersonaDesmondRepros` "the 4th Friday picked in the calendar…" and "a later week saved before an own alert was set…";
     - `PersonaInesTests` "a weekly Repeating goal given a monthly date…" and "a bill moved to a new card…".
   - Found by Ines (147 checks) and Desmond (5).
2. **Next year's property tax gets no reminder at all.** (new)
   - Its Custom… alert (Dec 8, 2099) is copied onto next year's date unchanged.
   - An own alert, even one a year gone by, stops Settings' reminder.
   - Cause: `ChecklistStore.swift:2056` (`nextOne`) copies `alertAt`; `Models.swift:604` (`hasOwnAlert`) counts any `alertAt`.
   - Fix: move `alertAt` by as many days as the date moves (or drop it), and count it only while it's still to come.
   - Also affects: the next one shown ahead (`withNextDates`).
   - Repros: `PersonaDesmondRepros` "a Custom… alert gone by leaves next year's property tax with no reminder at all", and its Hide Until twin.
   - Found by Desmond.
3. **"gym mon wed fri 6am" loses Wednesday and Friday.** (new: worse than 1.2)
   - It becomes a One-Time "Gym mon" at 6:00.
   - 1.2 kept the words ("Gym mon wed 6am"). Without the time it's right: a Day goal on Mon, Wed, Fri.
   - Other examples: "soccer practice tue thu 4:30pm" becomes "Soccer practice Tue"; "tues and thurs at 4:30" becomes "Soccer practice tues and".
   - Cause: `ParsedTask.swift:1021` (`weekdayListPatterns`) needs the list of days to end the words, while 1.3's `dayBeforeTime` (`:1138`) lets a single day be followed by a time.
   - Fix: give the list the same time ending (`endOrTime`), tried before the single day.
   - Repros: `PersonaInesTests` "“gym mon wed fri 6am” becomes a One-Time checkbox…" and `PersonaLenaRepros` `soccerDaysLost()`.
   - Found by Ines and Lena (48 checks).
4. **A list skipped in a week saved ahead is frozen.** (new)
   - Items added this week, a rename, a move or even a delete never reach the weeks after the skipped one.
   - Lena's Butter is missing for good, the old name comes back, and a deleted list comes back.
   - Cause: `ChecklistStore.swift:3505` (`skipThisWeek`) keeps a snapshot of the task, and the week after is built from it (`Models.swift:1735`, `withSkippedTasks`).
   - Fix: keep which line is skipped, not a copy of it. Build the week after from the source as it is now, and let a delete or move end the skip.
   - Repros: `PersonaLenaRepros` `skipFreezesItems()`, `skipFreezesName()`, `skipBringsBackDeleted()`.
   - Found by Lena.
5. **Skipping a Repeating task with an Every Month date, in that date's week, ends it for good.** (new)
   - Example: PTA snacks on the 1st Tuesday, skipped in October, never comes in November.
   - Cause: the snapshot's date is gone by the week after, and `placeNextDates` and `nextDateHeads` never look at skipped tasks.
   - Fix: with 4, count a skipped task in its line's next date.
   - Repro: `PersonaLenaRepros` `skipRepeatingMonthly()` (control: `repeatingMonthlyControl()`).
   - Found by Lena.
6. **Switching to Sunday weeks leaves a skip and a Hide Until move a week off.** (new)
   - A skip in a saved week lands six days later, and skips the wrong week.
   - A birthday hidden until 1 Month Before shows a week early.
   - Cause: `ChecklistStore.swift:784` shifts every week by six days. `keepDatesAfterWeekShift` re-files tasks by their day or date, but not `skippedTasks`, nor a task placed by its Hide Until week.
   - Fix: move skips with their week's days, and place a Hide Until task by its come-back week again.
   - Repros: `PersonaInesTests` "after Sunday weeks, a birthday Hide Until moved…", `PersonaLenaRepros` `skipMovesWithSundayWeeks()`.
   - Found by Ines and Lena.

## Decisions needed (two rules collide)
7. **An unanswered Hide Until question goes away when the week turns.** Then the calendar can't give the answer either: its 1 Week Before is already checked (the default), so picking it saves nothing and the task doesn't move. Desmond's late rent and Ines's food bank both lost it.
   - The rules: "kept until answered, … whatever is added meanwhile" meets "copies start without it".
   - (a) A carried copy takes the question until it's answered.
   - (b) It ends with its week, as now.
   - Recommended: (a), since a bill left unpaid carries for weeks. Either way, the calendar's checked default should apply when nothing is saved.
8. **A later Hide Until choice never brings a task back.** Desmond's insurance, made Every Month with 1 Week Before, moved ahead. Made Every Year with 1 Month Before again, it stayed hidden. Show Always didn't bring it back either.
   - The rules: "this week or a gone-by week, it stays" meets Show Always's "into the current week as soon as the one before has gone by".
   - (a) A choice that comes back sooner brings the task back to its new week (this week at the earliest).
   - (b) Moves only go ahead, as now.
   - Recommended: (a). Show Always that doesn't show reads as broken.
9. **"haircut every 30 days" is due the day it's typed, so it's late tomorrow.** A late one stays beside each next one: Lena had three piano lessons by Dec 7.
   - The rules: "every 30 days … from today" meets "a Carry Over task's date is a deadline", and an unchecked Every Month checkbox counts as an unpaid bill.
   - (a) The first date is one period on (30 days, 4 weeks), so Hide Until shows it the week before.
   - (b) Today, as now.
   - Recommended: (a).
10. **Just this week and a date after the week.**
    - Turning Just this week on makes a task dated later One-Time, so it's gone after the week, with its line (Lena's parking).
    - The other way, a monthly line typed into such a card carries over, which turns the card off, and Smart Add drops its repeat.
    - The rules: "On: its carry-over and repeating tasks become one-time" meets "a date after this week says the card will come back every week".
    - (a) A task dated after the week keeps the card from being just this week, as a carry-over task added to it already does (the switch says why), and its repeat is kept.
    - (b) As now.
    - Recommended: (a).
11. **"scouts 2nd and 4th monday" gets a wrong date without a word.** It becomes One-Time on the coming 1st Monday, named "Scouts 2nd and 4th". "every 2nd monday and 4th monday" becomes Every 2 Weeks.
    - The rule: the design leaves two weekdays a month to the other rules.
    - (a) Add it as typed, with no date ("· set up from your words").
    - (b) Make two Every Month lines.
    - (c) As now.
    - Recommended: (a) for 1.3, (b) later.

## For later (already in the live version, or known)
- The week's title reads the real clock (`Models.swift:1772`), so with Debug `-demoToday` in another year it shows a year. It's known since Dec 7, and a phone's clock is real anyway.
- Known and parked: answering Hide Until on a later week's saved copy, then on this week's source, leaves two lines of one task repeating in the target week. The Hide Until build found it (the plan's ledger).
- Still open from Dec 7: `LogicTest12FixTests` 7 (a renamed copy with a week saved in between).

## Spec silent
- Should a snooze follow its task when Hide Until moves the task? Now the snooze is dropped.
- Should Smart Add keep a capitalised name the model changed? In a stub answer, "Fix Diaz faucet" became "Fix Dias faucet".
- Every Every Month checkbox counts as a bill (late when unchecked, carried until checked). Is that right for a haircut, book club or a piano lesson? A late one that isn't a bill piles up beside each next one.
- A birthday's reminder says "is due tomorrow", because a Carry Over date is a deadline. Should it?
- A skipped task leaves the week's count, so a skip raises the done share the rating ask reads. Should it?
- A Hide Until move a year ahead (Mom's birthday) saves that week, which then holds copies of everything that carries or repeats. Should a far move wait in the week's preview instead?

## Checked and fine
- Typed bills and resolutions got their dates right:
  - "first week of the month" rents and mortgage on the 1st;
  - the water bill's last Friday;
  - the property tax and insurance offered as Every Year;
  - book club's 2nd Thursday, the food bank's last Saturday, Mom's birthday.
- Hide Until: 1 Week Before, 1 Month Before and Show Always moved or kept tasks as the spec says. After a three-week gap and DST, each line had one next one, none before its come-back week (invariant 23 held).
- Alerts:
  - a Custom… alert held through Denver and back, the fall DST change and the week's turn;
  - a 1 Day Before alert came on time across the spring DST change, and a tap found its task;
  - Remind Me Tomorrow and Mark Done worked.
- Deadlines: an unpaid water bill went late and carried; Carry Over dates stayed late until checked off.
- "By then" dates carried over here; One-Time dates moved to their week with a leaving row. Undo on the row and a week swipe ended it (invariant 22).
- Skip This Week in the current week, with Undo, then for real: back the week after.
- Remove Date took its day.
- Move to… for a bill, Uncheck All and the checked order on a skipped list's next week, the fold.
- Last Week after every gap covered every week since.
- Every relaunch check passed.

## Not covered
- Hide Until with cancel links and pins; Skip This Week with holiday ends; holiday ends, cancel links and the app icon beyond what the baseline re-ran.
- Anything only the screen shows: the slide away, the pop-ups, the Hide Until line's layout, VoiceOver.
- The on-device model: no phone was connected, so its answers were stubs in the Diaz shapes, not recordings.

## Limits
- The testers are AI playing personas through the data layer, not people. They test the rules, not the screen.
- They call the store as the controls do, as far as they could read it. A control that calls something else is a gap.
- The fake clock covers the store. These still read the real date or locale: the holiday look, a notification's fallback moment, the week's title, and which holidays `TypedDate` knows.
- Only the scenarios played were tested; the cells left out are listed above.

## Status
Fixed on 2026-12-10, at the user's picks: 1–6, and (a) for 8, 9 and 10. Each fix started from a failing test in `TasquelTests/LogicTest13LateFixTests.swift` (26 tests). The full unit suite passes: 928 tests, with the one known issue.

**Persona tests, re-run in a fresh copy of the fixed project: 284 issues before, 44 after.**

| Cause | Before | After |
|---|---|---|
| 1. Later saved weeks read as stored | 152 | 0 |
| 2. A Custom… alert on the next date | 4 | 1, by design (the trash bill's alert was spent before Hide Until moved it) |
| 3. Days before a time | 48 | 0 |
| 4. A skip freezes the task | 7 | 0 |
| 5. A skip ends a monthly line | 4 | 0 |
| 6. Sunday weeks: skips, Hide Until moves | 5 | 0 |
| 7. An unanswered question at the week's turn | 9 | 9, waiting for the user |
| 8. A sooner Hide Until choice | 2 | 0 |
| 9. Every 30 days due today | 1 | 0 |
| 10. Just this week and a later date | 5 | 0 |
| 11. Two a month | 1 | 1, waiting for the user |
| The week's title by the real clock | 1 | 1, for later |
| Harness: typed words in fields it doesn't read (time units, "every four weeks", the model's names) | 25 | 25 |
| Harness: invariant 12 on snoozed Custom… alerts and raw saved weeks | 6 | 6 |
| Harness: invariant 20 on a raw saved week | 13 | 0 |
| Harness: invariant 19 on a copy given a new repeat | 1 | 1 |

(Four checks first counted under 1 are counted under 7 here: piano's lost question, and the calendar's 1 Week Before for rent A and the food bank, which is decision 7's calendar default.)

**Each fix, and what it also touched:**
1. `placeNextDates` catches every later saved week up first (`catchUpSavedWeeks`, which saves). `nextDateHeads` reads later saved weeks as they will be. `setDateRepeat` takes the new date: a later copy with no date gets no repeat, and one with another date repeats by its own. Also: reminders ahead, and the next ones shown in later weeks. Found by the re-run and fixed: a head read from a caught-up copy took a new ID each time, so reminders' IDs, and those of next ones shown ahead, changed on every change. It now takes its line's ID.
2. `nextOne` and `withNextDates` move a Custom… alert by as many days as the date (`ChecklistStore.alertAt`).
3. A list of days before a time is days (`weekdayListPatterns`). Found by the re-run and fixed: a model's list of the days and the time ("wed", "fri", "6am") is days too (`dropInvented`).
4. Sync updates a skipped task from its source (`followingRepeating`, its card by name); a delete, or a mode no longer Repeating, ends the skip.
5. `placeNextDates` and `nextDateHeads` read skipped tasks.
6. `keepSkipsAfterWeekShift`: a skip keeps its day; the week holding that day now has its copy skipped, and the week the skip moved with gets the task back. `keepDatesAfterWeekShift`: a later week's own task in its come-back week keeps that week, taking its own untouched copy's place.
8a. `hideUntilWeek(of:)`: the week a choice puts a task in, this week at the earliest; `setHideUntil` moves it ahead or back, and the row's slide reads the same rule.
9a. "Every 28–31 days" and "every 4 weeks" with no weekday start one period on. Not changed: "cut hair monthly", with no day, is still dated today, the same due-today shape. It wasn't in the pick.
10a. `keepsCardFromThisWeekOnly`: a task (not One-Time) dated after the week, still to do or repeating, keeps the switch off. The switch is dimmed, and the card's edit-mode note names the task. A line typed into such a card keeps its repeat (the card turns off, as for any carry-over task). **Beyond the pick, for the user to confirm:** Move to… of such a task into a Just this week card turns the card off and keeps the task's mode (it made it One-Time, gone after the week).

**Tests updated to a rule changed on purpose:**
- `MonthlyWeekdayTests.copiesTakeAndLoseThePlace` (1);
- `ConflictsStudyTests.nextDatesShowAhead` (1: March's unpaid bill stays, late, beside April's);
- `SmartAddDatePhraseTests.everyFewDays` and `cutHairEndToEnd` (9a);
- `HideUntilTests.justThisWeekCardKeepsIt`, now `noCardLaterKeepsIt` (10a);
- in `tests/`: Desmond's next-year tax reminder (scenario 3 and `customAlertCopiedToNextYear`, 2), and Ines's `reproJustThisWeekMonthlyLine` (10a).

**Harness changes:**
- `checkKept` counts a Day goal's planned days as kept.
- Invariant 20 doesn't expect a skipped task back the week after when its date ends before then.

**On screen:** the UI tests for Just this week and Hide Until (`ThisWeekOnlyUITests`, `MonthlyWeekdayUITests`, `testJustThisWeekChipFitsAtLargestText`, 13 tests) pass on iOS 26.3. Installed on the phone (Debug), and the stack check passed (`-demoData -demoGoalsAndLinks -demoOpenCards`: still running, no new crash log).

**Still open:** decisions 7 and 11; the week's title reading the real clock; "monthly" with no day dated today.
