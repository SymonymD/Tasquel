# Switcher study: Hannah (Notion power user, freelance copywriter and novelist)

The machine was overloaded the whole time (load average 300 to 580), so each test run took several minutes. It took 48 tests and about 2 hours 10 minutes of wall-clock time, not 60 minutes. Evidence is in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Hannah/shots/`. Each `<name>.png` has a matching `<name>.txt`.

## 1. First impressions (first minute)
- **What I thought it was:** a weekly checklist. The tour says: "Tasquel organizes your tasks into weekly checklists. For each task, you choose what happens when the week ends: it stays behind, it carries over if it's unfinished, or it comes back every week."
- **Familiar from Notion:**
  - "Three Kinds of Task": checkbox, a goal "like 50 push-ups" with a 50/50 bar, and a list. The goal bar looked like my Progress formula.
  - "Goals and lists check themselves off" sounded like a rollup.
- **Foreign:**
  - Everything is scoped to one week ("Week of Nov 30" with a day strip).
  - There are no databases, properties, views or due-date columns. Category cards stand in for databases.
- **What I expected:** a nicer phone front-end for my weekly dashboard, but not something that could hold my Projects and Clients system.
- Evidence: 00-first-launch, 01-tour-p2 to p5, 02a-home.

## 2. Per goal

**Goal 1: places for client work and the novel. Done easily.**
- Steps: Edit, then "+" (Add Category), then "Create New Category". I typed "Clients" and picked the Work (briefcase) icon from "Icon: Folder", then tapped Add Category.
- The sheet said "Added Clients · add another, or tap Done".
- For "Novel" I used "Choose Emoji…" and typed ✍️. Emoji icons felt like Notion page icons, which I liked.
- I deleted Work and Study. The popover explains that past weeks keep their history, and an Undo toast appears ("Deleted "Study" Undo").
- Misleading: the Edit-mode hint is only "Hold and drag a card to move it". Nothing says the − deletes.
- Evidence: 02b-edit-mode, 03a-add-category-sheet, 04a-create-new-category, 05b-icon-picker, 06b-after-add-clients, 07b-emoji-typed, 09b-delete-work, 09d-home-tidy.

**Goal 2: novel, 20,000 words due end of December, 500-word sessions, keeps going weekly. Done with trouble.**
- I tapped the type-and-mode button at the end of the Add Task field. Its accessibility label is "New task options: Checkbox, One-Time".
- I picked Goal and Carry Over. The hint "Moves to next week if unfinished" told me exactly what I wanted, and the field placeholder became "Add carry-over goal".
- After Return, an inline editor appeared: Quantity/Time/Custom, Target, Set. I chose Custom with unit "words" and target 20000.
- **Surprise:** the step became "+2,858". I worked out that this is 20,000 ÷ 7, as if I meant to write the whole draft this week. The sliders button ("Edit goal") showed "Target ÷ 7 days = 2,858 a step". I typed Step 500.
- Due date: Task options, then the calendar icon ("Add a date"). A picker titled "Until" says "Pick the task's last day". I picked Dec 31, and "Dec 31" now shows after the name. That works as a due date.
- Evidence: 11a-new-task-options, 12a-goal-carryover-picked, 13a-after-return, 14b-unit-menu, 15a-custom-unit, 16b-target-set, 17a-edit-goal, 18b-goal-saved, 19b-add-a-date, 20c-novel-card.

**Goal 3: the work week in my own words. Done with trouble.**
- I used Smart Add (the sparkles) in Clients. The simulator uses the simpler stand-in parser, not Apple Intelligence.
- "Billable hours 25 this week" became "Billable hours week · one-time goal of 25 this". The name was wrong, the unit was "this", the type was Quantity and the step was +4.
- I fixed it in Edit goal: unit Time (25 h), Days 5, Step 1 h. I renamed it by tapping the title ("Task name" field).
- "Acme rebrand: 8 deliverables" was right: "one-time goal of 8 deliverables". The step was +2, though, which is odd for things I finish one at a time.
- "Send Acme invoice Friday" was right: a checkbox showing "Fri", "one-time".
- Evidence: 21a-billable-typed, 21b-billable-smart-added, 22b-billable-time-unit, 23a-5-days-auto, 23c-billable-saved, 23d-tapped-title, 24a-renamed, 24b-acme-smart-added, 24c-invoice-smart-added.

**Goal 4: Acme progress rolls up from 8 named deliverables. Done with trouble.**
- Ways the app offers:
  - (a) A goal of 8 that I tap up by hand. The count doesn't know which deliverables are done.
  - (b) The List type: I changed the type to List and added the 8 items with "Add Item".
  - (c) A checkbox with sub-tasks (the "+" on a checkbox task). I saw this but didn't use it.
- Switching to List warned: "Change to List? This clears the goal target and progress." I tapped "Change Type".
- **The rollup is hidden:**
  - An open list shows no count or ring on its row, while a goal shows a progress ring.
  - "2 of 8" only appears after folding the list with the chevron. Help ▸ Types told me this: "(it shows how many are checked)".
  - The closed card shows only "Completed: 0/3".
- Evidence: 25b-acme-list-picked, 26b-acme-list, 27c-acme-with-items, 36e-acme-2-done, 37a-acme-folded, 33a-help-types.

**Goal 5: log Wednesday (1,250 words, 3.5 h, 2 deliverables). Needed Help, done with trouble.**
- I found no way to type an amount:
  - Try 1: tapping "0/20,000" did nothing.
  - Try 2: long-pressing +500 just added 500.
  - Try 3: the Edit goal panel has only Target, Step and Days.
- Help ▸ Types only says: "Tap + under the bar to count one step … or − to take one back".
- Workaround for words: +500 twice, change the step to 250, tap once, change it back to 500.
- Workaround for hours: +1h three times, then a 30 m step for one tap, then back to 1 h.
- Deliverables: two taps on circles. The checked items moved below the rest.
- Result: 1,250 of 20,000 words; 3h 30m of 25h.
- Evidence: 34b-tapped-count, 34c-longpress-plus, 35a-novel-1000, 35c-novel-1250, 35d-step-back-500, 36a-billable-3h, 36c-billable-3h30, 36e-acme-2-done.

**Goal 6: billable target to 20 h, novel step to 750. Done easily.**
- I made both changes in the sliders editor.
- Before: 3h 30m of 25h and 1,250 of 20,000. After: 3h 30m of 20h with "Add 60 minutes" still there, and 1,250 of 20,000 with "Add 750". Nothing else moved.
- Confusing: once a step is typed, the Days control shows neither 5 nor 7 selected ("Target ÷ Step = 20 steps"). My Mon–Fri choice looked forgotten.
- Evidence: 38a-before, step-Billab-20, 38b-billable-20h, step-Novel -750, 38c-novel-step-750.

**Goal 7: novel turned into another type by mistake, then restored. Not possible in Tasquel; I rebuilt it by hand.**
- The change warns "Change to Checkbox? This clears the goal target and progress." After confirming there is no Undo.
- Switching back to Goal gave "No target yet" with the unit reset to Quantity. The name, the Dec 31 date and Carry Over survived. The words, unit, target and step did not.
- I opened Help ▸ Tasks: Undo is only described for deletes and Smart Add. Not answered.
- I re-entered "words" and 20000, set the step to 1250 for one tap, then set it back to 750. That gave 1,250 of 20,000 again.
- Evidence: 39a-change-to-checkbox-alert, 39b-after-change, 39c-novel-now-checkbox, 40b-novel-goal-again, 41a-help-tasks, 42c-novel-restored.

**Goal 8: Thursday and Friday. Done; the totals show only inside open cards.**
- Thursday: +750 words, +1h ×4, and 2 deliverables (I had to unfold the list first).
- Friday: +750 words, +1h ×3, 2 deliverables, and I checked off the invoice.
- On Friday the totals were 10h 30m / 20h and 2,750/20,000 words, readable only with cards open.
- No week summary: tapping the logo ("This Week") or the day strip did nothing on the current week. The closed cards show only "Completed: 1/3" and rings.
- Evidence: 43a-thu-home, 44a-thu-logged, 44c-fri-logged, 44d-fri-home-closed, 45a-fri-this-week-button, 45b-fri-week-days-tapped.

**Goal 9: next Monday. Done easily; matched what I expected.**
- What I expected: the novel carries over with its words; billable hours and Acme, both one-time, stay in last week.
- What I found:
  - Novel: 2,750 of 20,000, step 750, Dec 31.
  - Clients: empty.
  - Last week (‹) still had 10h 30m of 20h and the 2 unchecked deliverables.
- Help's "Can I bring back a task…" told me the fix. I picked Carry Over on last week's Acme rebrand, and only "Brand voice guide" and "Press release" came into this week, with the toast ""Acme rebrand" is here from the week of Nov 30, carrying over".
- The project's 6-of-8 history doesn't come along: this week it reads 0 of 2.
- Evidence: 46a-mon-home, 46c-mon-all-open-scrolled, 47a-last-week, 47b-last-week-clients, 47e-after-done.

**Goal 10: taps to log one writing session. Done easily: 2 taps.**
- Tap the Novel card, then tap +750. Notion takes about 5 taps plus typing.
- Evidence: 48a-open-app, 48b-tap1-novel-open, 48c-tap2-logged.

**Help visits:**
1. Q&A and Types (exact amounts, list progress). The list question was answered. The exact-amount question was answered only by omission: "+ or −".
2. Tasks (undo for a type change). Not answered.

The Q&A answer "Is a date a deadline?" also confirmed my Dec 31 until-date.

## 3. Translation table

| Notion | Tasquel |
|---|---|
| Database (Projects, Clients) | Category card. No properties or columns. |
| Page emoji icon | Category icon, emoji supported |
| Status property | Done / not done only. No In progress or Blocked. |
| Due date | "Until" date: the task's last day, badge "Dec 31", reminder at 9 AM the day before |
| Progress formula (words ÷ goal) | Goal with a custom unit and a progress bar, no formula needed |
| Number property I type into | Missing. Only fixed +/− steps. |
| Rollup from related items | List type, "2 of 8" only when folded, plus the card's ring. No %. |
| Relation (client ↔ time log) | Missing |
| Time log with summed hours | A Time goal keeps a running total (10h 30m / 20h). No entries, no per-day log, no per-client sums. |
| Weekly dashboard of linked views | Home screen of week cards and "Open all cards". No cross-card totals. |
| Filters, sorts, views | Sort Cards and Sort Checked Items only. No filters. |
| Recurring template | Repeating (weekly only; "Not yet" for monthly) and Carry Over |
| Formulas | Missing (only the automatic step = target ÷ days) |
| Page history / undo | Undo for deletes and Smart Add only |
| Archive | Past weeks, view only, with bring-back |
| Laptop / web / sync | Missing ("Your tasks stay on this device") |

## 4. What I'd miss from Notion (ranked)
1. **Laptop or web access and sync.** I plan on my laptop. *Dealbreaker.*
2. **A real time log with roll-ups across weeks and clients**, for invoicing (hours per client per month). *Dealbreaker for billing; I'd keep Notion for that.*
3. **Typing an exact amount** (1,250 words, 3.5 h). The step-swapping workaround is silly. *Annoying, close to a dealbreaker for word counts.*
4. **Visible rollups:** list progress on the row, a project total that survives carry-over, and a week summary. *Annoying.*
5. **Undo or history.** One wrong tap wiped my words. *Annoying.*
6. **Properties and relations** (client, rate, status). *Nice to have in this app.*
7. **Formulas.** *Nice to have.*

## 5. What Tasquel gives me that Notion doesn't (ranked)
1. **Weeks handled for me.** The novel arrived on Monday with 2,750 words, and the unfinished deliverables came forward with only the unchecked items. Notion needs date filters and manual moving.
2. **Speed:** 2 taps to log a session.
3. **Goal bars with no formula**, with units (words, hours) and an until-date with a reminder.
4. **Smart Add, when it parses right** ("Acme rebrand: 8 deliverables" and "Send Acme invoice Friday" were right first time).
5. **Self-checking lists**, and clear hints like "Moves to next week if unfinished".

Honestly, this is a great weekly habit and word-count tracker, and not much more for me.

## 6. Ideas for the next update
- **Let me type an amount:** tap the count, or long-press + for "Add…". (Section 4 item 3, goal 5.)
- **Show list progress on the open row** (ring and "2 of 8"), and keep the project total when it carries over, for example "6 of 8 · 2 left". (Section 4 item 4, goals 4 and 9.)
- **Undo for Change Type**, or keep the goal's data so switching back restores it. (Section 4 item 5, goal 7.)
- **A This-Week summary** of every goal's total in one sheet. (Goal 8.)
- **Smart Add fixes:**
  - "hours" should mean a Time goal, and "this week" shouldn't become a unit or stay in the name. (Goal 3.)
  - Countable items like deliverables should default to a step of 1. (Goal 3.)
- **Relabel Days as "Spread over 5 days (Mon–Fri)"** and keep it visible after a step is typed. (Goals 3 and 6.)
- **A per-day log or export of what was logged**, for billing. (Section 4 item 2.)
- **Sync, iPad and Mac.** (Section 4 item 1; it's already in Feature Ideas.)

## 7. Anything that looked broken or wrong
1. **The goal editor with a Custom unit overflows the card.**
   - The unit field reads "wo…" and "Save Goal" is cut off at the right.
   - Frames end at x=430 on a 402-pt screen (unit field {356.7, w 73.7}; Save Goal {214, w 216.3}).
   - The Time-unit editor fits (23a).
   - Evidence: 17a-edit-goal, 18a-step-typed.
   - *High confidence it's the app.*
2. **The goal count wraps mid-number** as "1,250/20,0" then "00" on the next line, when the task has a date badge.
   - Evidence: 35d-step-back-500, 48c-tap2-logged.
   - *High confidence.*
3. **Smart Add misparsed "Billable hours 25 this week"** into the name "Billable hours week", unit "this", step 4.
   - Evidence: 21b.
   - *Medium confidence:* this is the simulator's stand-in parser, so Apple Intelligence may do better. But it's wrong as shown.
4. **The ✍️ category icon renders as a "?" box**, and the "Novel" title sits centered rather than next to its icon like the other cards.
   - Evidence: 09d-home-tidy, 37b-home-day1.
   - *Low confidence for the glyph:* the simulator's emoji keyboard also showed "?" boxes (06c-choose-emoji). Medium-low for the alignment.
5. **The bring-back dialog "Brought to this week"** offers "Back to This Week" while the screen already shows the week of Dec 7.
   - Evidence: 47e-after-done.
   - *Low to medium confidence;* confusing at least.
6. **The Days 5/7 control shows nothing selected once a step is typed.**
   - Evidence: step-Billab-20.txt.
   - Probably by design, but it looks like my setting was lost.
7. **Not app bugs** (my test code): early taps on Edit hit the tour's Next button, and one Thursday tap failed because I had folded the list myself.

## 8. Verdict
I wouldn't switch from Notion, but I would add Tasquel. I'd still use it after a week as my morning word counter and weekly client checklist, because the weekly carry-over and 2-tap logging beat Notion on the phone.

What would send me back:
- not being able to type an exact amount;
- no laptop access;
- billable hours that vanish into last week with no log or totals I can invoice from;
- the type change that silently wiped my 1,250 words.

## 9. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Hannah/project/TasquelUITests/SwitcherTests.swift`
