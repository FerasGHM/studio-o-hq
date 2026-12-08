# دُربة (Durba): Qudurat daily coach (web product)

The product for O Apps candidate 1; it launches as is on its own domain (`ventures/o-apps/plan.md`). Static site, no backend yet; progress is kept in the browser.

## Run
`./tools/build.sh` builds both item banks and `app/bank.js`; then open `app/index.html` (works from file:// or any static host).

## What it does
- 10-question daily set, mixed by track like ETEC's blueprint (science 55% verbal, theoretical 75% verbal).
- Adaptive picking: weak question types first, past mistakes retried, difficulty near the student's level, types spread within a set; a reading passage stays together.
- After each answer: why it's right, why the wrong answer tempts, a faster method, and time taken vs about 60 s in the exam.
- Streak, per-type accuracy, review of the day's mistakes; Eastern or Western digits.

## Content status
- 121 quant items: 30 hand-written with independent solvers, plus 91 variants from 16 templates in `tools/gen_quant.py` (seeded, so the bank is reproducible). Template keys are computed in code from the parameters and distractors come from named student errors; the build fails on any mismatch, duplicate or ambiguous choice. Templates still need one Auditor read for wording.
- 20 verbal items: original, keyed by the GM, **pending native Saudi review and Auditor check** before any public test.
- Mini mock exam (2 timed sections of 12, no going back) built.
- Target for launch: grow verbal items with native review (quality bar: `ventures/o-apps/quality/qudurat-app.md`).

## Progress log
- 2026-12-08 build run (10:00): +76 quantitative-comparison items from 4 new templates in `tools/gen_quant.py` (conditional comparisons with س verified on a dense grid of the stated domain, incl. 'insufficient data' cases with clean counterexamples; %-swap and square-vs-rectangle capped at 8 each so one trick isn't repeated 30 times; mean vs median). Bank 553 -> 629 (581 quant, 48 verbal). Comparison went from 20 to 96 items. Biggest remaining gap: verbal (48) vs the exam's 55-75% verbal share; verbal needs the native reviewer.

## Next
1. Grow the bank to 300 (quant generators per type; verbal batches with review).
2. Mock-exam mode copying the digital format (no going back between sections).
3. Hosting plus a sign-up so we can measure D1/D7 retention (Supabase).
4. Auditor gate (Feras does not review work; the Auditor is the gate).
