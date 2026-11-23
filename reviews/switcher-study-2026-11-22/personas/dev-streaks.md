# Switcher study: Dev (Streaks user, 26, runner and lifter)

I completed all 10 goals, but most of them only with workarounds. Verdict: **Dev would not switch.** There's no streak counter, no way to log an exact amount without opening an editor, and no "today" view. Tasquel is good at weekly amount targets and keeping past weeks, but that isn't enough for him.

Evidence folder: `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Dev/shots/` (each `<name>.png` has a matching `<name>.txt` hierarchy; small copies are in `shots/small/`).

Run conditions: the Mac's load average was 400–770 the whole time. A run took 2–10 minutes, so the session took about 95 minutes instead of 60. Smart Add ran the simulator's rules stand-in (`-smartAddRules`), which may understand less than Apple Intelligence on a phone.

## 1. First impressions (first minute)
The tour opened on "Welcome to Tasquel — Your weekly task planner that keeps you on track", with tasks that stay behind, carry over or come back every week. I tapped Skip at once (00-first-launch).

Behind it (01a-home-after-skip): "Week of Nov 30", a row of day pills with "2nd" highlighted, and a 2-column grid of cards: Errands, Work, Fitness, Study, Appointments. Each card says "Completed: 0/0 · No tasks yet · Tap to add" and has an empty ring.

What Dev thought: "This is a weekly to-do list with folders, not a habit tracker."
- **Familiar:** a grid of tiles with rings.
- **Foreign:** the week is the unit, not the day. Tiles are categories, not habits. There's no streak anywhere, and no sense of "today".
- He expected one tile per habit, as in Streaks, and got one card holding a list.

## 2. Per goal

**Goal 1. A place for training: done easily.**
There was already a "Fitness" card ("Open Fitness, no tasks yet"). Tapping it opened it in place with "Completed: 0/0" and "Add Task" (01b-fitness-opened).

**Goal 2. Type the five habits: done with trouble, and one Help visit.**
- Tap "Add Task", type, press Return (02a–02e). All five became plain one-time checkboxes ("Task options: Checkbox, One-Time"), and the numbers were ignored. As Streaks user: "Where are my counts?"
- While typing, a blue sparkles button labeled "Smart Add" appears beside the field (02b). Help later confirms "Return adds exactly what you typed". Dev missed the button on the first pass because Return is the habit in every app.
- Re-entered each line and tapped Smart Add (04b, 05a–05e, plus the REVIEW lines in the log). Results, with notes quoted:

| Typed | Smart Add made | One tap adds |
|---|---|---|
| "Run 20 km a week" | "Run a week", Goal, **One-Time**, 0/20 km. Note: "Added Run a week · one-time goal of 20 km" | +3 km |
| "Push-ups 50 a day" | Plain checkbox, marked "Duplicate". Note: "Added Push-ups 50 a day · one-time · already in this card" | (tick) |
| "Gym 3 times a week 45 min" | "Gym", Goal, Repeating, 0m / 2h 15m | +45m |
| "Stretch 10 minutes daily" | "Stretch", Goal, Repeating, 0m / 1h 10m | +10m |
| "Drink 8 glasses of water a day" | "Drink water", Goal, Repeating, 0/56 glasses | **+8** |

- **Run:** the number was cut from the name, and "a week" didn't make it repeat. The only cue that it won't come back next week is a "1" icon instead of the repeat arrows.
- **Push-ups:** the result is confounded by my earlier plain copy still being in the card. I couldn't re-test it cleanly (see section 7).
- **Gym:** counted in minutes, not sessions.
- **Water:** one tap logs a whole day's eight glasses.
- **Cleaning up the five plain copies:**
  - Try 1, swipe left on a row: the whole screen flipped to "Week of Dec 7" (06a). There, only the repeating goals were present.
  - Try 2, long-press the row: nothing happened (07a).
  - Try 3, the bottom-bar "Edit": it only manages categories ("Delete Fitness", "Pin Fitness to the top", "Add Category", "Done Editing") (08b).
- **Help visit #1**, after the three tries: Settings ▸ Help ▸ "How to Use Tasquel" ▸ Tasks tab (09a2, 10a, 11-help-tasks-text.txt). **It answered:** "Tap a card's edit button to show a trash can … Deleting doesn't ask: tap Undo". The Types tab also explained goals: "Tap + … to count one step (a day's share of the target …)", "tap the sliders", "Days, 5 or 7".
- The card's pencil ("Edit Fitness") showed a trash can on each task, and I deleted the plain copies (12a–12c).

**Goal 3. Log Wednesday exactly: done with trouble.**
- **Run, 6.5 km:**
  - Two taps of +3 gave "6/20" (15a).
  - Tapping the "6/20" number did nothing (15b).
  - A Streaks-style long-press on "+3" just added 3 more, giving 9/20 (15c).
  - The only way to 6.5: −3 ×3, open the sliders ("Edit goal"), Target 25 / Step 6.5, "Save Goal", tap +6.5, then reopen and set Step 5 (16a, 16b).
  - Dev: "In Streaks I hold the tile and type 6.5. Here I edit the habit itself to log one run."
- **Push-ups, 2 × 25:**
  - Picked Goal on the plain task. It showed "Quantity", a "Target" field and "Set", with "No target yet" (14b); nothing was read from "50 a day".
  - Target 50 became a *weekly* "0/50" with "+8" (15e).
  - Changed it to 350 with step 25 (16e), then +25 ×2 gave 50/350.
- **Gym:** one tap of "+45m" gave 45m / 2h 15m. This one was right (15f).
- **Water, 3 glasses:**
  - The step was +8, so I set Step to 1.
  - That **silently changed the weekly target from 56 to 7**. The editor only showed the hint "Step × 7 days = Target" (16f-water-editing), so the card read "3/7".
  - Fixed it in goal 5.
- How it felt: being forced into the app's chunks (+3 km, +8 glasses) felt wrong. Every honest number meant opening the editor.

**Goal 4. 25 km a week in runs of about 5 km: done with trouble.**
- Target 25 and Step 5 were both kept (16b, 16d). On Monday it was still 0/25 with "+5" (22b).
- Making it come back weekly takes Task options ▸ "Repeating" ▸ "Done" (20a).
- My first attempt missed because of a bug in my test helper, which set push-ups instead. A person would have tapped the right pill, but would still need to *notice* the run was one-time from a small "1" icon.

**Goal 5. Fix what came out wrong: done with trouble.**
- Water set back to Target 56 / Step 1 by typing both (17a, giving 3/56).
- Push-ups set to Repeating.
- "Run a week" renamed to "Run" by tapping its name (17b).
- Gym can't count sessions *and* minutes. I left it in minutes.
- The goal editor overflows the screen; see section 7.

**Goal 6. Mistakes: done easily.**
- An extra +25 made push-ups 75/350, and "−" took it back to 50 (17c, 17d).
- Deleting Stretch (card pencil, trash) showed a toast, "Deleted “Stretch” Undo". Undo brought it back intact (17e, 17f).

**Goal 7. Thursday and Friday: logging was easy; the status questions are not possible in Tasquel.**
- One tap of +5 for the run, two of +25 for push-ups, and +1 per glass of water (18b, 19b).
- Friday totals: Run 16.5/25 km, Push-ups 150/350, Gym 45m, Water 17/56.
- **"Is today done?"** Nothing shows it, because goals are weekly only. The card still says "Completed: 0/5".
- **"On track?"** There's no pace marker. On day 5 of 7, I had to work out 71% myself.
- **"What's left today?"** Nothing shows it.
- The top-left logo ("This Week") changed nothing visible (19c).

**Goal 8. Streak counter and logging a custom amount: neither found.**
- **Streak:** looked on the main screen, the card, the card's ring area (my tap hit the pencil instead, 20b), the "Go to week" calendar (just a week picker with "Cancel" and "Go", 20d), and Settings (09a, 09a2). No streak anywhere.
- **Custom amount:** tried long-pressing + (15c), tapping the number (15b) and holding the bar (20c, which added +5; see section 7). It can't be done without the editor.

**Goal 9. Sunday review and Monday: done.**
- **What Dev expected first:** all repeating goals at zero on Monday, missed streaks broken, and last week's totals kept somewhere.
- **Sunday** (21b, 21c): the closed card shows "Completed: 0/5", a red circle by each item and a partial orange ring. **None were hit.** I had to work out the misses myself:
  - Run 8.5 km short
  - Push-ups 200 short (only Wednesday to Friday logged)
  - Gym 1h 30m short (two sessions)
  - Stretch the full 1h 10m
  - Water 39 glasses short
- **Monday** (22a, 22b): everything reset to zero, with the targets and steps kept.
- Last week stays viewable with the ‹ arrow, marked "Past week, view only" (22c).
- This matched the expectation, except there was no summary and no streak.

**Goal 10. Speed: done.**
- From launch: 2 taps (open the Fitness card, then +5), or 1 tap if the card was left open.
- Streaks takes 1 tap for the default amount.
- An exact run (6.5 km) takes about 8 taps plus typing in Tasquel (sliders, Step, Save, +, sliders, Step, Save). In Streaks it's roughly a long-press plus typing; I'm not sure of Streaks' exact current flow.

**End of the first day** (16g, 17g): one tidy Fitness card with five bars. It looks good, but most numbers are weekly amounts Dev didn't think in.

## 3. Translation table

| Streaks | Tasquel |
|---|---|
| Habit tile | Task in a category card (type Goal) |
| Grid of tiles | Grid of category cards, each holding tasks |
| Complete once a day | **Missing.** A checkbox is once per *week*; Repeating brings it back each week |
| Count habit (50/day) | Goal with a Quantity target, but weekly; the step is "a day's share" |
| Tap logs a set | "+ step" button (one tap) |
| Long-press logs a different amount | **Missing.** Long-press adds a step; workaround is editing the step |
| Timed habit | Goal in minutes; + adds the step minutes; no timer seen |
| "3 times per week" | Goal per week (Repeating), but in minutes for Gym, not sessions |
| 🔥 Streak counter | **Missing** |
| "Is today done?" | **Missing.** Only a "today" pill in the header |
| Sunday week totals | Weekly bars; past weeks view-only via ‹ |
| Undo a log | "−" button |
| Delete / restore | Card pencil ▸ trash, then Undo toast |
| Health / Strava auto-log | Not seen (I believe Streaks can read Apple Health; not sure which types) |

## 4. What Dev would miss from Streaks (ranked)
1. **Streak counter.** *Dealbreaker:* it's what keeps him going.
2. **Logging a different amount without leaving the grid.** *Dealbreaker* for runs, which are never exactly the step.
3. **Daily targets and "today done".** *Annoying:* water and push-ups are daily habits.
4. **One tile, one tap.** Here it's 2 taps when the card is closed, and the grid holds categories, not habits. *Annoying.*
5. **Health / Strava import.** *Nice to have* (not sure of Streaks' exact Health coverage).
6. **A timer for timed habits** (I believe Streaks has one). *Nice to have.*

## 5. What Tasquel gives that Streaks doesn't (ranked)
1. **Weekly amount targets with a progress bar** ("16.5/25 km", "45m / 2h 15m"). Genuinely useful for mileage. Streaks' weekly habits count days, not amounts, as far as I know. Medium-high value.
2. **Past weeks kept with their totals,** view-only. Medium.
3. **Smart Add creates goals from words, with units** (km, minutes, glasses). Medium, but it often picks the wrong numbers.
4. **Training sits next to errands and study** in one place, with carry-over. Low for this goal.
5. **Undo toast on delete.** Low.

Honestly, for training this is not much. Item 1 is the real draw.

## 6. Ideas for the next update
- **Per-goal streaks:** "🔥 3 weeks hit", plus a daily streak for daily goals. Ties to miss 1 and the goal 8 dead end.
- **Long-press + (or tap the "6/20" number) to type an amount** like 6.5 km in place. Ties to miss 2 and the 15b/15c moments.
- **Daily goals, so "a day" means per day:** show "Today 3/8 glasses" plus the week, and tick today off when it's met. Ties to miss 3 and goal 7.
- **A pace tick on the bar plus "8.5 km left · 2 days"** on Friday. Ties to the goal 7 "on track?" question.
- **Smart Add fixes:**
  - "a week" → Repeating
  - keep "Run" as the name
  - "8 glasses a day" → step 1, not 8
  - "3 times a week 45 min" → 3 sessions, each +1 counting 45 min
  - "in runs of 5 km" → step 5

  Ties to the goal 2 table.
- **When a target already exists, typing only a step should keep it,** or warn "Target will change to 7". Ties to the 16f moment.
- **A Sunday "Week review":** hit or missed, by how much, and streaks. Ties to goal 9.
- **Swipe left on a task row should offer Delete,** or at least not change the week. Ties to 06a.

## 7. Anything that looked broken or wrong
- **The goal editor overflows the screen.** The unit field ("km"/"glasses") and "Save Goal" run past the right edge (fields reach x≈430 on a 402-pt screen) and are clipped. Evidence: 14c-run-goal-editor, 17a-water-56-editing. **High confidence it's the app.**
- **Typing only a Step silently cuts the target** (56 → 7 glasses), contrary to what Dev meant. The only warning is the hint "Step × 7 days = Target". Evidence: 16f-water-editing (Step focused with 1, Target 7). **High confidence it's the app** (it may be the intended rule, but it surprises).
- **Swipe left on a task row changes the week** to Dec 7 instead of offering Delete. Evidence: 06a-swipe-left-run. **Medium-high:** XCUITest's swipe is a long flick, but a person's delete swipe would likely do the same.
- **"Run 20 km a week" became One-Time** while the "daily" goals became Repeating, so the run would have vanished next week. Evidence: 04b. **High confidence it's the app** (simpler rules stand-in on the simulator).
- **Push-ups Smart Add stayed a checkbox,** flagged Duplicate. **Unsure whether it's the app:** my earlier plain copy was in the card, and my clean re-test failed because of my test code (13x).
- **Holding the run's progress bar added +5** (20c). **Low confidence:** the bar overlaps the top of the +/− buttons and my press may have landed on "+5".
- **The card pencil didn't open edit mode once** (13x). **Low confidence:** probably a tap during animation.
- **Test-code slips, not app issues:**
  - a status-bar tap didn't close the popover (03c)
  - a tap under the floating bar hit Settings (15g)
  - my "row below" helper picked the next row's options pill (16c, fixed in 20a)

## 8. Verdict
**No switch.** Dev might keep Tasquel a week to watch weekly mileage, but he'd be back in Streaks by the second Monday. What sends him back:
- there's no streak to protect
- every honest run means editing the habit
- there's nothing to tell him whether today is done

Two things would make him reconsider: a long-press to type an amount, and a streak.

## 9. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Dev/project/TasquelUITests/SwitcherTests.swift` (test00 to test20; Help visits: 1, which answered the question).
