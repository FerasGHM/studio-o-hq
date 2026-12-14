# Auditor gate: Fresh Start 2027 planner (14 Dec 2026)

**Verdict: REWORK (small).** Dates, maths, spelling and contents are correct. Two instruction defects must be fixed before listing, plus one funnel gap. Expect a one-hour fix and a re-check of three pages.

## What was checked and passed
- **Dates (independent).** Wrote `/tmp/aud/verify.py` (pdfplumber + Python `calendar`, not the code's own check). It reads the x/y position of every day number in the PDFs. Passed for all 12 monthly pages and all 12 mini-months on the year-at-a-glance page, in all four full files (Letter and A4, colour and ink-saver). Header order is SUN-first on Letter and MON-first on A4. Negative control: running the Letter file as Monday-start fails every month, so the check is not vacuous. 1 Jan 2027 is a Friday, as printed.
- **Savings maths.** 52-week page: all 52 rows and running totals parsed from the PDF and recomputed; they match, ending at 1,378 (Letter and A4). 100 envelopes = 5,050 and 50 = 1,275 are correct and the page text states them correctly.
- **Currency and spelling.** Letter shows $ and "color/favorite/dollars"; A4 shows £ and "colour/favourite/pounds". Grep found no cross-market spelling in either file. HTML lang is en-US / en-GB. Daily page uses am/pm (Letter) and 24h (A4).
- **Contents and page numbers.** Every contents entry matches its page title (3 to 33), and every footer number matches its page index, in the Letter file. A4 is identical in structure. Page count is 33; the sample says "33 pages", which is right.
- **Page size.** Letter is 612x792 pt, A4 is 595x842 pt. No overflow was seen on the pages viewed.

## Blockers
1. **Ink-saver 66-day page points to shading that does not exist (p22).** The printed text says "The shaded circles mark days 7, 21, 33 and 66" in both ink-saver files. In ink-saver the milestone circles are only slightly bolder outlines (seen in `a4ink-22.png`), so no circle is shaded. This is the same defect class as the Ramadan lesson. Fix: in ink-saver, change the side text to "The bold circles mark..." or print a small star or double ring on those circles. Better in both builds: also say what the milestones mean, since 7 and 33 are unexplained.
2. **How-to says "Use a Goal steps page for each goal", but the file has three goals and two Goal steps pages (p2 vs p5-7).** A buyer will notice. Fix: ship 3 Goal steps pages (contents then reads "Goal steps (x3)" and all later page numbers shift by 1; regenerate and re-run both date and contents checks), or reword to "print more copies as needed". Three pages is the better fix.
3. **Free sample dead-ends.** The last sample page says "Get it at the link in the email that brought you this sample", with no URL. Anyone who gets the PDF without the email (shared, downloaded from the listing) has no path to buy. Fix: put the real Gumroad listing URL on the sample end page once it exists, or "Search 'Fresh Start 2027 planner' on Gumroad". Also have the free sample show a real calendar month, because 66-day builder only is a thin taster.

## Honesty (66-day claim)
Mostly honest. The page states "on average about 66 days", names Lally et al., UCL, European Journal of Social Psychology, 2009, and says "an average from one study, not a rule. Your habit may take less time or more." It also says people varied widely and that a missed day did not undo progress. No result is promised. Tightening needed, minor:
- The 66 is the **median** time to reach the plateau in that study, and the individual range was about 18 to 254 days. The 96 volunteers were tracked for 12 weeks and only those who completed enough were analysed. Replace "on average" with "a median of about 66 days (individual habits took from 18 to 254)", or keep "average" but add the range. The range makes the honesty point stronger.
- "So this planner gives a habit 66 days" is a design choice, which is fine. The sentence "missing one day did not undo their progress" matches the paper (a single missed opportunity did not materially affect the habit formation process).
- "Never miss twice" and "make it small" are presented as tips, not study findings. Good.
- Check that the listing, pins and Reel scripts keep the same wording ("one study found... on average").

## Usability (writing space)
Rule of thumb is lines of 6mm or more. Measured from the page images at about 2.83 px/mm:
- Fine: weekly page (about 7.7mm), goals (about 7.7mm), daily top 3 / to-do (6.4 to 12mm), budget side boxes (7mm+), Water and sleep rows (about 6.7mm), reading log, monthly calendar day cells (about 37mm tall).
- Cramped, below 6mm: "Habit for this month" on every month page is two lines about 5.3mm apart; "Day 21" and "Day 66" boxes on p22 are two lines about 5.6mm apart; "What could get in the way" and "What I will do then" on Goal steps are three lines about 6mm, borderline. Fix: lift those boxes to at least 6mm (drop to 2 lines in the month "Habit" box but give it 28mm, or remove the box).
- Monthly habit tracker (p21): habit name column is 34mm with no ruling and 3.2mm circles. Usable, but name space is tight for longer habits; widen to 42mm.
- Awkward: weekly page has "Sunday __" blanks for the date (the underscore is a literal ___ in small caps and looks like a rendering glitch). Make it a proper rule or a "Date:" write-in. Weekly page has no time or hour slots, and no space for a weekly habit or meal row. The no-spend 31-day grid has no weekday labels, which is fine because it is undated.
- No notes page, no blank lined or dotted page. See the missing items below.

## Instructions that work as printed
- Letter spelling "Color or tick a circle" is fine, and ink-saver readers can still colour with pencil. "My colors" mood key on pixels page works in ink-saver as the user picks colours.
- "Print at actual size" is correct. The how-to says "Print undated pages as many times as you need" and names habits, weekly, daily, budget. It should also name goal steps, no-spend, and the 66-day builder, since the buyer will want more than one.
- The ink-saver note "no background color" is accurate.

## Blind comparison (Etsy, cached 20 and 21 Oct 2026 pages via WebFetch)
Listings seen for "2027 planner printable": 120+ page dated/undated printable at $7.49 (1.3k reviews, A4/A5/A6/Letter); 74-page editable Canva planner at $3.65 (6 reviews, with monthly habit tracker and budget sheets, Letter/A4/A5); minimalist planner bundle at $4.49; monthly calendar at $1.40 (1.5k reviews). "Habit tracker printable": a 600+ page printable journal bundle at $4.99 (Letter/A4/A5); a 300+ page bullet journal bundle at $2.41; a single-page landscape tracker at $1.73. Etsy pages show titles and thumbnails only, so this compares scope and listing claims, not the PDFs themselves.

- **Scope.** At 33 pages we are a third of the $7.49 competitor and a fraction of the 300 to 600 page bundles that sell for $2.41 to $4.99. Page count will lose on the listing grid. The real differentiators are that every date is verified, the file is built per market (Sunday or Monday start, US or UK spelling, $ or £), and the design is consistent and calm. Layout quality in the images is good: clean hierarchy, no overflow, consistent grid, real typography. It looks better than a typical bundle thumbnail.
- **Would a paying customer accept $6?** Yes at $4 launch price, borderline at $6 as the pack stands, because the visible gap in scope (A5, dated weeks, notes) is large and buyers compare on page count. After the fixes above the pack is acceptable at $6 only if the listing leads with the "right start day and spelling for your country, dates checked" angle and shows pages. Keep the $4 launch to 10 Jan as planned.
- **What buyers expect that is missing:**
  - A5 and half-letter sizes (every top printable offers A5; many also A6). Highest-impact missing item.
  - Dated weekly spreads (week-on-two-pages with dates) or at least a dated weekly page for 2027. An undated weekly page is a fine bonus, but the "2027 planner" search intent wants dates.
  - Lined notes, dot grid and blank pages; a meal planner or cleaning checklist is common in the cheap bundles; a to-do/project page.
  - Cover and divider tabs; a bills/debt payoff page is covered, a net-worth or sinking-fund page is not.
  - Hyperlinked contents / digital use (GoodNotes) since the top sellers are digital planners at $20 to $25. Not necessary for a printable but a PDF contents with links is cheap.
  - Mention of a printing guide (home printer, scale 100%, hole punch margins). The pages have no binding margin: 14mm left margin is workable for punching, but say so.
- **Wording to avoid:** the plan's claim "craft difference" is fine internally; do not put "best" or "most accurate" on the listing.

## Fix list (in order)
1. Ink-saver p22: replace "shaded circles" text or add a visible marker; check the same line on the A4 and Letter ink-saver builds.
2. Goal steps x3 (or reword the how-to). Regenerate contents and re-run the date and page-number checks.
3. Sample end page: real URL or search instruction; consider adding one monthly calendar to the sample.
4. Make "Habit for this month" and Day 21/66 boxes at least 6mm line spacing.
5. Change the 66-day note to "median about 66 days, range 18 to 254" or keep "average" and add the range.
6. Weekly page: replace "___" with a proper date rule.
7. How-to: list all pages worth reprinting.
8. Before listing, decide whether to add A5 or dated weekly pages. Not a gate blocker, but it is what the listing will be compared on. If not added now, log it as a v1.1 item and price at $4 to 10 Jan as planned.

Re-gate scope after fixes: pages 2, 6-8 (contents shifted), 20-22, 29, sample p3-4, in Letter and A4, colour and ink-saver. Dates need a re-run of `/tmp/aud/verify.py` (page index 8-19 becomes 9-20 if a goal-steps page is added; update the script).

---

## Re-gate (14 Dec 2026)

**Verdict: SHIP.** All three blockers are fixed. No new defects found. One minor wording item from the first report is still open and does not block listing.

### 1. Dates and contents (all four full PDFs, 36 pages each)
- Re-ran `/tmp/aud/verify.py` as `/tmp/aud/verify2.py`, with the monthly pages moved to pages 10-21 (one-based). Year at a glance is still page 4. Result: 0 bad on Letter, Letter ink-saver, A4 and A4 ink-saver. That covers all 12 monthly grids and all 12 mini-months in each file. Header order is SUN-first on Letter and MON-first on A4. 1 Jan 2027 sits on a Friday in all four.
- Footers: every page 2 to 36 ends with its own page number, in all four files (0 mismatches).
- Contents (identical in all four): Why 66 days 3, Year at a glance 4, My year goals 5, Goal steps 6 (pages 6, 7, 8 are all "Goal steps"), Quarterly review 9, Monthly calendars 10 (pages 10 to 21 are MONTH 01 to 12), Monthly habit tracker 22, 66-day builder 23, Year in pixels 24, Monthly budget 25, Bills 26, 100 envelopes 27, 52-week savings 28, No-spend 29, Weekly 30, Daily 31, Reading log 32, Water and sleep 33, Notes and dot grid 34 (34 Notes, 35 Dot grid), Year in review 36. Every entry matches the page title at that index.
- Free samples (5 pages): the January page is correct. Letter has 1 and 2 under FRI and SAT. A4 has 1, 2 and 3 under FRI, SAT and SUN. Footers 1 to 5 are right. Page 5 says "36 pages", which matches the full pack.

### 2. Blockers
1. Ink-saver 66-day text: FIXED. Both ink-saver files say "The bold circles mark days 7, 21, 33 and 66", and the render shows thick outlines on 7, 21, 33 and 66. The colour files and the free samples still say "shaded circles", which is true there. Checked in `r-us-letter-ink-saver-23.png`.
2. Goal steps vs how-to: FIXED. There are three Goal steps pages (6 to 8) for three goals, and the how-to now says "one per goal".
3. Free-sample dead end: FIXED. The end page reads "Get it at gumroad.com: search for Fresh Start 2027 planner." The sample now includes a real January page. The link is a search instruction, not a URL. Put the real listing URL in as soon as it exists and regenerate.

### 3. Minor items
- Cramped boxes: FIXED. "Habit for this month" lines are about 8mm apart (was 5.3). Day 21 and Day 66 boxes have lines about 7.5mm apart (was 5.6). "What could get in the way" and "What I will do then" are about 6.4mm (was about 6).
- Habit-name column on the monthly tracker: FIXED, about 40mm (was 34).
- Weekly "Sunday ___": FIXED. Each day has a short ruled date line.
- How-to reprint list: FIXED. It now names goal steps, habit trackers, 66-day builder, budget, no-spend, weekly, daily and notes.
- Notes and dot-grid pages: ADDED (34 and 35).
- OPEN, minor: the 66-day note still says "on average about 66 days" and "an average from one study". It does not say median or the 18 to 254 day range. It is honest enough (it already says "not a rule" and "may take less time or more"), but fix it in the next regeneration. Keep listing, pin and Reel wording in line with it.

### 4. New defects
None found. No overflow on the pages viewed (month 1, weekly, habit tracker, goal steps, 66-day builder, sample end page). Text extraction shows no cross-market spelling mix: Letter has "Color", A4 has "Colour". Page 35 (dot grid) and page 34 (notes) are blank by design.

### Remaining before listing (not gate blockers)
- Replace the gumroad.com search line with the real URL once the listing exists.
- Median and range wording for the 66-day claim.
- A5 and dated weekly pages stay as a v1.1 item. Keep the $4 launch price to 10 Jan.
