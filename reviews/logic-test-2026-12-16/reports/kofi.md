## Kofi, logic test 2026-12-16: report

**Important path note:** on this simulator (iOS 27.2, `9BA30D72…`), `ActionWords.hasWordModel` is **true**. So every N2 result below is on the **word-model path**, not the no-model path the brief expected. For the three payment and measure lines in F4 I also called `ActionWords.isAmountToDo` directly with `wordModel: true` and `wordModel: false`. Both returned true, so that finding holds on both paths.

### 1. Per scenario

**S1. One line, three ways (Oct 29 → Nov 1). Passes, no check failed.**
- All 11 lines went through Return, ✨ and my panel Add Task helper (`panelAdd`, a copy of `addFromOptions` → `smartAdd(rulesOnly:)` → `finishSmartAdd`). All three agreed on type, mode, amount, unit, name, day, date and week every time.
- What each line became:
  - "Read 90 pages" → a goal of 90 pages.
  - "Buy 3 lemons", "Design 3 logos", "Make a list of gifts" → plain checkboxes.
  - "Save $500 for taxes" → a $500 goal named "Save for taxes".
  - "Pay $120 phone bill on the 3rd" → a monthly bill dated Nov 3.
  - "Sketch 2 hours tomorrow" → a One-Time checkbox for Saturday.
  - "Run 5 miles at 7am" → a checkbox at 7 AM, not a goal.
  - "Packing list for Maine" → a List. "Client list: Acme, Birch, Coda" → a list of 3.
- Model answers:
  - A model saying 90 *minutes* for "Read 90 pages": the typed "pages" won.
  - A model goal "Logo design, 3 logos": the rules turned it back into the plain "Design 3 logos".
- Return with Checkbox picked added each line exactly as typed. Two pasted lines went in as typed, one task each.
- Surprise: "Save $500 by dec 15" goes into the week of Dec 13 on all three paths (see F1).

**S2. A day gone by (Wed Nov 3 → Sun Nov 14). 2 failures, both at step a (F2).**
- "send acme invoice monday" by Return became **One-Time** and went into next week (Nov 8), so there is a pop-up. "on monday" does the same.
- "by monday" and "due monday" carry over and stay here, dated Nov 8.
- With Monday *picked* in the panel and no mode, the task stays here dated Nov 8 (the UI test's path). With One-Time picked, it goes into Nov 8's week, as it should.
- "Repeating: team standup monday" is not read as Repeating. It becomes a One-Time checkbox named "Repeating: team standup" in next week. With Repeating picked in the panel, it goes to next week, Repeating, on Monday, as the spec says.
- "Read 50 pages monday" by Return is a One-Time *checkbox* "Read 50 pages", next week: a day makes it plain, per `goalByWhen`. With Goal picked, it's a One-Time goal of 50 pages in next week.
- "call birch monday 3pm": next week, dated Nov 8. Its alert is Nov 8 at 3 PM local, still right after DST ended on Nov 7.
- Rollover to Nov 8: one copy of each task, nothing duplicated, Last Week right. Every invariant held through DST and the rollover.

**S3. Goals and times (Nov 14 → Nov 24). 1 failure: a harness false failure.**
- ✨ "run 15 miles a week at 9am" became a Repeating goal with no time saved. ✨ "Run 15 miles at 9am" is a One-Time checkbox at 9 AM, not a goal.
- The panel's "bike 40 miles a week at 7am" also saved no time.
- Type changes:
  - goal → checkbox → list → goal: no time appeared.
  - checkbox (9 AM) → goal: the time is hidden and there are no alerts.
  - → checkbox again: 9 AM is back, as the spec says.
- "portfolio review weeknights at 9pm" is a days task, Mon–Fri at 9 PM, with alerts only on weeknights. `checkKept` failed on "weeknights". That's the known false failure: its list of day words lacks "weeknight(s)".
- Thanksgiving card (Just this week, from Nov 22): every add stayed One-Time and the card stayed Just this week.
  - "Bake 40 cupcakes" is plain.
  - "Prep 3 hours wednesday" is dated Nov 24.
  - The Grocery list is a list of 3.
  - Surprise: **"Brine turkey 24 hours" is a goal of 1,440 minutes** by Return and ✨. That matches the rule, but brining is waiting, not effort.

**S4. Bills and deadlines (Nov 25 → Dec 5). Passes, no check failed.**
- "Pay rent 1st of every month" is a monthly bill dated Dec 1, not a goal.
- **"Save $1,200 for rent by dec 1" is also a monthly bill checkbox, not a savings goal** (F3).
- Rent paid late on Dec 3: a single row, with the Jan 1 next one placed.
- The never-paid phone bill: a late Nov 3 row plus the Dec 3 next one. That's the spec's unpaid-bill rule.
- "pies thursday" on Thanksgiving is a One-Time "Pies" for today. "pies thanksgiving" keeps the holiday in the name and is Carry Over dated Nov 25. Small inconsistency, spec allows both.
- Relaunch: nothing differed.

### 2. Findings

**F1. A deadline goal typed for a later week leaves this week.**
- **In Kofi's words:** "I typed 'Save $500 by dec 15' and it vanished. It sits in the week of Dec 13, six weeks away."
- **Expected:** The doc comment on `goalByWhen` says a deadline is "a one-time goal until then; a date in a later week carries it over until then (`dateMode`), so it doesn't wait in that week". The user's pick of 2026-12-09 (NewTaskDatesStayTests) says a new task's date is "by then" unless One-Time is chosen.
- **Got:** A One-Time goal in its date's week. It's the same on all three paths.
- **Repro:** `Repro: a deadline goal typed for a later week leaves this week (“Save $500 by dec 15”)`
- **Cause:** `goalByWhen` sets `.oneTime` for a deadline (ParsedTask.swift:1134–1136). `placingParsedTask` then sends any One-Time task dated after this week into its date's week (ParsedTask.swift:242), before `dateMode` runs. Not new since cad118d.
- **Collision?** Yes: deadline → One-Time goal, against "a new task's date is by then". Option (a): a deadline goal carries over until its date. Option (b): keep it One-Time and fix the comment.
- **Sure it's the app?** High.

**F2. A typed weekday gone by goes to next week with the pop-up.**
- **In Kofi's words:** "On Wednesday I typed 'send acme invoice monday'. It left for next week with a pop-up. When I picked Monday in the options instead, it stayed here."
- **Expected:** N3, "A task that isn't Repeating, given a weekday that's gone by, gets next week's date and stays in this week… no pop-up."
- **Got:** A typed day makes the task One-Time ("on Friday… one-time, the weakest rule"; `saysMode` counts `weekdayNamed`, ParsedTask.swift:1181). One-Time with a date gone by goes into its date's week. So N3's stay-here only happens through the picked Day, or with "by" or "due".
- **Repro:** `Repro: a typed weekday gone by goes to next week…`
- **New since cad118d?** No code change; N3 was a "no app change" rule. The UI test covers only the picked day.
- **Collision?** Yes: "a typed day is One-Time" against N3. Option (a): a day that has gone by, with no mode said, is Carry Over, so it stays here. Option (b): keep it, and say in N3 and Help that a typed day goes to next week.
- **Sure it's the app?** High that this is the behavior; whether it's intended is JB's call.

**F3. "Save $1,200 for rent by dec 1" becomes a monthly rent bill.**
- **In Kofi's words:** "I wanted to save toward rent. I got a 'pay rent' bill that repeats every month, and nowhere to log what I've saved."
- **Expected:** N2, verb + $ is a goal ("Save $150 for the trip"). `isPriceOrTimeSpan`'s comment says "Money to put by is a goal whatever it's for".
- **Got:** A checkbox "Save $1,200 for rent", dated Dec 1, Every Month. Without the date it's a plain checkbox.
- **Repro:** `Repro: “Save $1,200 for rent by dec 1” is a monthly bill, not a savings goal`
- **Cause:** The bill words ("rent", `TypedDate.isBill`, TypedDate.swift:193) make it never a goal and Every Month (`notAGoal`/`repeatIn`), ahead of the save check in `isPriceOrTimeSpan` (ParsedTask.swift:747). Not new.
- **Collision?** Yes: bill words against verb + effort ($). Option (a): add save, raise, put aside to `isBill`'s exclusions. Option (b): bill wins (today's behavior).
- **Sure it's the app?** High.

**F4. A payment or a purchase by measure becomes a goal and loses its amount from the name.**
- **In Kofi's words:** "'Pay $40 to the cleaner' became a $40 goal called 'Pay to the cleaner'. 'Send $200 to mom' became 'Send to mom', and 'Buy 2 lbs coffee' a 2 lb goal called 'Buy coffee'."
- **Expected:** N2, "Buy 3 lemons" stays plain because it's bought in one go; a payment is done in one go too.
- **Got:** Goals, on both word-model paths.
- **Repro:** `Repro: a payment or a purchase by measure is a goal…`
- **Cause:** `isAmountToDo`: "pay", "send" and "buy" are in `taskVerbs`, and $, lbs, kg and cups are effort units. `isPriceOrTimeSpan` only knows deal and fee words. New since cad118d (ActionWords is new). "Order 5 kg rice" stayed plain.
- **Collision?** Yes: verb + effort against "things done in one go" and prices.
- **Sure it's the app?** High that it happens; how bad it is depends on how people type.

**Surprise, not filed as a bug:** "Brine turkey 24 hours" is a goal of 24 hours (it matches the rule, but brining is waiting time, not effort).

### 3. Spec silent
- Should "Repeating: …" or "One-Time: …" typed as a prefix set the mode? Today it stays in the name.
- "pies thanksgiving" (Carry Over, holiday kept in the name) versus "pies thursday" (One-Time, day dropped from the name), both on the same day: is the difference intended?
- "send acme invoice by monday" keeps the lowercase name. Other paths capitalize the first letter.

### 4. Invariants
- `checkKept` should accept "weeknight(s)", "week night(s)" and "weeknightly" on a days task. Today that's a false failure.
- I'd add one: a new task whose mode wasn't picked or said (no "just once", "this week") is in the current week after the add.

### 5. Coverage
- **T4:** reached. F3 (bills), F4 (prices, measures), the model's answers, the Just this week card, and list names (all fine).
- **T5:** reached. F2 (typed vs picked day), One-Time, Date Reminders, the alert across DST, rollover. Not done: Hide Until or a week-start change on a day gone by.
- **T6:** reached. The three ways agree on all 11 lines without a model. With a model, the rules corrected it.
- **T1:** partly. A hidden time came back only on goal → checkbox, as the spec says; ✨ saves no time on a goal. Not done: old saved goal times with a pending snooze or Custom… alert.
- **Not reached:** T2, T3, T7, T8 (Marisol's).

### 6. Test file and last run
`/Volumes/T7/Scratch/logic-test-2026-12-16/Kofi/project/TasquelTests/PersonaKofiTests.swift` (suite `PersonaKofiTests`).
- Last full run: 9 tests, 11 issues.
  - Kofi 1, Kofi 4 and the probe pass.
  - Kofi 2 has 2 issues (F2). Kofi 3 has 1 (the `checkKept` false failure).
  - The 4 repros have 8 issues between them: F1 2, F2 1, F3 2, F4 3.
- Every step runs `checkToday` (invariants 1–36), and each scenario ends with `checkTodaySurvivesRelaunch`. Neither failed anywhere.
- Log: `/Volumes/T7/Scratch/logic-test-2026-12-16/Kofi/shots/clean.log`, grep `KOFI`.
