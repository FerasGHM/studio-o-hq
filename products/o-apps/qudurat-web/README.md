# دُربة (Durba): Qudurat daily coach, web prototype

Demand-test prototype for O Apps candidate 1 (`ventures/o-apps/plan.md`). Static site, no backend yet; progress is kept in the browser.

## Run
`./tools/build.sh` builds both item banks and `app/bank.js`; then open `app/index.html` (works from file:// or any static host).

## What it does
- 10-question daily set, mixed by track like ETEC's blueprint (science 55% verbal, theoretical 75% verbal).
- Adaptive picking: weak question types first, past mistakes retried, difficulty near the student's level, types spread within a set; a reading passage stays together.
- After each answer: why it's right, why the wrong answer tempts, a faster method, and time taken vs about 60 s in the exam.
- Streak, per-type accuracy, review of the day's mistakes; Eastern or Western digits.

## Content status
- 30 quant items: every key computed by `tools/build_quant.py` solvers; the build fails on any mismatch, duplicate or ambiguous choice.
- 20 verbal items: original, keyed by the GM, **pending native Saudi review and Auditor check** before any public test.
- Target before the content test: 300 items (quality bar: `ventures/o-apps/quality/qudurat-app.md`).

## Next
1. Grow the bank to 300 (quant generators per type; verbal batches with review).
2. Mock-exam mode copying the digital format (no going back between sections).
3. Hosting plus a sign-up so we can measure D1/D7 retention (Supabase).
4. Auditor gate, then Feras reviews (first output of this type).
