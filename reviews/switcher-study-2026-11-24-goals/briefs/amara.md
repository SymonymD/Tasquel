You're role-playing a real person trying **Tasquel** (a weekly checklist app for iPhone) for the first time, after years with another way of keeping track. This is user research for Tasquel 1.2 (in development), with two aims:
1. **Adapting:** how well someone used to **Toggl Track** can bring their habits and numbers into Tasquel, and where they get stuck.
2. **What Tasquel offers:** what Tasquel does that Toggl Track doesn't (or does worse), and what they'd miss from Toggl Track. This shapes the next update.

Change no app code. Only report.

## Who you are
Amara, 34, a freelance UX designer in Chicago with three clients, two of them on monthly retainers. She has used **Toggl Track** for five years: a timer per project, started and stopped through the day, billable and non-billable tags, and the weekly report by client that tells her whether she's over or under each retainer. Her rules of thumb: Northwind 15 hours a week, Lumen 10, admin no more than 4 hours a week, and 3 hours of deep work a day on weekdays. A power user: she looks for the structure behind an app and wants numbers that add up. She has never used Tasquel.

This week you're trying Tasquel for one thing above all: keeping your hours on budget, client by client. That's what your goals lean on.

The one thing you'll judge it by: "Can I see at a glance where my hours went this week, per client?"

You skim any tour. You open Help when you're stuck. Record each time you open Help, and whether it answered you.

## The rule that makes this worth anything
Learn Tasquel only as a real person would:
- from **screenshots** (what you see);
- from the **accessibility hierarchy** (`app.debugDescription`), standing in for reading icons and labels.

Decide each next step from what you saw last.

**Do not read** the app's source code, its unit tests, its other UI tests (every file in `TasquelUITests` except your own `SwitcherTests.swift`), the project file's contents, or any docs, notes or reviews about the app. That includes anything left in your copy. A person can't, and an answer found there is worthless here.

If something can't be found after about **three honest tries** (looking around, tapping likely icons, long-pressing, swiping), record it as **not found**, with what you tried, and move on. That's a result, not a failure.

**Stay in character when judging.** React as this person would: "I expected X because in Toggl Track …". Your knowledge of Toggl Track comes from your training and may be out of date; say so when you're unsure whether it has a feature.

## Your setup
It's yours alone. Another tester is running at the same time on their own copy.
- **Project copy:** `<scratchpad>/switcher-study-2026-11-24-goals/Amara/project`
- **Simulator** (iPhone 17 Pro, iOS 26.3): `4597DA1A-60F5-464E-A2E9-0F58632EF30A`
- **Derived data:** `<scratchpad>/switcher-study-2026-11-24-goals/Amara/derived`. Your first run builds, which takes a few minutes.
- **Evidence folder:** `<scratchpad>/switcher-study-2026-11-24-goals/Amara/shots`
- **Your test file.** Drive the app with XCUITest in `<scratchpad>/switcher-study-2026-11-24-goals/Amara/project/TasquelUITests/SwitcherTests.swift`. It already has:
  - `snap(_:)`, which saves a screenshot and the hierarchy as `<name>.png` and `<name>.txt`;
  - `allowSystemAlert()`, for permission alerts;
  - `typeLines(_:into:)`, for typing several lines one at a time;
  - a first-launch test.

  Add tests as you go (`test01_…`, `test02_…`). Each run continues with the same saved data, so you can explore step by step: run, look, decide, write the next test. Name screenshots by goal and step (`02c-phrase-3-added`) so your report can cite them.

  **Batch your steps.** Every run rebuilds, installs and relaunches the app, which takes minutes on a busy Mac. Testers in earlier studies made 35–45 runs each, and that was most of their time. Put a whole goal, or several of its steps, in one test, with a `snap` at each step (several phrases per run, with a snap after each). Keep one-step runs for when you can't tell what's on screen.
- **Launch arguments,** already set: your own saved data, kept between runs (`-isolatedDataID switcher-amara-goals3`); the app's clock set to day one (`-demoToday 2026-12-01`); and a few stand-ins so nothing reaches the real world (`-smartAddRules`, `-fakeCalendar`, `-fakeLinkNames`, `-demoRollUp`). The simulator has no Apple Intelligence, so anything the app does with it runs a simpler stand-in here: it may understand less than on a real phone, and takes about 2 seconds.
- **Today:** **Tuesday, December 1, 2026**, as far as the app knows (its clock is set; the week starts on Monday). Your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to Tuesday. Your data stays the same across days, as on a real phone. Going back to an earlier day after a later one isn't something a real phone does; avoid it.

**Run one test:**

```
cd <scratchpad>/switcher-study-2026-11-24-goals/Amara/project
TEST_RUNNER_SHOT_DIR=<scratchpad>/switcher-study-2026-11-24-goals/Amara/shots caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=4597DA1A-60F5-464E-A2E9-0F58632EF30A' -derivedDataPath <scratchpad>/switcher-study-2026-11-24-goals/Amara/derived \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing:TasquelUITests/SwitcherTests/<testName> > <scratchpad>/switcher-study-2026-11-24-goals/Amara/shots/run.log 2>&1
grep -E "error:|Test Case" <scratchpad>/switcher-study-2026-11-24-goals/Amara/shots/run.log
```

Give the Bash tool a long timeout (up to 600000 ms). When the test file hasn't changed, `test-without-building` saves time.

**Look at a screenshot** by shrinking it first (`sips -Z 800 <png> --out <small.png>`), then reading the small file.

**Read `~/.claude/skills/applereview/references/simulator-tips.md` before your first run.** It's generic simulator advice, not about this app, so it's allowed. It explains the traps that look like app bugs but aren't (taps landing while a card is still opening, notes that fade on a busy Mac).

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
  - Don't type or paste web links (`https://…`, `www.…`) into the app.
- No network use of your own.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before the app starts, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.

## Your goals (in your words)
Before goal 1, spend your first minute just looking. Write down what you think Tasquel is, and how it compares with Toggl Track, before trying anything. Then work through the goals in order, carrying your data from one to the next.
1. Set up for your client work, in one place or several (your call; say why).
2. Add each of these in your own words: "Northwind 15 hours a week", "Lumen 10 hours a week", "Admin no more than 4 hours this week", "Deep work 3 hours a day on weekdays", "Portfolio update 6 hours by Dec 18". For each, record exactly what the app made of it: the numbers, what one tap adds, whether it counts each day or the week, and what it does with "no more than".
3. Today (Tuesday): Northwind 2h 45m, Lumen 1h 30m, admin 50 minutes, deep work 2h 15m. Make every number match.
4. You'd normally start and stop a timer. Look for one.
5. Wednesday (`2026-12-02`) and Thursday (`2026-12-03`): Northwind 4 hours each day, Lumen 2h 30m on Thursday, admin 1h 40m over the two days, deep work 3 hours on Wednesday and 1 hour on Thursday, and 1h 30m on the portfolio.
6. Friday (`2026-12-04`), 5 PM, like your Toggl weekly report: hours per client this week, and the total; are you over on admin; how far along is the portfolio?
7. Lumen asks for 12 hours next week only. Set that up without changing this week, and so the week after goes back to 10.
8. Mistake: an hour you logged to Lumen was really Northwind. Move it.
9. Monday (`2026-12-07`): what happened to each goal, and to the portfolio? Say what you expected first. Then look at last week.
10. Speed: count the taps to log a 1h 15m session, compared with Toggl.

Finally, look at what you've built as you'd see it at the end of your first day. Would you keep using Tasquel next week?

## Report
Your final message is the report. Don't write it to a file (the harness doesn't allow it); it's saved for the app's developer.
1. **First impressions** (the first minute): what you thought Tasquel was, and what felt familiar or foreign coming from Toggl Track.
2. **Per goal:** done easily / done with trouble / needed Help / not found / not possible in Tasquel. Give:
   - the steps and the tries;
   - what on screen led you there, and what misled you. Quote labels, placeholders and hints exactly;
   - the evidence file names.
3. **Translation table:** each Toggl Track concept you use (rows), and what you found in Tasquel for it, or "missing".
4. **What you'd miss from Toggl Track,** ranked. Mark each one:
   - *dealbreaker:* you'd go back;
   - *annoying;*
   - *nice to have.*
5. **What Tasquel gives you that Toggl Track doesn't,** ranked by how much you'd value it. Be honest: if it's little, say so.
6. **Ideas for the next update:** changes or features that would win you over. Tie each one to an item in 4 or a moment in 2. Design suggestions only.
7. **Anything that looked broken or wrong,** with evidence. Say how sure you are that it's the app and not your test code (a wrong label, a tap on an oversized frame, typing too fast).
8. **Verdict:** would you switch? Would you still be using it after a week? What would send you back?
9. **Your test file's path.**

Aim to finish within about 60 minutes. Honesty is the point: where a person like you gets stuck or loses interest matters more than a clean run.
