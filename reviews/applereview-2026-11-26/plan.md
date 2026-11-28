# Tasquel 1.2 review plan: 2026-11-26

The third run of `/applereview`, on Thanksgiving morning, before the Mon Nov 30 submission. The briefs as sent are in `briefs/` (filled by `make_briefs.py`), and the diff the reviewers read is the work root's `changes-since-1.1.1.diff`.

## What was reviewed
- Branch `release-1.2` at b94be8b, version 1.2 (15). That morning's release-study fixes are in it.
- Live version: 1.1.1 (14), commit 62bd333 on `release-1.1.1` (the merge-base of `release-1.2`). Submitted 2026-11-16; project memory doesn't record its approval, but it has been out for ten days. If 1.1 (12) were still the live one, its saved data is the same as 1.1.1's.
- Changes since 1.1.1: 32 app files, +8,358 / −1,218 lines. Links in tasks and items (with page-name lookups), Week and Day goals (dots, planned days, limits, typed amounts), the week's drop-down (Dates, Goals, One-Time, Carry Over, Later), Last Week, repeats every 2 weeks / month / year with next dates shown ahead and unpaid bills, Carry Over by default, swipe to delete, Smart Add's relative dates, offered dates and bills, the faster week handover, Sort Checked Items, unlimited card pins, bigger day pills, the Christmas raccoon, What's New 1.2.
- New saved fields: task `link`, `keepsDuplicate`, `dateRepeat`, `dateRepeatDay`, `isPastDue`, `offeredDate`, `goalPeriod`, `goalDayProgress`, `goalWeekdays`, `goalOpenWeekdays`, `goalLimit`, `checksChangedHere`; item `link`, `keepsDuplicate`; settings `lastRollUpWeek`, `rollUpSince`, `sortsCheckedItems`.

## Preflight facts
- Project: `Tasquel.xcodeproj`, scheme `Tasquel`, targets Tasquel, TasquelTests (Swift Testing), TasquelUITests (XCTest).
- Bundle ID `com.symonym.Tasquel`. iOS 26.0 and later. iPhone and iPad (`TARGETED_DEVICE_FAMILY` 1,2).
- Spec: `CLAUDE.md`, `Tasquel/HelpSheet.swift`, `Tasquel/WhatsNew.swift`, `docs/plans/2026-11-17-release-1.2.md`.
- Test hooks: `-isolatedData`, `-isolatedDataID <name>`, `-demoData` (`-demoAppearance`, `-demoFirstCard`, `-demoDaysAndPins`, `-demoPromo`), `-demoToday` (any throwaway data now), `-demoRollUp`, `-fakeCalendar`, `-fakeLinkNames`, `-smartAddRules`, `-smartAddDelay`, `-demoWhatsNew`, `-demoTurkey`, `-allowTurkey`, `-demoRaccoon`, `-demoRaccoonRun`, `-demoHoliday`, `-demoSeason`, `-frameProbe`.
- Throwaway data turns off on purpose: the Today pulse, the opening wiggle, the turkey and raccoon, Last Week opening by itself, page-name lookups, reminder scheduling and the notification prompt.
- Never tap: Settings ▸ Feature Ideas ▸ Send Anonymously (posts to `https://jbfentner.com/tasquel/survey`); a link's open button; adding links in a real-data launch (page-name lookups go online). Support and Privacy open read-only pages. No StoreKit, mail or sharing; EventKit only reads.
- Runtimes: iOS 26.0 (23A343) and 26.3 (23D8133, used). The user's phone runs iOS 27.2.
- Mac: 10 cores, so about three simulators at once, in waves. A simulator from another session (5CF3C145, iPhone 17 Pro Max) was booted and left alone.
- Tests before the review, on b94be8b: 572 unit tests passed; the UI suites for the drop-down, Last Week, past weeks and the conflicts study (15 tests) passed before the last fix; `build-for-testing` succeeded.
- Review day: Thursday 2026-11-26, Thanksgiving Day: in a Monday-start week, Monday–Wednesday had gone by. Thanksgiving week, so real-data launches show the turkey.
- Baseline: the 2026-11-15 review's iPhone UI tests (Everyday, Edge, Access, Settings, Regression) and its corrected copy of the Nov 10 regression tests, re-run in a Baseline copy. Its iPad tests weren't included (time and load).

## Team, devices and waves
| Role | Device | Wave |
|---|---|---|
| Everyday flows | iPhone 17 Pro | 1 |
| Update from 1.1.1 | iPhone 17 Pro | 1 |
| Code review | iPhone 17 Pro, unit tests only | 1 |
| Edge cases and small screens | iPhone SE (3rd generation) | 2 |
| Accessibility | iPhone 17 | 2 |
| iPad | iPad Pro 13-inch (M5), iPad Pro 11-inch (M5) | 3 |
| Settings and themes | iPhone 17 Pro Max | 3 |
| Baseline (run by the lead) | iPhone 17 Pro | between waves |

## Known before the review (in every brief)
- The website's privacy policy still says the survey is all Tasquel sends; the user updates it before submitting.
- Cosmetic: a goal's name shrinking to "…" on closed cards; "Expiration" in three places; "6/5 days"; the board once scrolled past its end.
- 1.3 plans: Uncheck All, moving tasks between cards, a time of day with a nudge, streaks, a Today view, deadlines that stay.
- By-design rules the switcher studies found surprising (listed in the briefs).
- Earlier reviews, still open: Match App Icon to Theme can fail silently; Saved Categories' name field cuts long names at the largest size; the SE's week arrows under 44pt at the largest size.

## Project-specific notes for next time
- The copies have no `.git`, so the diff is given as a file.
- `-demoToday` now works with any throwaway data, so tests can come back later with `-isolatedDataID`.
- Point the Code reviewer at `TestClock` in TasquelTests.swift; `makeIsolatedStore` is private there.
- Controls near a card's bottom sit under the floating bottom bar: scroll first.
- `make_briefs.py` fills the briefs from the skill's template and roles; reuse it with a new WHAT_CHANGED.
