# Verification notes: switcher study 2026-11-25 (conflicts)

Build: release-1.2 at c3c9eb5. Day one Wed Dec 2, 2026 (week starts Monday).

## Walt (paper chart, XXXL text)
- W1 Planned-days goal set up midweek can't be met that week ("Blood pressure Mon and Thu", set up Wed: "0/2 days", Last Week "1 of 17 days hit" counts 2): CONFIRMED, new in 1.2 (planned days × a first week counted from set-up, both 1.2). `Models.swift:479-483` `goalDaysNeeded` = min(planned count 2, days left 5) = 2, but only Thursday of the plan is left. Fix: in the set-up week, count only the planned days from the set-up day on (save the set-up offset and count planned weekdays at or after it, or set `goalDaysAvailable` from the plan at `ChecklistStore.swift:2752` and `ParsedTask.swift:169`; the dots' faint days use the same offset at `TaskRowCard.swift:1520`).
- W2 XXXL: a Day goal's row is wider than the card ("0/5 day" cut; the editor's "Delete Ta", "Canc" and Pick Days' letters cut after F): CONFIRMED, new in 1.2 (Day goals' dots). `TaskRowCard.swift:1495-1506` `goalAmountPlacement` estimates the dots at `7 * expandedCardControl(20)`, less than their real width at XXXL, so the amount stays beside and the HStack overflows; the edit form below is laid out at the overflowing width, so its `ViewThatFits` (1917) thinks the button row fits. The 11-23 fix only moved the amount under at accessibility sizes. Fix: measure the dots' fixed width as the steps are measured (or put the amount under whenever the dots and amount don't fit), and add an XXXL UI check.
- W3 XXXL: a date that repeats pushes the row's mode icons off screen ("Today · every 2 weeks"): CONFIRMED, new in 1.2 (the repeat word on the date mark, step 4). `TaskRowCard.swift:1098-1100` joins date, "in N days" and the repeat word with non-breaking spaces, so the mark can't wrap. Fix: allow a line break before each "·".
- W4 XXXL: the type/mode popover truncates ("Check…", "One-Ti…", "Carry…", "Repeat…") and its Done sits behind the bottom bar (still tappable): CONFIRMED (screenshot 23c), cosmetic; not new in 1.2.
- W5 A picked past day sticks after the card is closed and reopened, so +2 logs on Monday: NOT A BUG as stated. The test's `Close Health Chart` was off screen at XXXL (y 1282, 28b tree), `isHittable` false, so the card never closed (28b and 28c are the same screen). The picked day is the row's `@State` (`TaskRowCard.swift:218`), gone when the card closes. BY DESIGN that it lasts while the card is open; the line says "Monday: nothing yet", but Walt didn't read it before tapping +2.
- W6 "Cardiologist Dec 10" never got its date; the Set Date offer went when the next task was added: BY DESIGN (`TaskRowCard.swift:3515-3518`: a date question stays until answered, the next add, or the task goes). The task then lives as Carry Over with no date: not in Dates, and "Dec…" truncated on the closed card at XXXL. Design question: keep the question on the task (a "Set Date?" chip) until answered.
- W7 Closed card and the Goals drop-down show "0/5 days" with red dots after partial logging today: BY DESIGN (Day goals count days met; today's amount shows only in the open card's "Today:" line). Tripped Walt ("it didn't save").
- W8 "+2" / "+8" log a whole day's pills or water in one tap: BY DESIGN (the user's rule: Auto step = a Day goal's day). Walt: "dealbreaker for pills".
- W9 Physical therapy every other Wednesday: "ran out Wed", then Left Behind "ran out Dec 2 · back Dec 16": BY DESIGN (a dated task past its date ran out; the Every 2 Weeks repeat goes to the next date's copy). "Ran out" reads wrong for a missed appointment.
- W10 A flat slide left on open cards changes the week (2/2): BY DESIGN, documented in Help; the user chose it. A swipe on a task row didn't (17b), as built.
- W11 Pulling down past the top closes every card (2/2): BY DESIGN, Help documents it.
- W12 Day circles are day pickers; tapping today's does nothing: BY DESIGN (`TaskRowCard.swift:1536`: today is the default pick).
- W13 Undo fades (~10 s by his clock; the code says 5 s) and nothing brings an item back later: BY DESIGN (`ContentView.swift:1055`).
- W14 The Last Week sheet showed once and didn't come back on relaunch: BY DESIGN (once per new week; the days drop-down's Last Week reopens it). Walt found that only through Help: UNDISCOVERABLE-ish.
- W15 Can't tick last week's Thursday on Monday: BY DESIGN (past weeks view only).
- W16 Tapping a task's name opens rename: BY DESIGN.
- W17 Groceries and Errands both show a cart: NOT A BUG (Walt picked "Shopping" for Groceries; Errands' default is the cart too).
- W18 "Church potluck Sunday, bring deviled eggs" kept "Sunday" in its name: TO CHECK in the phrase probe (rules-only Smart Add).
- W19 Add Category's first ✓ only lowered the keyboard: NOT CHECKED (Walt's own low confidence; probably the keyboard's key).

## Dana (Todoist)
- D1 Last Week's Left Behind lost an unfinished One-Time "Budget review · Thu" (last week's card still has it unchecked): CONFIRMED, new in 1.2 (Last Week × duplicates' same names). `WeekOverview.swift:160-167` `weekRollUp` leaves out any task whose card|name is also in this week (`namesHere`); the carried Carry Over "Budget review" (every 2 weeks) was in this week's Work card. Fix: compare names only with this week's tasks that weren't carried or repeated in (`carriedFrom == nil && repeatsFrom == nil`), i.e. ones added by hand.
- D2 The "Fri, Jan 1, every month? Set Date" chip vanished when the next line was typed; the rent kept no date: BY DESIGN (W6). Second tester.
- D3 A swipe right on a task row went to the previous week (she expected Todoist's complete): BY DESIGN, built 2026-11-25 at the user's request.
- D4 A Repeating task given Every Month on Jan 1 is in every week's card, and its hint says "Comes back every week": BY DESIGN (a Repeating task with a date repeats weekly until its date; the date's Every Month then gives the next date). The One-Time + Every Month pair is the "only in the date's week" one. Design question: a Month/Year repeat on a Repeating task reads as "every month" but behaves as "every week until the date".
- D5 "Nothing due this week" beside full cards: NOT A BUG. With weeks from Monday, none of her dates fell in Nov 30–Dec 6 (Dec 8, 11, 23, Jan 1). ABSENT: an Upcoming list (dated tasks beyond this week).
- D6 A past week's checkboxes look live and say nothing when tapped: BY DESIGN (view only). Presentation question; Walt (W15) tried too.
- D7 Moving the budget review's date on Thursday "rewrote last week": NOT A BUG. The edit was made in that week (Nov 29–Dec 5, weeks from Sunday by then).
- D8 Right after adding, only the new "Board deck" said Duplicate; after a relaunch, both: NOT A BUG. Both were marked from the start (05b tree: the first at y −6.7, scrolled above the screen).
- D9 "Budget review Thursday" wasn't marked Duplicate of "Budget review": BY DESIGN (`Models.swift:919`: same name on different days isn't a duplicate, "Gym Mon/Wed").
- D10 Pinning puts each new pin above earlier pins: BY DESIGN, more exactly: pinned tasks keep their order in the card (`Models.swift:822`), so pins don't follow tap order. Rosa hit the same with cards (R8).
- D11 Hold-and-drag on a row scrolled: BY DESIGN (tasks reorder in the card's edit mode; a hold moves cards).
- D12 The options pill slides past the card's edge beside "Dec 22 · in 3 weeks · every 2 weeks", at the default text size: CONFIRMED (07l), same cause as W3 (non-breaking date mark). So W3 isn't only XXXL.
- D13 The week panel's folder icon is labelled "Move": NOT A BUG for VoiceOver (it's inside the row's Button, whose own label is read: "Renew car insurance, Home, until…"); only the tree shows the symbol's default name.
- D14 The "This Week" logo gives no feedback when already on this week: BY DESIGN, minor.
- D15 The Last Week sheet doesn't come back on the next launch: BY DESIGN (W14); she found it under the drop-down's Last Week.
- D16 "Pay rent on the 1st every month" asked rather than applied: BY DESIGN (a date in words asks; Help says so).
- D17 No "skip this one" for a repeating task: ABSENT.

## Rosa (Apple Reminders)
- R1 A card added this week ("Kids School", Dec 2) was gone from the weeks of Dec 14 and later: CONFIRMED, not new in 1.2 (1.1.1 has the same rule) but 1.2 meets it more (dates and Every Month/Year place tasks in later weeks, saving them early). The week of Dec 14 was saved on Dec 2 when Car and Cookies were dated into it. A saved later week gains new cards only while it's still in the future and viewed (`ChecklistStore.swift:1067` and `caughtUp` 878: `addsCategories: isFuture`); its final sync, when it becomes current, adds none. Rosa went from Dec 7 to Dec 15 without viewing Dec 14 ahead. Fix: the final sync adds the week before's cards too (`addsCategories: isFuture || isFinalSync`), still skipping `dismissedCategories` and This week only cards.
- R2 Looking ahead, a monthly bill's next date isn't in its week (from Dec 15, Jan 11's Bills 0/0; on Jan 12 the bill is there): CONFIRMED, new in 1.2 (date repeats, step 4). `placeNextDates` (`ChecklistStore.swift:1338-1343`) places the next copy only once the date has gone by (`expiresOn < today`), and previews (`previewWeek`) don't foresee it. From Dec 2 the weeks of Dec 21–Jan 4 showed no bills for the same reason. Fix: previews of later weeks add the next copy where `placeNextDates` will put it (without saving those weeks, which would feed R1).
- R3 Set Date on "Bake cookies Dec 19" changed the announced "carry over" to One-Time and moved it (and the screen) to Dec 14's week: BY DESIGN (`TaskRowCard.swift:3782-3787`: a date alone, weeks off, is when to do it: One-Time in its date's week; Help says the screen goes there). The note had said "carry over" (the default) a moment before.
- R4 The next add wiped Electric's "Tue, Dec 15, every month? Set Date": BY DESIGN (W6, D2). Third tester.
- R5 "every month" made Carry Over, "monthly" One-Time: TO CHECK in the phrase probe.
- R6 After a gap (Dec 15 → Jan 12), the Carry Over monthly Netflix is in Left Behind: "ran out Jan 3 · back Feb 3": BY DESIGN (a dated task past its date ran out; the repeat makes the next one). For a bill, a dealbreaker for her. Design question: should a date that repeats ever run out unfinished, or carry over until checked, its next one following?
- R7 Netflix's calendar in Dec 14's week greyed out the days before Dec 14: BY DESIGN (a later week's copy can't be dated before its week). The screen had jumped there after Car's date (R3's rule), and she edited that week's copy.
- R8 Pinning Trip, Bills, Groceries gave Bills, Trip, Groceries: BY DESIGN (pins keep the card order; D10). Second tester.
- R9 Opening Bills put it above Trip: BY DESIGN (1.1: an opened card moves to the start of its row, `ContentView.swift:2525`).
- R10 Checked grocery items didn't carry over: BY DESIGN (a carried list leaves checked items behind). A Repeating list comes back whole and unchecked: UNDISCOVERABLE for her.
- R11 The Seasonal look said "Fall" on Dec 3 and Dec 15: BY DESIGN (`SeasonalTheme.swift:13`: winter from Dec 21).
- R12 On Jan 12, "Last Week · Week of Dec 21": BY DESIGN (the latest saved week before this one; Dec 21 was saved by Netflix's next copy).
- R13 The Last Week sheet showed once; the logo didn't bring it back; the drop-down's Last Week did: BY DESIGN (W14, D15). Third tester.
- R14 The Undo note covers the row under it: BY DESIGN, cosmetic.
- R15 No bills or money icon: ABSENT (cosmetic).
- R16 Contrast audit flagged Seasonal day-pill numbers: NOT CHECKED (her own low confidence; translucent backgrounds fool the audit).
- R17 "Trip fund $3,000 by June, save $150 a week": "by June" not a date, step Auto 500 not 150: TO CHECK in the phrase probe.

## Nadia (paper bullet journal)
- N1 Last Week says "Screen time, over · 0 of 5 days" for a Stay Under limit with nothing logged: CONFIRMED, new in 1.2 (limits). `LastWeekSheet.swift:120` says "over" whenever a limit isn't kept; a Day limit's day counts as kept only with something logged (`Models.swift:496`), so a week of nothing is "over". Fix: "over" only when a day (or the week) went past the most (`goalIsOver(onWeekday:)`); else "kept under on 0 of 5 days" or "nothing logged".
- N2 A week-start change shifts a new goal's first-week days: after Monday → Sunday, Tuesday (before the habit existed) is lit and Sunday and Monday faint, and it keeps 5 days where Wed–Sat is 4: CONFIRMED, new in 1.2 (first week counted from set-up × week start). `goalDaysAvailable` is a count of days left (`ChecklistStore.swift:2790`), read as an offset from the week's first day (`TaskRowCard.swift:1520`); the week moved a day. Same fix as W1: save the set-up day, not a count.
- N3 "No sugar on weekdays" (Mon–Fri), set up Wednesday: "0/5 days" though Wed–Fri is 3: CONFIRMED, W1 again (planned days × first week). Second tester.
- N4 "Every Day" counts 5 in the first week, 7 after: BY DESIGN (a first week counted from the day it's set up).
- N5 "Dentist Dec 22", dated, then made One-Time, stayed in this week ("Dec 22 · in 3 weeks"), against Help's "a one-time task dated after this week goes into the week of its date"; then the Sunday switch moved it, without a word, to the week of Dec 20: CONFIRMED, not new (1.1 rule). `updateTaskMode` (`ChecklistStore.swift:2279`) doesn't call `moveToItsDatesWeek`, which only setting a date does (1273); `keepDatesAfterWeekShift` then moves it. Fix: a mode change to One-Time on a task dated after its week moves it as setting the date does, with the same "Moved to the week of …" note.
- N6 Changing the week start moved "Call grandma" (One-Time, Sunday Dec 6) into next week, and the count went 5 → 4, with nothing said: BY DESIGN (`keepDatesAfterWeekShift`, `ChecklistStore.swift:663`: one-time tasks keep their real date). Design question: a note naming what moved.
- N7 Return didn't read "Mom's birthday Jan 14", "Dentist Dec 22", "Conference Feb 3": BY DESIGN, W6 again. 04-0's tree has "Set date to Thursday, January 14, every year"; each next line wiped the one before. Fourth tester: all four.
- N8 Smart Add on the same words added Duplicate copies: BY DESIGN.
- N9 A pull-down closed her open card: BY DESIGN (W11).
- N10 A tap on "+" behind the floating bar went to next week: NOT A BUG (her own low confidence: the test tapped a covered element, the bar's ›).
- N11 Can't fix last week's run day: BY DESIGN (past weeks view only). Third tester (W15, D6).
- N12 Stay Under's quick button is "+2h", the whole limit: BY DESIGN (Auto step = a day's amount), questionable for limits (W8's rule).
- N13 Collections (lists) carry over and are asked about every week: BY DESIGN. Design question: a card or list that doesn't roll up.
- N14 Can't put one list item at the top: ABSENT (items don't reorder; only tasks, in the card's edit mode).
- N15 Last Week's Done says "Nothing checked off" though two list items were checked and a run logged: BY DESIGN (items and goal days aren't tasks; the line points to Goals).
- N16 "Pick up scrubs" kept "THU LATE" after switching to Carry Over: BY DESIGN (a carry-over task keeps its day).
- N17 No month view / future log list: ABSENT (D5's Upcoming; R2's preview gap makes looking ahead worse).

## Phrase probe (rules-only Smart Add, a unit test run 2026-11-25, deleted after)
- W18 "Church potluck Sunday, bring deviled eggs" → day Sunday read, but the name keeps "Sunday": CONFIRMED, minor (a day word mid-sentence stays in the name).
- R5 "Car payment on the 20th monthly" → One-Time; "Electric bill due the 15th every month" and "Netflix every month on the 3rd" → Carry Over: CONFIRMED, new in 1.2. `ParsedTask.swift:733`: "monthly" is a schedule cue (`saysMode`), so the One-Time from the rules stands; "every month" isn't, so Carry Over (the default) replaces it. Set Date then sends the One-Time one into its date's week. Fix: with a date that repeats, "monthly" and "every month" alike say no mode (or both do).
- R17 "Trip fund $3,000 by June, save $150 a week" → name "Trip fund by June, save $150 a week", step Auto: CONFIRMED, minor (a month alone isn't a date; "save $150 a week" isn't read as the step).
- Checked and fine: "Dentist Dec 22" (asks Dec 22), "Mom's birthday Jan 14" (asks Jan 14, every year), "Pay rent on the 1st every month" (asks Jan 1, monthly), "Screen time under 2 hours a day" (2h a day, limit), "Pills morning and night" (2 a day).
