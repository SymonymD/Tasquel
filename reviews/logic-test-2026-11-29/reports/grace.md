## Grace (logic test, Tasquel 1.2 build 16): report

No invariant failed in any scenario. I found two collisions that need fixing and one that may be intended. Test file: `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/logic-test/Grace/project/TasquelTests/PersonaGraceTests.swift`. No app code was changed.

### 1. Per scenario

1. **Goals across the DST Sunday, logged at night** (Wed Mar 4 to Mon Mar 9 00:00).
   - Grace added these goals and made them Repeating where Smart Add hadn't:
     - Smart Add: "Water 8 glasses a day" (a Day goal), "Screen time no more than 2 hours a day" (a Day limit), "Gym 3x per week" (a Week goal), "Takeout no more than 2 times this week" (a Week limit; it came out One-Time).
     - Typed with picks: "Read", a Repeating goal of 100 pages.
   - She logged with + and typed amounts on Thursday at 21:00, Friday at 22:00, Saturday at 23:00, Sunday at 00:00, Sunday at 02:00 (which became 03:00 EDT) and Sunday at 23:00.
   - Amounts stayed on the right days across the change of clocks: Saturday 8, Sunday 3.
   - Last Week on Monday was right: Gym met; Water (2 of its 5 open days) and Read 70/100 partway; Takeout kept; Screen time over. The new week's copies started at zero.
   - Nothing failed.
2. **The standing grocery list** (Mon Mar 9 to Mon Mar 16).
   - A Repeating list of 5 items, 3 ticked. It came back the next week with its checks, and she unticked items one by one.
   - She paged ahead and added a task, which saved the week of Mar 23. That week's untouched copy took this week's check changes, a new item and a deleted item.
   - A tick made in the later week stayed its own afterwards (`checksChangedHere`), through its final sync and a week-start shift.
   - Nothing failed.
3. **Sunday weeks mid-month.**
   - Water logged Mon–Thu, Gym 1 of 3, and "Course module 3" (Carry Over, Friday).
   - Thu Mar 19: switched to Sunday weeks. Day amounts, totals and the Friday day were all kept, and she logged more.
   - Sun Mar 22: Last Week covered the Sunday week of Mar 15 and carried Course module 3 over.
   - Tue Mar 24: switched back to Monday weeks. Totals were kept, Sunday Mar 22's 8 glasses were kept by date (the known `goalOffWeekProgress` design) and last week still showed 5 days met.
   - Nothing failed. I kept the module's day inside its week to stay off F3.
4. **Three weeks' leave** (last open Fri Mar 27, back Mon Apr 20).
   - Before leaving she added:
     - "CPR recertification April 14 every year" (Smart Add, then Set Date), which went into the week of Apr 13 and saved it early.
     - "Practice CPR 4 hours by April 10", a Carry Over goal with a deadline.
     - "Run", a Carry Over goal of 20 miles dated Apr 30, Every Month.
   - On her return:
     - CPR is listed as ran out, back Apr 14 2100. The next one was placed in a saved week of 2100-04-12.
     - Later lists Run (Apr 30) and CPR (Apr 14 2100).
     - Run's 9 miles came along.
   - No check failed. What surprised me: Last Week counted the week of Apr 13, which she never opened, as if she had used it. That is finding 2.
5. **"Night shifts", a Just this week card.**
   - Smart Add "Caffeine no more than 3 cups a day" quietly turned Just this week off: the card came back next week. That is finding 1.
   - She ticked the chip on again, logged amounts, then turned it off on Thursday. The tasks got their modes back with their amounts, and the card came back next week with its goals and the unchecked part of the list.
   - One expectation failed, my own: the card was still Just this week after its Smart Adds.
6. **Undo.**
   - Deleting Water (6 glasses logged) and then logging Gym ended the Undo, as the spec says ("any other save ends it").
   - Deleting the grocery list in the saved week of May 4, then Undo, brought it back, and it was still there after a relaunch.
   - Nothing failed.

### 2. Findings

**Finding 1: "Meditate 10 min daily" in a Just this week card makes the card come back next week**
- **What happens:** Grace makes a "Night shifts" card for just this week. She Smart Adds "Meditate 10 min daily" or "Caffeine no more than 3 cups a day", and the card silently stops being Just this week. Next week it's back with those goals.
- **Expected:** Help says One-Time is "so is a task in a Just this week card", and the add row's default there is One-Time. What I got: a Repeating Day goal, and `isThisWeekOnly` off. The add note says "repeating goal" but nothing about the card.
- **Repro:** `Repro: Smart Add “Meditate 10 min daily” in a Just this week card quietly turns Just this week off`
- **Cause (my guess):**
  - `finishSmartAdd` (TaskRowCard.swift:4161–4165) applies the card's default mode only when the words say no mode. "daily" and "a day" say Repeating (`TaskTextHints.saysMode` and `hasScheduleCue`, `dailyAmount`, ParsedTask.swift:771–787).
  - `addTask(_:categoryID:)` then calls `keepCategory` (ChecklistStore.swift:2688 → 2461), which turns Just this week off.
  - New in 1.2: Smart Add's Day goals and limits from "a day" and "daily" come from the goals studies of 2026-11-23/24. `keepCategory` dates from 1.1.
- **A collision:** "A Day goal from words like 'daily' is Repeating" against "a task in a Just this week card is One-Time / adding a repeating task turns it off". The options for Grace:
  - The card's One-Time wins in a Just this week card. Her nightly meditation counts per day for this week only, which is what she meant.
  - Or the words win, and the add note says the card will now come back every week.
- **How sure:** High. The harness's `smartAdd` mirrors `finishSmartAdd` with nothing picked (rules only). Apple Intelligence on a phone would likely give the same mode.

**Finding 2: after leave, Last Week counts a week she never opened, and one carry-over goal twice**
- **What happens:** Back from three weeks away, Last Week's summary said "2 goals partway · 2 limits kept" for one goal and one limit. The second limit "kept" was a week of leave where nothing was logged. In scenario 4 it also listed Water from the week of Apr 13 among its Day goals, which adds 7 days needed to its "days hit" count.
- **Expected:** one row per thing she did. What I got:
  - A carry-over goal ("counts until done, a total across weeks") counted partway once per covered week, each copy with the same 9 miles.
  - A repeating Week limit at 0 in a week saved only because a dated task went there, counted as kept.
- **Repro:** `Repro: back from three weeks' leave, Last Week counts a week she never opened: a limit kept and a carry-over goal partway twice`. Output: "2 goals partway · 2 limits kept · 1 carried over · 1 left behind".
- **Cause (my guess):**
  - `weekRollUp` (WeekOverview.swift:290) adds every covered week's goals separately, and `LastWeekSheet.summary` (LastWeekSheet.swift:322) counts those rows.
  - `goalIsKept` (Models.swift:517) counts a Week limit total of 0 as kept.
  - New in 1.2: `rollUpWeeks` covering several weeks (release study, 2026-11-26) and limits.
- **A collision** of four rules:
  - Last Week after a break covers every saved week since the last open.
  - A task dated after its week goes into its date's week, saving that week early with copies of the repeating goals.
  - A Week limit's total no more than its most is kept.
  - A carry-over goal is one total across weeks.

  Options:
  - (a) Count a carry-over goal's line once, at its latest copy.
  - (b) Leave out repeating goal copies with nothing logged in weeks the app wasn't opened in.
  - (c) Keep it as it is, with inflated counts after every break.
- **How sure:** High. These are store calls as the UI makes them. It needs Last Week to have opened once before the break, which is normal.

**Finding 3 (maybe intended): a fully ticked repeating list comes back already done**
- **What happens:** with every item ticked, the list comes back next week checked off (✓). Next Monday, Last Week lists it as Done for a week she never touched. The drop-down never lists it.
- **Test:** `Probe: a repeating list with every item ticked comes back next week checked off, and Last Week counts it done`. It passes; it's a probe, not a failing repro.
- **A collision:** "a repeating list comes back with its checks" (the user, 2026-11-26, new in 1.2), plus "a list checks itself off when all its items are", against Last Week's "Done = checked off that week".

### 3. Spec silent: questions
- A Week limit with nothing logged is "kept", but a Day limit's day needs something logged to count as kept. Is that meant?
- "Takeout no more than 2 times this week" comes out One-Time because of "this week". Should a limit's "this week" mean the limit's period rather than the mode?
- With VoiceOver, Undo "stays until the next change". A new week at midnight ends it (`ensureWeekExists` calls `save()`), but a new day in the same week doesn't. Is that intended? (`Probe: with VoiceOver on, Undo stays…`)
- A yearly date's next one saves a week 51 weeks ahead (2100-04-12), which holds copies of every repeating task. Is that fine?
- Store clock against the real clock: every scenario ran in 2099 with the real date in 2026. "April 14" was read against the store's year correctly. `displayTitle(now: Date())` would add ", 2099" to every week title, but that's words only, and I found no logic effect.

### 4. Invariants
- **Suggest adding:**
  - Last Week's summary counts each task line once among carry-over goals.
  - A card's Just this week changes only by its chip or an explicit mode pick.
  - A Day goal's day amounts plus its off-week amounts are no more than its total (`keepOffWeekWithinTotal`).
- I don't think any of the existing invariants are wrong. Invariant 8 accepts `goalWasMet`, so the never-opened week's limit passes as done (finding 2).

### 5. Coverage
- **Reached:**
  - Goals × DST × night logging × Last Week (met, partway, kept, over), with a Day goal set up midweek.
  - Repeating list checks × saved later week × own checks × final sync × week-start shift.
  - Week start, both ways, × Day amounts × Week goal × carry-over with a day × saved later week × Last Week's record.
  - A long gap × yearly date × deadline goal × monthly-dated carry-over goal × repeating goals × multi-week Last Week × Later.
  - Just this week × Smart Add Day goals and limit × list × chip on/off × next week.
  - Swipe delete × goal amounts × Undo ended by a log × Undo of a delete in a later week × relaunch; Undo × a new week at midnight.
- **Not reached:** links, pins, unpaid bills, time zones (`fly`), Last Week's Bring and Drop, Every 2 Weeks, picked-day dots across a week-start switch, and F3 (avoided on purpose).

### 6. Last full run
10 tests: 6 scenarios, 2 repros and 2 probes. 62 `check()` steps and 8 `checkSurvivesRelaunch` ran with 0 invariant failures. 5 of my own expectations failed:
- 1 in scenario 5 (finding 1).
- 2 in the Just this week repro (finding 1).
- 2 in the leave repro (finding 2).
