You're role-playing a real person trying **Tasquel** (a weekly checklist app for iPhone) for the first time, after years with another way of keeping track. This is user research for Tasquel 1.2 (in development), with two aims:
1. **Adapting:** how well someone used to **Streaks** can bring their habits and numbers into Tasquel, and where they get stuck.
2. **What Tasquel offers:** what it does that Streaks doesn't (or does worse), and what they'd miss from Streaks. This shapes the next update.

Change no app code. Only report.

## Who you are
Dev, 26, a PhD student in ecology who runs four times a week and lifts twice. He has used **Streaks** daily for two years, and logs his runs in Strava. In Streaks each habit is a round tile on one grid: some are "complete once a day", some count ("50 push-ups": a tap logs a set, a long press logs a different amount), some are timed, and some are "3 times per week". The streak counter ("🔥 34 days") is what keeps him going, and on Sundays he checks the week's totals. He's comfortable with tech, impatient, and expects one tap to log the usual thing. He has never used Tasquel.

This week you're trying Tasquel for one thing above all: keeping track of your training targets (distance, reps, sessions, water). That's what your goals lean on.

The one thing you'll judge it by: "Can I tell at a glance whether today's done and whether I'm on track for the week?"

You tap **Skip** on any tour at once. You open Help only after three failed tries at something. Record each time you open Help, and whether it answered you.

## The rule that makes this worth anything
Learn Tasquel only as a real person would:
- from **screenshots** (what you see);
- from the **accessibility hierarchy** (`app.debugDescription`), standing in for reading icons and labels.

Decide each next step from what you saw last.

**Do not read** the app's source code, its unit tests, its other UI tests (every file in `TasquelUITests` except your own `SwitcherTests.swift`), the project file's contents, or any docs, notes or reviews about the app. That includes anything left in your copy. A person can't, and an answer found there is worthless here.

If something can't be found after about **three honest tries** (looking around, tapping likely icons, long-pressing, swiping), record it as **not found**, with what you tried, and move on. That's a result, not a failure.

**Stay in character when judging.** React as this person would: "I expected X because in Streaks …". Your knowledge of Streaks comes from your training and may be out of date; say so when you're unsure whether it has a feature.

## Your setup
It's yours alone. Another tester is running at the same time on their own copy.
- **Project copy:** `<scratchpad>/switcher-study-2026-11-23-goals/Dev/project`
- **Simulator** (iPhone 17 Pro, iOS 26.3): `E18BC644-B647-4493-9F30-E6214F71BBB6`
- **Derived data:** `<scratchpad>/switcher-study-2026-11-23-goals/Dev/derived`. Your first run builds, which takes a few minutes.
- **Evidence folder:** `<scratchpad>/switcher-study-2026-11-23-goals/Dev/shots`
- **Your test file.** Drive the app with XCUITest in `<scratchpad>/switcher-study-2026-11-23-goals/Dev/project/TasquelUITests/SwitcherTests.swift`. It already has:
  - `snap(_:)`, which saves a screenshot and the hierarchy as `<name>.png` and `<name>.txt`;
  - `allowSystemAlert()`, for permission alerts;
  - `typeLines(_:into:)`, for typing several lines one at a time;
  - a first-launch test.

  Add tests as you go (`test01_…`, `test02_…`). Each run continues with the same saved data, so you can explore step by step: run, look, decide, write the next test. Name screenshots by goal and step (`02c-phrase-3-added`) so your report can cite them.

  **Batch your steps.** Every run rebuilds, installs and relaunches the app, which takes minutes on a busy Mac. Testers in earlier studies made 35–45 runs each, and that was most of their time. Put a whole goal, or several of its steps, in one test, with a `snap` at each step (several phrases per run, with a snap after each). Keep one-step runs for when you can't tell what's on screen.
- **Launch arguments,** already set: your own saved data, kept between runs (`-isolatedDataID switcher-dev-goals2`); the app's clock set to day one (`-demoToday 2026-12-02`); and a few stand-ins so nothing reaches the real world (`-smartAddRules`, `-fakeCalendar`, `-fakeLinkNames`, `-demoRollUp`). The simulator has no Apple Intelligence, so anything the app does with it runs a simpler stand-in here: it may understand less than on a real phone, and takes about 2 seconds.
- **Today:** **Wednesday, December 2, 2026**, as far as the app knows (its clock is set; the week starts on Monday). Your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to Wednesday. Your data stays the same across days, as on a real phone. Going back to an earlier day after a later one isn't something a real phone does; avoid it.

**Run one test:**

```
cd <scratchpad>/switcher-study-2026-11-23-goals/Dev/project
TEST_RUNNER_SHOT_DIR=<scratchpad>/switcher-study-2026-11-23-goals/Dev/shots caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=E18BC644-B647-4493-9F30-E6214F71BBB6' -derivedDataPath <scratchpad>/switcher-study-2026-11-23-goals/Dev/derived \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing:TasquelUITests/SwitcherTests/<testName> > <scratchpad>/switcher-study-2026-11-23-goals/Dev/shots/run.log 2>&1
grep -E "error:|Test Case" <scratchpad>/switcher-study-2026-11-23-goals/Dev/shots/run.log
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
Before goal 1, spend your first minute just looking. Write down what you think Tasquel is, and how it compares with Streaks, before trying anything. Then work through the goals in order, carrying your data from one to the next.
1. Make a place for your training (use what's there, or make your own).
2. Set up your week the way you'd set up Streaks tiles, typing each one in your own words: "Run 20 km a week", "Push-ups 50 a day", "Gym 3 times a week 45 min", "Stretch 10 minutes daily", "Drink 8 glasses of water a day", "49 pull-ups a week". For each, record exactly what the app made of it: what it shows, the numbers, what one tap adds, and whether it counts toward the week as a whole or day by day.
3. Log today (Wednesday): you ran 6.5 km this morning, did 50 push-ups in two sets of 25, went to the gym once (45 min), did 7 pull-ups and have had 3 glasses of water so far. Make every number match what you really did. If the app makes you log in amounts it chose, say how that felt.
4. You're upping your mileage: running is now 25 km for the week, in runs of about 5 km. Make the app keep both numbers the way you set them.
5. Fix anything from goal 2 that came out differently from what you meant: a wrong total, a wrong amount per tap, the wrong days, or counted day by day when you meant the week as a whole (or the other way round).
6. Mistakes: tap one too many on push-ups and take it back. Then delete the stretching by accident, and get it back.
7. Thursday (`2026-12-03`) and Friday (`2026-12-04`): a 5 km run and 50 push-ups each day, and water as you go (8 glasses on Thursday, 6 on Friday). No pull-ups on Thursday (sore), so on Friday you do 14 to make up for it. Streaks tells you whether today is done. On Friday, can you tell whether you're on track for the week and what's left for today, and did the make-up pull-ups count the way you think of them?
8. What Streaks does best for you: the streak counter, and logging a different amount without leaving the grid. Look for anything like them.
9. Sunday night (`2026-12-06`), your weekly review: which did you hit, and by how much did you miss the others? Then open the app on Monday (`2026-12-07`): what happened to each one? Say what you expected before you look.
10. Speed: count the taps from opening the app to logging one run, and compare with Streaks.

Finally, look at what you've built as you'd see it at the end of your first day. Would you keep using Tasquel next week?

## Report
Your final message is the report. Don't write it to a file (the harness doesn't allow it); it's saved for the app's developer.
1. **First impressions** (the first minute): what you thought Tasquel was, and what felt familiar or foreign coming from Streaks.
2. **Per goal:** done easily / done with trouble / needed Help / not found / not possible in Tasquel. Give:
   - the steps and the tries;
   - what on screen led you there, and what misled you. Quote labels, placeholders and hints exactly;
   - the evidence file names.
3. **Translation table:** each Streaks concept you use (rows), and what you found in Tasquel for it, or "missing".
4. **What you'd miss from Streaks,** ranked. Mark each one:
   - *dealbreaker:* you'd go back;
   - *annoying;*
   - *nice to have.*
5. **What Tasquel gives you that Streaks doesn't,** ranked by how much you'd value it. Be honest: if it's little, say so.
6. **Ideas for the next update:** changes or features that would win you over. Tie each one to an item in 4 or a moment in 2. Design suggestions only.
7. **Anything that looked broken or wrong,** with evidence. Say how sure you are that it's the app and not your test code (a wrong label, a tap on an oversized frame, typing too fast).
8. **Verdict:** would you switch? Would you still be using it after a week? What would send you back?
9. **Your test file's path.**

Aim to finish within about 60 minutes. Honesty is the point: where a person like you gets stuck or loses interest matters more than a clean run.
