# Comet Kip: business study

O Games product 1. Written 7 Dec 2026 by the studio lead; checked by the Auditor (see `audits/`). Figures are sourced; where a number is our judgment, it says so.

## 1. Summary
- **What:** a free, one-tap browser game (orbit-to-orbit slingshot, 45 levels, endless mode), ad-funded, launched on CrazyGames on 18 Dec, then other portals.
- **Market:** browser games reach well over 100M players a month across the two biggest Western portals; the players are global and skew 18 to 24, and in Poki's US/UK survey most play at least a few times a week.
- **Money:** ad revenue share per play. It is small per play (about EUR 1 to 3 per 1,000 plays), so money only comes at volume. Ads are off during Basic Launch, so nothing is earned until Full Launch. After that, a niche result earns tens to low hundreds of euros a year; a solid game, low thousands; a breakout, tens of thousands.
- **Why do it anyway:** it costs $0 in cash, takes about 10 days, gets an expert QA verdict and hard player data probably by late January (QA time is not published), and leaves a reusable engine and pipeline for the next games. The bet is the studio (a portfolio of games), not this one title.
- **Decision rule:** set before launch: continue on Full Launch or 2 of 4 metric targets; kill on D1 retention under 5% or under 500 plays by day 21.

## 2. Target market
**Who plays web games** (global, not regional):
- CrazyGames: 50M+ monthly players, 300M+ plays a month ([CrazyGames FAQ](https://docs.crazygames.com/faq/), [Cinevva](https://app.cinevva.com/guides/web-game-monetization)); about 114.7M visits in Oct 2026, average visit 7 min, traffic led by the US (about 24%), then India, Vietnam, Turkey and the UK; 52% male / 48% female; largest age group 18 to 24 ([Similarweb estimate](https://www.similarweb.com/website/crazygames.com/)).
- Poki: 100M+ monthly players (up from 10M in 2020) and about 1 billion plays a month ([Poki 2026 report](https://hub.poki-cdn.com/The_2026_State_of_Web_Gaming_Report_4ee6fdc260.pdf)).
- Behaviour (Poki's survey of 2,000 US and UK web gamers): 37% play several times a day, 86% at least a few times a week; the most common session is 11 to 20 minutes; 80% play relaxing at home, 34% in short breaks; 58% say they play because it is free ([same report](https://hub.poki-cdn.com/The_2026_State_of_Web_Gaming_Report_4ee6fdc260.pdf)). The survey is US/UK only and commissioned by Poki.
- Market value: one research firm puts browser games at $8.0B in 2026, growing about 3% a year ([The Business Research Company](https://www.thebusinessresearchcompany.com/report/browser-games-global-market-report)). Low confidence: the method is not public and the page is internally inconsistent on the forecast year. We do not rely on it.

**Our player:** a 13 to 30-year-old, anywhere, on a laptop at home or a phone in a break, who wants a skill game that starts in seconds and gives a "one more try" loop. English UI with no reading needed to play, so it works in every market CrazyGames serves.

## 3. Competition
**Direct (orbit or planet-hopping games on the big portals):**
| Game | Portal | Signal | What it does |
| --- | --- | --- | --- |
| [Sticky Orbit](https://www.crazygames.com/game/sticky-orbit) | CrazyGames, May 2026 | 8.5 from 1,101 votes | Jump between rotating planets' gravity fields; survival mode vs a growing sun |
| [Super Planet Fun Time](https://poki.com/en/g/super-planet-fun-time) | Poki | 4.1/5 from 5,834 votes | Orbit planets, collect gems, buy ships; steered with A/D |
| [SpaceHopper](https://poki.com/en/g/spacehopper) (Nitrome) | Poki, May 2024 | 4.0/5 from 1,286 votes, desktop only | Platformer: astronaut jumps between planets with gravity |
| Small jam games (e.g. [Orbit Hopper](https://laurorosa.itch.io/orbit-hopper), [Comet Hop](https://patrickode.itch.io/comet-hop)) | itch.io | Hobby projects | Prototypes of the same idea |

Reading: the orbit idea is known but no one owns it at scale. The direct competitors have low vote counts, which suggests modest plays (Space Waves has 6.1M votes for 248M plays, about 2.5 votes per 100 plays; applied to Sticky Orbit's 1,101 votes that is roughly 45k plays in 7 months, our estimate).

**Indirect (where the players actually are), one-button skill games:** Space Waves 248M plays, Ragdoll Archers 177M, Slice Master 78M on CrazyGames ([AppBrain](https://gamestats.appbrain.com/portals/crazygames)); Stickman Hook 574M, Level Devil 83M ([via Cinevva](https://app.cinevva.com/guides/web-game-monetization)). We compete with these for attention, not with the small orbit games.

**Our edge (planned, being finished now):** hand-made levels with 3 stars each, checked by an automated solver (in progress: tuning is not finished), a character with unlockable skins, three worlds with new mechanics (moving planets, pulsing rings, black holes, wormholes), instant restarts, a 96 KB build (load time and mobile still to be measured in testing). Sticky Orbit already runs on mobile, so the edge is levels and depth, not platform.

**Our weakness:** the niche itself has not produced a hit yet; we have no audience, brand or prior games; the top one-button games have years of updates behind them.

## 4. Revenue model
- **Source:** in-game video ads through the CrazyGames SDK: a midgame ad at natural breaks (capped by the SDK at one per 3 minutes) and an optional rewarded ad (continue an endless run). No banners during play, no in-app purchases in version 1.
- **Share:** CrazyGames does not publish its split; its 2026 jam terms gave developers 60% of ad revenue ([Cinevva](https://app.cinevva.com/guides/publish-game-crazygames)). Other portals: GameDistribution 33% of net revenue; Playgama 70% to 90% tiered on partner sites, 50% on its own site; Poki negotiates per deal ([Playgama comparison, citing each portal's terms](https://playgama.com/blog/business-faqs/poki-vs-crazygames-vs-gamedistribution-revenue-share/)).
- **Value of a play:** the only public per-play figure we found: 8 games earned EUR 556.92 from 451,327 CrazyGames plays, about EUR 1.23 per 1,000 plays (games released over several years from 2018 on) ([Cinevva citing donislawdev](https://app.cinevva.com/guides/web-game-monetization)). We plan on EUR 1.23 to 3 per 1,000 plays; the upper end is our judgment (longer play time means more ad breaks per play).
- **Payout:** monthly by wire transfer or PayPal once the balance reaches EUR 100 ([CrazyGames FAQ](https://docs.crazygames.com/faq/)). Below that, money rolls over, so a niche result may not pay out at all in year 1.
- **No revenue in Basic Launch:** CrazyGames disables ads during Basic Launch; revenue starts only at Full Launch ([CrazyGames FAQ](https://docs.crazygames.com/faq/)).
- **Midgame cap:** at most one midgame ad every 3 minutes, enforced by the SDK ([CrazyGames video ads](https://docs.crazygames.com/sdk/video-ads/)).

**Revenue scenarios, first 12 months, CrazyGames only.** Plays counted after Full Launch only; plays and odds are our judgment from the comparables above, low confidence:
| Outcome | Odds (judgment) | Plays after Full Launch | Revenue (EUR 1.23 to 3 per 1,000) | Expected value (midpoint x odds) |
| --- | --- | --- | --- | --- |
| Fails Basic Launch | 45% | 0 (ads off) | EUR 0 | EUR 0 |
| Niche (Sticky Orbit's scale; its launch status is unknown) | 35% | about 50k to 100k | EUR 60 to 300 | about EUR 65 |
| Solid Full Launch | 18% | about 1M | EUR 1,200 to 3,000 | about EUR 380 |
| Breakout | 2% | 20M+ (Slice Master averaged about 30M a year) | EUR 25,000 to 60,000+ | about EUR 850 |

Expected value: roughly EUR 1,300 in year 1, and most of it sits in the 2% breakout tail. On its own this does not justify the game; the case is the cash cost of $0, the data, and the reusable engine for the next games.

Honest read: the most likely single outcome is "fails" or "niche". The upside is real but rare; we do not know the base rate of Full Launch (CrazyGames does not publish it). This is why one game is a test, and the studio is judged on a portfolio at the 90-day review.

**Costs:** $0 cash (OFL font, all audio synthesized in code, no paid tools, no ads bought). Time: about 10 days of agent work. Any later spend (for example paid user acquisition) needs an investment case.

**Opportunity cost:** those 10 days of build time could go elsewhere. The Ramadan pack has the hard date and runs in its own thread in parallel, so it is not delayed by this game; the real cost is agent capacity, which is not the bottleneck today.

## 5. Distribution and marketing
1. **CrazyGames organic traffic** (launch): new games get exposure to a test segment in Basic Launch; Full Launch brings the wider audience. What we control: thumbnail and title (click-through is now a launch metric), instant start (conversion), and retention (D1, play time).
2. **More portals** after Full Launch or a passed gate: Playgama, GameDistribution, then a Poki application. Same build, more plays, different shares.
3. **Short video:** 10 to 20 s clips of real gameplay (near misses, hard levels, star runs) on TikTok and YouTube Shorts. YouTube is already CrazyGames' top social referrer ([Similarweb](https://www.similarweb.com/website/crazygames.com/)). Needs an O Games TikTok account once live.
4. **Communities:** one launch post each in Reddit r/WebGames and CrazyGames' developer showcase, within their rules. Reddit is CrazyGames' second social referrer (same source).
5. **Later legs, only after the gate:** mobile version (stores) and seasonal variants (Ramadan, Valentine's), reusing the engine.

## 6. Plan and gates
| When | Step | Done when |
| --- | --- | --- |
| 7 Dec (done) | Research, quality bar, 3 prototypes, blind Auditor pick, first full build | Build runs: 45 levels, skins, endless, SDK |
| 8 to 12 Dec | Level tuning with the solver, polish, saves, ads, tests | Every level proven clearable with 3 stars; e2e tests pass |
| 12 to 15 Dec | Two clean-context playtests, fixes, 3 thumbnails blind-tested | No bug in 15 minutes; a new player clears 1-1 unaided |
| 16 Dec | Auditor release gate | SHIP |
| 18 Dec | Submit to CrazyGames | Submitted |
| QA + 7 to 21 days | Basic Launch | Metrics read |

**Gate:**
- Succeed: Full Launch, or 2 of 4: D1 at least 10%, average play time at least 10 min, conversion at least 80%, CTR in the top 20% of its category. These four are CrazyGames' own "strong game" ranges ([basic launch metrics](https://docs.crazygames.com/resources/basic-launch-metrics/)).
- One retry: exactly 1 of the 4 met, or none met with D1 between 5% and 10%, or a fixable QA rejection.
- Kill: D1 under 5%, a second miss after the retry, two QA rejections, or under 500 plays by day 21. These kill thresholds are our judgment, not CrazyGames rules.

## 7. Risks
| Risk | Likelihood (our judgment) | Mitigation |
| --- | --- | --- |
| Low click-through in a crowded catalogue | High | Blind-tested thumbnails, clear title, iterate on the store page |
| Niche ceiling: orbit games have not produced a hit | Medium | Difficulty curve and content depth aimed at the 10-min play-time bar; endless mode for replay |
| QA calls it unoriginal or too simple | Low to medium | Distinct mechanics and art; 45 hand-made levels; fix and resubmit once |
| Revenue per play lower than assumed | Medium | Gate on engagement first; add portals only after |
| AI-made game flood lowers trust in new titles | Medium | Human QA on CrazyGames rewards quality, which is our rule |
| Dependency on one portal | High at launch | Portal-agnostic build; other portals after the gate |
| Account, KYC and payouts in Feras's name | Certain | Only identity steps go to Feras, batched through the GM |
| QA turnaround unknown (not published) | Medium | Submit on time; plan the read for late January |
| CrazyGames AI-content policy unknown (none published) | Low | Human-directed design, original levels and art; no AI-generated assets in the game |
