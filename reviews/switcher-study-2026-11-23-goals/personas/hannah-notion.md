# Switcher study: Hannah (from Notion), goals run, 2026-11-23

Evidence folder: `<scratchpad>/switcher-study-2026-11-23-goals/Hannah/shots` (each `<name>.png` has a matching `<name>.txt` with the accessibility tree). About 27 runs. I changed no app code.

## 1. First impressions (first minute)
The tour says Tasquel is a "weekly task planner": category cards, three task types (checkbox, goal "like 50 push-ups", list), and three modes for what happens when the week ends (one-time, carry over, repeating). I read it as a Notion board grouped by category, where each column only ever shows this week. The main screen felt familiar because each card already shows a rollup ("Completed: 0/0"). What felt foreign: there are no properties, no tables, no views, and nothing on a laptop. The "Goal" type looked like my Progress formula, so I had hope. Evidence: `00-first-launch`, `00-tour-01`…`04`, `01a-main`, `01e-edit`.

## 2. Per goal

**Goal 1: places for client work and the novel. Done easily.**
- Edit ▸ "Add Category" ▸ "Create New Category" ▸ typed "Novel" ▸ the blue "Add Category" button. The note "Added Novel · add another, or tap ✓" appeared.
- To rename Work to Clients: tapping the title closed the card. On the second try, the pencil "Edit Work" made the name editable. It only saved after I tapped the green ✓ "Done editing Work".
- A rename I typed without ✓ was lost when the test killed the app (`05a-main-after-rename`). That's probably a test artifact.
- iOS's own "slide to type" keyboard tip got in the way once.
- Evidence: `02a-add-category-sheet`, `02b-typed-novel`, `02c-after-add`, `03b-work-open`, `04a-edit-work`, `05a2-renamed-with-check`.

**Goal 2: the novel, 20,000 words by end of December, 500-word sessions, kept week to week. Done with trouble, needed Help.**
- I typed "Novel draft 20,000 words by Dec 31, 500 words per session" and tapped the sparkles ("Smart Add").
- It made a carry-over goal of **500 words Per Week**, step "Target ÷ 7 days = 75 a step".
- Its title was "Novel draft 20,000 words , per session Dec 31": a stray comma, some words dropped, and the date left in the name.
- It offered "Until Thu, Dec 31?" with a "Set date" chip. That chip was gone after a relaunch.
- I fixed it by hand: Target 20000, Step 500 ("Target ÷ Step = 40 steps"), Save Goal. Tapping the name renamed it to "Novel draft". Then task options ▸ calendar "Add a date" ▸ 31 ▸ Set gave "Dec 31 · in 4 weeks".
- **What misled me:** "Per: Week | Day". My 20,000 is a total by a date, not per week. Help says "Per Week is a total for the week", which sounds like the count would reset on Monday.
- Evidence: `07a-typed-novel-phrase`, `07b-after-sparkles`, `08d-step-500`, `08e-saved`, `10c-renamed-return`, `10d-date-picker`, `11c-novel-with-date`.

**Goal 3: the work week in my own words. Done with trouble.**
- "Billable hours 25 this week" became a one-time goal of 25h, step "Target ÷ 7 days = 4h a step". I log by the hour, so the step is wrong.
- For Monday to Friday I tried Per Day. "Days" only offers "Every Day / 6 Days / 5 Days … 1 Day", not named weekdays. With 5 Days picked, "A Day" stayed at **3h 35m** (25 ÷ 7), not 5h. The card then showed "0/5 days" dots, and my hour total disappeared.
- I switched back to Week, and the target had silently become **17h 55m**. I retyped 25 with step 1h.
- "Acme rebrand: 8 deliverables" became a carry-over goal of 8, step 2. I set it to One-Time (this week only) with step 1.
- "Send Acme invoice Friday" became a one-time task on Fri. That one was right first time.
- Evidence: `11d-billable-result`, `11e-acme-result`, `11f-invoice-result`, `12b-billable-per-day`, `12c-days-menu`, `12d-after-5-days`, `12f-billable-saved`, `13a-billable-back-to-week` (17h 55m), `13c-billable-saved`.

**Goal 4: Acme progress that rolls up from its 8 deliverables. Done with trouble, partly possible.**
- A Goal gives a bar but no named parts. Changing the type to List warns "Change to List? This clears the goal target and progress." After "Change Type" I added the 8 items with Return after each.
- Progress comes from the parts only as text. A folded list shows "2 of 8". The open list, the closed card, and the card's "Completed: 0/3" don't show it. A list gets no bar.
- So the app's way is a List, or a Checkbox with sub-tasks. You can't have a Goal's bar fed by named parts.
- Evidence: `13f-acme-as-list`, `14e-items-done`, `16f-acme-folded`.

**Goal 5: log Wednesday. Done with trouble.**
- 1,250 words: the small + "Type an amount" ▸ type ▸ ✓ "Add amount". My first try typed into the field but nothing landed (`15b`). With a tap on the field first it worked: 1,250/20,000. That's probably test timing, low confidence it's the app.
- 3.5 hours: "Type an amount" opened h and m fields with the cursor in **minutes**. I tapped hours, typed 3, then 30 minutes: 3h 30m/25h.
- Acme: I checked Homepage copy and Tagline. The folded list showed "2 of 8".
- Evidence: `15d-billable-type-amount`, `16b-novel-logged`, `16d-billable-logged`, `16f-acme-folded`, `16g-main-closed`.

**Goal 6: short week (20h) and 750-word sessions. Done easily.**
- I changed Target hours to 20 and the novel's Step to 750. Nothing else moved: 3h 30m kept with step 1h, and 1,250/20,000 kept with Dec 31.
- The hint "27 steps reach the Target" ignores the 1,250 already written.
- Evidence: `17c-billable-20-typed`, `17d-billable-20-saved`, `17g-novel-step-750-typed`, `17h-novel-750-saved`.

**Goal 7: undo an accidental change to another kind of task. Not possible as asked; I rebuilt it by hand.**
- Options ▸ Checkbox ▸ the warning "Change to Checkbox? This clears the goal target and progress." ▸ Change Type. No Undo note appeared, unlike after a delete or a Smart Add.
- Picking Goal again gave an empty "Quantity / Target / Set". The date and Carry Over survived. The 20,000, "words", the 750 step and the 1,250 written were all gone.
- I rebuilt it from memory: Custom ▸ "words" ▸ 20000 ▸ Set (the step defaulted to +3,000) ▸ step 750 ▸ typed 1,250. That took about 10 actions.
- I didn't reopen Help here. What I'd already read only mentions Undo for deletes.
- Evidence: `18a-change-to-checkbox-prompt`, `18c-novel-as-checkbox`, `19b-novel-back-to-goal`, `20b-unit-menu`, `20e-goal-set`, `20h-novel-rebuilt`.

**Goal 8: Thursday and Friday. Done easily.**
- Each morning: +750 on the novel. Then +1h four times (Thursday) and three times (Friday), the deliverables checked, and the invoice checked on Friday.
- On Friday: Billable 10h 30m/20h, Novel 2,750/20,000, Acme 6 of 8.
- The week drop-down (tap the days) ▸ Goals showed "2 goals not met yet: Billable hours · Clients · 10h 30m / 20h; Novel draft · 2,750/20,000 words · until Thu, Dec 31". That's the dashboard I'd build in Notion. The Acme list isn't in it.
- Evidence: `21a-thu-clients-logged`, `21b-fri-clients-logged`, `21b-fri-main-closed`, `21d-fri-dropdown-goals`.

**Goal 9: next Monday. Partly what I expected.**
- What I expected before looking: the novel carried over at 2,750 with its date; billable fresh for the new week; Acme left behind but flagged.
- What I saw: a "Last Week" sheet saying "1 done · 1 carried over · 2 left behind", with Billable hours and Acme rebrand under Left Behind, each with a "Bring" button.
- The novel came along: 2,750/20,000, "Dec 31 · in 3 weeks".
- Billable didn't come back because it was One-Time. Bring would have carried my 10h 30m into the new week. Instead I went back a week and set it to Repeating, and it arrived as 0m/20h. That's the short week's 20, not my usual 25.
- Bringing Acme (from the drop-down's Last Week) brought only the 2 unchecked items, so the "6 of 8" context is gone.
- Evidence: `22a-mon-first-open`, `22b-mon-first-open-scrolled`, `23e-mon-novel`, `23h-repeating-picked`, `23j-thisweek-clients`, `24c-acme-brought`, `24d-mon-clients-with-acme`.

**Goal 10: speed. Done easily.** Two taps from opening the app: the Novel card, then "+750". Add one more on the first open of a week to close Last Week. A session that isn't the step size (like 1,250) takes card, small +, tap the field, type, ✓: about 4 taps plus typing. Evidence: `23k-open-app`, `23l-tap1-novel-open`, `23m-tap2-logged`.

**Help log:**
- Opened once, after goal 2, at Settings ▸ "How to Use Tasquel"; I read the Q&A, Types, Modes, Dates and Tasks tabs. Evidence: `09e-help-*`.
- It answered most of what I asked: "a goal keeps its progress" (Modes), renaming by tapping the name, the date calendar, and "For an exact amount … tap the small +".
- It needed two tabs put together to resolve the "Per Week" question, and nothing covers undoing a type change.

## 3. Translation table

| Notion | Tasquel |
|---|---|
| Workspace sections | Category cards |
| Projects database | A card of tasks; no properties |
| Status | Checked or not; no custom statuses (missing) |
| Due date | Task date ("Dec 31 · in 4 weeks") |
| Progress formula (words ÷ goal) | Goal type: target, unit and bar (good) |
| Relation + rollup (project ← parts) | List items or sub-tasks; "2 of 8" only when folded; no bar or % |
| Rollup of billable hours per client from a time log | Missing: one hours counter, no per-client split, no entries |
| Time log entries | Missing: running total only, no "what did I log Thursday" |
| Weekly dashboard of linked views | Week drop-down ▸ Goals / Dates / One-Time / Carry Over; closed-card summaries |
| Recurring template | Repeating mode, Every Month / Year |
| Formulas | Missing (only the "Target ÷ Step" hint) |
| Version history / undo | Undo for delete and Smart Add only; none for a type change |
| Laptop planning, sync | Missing (iPhone only, no sync) |
| Archive | Past weeks, view only |

## 4. What I'd miss from Notion, ranked
1. Totals across goals and clients (billable per client rolling up to a weekly total). *Dealbreaker* for client work.
2. Planning on my laptop, and sync. *Dealbreaker* for planning (fine for logging).
3. A history of log entries per goal. *Annoying.*
4. A progress bar from named parts on lists and sub-tasks, shown on the closed card and in the Goals drop-down. *Annoying.*
5. Undo or version history after a type change. *Annoying.*
6. A project's history surviving the week change (Acme "6 of 8" becoming 2 items). *Annoying.*
7. Custom properties and statuses. *Nice to have.*

## 5. What Tasquel gives me that Notion doesn't, ranked
1. Logging in 2 taps with a "+750" button. Notion takes me 5 or more taps and typing on a phone.
2. The Goals drop-down: a ready-made "goals not met" view with totals and the deadline, with no linked views to build.
3. A carry-over goal that keeps its count across weeks with a countdown ("in 3 weeks").
4. A built-in weekly review (Last Week: Done / Carried Over / Left Behind, with Bring).
5. Time goals that format h/m for me.
6. Private and offline. That's worth little to me.

## 6. Ideas for the next update (design only)
- **A third "Per" option, "Total by date",** with the pace worked out for me (e.g. "17,250 left · 690 a day to Dec 31"). Ties to 4.1 and goal 2's Per Week confusion.
- **Named parts that fill a bar.** A list or sub-tasks showing "x of 8" and a bar on the closed card and in the Goals tab. Ties to 4.4 and goal 4.
- **Undo after Change Type,** or keep the old goal data hidden so switching back restores it. Ties to 4.5 and goal 7.
- **Fix the Per Day day picker.** Name real weekdays (Mon–Fri), share the week's total over the picked days, and never change the week total silently when switching Week/Day. Ties to goal 3 (`13a` shows 17h 55m).
- **Hours first.** "Type an amount" on a time goal should focus hours, or accept "3.5" / "3h30". Ties to goal 5.
- **Card total for time goals.** A card-level sum of its time goals (Clients total, with one goal per client). Ties to 4.1.
- **Log history.** Tap the bar to see entries such as "Wed 1,250 · Thu 750 · Fri 750". Ties to 4.3.
- **Keep a brought list's history:** "6 of 8 done last week". Ties to 4.6 and goal 9.
- **Smart Add for weekly goals.** "X by date, Y per session" should give target X, step Y and the date. "… this week" goals like billable hours should offer "Every week?". Ties to goals 2, 3 and 9.

## 7. Anything that looked broken or wrong
- **Switching Week ▸ Day ▸ 5 Days ▸ Week turned a 25h target into 17h 55m with no notice,** and 5 Days kept 3h 35m a day (25 ÷ 7). Evidence: `12d-after-5-days`, `13a-billable-back-to-week`. High confidence it's the app.
- **"Type an amount" on a time goal focuses the minutes field** ("Amount minutes, Keyboard Focused"). Evidence: `15d-billable-type-amount.txt`. High confidence.
- **Change Type has no Undo** and loses the target, unit, step and progress. It does warn first. Evidence: `18a`, `19b`. High confidence (the behaviour is warned about, so it's a design gap).
- **The closed card shows goal totals but not a list's "x of 8".** Evidence: `21b-fri-main-closed`. High confidence.
- **Smart Add mangled the novel phrase** (title "Novel draft 20,000 words , per session Dec 31", target 500 per week). Medium confidence: this is the simulator's stand-in parser, not Apple Intelligence.
- **"27 steps reach the Target" ignores the 1,250 already logged.** Evidence: `17g`. Medium confidence it's a bug; it may be meant that way.
- **The first typed amount (1,250) didn't land** even though the field said Keyboard Focused. Evidence: `15b`. Low confidence; it's likely my test typing before the field was ready.
- **A rename lost without ✓ when the app was killed.** Evidence: `05a`. Low confidence; test artifact.

## 8. Verdict
I wouldn't switch. For the one test I set ("Do the totals roll up without me doing the maths?"): yes inside one goal (words, hours), no across parts or clients. I'd still be using it after a week, but only for the novel's morning sessions and maybe a single billable-hours glance, because the 2-tap logging and the Goals drop-down beat Notion on a phone. What would send me back to Notion for client work: no per-client rollup, no laptop, losing my data on a type change, and a project's "6 of 8" resetting to 2 items on Monday.

## 9. Test file
`<scratchpad>/switcher-study-2026-11-23-goals/Hannah/project/TasquelUITests/SwitcherTests.swift`
