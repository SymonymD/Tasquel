## Rosa's logic test: Tasquel 1.2 (build 16), Nov 18 2099 → Feb 22 2100

I found 5 real findings. Four are new in 1.2 or reached through 1.2's features. The worst is that a paid monthly bill's next month vanishes after time away. All 5 have repro tests that fail now.

### 1. Per scenario
The timeline is one line: S1 → S3 → S4 → S5 → S6. S2 branches off after S3, on Dec 15 with the electric bill left unpaid. Each test replays the scenarios before it with checks off, so each failure is reported once.

- **S1, bills and a month of them.** On Nov 18 she adds the Bills, Home and Family cards, then these items:
  - "Rent due on the 1st every month" by Smart Add: Dec 1 offered, Every Month, a deadline; Set Date makes it Carry Over.
  - Electric bill (Dec 15) and phone bill (Nov 30), both with the date and Every Month picked in the add row's calendar: One-Time, into their dates' weeks.
  - Car registration Jan 15, Every Year.
  - "Pay water bill by the 5th <link>": link kept, offered Dec 5 monthly.
  - "Mom's birthday Dec 12" and "Leo's birthday Jan 9": yearly.
  - "Payday every other Friday": Nov 20, every 2 weeks.

  Then day by day: payday checked, phone bill paid early from next week's page, rent paid on Dec 1, water left unpaid (late, carried, Last Week says Carried Over) and paid Dec 9. January's water bill came back with its link. December's phone bill was moved to Dec 31; its next ones were Jan 31, then Feb 28 (2100 isn't a leap year). **No check failed.**
  - Surprise: the same kind of bill behaves differently by the way it was typed. Smart Add's rent carries over in every week until its date. The calendar-picked electric and phone bills are One-Time and invisible until their date's week.
  - Surprise: a late bill carried week to week keeps its old date's weekday. The Nov 30 phone bill was a Monday task in the weeks of Dec 7 and Dec 14. A bill carried straight in after weeks away gets no day (`markUnpaidBills` sets `dayOfWeek = nil`).
- **S2, missed bill.** The electric bill (Dec 15) goes unpaid to Dec 21.
  - Last Week lists it as Carried Over. The one-time library errand and "Order gifts" are Left Behind. Payday ran out, "back Jan 1".
  - January's bill is there once. Drop deleted it and Undo brought it back, still late. She paid it, and Bring brought the errand back.
  - **No check failed.**
- **S3, planning ahead.**
  - Property tax typed on January's page: fine.
  - "Order gifts by Dec 15" typed on January's page: **no date** (finding C).
  - The same words typed in this week: offered Dec 15, fine.
  - "Hosting" (Just this week) in Christmas week: dated tasks kept it just this week; adding a carry-over task turned it off, as the spec says.
  - January's copy of "Fix the leaky faucet" was renamed. December's original was then renamed (January kept its own name), checked off (January's copy left), and unchecked. **January's copy came back under December's name** (finding B; my own check failed at step 10).
- **S4, away Dec 18 → Jan 4.** Last Week covers Dec 14 to Dec 28. Rent (Jan 1) and phone (Dec 31) are late. Payday skipped to Jan 15. Registration is in Later. No reminder was in the past. **No check failed.** Two related gaps showed up here: the payday checked on her last day open got no reminder for its next one (finding A2), and the same skip, applied to a bill, is finding A.
- **S5, Sunday weeks.** She switches on Jan 4 with two late bills: they stayed late. January's phone bill (Jan 31, a Sunday) moved into the Sunday week of Jan 31 and back again on switching back. **No check failed.**
- **S6, rent twice.** "Rent" typed again with Feb 1 and Every Month picked went One-Time into the week of Feb 1, next to the carried rent for Feb 1.
  - **Invariant 6 ("two separate tasks repeat by date") and invariant 9 (Later lists Rent twice) failed at steps 1 and 2.**
  - The two Rents aren't marked Duplicate (finding D), so the Keep Both I called can't be reached on screen; that step is a shortcut.
  - Deleting her copy, then deleting February's rent in the week of Jan 25: March's rent disappeared (the repeat ended). Undo brought both back.

### 2. Findings

**A. Away over a bill's date: next month's bill never comes, and is never late**
- What Rosa sees: she pays the car payment on its day, Dec 18, and doesn't open the app until Jan 20. January's car payment never appears, late or otherwise. February's is the next one.
- Expected vs got: the spec says unpaid Every Month dates are "carried until checked off". The spec also says "dates the app wasn't opened for are skipped" (`nextRepeatDate(onOrAfter: today)`). The bill's dates came out as [Dec 18, Feb 18].
- Repro: `Repro: a monthly bill paid on its day, then three weeks away: next month's bill never comes, so it's never late`
- Cause: ChecklistStore.swift:1681. `placeNextDates` asks for the next date on or after today. `markUnpaidBills` only marks the latest copy, which was paid. New in 1.2.
- **A collision:** "skip dates the app wasn't opened for" against "a bill stays until it's paid".
  - Skipping: a missed birthday is rightly gone, but Rosa silently misses a payment.
  - For bills (`staysUntilPaid`): placing the earliest missed date as late, then the next ones from there, means she sees "Jan 18 · late".
- Sure: high. Every step is a UI path.

**A2. No reminder for a repeating date's next one until the app is opened after the date**
- What Rosa sees: she pays the Dec 18 bill and goes away. No reminder is set for January's.
- Expected vs got: the spec says a reminder comes "the day before a task's last day" (and "Rent is due tomorrow" for repeating dates). I got no reminders at all.
- Repro: `Repro: a date that repeats gets no reminder for its next one until the app is opened after the date`
- Cause: same root as A. `expiryReminders` reads saved weeks only, and the next one is only shown (`withNextDates`), not saved, until the date before it passes. New in 1.2.
- **A collision:** "Next dates ahead are never saved" against "reminders come from saved tasks". In S4 her Jan 1 payday got no Dec 31 reminder.
- Sure: high.

**B. A renamed later copy loses its name after a mis-tap on its source**
- What Rosa sees: she renames January's copy "Faucet: call the plumber". In December she checks the original by mistake, looks at January (the copy is gone), and unchecks. January's copy is back as "Fix the leaky faucet".
- Expected vs got: the spec says a renamed copy "keeps its name (`hasOwnTitle`)… leaving with its source", and toggling straight back means "a mis-tap loses nothing". It doesn't come back with its name.
- Repro: `Repro: January's renamed copy… checked off by mistake, January looked at, and unchecked`
- Without the look at January in between, the name survives: it depends on whether sync ran in between.
- Cause: `syncTasks` removes the untouched copy when its source is done, then re-adds a fresh `carriedCopy` with the source's title (ChecklistStore.swift:2237). Likely already live in 1.1.1.
- **A collision:** "a renamed copy leaves with its source" against "unchecking puts back what was there".
- Sure: high.

**C. A deadline typed on a later week's page that falls before that week gets no date**
- What Rosa sees: on Dec 14 she pages to January and types "Order gifts by Dec 15". It's added to January, carrying over, with no date and "by Dec 15" left in the name. She won't see it before the 15th.
- Expected vs got: the one-time date rule goes "back as well as ahead" (`moveToItsDatesWeek`, `earliestDate(for:)` is today). Smart Add, though, reads dates only from `earliestExpiry`, which is the viewed week's first day (ChecklistStore.swift:2021). Nothing was offered.
- Repro: `Repro: a deadline typed on a later week's page that falls before that week gets no date…`
- New in 1.2? The earliest bound is from 1.1; "back as well as ahead" is from 2026-11-23, in 1.2.
- **A collision:** the calendar lets a later week's task take this week's date, but Smart Add can't. Options: offer the date and move the task back to its week, or say that it's before this week.
- Sure: medium-high. It's stated in `TypedDate.find`'s doc comment, but it contradicts the calendar's rule.

**D. Two Rents due the same day in one card aren't marked Duplicate**
- What Rosa sees: the carried rent and the retyped one, both due Feb 1, in the week of Feb 1 with no ⧉ mark and no Keep Both. Later lists Rent twice, and both keep repeating.
- Expected vs got: the spec says tasks match for the "same day or both with none". The carried copy has no day: it was dated in a later week, and `dayOfWeek` stays nil when it arrives in its date's week. The typed one has Monday, its date's day.
- Repro: `Repro: two Rents due the same day in one card aren't marked Duplicate…`
- Cause: `Category.duplicateTaskIDs` groups by `dayOfWeek` (Models.swift:1084), and carried dated copies never take their date's weekday. Likely already live (1.1 dates); 1.2's Every Month makes it a repeating pair.
- **A collision:** "a date inside its week is its day" (applied only on add or set) against "duplicates only for the same day".
- Sure: high.

### 3. Spec silent
- Should a late bill carried week to week keep its old date's weekday (a "Mon" task in later weeks)? A bill carried straight in after a gap has none.
- Should the same bill's mode depend on the way in (Smart Add: Carry Over; calendar-picked: One-Time, hidden until its week)?
- Deleting next month's rent in its later week silently ends the repeat for good. Should the delete say so?
- One reminder each for two late phone bills (Dec and Jan) and one more for February, all "Phone bill": is that intended?

### 4. Invariants
- Invariants 6 and 9 failed in S6 and in repro D. They're right that Rosa didn't mean two lines. But if she deliberately keeps both (Keep Both, `keepsDuplicate`), the invariant would still fail: exempt tasks marked keep-both.
- I'd add one: each Every Month bill has a copy, paid or late, for every month between its first date and today (catches A).
- I'd add one: a renamed copy (`hasOwnTitle`) keeps its name through a check and uncheck of its source (catches B).

### 5. Coverage
Reached:
- Dates that repeat × Smart Add, links, reminders, running out, Last Week, Undo, copies, This week only, edits in a saved later week, week start, duplicates and delete.
- Unpaid bills × a long gap and the week-start switch.
- Clamping the 31st to Feb 28.
- The store's 2099 clock against the real 2026 date on every step. The NSDataDetector-based date reading, which uses the real date, worked in 2099.

Not reached:
- Time zones and travel.
- Goals with dates.
- Lists with repeating dates.
- Link page names, since the store never goes online.
- The simulator's region for holidays (I typed no holiday).

### 6. Test file and last run
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/logic-test/Rosa/project/TasquelTests/PersonaRosaTests.swift`

Last full run: 11 tests (6 scenarios and 5 repros), about 75 `check()` steps plus 6 `checkSurvivesRelaunch`. 12 expectation failures across 6 tests:
- 6 invariant failures: invariants 6 and 9 in S6 steps 1–2 and in repro D.
- 6 of my own checks: S3 step 10, and repros A, A2, B, C and D.

Every relaunch check passed.
