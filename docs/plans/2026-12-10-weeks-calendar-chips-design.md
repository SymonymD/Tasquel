# The Weeks calendar: today in green, dated tasks by card

2026-12-10. A short design (a small change). Goes into 1.3, after the monthly weekday tasks. Built 2026-12-12 as designed (its "My calls" taken as defaults); not committed.

## Why

The user, 2026-12-10: "if there is a task with a date in a week, showing a circle of some type on the day in the calendar, tapping on it would reveal under the week small rectangles for each category (just category name and a dot matching the color of the circle on the calendar) with a dated task so the user can tap on that category and go straight to the week with that category open and a short highlight of the task(s) with a date." Then: "a green circle should signify current day, omit tasks just on a day with no date, purple for tasks with a specific date."

Today the calendar rings a dated day purple and a day task's day green, and circles today in blue (the theme's color). The green ring read as today, which the day strip shows in green (the user, 2026-12-09, an open item since: "the calendar's today-color clash"). And a ring says nothing about which task or card it is: Help tells you to go to the week and open the drop-down's Dates.

## Goals

1. **Today is green:** a green circle and a green, bold number, as the day strip shows today (`Theme.dotComplete` ring, `Theme.expirySetText` number; Retro its bright color).
2. **Only dated tasks are ringed, in purple.** A task with a day of the week and no date gets no ring. Today with a dated task: the purple ring inside the green one, as today's rings nest now.
3. **Picking a week shows its cards with dated tasks,** as small chips under the week's row: the card's name and a purple dot. One chip per card. A week with none shows nothing new.
4. **A chip goes there:** the sheet goes down, the cards are on that week (picking a week already moves them), the card opens, and its tasks dated that week light up briefly, each of them.

## Non-goals

- Day tasks in the calendar in any form.
- Showing task names in the sheet (the card opens to show them).
- Anything on the Events side.

## Design

- **What counts:** exactly what gets a purple ring: a task whose date falls in that week, including the faded next ones of dates that repeat (`calendarMarks` with `withNextDates`). `CalendarMark.day` goes; the store gives, per week, each dated day and the cards (by name) whose tasks are dated in it.
- **A week across two months** is already a row in each month, highlighted in both. Each row's chips are for the dates on its own days: December's row lists the cards dated Dec 28–31, January's those dated Jan 1–3. A card dated on both sides has a chip in both rows.
- **The chips:** under the picked row, inside the month, wrapping onto more lines when they don't fit on one (no sideways scrolling: a sideways swipe there pages the week). Each is a small rounded rectangle with the purple dot and the card's name (Retro: outlined, the dot its bright color, the name in its font). Order: by each card's soonest date that week, then name, so they read like the week.
- **Room:** the sheet keeps the picked week, chips included, scrolled into view (`keepPickedWeekCentered`).
- **The tap:** as Go (`onPick` already moved the cards), then ContentView opens the card on that week and lights every task dated there that week (`store.revealTaskID` lights one today; it becomes a set, or each row checks the date). A past week's rows light too (view only). A faded next one lights as it is.
- **VoiceOver:** each chip is a button, "Errands, 2 dated tasks", hint "Opens the card in that week"; read after the week's row. The day cells say "today" and "a task's date" as values.
- **Help:** Circles in the Calendar says today is green, a purple circle is a task's date, and picking a week shows its cards with dated tasks, which go to the card.

## Tests

- Unit: the week's dated cards, by month half for a split week; day-only tasks left out; next dates ahead included; order.
- UI: today's cell is green (identifier or value); picking a week with a dated task shows its chip; the chip closes the sheet, opens the card, and the task is lit; a split week's two rows show their own chips; an SE fits three chips without overflow.

## Approaches

- **Chips under the picked week (picked):** the user's design; the week is already one button, so a tap on a dated day picks the week and shows its chips.
- **A popover from the tapped day:** each day would have to be its own button, breaking the week's one-tap pick, and a day holds one date's cards only.
- **A list at the sheet's bottom:** away from the week it describes, and under a thumb's reach on a tall sheet only by scrolling.

## My calls (for the user to check)

- Today's number is green and bold too, as on the day strip.
- Chips are ordered by soonest date in the week.
- Chips wrap rather than scroll sideways.
- Whole-week dates ("Next week") count as dated on the week's last day, where their ring is now.
