## Switcher study report: Grace (fridge sticker chart), Tasquel 1.2 dev build, 2026-11-24

All evidence files are in `<scratchpad>/switcher-study-2026-11-24-goals/Grace/shots/` (each shot has a .png and a .txt). I made about 22 runs and changed no app code. One test-code slip of mine is disclosed under goal 2 and in section 7.

### 1. First impressions (the first minute)
- **The tour (01a-tour-page1…5):** I read all five pages. "Your weekly task planner that keeps you on track." To me that sounded like a planner for grown-ups. Page 2, "Three Kinds of Task", says "work toward a goal like 50 push-ups … Or type it in your own words, like 'Gym 3x per week', and tap the sparkles." Page 4 says "Tap Edit at the bottom to add or delete categories." I skipped calendar events ("Let's Go!").
- **The main screen (02a-main-first-look):** "Week of Nov 30", small day pills (30, **1st**, 2–6) and five cards: Errands, Work, Fitness, Study, Appointments. None of it was about kids.
- **What it felt like to Grace:** "It's a to-do list for work people. But the days across the top are like my chart, and it starts on Monday like mine. The cards are like the rows on the fridge. I'll make one card for each kid."
- **What the words meant to her:**
  - "Category/card": one per kid.
  - "Carry Over": an unfinished chore moves onto next week's chart.
  - "Repeating": chores that come back every week.
  - "One-Time": just this once.
  - "Goal": like reading 20 minutes.
  - "Sparkles": "the little stars button that fills it in for me".
- **What felt foreign:** there are no kids, no people, no stickers and no reward anywhere. It lives on my phone, not where the kids can see it.

### 2. Per goal

**Goal 1, a card for Ella and one for Noah: done easily, because the tour told me how.**
- Steps:
  1. Edit (bottom right) ▸ Add Category ▸ "Create New Category".
  2. Typed into the "Category name" field and tapped "Add Category". The note said "Added Ella. Add another, or tap Done.", so I typed Noah into the same field.
  3. Deleted the five ready-made cards with the red −. The confirm read "Delete Errands? This removes the category and its tasks from this week and later weeks…", with a "Delete Category" button. An Undo toast appeared.
- Left alone: the icon stays a grey folder. I didn't look for a kid icon.
- Evidence: 02d-edit, 03b-add-category-sheet, 04b-create-new-category, 05b-added-Ella, 06b-added-Noah, 07b-delete-confirm, 07d-kids-only.

**Goal 2, the six phrases: done with trouble.**
I typed each phrase in the kid's own card and tapped the sparkles ("Smart Add").
- **"Ella make bed evry day":** the simulator keyboard autocorrected "evry" to "eery". The result was a plain checkbox, "Added Ella make bed eery day · carry over" (08c-typed-phrase1, 08d-after-sparkles). Grace saw "eery", deleted it through the card's pencil ▸ trash (09b-card-edit-mode) and retyped it carefully.
- **"Ella make bed every day":** "repeating goal of 1 a day". The goal editor opened with A Day 1, Per Day, Days "Every Day", and a dot row M T W T F S S showing "0/6 days" (09d-p1-result). **This looked like my chart row.** I tapped Save Goal.
- **"Ella feed Luna evry day":** autocorrected to "eery" again, giving a plain carry-over task (10b-p2-result). Retyped as "every day", it became a repeating goal of 1 a day (11b-p2-result).
- **"Ella piano 4 days a week 20 min":** "Ella piano · repeating goal of 20m a day on 4 days", with "0/4 days" (11c-p3-result). Exactly right.
- **"Noah make bed every day":** the same as Ella's (11g-p4-result).
- **"Noah read 20 minuts every day":** "Noah read · repeating goal of 20m a day". The keyboard fixed "minuts" (11h-p5-result).
- **"Ella 10 stickers this week for allowance":** "Added Ella for allowance · one-time goal of 10 stickers", Per Week, "Target ÷ 7 days = 2 a step", with a **+2** button (11d-p6-result).
  - "stickers" was dropped from the name.
  - "this week" made it One-Time, though I meant every week.
  - Each tap adds 2 stickers.
- **My test-code slip:** in run 10 my "sparkles" lookup also matched the "Undo Smart Add" button. That undid two tasks and glued two phrases into "Ella piano 20 minElla this week for allowance" (10d-p6-result). This was not the app's fault. I cleaned it up in runs 11–12.
- **Does it look like the chart?** Inside an open card, yes: each chore has its own M–S dot row (11e-ella-card, 11i-noah-card). A closed card shows only counts ("Ella make bed 0/6 days").

**Goal 3, Tuesday: done, with Help for the 15 minutes.**
- **Ella's bed:** I tapped the circled T, like putting on a sticker. A pop-up said "Tuesday: nothing yet" with "Mark Tuesday Done" (12b-ella-bed-T-tapped). I tapped it and the dot turned solid blue.
- **Luna:** I used the big "+1" instead, with the same result (13c-ella-stickers, which shows "1/6 days" on both rows).
- **Ella's stickers:** I tapped +2, giving 2/10.
- **Noah's bed:** the same Mark Tuesday Done (14b).
- **Reading 15 of 20 minutes:** Help (Types ▸ Goal) says "tap the small + beside the step … type it and tap ✓". That button is "Type an amount". It showed "0 h _ m", I typed 15 and tapped the check (14c-noah-type-amount, 15a-noah-read-15).
  - The card showed "Today: 15m of 20m" with a part-filled ring on the T dot.
  - The day isn't counted. That's right: on the chart he'd get no sticker.

**Goal 4, Wednesday and Thursday: done easily.**
- Taps: +1 on the beds and Luna, "+20m" on piano and Wednesday's reading, "Type an amount" 25 for Thursday's reading.
- Stickers: Wednesday's 3 needed "Type an amount" 3, because +2 can't make 3. Thursday was +2.
- Evidence: 15e–15n.
- Result:
  - Ella: bed 3/6, Luna 2/6, piano 2/4, stickers 7/10 (15k-thu-ella).
  - Noah: bed 3/6, read 2/6.

**Goal 5, Friday's "how many stickers do I have?": done with trouble.**
- **Ella:** "7". Her stickers row says 7/10 (16b-fri-all-open), and the blue dots add up to the same (3+2+2). The 7 is only there because I counted stickers twice by hand.
- **Noah:** there is no total anywhere. I had to add up the rows: bed 3 + read 2 = **5**.
- **The week drop-down:** tapping the day pills ▸ Goals gave "6 goals not met yet", with lines like "Ella · 3/6 days" (16d-dropdown-goals). That's a nice list, but it's still per chore, not per kid.

**Goal 6, Noah tapped Ella's bed: done easily.**
- Simulated his tap: "+1" on "Ella make bed", which showed 4/6 (17a).
- Fix: I tapped Ella's F dot. It said "Friday: 1 of 1" with a red "Clear Friday" (17b-ella-friday-dot). I cleared it, then marked Noah's F dot done (18a, 18b-noah-friday-bed).
- "Easier than peeling a sticker."

**Goal 7, Saturday allowance: possible only by counting myself; the app doesn't know about allowance.**
- **Ella:** her stickers row shows 7/10, so no $5. Last Week's Goals list says the same (18e-sat-all-open, 18f-sat-goals).
- **Noah:** I counted his dots, bed 4 + read 2 = 6, so no $5 (18e-sat-all-open-2).
- Nothing says "earned" or "$5". "Completed: 0/4" on the cards made it look as if nobody did anything.

**Goal 8, Monday: the chores were a fresh chart (good), but the allowance goal vanished.**
- A "Last Week" sheet opened by itself: "0 done · 6 goals partway · 1 left behind". Its Left Behind tab showed "Ella for allowance" with "Bring" and "…Bring one to this week, carrying over until it's done." (19a-mon-open).
  - "0 done" stung, because the kids did a lot.
  - Its Goals tab is the old chart as a list: "Ella make bed 3 of 6 days" … "Ella for allowance 7 of 10 stickers" (20b-lastweek-goals-full).
- Every chore restarted at "0/7 days" (20c-mon-all-open). "Like a fresh chart, without me printing one."
- Last week is still there behind ‹, with its blue dots, as a view-only page (20d-last-week-view-open). "Like keeping the old chart in a drawer."
- I didn't tap Bring, because "carrying over until it's done" would keep Ella's 7.
  - I retyped "Ella 10 stickers evry week for allowance". "evry" again became "eery", giving "Ella eery week for allowance · carry over goal of 10 stickers" (21b-ella-monday).
  - I fixed it through the options button ▸ Repeating (22a-task-options) and renamed it by tapping the name (22d-ella-after-fix).
- The second Monday launch didn't reopen Last Week (that's by design). I reached it through the drop-down (20-dropdown).

**Goal 9, could Ella mark her own chores? She'd manage it, but it's Mom's phone.**
- What works: she can read "Ella make bed" and tap the big blue +1.
- What's hard:
  1. The round circle beside each chore looks like the checkbox, but tapping it does nothing on a goal (23b-ella-tapped-ring).
  2. Tapping the name opens renaming with the keyboard (22e-ella-tapped-circle). A kid could wipe out a chore name.
  3. The dots are small, and "Mark Tuesday Done" is a two-step pop-up.
  4. "+20m" and typing minutes are grown-up things.
  5. Noah is 6 and can't read the rows well (that's the goal 6 mistake).
  6. Edit and the trash cans are one tap away.
  7. Nothing tells the kids apart except the card names: no colors or faces.

**Goal 10, would I take the chart off the fridge? No.**
In Grace's words: "The chart is for the kids. They walk past it and see their stickers. This is on my phone in my purse, or in the bus. I'd still need the fridge."

**End of day one (15c-tuesday-end):** two small cards with "Ella make bed 1/6 days" and the like, and red dots beside every line. It's tidy, but it doesn't look like my kids' chart until I open a card.

**Help:** I opened it twice.
1. Q&A (03a-help-1…9): nothing about kids or people. "Is there a Someday list? Make a card for it…" hinted that cards can be anything. It partly answered me.
2. All the tabs (04a-help-*): answered me.
   - Cards: adding and deleting categories.
   - Types ▸ Goal: the day dots, "a tap on a day's dot … mark it done", and typing an exact amount.
   - Tasks: the trash can in card edit mode.
   - Modes: Repeating.
   - Weeks: Last Week.

   It is very long. The Goal paragraph alone is about 250 words, and Grace would be worn out.

### 3. Translation table
| Sticker chart | In Tasquel |
|---|---|
| The chart on the fridge | The week screen; no fridge or shared view (**missing**) |
| A row per kid | A card per kid (a category) |
| A row per chore | A task in the card; "every day" makes a repeating "goal of 1 a day" |
| Days across the top | An M T W T F S S dot row under each chore |
| A sticker | A solid blue dot (Mark [day] Done, or +1) |
| Half a sticker (15 of 20 min) | A part-filled dot ring, "Today: 15m of 20m", not counted |
| Peeling off a wrong sticker | Tap the dot, then "Clear Friday" (or −) |
| 4 days a week of piano | "4 Days" goal, "0/4 days", 20m a day |
| Counting a kid's stickers | **missing**: totals per chore only ("3/6 days"); a stickers goal I type and tap myself |
| 10 stickers = $5 | **missing** (no reward, money or "earned") |
| A fresh chart on Monday | Automatic for repeating chores; the weekly allowance goal didn't come back (One-Time) |
| Old charts in a drawer | Past weeks behind ‹, view only; Last Week summary |
| Kids' colors, names, faces | Card names only; the icon is a folder (Help says an emoji is possible) |
| Kids putting the sticker on | **missing**: no fun moment |

### 4. What I'd miss from the sticker chart (ranked)
1. **The kids seeing it on the fridge without my phone.** *Dealbreaker* for taking the chart down.
2. **A sticker total per kid, and the Saturday "you earned $5" moment.** *Annoying*: I counted Noah by hand, and Ella's count only works because I entered stickers twice.
3. **Seeing both kids at a glance.** *Annoying*: open cards are long, and closed cards show only counts.
4. **The allowance coming back each week.** *Annoying*: "this week" made it One-Time and it was left behind.
5. **The fun of a sticker, and the kids' own colors.** *Nice to have.*

### 5. What Tasquel gives me that the chart doesn't (ranked)
1. **A fresh chart every Monday** with no printing, and last week kept behind ‹. I value this.
2. **Partial minutes for reading and piano** ("15m of 20m"). The chart can't show those.
3. **Mistakes fixed cleanly** ("Clear Friday").
4. **"4 days a week" counted on any days.**
5. **I can check it from the bus between routes.** A little.

Honestly, that's modest next to the fridge.

### 6. Ideas for the next update (design only)
- **A sticker total per card.** Count the filled day-dots across the card this week ("Ella: 7 this week"), shown on the closed card and in Last Week. Ties to misses 2 and 3, and goals 5 and 7.
- **An optional reward line per card** ("10 = $5") that lights up when it's reached. Ties to miss 2 and goal 7.
- **A grid when a card is closed:** chores as rows and days as columns, small dots, both kids side by side. Ties to miss 3 and the end-of-day-one look.
- **Print or share this week as a chart** for the fridge. Ties to miss 1 and goal 10.
- **A step of 1 for countable units** (stickers) or small targets, not "Target ÷ 7 = 2". Ties to goal 2's +2.
- **When a goal says "this week", ask "Every week or just this week?"** in the Smart Add note. Ties to goal 8.
- **Tapping a goal's circle does today**, or shows "Tap +1 for today". Ties to goal 9.
- **A kid-safe mode:** marking only, with no rename, trash or Edit. Ties to goal 9.
- **Offer a color or emoji in Create New Category.** Ties to miss 5.
- **Last Week wording:** "0 done" becomes "7 of 10 days done" or similar, when goals are partway. Ties to goal 8.

### 7. Things that looked broken or wrong
1. **Typo "evry" became "eery" and Smart Add read nothing.** It made plain carry-over tasks or a carry-over goal (08d-after-sparkles, 10b-p2-result, 21b-ella-monday). The autocorrect is the simulator keyboard; a real iPhone would probably give "every". I'm sure the parser didn't recover; I'm not sure it would happen on a phone.
2. **The stickers goal steps by +2** ("Target ÷ 7 days = 2 a step", 11d-p6-result). This is the app, as Help describes it, but it's wrong for counting stickers. Sure.
3. **"Ella 10 stickers this week for allowance" became "Ella for allowance".** "stickers" left the name, and it was One-Time, so it was left behind on Monday (11d-p6-result, 19a-mon-open). This is the app. Sure.
4. **A tap on a goal's round circle does nothing** (23b-ella-tapped-ring). It's the app, and probably by design, but kids will tap it. Sure.
5. **A tap just left of a chore's name opened renaming** (22e-ella-tapped-circle). Unsure: I tapped at an offset, and it may have landed on the name field.
6. **Not the app:**
   - My "Undo Smart Add" mis-tap and the glued phrases in run 10. That was my test code; Undo worked as described.
   - An "Edit Ella" tap that didn't take in run 11. The card was still opening (the known trap).

### 8. Verdict
- **Would I switch?** No, not from the fridge chart. The fridge is for the kids, and this is on my phone.
- **After a week?** Maybe for my own record of reading and piano minutes, but entering stickers twice would wear me out by week two.
- **What would bring me in:** an automatic sticker total per kid with a "$5 earned" moment, and a grid I could print or show the kids.
- **What sends me back:** counting Noah's dots by hand on Saturday, and the allowance goal disappearing on Monday.

### 9. Test file
`<scratchpad>/switcher-study-2026-11-24-goals/Grace/project/TasquelUITests/SwitcherTests.swift`, tests test01–test23.
