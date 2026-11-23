# Verification notes: switcher study 2026-11-23 (dates)

Build: 1.2 work in progress as installed 2026-11-23 10:36 (RelativeDate with "in N weeks"). Simulators use `-smartAddRules` (the rules after a stand-in model that returns the words as the title), so anything the model would add on a phone isn't seen here.

## Ruth (Apple Reminders)

| # | Claim | Grade | Evidence / reason |
|---|---|---|---|
| R1 | Smart Add ignores the picked Carry Over: tasks with a day came out One-Time | By design, tripped | Carry Over was the add row's default, not picked (`pickedMode` is set only by choosing in the picker, TaskRowCard.swift:3177). A weekday in the words says a mode (`saysMode` → `weekdayNamed`, ParsedTask.swift:587), so it stays One-Time (TaskRowCard.swift:3406). The picker showing "Carry Over" reads like a choice. |
| R1b | "Water the poinsettia every three days" came out One-Time | Stand-in artifact (partly) | "every three days" is a schedule cue (`hasScheduleCue`, ParsedTask.swift:597) so the model's mode is kept; the stand-in model gives One-Time. Every-N-days repeat itself is absent. |
| R2 | Tour says "New tasks start as one-time"; the picker and Help say Carry Over | **Confirmed bug**, new in 1.2 | OnboardingSheet.swift:133. Step 5 made Carry Over the default; the tour wasn't updated. Fix: "New tasks carry over until they're done". |
| R3 | Viewing next week, this week's dates are greyed out in the calendar | By design, tripped | `earliestExpiry = max(today, selectedWeek.startDay)` (ChecklistStore.swift:1546). A task can't be dated before its own week. The need underneath: move a task back a week; there's no move. |
| R4 | Screen jumped to next week after an add; the next 6 adds landed there | By design, tripped | `handOver` (TaskRowCard.swift:3551) follows a task whose day had gone by into next week, with a pop-up and "Back to This Week". Dismissing it any other way leaves the screen on next week, and only the title and strip show it. |
| R5 | "wensday" and "tomorow" spelled right in the name, but no day set | **Confirmed bug** | `fixingTypos` runs after the rules, on the title only (AppleIntelligenceTaskParser.swift:51), so the rules read the typo. On a phone the model may catch it. Fix: correct the words before the rules (or re-read the day from the corrected name). |
| R6 | Editing next week's copy left this week's copy unedited | By design | Copies follow their source, the week before (ChecklistStore.swift:1550); an edit in a later week is that week's. Help says so ("Renaming a carried-over … task in a later week changes only its name there"). |
| R7 | Swipe left on a row changed week, no swipe to delete | By design / absent | Swipe changes week on the main screen; delete is in edit mode or by clearing the name (Help "Rename, Reorder and Delete"). Swipe-to-delete absent. |
| R8 | "Duplicate" on two tasks with different dates | By design | Duplicates are by name in a card. Minor. |
| R9 | "Call my sister the day after tomorrow" → "Call my sister the day after", Thu of the viewed week (Dec 10) | **Confirmed bug** (two parts) | "day after tomorrow" isn't read; `relativeDay` (ParsedTask.swift:281) gives tomorrow's *weekday*, which lands in the viewed week, so from next week's view "tomorrow" is Dec 10. Fix: read "tomorrow"/"day after tomorrow" as dates from today (RelativeDate). |
| R10 | "Take out the recycling every Monday night" → "Take out the recycling night" | **Confirmed bug**, minor | `cleanTitle` removes "every Monday" and leaves "night". |
| R11 | "the 14th", "by the 20th" not read; "December 19th" only offered | Absent / by design | A day-of-month without a month is read only with "every month" (TypedDate.swift:39). Written-out month dates are offered with Set Date by design. |
| R12 | Times ("at 10:30", "3pm") left in names, no alert | Absent | No time-of-day feature; only Expiration Reminders. |
| R13 | "Every other Thursday", "every 3 days" | Absent | Repeats are weekly, Every Month, Every Year. |

## Dana (Todoist)

| # | Claim | Grade | Evidence / reason |
|---|---|---|---|
| D1 | Submit grant (Carry Over, dated Tue Dec 15) was gone on Dec 16 from the card, the Dates list and Last Week | **Confirmed bug**, in 1.2's new "ran out" | `removeExpiredTasks` (ChecklistStore.swift:1236) deletes a task from the current week the day after its date (cutoff = today, :1225). `weekRollUp` (WeekOverview.swift:139) only sees last week's saved copy: there Dec 15 isn't before this week's start, so it's neither ran out nor carried, and next week the copy it would read is already deleted. **Wider than Dana's path:** on a phone opened daily, any date Mon–Sat is deleted mid-week and never shows as "ran out"; only Sunday dates (or days the app wasn't opened) reach Left Behind. Ruth's "Library books… ran out Dec 3" showed only because her clock jumped Dec 2 → Dec 7. Unit re-run pending (simulators full). Fix idea: keep ran-out tasks in the current week's data (hidden from the card, or shown as "ran out" with Bring), or have the roll-up read them from a log. |
| D2 | Viewing a past week, VoiceOver says "expires today" for dates already gone | **Confirmed bug**, minor | `expiryDescription` (TaskRowCard.swift:1278): any day before today is `..<1` → "expires today". Fix: "ran out on <date>". |
| D3 | "Weekly" pill is a StaticText; tapping it took Payroll out of Repeating | By design | It's a Button with the toggle trait, label "Repeat Weekly" (TaskOptionsPicker.swift:328–350); off goes back to the mode before. Looks like a menu to someone wanting "every 2 weeks". |
| D4 | Weekday words make One-Time, dates make Carry Over; "Grant report due Friday" then left behind | By design, tripped (Dana, Ruth) | `oneTimeDayPatterns` and `bareEndingDay` (ParsedTask.swift:704–715); "due/by" before a *date* makes a deadline (TypedDate.isDeadline), before a *weekday* it doesn't. Inconsistent with "next Friday" (Carry Over until then) since today's build. |
| D5 | "Payroll every 2nd Friday" → "Payroll every 2nd" | **Confirmed bug**, minor | Same as R10: `cleanTitle` removes "Friday" (bareEndingDay) and leaves "every 2nd". Every-other-week absent. |
| D6 | Swipe on a row changes week | By design | See R7. |
| D7 | Next week's Dates list repeats this week's weekday carry-overs | By design | A carry-over with a day comes into next week on that day if unfinished (preview of next week). |
| D8 | "Added to next week" pop-up jumps weeks and drops the keyboard | By design, tripped | See R4. |
| D9 | Short day names ("Thu", "sat", "mon") not read; "tmrw", "eow", "nxt wk", "end of month", "in a few days", "the 20th", times | Absent (gaps) | `weekdayNamed` reads short names only after on/every/each/this (ParsedTask.swift:695); `relativeDay` needs "tomorrow"; RelativeDate has no abbreviations, "end of month" or "a few". |
| D10 | "Dec 15", "12/9" only offered; the offer gone after the next add | By design, tripped (Dana, Ruth) | Typed dates are offered with Set Date (TaskRowCard.swift:3356); the offer lives in the add note, which the next add replaces. |
| D11 | Return ignores date words | By design | Help: "Return adds exactly what you typed". |

**D1 re-run (12:51):** a scratch Swift Testing test in a copy (`ZZStudyChecks.ranOutMidWeekOpenedDaily`, kept in tests/): a Carry Over task dated Thursday, the app opened Friday (`removeExpiredTasks`), then next Monday. Result: the task is in no saved week after Friday's open, and `weekRollUp()` is nil. Confirmed.

**Phrase dump (12:51):** `phrases.txt` holds what the rules (and the date finders) make of every phrase Ruth, Dana and Luis typed, run outside the UI. It matches their tables, with two corrections below (L2, L3).

## Luis (Google Calendar + notepad)

| # | Claim | Grade | Evidence / reason |
|---|---|---|---|
| L1 | Call supplier and Johnson patio (dated Dec 7) gone from Jobs on Dec 11 | **Confirmed bug** = D1 | Same deletion mid-week. Two testers saw a dated task vanish (Dana, Luis); Ruth's "ran out" showed only because her clock skipped days. |
| L2 | "seed 5000 sqft lot 7 tues" → Goal "0/7 tues"; "sift" probably keyboard autocorrect | **Confirmed bug** (two parts), the spelling is the app's | `unitAmount` takes "tues" as a unit (ParsedTask.swift:365); the spell backstop `fixingTypos` (AppleIntelligenceTaskParser.swift:74) turns "sqft" into "soft" (the dump; "sift" on screen). It also capitalised "johnson" and "henderson" as names. Fix: never a weekday as a unit; leave words with no vowel or under 5 letters, and short abbreviations, alone. |
| L3 | "pick up 3 yds topsoil" became a goal of 3 yds | By design, questionable | An amount with a unit is a goal ("Read 90 pages"). For a shopping/pickup line it's wrong; the rule doesn't know a purchase from a target. |
| L4 | Short days ("thurs", "fri", "sat", "mon", "wed") and "this wknd", "2wks", "the 15th", "every other mon" missed | Absent (gaps) | See D9; short names need on/every/each/this before them. `bareEndingDay` takes only full names. |
| L5 | "invoice 12/5" typed while viewing week of Dec 7 got no offer | By design, silent | `earliest` is the viewed week's start (TaskRowCard.swift:3364): Dec 5 is before it. |
| L6 | A left swipe on a row flipped the week; 8 tasks typed into the wrong week | By design, tripped | See R7: three of three testers so far tried swipe-to-delete; two then typed into the wrong week (Ruth via the hand-over, Luis via the swipe). |
| L7 | Last Week has a "Done" tab and a "Done" close button | **Confirmed**, minor (accessibility) | `RollUpGroup.done` "Done" (LastWeekSheet.swift:302) and `SheetDoneButton` (:48). |
| L8 | Last week's unfinished Friday jobs show on this Friday with no sign they're late | By design | A carry-over keeps its day; "late" is only within its week. |
| L9 | "next monday" task gone Dec 11 unchecked | = D1 | |

## Mei (Things 3)

| # | Claim | Grade | Evidence / reason |
|---|---|---|---|
| M1 | Abstract (Carry Over, dated Dec 15) nowhere on Dec 16 | **Confirmed bug** = D1 | Third tester (Dana, Luis, Mei). |
| M2 | "Order lab mice by end of next week" → "Order lab mice by end of" | **Confirmed bug**, new in 1.2 (RelativeDate) | `RelativeDate.lead` (TypedDate.swift:276) takes "by"/"the" just before "next week", not "by end of" / "by the end of". Fix: add `(?:by\s+)?(?:the\s+)?end\s+of\s+` to the lead. |
| M3 | "Office hours every Tue and Thu" → goal of 2 on Tue, put in next week | **Confirmed bug** | `weekdayNamed` (ParsedTask.swift:683) reads short names only after on/every/each/this, so it finds Tue alone and gives the goal that one day; Tue had gone by, so next week. With full names ("Tuesday and Thursday") it finds two and sets no day. Fix: count short names in a weekday list too (the `weekdayList` pattern). |
| M4 | "Set Date" made "Conference deadline Jan 8" One-Time and moved it to January, but kept "Submit abstract by 12/15" Carry Over | By design, but the word "deadline" isn't read | `setTypedDate` (TaskRowCard.swift:3258): a date weeks off without by/due/until/till/before is when to do it → One-Time, into its week. "deadline" isn't in `isDeadline` (TypedDate.swift:128). Fix: add "deadline", "due" anywhere. |
| M5 | "Call Mom this weekend": the words taken out, no day set | **Confirmed bug** | "this weekend" is a One-Time cue (ParsedTask.swift:707) and `cleanTitle` removes it (:840), but nothing gives it a day. Fix: this weekend → Saturday (or a whole-weekend date). |
| M6 | "Order lab mice · Dec 13" missing from that week's Dates list, though the card shows Dec 13 | By design, inconsistent | `dueDay` (Models.swift:530) skips whole-week dates (`expiresWithWeek`), but the row's chip shows the week's last day, "Dec 13". Ruth and Dana also read "Dec 13" as a date they never gave. |
| M7 | Carried-over slides (Thu) say "Thursday"/"tomorrow" in later weeks, never late | By design, tripped (Luis, Mei) | `isLate` only inside the task's week (Models.swift:536). |
| M8 | One-time "Office hours" (Thu Dec 3) missing from Dec 7's Left Behind | Not a bug | `weekRollUp` leaves out a task whose card has one of that name this week (WeekOverview.swift:157): the repeating "Office hours" is there. |
| M9 | "7 carried over" on Dec 14 became "6" on Dec 16 | Consequence of D1 | The abstract was deleted from this week on Dec 16, so it no longer counts as carried. |
| M10 | Tour says new tasks start as one-time | = R2 | Second tester. |
| M11 | Swipe left on a row changed the week; 4 adds landed in next week | By design, tripped | = R7/L6. All four testers tried swipe-to-delete; three then typed into the wrong week (Ruth via the hand-over pop-up, Luis and Mei via the swipe). |
| M12 | "Grade quizzes by Sunday night" kept its whole name | **Confirmed**, minor | "Sunday night": `bareEndingDay` wants the day last; the day is still found (weekdayNamed), but no rule matched, so the name isn't cleaned. |
| M13 | "Tomorrow morning", "at 3pm", "tonight" | Absent | No times; "tonight" is today. |
| M14 | A day and a date can't both be set; far-off deadlines go out of sight | By design | Help: "A day and a date are one choice". A One-Time task dated weeks off goes into its week. |
