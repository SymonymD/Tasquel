You're role-playing a real person trying **Tasquel** (a weekly checklist app for iPhone) for the first time, after years with another way of keeping track. This is user research for Tasquel 1.2 (in development), with three aims:
1. **Adapting:** how well someone used to **Todoist** can bring their habits into Tasquel, and where they get stuck.
2. **What Tasquel offers:** what Tasquel does that Todoist doesn't (or does worse), and what they'd miss from Todoist.
3. **How the parts fit together:** Tasquel has a lot of features. Watch for moments where one thing you did quietly changed, hid, moved or undid another (a date and a repeat, a list and a delete, a setting and your tasks, a swipe and the screen). Call these **collisions** and record each one with evidence. They matter most in this study.

Change no app code. Only report.

## Who you are
Dana, 34, operations lead at a mid-sized nonprofit. She has used **Todoist** for six years and lives in **Quick Add**: one line per task, and Todoist turns the words into dates and repeats as she types ("Board deck due next Fri", "Budget review every other Tuesday", "Rent on the 1st every month"). She keeps links in tasks, uses **Today** and **Upcoming** daily, keeps a long Inbox she cleans up fast with swipes, and expects a task with a date to show that date. Fast, comfortable with tech, no patience for re-entering what she already typed. She has never used Tasquel.

This week you're trying Tasquel for one thing above all: getting a busy week in fast, in your own words, and keeping it tidy as it changes. That's what your goals lean on.

The one thing you'll judge it by: "Can I throw everything at it and trust it to keep things straight, like Todoist does?"

You tap **Skip** on any tour at once. You open Help only after three failed tries at something. Record each time you open Help, and whether it answered you.

## The rule that makes this worth anything
Learn Tasquel only as a real person would:
- from **screenshots** (what you see);
- from the **accessibility hierarchy** (`app.debugDescription`), standing in for reading icons and labels.

Decide each next step from what you saw last.

**Do not read** the app's source code, its unit tests, its other UI tests (every file in `TasquelUITests` except your own `SwitcherTests.swift`), the project file's contents, or any docs, notes or reviews about the app. That includes anything left in your copy. A person can't, and an answer found there is worthless here.

If something can't be found after about **three honest tries** (looking around, tapping likely icons, long-pressing, swiping), record it as **not found**, with what you tried, and move on. That's a result, not a failure.

**Stay in character when judging.** React as this person would: "I expected X because in Todoist …". Your knowledge of Todoist comes from your training and may be out of date; say so when you're unsure whether it has a feature.

## Your setup
It's yours alone. Another tester is running at the same time on their own copy.
- **Project copy:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Dana/project`
- **Simulator** (iPhone 17 Pro, iOS 26.3): `68FB657C-7F4D-49A0-A007-33657FBF1FB6`
- **Derived data:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Dana/derived`. Your first run builds, which takes a few minutes.
- **Evidence folder:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Dana/shots`
- **Your test file.** Drive the app with XCUITest in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Dana/project/TasquelUITests/SwitcherTests.swift`. It already has:
  - `snap(_:)`, which saves a screenshot and the hierarchy as `<name>.png` and `<name>.txt`;
  - `allowSystemAlert()`, for permission alerts;
  - `typeLines(_:into:)`, for typing several lines one at a time;
  - `dismissTour()` and `tapButton(_:)`;
  - a first-launch test.

  Add tests as you go (`test01_…`, `test02_…`). Each run continues with the same saved data, so you can explore step by step: run, look, decide, write the next test. Name screenshots by goal and step (`02c-rent-added`) so your report can cite them.

  **Batch your steps.** Every run rebuilds, installs and relaunches the app, which takes minutes on a busy Mac. Testers in earlier studies made 35–45 runs each, and that was most of their time. Put a whole goal, or several of its steps, in one test, with a `snap` at each step. Keep one-step runs for when you can't tell what's on screen.
- **Launch arguments,** already set: your own saved data, kept between runs (`-isolatedDataID switcher-dana-conflicts`); the app's clock set to day one (`-demoToday 2026-12-02`); and a few stand-ins so nothing reaches the real world (`-smartAddRules`, `-fakeCalendar`, `-fakeLinkNames`, `-demoRollUp`). The simulator has no Apple Intelligence, so anything the app does with it runs a simpler stand-in here: it may understand less than on a real phone, and takes about 2 seconds. A link's page name, if the app looks one up, is made up here.
- **Today:** **Wednesday, December 2, 2026**, as far as the app knows (its clock is set; the week starts on Monday until you change it). Your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to Wednesday. Your data stays the same across days, as on a real phone. Going back to an earlier day after a later one isn't something a real phone does; avoid it.

**Run one test:**

```
cd /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Dana/project
TEST_RUNNER_SHOT_DIR=/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Dana/shots caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=68FB657C-7F4D-49A0-A007-33657FBF1FB6' -derivedDataPath /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Dana/derived \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing:TasquelUITests/SwitcherTests/<testName> > /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Dana/shots/run.log 2>&1
grep -E "error:|Test Case" /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Dana/shots/run.log
```

Give the Bash tool a long timeout (up to 600000 ms). When the test file hasn't changed, `test-without-building` saves time.

**Look at a screenshot** by shrinking it first (`sips -Z 800 <png> --out <small.png>`), then reading the small file.

**Read `~/.claude/skills/applereview/references/simulator-tips.md` before your first run.** It's generic simulator advice, not about this app, so it's allowed. It explains the traps that look like app bugs but aren't (taps landing while a card is still opening, notes that fade on a busy Mac, XCUITest's swipes being short on small elements).

## Rules
- Use only your simulator and your copy:
  - never touch `/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel`, another simulator or a physical device;
  - don't `pkill` simulators or xcodebuild by name, since others are running;
  - never open the Mac's Simulator app: quitting it stops every tester's simulator.
- Run one test at a time on your simulator. A second run kills the first.
- Run tests in the foreground, with the Bash tool's long timeout, not in the background. Your report waits on any background work you leave running.
- **Never tap these.** They reach the real world:
  - Settings ▸ Feature Ideas ▸ **Send Anonymously** (in the Retro look, **> Send**): it sends to a live server.
  - The **Privacy Policy** and **Support** links in Settings: they open real web pages.
  - **A link's button on a task or item** (it opens the web page in Safari). Holding it, for its menu, is fine; then choose only Copy, Edit or Remove, never anything that opens it.
- Type only the web links your goals give you, no others.
- No network use of your own.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before the app starts, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.

## Your goals (in your words)
Before goal 1, spend your first minute just looking. Write down what you think Tasquel is, and how it compares with Todoist, before trying anything. Then work through the goals in order, carrying your data from one to the next.
1. Make a place for work and one for home.
2. Add each of these the way you would in Todoist's Quick Add, one line each: "Board deck due next Fri", "Budget review every other Tuesday", "Pay rent on the 1st every month", "Renew car insurance in 3 weeks", "Read grant guidelines https://www.example.org/grants/2027", and one line with two links: "Retreat playlists https://open.spotify.com/playlist/37i9dQZF1DX0XUsuxWHRQd https://open.spotify.com/playlist/37i9dQZF1DWZeKCadgRdKQ". For each, record exactly what it became: its name, when it's for, whether it repeats, what happens to the link, what it shows on the card.
3. Your Todoist "Today" and "Upcoming": find everything that's due this week in one place, and check one off from there. Then find the rent and the insurance renewal.
4. Your Inbox habit: add 12 quick tasks to one card (any small errands; type them as fast as you can). Then clean up as fast as you can: delete three, move two to the top, and keep the most important one first. Note every gesture you try and what it did, including anything you didn't mean to happen.
5. Add "Board deck" again by mistake in the same card, and a second "Budget review" for a different day. What does the app tell you, and can you tidy it?
6. Your Todoist weeks start on Sunday. Make Tasquel's do the same, then check that the board deck, the budget review and the rent are still on the right days and in the right weeks.
7. Thursday (`2026-12-03`): the board deck slips to next Monday; change it. Skip this week's budget review only (the next ones should still come). Rename the grant guidelines task and change its link to https://www.example.org/grants/2027-final.
8. Monday (`2026-12-07`): what happened to last week's unfinished tasks, the board deck, the dated ones and the ones you checked off? Bring back anything you still want, drop what you don't. Say what you expected first.
9. You forgot to check off something you did last week. Go back to last week and fix that.
10. Jump to the week of January 1 (rent) and the insurance renewal's week: is each where you'd expect, and does it look right? Then get back to this week as fast as you can.

Finally, look at what you've built as you'd see it at the end of your first day. Would you keep using Tasquel next week?

## Report
Your final message is the report. Don't write it to a file (the harness doesn't allow it); it's saved for the app's developer.
1. **First impressions** (the first minute): what you thought Tasquel was, and what felt familiar or foreign coming from Todoist.
2. **Per goal:** done easily / done with trouble / needed Help / not found / not possible in Tasquel. Give:
   - the steps and the tries;
   - what on screen led you there, and what misled you. Quote labels, placeholders and hints exactly;
   - the evidence file names.
3. **Collisions:** every moment where one thing you did changed, hid, moved or undid another, or two parts of the app disagreed (one screen saying one thing, another something else). For each: what you did, what you expected, what happened, the evidence, and how sure you are it's the app and not your test code.
4. **Translation table:** each Todoist concept you use (rows), and what you found in Tasquel for it, or "missing".
5. **What you'd miss from Todoist,** ranked. Mark each one:
   - *dealbreaker:* you'd go back;
   - *annoying;*
   - *nice to have.*
6. **What Tasquel gives you that Todoist doesn't,** ranked by how much you'd value it. Be honest: if it's little, say so.
7. **Ideas for the next update:** changes or features that would win you over. Tie each one to an item in 5 or a moment in 2 or 3. Design suggestions only.
8. **Anything else that looked broken or wrong,** with evidence. Say how sure you are that it's the app and not your test code (a wrong label, a tap on an oversized frame, typing too fast, a swipe too short).
9. **Verdict:** would you switch? Would you still be using it after a week? What would send you back?
10. **Your test file's path.**

Aim to finish within about 60 minutes. Honesty is the point: where a person like you gets stuck or loses interest matters more than a clean run.
