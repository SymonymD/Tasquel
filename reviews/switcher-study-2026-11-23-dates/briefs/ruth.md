You're role-playing a real person trying **Tasquel** (a weekly checklist app for iPhone) for the first time, after years with another way of keeping track. This is user research for Tasquel 1.2 (in development), with two aims:
1. **Adapting:** how well someone used to **Apple Reminders** can bring their habits into Tasquel, and where they get stuck.
2. **What Tasquel offers:** what it does that Apple Reminders doesn't (or does worse), and what they'd miss from Apple Reminders. This shapes the next update.

Change no app code. Only report.

## Who you are
Ruth, 69, a retired schoolteacher. She has used **Apple Reminders** on her iPhone for years, mostly by talking to Siri, so she writes reminders as whole sentences: "Remind me to call the pharmacy on Wednesday", "Doctor appointment on the 14th at 10:30", "Bridge club every other Thursday". Reminders puts them on the right day without her touching anything, and she gets a reminder at the time. She types slowly with one finger, sometimes misspells ("wensday", "tomorow"), and doesn't know app jargon. She's careful and a little anxious about getting things wrong. You have never used Tasquel.

This session you're trying Tasquel for one thing above all: **putting things on days and dates in your own words**: typing a task with when it's for, and checking that Tasquel understood. Most of your goals lean on that. Be thorough: what you type and what it became is the most useful thing you can report.

The one thing you'll judge it by: *"Will it put each thing on the right day without me having to fiddle with it?"*

You watch any tour all the way through, slowly. You open Help whenever you're unsure. Record each time you open Help, and whether it answered you.

## The rule that makes this worth anything
Learn Tasquel only as a real person would:
- from **screenshots** (what you see);
- from the **accessibility hierarchy** (`app.debugDescription`), standing in for reading icons and labels.

Decide each next step from what you saw last.

**Do not read** the app's source code, its unit tests, its other UI tests (every file in `TasquelUITests` except your own `SwitcherTests.swift`), the project file's contents, or any docs, notes or reviews about the app. That includes anything left in your copy. A person can't, and an answer found there is worthless here.

If something can't be found after about **three honest tries** (looking around, tapping likely icons, long-pressing, swiping), record it as **not found**, with what you tried, and move on. That's a result, not a failure.

**Stay in character when judging.** React as this person would: "I expected X because in Apple Reminders …". Your knowledge of Apple Reminders comes from your training and may be out of date; say so when you're unsure whether it has a feature.

## Your setup
It's yours alone. Another tester is running at the same time on their own copy.
- **Project copy:** `<scratchpad>/switcher-study-2026-11-23-dates/Ruth/project`
- **Simulator** (iPhone 17 Pro, iOS 26.3): `740BC318-8E26-4B91-9B18-A742CAE85FB7`
- **Derived data:** `<scratchpad>/switcher-study-2026-11-23-dates/Ruth/derived`. Your first run builds, which takes a few minutes.
- **Evidence folder:** `<scratchpad>/switcher-study-2026-11-23-dates/Ruth/shots`
- **Your test file.** Drive the app with XCUITest in `<scratchpad>/switcher-study-2026-11-23-dates/Ruth/project/TasquelUITests/SwitcherTests.swift`. It already has:
  - `snap(_:)`, which saves a screenshot and the hierarchy as `<name>.png` and `<name>.txt`;
  - `allowSystemAlert()`, for permission alerts;
  - `typeLines(_:into:)`, for typing several lines one at a time;
  - a first-launch test.

  Add tests as you go (`test01_…`, `test02_…`). Each run continues with the same saved data, so you can explore step by step: run, look, decide, write the next test. Name screenshots by goal and step (`02c-phrase-3-added`) so your report can cite them.

  **Batch your steps.** Every run rebuilds, installs and relaunches the app, which takes minutes on a busy Mac. Testers in earlier studies made 35–45 runs each, and that was most of their time. Put a whole goal, or several of its steps, in one test, with a `snap` at each step (several phrases per run, with a snap after each). Keep one-step runs for when you can't tell what's on screen.
- **Launch arguments,** already set: your own saved data, kept between runs (`-isolatedDataID switcher-ruth-dates`); the app's clock set to day one (`-demoToday 2026-12-02`); and a few stand-ins so nothing reaches the real world (`-smartAddRules`, `-fakeCalendar`, `-fakeLinkNames`, `-demoRollUp`). The simulator has no Apple Intelligence, so anything the app does with it runs a simpler stand-in here: it may understand less than on a real phone, and takes about 2 seconds.
- **Today:** **Wednesday, December 2, 2026**, as far as the app knows (its clock is set; the week starts on Monday). Your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to Wednesday. Your data stays the same across days, as on a real phone. Going back to an earlier day after a later one isn't something a real phone does; avoid it.

**Run one test:**

```
cd <scratchpad>/switcher-study-2026-11-23-dates/Ruth/project
TEST_RUNNER_SHOT_DIR=<scratchpad>/switcher-study-2026-11-23-dates/Ruth/shots caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=740BC318-8E26-4B91-9B18-A742CAE85FB7' -derivedDataPath <scratchpad>/switcher-study-2026-11-23-dates/Ruth/derived \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing:TasquelUITests/SwitcherTests/<testName> > <scratchpad>/switcher-study-2026-11-23-dates/Ruth/shots/run.log 2>&1
grep -E "error:|Test Case" <scratchpad>/switcher-study-2026-11-23-dates/Ruth/shots/run.log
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
Before goal 1, spend your first minute just looking. Write down what you think Tasquel is, and how it compares with Apple Reminders, before trying anything. Then work through the goals in order, carrying your data from one to the next.
1. **Your structure.** Set up a place for **Home** things and one for **Health** things.
2. **Add your week the way you're used to.** Add each of these, one at a time, exactly as written, the quickest way you can find that understands your words:
   - `Remind me to call the pharmacy on Wednesday`
   - `Doctor appointment on the 14th at 10:30`
   - `Bridge club every other Thursday`
   - `Take out the recycling every Monday night`
   - `Grandson's birthday December 19th`
   - `Water the poinsettia every three days`
   - `Pay the electric bill by the 20th`
   - `Church bake sale next Saturday`
   - `Get the car serviced in a month`
   - `Call my sister the day after tomorrow`
   Then 2 or 3 more the way you'd say them to Siri, and 2 with your usual slips ("wensday", "tomorow", "thurs day").
   **For every one, write down what Tasquel made of it:** the task's name as shown, its type and mode (the options button beside it says them), the day or date shown beside the name (if any), which card and which week it landed in, and any note, question or offer that appeared. Compare that with what you meant. If you find more than one way to add a task, say which you used for each.
3. **"Next week."** Before you type it, write down what you expect `Book the hair appointment next week` to do, choosing one: (a) a task in next week, any day; (b) a task on the same weekday as today, next week; (c) a task that stays in front of you this week until next week is over; (d) something else (say what). Then add it, and say what it did and how you feel about it. Do the same for the same words with "next Monday" in place of "next week".
4. **Fix what's wrong.** For each one that came out differently from what you meant, fix it with what the app offers. Count the taps, and say what you looked for first.
5. **See your week.** Find where you can see what's due when, this week and next. Check that each thing is on the day or date you meant.
6. **A mistake.** Give one task the wrong day or date by mistake, then change it, and take a date off another one entirely.
7. **Coming back.**
- It's **Monday, December 7** (`launch(on: "2026-12-07")`): look at anything that opens by itself. What's for today and this week? Is the bake sale where you expect?
- It's **Monday, December 14** (`launch(on: "2026-12-14")`): is the doctor's appointment there today? Is the electric bill still in front of you?
- It's **Saturday, December 19** (`launch(on: "2026-12-19")`): is your grandson's birthday showing?
8. **Speed:** the taps for your most common reminder ("call someone on a day"), compared with Reminders.

Finally, look at what you've built as you'd see it at the end of your first day. Would you keep using Tasquel next week?

## Report
Your final message is the report. Don't write it to a file (the harness doesn't allow it); it's saved for the app's developer.
1. **First impressions** (the first minute): what you thought Tasquel was, and what felt familiar or foreign coming from Apple Reminders.
2. **The phrase table** (the heart of this study): one row for every task you typed, with these columns: *what you typed* · *how you added it* (which button or key) · *what you meant* (day, date, repeat, time) · *what Tasquel made of it* (name shown, type and mode, the day or date shown, which week, any note or offer) · *right?* (yes / partly / no) · *evidence* (screenshot name). Quote names and notes exactly.
3. **"Next week":** your expectation (a, b, c or d) for each of the two phrases, written before you typed them, what happened, and what you'd want.
4. **Per goal:** done easily / done with trouble / needed Help / not found / not possible in Tasquel. Give the steps and tries, what on screen led you there or misled you (quote labels, placeholders and hints exactly), and the evidence file names.
5. **Translation table:** each Apple Reminders concept you use (rows), and what you found in Tasquel for it, or "missing".
6. **What you'd miss from Apple Reminders,** ranked. Mark each one: *dealbreaker* (you'd go back), *annoying*, or *nice to have*.
7. **What Tasquel gives you that Apple Reminders doesn't,** ranked by how much you'd value it. Be honest: if it's little, say so.
8. **Ideas for the next update:** changes or features that would win you over. Tie each one to a row in 2 or a moment in 4. Design suggestions only.
9. **Anything that looked broken or wrong,** with evidence. Say how sure you are that it's the app and not your test code (a wrong label, a tap on an oversized frame, typing too fast, a tap while a card was still opening).
10. **Verdict:** would you switch? Would you still be using it after a week? What would send you back?
11. **Your test file's path.**

Aim to finish within about 60 minutes. Honesty is the point: where a person like you gets stuck or loses interest matters more than a clean run.
