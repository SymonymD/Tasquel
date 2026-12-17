## Code review: Tasquel 1.3 (17)

I read the diff areas the brief named, the notification and alert code, decoding, the Debug-only paths, the privacy manifest, Info and build settings, and the new word rules. I wrote 11 unit tests and 2 UI tests. Two findings reproduced. No crash, DST bug or runaway regex turned up.

### Findings

**1. A date typed into the task field never asks for notification permission, so its reminder never comes (Major, close to Rejection risk as a broken feature)**
- **Device:** iPhone 17 Pro sim, iOS 26.3. Fresh install, real data (no throwaway flags).
- **Steps:** finish onboarding, open Errands, type "Dentist Dec 22", press Return.
- **Expected:** the task gets Dec 22 and its date reminder (Settings ▸ Reminders is on by default), so iOS asks for notification permission. The spec says the app asks "the first time a reminder or an alert is set".
- **Actual:** the task is added with the date ("Dentist · carry over · until Tue, Dec 22") and no prompt appears. Permission stays "not determined", and `TaskNotifications.schedule` (TaskNotifications.swift:106) drops every request. A new user who only types dates ("Pay rent on the 1st every month", "Cancel Netflix by Friday", "Dentist Thursday", which is now a date too) never gets any reminder. The control case works: "Call Mom at 7pm" + Return does show the prompt.
- **Evidence:** `testTypedDateAsksForNotificationPermission` failed twice, after a fresh uninstall each time. Logs are `shots/testTypedDateAsksForNotificationPermission.log` and `…-run2.log`; the screenshot is `shots/typed-date-no-prompt.png`. `testTypedTimeAsksForNotificationPermission` passes.
- **Likely cause:** in 1.2 a typed date was only offered, and tapping Set Date asked (TaskRowCard.swift:1861/1917). Since 2026-12-10 the date applies at once, but `finishSmartAdd` asks only for a time (TaskRowCard.swift:5823–5826), and so does the plain add (6040–6042).
- **Fix:** in both places, also call `requestPermissionIfNeeded()` when the added task has `lastDay != nil && store.remindsBeforeExpiry` (and `remindersOff != true`).

**2. Mark Done on Sunday night's alert, tapped Monday, silently does nothing (Minor)**
- **Steps (unit test, clock pinned):** on Sun Dec 20 2026, a Carry Over checkbox has a 9 PM alert. Its notification offers Mark Done (`canMarkDone == true`). On Mon Dec 21 at 8 AM the user taps Mark Done.
- **Expected:** the carried-over task, the same unfinished task in the new week, is checked off.
- **Actual:** `completeFromAlert` returns false and the task stays unchecked. The notification still goes away, so the user thinks it's done. The same happens with any alert from last week acted on after the week turns.
- **Evidence:** `ReviewCode13MarkDoneTests/markDoneAfterWeekTurns` fails ("Mark Done did nothing"). It's in `shots/unit13.log`.
- **Cause:** ChecklistStore.swift:3431–3432 rejects any alert whose day isn't in the current week. That's deliberate for Repeating tasks, but it's wrong for Carry Over ones.
- **Fix:** for a Carry Over line, check off its copy in the current week. Or have `timeAlerts` set `canMarkDone` false on the week's last day.

### Checked and fine
- **DST in New York:** a day-before alert across spring forward and a week-before alert across fall back both land at local clock time.
- **Clock gaps:** a 2:30 AM alert in the missing hour still comes that Sunday, and so does a Remind Me Tomorrow snooze into that hour.
- **Every 3 days** steps by calendar days across both DST Sundays.
- **Midnight-DST zone (Santiago):** week starts hold and a 9 PM alert lands on its date. **Zone without DST (Tokyo):** daily alerts stay at 7 AM.
- **No fixed 86,400-second day math** anywhere in the new code. DayKey and alert arithmetic use `Calendar`.
- **Regex timing:** no runaway pattern. The live reading of 300 odd characters grows roughly linearly, worst about 0.4–0.65 s on a Mac at load 300–700. Smart Add's rules on 2,000 characters finish in under 2 s. The live reading is capped at 300 characters (TaskRowCard.swift:5169).
- **Decoding is lenient:** every new task and week field is read with `try?`, so one bad value doesn't lose the file. A failed load blocks saves (`persistenceError`) and keeps the file.
- **Debug-only paths stay out of Release:** `PhoneStack`, `DebugUIState`, `-reviewPromptAlways`, `-smartAddRules` and throwaway data are all behind `#if DEBUG`.
- **Rating request (5.6.1):** it uses Apple's own `requestReview`, with no custom "rate us" gate in front of it.
- **Privacy manifest:** UserDefaults (CA92.1) and active keyboards are declared, tracking is false, and the survey data types are listed.
- **Network:** the only places the app goes online are the survey, the link page-name lookups, the App Store / Support / Privacy links, and the open-in-browser cancel links. Nothing new goes online in 1.3.
- **Info and build settings:** `ITSAppUsesNonExemptEncryption = NO`, version 1.3 (17), a clear calendar purpose string. The four alternate icons are in `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES`.
- **Notification responses** finish on the main thread. Pending notifications stay within iOS's 64: alerts are capped at 48.

### Test files
- **`project/TasquelTests/ReviewCode13Tests.swift`:**
  - `ReviewCode13MarkDoneTests/markDoneAfterWeekTurns` reproduces finding 2. `markDoneSameWeek` is "Checked and fine".
  - `ReviewCode13DSTTests` (7 tests, all pass) covers the DST and time-zone checks.
  - `ReviewCode13RegexTimeTests`: `liveReadingIsQuick` (limit relaxed to 1 s after the runs above; not re-run since) and `rulesOnLongWordsAreQuick` guard against runaway patterns. `liveReadingScaling` prints the timing table as REVIEW lines (see `shots/unit13b.log`).
- **`project/TasquelUITests/ReviewCodeNotificationPromptUITests.swift`:**
  - `testTypedDateAsksForNotificationPermission` reproduces finding 1.
  - `testTypedTimeAsksForNotificationPermission` is the control.
  - Both need a fresh install first: `xcrun simctl uninstall <UDID> com.symonym.Tasquel`.

### For the phone
- On a fresh install, type "Dentist Thursday" and press Return. Does the notification prompt appear? Does the date reminder arrive the day before at 9 AM?
- On Sunday evening, let a Carry Over task's alert fire, then tap Mark Done on Monday morning. Is the task checked off?
- Type a long sentence quickly into Add Task. Does the keyboard lag? The live reading costs about 40–60 ms per keystroke on a loaded simulator.
- Tap Mark Done and both Remind Me actions from a locked phone with Tasquel killed. Does the change hold after relaunch?
- Set a Custom… alert, then travel across time zones (or change the zone). Does it fire at the expected wall-clock time?
