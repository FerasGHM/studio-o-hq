# Audit: Wrecking Crane, ship gate round 3 (2026-12-08)

Auditor, clean context. Bar: `ventures/o-games/quality/game.md`. Content row adapted to this game: 40 contracts in 4 districts, an upgrade garage and a daily contract. Earlier rounds: `audits/2026-12-08-wrecking-crane-gate.md` (REWORK) and `audits/2026-12-08-wrecking-crane-gate-2.md` (FIX-THEN-SHIP).

Build audited: game folder at commit `f224e5c` (no uncommitted changes), built with `node tools/build.mjs` (dist/index.html 3747 KB, 1469 KB gzip). Evidence is in `audits/2026-12-08-wrecking-crane-gate-3/` (bot outputs, probe scripts, screenshots). No game files were edited. The build step rewrote `dist/`, as sanctioned.

**Verdict: FIX-THEN-SHIP. Not SHIP.** Content has gone backwards since round 2 and is now the furthest row below the bar.

The round-3 changes did these things:
- **Economy structure fixed.** District tier caps work, and the gear curve is now one tier ahead instead of two.
- **Topple rule fixed.**
- **Portrait input fixed.** Touch is a relative drag and works anywhere on the screen.
- **Smaller gains.** Low-end frame time is better, some neighbour buildings are new, and there is a daily streak.

But the change meant to break the dominant pump has the opposite effect. Reversing the trolley at 55% acceleration makes pumping resonate better. I bisected the three `sim.js` changes against the round-2 source. That one line alone cuts the district-1 mean time to 1 star at gear 0 from 14.5 s to 4.7 s. Every contract is now about 3x faster than in round 2 at the same gear.

My economy model plays the game the way the cash rules allow. A skilled player 3-stars all 40 contracts on the first attempt, with about 4.7 minutes of in-contract time in total. "The Big One" falls in 4 s.

Would a paying portal player accept it without feeling short-changed? **No, not yet.** It looks and feels like a finished game for the first five minutes. Then they run out of game: no contract resists them, and the finale is over in seconds. Boomdozer (8.6 on CrazyGames) holds players with levels that need several tries and a planned approach. Here nothing needs a second try.

## Round-2 items: status

| # | Round-2 defect | Status | Evidence |
| --- | --- | --- | --- |
| 1 | **Economy:** gear arrives about 2 tiers ahead of the district curve | **Structure fixed, but the outcome got worse because contracts got easier.** Upgrade costs are about 2.5x higher, and `tierCap` limits Ball/Trolley to tier 1 + districts open (Overtime/Scrap to districts open). The lock UI works ("Old Town" lock on capped cards). In my model (best of 60 strategies per contract, results() cash formula, greedy buying under tierCap, no daily, no rewarded ads, no replays) the player reaches district d at Ball/Trolley tier d: 2/3/4 for districts 2/3/4. That is one tier ahead of the round-2 target of d-1. The end state is Ball 4, Trolley 5, Overtime 4, Scrap 4, so upgrades now last the whole run (good). **But:** all 40 contracts were 3-starred first try in 4.7 min of in-contract time (D1 0.6 min, D1-D2 1.8 min). "The Big One" takes 4.0 s at the gear actually held, against the target of more than 30 s at max gear. | `prog-r3.txt`, `prog-r3-payfirst.txt`, `garage-capped.png` |
| 2 | Dominant fast bang-bang pump | **Not fixed; regressed.** The 1.6 s period is still chosen in 34/40 best runs at gear 0 (24-35/40 across gears). The new reversal limit (`sim.js`: `acc * 0.55` while reversing) makes every pump faster. Bisect on round-2 source, D1 at gear 0, mean time to 1 star: round 2 14.5 s; + reversal change 4.7 s; + topple change alone 14.5 s; + decal cap alone 14.5 s. A smooth sine input, closer to a human moving a mouse, shows the same thing: D2 at gear 0 passes 6/10 in round 2 and 10/10 now, and 3-stars 0/10 then and 8/10 now. The repo `skillbot` agrees: D1 gear 0 mean time to 1 star 10.8 s in round 2, 4.8 s now. No new contract types were added (top-down floor order, keep the ground floor, high-arc targets). | `bis-*.txt`, `r2-g0-d1.txt`, `sine-r2-g0.txt`, `sine-r3-g0.txt`, `tb-g0..5.txt`, `skillbot-g0.txt` |
| 2b | "Toppled counts as down" | **Fixed well enough.** Upper rows now need to have dropped 0.9 tile while tilted. After 3-star runs on all 40 contracts, only 4 of 113 intact blocks counted as demolished were still upright near their start height. Ground-row tiles still count when tilted. | `upright-g1.txt` |
| 3 | Portrait mobile: framing, touch mapping, HUD size | **Mostly fixed.** Touch is now a relative drag, so the result no longer depends on where the finger is. Trolley tracking was identical at finger y = 250/450/650/780 px on 390x844. A drag with a downward component from the upper half demolished 1-1 100%, 1-5 72% and 1-12 56% in 7 s. The camera zooms to about 13 m wide and follows the trolley. The HUD is larger. **Remaining:** (a) on 1-1 the jib sits at mid-screen and the top 45% is still empty sky; (b) the start banner ("Swing into the house", "Mind where it falls") is clipped off both screen edges; (c) a purely sideways drag leaves the ball above the one-storey house (0% in 7 s), and the hint "Drag to swing the ball" gives no cue to drag down; (d) on first frame the 1-1 house is mostly off the right edge. | `t-portrait-y450-first.png`, `t4-l1-y450-end.png`, `ui-portrait.png`, `touch4.cjs`, `touch5.cjs` |
| 4 | Art direction | **Partly fixed.** New neighbour facades: a blue-board fisherman's shack with porthole and life ring at the docks, and a cream café with a striped awning downtown. Both still wear the suburban green shingled gable roof and flower-box base, so the silhouette is unchanged (`l28-c-800.png`, `l40-b2-1280.png`). Not done: varied building silhouettes (all buildings are still rectangles of 2 x 2.4 m tiles), a per-district crane, and filling the map's empty lower third. Thumbnails are now rendered at 2x, but the contract number still covers the art. | `l25-b2-800.png`, `l28-c-800.png`, `l35-a-1280.png`, `l38-a-800.png`, `l40-b2-1280.png`, `ui-map.png` |
| 5 | Frame time under CPU throttle | **Partly fixed.** There is now an adaptive DPR drop after 8 s of slow frames, and the decal cap went from 420 to 260. Same-session A/B (round-2 source rebuilt in /tmp against this build, 4x CPU throttle, headless software raster): 4-8 at 800x450@2, median 33.4 → 16.7 ms; 4-10 at 1280x720@1, median 33.4 → 33.3 ms, p95 50 ms, JS p95 19.2 → 14.3 ms. 4-3 at 960x540 is unchanged at median 16.7 ms. The target was median 16.7 ms with p95 at most 33 ms; 4-10 at 720p still runs at 30 fps. A real low-end device check is still needed. | `perf3.cjs`, `probes` in this report |
| 6 | Cross-browser | **Not done.** Environment limit: only Chromium is installed here. This is a pre-submission check, not a defect of the build. | none |
| 7a | Label spacing and cash popups under big labels | **Not fixed.** On 4-10, "Nice chain!" and "All targets down!" stack tight, with "+$58" and "+$66" popups drawn through them. | `l40-b2-1280.png` |
| 7b | Daily streak | **Fixed.** The streak increments on consecutive days and shows as "Daily done · N day streak" on the title. Minor: it is not shown on the daily results card. | `main.js` results/showTitle |
| 7c | Human listen on music | **Open.** Environment limit (headless); a pre-submission check. | none |

New minor defect: the end-card Garage button lights up as "affordable" whenever there is cash for the next tier, even when that tier is district-locked. The `affordable` check in `main.js` results() ignores `tierCap`, so the lure leads to a locked card.

## Scores against the bar (0-5; 4 = meets the bar)

| Area | R1 | R2 | R3 | Evidence |
| --- | --- | --- | --- | --- |
| Start | 5 | 5 | 5 | Gameplay in 426 ms (e2e) and about 500-650 ms on the mobile probe. No menu wall. |
| Learnability | 3 | 4 | 4 | Desktop unchanged and clear. Portrait: control now works from anywhere. Two problems: the banner is clipped, and the hint does not show that dragging down lowers the ball, so a sideways-only first attempt does nothing on 1-1. |
| Feel | 4 | 4 | 4 | Hit-stop, shake, dust, crew, interpolation. Big-collapse labels are still cramped. |
| Fairness | 3 | 4 | 4 | Hearts, strike cooldown and gaps unchanged. The topple rule is now honest: 4 of 113 counted blocks were still upright. |
| Content | 1 | 3 | **2** | Regressed. At gear 0, a best-of-30 bot 3-stars district 1 in a mean 7.7 s per contract (round 2: 22.7 s) and passes 39/40 contracts. In the economy model every contract is 3-starred first try, all 40 take 4.7 min of in-contract time, and districts 1-2 take 1.8 min. Allowing a human 3x the bot's time, plus about 10 s of menus per contract, puts districts 1-2 at roughly 8-9 min at most, and that requires a 3-star player. The bar is 10+ min for a good player, with contracts that resist. "The Big One" takes 4 s (target: more than 30 s at max gear). |
| Progression | 3 | 4 | 4 | Tier caps make upgrades last to contract 40, the locks are readable, and the daily has a streak. The end-card garage lure ignores caps (minor). |
| Look | 2 | 3 | 3 | Portrait is much better (zoomed, follows the trolley), but 1-1 is still about 45% sky and the banner is clipped. Art: two new neighbour facades with the old roof. Silhouettes are still tile grids, the crane is still the same in every district, and the map's lower third is still empty. Blind lineup: still picked out as weaker than Boomdozer. |
| Audio | 3 | 4 | 4 | Unchanged. Human listen still pending (environment limit). |
| Tech | 4 | 3 | 3 | e2e 16/16, no console errors. The size budget holds. Throttled frame time is better at DPR 2 but still 30 fps median on 4-10 at 720p. Firefox/Safari not run (environment limit). |
| Platform | 4 | 4 | 4 | Unchanged. |
| Originality | 3 | 4 | 4 | Unchanged. |

## Marketing truth
There is no store copy. The `dist/preview` meta text describes the game as "Four districts, forty contracts" and an upgrade loop. That is true as far as it goes, but the depth it implies is not there yet (see Content). In-game, "Perfect wreck! 100%" is now honest after the topple fix.

## Prioritized remaining defects (fix, then re-gate)
1. **Content difficulty (blocker; this round's regression).**
   - Revert the 0.55 reversal acceleration, or replace it with something that does not reward fast pumping. Options: rope or swing damping on each trolley reversal, a minimum reversal dwell, or limiting how much pendulum energy one trolley stroke can add.
   - Then re-tune per contract until, at the gear the economy delivers, the best-of-30 bot needs 15-30 s to pass and the full timer to 3-star in districts 2-4. "The Big One" should need more than 30 s at max gear.
   - Add the contract types from round 2 that defeat a low pump: top-down floor order, keep the ground floor, high-arc targets.
   - Re-run `tb-g*.txt` and `prog.mjs` from the evidence folder before the next gate. The bisect setup (`tbot-r2.mjs` + `/tmp` copies of the round-2 source) shows how to A/B a single sim change in about 30 s.
2. **Economy (after 1).** The structure is right, but gear lands one tier ahead (tier d in district d). Either change `tierCap` for Ball/Trolley to `districtsOpen()` (drop the `+1`), or raise tiers 2-4 by about 1.5x. Re-check with `prog.mjs`, which models tierCap, results() cash and greedy buying.
3. **Portrait polish (mobile traffic).**
   - Make the start banner fit the width (scale or wrap it).
   - Add a downward arrow to the drag hint on 1-1, or start the ball at house height.
   - Bias the camera lower or zoom further so short sites fill the screen. On 1-1 the jib sits at mid-screen and the house starts mostly off-screen.
4. **Art direction (Look).**
   - Give the dock and downtown neighbours their own roofs: flat or tar-paper for the shed, a parapet or cornice for the café.
   - Vary building silhouettes: set-backs, parapets, water towers, mixed bay widths, distinct ground floors.
   - Add a per-district crane or rig variant.
   - Move the map number off the thumbnail art, and fill the map's empty lower third.
5. **Frame time.** 4-10 at 1280x720 under 4x throttle still has a 33 ms median. Pre-render untouched buildings, batch tile draws, then measure on a real low-end Chromebook or Android.
6. **Polish.**
   - Space out big labels and hide cash popups under them (`l40-b2-1280.png`).
   - Make the end-card Garage highlight respect `tierCap`.
   - Show the streak on the daily results card.

**Pre-submission checks (environment limits, not build defects):**
- Run `tests/e2e.mjs` on Firefox and WebKit, including the Safari audio unlock.
- Get a human listen on the 4 songs and the SFX levels.
- Test on a real low-end device.

## Method and probes
- Build and e2e: `node tools/build.mjs`; `node tests/e2e.mjs` 16/16 pass, first gameplay in 426 ms.
- Screenshots: `tools/ui-shots.cjs`; `tools/shot.cjs` on 1-4, 3-5, 3-8 and 4-8 at 800x450 and on 4-5 and 4-10 at 1280x720; a garage probe with $5000 at district 1.
- Bots:
  - Target-aware bot (`tbot.mjs`: 30 square-wave strategies; stars only count once targets are down) at gears 0-5.
  - Sine-input variant.
  - Repo `skillbot` at gears 0 and 2.
  - Economy model `prog.mjs`: 60 strategies, results() cash, tierCap, greedy buying, two priority orders, identical outcome.
  - Bisect of the three `sim.js` changes on round-2 source.
  - Upright-but-counted probe.
- Touch: 390x844 DPR 3 `isMobile` context with CDP touch.
  - `touch4.cjs`: sideways drag at 4 heights.
  - `touch5.cjs`: drag with a downward component.
- Perf (`perf3.cjs`, 12 s of pumping, rAF interval and JS time, same session for both builds):

| Case | Round-3 build | Round-2 source rebuilt |
| --- | --- | --- |
| 4-10, 1x CPU, 1280x720@2 | med 16.7 / p95 16.8, JS p95 2.7 | med 16.7 / p95 16.8, JS p95 2.6 |
| 4-10, 4x CPU, 1280x720@1 | med 33.3 / p95 50.0, JS p95 14.3 | med 33.4 / p95 50.1, JS p95 19.2 |
| 4-3, 4x CPU, 960x540@1 | med 16.7 / p95 33.4, JS p95 11.9 | med 16.7 / p95 33.4, JS p95 10.6 |
| 4-8, 4x CPU, 800x450@2 | med 16.7 / p95 50.1, JS p95 12.4 | med 33.4 / p95 50.1, JS p95 14.2 |

- Caveat: the bots are stronger than most humans. The finding rests on the same bots giving a 3x speed-up against round 2 with identical methods, not on absolute times alone.
