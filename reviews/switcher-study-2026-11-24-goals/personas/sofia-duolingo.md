# Switcher study: Sofia (Duolingo 412-day streak + Anki), Tasquel 1.2 dev build

I changed no app code. I made 20 runs, all passing. Evidence is in `<scratchpad>/switcher-study-2026-11-24-goals/Sofia/shots/` (each `<name>.png` has a matching `<name>.txt` tree).

## 1. First impressions (first minute)
I skimmed the 5-page tour (`01a-tour-1…5`): "Welcome to Tasquel / Your weekly task planner that keeps you on track", then "Three Kinds of Task", "You Decide What Happens Next", "Organized by Category" and "Your Calendar, Alongside". One line stuck: "Or type it in your own words, like 'Gym 3x per week', and tap the sparkles".
- **What I thought it was:** a weekly to-do board. It has five starter cards (Errands, Work, Fitness, Study, Appointments), a day strip "30 1st 2 3 4 5 6" under "Week of Nov 30", and week arrows at the bottom (`01c-edit-mode.png`).
- **Familiar:** the "goal like 50 push-ups" idea, which is like my daily XP target.
- **Foreign:** everything is built around the **week**. There's no flame, no counter, no "today" screen. My first thought was: "Where's my streak going to live?"

## 2. Per goal

**Goal 1. Make a place for Portuguese: done easily.**
- Steps: Edit → "Add Category" → "Create New Category" → typed "Portuguese" (placeholder "Category name").
- For the icon I tapped "Icon: Folder" → "Choose Emoji…" → 🇧🇷, then the form's "Add Category". The confirmation read "Added Portuguese · add another, or tap ✓".
- The tour line "Tap Edit at the bottom to add or delete categories" led me straight there.
- The icon menu has no language, globe or flag icon (Folder, Star, Heart, Home, Shopping, Work, Exercise, Reading, Art…), so I needed the emoji.
- Evidence: `02b-edit-mode`, `02c-add-category`, `03b-typed-name`, `04a-icon-picker`, `05b-flag-typed`, `05c-added`, `06b-portuguese-open`.

**Goal 2. Add five tasks: done easily.** I used Smart Add (the sparkles) in the "Add Task" field. Each one opened a goal editor with "Save Goal", and each showed a note with "Undo".

| What I typed | Note shown | What it made | One tap adds | Counts |
|---|---|---|---|---|
| Portuguese 15 minutes every day | "Added Portuguese · repeating goal of 15m a day" | "Portuguese", Goal + Repeating, A Day: Time 0h 15m, Per Day, Days "Every Day", "One step does a day: 15m". Shows **0/6 days** (set up on Tuesday) | +15m ("Add 15 minutes") | Each day (dots) |
| Anki 100 cards a day | "…repeating goal of 100 cards a day" | "Anki", Custom 100, Unit "cards", Every Day, 0/6 days | +100 | Each day |
| Podcast episode Mon, Wed, Fri | "…repeating goal of 1 a day on 3 days" | "Podcast episode", Quantity 1, Days "3 Days" (= "3 days a week") | +1 | Any 3 days of the week |
| Learn 40 new words this week | "Added Learn · one-time goal of 40 new words" | Named just "**Learn**", Custom 40, Unit "new words", Per Week, "Target ÷ 7 days = 6 a step" | +6 | Week total |
| Call Rafael's mom in Portuguese on Sunday | "…· one-time" | Checkbox, One-Time, "Sun" under the name | Checks it off | Once |

- The podcast's **Mon, Wed, Fri was lost.** The Days menu offers only "Every Day / 6 Days … 1 Day", with no weekday choice (`10b-days-menu`).
- On Tuesday, which isn't a podcast day, the podcast still asked "Today: 0 of 1" with a +1.
- The podcast's day row looks identical for all seven days, so nothing shows M/W/F (`08f`, crop `scrop08f.png`).
- Help later confirmed this is intended: "3 for 'Mon, Wed, Fri' … whichever days".
- Evidence: `07b-phrase1-sparkled`, `08b-anki`, `08c-podcast`, `08d-words`, `08e-call`, `08f-card-all`.

**Goal 3. Tuesday's log: done easily.**
- Practice: I tapped the small "+" (label "Type an amount"). A number pad opened with h/m boxes, ✓ and ✗. I typed 10 and confirmed, and it showed "Today: 10m of 15m". Then I typed 5, and it showed "Today: 15m, done" with Tuesday's dot filled.
- Anki: "+100" gave "Today: 100 cards, done".
- Words: "Type an amount" 12 gave "12/40 new words".
- Logging two sessions the way they happened felt natural.
- One letdown: the card header still said **"Completed: 0/5"** after I'd done everything for the day.
- Evidence: `09b-pt-10-typed`, `09b-pt-10-after`, `09c-pt-5-after`, `09e-words-12-typed`, `09f-tuesday-end`.

**Goal 4. Wednesday: is today done? Done with trouble.**
- I logged 7m, 60 cards and +1 podcast.
- To know whether today was done I had to open the card and read each row: "Today: 7m of 15m", "Today: 60 of 100 cards", "Today: 1, done" (`11e-podcast-1`).
- The closed card only shows weekly numbers ("Portuguese 1/6 days") with red dots, plus "Completed: 0/5" (`11g-wed-closed`).
- The day-strip drop-down's Goals tab says "4 goals not met yet", which is also weekly (`12a-wed-dropdown-goals`).
- Nothing says "today: 1 of 3 done" or warns me. In Duolingo, 7 minutes of lessons would have kept my streak alive. Here Wednesday is just a half-filled dot.

**Goal 5. Thursday sick, Friday make-up: done; the make-up isn't counted the way I'd want.**
- Thursday: I opened the app and nothing said anything (`12b-thu-open-app`).
- Friday: 30m showed "Today: 30m, done", and 150 cards showed "Today: 150 cards, done". Both are only "2/6 days" (`12f-anki-150-after`). The extra 15 minutes and 50 cards vanish, and Thursday stays empty.
- Tapping Thursday's dot showed "Thursday: nothing yet / **Mark Thursday Done**" (`13a-tap-thursday`). That's basically a manual Streak Freeze, but it feels like lying because I didn't do it.
- Help (Types tab) explains that a Per Week goal is "a total for the week, made up on any day". But then I'd lose the daily rhythm. I want both: daily practice and the week to forgive one sick day.

**Goal 6. Streak and 8 PM reminder: not found (not in Tasquel).** My three honest tries:
1. Settings ▸ Reminders. Its only setting is "Expiration Reminders — A notification at 9 AM the day before a task" (`13b-settings`).
2. Long-press on the task: nothing happened (`16a-longpress-task`).
3. The task-options popover ("Type / After this week / Day", "Comes back every week, from zero"): no time and no reminder (`16b-task-options`). The day picker of the dated call has no time either (`16c-change-day`).
- **Help #1:** Settings ▸ "How to Use Tasquel", Q&A tab. It didn't answer: there's nothing on streaks or daily reminders, only "A reminder comes at 9 AM the day before" for dated tasks (`14a-help`, `14b-help-1…8`).
- Settings ▸ Feature Ideas lists "Stats & Charts — See how your weeks, goals and habits went" as an idea not built yet (`13d-settings-3`). I didn't tap Send.

**Goal 7. Anki down to 80: done easily.**
- Steps: the sliders button ("Edit goal") → A Day box from 100 to 80 → "Save Goal". The button changed to "+80" (`17a-anki-editor`, `17b-anki-80-typed`, `17c-anki-80-saved`).
- It also rewrote this week's past day: Wednesday now reads "60 of 80" (was 60 of 100). Tuesday and Friday stay done. That's fine for me.
- Next week starts at "0 of 80 cards" (`19d-mon-card`).

**Goal 8. One tap too many: done easily.**
- I tapped "+6" on Learn twice. The bar jumped 12 → 24/40, then "−" brought it to 18/40 (`17d-words-plus6`, `17e-words-plus6-again`, `17f-words-fixed`).
- I knew what to fix because the number beside the bar changed and the "−" sits right next to "+6".
- There's no undo note for a + tap, but I didn't need one.

**Goal 9. Sunday review and Monday: done easily, with one surprise.**
- My expectation before looking at Sunday: Portuguese 2 of 6, Anki 2 of 6, podcast 1 of 3, words 18 of 40, the call still to do. That matched exactly.
- Sunday, drop-down Goals: "4 goals not met yet": Portuguese 2/6 days (short 4), Anki 2/6 days (short 4; Wed 60/80), Podcast 1/3 days (short 2), Learn 18/40 (short 22). The call showed "Today" in green (`18b-sun-dropdown-goals`, `18d-sun-card-bottom`).
- My expectation for Monday: the daily ones come back empty; I wasn't sure about words and the call.
- Monday: a "Last Week" sheet opened by itself, saying **"0 done · 4 goals partway · 2 left behind"**. Its tabs are Done / Goals / Carried Over / Left Behind. Left Behind held "Learn" and "Call Rafael's mom…", each with "Bring" (`18e-mon-open-app`, `18f-mon-open-app-2`, `20b-lastweek-goals`).
- Portuguese came back "0/7 days", Anki "0/7 days" at 80, Podcast "0/3 days". The words goal didn't come back, though I expected a weekly words goal to (`19d-mon-card`).
- "0 done" after a week of real practice stung.

**Goal 10. Speed: done.**
- From a cold open it took 2 taps: "Open Portuguese" card, then "+15m" (`20d-speed-0-open`, `20e-speed-1-card`, `20f-speed-2-logged`).
- For 10 + 5 minutes it's 1 tap to open the card, then for each session "+" → type → ✓ (3 taps), so 7 in all.
- All three dailies take about 4 taps. Duolingo takes zero because it logs itself; this is fine, but it's another chore at 11 PM.

**End of day:** the closed card reads "Completed: 0/3 · Portuguese 1/7 days · Anki 0/7 days · Podcast 0/3 days" with red dots (`20g-end-of-day`). The Tuesday version is `09f-tuesday-end`.

**Help count:** 2 opens.
- #1 (streak/reminder): didn't answer.
- #2 (Types tab, after the make-up question): answered. It explained Per Day vs Per Week, "Set up partway through a week, it needs no more than the days left" (the 0/6 days), and "a tap on a day's dot… to mark it done if you forgot" (`15-help-Types-1…3`).

## 3. Translation table
| Duolingo / Anki | Tasquel |
|---|---|
| 🔥 Streak (412) | **missing**. Closest is the week's dots and "2/6 days", which reset every Monday |
| Daily XP goal ring | Per Day goal: "Today: 7m of 15m" plus a filled dot per day; the card ring is weekly |
| 8 PM "Don't break your streak!" | **missing**. Only "Expiration Reminders" at 9 AM the day before a dated task |
| Streak Freeze | Sort of: tap a past dot → "Mark Thursday Done" (manual) |
| Lessons log themselves | Manual: 2 taps (open card, +15m) or "Type an amount" |
| Anki 100 reviews/day | Per Day goal "100 cards", +100 or a typed amount |
| Anki due-card count | missing |
| Weekly league / XP recap | Sunday drop-down Goals ("4 goals not met yet") and Monday's "Last Week" sheet |
| History calendar / stats | ‹ arrow to past weeks only; "Stats & Charts" is a Feature Idea |
| Changing my daily goal | Sliders → A Day → Save Goal |
| "Lesson complete!" celebration | Row says "done", dot fills; no celebration |

## 4. What I'd miss, ranked
1. **Streak counter.** *Dealbreaker.*
2. **Evening reminder at my time.** *Dealbreaker.* Without it, I don't open the app.
3. **A clear "today is done" moment** (instead of "Completed: 0/5" after a full day). *Annoying.*
4. **Partial days counting** (7 minutes still "shows up"). *Annoying.*
5. **A sick-day freeze that's honest** (not "Mark Done"). *Annoying.*
6. **Auto-logging.** *Annoying.*
7. **Stats and history over months.** *Nice to have.*
8. **Game bits** (XP, leagues). *Nice to have.*

## 5. What Tasquel gives me that Duolingo/Anki don't, ranked
1. **All my Portuguese in one place:** minutes, Anki, podcast, new words, the call to Rafael's mom. Duolingo only knows Duolingo. This is real value.
2. **Smart Add understood all five phrases** and showed me what it made, with Undo.
3. **Logging sessions as they happen** (10 then 5, "Today: 10m of 15m") and typed amounts (150 cards).
4. **Flexible targets:** "3 days a week" for the podcast, a weekly 40-words total.
5. **Sunday and Monday review** with real numbers, and "Bring" for leftovers.
6. **Backfilling a forgotten day** from the dot.

Honestly, items 1–3 are nice, but none of them pulls me back each day.

## 6. Ideas for the next update
- An optional streak on Per Day goals ("🔥 3 days"), surviving the week change. (Miss #1, goal 6)
- A per-goal daily reminder at a chosen time, only if today isn't met: "Portuguese: 8 of 15 min — 8 PM nudge". (Miss #2, goal 6)
- A "Today" status on the closed card or a Today tab in the drop-down, e.g. "Today 2 of 3 ✓". Keep "Completed 0/5" from showing on a fully done day. (Miss #3, goals 3–4)
- A "rest day" or "sick day" on the dot popover, next to "Mark Thursday Done", that excuses the day without faking it. (Miss #5, goal 5)
- Let extra minutes count: an option for a Per Day goal to also show the week total ("52m this week"), or let a surplus fill a missed day. (Miss #4, goal 5)
- Smart Add with named weekdays ("Mon, Wed, Fri"): either keep those days, or say "any 3 days" in the note, and don't ask "Today: 0 of 1" on Tuesday. (Goal 2)
- Log from the closed card (a +15m on the summary line) to save a tap. (Miss #6, goal 10)
- Make Monday's "0 done" kinder when goals were partway, e.g. "4 goals partway: 5 of 15 days hit". (Goal 9)

## 7. Anything that looked broken or wrong
- **Podcast "Mon, Wed, Fri" became "any 3 days"**, and Tuesday shows "Today: 0 of 1" (`08c-podcast`, `10b-days-menu`, `08f-card-all`). This is the app, by design (Help says so), but it's misleading. Sure.
- **The top day strip fills past days blue whether or not anything was done.** On Friday, 30/1/2/3 are all blue, though Monday and Thursday were empty (`12c-fri-open-app`). A Duolingo user reads blue as "done". Sure it's the app; probably intended, but misleading.
- **"Completed: 0/5" all week, even on a fully done day** (`09f-tuesday-end`). The app, by design.
- **Changing Anki to 80 rewrote this week's Wednesday** to "60 of 80" (run log, `17c`). The app; minor, maybe intended.
- **The 🇧🇷 icon draws as two "?" boxes in two places**, the second one clipped on the closed card (`crop20g.png`, `06b`). Most likely the simulator's missing emoji font. Worth a glance on a phone that a flag fits its slot.
- **Not app problems (my test code):**
  - My tap on "Edit" during the tour landed on "Let's Go!", because the frames overlap.
  - Fast swipe-downs closed the Help sheet, so the Tasks and Weeks tabs went unread.
  - The "\n" I sent on the number pad confirmed the amount; a person would tap ✓.

## 8. Verdict
I wouldn't switch. Tasquel is a nicer place to plan my Portuguese **week**, and I'd keep it for the podcast, the words goal and the call. But my daily habit runs on the flame and the 8 PM nag, and Tasquel has neither.

By next week I'd probably still open it on Sunday to review, but not every day. What sends me back to Duolingo is a silent evening with no reminder, a Monday that says "0 done", and no streak to protect.

## 9. Test file
`<scratchpad>/switcher-study-2026-11-24-goals/Sofia/project/TasquelUITests/SwitcherTests.swift`
