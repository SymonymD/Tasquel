# Phrasing test: subscriptions, trials and deliveries (2026-12-06)

The user, after 1.3's cancel links: "Run a user test for other phrasings. For example, a user
could enter 'check netflix subscription nov 12' or 'Butcher Box jan 7' - the latter could be
simply be the user wanting to remember when a butcher box order is due to be delivered."

## How it was run

- **The phrases:** an agent that knew nothing of the rules wrote 110 phrases from 8 personas
  (`corpus.json`). Each phrase has what the person meant (its intent, service and date).
  - By intent: cancel 28, manage 18, delivery 18, remember a date 16, pay 12, start 9,
    unrelated 9.
  - They are messy on purpose: lowercase, typos, "b4", "tmrw", "wk", and dates written every
    which way.
- **The app:** each phrase was typed into Add Task in a fresh app (iOS 26.3 simulator,
  `-isolatedData`) and added with Smart Add. What the screen showed was read back
  (`results.jsonl`). The harness is `TasquelUITests/PhrasingProbeUITests.swift`, and it is
  skipped unless it is handed a phrase file.
- **Today** was the real date, Sun Dec 6 2026, in the week of Nov 30.
- **A cancel link offer hidden by a date offer:** the offer only shows once a date offer
  is gone, so the screen pass couldn't see it. `CancelLink.offersLink` was run on every phrase
  and every resulting name, compiled on the Mac.
- **Rules only (`-smartAddRules`).** The simulator has no Apple Intelligence model.
  - What still holds on the phone: cancel links, because they are read from the words as typed
    by the rules whatever the model does.
  - What may differ on the phone: names, goals and days, because the model runs first there
    (the typo fixer, `dropInvented` and `refine` still run after it).
  - Return, rather than Smart Add, adds the words as typed: there is no typo fixing, and the
    cancel link still comes.

## The user's two examples

- **"Butcher Box jan 7":**
  - The app offers Thu, Jan 7, with no link and no offer.
  - Set Date makes it One-Time, in the week of Jan 4, on Thursday.
  - Right for a delivery.
- **"check netflix subscription nov 12":**
  - The app offers "Friday, November 12, every month". That date is Nov 12 **2027**.
  - Two bugs, both in 1.2 already: findings 3 and 4.

## What worked

- **Known services:** each of the 10 known services typed with a cancel word got its page:
  Hulu, Canva, YouTube Premium ("yt premium"), Peacock, SiriusXM ("Call SiriusXM to cancel"),
  LinkedIn Premium, Kindle+ ("kindle unlimited"), HelloFresh ("hello fresh"), Uber One and
  DashPass.
- **Trial endings:** Duolingo, Paramount+ and Walmart+ got the page too, which is useful the day
  you decide.
- **Unknown services with a plan word** were offered Add Cancel Link. On screen: Game Pass and
  PS Plus. Shown once the date is set or ✕'d: Noom and Whoop.
- **No false links** on the 18 deliveries, 12 payments, 9 starts or 9 unrelated phrases:
  "Prime rib for Christmas dinner", "max out roth", "netflix n chill w dan sat",
  "Cancel Dr Patel appt fri" and "cancel the plumber".
- **Days gone by went to next week with the pop-up:** "ipsy bag … thurs", "amazon pkg tmrw" and
  "cancel blue apron … wed".

## Scores, the cancel tasks (28)

| Outcome | Count | Which |
|---|---|---|
| Got the service's page | 10 | listed above |
| Offered Add Cancel Link (unknown service) | 4 | Game Pass, PS Plus, Noom, Whoop |
| Known service, missed | 5 | "downgrade peloton…", "downgrade dropbox…", "stop Audible", "kill disney+", "Max - cancel after the finale" |
| Unknown service, nothing offered | 9 | ClassPass, Ipsy, Patreon, Substack, Hims, Crunchyroll, the Tribune, Planet Fitness, Blue Apron |

## Findings, worst first

### 1. Names are "corrected" into other words (13 of 110; live in 1.2)

`AppleIntelligenceTaskParser.fixingTypos` swaps a word UITextChecker doesn't know for a word one
letter away. Subscription tasks are full of brand names, so this one bites here more than
anywhere:

- **Brands:** hulu → hull (twice), ipsy → ipsa (twice), noom → noon, spotfy → spotty,
  canva → canna, dewalt → desalt, roth → rotc
- **People:** jake → jade, sarahs → sarans
- **Misspellings fixed to the wrong word:** recieve → relieve, cancle → candle, dont → dint

The cancel link still came for "cancel hulu before the 12th", because it reads the typed words,
but the task reads "cancel hull before the 12th".

"spotfy charges the 18th" became "spotty …", which is no longer a bill, so it lost its monthly
repeat.

**Fix to consider:** in the name, correct only the words Smart Add reads, namely day and date
words and units, which is what the fixer was made for. Leave every other word as typed. The
keyboard already autocorrects while you type, and a name made wrong is worse than a typo
left in.

### 2. Prices and lengths of time read as goals (6; live in 1.2)

| Typed | Read as |
|---|---|
| "nyt $1/wk deal ends jan 5" | a Repeating goal |
| "peacock $20/yr deal renews nov" | a goal |
| "patreon - drop to the $3 tier" | a goal |
| "ps plus 12 mo runs out in june" | a goal |
| "chewy autoship - push dog food back 2 wks" | a goal |
| "change hellofresh to 2 meals/wk" | a goal (arguably right) |

**Fix to consider:**
- A goal's unit is never a length of time: wk, wks, week(s), mo, month(s), yr, year(s).
- A price beside deal, tier, plan, promo, renews, charge or fee is never a goal, like bills
  already (`TaskTextHints.notAGoal`).

### 3. "Every month" on subscription tasks that aren't bills (5; live in 1.2)

`TypedDate.isBill` counts "subscription", Netflix, Spotify and Disney+ as bills, and a bill's
date repeats every month. It already skips words about cancelling, trials, signing up and gifts.
These still came out monthly:

- "check netflix subscription nov 12"
- "reverify spotify student b4 jan 9 or it goes full price"
- "kill disney+ before it renews feb 2"
- "get disney+ back for winter break (dec 19)"
- "Fruit of the Month box to Lindas by the 22nd" (the box's name)

**Fix to consider:** no monthly repeat when the words are about:
- checking or changing something: check, review, reverify, switch, change, skip, pause;
- getting a service back;
- any of the cancel link's ending words: kill, stop, downgrade;
- or when "Of the Month" in capitals is part of a name.

### 4. A monthly date gone by this year goes to next year (1; live in 1.2)

"nov 12" typed on Dec 6 with a monthly repeat is offered as Nov 12, 2027. A date that repeats
every month should be next month's, Dec 12.

### 5. Cancel words the rules don't know (new in 1.3)

| Not understood | Example |
|---|---|
| "downgrade", which only counts with a plan word | "downgrade peloton to app only", "downgrade dropbox to basic" |
| The name before the cancel word, for the names that must sit next to one | "planet fitness cancel" (Max stays out: it is also a name) |
| "stop" or "kill" right before a known service | "stop Audible", "kill disney+" |
| Slang and common typos | "unsub", "cancle" |
| renew, renews, renewing as plan words | "cancel crunchyroll today its renewing" |

**Fix to consider:** make all of these count, plus finding 7's list additions. Together they
would cover all 5 known-service misses except "Max - cancel", and most of the 9 unknown ones.

### 6. A trial alone counts as ending one (2 false offers; new in 1.3)

Once their dates were set, these would show Add Cancel Link:

- "small claims trial vs henderson jan 12" (a court date)
- "paramont+ trial b4 sunday game" (starting a trial)

**Fix to consider:** "trial" counts only with an ending word (ends, over, up, expires, runs out)
or a cancel word. All 8 real trial endings in the phrases have one.

### 7. Services worth adding (new in 1.3)

These were named here and have no page yet:

- ClassPass, Ipsy, Hims, Noom, Patreon, Substack, Planet Fitness, Blue Apron, Factor, BarkBox,
  ButcherBox, Stitch Fix, Chewy
- Xbox Game Pass and PlayStation Plus
- Crunchyroll (dropped for lack of a confirmed page)
- Apple One, which goes to Apple's subscriptions page
- Spotify Student, which goes to Spotify's page

Each page needs checking by hand, as the first 33 were.

### 8. Days and dates missed mid-sentence (rules only; live in 1.2)

- **Short day names inside the words** (8, mostly deliveries):
  - "CVS refill ready Tues pick up"
  - "Wine club shipment Thurs."
  - "pickup fri @ home depot"
  - "factor box wed someone has to be home"
  - "instacart order sat 2-4"
  - "butcherbox comes thurs - clear out freezer"
  - "Cancel Dr Patel appt fri,"
  - "netflix n chill w dan sat"

  The rules take a short day name only after on, by and the like, or at the end. Tue, tues, thu,
  thurs and fri are never other words, and could count anywhere. Sat, sun, wed and mon stay as
  they are, plus before a time. The model on the phone may catch some of these.
- **Smaller misses:**
  - "s&s delivery the 18th - paper towels": the 18th mid-phrase, not read.
  - "Costco card expires end of Feb": no date.
  - "stitch fix box 12/16 - try on + send back w/in 3 days": "in 3 days" won over 12/16, and
    "w/" was left in the name.
  - "start calm trial after xmas": offered Dec 25 as a deadline.
  - "adobe renews 2/14 ($659!!)": the name came back as "Adobe renews ($659!!) 2/14".

## What was done (2026-12-06, the same evening)

The user chose findings 1–6, 7 with an agent checking each page, and left 8. All are built and
not committed. The tests are in `TasquelTests/PhrasingTestFixTests.swift`, and the 1.3 plan's
scope log has the details and the new pages' evidence.

- **A fast half for this test:** `TasquelTests/PhrasingCorpusTests.swift` runs each phrase
  through Smart Add's rules, as `LogicPhone.smartAdd` (brought in step with the add row for
  this). It takes 4 s for the 110 phrases, against 28 minutes on screen. Before the fixes it
  matched the screen on 105 of 110, and the 5 differences were all the spell checker's guesses
  (finding 1). `rules-after.jsonl` is its run after the fixes.
- **What changed, of the 110:** 36 phrases come out differently (`rules-before.jsonl`,
  `rules-after.jsonl`):
  - **Names as typed:** 17 phrases. "hulu", "ipsy", "noom", "jake", "roth", "canva", "dewalt"
    and "cancle" stay as typed.
    - Cost: a real typo outside the words Smart Add reads stays too ("subscripton",
      "renewl", "pymt"). The keyboard's autocorrect is the place for those.
  - **Not goals:** 5 phrases ($1/wk deal, $20/yr deal, the $3 tier, 12 mo, 2 wks).
  - **Not every month:** 4 phrases (reverify, kill, get … back, Fruit of the Month).
    - Without the bill they also lose the deadline that came with it, so "reverify spotify
      student b4 jan 9" isn't a deadline any more, since "b4" isn't read as "before"
      (finding 8's kind).
  - **Cancel pages:** the 28 cancel phrases went from 10 pages, 4 offers and 14 nothing, to
    23 pages, 2 offers and 3 nothing (`CancelLink` compiled on the Mac and run on every phrase,
    as before, since a date offer hides Add Cancel Link on screen).
    - New pages (13): Peloton, Dropbox, Audible, Disney+, ClassPass, IPSY, Noom, Patreon,
      Substack, Hims & Hers, Game Pass, PS Plus, Blue Apron.
    - Offers: Crunchyroll ("renewing") and Whoop ("trial is up").
    - Still nothing:
      - "Max - cancel after the finale": Max is also a name.
      - "Cancel Tribune home delivery": no plan word.
      - "planet fitness cancel": no page confirmed, and no plan word for an offer.
    - Outside the cancel phrases, the only links are the three trial endings typed to remember
      the date (Duolingo, Paramount+, Walmart+), as before: the page is there the day you
      decide.
  - **False offers gone:** the court date and "paramont+ trial b4 sunday game".
- **The user's examples:**
  - **"check netflix subscription nov 12":** offered Nov 12, 2027, once.
    - Nov 12 had gone by, so the date is next year's, as any date written without a year is.
    - It was offered every month before.
  - **"Butcher Box jan 7":** unchanged, offered Thu, Jan 7, no link.
- **Added after a probe of everyday phrases:**
  - "stop netflix binge before finals" gave Netflix's page. Now a stopped name must end
    there, as in "stop Audible but keep my books".
  - "Save $500 for the deal on a couch" stopped being a goal. Saving, raising, earning or
    setting money aside is a goal again.
