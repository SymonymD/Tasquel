# Verification notes: goals study, 2026-11-23 (Week and Day goals)

Each tester claim that something is broken or missing, checked against the code and the screenshots.

## Dev (Streaks)

| # | Claim | Verdict | Evidence / where |
|---|---|---|---|
| D1 | "49 pull-ups a week" kept the whole name; others were trimmed | **Confirmed bug** (old, not new in 1.2) | `ParsedTask.swift` `title(_:without:unit:)`: with only the amount in the words, the trimmed name is empty and `cleanTitle` falls back to all the words. Fix: an empty name takes the unit ("Pull-ups"). 07d |
| D2 | Water steps +8 (all the day's glasses in one tap) | **By design, but tripped him** | A Day goal's Auto step is its whole day (`goalStepOrAutomatic`), the rule built tonight. Fine for "10 min", "50 push-ups"; wrong for glasses. 07c, 09f |
| D3 | Tapping a partly done dot (6 of 8) marked it done; no number shown before | **By design, but tripped him** | `setGoal(done:onWeekday:)`. The dots show no amounts; he tapped to read it. 19c, 20a |
| D4 | No Last Week on Monday; drop-down "Nothing due this week", no Last Week line | **Confirmed gap** (by the roll-up's rules) | `WeekOverview.swift` `weekRollUp`: done (goals met), carried over (carry-over), left behind (one-time or ran out). A repeating goal not met is in none, so a week of missed repeating goals makes no roll-up. 23e, 24a |
| D5 | A swipe on a task row changed the week | By design (known; 4 testers on 11-14 and 11-22) | the week pager. 12c |
| D6 | Switching a task to Goal kept Carry Over | By design | type and mode are independent. 06c |
| D7 | Delete Task without confirming; Undo gone after relaunch | By design | Undo for 5 s (Destructive actions). 14b, 15a |
| D8 | Closed card shows every goal with an open circle, push-ups too though done today | By design, but a gap | a Day goal is done for the week, not the day; no "today" sign on closed cards. 17j |
| D9 | "6 goals not met yet" on Sunday, the last day | Wording | WeekPanel Goals caption |
| D10 | The mark ("This Week") did nothing | Not a bug | already on this week. 18a |
| D11 | Return made "Run 20 km a week" a checkbox | By design | Return adds as typed unless a line holds a day or date. 02c |

Verified working: Smart Add's Week/Day choice on 6 of 6 phrases (numbers right); the small + typing 6.5 km; Per Day dots, partial rings; make-up pull-ups on a Week goal; Monday reset; Step typed keeps the Target; past week view only.

## Walt (paper chart)

| # | Claim | Verdict | Evidence / where |
|---|---|---|---|
| W1 | A tap on today's dot wiped the walk's 35 minutes, no Undo | **By design, but tripped him** (= D3, 2 testers) | `setGoal(done: false)` empties the day; nothing says what was there. 09c → 10c → 11a |
| W2 | At XXXL text "1/7 days" runs off the right edge | **Confirmed bug, new** | 14c tree: StaticText "1/7 days" at x 322–406 on a 402 pt screen. The dots row (7 dots at up to 1.6×) plus the sliders and a fixedSize count don't fit; the amount only goes under at accessibility sizes (`stacksAmount`). Fix: put a Day goal's count under the dots wherever the row doesn't fit (`ViewThatFits`) |
| W3 | "Target ÷ 7 days = 1 a step" for 3 a week reads as wrong arithmetic | Wording (friendly rounding up of 0.43) | `goalStepHint`. 07d |
| W4 | Water "+8", pills "+2": one tap is the whole day | By design, but tripped him (= D2, 2 testers) | Day goal Auto = the day |
| W5 | Last Week: "0 done", "Nothing checked off last week" after a week of effort | **Confirmed gap** (= D4) | `weekRollUp`: goals count only when met; repeating goals not met appear nowhere. 22a, 23b |
| W6 | The amounts (5 glasses, 20 + 15 = 35 min) are never shown as numbers | **Confirmed gap** (= Dev's "dots have no numbers", 2 testers) | `goalDots` shows rings; VoiceOver has "10m of 30m" only |
| W7 | Mon and Tue count against him though he started Wednesday ("2/7 days") | By design, but a gap (= Dev's "3/7 read as failing", 2 testers) | `goalDaysNeeded` counts the whole week |
| W8 | Smart Add's note half under the bottom bar after a goal opens its settings | **Confirmed, minor, new** | 06b: `keepGoalEditorInView` scrolls to the editor's end; the add note below it stays under the bar |
| W9 | No text size setting in the app; dot letters, date pills, Week/Day stay small at XXXL | Partly by design | the strip is capped (`fitted`); dots at `expandedCardControl` (1.6× cap); the segmented control is the system's |
| W10 | No place for a blood pressure reading | Missing feature (notes) | — |
| W11 | "Morning and night" became 2 a day, no named ticks | By design | `dailyCount`'s "morning and night" |
| W12 | A reading typed as a task carries over as a to-do | By design | Carry Over default |

Verified working: Smart Add for all four doctor's phrases (Day for walk, water, pills; Week for PT 3 times); Days menu 5 Days kept progress and carried to next week; "2/5 days" answered the daughter's question; Last Week opened by itself (with a carry-over); "128/82" not read as a date.

## Hannah (Notion)

| # | Claim | Verdict | Evidence / where |
|---|---|---|---|
| H1 | Week ▸ Day ▸ 5 Days ▸ Week turned 25h into 17h 55m, silently; 5 Days kept 3h 35m a day (25 ÷ 7) | **Confirmed bug, new** | `switchGoalPeriod`: Week → Day divides by the days picked then (7: 3h 35m); changing Days leaves the day's amount; back to Week multiplies by 5 (17h 55m); `lastPeriodSwitch` restores only with the days unchanged. Fix: while the day's amount is the one the switch made (untouched), changing Days divides the week's total again (25h ÷ 5 = 5h), and back to Week gives 25h. 12d, 13a |
| H2 | Type an amount on a time goal puts the cursor in minutes; she logs hours | Confirmed (by design, `openAmount` focuses minutes) | 15d tree "Amount minutes, Keyboard Focused" |
| H3 | Change Type loses the goal's target, unit, step and progress; no Undo (warned first) | By design, but a gap: **second study running** (11-22: "a type change that wiped 1,250 words") | `updateTaskType` clears the goal fields; `confirmsLeavingGoal` warns. 18a, 19b |
| H4 | A list's "x of 8" isn't on the closed card or in the Goals drop-down | Gap | closed card shows goal fractions only (`CategoryCard`); folded list shows "2 of 8" |
| H5 | Smart Add: "Novel draft 20,000 words by Dec 31, 500 words per session" → title "Novel draft 20,000 words , per session Dec 31", a Week goal of 500 | **Confirmed misread** (rules stand-in) | 07b. Two amounts; the rules took "500 words", not 20,000, and left a stray comma |
| H6 | "27 steps reach the Target" ignores the 1,250 written | By design (Target ÷ Step) | `goalStepHint` |
| H7 | First typed amount didn't land | Not checked: test timing (her own low confidence) | 15b |
| H8 | "Billable hours 25 this week" was One-Time; on Monday it was Left Behind | By design ("this week" is One-Time) | Last Week offered Bring |
| H9 | Bring brought Acme's 2 unchecked items; "6 of 8" gone | By design (Carry Over brings unchecked items) | 24c |
| H10 | Per Day's Days is a count, not named weekdays | By design (built tonight as a count) | 12c |

Verified working: Goals drop-down as a dashboard ("2 goals not met yet" with totals and the deadline); carry-over goal kept 2,750/20,000 with its date across the week; Last Week opened with Left Behind + Bring; 2-tap logging; typed Step kept Target; editor fit the card with a custom unit (bug 1 of 11-22 fixed for her).

## Rosa (Apple Reminders)

| # | Claim | Verdict | Evidence / where |
|---|---|---|---|
| R1 | "dollars" clipped at the card's right edge ("150/3,000 dollars") | **Confirmed bug, new** | 23f tree: 'dollars' x 346.6–389.6, the card ends at 386; crop 23f-crop. The steps row is wider since the small + (tonight), so the row overflows instead of the unit going under the number (`goalAmount`'s `ViewThatFits` sees its own proposal, not the row's) |
| R2 | "repeating goal of 150 dollars a day on 1 days", and "0/1 days" | **Confirmed bug, new** | `AddTaskRowCard.describe` ("on \(days) days") and `goalFraction` don't say "1 day". Also: one named day ("every Friday") made a Day goal on 1 day, which is a weekly amount on a day: `dailyAmount` with `daysPerWeek` 1 |
| R3 | "Trip fund $3,000 by June": a Week goal of 3,000, +500 a step, "by June" left in the name, "not met yet" each week | By design (rules: a month alone isn't a date; Carry Over keeps the total), but tripped her **and Hannah** (novel): a carry-over goal is a total until done, and the editor says "Per Week" and "Target ÷ 7 days" | 07a; Hannah 07b |
| R4 | The Undo note faded in ~5 s before her tap | Not a bug (5 s by design; the Mac was loaded) | 19b, 19c |
| R5 | Two "Done" in the Last Week sheet (the ✓ and the Done tab) | Confirmed, minor (VoiceOver hears both) | `LastWeekSheet.swift:302` group "Done" and the sheet's Done |
| R6 | No money icon among the category icons | Confirmed gap, minor | `CategorySymbols.swift` |
| R7 | The icon menu half under the keyboard in Add Category | Not checked (simulator layout) | 04a |
| R8 | "$150" shown as "150 dollars" | By design ("$" is an amount in "dollars") | — |
| R9 | One amount can't count toward two goals (savings and trip fund) | Missing feature | — |
| R10 | No alert at a time (Friday 9 AM); "at 9 AM" left in the name | Missing feature (third study: time of day and reminders) | 14d |
| R11 | Bring doesn't make a one-time goal weekly | By design (Bring is Carry Over) | 28b |

Verified working: Smart Add's "$150 a week", "50 pages a week" (Week); "No-spend days: 3 this week" (one-time 3 days); the trip fund kept 150/3,000 into Monday (Carry Over); Last Week with Done (goal met), Carried Over, Left Behind; typed amounts; 70 pages by 10 (Target ÷ Step = 7 steps); editor fit the card with "dollars"/"pages".
