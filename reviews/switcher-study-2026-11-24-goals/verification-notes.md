# Verification notes: goals study with new use cases, 2026-11-24

Each tester claim that something is broken or missing, checked against the code and the screenshots.

## Amara (Toggl Track)

| # | Claim | Verdict | Evidence / where |
|---|---|---|---|
| A1 | "Target ÷ 7 days = 3h a step" for 15h is false arithmetic (15 ÷ 7 is 2h 9m); 4h → 45m, 10h → 1h 30m | **Confirmed (wording)**, 2 testers with Walt (11-23: "3 ÷ 7 isn't 1") | `TaskRowCard.goalStepHint`: the friendly step (rounded up) after an "=". 04b, 05b, 05c |
| A2 | Editing a goal in next week also changed the week after, silently | By design, but tripped her | later weeks' untouched copies follow their source (sync); next week's edited copy is the week after's source. 15f → 15g |
| A3 | Smart Add "Northwind 1h 15m" made a second "Northwind" (the note said "already in this card") | By design (Smart Add adds a task; Duplicate mark) | 21e. Idea: log to the goal of that name |
| A4 | The closed card's goal lines aren't in the accessibility tree: "Open Clients, 0 of 5 tasks complete" | **Confirmed gap** (new in 1.2, goal amounts on closed cards) | `CategoryCard.swift:334` label has the count only. 14b.txt |
| A5 | An admin cap she stayed under is Left Behind with Bring, "Not done last week" | By design (a one-time goal not met); limits don't exist | 19a |
| A6 | "No more than 4 hours" became a 4h target to reach, "Admin no more than" its name | **Missing feature: limit goals** (her dealbreaker list, miss 4) | 05c, 06c |
| A7 | Type an amount on a time goal starts in minutes | By design, **2 testers** (Hannah 11-23) | `openAmount` focuses minutes. 08d, 21b |
| A8 | Two amount rows open at once (Lumen and Admin) | Not a bug (each row keeps its own; her own low confidence) | 17b |
| A9 | The Set Date offer was gone after a relaunch | By design (the note lives with the add row) | — |
| A10 | Long press on +3h added 3h | By design (a button tap on release) | 10b |
| A11 | No timer; no totals per card; no entry list to edit or move | Missing features | — |

Verified working: Smart Add's "15 hours a week" (Week, repeating), "3 hours a day on weekdays" (Day, 5 days), "6 hours by Dec 18" (carry-over, "Counts: Until Done", date offered); typed amounts; Today line and dot dialog ("Tuesday: 2h 15m of 3h"); closed card amounts; Last Week's Goals group ("11h 45m of 15h"); next week's 12h kept.

## Ken (Apple Watch / Fitness)

| # | Claim | Verdict | Evidence / where |
|---|---|---|---|
| K1 | "Close my exercise ring every day (30 min)" became "Close my exercise ring ( )" | **Confirmed bug** (rules; likely old) | 04e: the amount came out of its brackets and `cleanTitle` leaves "( )" |
| K2 | A left swipe on a row went to next week; his next two Smart Adds landed there | By design (the week pager; 4th study running) | 07a; the add row said "Add Task · Next Week" |
| K3 | A past day's dot can only be Marked Done (records the day's target, 10,000, not 11,300) or Cleared (lost Thursday's 6,000); no amount for a past day | **By design, but a gap** (with Walt's "20 + 15" yesterday) | the day dialog (built 11-24) has Mark Done / Clear only. 16a, 19a, 19e |
| K4 | "214 lb", a sub-task of the repeating weigh-in, came back next week | By design (a repeating task's items come back) | 23f. Measurements are missing |
| K5 | Last Week: "0 done · 4 goals partway", "Nothing checked off last week" though days were met | Working as built; tone (3 testers with Walt, Amara) | 20a, 23d |
| K6 | Set up on Tuesday, a Day goal needs 6 days ("0/6 days") | Working as designed (first week, built 11-24) | 04e |
| K7 | +10,000 steps a tap, +7h sleep | By design (a Day goal's step is its day; the user's choice 11-24) | — |
| K8 | No Health connection; "Stats & Charts" only a feature idea | Missing (planned: `docs/plans/2026-11-23-healthkit-goals.md`) | 11b, 11c |

Verified working: Smart Add for all five (Day for ring, steps, sleep; Week for strength 3 times; Monday weigh-in to next week with the pop-up); typed amounts and "Today:" lines; next week's 12,000 and 4 kept this week as it was; Last Week's Goals group; the day dialog's numbers ("Thursday: 17,300 of 10,000 steps").

## Jamal (MyFitnessPal)

| # | Claim | Verdict | Evidence / where |
|---|---|---|---|
| J1 | A goal made with the options' Set row is a Week goal; switching it to Day divided his 150 a day to 22, 2,300 to 329, 3 L to 1 | By design (the switch converts by the days), but a trap: the Set row has no Week/Day, and he meant "a day". **3 L → 1 is a rounding bug** | `ChecklistTask.target(_:from:to:days:kind:)` rounds a whole target's share up to a whole number: 3 ÷ 7 = 0.43 → 1. 15a, 16d |
| J2 | Smart Add: "Protein 150 g a day" made no goal; "Protein 150 g a day daily" a goal of 1 a day; "Calories under 2,300 a day" and "Max 2300 calories a day" checkboxes | **To check with a probe** (rules) | 240b, 25a |
| J3 | Going over a calorie target is "done" (2,600 of 2,300, the dot filled); under is unmet | By design; **limit goals missing (2 testers: Amara, Jamal)** | 20n, Help "+ keeps counting past it" |
| J4 | Return made every phrase a plain checkbox; he found Smart Add only from Help | By design (Return adds as typed unless a line has a day or date); MFP habit | 08a–08f |
| J5 | "Target ÷ 7 days = 25 a step" for 150 | Wording (**3 testers**: Walt, Amara, Jamal) | 14b |
| J6 | A swipe on a row flipped to next week | By design (week pager; 2 testers this study: Ken, Jamal) | 19l |
| J7 | "+2,300" in one tap: a mis-tap logs a whole day's calories | By design (a Day goal's step is its day; the user's choice 11-24) | — |
| J8 | The closed card shows "0/7 days", not today's grams | By design; a gap (today's amount isn't on the closed card) | 31c |
| J9 | Title "Protein 150 g a day" with a 160 g goal | By design (the name is his words) | 28e |
| J10 | No way to log a slip on "No soda this week" | Missing (a "no X" challenge has nothing to log) | — |

Verified working: water in L by 0.5 ("6 steps do a day"), Smart Add's water and vegetables, day dots ("2/6 days"), "Today: 100 of 150 g", − took back a double 500 ml, next week's 160 g kept this week at 150, Last Week with goals partway.

## Lena (Google Sheet)

| # | Claim | Verdict | Evidence / where |
|---|---|---|---|
| L1 | "3 coffee chats this week" became a one-time checkbox, no goal | **To check with a probe** (rules) | g2g |
| L2 | "5 LinkedIn messages a day on weekdays" became "1 a day on 5 days" | **To check with a probe** (rules: the weekday count beat an amount it didn't read) | g2h |
| L3 | "Apply to 10 jobs a week" was named "Apply to" | **Confirmed bug** (rules; old): the amount and its unit come out, leaving a name ending in "to" | g2f |
| L4 | A step of 2 for 10 a week | By design (friendly Auto step, ÷ 7) | g2f |
| L5 | Next week's copy of a repeating list showed this week's checks | By design (a repeating list keeps its checks, "like a standing shopping list"; the picker says "checks kept") | g11c |
| L6 | A list of applications all checked counts as done and is struck through | By design | g9m |
| L7 | A swipe on a list item changed the week | By design (3 testers this study: Ken, Jamal, Lena) | g8d |
| L8 | "Applied: Datadog" (one item) made a checkbox; three made a list | By design ("one item isn't a list") | g10c |
| L9 | The Days menu stayed open over Save Goal; her first save missed | Not a bug (a menu closes on a tap outside) | g2t |
| L10 | The count and the company names are two entries that drift; no goal counts a list's checked items | Missing feature (with Hannah 11-23: progress from named parts) | g3e–g3g |
| L11 | Deleting a list item: swipe and long press failed; clearing its name and Return worked | By design (Return on an emptied name deletes), hard to find | g8g–g8i |

Verified working: Week goals and green when hit ("like conditional formatting"), day dots ("2/5 days", "Thursday: 3 of 5"), Goals drop-down as her header row, Carry Over brought only the unfollowed recruiters, Last Week with Goals ("7 of 15 jobs"), Duplicate note in a list.

## Sofia (Duolingo, Anki)

| # | Claim | Verdict | Evidence / where |
|---|---|---|---|
| S1 | "Podcast episode Mon, Wed, Fri" became any 3 days; Tuesday asks "Today: 0 of 1" | By design, but **named days are wanted by 3 testers** (Sofia M/W/F; Amara and Lena Mon–Fri) | Days is a count. 08c, 10b |
| S2 | The day strip fills every past day blue, done or not | By design (past days blue); a Duolingo user reads blue as done | 12c |
| S3 | "Completed: 0/5" on a fully done day | By design (the card counts tasks finished; a Day goal is finished for the week); **2 testers** (Sofia, Jamal) | 09f |
| S4 | Lowering Anki to 80 made Wednesday "60 of 80" | By design (the target is the week's) | 17c |
| S5 | 🇧🇷 drew as two "?" boxes, clipped on the closed card | **Not checked** (simulator emoji font is the likely cause; a flag is one character of two scalars). Phone check | crop20g |
| S6 | A make-up day doesn't fill a missed day; "Mark Thursday Done" feels like lying | By design; idea: a rest day | 13a |
| S7 | No streak, no evening reminder | Missing (streaks: Dev 11-23, Sofia; time reminders: Rosa 11-23, Sofia) | 13b |
| S8 | Last Week "0 done · 4 goals partway" stung | Tone, **4 testers** (Walt, Amara, Ken, Sofia) | 18e |
| S9 | "Learn 40 new words this week" named "Learn" | Minor naming (keeps the verb, drops what's counted) | 08d |

## Smart Add probe (rules, run 2026-11-24 09:22)

| Words | Rules made | Verdict |
|---|---|---|
| "Protein 150 g a day" | checkbox, nothing read | **gap**: "g" isn't a unit ("150 grams of protein a day" → Day 150 grams) |
| "Log protein 150g every day" | Day goal of **1** on 7 days | **wrong**: "150g" unread, "every day" made a count of 1 |
| "Protein 150 g a day daily" | Day goal of 1 | wrong, same cause |
| "Calories under 2,300 a day", "Max 2300 calories a day" | checkbox | limits unread ("2300 calories a day" → Day 2,300 calories); limits aren't a goal type |
| "3 coffee chats this week" | one-time checkbox | **gap**: "coffee chats" (two words) not a unit |
| "5 LinkedIn messages a day on weekdays" | Day goal of **1** on 5 days, named "5 LinkedIn messages a day" | **wrong**: the amount unread, "weekdays" made a count of 1 |
| "Apply to 10 jobs a week" | Week 10 jobs, named "Apply to" | **naming bug** |
| "Close my exercise ring every day (30 min)" | Day 30m, named "Close my exercise ring ( )" | **naming bug** |
| "Learn 40 new words this week" | one-time Week 40 "new words", named "Learn" | right numbers; terse name |
| "Podcast episode Mon, Wed, Fri" | Day 1 on 3 days | as designed (count of days) |

Pattern: when the words have a number the rules can't read as an amount, a day phrase ("every day", "weekdays") makes a Day goal of 1, a wrong number. Better: no goal than a wrong one, or read "g", "cal", "kcal", "ml" and two-word units.

## Grace (fridge sticker chart)

| # | Claim | Verdict | Evidence / where |
|---|---|---|---|
| G1 | "evry day" became "eery day" and Smart Add read nothing | Not the app: the simulator keyboard's autocorrect ("eery" is a word) | 08d, 21b |
| G2 | "10 stickers this week" steps by +2 | By design (Week Auto = 10 ÷ 7 made friendly); **small counts by 2: Grace and Lena (10 jobs, +2)** | 11d |
| G3 | "Ella 10 stickers this week for allowance" named "Ella for allowance"; One-Time, so Left Behind on Monday | Naming drops what's counted (as Sofia's "Learn"); "this week" is One-Time by design | 11d, 19a |
| G4 | A tap on a goal's round circle does nothing | By design (a goal checks itself off); kids will tap it | 23b |
| G5 | A tap left of a name opened renaming | Not checked (her own low confidence: tap offset) | 22e |
| G6 | No sticker total per kid; no reward ("10 = $5") | Missing (card totals: with Amara's hours per client) | 16b |
| G7 | "0 done · 6 goals partway" stung | Tone, **5 testers across two studies** | 19a |
| G8 | Kids can't use it safely (rename, trash one tap away); no fridge view, print or share | Missing (kid-safe mode, sharing) | 23b |

Verified working: "Ella piano 4 days a week 20 min" → 20m a day on 4 days ("exactly right"); "every day" chores as Day goals of 1 with dots ("looked like my chart row"); partial reading "15m of 20m" not counted; "Clear Friday" for Noah's wrong tap; fresh week on Monday; last week behind ‹.
