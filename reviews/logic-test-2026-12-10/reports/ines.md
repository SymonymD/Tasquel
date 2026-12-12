## Ines logic test report: Tasquel 1.3

I changed no app code. I only added `TasquelTests/PersonaInesTests.swift`.

**Last full run:** 13 tests ran, 12 failed, 1 passed, 220 issues recorded. The issues break down like this:
- Scenarios S1–S4: 3 + 127 + 17 + 16. Most of these repeat one of three findings: 107 are F5's "repeats without a date", 13 are the skip check (invariant 20, see Invariants) and 35 are "no meditate", which follows from F5.
- Typing matrix: 41, mostly false positives from `checkKept` (see Invariants).
- 8 repros: 7 fail; the snooze one passes.

### 1. Scenarios

**S1, Dec 30 → Jan 10 (resolutions night).** Ines added a Personal card and typed her 7 lines.
- She answered Hide Until on three tasks:
  - Book club: 1 Week Before. It moved to the week of Jan 4.
  - Haircut: Show Always.
  - Mom's birthday: Set Date, then 1 Month Before. It moved to the week of Feb 8.
- She left the food bank and the credit card unanswered.
- She gave the gym a 6:00 time with a 15-minute alert, and book club a 1 Day Before alert.
- Then she lived the days one by one: paid the card on Jan 1, logged meditate daily, re-typed the gym on Jan 4.
- Failures: the gym line (F1) and a `checkKept` false positive.
- Surprises:
  - "haircut every 30 days" is dated the day it's typed, and it's late the next day (F2).
  - The reminders list holds a Mar 13, 2101 reminder for Mom's birthday more than a year ahead.

**S2, Jan 11 → Feb 9.** Ines switched to Sunday weeks on Wed Jan 13, then made her changes of mind:
- Answered the food bank late (F3).
- Changed book club to Show Always in the calendar. That worked.
- Gave the meditate Day goal a Jan 31 Every Month date with Show Always (F5).
- Added a Money card and moved the card payment there with Move to… (this sets up F6).
- Skipped the gym for the week of Jan 31: Undo, then skipped again for real. Undo worked.
- Failures:
  - F4: Mom's birthday shows a week early under Sunday weeks.
  - F3: the food bank no longer asks, and the calendar's 1 Week Before doesn't move it.
  - F5: meditate is gone after Jan 31, with no next one, and later saved copies repeat with no date.
  - Invariant 20 on the skip.

**S3, away Feb 10 → Mar 3, then DST on Mar 14.**
- Last Week covered the weeks since she left.
- Book club (Feb 11), food bank (Feb 27) and haircut (Feb 28) came back late beside their next ones. Each has one next one, and none is in a week before its come-back week (invariant 23 held).
- The card payment due Mar 1 doesn't exist (F6).
- Alerts held across DST:
  - Book club's 1 Day Before alert came Mar 10 at 7 PM, and a tap on it found the task.
  - The gym's 5:45 alert is 10:45 UTC before the change and 09:45 UTC after it.
  - Mom's 9 AM alert on DST day is 13:00 UTC.

**S4, Mar 17 → Mar 31.** No new invariant failures. What she did and what happened:
- Food bank: last Saturday → 4th → last. Worked.
- Book club: re-dated to Tue Apr 13 on its weekday. Worked.
- Haircut: Every Month → Every Year (1 Month Before) → Every Month (Show Always), each in the same Set. Worked.
- Removed meditate's date.
- A new "water the plants first sunday…" made One-Time went to its date's week, still flagged as asking (the line is hidden while One-Time).
- A monthly line typed into a Just this week card turned the card off (F7).
- Delete and Undo, then relaunch: fine.

### 2. Findings

**F1. "gym mon wed fri 6am" becomes "Gym mon": a One-Time checkbox, Wed and Fri lost, gone next week.**
- What happened: it happens with Return, with ✨ and with every model answer shape. The same happens with "gym mon, wed, fri 6am" ("Gym mon, wed") and "gym Mon Wed Fri at 6am". Without the time, "gym mon wed fri" is correctly a Day goal on Mon/Wed/Fri, Repeating.
- Expected (spec): "'Gym Mon Wed Fri' (spaces only) is a list of days like 'Mon, Wed, Fri'".
- Repro: `reproGymDaysWithTime`.
- Likely cause: the new `TaskTextHints.dayBeforeTime` pattern (ParsedTask.swift:1138, new in 1.3) reads "fri 6am" as a one-time day before a time, and it wins over the day-list rule.
- Collision: yes, between "a day just before a time is the task's day" and "a list of days makes a Day goal". The list should win when there are two or more days.
- Certainty: high.

**F2. "haircut every 30 days" is late the day after it's typed.**
- What happened: it is dated today (Dec 30), Every Month. On Dec 31 it's "late" (an unpaid bill). The next one (Jan 30) sits beside it, and it stays late for months unless she checks it.
- Expected: designed as "from today" (SmartAddDatePhraseTests). For Ines, the first haircut is due in 30 days.
- Repro: `reproEvery30DaysLateNextDay`.
- Likely cause: the TypedDate.swift every-28–31-days rule (about line 460: `weekday == 0 ? today`, new 2026-12-09), combined with `markUnpaidBills` / `staysUntilDone`.
- Collision: yes. "every 30 days from today" against "an Every Month checkbox gone by is an unpaid bill / a Carry Over date is a deadline". Options:
  - Date the first one today + 30. Nothing is late at once.
  - Keep today. Every such line typed shows "late" the next day.
- Certainty: high.

**F3. An unanswered Hide Until question disappears when the week turns, and then can't be given its default.**
- What happened:
  - The food bank asked on Dec 30. Its carried copies don't take `asksHideUntil`, and past weeks hide the line, so from Jan 4 nothing asks.
  - In the calendar, 1 Week Before is already checked (it's the default), so `calendarPickAnswers` (Models.swift:1146) returns false. Nothing is saved and the task stays here until its date.
- Expected (spec): "kept until answered, saved, whatever is added meanwhile". Got: the question is lost after one week. The only workaround is Show Always, then 1 Week Before.
- Repro: `reproQuestionLostAtWeekTurn`.
- New in 1.3.
- Collision: yes. "Copies start without it" against "kept until answered" for a Carry Over task, whose copy is the one on screen. Options:
  - Carry the flag to carried copies.
  - Or treat a pick on an unanswered copy as an answer.
- Certainty: high.

**F4 (suspected collision b). After switching to Sunday weeks, a Hide Until move shows a week early.**
- What happened: Mom's birthday (Sun Mar 14, 1 Month Before, so back on Sun Feb 14) sat in the week of Mon Feb 8. `setWeekStartsOnSunday` shifts it to Sun Feb 7, while Hide Until now says the week of Sun Feb 14.
- Repro: `reproSundayWeeksMoveHideUntilEarly`.
- Likely cause: ChecklistStore.swift:793 (shift) and `keepDatesAfterWeekShift`, which leaves carry-over tasks dated after their week. Nothing re-applies the come-back week.
- New in 1.3. Low severity; only dates whose come-back day is a Sunday are affected.
- Certainty: high.

**F5. A weekly Repeating goal given a monthly date: gone after the date, no next one.**
- What happened:
  - Meditate (Repeating Day goal) given Jan 31 Every Month, Show Always: from Feb 1 it's absent from every week, and Last Week calls it "ran out".
  - Copies in weeks saved ahead get the repeat with no date (invariant 5a, from the Set on).
  - Its copy in this week asks Hide Until.
- Expected (spec): the next one comes "in the same mode … weekly repeating … carrying over until its date".
- Repro: `reproRepeatingGoalMonthlyDate`.
- Likely cause:
  - `setDateRepeat`'s later-copy loop (ChecklistStore.swift:1892–1907; the dateless-copy branch dates from 1.2) sets the repeat on later copies, but `setTaskExpiry` dates only the viewed copy.
  - `placeNextDates` then takes the latest copy (dateless) as the head and drops the line (2021–2023), after clearing the due copies' repeats (2011–2019).
- Collision: yes, between weekly Repeating and a monthly date. Also, answering 1 Week Before here would move a daily habit out of this week.
- Certainty: high.

**F6. A bill moved to a new card loses its monthly repeat when a week is saved ahead.**
- What happened: Money was added on Jan 24 and the payment moved there. The week of Feb 14 had been saved earlier by Mom's Hide Until move, without a Money card. The next payment (Mar 1) silently never came, and she was away when it came due.
- Controls in the repro: Feb 1 is placed fine with no week saved ahead, and fine with no move. So it takes both.
- Repro: `reproBillInNewCardRepeatEnds`.
- Likely cause: `placeNextDates` → `addTask(toWeekStarting:categoryNamed:)` (ChecklistStore.swift:2048) fails on a saved week that lacks the card. Nothing syncs that week's cards first.
- Already live in 1.2, but 1.3's Hide Until moves save weeks a month ahead far more often.
- Collision: yes, with the spec's "where that week has no card of its name, the repeat ends". Here the card exists and isn't Just this week.
- Certainty: high.

**F7. A monthly line typed into a Just this week card turns the card off.**
- What happened: "pay parking first week of the month" in the Spring Trip card came in Carry Over (Apr 7, no repeat). The card stopped being Just this week and was carried to Mar 21 and Mar 28.
- Repro: `reproJustThisWeekMonthlyLine`.
- Likely cause: `placeParsedTask`'s "no card of its name there → carries over until then" fallback (ParsedTask.swift:178–185, `dateMode`), then `keepCategory`.
- Collision: yes, between "a carry-over task added to a Just this week card turns it off" and that fallback.
- Certainty: high, though Smart Add dropping the repeat in such a card may be intended.

**F8 (minor). Model shapes leave leftovers in names.**
- When the model takes the "7" of "7pm" as an amount, names come out as "book club pm", "Book Club at PM", "Food bank, , AM".
- "pay CC 1st week of every month" is due the 7th: "CC" isn't a bill word.

### 3. Spec silent (questions)

- Every Every Month checkbox is a "bill". Should a missed book club or food bank stay "late" forever?
- A birthday's reminder says "is due tomorrow". Should a birthday read as a deadline?
- Return doesn't read "meditate 10 min daily" ("daily" isn't a day), so it's added as typed. Intended?
- Should "One-Time" on a task that still asks keep `asksHideUntil` (true, line hidden)?
- A year-ahead saved week (Feb 13, 2101, made for Mom's next birthday) holds carried copies of everything. Intended?

### 4. Invariants

- **`checkKept` false positives:** it ignores a time goal's kind ("min", "minutes"), a Day goal's `goalWeekdays` ("mon wed fri") and "day" in "every day".
- **19 is too strict:** a copy given a new repeat in its own week asks Hide Until, and it should, since it's the task on screen.
- **20 reads a saved later week as saved:** the week after Jan 31 was saved before the gym existed and had no gym until it synced. It kept failing after Feb 7, when that week did have the gym copy. I couldn't explain that part; please judge it by hand. Suggest checking with `weekAsItWillBe`.
- **To add:** a line whose task repeats by date still has a date and a next one after its date (it would catch F5 and F6).

### 5. Coverage

Reached:
- Smart Add's weekday-of-month and week-of-month lines × Hide Until, with checkKept for every model shape.
- Hide Until × move × alerts and reminders; × Sunday weeks; × copies and the week turning.
- Next ones × 3 weeks away; unpaid bills × deadlines.
- Show Always × every 30 days; Move to… × next dates × weeks saved ahead.
- Skip with Undo; DST × alerts; calendar repeat kind changes with Hide Until; One-Time; Just this week; delete, Undo and relaunch.

Suspected collisions:
- (a) Did not happen: a snooze is dropped cleanly on a move.
- (b) Happened: F4.
- (c) Not covered: I didn't skip a task that also has a monthly date.
- (d) Held.
- (e) Happened: F2.
- (f) Held: Later and the rings match where tasks will be; rings mark dates only.

Not covered: no scenario where the real clock and the store's clock disagree.

### 6. Test file

`/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Ines/project/TasquelTests/PersonaInesTests.swift`

It has suite `PersonaInesTests` with 4 scenarios, the typing matrix and 8 repros.

My own helpers live inside `InesLife`: `describe`, `dump`, `whereIs`, `rings`, `copies`, `upcoming` and `inesSetDate`. `inesSetDate` is the harness's `setDate` by task rather than by name prefix, since a late copy comes first in the card.
