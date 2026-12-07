# Comet Kip: product plan

Working title (name check before submission). O Games product 1. Owner: studio lead. Updated 7 Dec 2026.

## 1. What it is
A one-tap space game. Kip, a small comet, circles a planet; tap to let go and fly straight along the tangent; cross the next planet's orbit ring to be caught. Reach the flag planet. 45 hand-made levels in 3 worlds (static orbits, then moving planets, pulsing rings and patrol mines, then black holes that bend your path and wormholes), 3 stars per level, 11 unlockable comets, endless mode. Browser, desktop and mobile, 95 KB build.

## 2. Why this is a good product (evidence)
- **The genre wins on the target portal.** One-button skill games with short attempts and many levels are among CrazyGames' biggest titles: Space Waves 248M plays, 8.7 from 6.1M votes; Slice Master 78M; Stickman Hook 574M on Poki ([portal scan](../../research/2026-12-07-portal-scan.md)).
- **What those winners share, we can build:** instant start, one input, 5 to 30 s attempts, a % marker on death, worlds of levels plus cosmetic unlocks, clean vector art. Code, physics and vector art are our strengths; painterly art is not, and this game needs none.
- **Picked blind, not by preference.** Three playable prototypes were scored by the independent Auditor against the benchmarks: this concept 25/35, smash-upgrade 23, trap platformer 18 (rejected as a Level Devil look-alike) ([audit](../../../../audits/2026-12-07-o-games-concept-pick.md)).
- **Different enough to pass QA.** Space Waves is hold-to-rise through corridors; ours is release-timing between orbits, with a character, gravity bends and warps. Orbit-hopping exists as small jam games (itch.io) but there is no polished, level-based version among CrazyGames' leaders that we found.
- **Honest risk:** web-game money comes from hits; most games earn little. That is why the gate below is set before launch and why the engine is built to be re-skinned for the next games.

## 3. How it makes money
- **Ads through the CrazyGames SDK**, revenue shared by CrazyGames. The split is not published; CrazyGames' 2026 jam terms gave developers 60% of ad revenue ([Cinevva guide](https://app.cinevva.com/guides/publish-game-crazygames)). Payout monthly once the balance reaches EUR 100 (wire or PayPal).
  - Midgame video at natural breaks only (level clear, endless game over); the SDK caps these at one per 3 minutes ([CrazyGames monetization guide](https://docs.crazygames.com/resources/ad-monetization-guide/)).
  - Rewarded video, player's choice: revive once per endless run. Highest-paying ad type per the same guide.
  - No banners during play.
- **What a play is worth:** one developer's 8 older games averaged about EUR 1.23 per 1,000 plays on CrazyGames ([source via Cinevva](https://app.cinevva.com/guides/web-game-monetization)). Our assumption until we have our own data: EUR 1 to 3 per 1,000 plays, higher if play time beats 10 minutes.
  - Basic Launch (about 500 to 5,000 plays): near zero revenue; its value is the metrics.
  - A solid Full Launch game (1M plays a year): about EUR 1,000 to 3,000 a year.
  - A hit (tens of millions of plays, like the benchmarks): EUR tens of thousands or more.
- **Second revenue legs (only if the gate passes):** the same build to other portals that pay ad share (Playgama, GameDistribution; Poki by application), then a mobile version with rewarded ads, then themed variants (Ramadan, Valentine's) for seasonal featuring.
- **Cost:** $0 cash so far. Font is OFL, all sound is synthesized in code, no paid tools.

## 4. How we market it
1. **The portal is the main channel.** CrazyGames shows the game to its own players; what we control is click-through and conversion, which are 2 of our 4 gate metrics:
   - Thumbnail and cover: Kip mid-flight with a bright tail between two planets, readable at small size. We make 3 versions and pick by a blind test with clean-context reviewers; if CrazyGames offers thumbnail testing we use it.
   - Title and description: short, verb-first, honest ("Tap to slingshot from orbit to orbit").
   - Conversion: gameplay in under 3 seconds, no menu wall.
2. **Short gameplay clips (organic, $0):** 10 to 20 s vertical clips of real play: near misses, "only 3% pass 3-15", star collections, world reveals. Posted to TikTok and YouTube Shorts, linking to the CrazyGames page. Every frame is real gameplay (charter rule). Needs an O Games TikTok account (Feras, tier 3) once the game is live.
3. **Communities:** one post each on Reddit r/WebGames and the CrazyGames Discord developer showcase at launch, following each community's rules.
4. **Retention as marketing:** daily return reasons (next world, stars toward the next comet, endless best) drive D1, which CrazyGames uses to decide Full Launch.
- Paid ads: none. Only via an investment case if the game passes Full Launch and the numbers show a positive return.

## 5. Plan and gates
| When (Amman/Doha time) | Step | Done when |
| --- | --- | --- |
| 7 Dec | Research, quality bar, 3 prototypes, blind pick | Done |
| 8 to 12 Dec | Full build: engine, 45 levels tuned by solver, art, audio, menus, saves, SDK, endless | Every level proven solvable with 3 stars by the solver in CI; e2e tests pass |
| 12 to 15 Dec | Two clean-context playtests; fix list; thumbnails | No bug in 15 minutes of play; first-time player clears 1-1 without help |
| 16 Dec | Auditor release gate against `quality/game.md` | SHIP |
| 18 Dec | Submit to CrazyGames (developer account in Feras's name; requested through the GM) | Submitted |
| QA + 7 to 21 days | Basic Launch | Metrics read |

**Gate (set before launch, from `ventures/o-games/plan.md`):** succeed if CrazyGames gives Full Launch, or 2 of 4: D1 retention at least 10%, average play time at least 10 min, conversion at least 80%, CTR in the top 20% of its category. Kill if D1 under 5%, or under 500 plays by day 21, or two QA rejections. One retry in between.

Business study with market size, competition and revenue scenarios: [`BUSINESS-STUDY.md`](BUSINESS-STUDY.md).
