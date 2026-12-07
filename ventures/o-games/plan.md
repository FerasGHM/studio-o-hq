# O Games: plan for product 1

Product plan for game 1 (evidence, revenue model, marketing, gates): [`games/comet/PRODUCT.md`](games/comet/PRODUCT.md).

Type: Studio (each game is a test; the studio is reviewed after 90 days).
Written: 2026-12-07 by the GM. Evidence: `research/2026-12-07-first-market-scan.md`.

## One page

- **Customer:** players on CrazyGames (50M+ monthly), English-speaking first, PEGI-12.
- **Offer:** one original, polished casual web game, free to play, ad-supported through the CrazyGames SDK.
- **Channel:** CrazyGames Basic Launch (their traffic). Later: Poki, Playgama, GameDistribution; TikTok gameplay clips once a TikTok account exists.
- **Price:** free; revenue from ads after Full Launch.
- **Riskiest assumption:** that we can reach top-of-category feel and look with code-made art. If the quality gate says no, we stop before submitting.
- **Cost:** $0. No paid tool needed for this game. Sound from CC0 libraries with licences recorded.

## Steps and dates (Doha time)

| When | Step | Done when |
| --- | --- | --- |
| 8 to 9 Dec | Research: top and trending games on CrazyGames and Poki in 2 or 3 candidate genres that suit clean vector or procedural art (for example physics puzzle, merge, arcade skill) | 5 benchmark games linked; quality bar written to `ventures/o-games/quality/game.md` |
| 9 to 10 Dec | Three 1-hour playable prototypes | Auditor picks the strongest in a blind comparison with the benchmarks; simulated players do not count as evidence |
| 10 to 17 Dec | Build one game to the bar: loads in under 10 s, build under 20 MB, playable within a minute, save system, progression, English, Chrome/Edge/Safari/Firefox, CrazyGames SDK | Builder's feature list complete, end-to-end tests pass |
| 17 Dec | Auditor quality gate; Feras plays it (first output of this type) | SHIP verdict and Feras's yes |
| 18 Dec | Submit to CrazyGames | Submitted |
| QA + 7 to 21 days | Basic Launch | Metrics read from the CrazyGames dashboard |

## Gate (written before the test)

CrazyGames' own description of strong games ([basic launch metrics](https://docs.crazygames.com/resources/basic-launch-metrics/)): they "often" reach D1 retention of 10 to 15%, average play time of 10+ minutes, 80%+ of page visits turning into a 1-minute play, and (for launches from 23 Nov 2026) a click-through rate in the top 20% of their category. Basic Launch ends after 7 days and 500 plays, or after 21 days. Our thresholds below are GM judgment built on those benchmarks, not CrazyGames rules.

Read at the end of Basic Launch:

- **Succeed:** CrazyGames moves the game to Full Launch, or it meets at least 2 of: D1 retention ≥ 10%, average play time ≥ 10 min, conversion ≥ 80%, CTR in the top 20% of its category. Then: Full Launch, other portals, a Valentine's or Ramadan variant, and a weekly revenue read.
- **One retry:** exactly 1 of the 4 met, or 0 met with D1 retention between 5% and 10%, or rejected at QA with fixable reasons. Fix the weakest metric and run Basic Launch once more (CrazyGames allows a restart once in the first 7 days per its [FAQ](https://docs.crazygames.com/faq/); what happens after day 7 is not documented, so we ask CrazyGames).
- **Kill:** D1 retention under 5% (our judgment: half the low end of "strong"), or a second miss after the retry, or rejected at QA twice, or fewer than 500 plays at day 21 (the portal did not want to show it). Archive, five-line post-mortem, lesson into `playbooks/games/`.

Studio-level marker for the 90-day review (about 7 March 2027): at least one game in Full Launch earning revenue on CrazyGames; if no game has reached Full Launch by then, the studio shrinks or closes as the charter says.

## Risks not yet resolved

- CrazyGames QA turnaround is not published; a slow review pushes the read into January.
- CrazyGames' standard revenue share is not published.
- The developer account, KYC and payouts are in Feras's name.
- CrazyGames may have an AI-content policy; checked in the 8 Dec research step before building.
- Opportunity cost: about 10 days of build time that could go to the Ramadan pack, which has a hard date. The two run in parallel: the game is the builder's work, the Ramadan research and plan are the GM's.

## Feras's actions (tier 3, under 1 hour)

1. Create a CrazyGames developer account and add the GM's builds (or share login through the cloud environment's secrets, never in chat). Needed by 17 Dec.
2. Later, only once a game earns: PayPal or bank details for the €100 payout.
3. Optional, when we start clips: a TikTok account for O Games.

## Concept pick (7 Dec 2026)
Three 1-hour prototypes in `experiments/prototypes/`: A orbit slingshot, B smash-and-upgrade, C trap platformer. Auditor's blind pick: **A** (25/35 vs B 23, C 18), see `audits/2026-12-07-o-games-concept-pick.md`. C dropped (reads as a Level Devil clone). B kept as a candidate for product 2. The lead accepts the pick and the Auditor's five must-haves as the build spec.
