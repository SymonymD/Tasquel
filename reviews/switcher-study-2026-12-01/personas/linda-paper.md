## Switcher study report: Linda, 68, retired school secretary (paper wall calendar + fridge sticky notes + AM/PM pill organizer)

**Evidence folder:** /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Linda/shots/ (each `<name>.png` has a matching `.txt` hierarchy)
**Run:** about 75 minutes, 20 tests, text size Accessibility L, Tasquel 1.2 (16). Days visited: Wed Jan 13, Mon Jan 18, Mon Feb 22 2027.

### Test-code slips (not the app), so they aren't counted against Tasquel
- **"FrankHouse" category.** The system "slide to type" tip blocked the first Add Category. My test then typed "House" onto "Frank" and saved it. I deleted it and re-added the categories properly.
- **Two "+1" taps on "Water the plants" instead of the pills.** I undid them with "−".
- **The refill turned into a List.** A tap went through the options popover. I set it back to Checkbox.
- **The first "Pick up Frank's refill" landed in the wrong week.** The test missed the Feb 22 row in Go to Week, so the task went into the week of Jan 18. I deleted it and redid it.

---

### 1. First impressions (first minute, before touching anything): 00-first-launch, 01-main-after-tour
"It's a week, not a month. The top says 'Week of Jan 11, 2027' with little numbered bubbles 11–17, and the 13th is ringed in green. Under that are big cards, like sticky notes, one per subject: Errands, Work, Fitness, Study, Appointments, each saying 'Completed: 0/0 · No tasks yet · Tap to add'."

- **Familiar:** one note per topic, like my fridge, and a strip of days like a calendar row.
- **Foreign:**
  - No month to look at.
  - No times anywhere.
  - "Completed: 0/0" feels like a report card.
  - The cards are for a working person (Work, Fitness, Study), not for a retired caregiver.
- **My guess:** a weekly to-do list, sorted by subject, that resets each week.

### 2. Per goal

**Goal 1: watch the tour, set up Frank, House, Church. Done, with trouble.**
- **Tour:** 5 pages; I read them all (01-tour-p1a…p5b).
  - At my text size every page's text is cut off mid-sentence ("For each task," / "Or type it in your own…" / "Deleted something by…"). The only cue that there's more is a thin scrollbar, so I had to scroll each page.
  - Most useful line: "Tap Edit at the bottom to add or delete categories. Deleted something by mistake? Tap Undo."
  - Page 2 told me about "type it in your own words… tap the sparkles", so I used Smart Add from then on.
- **Setting up the cards:** Edit → "+" → sheet "Add Category" → "Create New Category" → field "Category name", "Just this week" switch, Cancel / "Add Category". After adding: "Added Church · add another, or tap ✓" (02a).
  - The folder icon opened Choose Emoji… / Folder / Star / Heart / Home / Shopping. I gave Frank a Heart (03a).
  - Deleting a card warned: "This removes the category and its tasks from this week and later weeks… its tasks won't return." The red **Delete Category** button then showed an Undo toast, which my text size cut to "Delete…House" Undo".
  - I removed Work, Fitness and Study; final cards are Errands, Appointments, Church, Frank, House (04d-home).
  - The Edit-mode "+" button was not hittable on the first try. Its accessibility frame sits under "Done Editing"'s frame (02-add-cat-0a.txt). This may be a VoiceOver issue; medium-low confidence.

**Goal 2: Frank's routine. Done with trouble (two items needed fixing by hand).** Typed into "Add Task", then the sparkles ("Smart Add"):

| I typed | It became |
|---|---|
| "Frank's heart pills 8am and 8pm every day" | A repeating **goal of 1 a day**, named "Frank's heart pills 8am and 8pm". It's twice a day, so I changed Target to 2 in the goal editor ("A Day / Quantity / Per Week·Day / Days Every Day / Aim Reach·Stay Under / Step Auto", 06c–06f). Now "Today: 0 of 2 · 0/5 days" with an M T **W** T F S S strip. |
| "Check Frank's blood pressure every morning" | Repeating goal of 1 a day; "every morning" was dropped (06g-bp-result). Fine. |
| "Cardiologist Dr. Patel Thursday Jan 21 at 10:30" | One-time checkbox with the question "Until Thu, Jan 21? **Set Date** ✕" (07d). After Set Date the name became just **"Cardiologist Dr. Patel"**. The date went into a "Thu" chip and **the 10:30 was gone**. There is no time field anywhere: the date picker has Date/Week, Repeat, Remove date, Cancel, Set (09e). I typed " at 10:30" back into the name myself (tap the name → "Task name" → Save Name, 11g/11h). |
| "Refill Frank's prescription every month" | A plain **Carry Over** checkbox: "Added … · carry over". "Every month" wasn't understood. The fix was options → calendar ("Add a date") → Repeat → Never / Every 2 Weeks / **Every Month** / Every Year, then Set. Result: "Fri · monthly" (11e, 11i). It took 3 tries because of the date picker (see §7, #1). |
| "Weigh Frank every Monday" | Repeating checkbox "Weigh Frank" with a "Mon" chip. Right first time. |

- **The jump to next week.** Setting the cardiologist's date showed "**Moved to next week** — A one-time task goes into the week of its date. [OK] [Back to This Week]" and put me in the week of Jan 18 (08a).
  - I carried on typing, so the refill and the weigh-in went into next week, not this one.
  - The field's warning "Add Task · Next Week" is cut to "**Add Task ·…**" at my size (08c-refill-result, 08d).
  - I only noticed from the header. A person easily wouldn't.

**Goal 3: House. Done easily.**
- "Water the plants Tuesday and Friday": repeating goal, 1 a day on Tue, Fri. It says "Today isn't one of its days (Tue, Fri)".
- "Trash out Wednesday night": one-time "Trash out · Today"; "night" was dropped.
- "Call the plumber about the drip": carry over.
- Evidence: 12b–12f.

**Goal 4: mark both pills. Done easily, but the app can't tell morning from evening.**
- Tapped "+1" twice: "Today: 2, done · 1/5 days" with a green W (13b–13d).
- It's only a count of 2. My pill box has an AM and a PM lid; this doesn't. If Frank's evening pill is missed I can't see which one it was.

**Goal 5: 8 PM reminder. Not possible in Tasquel. I wanted Help here: not found.**
- **Tries:** task options popover (13e: Type / After This Week / Day only); long-press on the task (13f: nothing); goal editor (13g: no reminder); Settings (13h–13j).
- **The only thing found:** Settings ▸ Reminders ▸ "**Expiration Reminders** — A notification at 9 AM the day before a task's date … its last day, or for a bill that repeats every month, the day it's due."
- **No time of day, no 8 PM, no reminder per task.**
- **Help:**
  - Tries: scrolled Settings to the bottom (Appearance, Week, Reminders, Categories, Feature ideas, Support, Privacy Policy, About: Version 1.2, Build 16), checked every main-screen button, and looked in the task options.
  - There is no Help entry anywhere I looked (14a). Help opened 0 times.

**Goal 6: bake sale. Done, but the name came out broken.**
- "Bake sale Saturday Feb 20, bring 2 pies" became "**Bake sale , bring Saturday Feb 20**", a one-time goal of 2 "pies" (14d-bakesale-result).
- After Set Date it read "**Bake sale , bring**" (stray comma, "2 pies" taken out of the sentence), with "Moved to the week of Feb 15" (14e).
- It is in the right week, and I'd see it that week.

**Goal 7: Monday Jan 18. Done easily.**
- **The "Last Week" sheet came first:** "Week of Jan 11 · 1 goal partway · 1 of 11 days hit · 1 carried over · 1 left behind", with tabs Done/Goals/Carried/Left. Left showed "Trash out" with a Bring button (15a, 15b).
- **At my size the half-height sheet shows only the header and tabs; its lists are hidden below.**
- **Cardiologist:** the day strip's drop-down ("3 due this week, soonest first") shows "Cardiologist Dr. Patel at 10:30 — Frank · Thursday", and the card has a green "Thu" chip (15d). Yes, it shows on Thursday.
- **Last week's things:** pills, blood pressure and plants came back from zero; the plumber carried over; Trash out stayed behind.
- **Weigh Frank:** ticked, struck through, green dot (16b).

**Goal 8: accidental delete, then get it back. Done easily.**
- Swipe left on "Check Frank's blood pressure" → red trash → "Deleted 'Check Frank's blood pressure'" with **Undo** → back as it was (16d–16f).
- The toast reads "Delete…essure" Undo" at my size.

**Goal 9: Phoenix. Done with trouble (scrolling a half-height sheet); on return the app made sense, with one confusing duplicate.**
- **Before leaving:** Go to Week (calendar button) opens a half-height sheet with "Earlier", months, "Picked: week of …", Cancel / Go. Feb 22 was below the fold, so I had to scroll inside the sheet.
- After Go, the field said "**Add Task · Week of Feb 22**", a good cue (18b–18f).
- **Coming home, Feb 22:** see §10.

**Goal 10: readability at my text size. Done, with many problems (§7).**

**End of the last day (19d-all-1…7):**
- **Frank:** pills 0 of 2, blood pressure 0 of 1, Weigh Frank Today, Pick up Frank's refill, and the refill **twice** ("Jan 22 · late" and "Today · monthly").
- **House:** plants (off today), plumber.
- **Church:** empty this week.
- It's tidy, but it's a checklist, not my calendar.

### 3. Translation table

| Paper calendar / sticky notes | In Tasquel |
|---|---|
| Month grid on the kitchen wall | Missing. Week view only; "Go to Week" shows month grids just for picking a week. |
| Appointment written in a day box with its time | One-time task with a day chip ("Thu"). **The time is missing**, and Smart Add removed what I typed. |
| Sticky note per subject (Frank, House, Church) | Category cards, with a choice of icon. Good. |
| Pill organizer, AM and PM lids | A "2 a day" goal. AM vs PM is **missing**. |
| "Every Monday: weigh Frank" | Repeating checkbox on Mon. Good. |
| "Refill every month" | Date + Repeat ▸ Every Month (found by hand; Smart Add missed it). |
| Crossing a thing off | Tick or +1, with strikethrough and green. Good. |
| Note on the fridge for a date far off (bake sale) | One-time task moved into that date's week; "Later" tab, Go to Week. |
| Writing in the week I come home | Go to Week ▸ week ▸ Go, then add. Works. |
| Alarm or kitchen timer for 8 PM pills | Missing. Only a 9 AM "day before a date" reminder. |
| Seeing what got missed while away | "Last Week" sheet: Done / Goals / Carried Over / Left Behind. |
| Asking someone or reading the instructions | No Help found. The tour can only be read once. |
| Something stays until I throw it out | Carry Over (the plumber note survived 5 weeks). |

### 4. What I'd miss from paper, ranked
1. **Times on appointments.** The app took the 10:30 out of what I typed. *Dealbreaker.*
2. **An 8 PM nudge for Frank's evening pill.** On paper I don't get one either, but I bought a phone for this. Not possible here. *Dealbreaker* for "nothing of Frank's is missed".
3. **AM vs PM pills, seen at a glance.** *Annoying*, close to a dealbreaker.
4. **The month at a glance:** the cardiologist, the bake sale and the grandkids' weekends all in one view. *Annoying.*
5. **Big, plain, uncut writing.** Lots is cut short or squeezed at my size (§7). *Annoying.*
6. **Writing it exactly as I say it.** Smart Add rewrote "Bake sale…" into "Bake sale , bring". *Annoying.*
7. **No surprises.** Paper doesn't jump me to next week after I write a date. *Annoying.*

### 5. What Tasquel gives me that paper doesn't, ranked
1. **Repeats.** Pills, blood pressure, weigh-in and the monthly refill come back on their own every week. I never rewrite them, and they were all waiting after 5 weeks away.
2. **The "Last Week" summary on return.** It told me the cardiologist "ran out Jan 21" and the bake sale "ran out Feb 20" were left behind. Paper just sits there.
3. **Undo after deleting.** Paper has no undo.
4. **Notes that carry over** until done (the plumber).
5. **A note for a far-off week** that appears when that week comes (the refill pickup).
6. **Searching by week** (Go to Week) and the "3 due this week, soonest first" drop-down.

### 6. Ideas for the next update (design suggestions)
1. **Keep the time.** Store "10:30" as a time on one-time tasks, or at least never strip it from the name, and show it on the card. (§4 #1, goal 2 cardiologist)
2. **A reminder at a time of day, per task:** "Remind me at 8 PM". (§4 #2, goal 5)
3. **Named slots for a goal of 2 a day,** shown as two dots: "Morning" / "Evening" (or "8am" / "8pm" taken from the name). (§4 #3, goal 4)
4. **After "Set Date", don't move me.** Or make the note say "Stay here" by default, and show the week warning in full in the field. (goal 2, 08a/08c)
5. **Smart Add should understand "twice a day", "8am and 8pm" and "every month",** and keep my words in the name, with no stray commas. (goal 2, goal 6)
6. **A Help page** in Settings, and a way to see the tour again. (goals 1 and 5)
7. **Large-text layouts:** a full-width date picker, toasts that wrap instead of cutting, a full-height Last Week sheet at accessibility sizes, and no mid-word breaks. (§4 #5, §7)
8. **A month view,** even read-only, with the dated tasks on it. (§4 #4)
9. **One line per refill.** When a monthly task is "late", show it once ("Refill — Jan 22 late, next due today") instead of two identical rows. (goal 9)

### 7. Things that looked broken or wrong
1. **Narrow date picker unreadable at large text.**
   - In the "Add a date" popover from a task's options, day numbers wrap onto two lines ("1/8", "2/0") and the rows from 11 on are hidden until you scroll inside. "Repeat" is hyphenated "Re-/peat". The cardiologist's picker, anchored elsewhere, was wider and readable (09e).
   - Evidence: 10b-refill-date-picker, 11b-refill-date-picker-try2, 11c-refill-date-picker-swiped.
   - **High confidence it's the app.**
2. **Smart Add drops the time and date from a one-time task's name with nowhere else to keep them.**
   - "…Thursday Jan 21 at 10:30" became "Cardiologist Dr. Patel" plus a "Thu" chip.
   - Evidence: 07d-cardio-result, 08b-cardio-date-set, 08e-frank-card-1.
   - High confidence. The stand-in parser may differ from Apple Intelligence, but the "Set Date" step removed the text.
3. **"Bake sale Saturday Feb 20, bring 2 pies" became "Bake sale , bring".**
   - Evidence: 14d-bakesale-result, 14e-bakesale-moved-note.
   - Medium confidence: a stand-in parser here.
4. **"…8am and 8pm every day" became 1 a day, and "every month" became carry over.**
   - Evidence: 05d-after-sparkles, 08c-refill-result.
   - Medium confidence (stand-in parser).
5. **After "Set Date" the app jumps to the date's week, and my next tasks silently go there.**
   - The field warning is truncated to "Add Task ·…".
   - Evidence: 08a-cardio-question, 08c-refill-result, 08d-weigh-result.
   - High confidence on the behaviour and the truncation. My test tapped the field instead of OK, but either button leaves you in that week or needs a decision.
6. **Duplicate refill on return:** "Jan 22 · late" and "Today · monthly" both in Frank.
   - The This Week drop-down calls the late one "Frank · until Fri, Jan 22", a past "until".
   - Evidence: 19d-all-4, 19d-all-5, 19f-this-week-sheet.
   - Medium: it's probably by design, but the wording is inconsistent and it confused me.
7. **The Last Week sheet after 5 weeks away** says "Since the Week of Jan 18 · 0 of 16 days hit".
   - The goals count only one week (pills and blood pressure "0 of 7 days · week of Jan 18"). The four weeks in between aren't mentioned, though the bake sale from the week of Feb 15 is under Left Behind.
   - Evidence: 19a-home-open, 20-lastweek-full-Goals, 20-lastweek-full-LeftBehind.
   - Medium: it may be intended.
8. **"+1" works on a day the goal "isn't one of its days".**
   - Two taps on Wednesday marked the plants "1/1 day" done for the week.
   - Evidence: 12i-pills-evening.
   - Medium: maybe intended. My taps were a test slip, but a person could do the same.
9. **Text cut off or crowded at Accessibility L:**
   - Tour pages cut mid-sentence (01-tour-p1a…p5a).
   - Undo toasts "Delete…House"" and "Delete…essure"" (03a, 16e-bp-deleted).
   - Closed cards: "Frank's heart pills 8…", "Cardiologist Dr. Patel at 10:…" (15c-all-2).
   - Task options popover: the Done button is cut off at the bottom (09b, 13e).
   - Go to Week: "Week of Jan 18,…" (16g-go-to-week).
   - The Add Task field is narrow, so the typed text becomes a tall one-word column (07d-cardio-typed, 05c-typed).
   - Last Week ▸ Carried row is word-broken: "Refill / Frank' / s / pre- / scrip- / tion" beside "Go" and "Drop" (20-lastweek-full-CarriedOver).
   - The Last Week sheet at half height hides its lists (15a, 19a).
   - High confidence.
10. **Edit mode's "+" (Add Category) was not hittable on the first try.**
    - Its frame is covered by "Done Editing"'s frame (02-add-cat-0a.txt).
    - Medium-low confidence: it worked on a later run.
11. **Wording:**
    - The date picker for a dated appointment is headed "Until" and says "Until Thu, Jan 21, then it's left behind" / "Pick the task's last day" (09e, 10b). That's confusing for an appointment.
    - "Go" / "Drop" in Last Week aren't clear.

### 8. Verdict
- **Would I switch?** Not for the wall calendar. The one thing I'd judge it by is "could I trust this instead of the calendar so nothing of Frank's is missed?", and today the answer is **no**: it lost the 10:30, it can't remind me at 8 PM, and it can't tell me whether it was the morning or the evening pill that was missed.
- **Would I still use it after a week?** Yes, as **Frank's daily checklist** next to the pill box: pills, blood pressure, Monday weigh-in, monthly refill. The repeats and the Last Week summary are better than paper. The calendar stays on the wall for appointments.
- **What would send me back fully:** missing a time again, another silent jump to next week, or squinting at a cut-off date picker.

### 9. Test file
/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Linda/project/TasquelUITests/SwitcherTests.swift (test00…test20)

### 10. Over the weeks
**Monday Jan 18** (15a–16f).
- **Expected:** this week's Frank items, and the cardiologist on Thursday.
- **Found:**
  - A "Last Week" sheet first, then the week.
  - Pills and blood pressure fresh (0 of 2, 0 of 1).
  - "Weigh Frank · Today" (Monday, right).
  - Cardiologist on Thu, refill on Fri (monthly).
  - Plants back (off today), plumber carried over.
  - Trash out left behind, offered with "Bring".
- Made sense. The refill and the weigh-in had already been sitting in this week since Wednesday because of the jump in goal 2.

**Monday Feb 22, after 5 weeks away** (19a–20).
- **Expected:** a pile of missed things, my refill pickup, and something about the bake sale.
- **Found:**
  - **Last Week sheet:** "Since the Week of Jan 18 · 0 of 16 days hit · 1 done · 2 carried over · 2 left behind".
    - Done: Weigh Frank (Jan 18).
    - Goals: pills and blood pressure "0 of 7 days · week of Jan 18" only.
    - Carried: the refill and the plumber.
    - Left Behind: "Cardiologist Dr. Patel at 10:30 — ran out Jan 21 · week of Jan 18" and "Bake sale , bring — ran out Feb 20 · week of Feb 15", each with "Bring".
  - **This week:**
    - "Pick up Frank's refill" waiting (as planned).
    - Pills, blood pressure and "Weigh Frank · Today" fresh.
    - **The refill twice:** "Jan 22 · late" plus "Today · monthly".
    - Plants, and the plumber still carried after 5 weeks.
    - "Later": next refill Mon, Mar 22, "in 4 weeks".
  - **The bake sale** stayed unticked in the week of Feb 15 (19e-week-feb15) and is reported as left behind.
- **What the app did while I was away:**
  - Kept every repeat going.
  - Carried the unfinished things forward.
  - Left the dated ones behind in their weeks and told me about them.
  - Didn't count the four empty weeks of Frank's pills against me.
- Mostly it made sense. The duplicate refill and "0 of 16 days hit" (it sounds like I failed Frank, when I was away) were the confusing parts.
