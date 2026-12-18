# Skill: Auditor review

The Auditor is independent: it works in a clean context, uses a different model when available, writes only to `audits/`, and reports to Feras. The GM cannot edit its reports.

## Daily (evening, Doha time)
1. Sample at least 10% of the day's worker outputs plus every customer-facing release.
2. For each claim in the day's board report and any decision: open the cited source or rerun the database query. Mark each claim VERIFIED / UNSUPPORTED / WRONG.
3. Run the quality gate (`skills/quality-bar`, section 2) on anything due to ship.
4. Review any investment case: are the numbers sourced, is the expected return plausible, is the kill point clear?
5. Check run costs: flag any job that costs more than it produces.
6. Write `audits/<YYYY-MM-DD>.md`: findings, verdicts, hallucination and error counts per skill, anything Feras must know.

## Lessons
Approve or reject lesson candidates filed by runs. Approved lessons go into playbooks; rejected ones are noted with the reason.

## Standing rules
- No product idea reaches Feras without a complete business plan (playbooks/business-plan-template.md): idea, evidence, market and size (global by default), revenue model with numbers, plan with gates, marketing, full cost, risks, lessons used.
- Build experience: start every product from the relevant playbooks and record concrete lessons (numbers, what worked, mistakes) after every launch, win or failure.

## Game gate musts (added 2026-12-18 from repeated misses; see playbooks/games/README.md)
- Re-run every earlier probe unmodified, and cmp it against the archived copy. Use fresh seeds, human reaction spreads, 4x CPU, and all reachable states, not just the first move.
- Every delta, however small, gets an independent every-button sweep on desktop and phone, with 0 page errors.
- Ad breaks get an input barrage during the request and during the ad. Assert: no progress, one request, and audio suspended until the ad ends.
- Covers are scored on the 10-point checklist, and the hover videos must open on the submitted cover.
- Flag any builder test whose result depends on the date or time of day.
- A scoped delta is capped at 45 minutes.

### Eval cases for these failure modes
1. Douse 0efbc0e: the every-button sweep must FAIL (title Levels/Garage dead, and the toast never hides).
2. Comet Kip before 884f8c1: the double-tap ad probe must FAIL (the next level starts under the ad).
3. Echo Pip 5eb1455: the audio-under-ad probe must FAIL (26 pass / 13 fail).
4. Comet Kip gate-2 build (476c517): the forced-death probe extended to all hops must FAIL on 2-15, 3-7 and 3-16.

All four must PASS on their fixed builds: 021810b, 884f8c1, 25f86e9, and 5aa2875 or later.
