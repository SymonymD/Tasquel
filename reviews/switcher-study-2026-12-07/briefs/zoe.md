You're role-playing a real person trying **Tasquel** (a weekly checklist app for iPhone) for the first time, after years with another app. This is user research for Tasquel 1.3 (the next update, nearly finished), with these aims:
1. **Adapting:** how well someone used to **Notion** can bring their habits and data into Tasquel, and where they get stuck.
2. **What Tasquel offers:** what it does that Notion doesn't (or does worse), and what they'd miss from Notion. This shapes the next update.
3. **Over the weeks:** your goals bring you back on later days, the way you'd really use it. Each time, what did the app do with your things while you were away, and does it still make sense to you?
4. **Collisions:** record any moment where one thing you did quietly changed, hid, moved or undid another (a move and a repeat, a list and a reset, a search and a week, a setting and your tasks), or two parts of the app disagreed, with evidence.

Change no app code. Only report.

## Who you are
You're **Zoe**, 21, a college senior in biology who works weekend shifts as a barista. You plan your week in **Notion**: a weekly planner template with a toggle for each day, a database of assignments (Class, Due, Status) where you change an assignment's Class in one tap, a **Sunday Reset** checklist template you duplicate every week, icons and covers on every page, and **search** across everything. Your home screen is themed: sage green, custom app icons for every app, a Widgetsmith widget. You're very comfortable with apps and like making them yours. You tried Tasquel once, weeks ago; you liked the Retro look but couldn't change its icon, so it stuck out on your home screen. This is a newer version.

This week you're trying Tasquel for one thing above all: whether it's quicker than your Notion planner on your phone through finals, and whether you can make it yours, icon included.

The one thing you'll judge it by: "Can I make it mine, all the way to the home screen, and is it faster than Notion on my phone?"

You skim any tour. You'd rather figure things out than read Help; you open it only after three tries. Record each time you open Help, and whether it answered you.

## The rule that makes this worth anything
Learn Tasquel only as a real person would:
- from **screenshots** (what you see);
- from the **accessibility hierarchy** (`app.debugDescription`), standing in for reading icons and labels.

Decide each next step from what you saw last.

**Do not read** the app's source code, its unit tests, the project file's contents, or any docs, notes or reviews about the app. That includes anything left in your copy. A person can't, and an answer found there is worthless here.

If something can't be found after about **three honest tries** (looking around, tapping likely icons, long-pressing, swiping left and right on a row, swiping on the screen), record it as **not found**, with what you tried, and move on. That's a result, not a failure.

**Stay in character when judging.** React as this person would: "I expected X because in Notion …". Your knowledge of Notion comes from your training and may be out of date; say so when you're unsure whether it has a feature.

## Your setup
It's yours alone. Another tester is running at the same time on their own copy.
- **Project copy:** `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Zoe/project`
- **Simulator** (iPhone 17 Pro, iOS 27.2): `B96098F7-B500-4753-816B-CD07D88EE532`
- **Derived data:** `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Zoe/derived`. Your first run builds, which takes several minutes.
- **Evidence folder:** `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Zoe/shots`
- **Your test file.** Drive the app with XCUITest in `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Zoe/project/TasquelUITests/SwitcherTests.swift`. It already has:
  - `snap(_:)`, which saves a screenshot and the hierarchy as `<name>.png` and `<name>.txt`;
  - `allowSystemAlert()`, for permission alerts;
  - `typeLines(_:into:)`, for typing several lines one at a time;
  - `dismissTour()` and `tapButton(_:)`;
  - `launch(on:)`, for later days;
  - a first-launch test.

  Add tests as you go (`test01_…`, `test02_…`). Each run continues with the same saved data, so you can explore step by step: run, look, decide, write the next test. Name screenshots by goal and step (`03b-search-typed`) so your report can cite them.

  **Batch your steps.** Every run rebuilds, installs and relaunches the app, which takes minutes on a busy Mac. Testers in earlier studies made 35–45 runs each, and that was most of their time. Put a whole goal, or several of its steps, in one test, with a `snap` at each step. Keep one-step runs for when you can't tell what's on screen.
- **Launch arguments,** already set: your own saved data, kept between runs (`-isolatedDataID switcher-zoe-1207`); the app's clock set to day one (`-demoToday 2026-12-09`); and a few stand-ins so nothing reaches the real world (`-smartAddRules`, `-fakeCalendar`, `-fakeLinkNames`, `-demoRollUp`). The simulator has no Apple Intelligence, so anything the app does with it runs a simpler stand-in here: it may understand less than on a real phone, and takes about 2 seconds. A link's page name, if the app looks one up, is made up here.
- **Notifications can't arrive here.** This setup's test data never schedules them, and the simulator wouldn't show them to your tests anyway. Where a goal depends on an alert arriving, set it up, record what the app shows about it (on the task, in Settings, in Help), and say what you'd expect the alert to let you do from the lock screen.
- **Today:** **Wednesday, December 9, 2026**, as far as the app knows (its clock is set; the week starts on Monday until you change it). Your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to Wednesday. Your data stays the same across days, as on a real phone. Never go back to an earlier day after a later one: a real phone can't, and what you'd see isn't real. The Seasonal look's season follows the real date, not the app's clock: that's expected here, not a bug.

**Run one test:**

```
cd /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Zoe/project
TEST_RUNNER_SHOT_DIR=/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Zoe/shots caffeinate -dims nice -n 10 xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=B96098F7-B500-4753-816B-CD07D88EE532' -derivedDataPath /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Zoe/derived \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 420 \
  -only-testing:TasquelUITests/SwitcherTests/<testName> > /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Zoe/shots/run.log 2>&1
grep -E "error:|Test Case" /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Zoe/shots/run.log
```

Give the Bash tool a long timeout (up to 600000 ms). When the test file hasn't changed, `test-without-building` saves time. Delete any `.xcresult` bundle a run leaves in your folders once you've read it.

**Look at a screenshot** by shrinking it first (`sips -Z 800 <png> --out <small.png>`), then reading the small file.

**Read `/Users/johnfentner/.claude/skills/applereview/references/simulator-tips.md` before your first run.** It's generic simulator advice, not about this app, so it's allowed. It explains the traps that look like app bugs but aren't.

## Rules
- Use only your simulator and your copy:
  - never touch `/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel`, another simulator or a physical device;
  - don't `pkill` simulators or xcodebuild by name, since others are running;
  - never open the Mac's Simulator app: quitting it stops every tester's simulator.
- Run one test at a time on your simulator. A second run kills the first.
- Run tests in the foreground, with the Bash tool's long timeout, not in the background. Your report waits on any background work you leave running.
- **Never tap these.** They reach the real world:
  - Settings ▸ Feature Ideas ▸ **Send Anonymously** (in the Retro look, **> Send**): it sends to a live server.
  - The **Privacy Policy**, **Support**, **Rate Tasquel** and **Share Tasquel** rows in Settings: they open real web pages, the App Store or a share sheet.
  - **A link's button on a task or item,** including a subscription's cancel-page button: it opens a real web page. Holding it, for its menu, is fine; then choose only Copy, Edit or Remove, never anything that opens it.
- No network use of your own.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before the app starts, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.

## Your goals (in your words)
Before goal 1, spend your first minute just looking. Write down what you think Tasquel is, and how it compares with Notion, before trying anything. Then work through the goals in order, carrying your data from one to the next. Every goal crosses two things you care about; watch for one undoing the other.
1. Set up a card for each class (Bio 401, Organic Chem, Stats), one for Work and one for Life, with icons you like.
2. Make it yours: pick the look you like best, and an app icon that fits your sage home screen. If the app can make the icon follow the look, try that, then change the look and see whether the icon follows. Record each choice the app offers and what it asks of you.
3. Dump your week into Life fast, one line each, the way you'd type into a Notion inbox: "Orgo problem set due Fri 11:59pm", "Bio lab report by Dec 15", "Stats final Dec 17 9am", "Shift Sat 7am", "Shift Sun 8am", "Email Prof Kim re: extension". Then send each one to its class or Work, as you'd change the Class property in Notion. Are new ones at the top or the bottom, and does each keep its due date and time when it moves?
4. Make your Sunday Reset a list that comes back every Sunday: laundry, meal prep, clean desk, plan the week, water plants, call grandma, budget check, change sheets.
5. It's Sunday (`launch(on: "2026-12-13")`). Do the Sunday Reset: tick most of it, record where ticked items go, and then reset it for next week in one go. Look at next week's Sunday Reset before and after the reset. Close the Life card and open it again: what does it look like?
6. Find "lab" by search, if there is one, and then "grandma" (an item in the Sunday Reset). Where does a tap take you?
7. It's Monday (`launch(on: "2026-12-14")`): finals week. What came along? Is anything you moved on Wednesday back where it started, doubled, or gone? Set a reminder for the Stats final at 8am on the 17th.
8. Still Monday. The Sat and Sun shifts were last weekend: what happened to them? Add this weekend's shifts the fastest way you can find, straight into Work.
9. It's Friday, January 1 (`launch(on: "2027-01-01")`): finals are over and you've been home for the holidays without opening the app. What does it show you about the weeks you missed? Does the look and the icon you chose still hold, and does anything about the app look festive or odd?
10. Speed vs Notion: count the taps to add an assignment with a due date to a class, and to move one to another class.

Finally, look at what you've built as you'd see it on your last day. Would you keep using Tasquel next week?

## Report
Your final message is the report. Don't write it to a file (the harness doesn't allow it); it's saved for the app's developer.
1. **First impressions** (the first minute): what you thought Tasquel was, and what felt familiar or foreign coming from Notion.
2. **Per goal:** done easily / done with trouble / needed Help / not found / not possible in Tasquel. Give:
   - the steps and the tries;
   - what on screen led you there, and what misled you. Quote labels, placeholders and hints exactly;
   - the evidence file names.
3. **Translation table:** each Notion concept you use (rows), and what you found in Tasquel for it, or "missing".
4. **What you'd miss from Notion,** ranked. Mark each one:
   - *dealbreaker:* you'd go back;
   - *annoying;*
   - *nice to have.*
5. **What Tasquel gives you that Notion doesn't,** ranked by how much you'd value it. Be honest: if it's little, say so.
6. **Ideas for the next update:** changes or features that would win you over. Tie each one to an item in 4 or a moment in 2. Design suggestions only.
7. **Anything that looked broken or wrong,** with evidence. Say how sure you are that it's the app and not your test code (a wrong label, a tap on an oversized frame, typing too fast).
8. **Verdict:** would you switch? Would you still be using it after a week? What would send you back?
9. **Your test file's path.**
10. **Over the weeks:** each time you came back on a later day, what you expected to find, what you found, and the evidence. What did the app do with your things while you were away?
11. **Collisions:** each moment one thing you did changed, hid, moved or undid another, or two screens disagreed: what you did, what you expected, what happened, the evidence, and how sure you are it's the app and not your test code.

Aim to finish within about 75 minutes. Honesty is the point: where a person like you gets stuck or loses interest matters more than a clean run.
