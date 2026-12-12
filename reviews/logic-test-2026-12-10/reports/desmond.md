## Desmond: logic test report (Tasquel 1.3, Nov 18 2099 → Mar 20 2100)

**Test file:** `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Desmond/project/TasquelTests/PersonaDesmondTests.swift` (suites `PersonaDesmondTests` and `PersonaDesmondRepros`).

**Last full run:** 12 tests ran and all 12 failed, with 27 issues in total.
- **Scenarios:** S1 had 4 issues, S2 had 6, S3 had 1, S4 had 1.
- **Typed lines:** 6 issues.
- **Repros:** 7 tests with 9 issues.
- **What ran:** about 73 live `checkAll` steps, 4 `checkAllSurvivesRelaunch` checks, and 112 `checkKept` checks (14 lines × 8 ways).
- **Replays:** replayed steps added no duplicate failures in the final run.

Every relaunch check passed. I changed no app code, deleted the `.xcresult` bundles xcodebuild wrote, and nothing went online.

### 1. Per scenario

**S1: setting up the building (Nov 18–29).**
- Desmond set Settings to 1 Week Before at 7 AM and added the cards Bills, Unit A, Unit B and House.
- He typed all six lines by Return or ✨; every date was right:
  - mortgage and both rents: Dec 1, Every Month;
  - water bill: Nov 27, the last Friday;
  - property tax: Dec 10, Every Year (offered, then Set Date);
  - insurance: Feb 1, Every Year (offered, then Set Date);
  - faucet: Saturday at 9 AM.
- Hide Until:
  - The mortgage's 1 Week Before moved it to the week of Nov 23.
  - The insurance's 1 Month Before moved it to the week of Dec 28.
- Own alerts:
  - property tax: a Custom… alert on Dec 8 at 8 PM;
  - water bill: 6 PM, 1 Day Before;
  - faucet: 30 minutes before.
- "file 1099s" with a Jan 29 date carries over here, with a reminder on Jan 22.
- Thanksgiving week went by:
  - the faucet's 8:30 alert came;
  - the water bill went unpaid and turned late;
  - December's water bill landed on Dec 25 (December's last Friday).
- **Failures:**
  - At set-up, Settings listed a Dec 18 reminder for the water bill although it has its own alert (F4).
  - At set-up, it listed a Dec 3, 2100 reminder for next year's tax (also F4: both came from a later week saved before the alerts were set).
  - Invariant 12 failed at steps S1.17 and S1.18, for the same stale saved week.

**S2: paying early, late and not at all (Nov 30–Dec 9).**
- He paid the mortgage early and saved next week ahead by adding "Paint Unit B hallway" to it.
  - Unit B's rent has no copy in that saved week: a bill dated within this week isn't carried into the next one.
- He paid Unit A's rent on Dec 1, but its Hide Until question had disappeared (F3), so he used the calendar instead.
  - Picking 1 Week Before there saves nothing, because it is already the default. That is by design.
- Unit B's rent went unpaid and is late; its Jan 1 next one went to the week of Dec 21.
  - He picked Show Always on that next one there, and it stayed hidden in that week (F5).
- The late water bill moved to House.
- A trash bill (due the 21st, monthly):
  - its Custom… heads-up came on Dec 4 and he chose Remind Me Tomorrow;
  - he then answered Hide Until, which moved it to the week of Dec 14;
  - the snooze was dropped, and nothing will remind him before Dec 21 (F2).
- He used Mark Done on the faucet's alert while next week was on screen: it worked and the screen stayed.
- The tax's Custom… alert was snoozed to Dec 9 at 8 PM: right.
- Search "rent" was right.
- **Failures:**
  - my check that rent A's question was still there (F3);
  - my wrong expectation about the calendar default (not a bug);
  - invariant 12 four times (steps S2.12, S2.15, S2.16, S2.17): the invariant is wrong here (section 4).

**S3: Phoenix, Sunday weeks, then away (Dec 10–Jan 18).**
- He flew to Phoenix, switched to Sunday weeks and paid the tax there.
  - Collision (e) held: the gutters' 1 Week Before alert came on Dec 12 at 8 AM local time, once, and the snow invoice's Settings reminder came on Dec 12 at 7 AM.
- He flew home, added a smoke-detector repair for Dec 19, and snoozed it for 1 hour and then Tomorrow.
- He was away for 30 days. Coming back on Jan 18:
  - the January mortgage and rents are late, and February's are placed once each;
  - water bills: Dec 25 is late, Jan 29's is here (a week before), and Nov 27's is still late in House;
  - the insurance shows (1 Month Before);
  - Last Week covers the weeks of Dec 13, 20 and 27;
  - no December snooze fired.
- **Failure:** next year's tax (Dec 10, 2100) has no reminder at all (F2).

**S4: through March (Jan 19–Mar 20).**
- He paid the late bills.
- The water bill went from the last Friday to the 4th: Jan 22, then Feb 26, correct because I had looked at next week; without that look the bill was lost (F1).
- Insurance went Every Year → Every Month (1 Week Before), which moved it ahead, then back to Every Year (1 Month Before). It stayed hidden in next week (F5).
- Remove Date on the 1099s: correct.
- A sink repair for a Tuesday already gone by went to next week. The screen stayed, and Show and Undo were correct.
- February and March were paid on time.
- DST worked: the Mar 9, 9 AM alert (1 Week Before Mar 16) and the Mar 14, 7 AM reminder were both correct. Relaunch was correct.
- **Failure:** the insurance stays hidden (F5).

**Typed lines (Return, ✨, and each stubbed model shape).**
- All 14 lines and variants parsed to the right date, repeat and place, and none became a goal (the faucet's "9am" wasn't taken as an amount).
- All 6 failures are side issues:
  - 4 are `checkKept` artifacts: "annually" or "yearly" counted as lost while the date is only offered.
  - 2 are a model stub renaming Diaz to Dias, which the app keeps (spec silent).

### 2. Findings

**F1. The water bill stops coming back for good after Desmond picks "the 4th Friday" in its calendar while next week is saved.**
- **What happened:** He changed Jan 29 (last Friday) to Jan 22 (4th Friday) and paid it on Jan 22. No February bill came. By Feb 20 there is no water bill after January at all.
- **Expected:** "a next date is the same place next month", Feb 26. "Next dates … a task and its copies are one … the copy in the latest week decides."
- **Repro:** `Repro: the 4th Friday picked in the calendar: next week's saved copy keeps the old date with the new place`.
- **Cause:**
  - `setDateRepeat` (ChecklistStore.swift:1872) gives later copies the new place but not the new date. The date reaches them only when they next sync, so next week's copy is dated Jan 29 with place #4 (invariant 18 fails).
  - `placeNextDates` (ChecklistStore.swift:1975–2045) takes `latest` from the saved weeks without catching them up. On Jan 23 the latest copy (Jan 29) isn't due, so no next one is placed, while the Jan 22 copy has its repeat cleared.
  - Later the stale copy follows its checked source and leaves, so nothing repeats any more.
- **Collision:**
  - The two rules: "saved later weeks follow when they next sync" (lazy) and "the copy in the latest week decides the next one".
  - Option 1: `placeNextDates` and `setDateRepeat` read the weeks as they will be (`weekAsItWillBe`).
  - Option 2: a date change updates later untouched copies at once.
- **New in 1.3?** The place in the month is new in 1.3. The underlying mechanism probably also hits a plain Every Month date change in 1.2; I didn't verify that.
- **How sure:** High. Every step is a store call the UI makes.

**F2. A Custom… alert that has gone by leaves a bill with no reminder of any kind.**
- **What happened:**
  - Next year's property tax gets no Settings reminder. The next one copies the Custom… alert unchanged, still Dec 8, 2099, a year in the past, and that past alert still counts as "its own alert".
  - The trash bill, moved by Hide Until after its Custom… heads-up had passed, gets nothing before its Dec 21 date.
- **Expected:** a reminder before the date. The spec suppresses Settings' reminder only because the task has an alert of its own.
- **Repros:**
  - `Repro: a Custom… alert gone by leaves next year's property tax with no reminder at all`
  - `Repro: a Custom… alert gone by, then Hide Until moves the bill: nothing reminds him before its date`
- **Cause:**
  - `nextOne` (ChecklistStore.swift ≈2052) and `withNextDates` copy `alertAt`.
  - `hasOwnAlert` (Models.swift:604) is true for any `alertAt`, past or not.
  - `expiryReminders` (ChecklistStore.swift:2427 and 2436) then drops the reminder.
- **New in 1.3?** Yes (Custom… alerts and the own-alert rule, 2026-12-08).
- **Collision:**
  - The three rules: "an own alert replaces the Settings reminder", "Custom… is one notification at its own moment", and "a next date is like the one before".
  - Options: count only a future Custom… alert as an own alert, move the Custom… alert with each next date, or drop it from next ones.
- **How sure:** High.

**F3. An unanswered Hide Until question disappears when the week rolls over.**
- **What happened:** The rents were typed on Wed Nov 18 and left unanswered. On Mon Nov 23 the carried copy shows no question. Only the calendar's Hide Until section is left.
- **Spec:** "kept until answered, saved, whatever is added meanwhile" against "on the task only (copies start without it)".
- **Repro:** `Repro: an unanswered Hide Until question is gone once its week rolls over`.
- **Cause:** `asksHideUntil` is left out of `takeExpiry` and the copy functions on purpose (Models.swift `asksHideUntil` doc).
- **New in 1.3?** Yes.
- **Collision:**
  - Option 1: carry the question with the line until it's answered, and clear it everywhere on answer.
  - Option 2: say in Help that the question lasts its week and the default applies after.
- **How sure:** High (invariant 19 encodes the copy rule, so no invariant catches this).

**F4. A later week saved before an own alert was set still gets Settings' reminder for next month's bill.**
- **What happened:** The water bill has a 1 Day Before alert, yet a Settings reminder is listed for Dec 18 (for the Dec 25 bill). The same happened for next year's tax at set-up.
- **Expected:** no Settings reminder for a task with its own alert (invariant 21 doesn't see this one, because the deciding copy is a stale saved copy).
- **Repro:** `Repro: a later week saved before an own alert was set: Settings still reminds of next month's water bill`.
- **Cause:** the reminders worked out ahead come from `nextDateHeads` (ChecklistStore.swift:2144), which reads the saved weeks without catching them up. Here the mortgage's Hide Until move had saved the week of Nov 23 before the alert was set. `timeAlerts` and the rest of `expiryReminders` use `weekAsItWillBe`.
- **Duration:** it lasts only until that week syncs.
- **New in 1.3?** The suppression rule is new in 1.3.
- **How sure:** High.

**F5. A next one or a moved task stays hidden in a later week when its choice changes to an earlier one.**
- **What happened:**
  - Switching the insurance Every Year → Every Month (1 Week Before) moved it to next week. Switching back to Every Year with 1 Month Before (Jan 1, already past) left it hidden until Jan 25.
  - Rent B's Jan 1 next one, given Show Always in the week of Dec 21, stayed there.
- **Spec:** "this week or a gone-by week: it stays" (the move rule) against "Show Always puts each next date into the current week" and "comes back at max(come-back week, this week)".
- **Repro:** `Repro: Every Month with 1 Week Before moves the insurance ahead; back to Every Year, 1 Month Before, it stays hidden`.
- **Cause:** `setHideUntil` (ChecklistStore.swift:1928) only moves later (`target > start`).
- **New in 1.3?** Yes.
- **Collision:**
  - Option 1: an earlier choice moves the task back to max(come-back week, this week).
  - Option 2: keep it, and the choice shown says something the list doesn't do.
- **How sure:** High.

**F6 (low). The week's title uses the real clock.**
- **What happened:** The title reads "Week of Nov 16, 2099" (`Week.displayTitle` default `now: Date()`, Models.swift:1772, read by ContentView). Search and `weekPhrase` say "this week". `handOverMessage` (TaskRowCard.swift:5019) does the same.
- **Repro:** `Repro: the week's title shows the year by the real clock, not the store's`.
- **Impact:** only reachable with the Debug flag `-demoToday` or a screenshot clock.

### 3. Spec silent
- A snooze is dropped silently when Hide Until moves its task to another week (collision d). Intended?
- Search lists a late bill and its next one as two results (separate lines). Intended?
- If the model renames a proper name (Diaz to Dias), should the app keep the typed word, as it does for its own typo fixes?
- When a model takes "9" out of "Sat 9 AM", the name keeps "Sat AM" or "Saturday at". Low priority.

### 4. Invariants
- **Invariant 12 is wrong for snoozed Custom… alerts.** It requires `alertMinutesBefore`; it should accept `hasOwnAlert` (the failures at S2.12 and S2.15–S2.17).
- **Invariant 12 reads saved later weeks raw, while the alerts use `weekAsItWillBe`.** The S1.17 and S1.18 failures are this mismatch: the alert itself is right, the saved copy is stale (F4).
- **`checkKept`** should count an offered date's repeat words.
- **Add:**
  - Every line that repeats by date has a next one somewhere (would catch F1).
  - An untouched saved copy matches its caught-up form in date, repeat, place and time (would catch F1 and F4).
  - A dated bill with reminders on always has a reminder or an own alert ahead (would catch F2).
  - A next one is never in a week after max(come-back week, this week) (would catch F5).

### 5. Coverage and suspected collisions
- **Pairs reached:**
  - Smart Add and Return × model shapes × monthly by date, monthly by weekday place and yearly;
  - Hide Until (line, calendar, move, checked off, Show Always in a later week) × reminders and alerts;
  - Custom…, 1 Day Before, 1 Week Before and minutes-before alerts × Settings' 1 Week Before at 7 AM;
  - snoozes × Hide Until move and × the year-end gap;
  - Mark Done from another week;
  - unpaid bills × Move to… and × next ones;
  - Sunday weeks × time zone;
  - a 30-day gap × Last Week;
  - repeat-kind changes;
  - Remove Date;
  - a day gone by with Show and Undo;
  - DST;
  - relaunch.
- **Not reached:** Skip, goals, lists, Just this week, Bring and Drop, pins, cancel links.
- **Suspected collisions:**

| Collision | Happened? | Where |
|---|---|---|
| (a) own alert's copy and the reminder's deciding copy in different weeks | Yes | F2, F4 |
| (b) unpaid bill that also hides until a week before | No: the late one stays beside its next one, and there is one next one | |
| (c) Hide Until answered on a saved later week's copy | Only the hiding | F5 |
| (d) snooze of a task Hide Until then moves | The snooze is dropped silently | spec silent |
| (e) 1 Week Before across the switch to Sunday weeks | No | |
| (f) 4th vs last Friday in a five-Friday month | The dates were right; the bill was lost with a saved later week | F1 |
