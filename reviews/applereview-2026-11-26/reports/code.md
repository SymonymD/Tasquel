## Code review: Tasquel 1.2 (15). iPhone 17 Pro simulator (iOS 26.3), America/New_York test clocks

Load average on the Mac reached 200–530 during my runs, so I didn't use any timings as evidence. I found two real bugs, each reproduced at least twice, plus one issue from reading the code. I found no crashes, data-loss paths or problems with App Review checklist items.

### 1. A page name that arrives while the rename is open is overwritten when the rename ends untouched. **Minor**
- **Steps** (Errands card, `-isolatedData -fakeLinkNames`):
  1. Add `https://open.spotify.com/track/4PTG3Z`. The task is named "Spotify".
  2. Tap its name (or hold the link button and pick Edit Link) before the page name arrives.
  3. Wait for the name to arrive, then tap the keyboard's Done without typing.
- **Expected:** the task is named "Page 4PTG3Z", the page's name. The spec says the lookup only gives way to a rename the user made.
- **Actual:** "Spotify" is written back for good, and no new lookup is started.
- **Proof:** while the rename is open, the UI hierarchy shows the checkbox as "Complete Page 4PTG3Z" (the store has the name) and the "Task name" field still holding "Spotify". After Done, the task is "Spotify" again.
- **Evidence:**
  - test `ReviewCodeUITests.testPageNameSurvivesAnUntouchedRename` failed in 2 of 2 runs (`shots/ui1.log`, `shots/ui2.log`)
  - screenshots: `shots/link-rename-1-open-after-name-came.png`, `shots/link-rename-2-after-done.png`
  - hierarchy: `shots/ui2-attachments/FC7F262E-2D70-460D-BDCE-E16D9ED8E7E2.txt`
- **Cause:**
  - `TaskRowCard.swift:2532` copies the title once (`editedTitle = task.title`).
  - `commitTitle` (`TaskRowCard.swift:2557–2575`) then calls `renameTask` with that old text, because `renameTask` only checks that the title differs from what's stored now.
  - List items have the same race: `TaskRowCard.swift:3151` and `3172–3188`.
- **Fix:** remember the title the rename started with, and skip `renameTask` when the field still says exactly that. Or, while the field is unchanged, update it when `task.title` changes.

### 2. Last Week opens by itself a second time in the same week after a week-start change, or after flying west across Monday midnight. **Minor**
- **Steps:** on Thursday Nov 26, Last Week has already opened by itself this week. Change Settings ▸ Week to Sunday (or back to Monday), leave the app and come back.
- **Expected:** nothing opens. It already opened once this week.
- **Actual:** Last Week opens again.
  - Monday→Sunday: it covers the week of Nov 15 and treats it as "Since" nothing.
  - Done on a Sunday, the switch moves weeks 6 days, and the sheet shows a week the user already reviewed.
  - Flying New York→LA on Monday at 1 AM opens it for an earlier week. Flying back opens it again.
- **Evidence:** 3 unit tests in `ReviewCodeRollUpOnceTests` failed in 2 of 2 runs (`shots/unit1.log`, `shots/unit3.log`). `takeRollUpForNewWeek()` returned a `WeekRollUp` where `nil` was expected.
- **Cause:**
  - `setWeekStartsOnSunday` (`ChecklistStore.swift:647–673`) moves every saved week's `startDay` by `shift`, but not `lastRollUpWeek` or `rollUpSince`.
  - `takeRollUpForNewWeek` (`WeekOverview.swift:322`) opens the sheet whenever the stored week differs from this week (`!=`), not only when this week is later.
  - It's triggered from `ContentView.swift:447` (return from background).
- **Fix:**
  - In `setWeekStartsOnSunday`, shift `lastRollUpWeek` and `rollUpSince` by `shift`.
  - In `takeRollUpForNewWeek`, use `guard lastRollUpWeek.map({ currentStart > $0 }) ?? true`.

### 3. Page-name lookups follow redirects to other sites before checking the site. **Minor (privacy wording). Found by reading only: no network allowed here**
- **Scenario:** paste a short link alone, such as `https://bit.ly/xyz`.
  - It isn't on the closed list, and its address gives no name.
  - `WebPageLinkNamer` sends a GET, URLSession follows the 301 to the target host, and up to 2 MB of that page is downloaded. Only then does `LinkNaming.swift:41–43` compare `http.url`'s site and throw the page away.
- The code comment says the request "goes only to the link's own site". In fact it also reaches wherever the link redirects. That is what opening the link would do, so it's not a data leak, but the 1.2 privacy-policy text should say so.
- **Fix:** add a `URLSessionTaskDelegate` whose `willPerformHTTPRedirection` returns nil when the site changes, so nothing is fetched from the other site. Or word the policy as "the link's site and where it redirects".

### Checked and fine
- **Day goals on DST Sundays:**
  - New York (Mar 8 and Nov 1 2026, Mar 14 and Nov 7 2027), Santiago (no midnight on Sep 6; repeated 23:00 before Apr 5) and Tokyo.
  - At 00:30, 01:30, 12:30 and 23:30: + logs on Sunday, the closed card says "1/8 today", and the open days are Sunday only.
- **Every 2 Weeks across a Monday→Sunday switch made on a Sunday:** the task stays in Dec 3's week. The next one is Dec 17, in the Dec 13 Sunday week, and nothing appears in the week between.
- **No network in tests or with throwaway data:**
  - test stores and throwaway data have `linkNamer == nil`, so a link alone never starts a lookup
  - the real namer is set only in `realStore()`
  - `FakeLinkNamer` is Debug-only
- **A rename made during a lookup:** the user's name is kept, both in the store and in the UI test.
- **LinkNaming limits:**
  - ephemeral session with no cookies or cache
  - 10 s per request, 20 s overall
  - 64 KB cap for oEmbed, 2 MB for a page
  - content type checked before reading
  - runs off the main thread (`@concurrent`)
  - http and https only; sign-in-only sites are skipped
- **Smart Add rules on long lines:** about 500 characters of pathological input runs under 2 s even at load 400 or more. Scaling is linear apart from the "a-a-a…" case, which only gets slow at 3,000 characters.
- **Smart Add with Unicode:** İ, ẞ, emoji with joiners, combining accents, ligatures and Roman numerals parse without crashing or cutting characters.
- **Lenient decoding:** every 1.2 field is read with `try?`, the new settings fields are optional strings, and a load failure still blocks saves.
- **Day math:** no fixed 86,400-second steps. `DayKey` arithmetic uses a UTC Gregorian calendar.
- **Privacy manifest:** UserDefaults (CA92.1) and active keyboards (54BD.1) are declared. There are no file-timestamp, boot-time or disk-space APIs, and FrameProbe is Debug-only.
- **Release builds:** every launch argument is behind `#if DEBUG`. The one exception is `-demoRollUp` at `ContentView.swift:661`, which does nothing in Release. `ITSAppUsesNonExemptEncryption` is NO and the calendar purpose string is clear.
- **Crash risks:** the only force unwraps in new code are safe ones (`sites.first!` when the count is 1, and constant regexes).

### Test files
- **`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Code/project/TasquelTests/ReviewCode12Tests.swift`**
  - `ReviewCodeRollUpOnceTests` (3 tests): finding 2. These fail until it's fixed.
  - Checked-fine tests, all passing: `ReviewCodeDayGoalDSTTests`, `ReviewCodeEveryTwoWeeksSwitchTests`, `ReviewCodeSmartAddSpeedTests`, `ReviewCodeSmartAddUnicodeTests`, `ReviewCodeLinkLookupTests`.
- **`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Code/project/TasquelUITests/ReviewCodeUITests.swift`**
  - `testPageNameSurvivesAnUntouchedRename`: finding 1. It fails until it's fixed.
  - `testNameTypedDuringLookupIsKept`: checked fine, passes.

### To try on the phone
- Paste a Spotify link alone on a real network, tap the name straight away, then tap Done. Does it go back to "Spotify"? (This is finding 1 at real speed.)
- Change Week start mid-week, switch to another app and come back. Does Last Week pop up again?
- Paste a bit.ly or other short link alone. Does a name come, and how long does it take?
- Turn on Airplane Mode and paste a link. It should stay named for its site, with no error and no stall.
- On the first Return with a day word after a cold launch, does the keyboard hitch while the spell checker loads? (`correctingTypos` makes a new `UITextChecker` for each word, on the main thread.)
- With Apple Intelligence on, run Smart Add on a long pasted paragraph. Any stall on Return?
