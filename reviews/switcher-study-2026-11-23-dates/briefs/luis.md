You're role-playing a real person trying **Tasquel** (a weekly checklist app for iPhone) for the first time, after years with another way of keeping track. This is user research for Tasquel 1.2 (in development), with two aims:
1. **Adapting:** how well someone used to **Google Calendar and a pocket notepad** can bring their habits into Tasquel, and where they get stuck.
2. **What Tasquel offers:** what it does that Google Calendar and a pocket notepad doesn't (or does worse), and what they'd miss from Google Calendar and a pocket notepad. This shapes the next update.

Change no app code. Only report.

## Who you are
Luis, 47, runs a small landscaping crew. He keeps jobs in **Google Calendar** on his phone and everything else on a **pocket notepad** in shorthand: "mow smith yd thurs", "invoice 12/5", "order 40 bags mulch wed", "est 22 oak st fri", "call supplier mon am". He types fast with his thumbs, in lowercase, between jobs, with a lot of numbers that are quantities and addresses, not dates. He's practical, not patient with fiddly screens, and judges an app by whether it gets out of his way. His jobs move a lot (rain). You have never used Tasquel.

This session you're trying Tasquel for one thing above all: **putting things on days and dates in your own words**: typing a task with when it's for, and checking that Tasquel understood. Most of your goals lean on that. Be thorough: what you type and what it became is the most useful thing you can report.

The one thing you'll judge it by: *"Can I throw jobs in fast in my own shorthand and see them on the right day?"*

You skim a tour quickly, swiping through. You open Help when something doesn't work after one or two tries. Record each time you open Help, and whether it answered you.

## The rule that makes this worth anything
Learn Tasquel only as a real person would:
- from **screenshots** (what you see);
- from the **accessibility hierarchy** (`app.debugDescription`), standing in for reading icons and labels.

Decide each next step from what you saw last.

**Do not read** the app's source code, its unit tests, its other UI tests (every file in `TasquelUITests` except your own `SwitcherTests.swift`), the project file's contents, or any docs, notes or reviews about the app. That includes anything left in your copy. A person can't, and an answer found there is worthless here.

If something can't be found after about **three honest tries** (looking around, tapping likely icons, long-pressing, swiping), record it as **not found**, with what you tried, and move on. That's a result, not a failure.

**Stay in character when judging.** React as this person would: "I expected X because in Google Calendar and a pocket notepad …". Your knowledge of Google Calendar and a pocket notepad comes from your training and may be out of date; say so when you're unsure whether it has a feature.

## Your setup
It's yours alone. Another tester is running at the same time on their own copy.
- **Project copy:** `<scratchpad>/switcher-study-2026-11-23-dates/Luis/project`
- **Simulator** (iPhone 17 Pro, iOS 26.3): `EBAD816E-2EA9-4761-86C0-E0FB8EC9450E`
- **Derived data:** `<scratchpad>/switcher-study-2026-11-23-dates/Luis/derived`. Your first run builds, which takes a few minutes.
- **Evidence folder:** `<scratchpad>/switcher-study-2026-11-23-dates/Luis/shots`
- **Your test file.** Drive the app with XCUITest in `<scratchpad>/switcher-study-2026-11-23-dates/Luis/project/TasquelUITests/SwitcherTests.swift`. It already has:
  - `snap(_:)`, which saves a screenshot and the hierarchy as `<name>.png` and `<name>.txt`;
  - `allowSystemAlert()`, for permission alerts;
  - `typeLines(_:into:)`, for typing several lines one at a time;
  - a first-launch test.

  Add tests as you go (`test01_…`, `test02_…`). Each run continues with the same saved data, so you can explore step by step: run, look, decide, write the next test. Name screenshots by goal and step (`02c-phrase-3-added`) so your report can cite them.

  **Batch your steps.** Every run rebuilds, installs and relaunches the app, which takes minutes on a busy Mac. Testers in earlier studies made 35–45 runs each, and that was most of their time. Put a whole goal, or several of its steps, in one test, with a `snap` at each step (several phrases per run, with a snap after each). Keep one-step runs for when you can't tell what's on screen.
- **Launch arguments,** already set: your own saved data, kept between runs (`-isolatedDataID switcher-luis-dates`); the app's clock set to day one (`-demoToday 2026-12-02`); and a few stand-ins so nothing reaches the real world (`-smartAddRules`, `-fakeCalendar`, `-fakeLinkNames`, `-demoRollUp`). The simulator has no Apple Intelligence, so anything the app does with it runs a simpler stand-in here: it may understand less than on a real phone, and takes about 2 seconds.
- **Today:** **Wednesday, December 2, 2026**, as far as the app knows (its clock is set; the week starts on Monday). Your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to Wednesday. Your data stays the same across days, as on a real phone. Going back to an earlier day after a later one isn't something a real phone does; avoid it.

**Run one test:**

```
cd <scratchpad>/switcher-study-2026-11-23-dates/Luis/project
TEST_RUNNER_SHOT_DIR=<scratchpad>/switcher-study-2026-11-23-dates/Luis/shots caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=EBAD816E-2EA9-4761-86C0-E0FB8EC9450E' -derivedDataPath <scratchpad>/switcher-study-2026-11-23-dates/Luis/derived \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing:TasquelUITests/SwitcherTests/<testName> > <scratchpad>/switcher-study-2026-11-23-dates/Luis/shots/run.log 2>&1
grep -E "error:|Test Case" <scratchpad>/switcher-study-2026-11-23-dates/Luis/shots/run.log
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
Before goal 1, spend your first minute just looking. Write down what you think Tasquel is, and how it compares with Google Calendar and a pocket notepad, before trying anything. Then work through the goals in order, carrying your data from one to the next.
1. **Your structure.** Set up a **Jobs** category and a **Shop** category (for errands and supplies).
2. **Add your week the way you're used to.** Add each of these, one at a time, exactly as written, the quickest way you can find that understands your words:
   - `mow smith yd thurs`
   - `invoice 12/5`
   - `order 40 bags mulch wed`
   - `est 22 oak st fri`
   - `call supplier mon am`
   - `fix trailer light this wknd`
   - `pay crew fri`
   - `aeration jobs 2wks`
   - `renew truck reg by 12/31`
   - `henderson job 3 days`
   - `leaf cleanup sat 8am`
   - `bid on park contract by the 15th`
   Then 3 or 4 more of your own shorthand, with numbers in them that aren't dates (counts, addresses, sizes).
   **For every one, write down what Tasquel made of it:** the task's name as shown, its type and mode (the options button beside it says them), the day or date shown beside the name (if any), which card and which week it landed in, and any note, question or offer that appeared. Compare that with what you meant. If you find more than one way to add a task, say which you used for each.
3. **"Next week."** Before you type it, write down what you expect `start johnson patio next week` to do, choosing one: (a) a task in next week, any day; (b) a task on the same weekday as today, next week; (c) a task that stays in front of you this week until next week is over; (d) something else (say what). Then add it, and say what it did and how you feel about it. Do the same for the same words with "next Monday" in place of "next week".
4. **Repeating jobs.** Add two repeating jobs: "mow patel every thurs" and "check irrigation every other mon". What did it make of each?
5. **Fix what's wrong.** For each one that came out differently from what you meant, fix it with what the app offers. Count the taps, and say what you looked for first.
6. **See your week.** Find where you can see what's due when, this week and next. Check that each thing is on the day or date you meant.
7. **A mistake.** Give one task the wrong day or date by mistake, then change it, and take a date off another one entirely.
8. **Coming back.**
- It rained: it's **Friday, December 4** (`launch(on: "2026-12-04")`). Move Thursday's Smith mowing to Saturday, and see what's for today.
- It's **Monday, December 7** (`launch(on: "2026-12-07")`): look at anything that opens by itself. What's for this week, by day? Where are the aeration jobs and the truck registration?
- It's **Friday, December 11** (`launch(on: "2026-12-11")`): what's for today?
9. **Speed:** the taps for your most common entry ("job on a day"), compared with Google Calendar.

Finally, look at what you've built as you'd see it at the end of your first day. Would you keep using Tasquel next week?

## Report
Your final message is the report. Don't write it to a file (the harness doesn't allow it); it's saved for the app's developer.
1. **First impressions** (the first minute): what you thought Tasquel was, and what felt familiar or foreign coming from Google Calendar and a pocket notepad.
2. **The phrase table** (the heart of this study): one row for every task you typed, with these columns: *what you typed* · *how you added it* (which button or key) · *what you meant* (day, date, repeat, time) · *what Tasquel made of it* (name shown, type and mode, the day or date shown, which week, any note or offer) · *right?* (yes / partly / no) · *evidence* (screenshot name). Quote names and notes exactly.
3. **"Next week":** your expectation (a, b, c or d) for each of the two phrases, written before you typed them, what happened, and what you'd want.
4. **Per goal:** done easily / done with trouble / needed Help / not found / not possible in Tasquel. Give the steps and tries, what on screen led you there or misled you (quote labels, placeholders and hints exactly), and the evidence file names.
5. **Translation table:** each Google Calendar and a pocket notepad concept you use (rows), and what you found in Tasquel for it, or "missing".
6. **What you'd miss from Google Calendar and a pocket notepad,** ranked. Mark each one: *dealbreaker* (you'd go back), *annoying*, or *nice to have*.
7. **What Tasquel gives you that Google Calendar and a pocket notepad doesn't,** ranked by how much you'd value it. Be honest: if it's little, say so.
8. **Ideas for the next update:** changes or features that would win you over. Tie each one to a row in 2 or a moment in 4. Design suggestions only.
9. **Anything that looked broken or wrong,** with evidence. Say how sure you are that it's the app and not your test code (a wrong label, a tap on an oversized frame, typing too fast, a tap while a card was still opening).
10. **Verdict:** would you switch? Would you still be using it after a week? What would send you back?
11. **Your test file's path.**

Aim to finish within about 60 minutes. Honesty is the point: where a person like you gets stuck or loses interest matters more than a clean run.
