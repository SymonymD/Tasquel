## Lena (Google Sheet job-hunt tracker), switcher study 2026-11-24 (goals)

Evidence folder: `<scratchpad>/switcher-study-2026-11-24-goals/Lena/shots`. Each screenshot `<name>.png` has its hierarchy in `<name>.txt`. I used about 28 runs over roughly 60 minutes, and changed no app code.

Smart Add caveat: it ran the simulator's rules-only stand-in, not Apple Intelligence, so the phrase results in goal 2 may differ on a phone.

---

### 1. First impressions (the first minute)
- **The tour** (01-tour-p1…p5) sold it as "Your weekly task planner that keeps you on track". Three ideas from it stuck with me:
  - "Three Kinds of Task" (Checkbox, Goal, List), with "50/50" on the goal.
  - What happens when the week ends (stays behind, carries over, comes back).
  - Typing a task in your own words and tapping the sparkles.
- **The main screen** (02a-main) is "Week of Nov 30", a strip of days (30, **1st**, 2…6) and five cards each saying "Completed: 0/0 · No tasks yet · Tap to add".
- **My first read** was "a weekly to-do list with counters", not a tracker. Familiar from my sheet: a week as the unit and targets with progress like "0/10". Foreign:
  - no rows or columns;
  - nowhere to put a company, role, date or status;
  - no totals across weeks.
- **What I hoped** was that a Goal could be my header row, ideally with conditional formatting.

### 2. Per goal

**Goal 1. A place for the job hunt: done, with a small detour.**
- The tour said "Tap Edit at the bottom to add or delete categories". Edit showed "Add Category" in the bottom bar (02e-edit-mode).
- The sheet first lists **Saved Categories**: Errands…Appointments, each marked "Added" and greyed out. There is nowhere to type until you tap "Create New Category" (g1a-add-category-sheet). My first try found no field, so I tapped ✓ and the sheet closed.
- Second try:
  - "Create New Category" opens a field ("Category name"), an "Icon: Folder" menu (I picked Work), "Just this week" and "Add Category" (g1e-create-new, g1g-icon-picker, g1h-ready-to-add);
  - the confirmation reads "Added Job Hunt. Add another, or tap Done." (g1i-after-add).
- That's 2 tries and no Help.

**Goal 2. The five phrases, each with Smart Add (the sparkles): done, with trouble. 3 of 5 needed fixing.**
| Typed | What the app made | One tap adds | Day or week |
|---|---|---|---|
| "Apply to 10 jobs a week" | Repeating goal named **"Apply to"**, unit "jobs", target 10. Note: "Added Apply to · repeating goal of 10 jobs" (g2f-p1-added) | **+2** ("Target ÷ 7 days = 2 a step") | Week |
| "3 coffee chats this week" | **Checkbox, One-Time** named "3 coffee chats this week". Note: "Added 3 coffee chats this week · one-time" (g2g-p2-added). Not a goal at all. | Nothing to count | – |
| "5 LinkedIn messages a day on weekdays" | Repeating goal named "5 LinkedIn messages a day", **"repeating goal of 1 a day on 5 days"**: A Day = Quantity **1**, Per Day, Days "5 Days" (g2h-p3-added) | +1 = the whole day | Day, any 5 days |
| "Finish the case study by Friday" | Checkbox, Carry Over, "until Fri, Dec 4", with a green "Fri" tag (g2i-p4-added) | Check | – |
| "Follow up with recruiters: Acme, Globex, …" | List, Carry Over, 5 items: "carry over list of 5" (g2k-card-after-five) | Check an item | – |

Fixes I made:
- **"Apply to"**:
  - **Step:** I opened the sliders ("Edit goal") and set Step to 1, because one application should be one tap (g2n-p1-step-1, g2o-p1-saved).
  - **Name:** I tapped the name to edit it and added " jobs" (g2z7, g2z9).
- **Coffee chats:**
  - I tapped the "Task options" icons, then Goal and Repeating (g2v-coffee-options, g2z-coffee-goal-picked).
  - It then showed "Quantity [Target] Set", with "No target yet", even though "3" is in the name (g2z3-coffee-after-done).
  - I typed 3 and tapped Set, which gave 0/3 counting by +1 (g2z6).
- **LinkedIn:**
  - I set "A Day" to 5 and Step to 1 (g2x-linkedin-5-step-1). With Step on Auto, "One step does a day: 5" (g2q-linkedin-5-a-day).
  - The Days menu only offers counts ("Every Day, 6 Days, 5 Days … 1 Day"), so I couldn't say Mon–Fri (g2r-linkedin-days-menu).
  - That menu also stayed open over "Save Goal", so my first save attempt was lost.
- Smart Add's own note and the auto-opened goal editor ("change what it got wrong, then Save Goal") made each result clear, which I liked.

**Goal 3. Company names as well as the count: done with trouble. The two can't be linked in Tasquel.**
- **Three tries on the goal first:**
  - the "+" beside +1 only takes a number ("Amount jobs", g3a-type-amount);
  - the unit menu offers only "Quantity / Time / Custom" (g3b-unit-menu);
  - a long-press did nothing (g3c-long-press);
  - the type options are either/or: Checkbox, Goal or List (g3d-goal-options).
- **Help visit 1** (Settings ▸ "How to Use Tasquel", Q&A tab, then Types tab; h1-help-0…8, h1-Types-0…4):
  - It explained steps ("a day's share of the target, rounded to an easy step"), Per Day vs Per Week, lists and sub-tasks.
  - **It said nothing about recording names with a count.** It didn't answer my question.
- **What I did:**
  - Smart Add "Applied: HubSpot, Canva, Zapier" made a list, and I checked each company (g3e-applied-list-added, g3f-companies-checked).
  - Then +1 three times on "Apply to jobs", giving 3/10 (g3g-apply-3-of-10).
- **The count and the names are separate entries.** Nothing keeps them in step.
- **The list looks finished:** with all three checked, "Applied" turned green and struck through, as if my applications were done (g3f).

**Goal 4. Wednesday and Thursday: done easily, once set up, but every application is logged twice.**
- **Wednesday:**
  - I added Figma and Notion with "Add Item" (one per line, Return) and checked them;
  - +1 twice on applications (shown as 5/10 in g4j-wed-apply-5);
  - +1 on coffee chats;
  - +1 five times on LinkedIn, which showed "Today: 5, done" with Wednesday's dot filled;
  - checked Acme (g4c…g4i).
- **Thursday:** Airtable and Stripe, +2 on applications, coffee +1, LinkedIn +3 ("Today: 3 of 5"), checked Initech (g4k-thu-launch…g4q-thu-top).
- The closed card shows a neat summary, for example "Apply to jobs 5/10" and "5 LinkedIn mes… 1/5 days" (g4k-thu-launch).
- My first Wednesday +1 taps missed. That was my test code, not the app (see section 7).

**Goal 5. Friday tally: done easily.**
- I checked the case study and did +1 five times on LinkedIn (g5c-fri-card-after).
- **Applications:** 7/10.
- **Days with 5 messages:** "2/5 days". The Wednesday and Friday dots are filled; Thursday shows a partial ring, and tapping it says "Thursday: 3 of 5", with "Mark Thursday Done / Clear Thursday" (g5d-thu-dot).
- Tapping the days strip, then **Goals**, gave "3 goals not met yet: Apply to jobs 7/10 jobs · 3 coffee chats 2/3 · 5 LinkedIn messages a day 2/5 days" (g5g-dropdown-goals).
- This is the closest thing to my header row, and I found it by accident while exploring.

**Goal 6. Something like turning green: done easily.**
- I added a trial coffee chat, then took it back with −.
- At 3/3 the circle becomes a **green check**, the name is struck through, and the bar and "3/3" turn green (g6a-coffee-hit-card).
- LinkedIn day dots fill in blue on days the target is hit.
- The closed card's lines have green or red dots (g11a-monday-main-closed).
- This is equivalent to my conditional formatting.

**Goal 7. Target 15 from now on: done easily.**
- In "Edit goal" I changed Target 10 to 15, which showed "Target ÷ Step = 15 steps", then Save Goal. The goal now reads 7/15 (g7b-target-15-typed, g7c-target-15-saved).
- Next week shows 0/15 (g8d-swipe-left-extra).
- The catch: last week's record now reads "7 of 15", although 10 was the target for most of that week (g9m-lastweek-Goals).

**Goal 8. An application counted twice: done. The count was easy; removing the list entry was hard.**
- **Count:** I simulated a slip (8/15), then fixed it with "−" (g8a-double-counted, g8b-fixed-with-minus).
- **List:** adding Stripe again showed "Duplicate" tags and '"Stripe" is already in Applied' with Undo (g8c-stripe-twice), which is nice.
- Removing the extra one took three tries:
  1. **Swipe left** (my Reminders habit) **jumped to next week**, "Week of Dec 7" (g8d-swipe-left-extra).
  2. A long-press did nothing (g8f-longpress-stripe).
  3. Tapping the name, deleting the text and pressing Return worked: "Deleted "Stripe" Undo" (g8g, g8h, g8i-after-clear). I would never have guessed this.

**Goal 9. Monday: done easily, and mostly as I expected.**
- **What I expected:**
  - the counts reset to 0;
  - recruiters I hadn't followed up with stay;
  - the finished case study is gone;
  - last week kept like old rows in my sheet.
- **What I got:**
  - A "Last Week" sheet: "Last Week · Week of Nov 30", "2 done · 3 goals partway · 1 carried over", with tabs Done / Goals / Carried Over / Left Behind.
  - Carried Over listed "Follow up with recruiters" with Go and Drop, and "Unfinished last week, so they're in this week too." (g9a-mon-launch).
  - Goals tab: "Apply to jobs, 7 of 15 jobs" and so on (g9m-lastweek-Goals).
  - In the card: 0/15, 0/3, 0/5 days. The follow-up list carries **only** Globex, Umbrella and Stark. The case study is gone (g9e-mon-card, g9f-mon-card-2).
  - Last week is kept and read-only through ‹ (g9g-last-week-view…g9i). The review comes back from the days drop-down ("Last Week" button, g9k).
- **Surprises:**
  - "2 done" counts my **Applied log as done** (g9m-lastweek-Done).
  - The Applied list stayed behind with last week, so **this week has no list to log into**.

**Goal 10. Taps to log one application.**
- **Count only,** from the closed cards: **2 taps** (open card, +1; g10a-start → g10b-count-logged-2-taps).
- **Count and name,** with the list already this week: about **6 taps plus typing** (Add Item, type, Return, keyboard down, check the item, scroll up, +1).
  - The list sits at the bottom and +1 at the top, so there is scrolling between them.
- **First application of a new week: 10 or more taps,** because the list has to be remade.
  - "Applied: Datadog", with one company, made a **checkbox** named "Applied: Datadog", not a list (g10c-new-applied-list-added).
  - I renamed it, switched it to List and added the items again (g10h…g10k-monday-applied).
- **My sheet on the phone:** about 5–6 taps plus typing for a row with company, role and date. The header count updates itself, so it's one entry, not two.

**At the end of the first day** (g2z9-card-end-of-goal2, g3g-apply-3-of-10, closed-card summary g4a-wed-launch) it looks tidy and motivating. The card is long, though, and the application log is under everything else.

### 3. Translation table
| Google Sheet | Tasquel |
|---|---|
| Job-hunt tab | Category card "Job Hunt" |
| Header target "10 applications/week" | Goal, Per Week, Repeating (Step fixed to 1) |
| "3 coffee chats" | Goal Per Week 3 (needed a manual fix) |
| "5 LinkedIn a day, weekdays" | Goal Per Day 5, "5 Days" (any 5 days; **no Mon–Fri**) |
| Conditional formatting, green when hit | Green check, green bar, strike-through; day dots; red or green dots on the closed card |
| Row per application (company, role, date, status) | List item: company only, checked or not. **Role, date and status are missing** |
| COUNTIF of rows equals the count | **Missing**: a separate +1 tally |
| Recruiters tab | List "Follow up with recruiters"; Carry Over brings the unchecked ones forward |
| Deadline column | Date on a task ("until Fri"), reminder at 9 AM the day before |
| Fix a cell | − button; clear an item's name to delete it; Undo |
| Past weeks' rows | ‹ previous week (read-only) and the Last Week review |
| Totals since I started, charts | **Missing** ("Stats & Charts" is only a Feature Idea) |
| Filter or sort by status | **Missing** |
| Open on my laptop | **Missing** ("Your tasks stay on this device") |

### 4. What I'd miss from my Google Sheet, ranked
1. **A real application record** (role, date applied, status, next step). *Dealbreaker as a replacement.* I'd keep the sheet for the pipeline.
2. **One entry that is both the name and the count.** Two separate entries will drift. *Annoying*, close to a dealbreaker.
3. **Totals across weeks or the whole search**, and a history view. *Annoying.*
4. **A log list that starts empty each week.** None of One-Time, Carry Over or Repeating does it. *Annoying.*
5. **Weekday-specific daily targets.** *Annoying.*
6. **Laptop access** (I apply from the laptop). *Annoying.* I'm not sure whether Google Sheets' offline or mobile editing has changed recently.
7. **Filter and search.** *Nice to have.*

### 5. What Tasquel gives me that my sheet doesn't, ranked
1. **The automatic weekly reset plus the Last Week review** ("2 done · 3 goals partway · 1 carried over"). My sheet needs a new block every Monday.
2. **Unfinished follow-ups carry forward on their own.** Only Globex, Umbrella and Stark came along.
3. **A one-tap +1 on the phone**, with the pace visible ("3 goals not met yet" in the drop-down).
4. **Per-day dots for LinkedIn**, so I can see which days I hit 5 without formulas.
5. **Deadlines with a reminder.**
6. **Duplicate warnings in lists.**
7. **Smart Add**, when it reads the phrase right. It didn't for 2 of my 3 numbers.

### 6. Ideas for the next update
- **Let a goal count a list's checked items**, or let +1 take an optional name. This fixes goal 3 and miss #2: one entry that is both the count and the record.
- **A "Log" list mode** that starts empty each week and keeps past entries in history, and is never marked "done". This addresses goals 9 and 10 and miss #4, including the "2 done" in the review and the green, struck-through log.
- **Smart Add fixes:**
  - "N things this week" should make a Per Week goal of N (goal 2, phrase 2). Help itself says "49 pull-ups this week" is Per Week.
  - "5 … a day on weekdays" should be 5 per day on Mon–Fri (goal 2, phrase 3).
  - Keep the noun in the name: "Apply to jobs", not "Apply to" (phrase 1).
  - Pre-fill the target from the name when switching a task to Goal (the coffee chats).
- **Step 1 by default for small whole-number counts.** One tap that adds 2 applications is wrong (goal 2, phrase 1).
- **Pick specific days for Per Day goals,** such as Mon–Fri (miss #5).
- **Keep each week's own target** when it is changed (goal 7).
- **Swipe left on an item to delete it,** or limit week-swiping to the header or background (goal 8).
- **A multi-week history and running totals for a goal** (miss #3; "Stats & Charts" is already listed under Feature Ideas).

### 7. Anything that looked broken or wrong
1. **"3 coffee chats this week" became a one-time checkbox** (g2g-p2-added). Help says "49 pull-ups this week" is Per Week. Confidence it's the app: high, though it was the rules-only stand-in.
2. **"5 LinkedIn messages a day on weekdays" became 1 a day on 5 days** (g2h-p3-added). Help says "7 pull-ups a day" means 7 per day. Confidence: high, same stand-in caveat.
3. **"Apply to 10 jobs a week" was named "Apply to"** (g2f-p1-added). Confidence: high.
4. **Default step of 2 for a weekly target of 10** (g2f, g2l-card-reopened). This is as designed, but a poor fit for whole counts.
5. **Next week's view of a Repeating list showed this week's items checked** (g11c-next-week-applied: Datadog and Plaid checked under Dec 14). Goals in the same view reset to 0, and Help says repeating tasks come back unchecked. Confidence: medium; it may only be how a future week is previewed. I set the list back to Carry Over afterwards (g11d).
6. **A list with every item checked counts as "done"** in the review ("2 done", g9m-lastweek-Done) and is struck through. This is by design, but misleading for a log.
7. **Swipe left on a list item changed the week** (g8d). By design, but surprising. Confidence: high; the swipe was on the item itself.
8. **One company after "Applied:" made a checkbox; three made a list** (g10c vs g3e). Minor inconsistency.
9. **The Days menu stayed open over Save Goal**, so my first LinkedIn save didn't happen (g2t-linkedin-before-save). Probably expected behaviour for a menu; low concern.
10. **Not the app:**
    - Wednesday's first +1 taps on "Apply to jobs" missed. The button sat under the translucent header and my test tapped it there (g4e-wed-apply). Redone in g4j.
    - "Close Job Hunt" wasn't hittable for my test.
    - The Help tabs Tasks and Weeks weren't reached because of my test's scrolling.

### 8. Verdict
- **Would I switch? Not fully.** It does keep me honest on the **numbers**: the reset, the Last Week review, the green checks and the day dots all beat my header row for daily nudging.
- **The application log is the problem.** The count and the names are separate, and the log has no role, date or status. Each week also starts without a log list.
- **After a week:** I'd probably still use it, for the pace only (goals and follow-ups), with the sheet beside it for the pipeline.
- **What would send me back:** the double entry drifting out of step, plus no totals across weeks. Recruiters ask "how many have you sent?", and Tasquel can only tell me this week's number.

### 9. Test file
`<scratchpad>/switcher-study-2026-11-24-goals/Lena/project/TasquelUITests/SwitcherTests.swift` (tests test00–test28)
