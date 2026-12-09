# Audit: Wrecking Crane, ship gate round 5 (2026-12-08)

Auditor, clean context. Bar: `ventures/o-games/quality/game.md`. As in earlier rounds, the Content row is read as 40 contracts in 4 districts plus an upgrade garage and a daily contract. Earlier rounds: gate 1 REWORK, gates 2, 3 and 4 FIX-THEN-SHIP.

**Build audited:** commit `e71e03a`, clean tree, built with `node tools/build.mjs` (dist/index.html 3750 KB, 1470 KB gzip). Visual probes ran on `dist/preview/index.html` over file://, and the physics bots ran on `src/`.

**Evidence:** `audits/2026-12-08-wrecking-crane-gate-5/`. No game files and no earlier audit files were edited. The gate-4 folder is unchanged since `212bc6b`.

**Verdict: FIX-THEN-SHIP. Not SHIP.**

Round 4 listed two blockers. Both moved, and neither is closed:

1. **Finale.** "The Big One" is harder on average, but at the gear the economy hands the player (Ball 5, Trolley 4) it still passes in **4.6 s** (6 of 60 strategies pass in under 6 s). Three stars went from 2/60 strategies to **1/60, at 58 s**, so it is still luck-gated. "Glass Box" (4-1) is now *easier* to 3-star: **3.4 s** (round 4: 4.2 s).
2. **Portrait.** The banner and the framing are fixed. But the new tutorial hint says "Drag left and right to swing", and that exact input still demolishes **0% of 1-1** in every one of 6 browser touch runs (7-10 s each).
   - Round 4's hint at least mentioned "down", which is what works.
   - So the first instruction a phone player sees is now the one that fails.

Would a paying portal player accept it without feeling short-changed?
- **Desktop: nearly.** It is the same as round 4. Districts 1-3 resist well, and the finale can still fall in about 5 s on a good swing.
- **Phone held upright: not yet.** It looks right now: the banner fits and the house is in frame. But a new player who follows the on-screen instruction makes no progress on the tutorial contract.

## What changed in e71e03a (read from the diff, then measured)
- `levels.js`:
  - The Big One: the bottom gas-tank row `gxgxg` is replaced by steel (`cscsc` / `scccs`). Star thresholds change from 60/78/88 to 65/76/84.
  - Glass Box: two more rows, with steel in them. Thresholds change from 55/78/92 to 55/74/86.
  - **All 40 contracts:** the ball now starts 2.4 m left of the site (when that spot is clear), hanging at the upper middle of the site.
  - Protected gable neighbours in districts 3-4 lose their gable (flat roof).
- `render.js`:
  - Portrait camera: at least 9 m across (was 13), and it now leans 65% towards the site and clamps so the site stays on screen when it fits.
  - A crane base per district: crawler tracks, stone ballast, dock rail, or a city pad. Downtown gets aviation lights and the harbour gets a flag on the jib apex.
- `main.js`:
  - The map sits on a painted skyline panorama.
  - The hint changes from "Drag sideways and down to swing" to "Drag left and right to swing".
- `style.css`: the banner and the hint can now wrap (max-width 92vw / 90vw).
- Not done:
  - No frame-time work.
  - No building-silhouette variety.
  - No new contract types.

## Round-4 items: status

| # | Round-4 defect | Status | Evidence |
| --- | --- | --- | --- |
| 1 | **The Big One** passes in about 4 s at the economy's gear; 3 stars at 2/60 strategies. Target: a pass needs more than 30 s, and 3 stars is reachable on purpose. | **Partly fixed. Still a blocker.**<br>The economy now arrives at 4-10 with **Ball 5, Trolley 4, Overtime 4** (round 4: Ball 4, Trolley 5), because Ball 5 is affordable after 4-7. Results over 60 strategies:<br>• Held gear b5m4t4: pass 22/60, **fastest 4.6 s**, 5.4, 5.4, 5.5, 5.5; median 22.3 s. 3 stars **1/60 at 57.9 s**.<br>• b4m5t4 (round 4's gear): pass 14/60 (round 4: 38/60), **fastest 3.7 s**, 3.7, 4.1; median 18.8 s (round 4: 4.3 s). 3 stars 0/60 (round 4: 2/60).<br>• b4m4t4: pass 20/60, fastest 4.8 s; 3 stars 1/60 at 76 s.<br>The end-of-run % is bunched just under the 65% pass line (dozens of strategies end at 55-64%). So the result is mostly decided by whether the tower happens to topple, not by skill. The median is up, but a sub-5 s pass is still a common outcome, and 3 stars is still luck. | `one-l40-held.txt`, `one-l40-l31.txt`, `prog-r5.txt` |
| 1b | **Glass Box** (4-1) passes in 2.6 s | **Not fixed, slightly worse.** At the held gear (b4m4t3): pass 42/60, fastest 2.7 s, median 3.8 s. 3 stars **8/60, fastest 3.4 s** (round 4: 4/60, 4.2 s). The economy run also 3-stars it in 3.4 s. Lowering the 3-star line from 92 to 86 outweighed the extra steel rows. | `one-l31-held.txt`, `prog-r5.txt` L31 |
| 2a | Portrait start banner clipped (-10 to 400 px of 390) | **Fixed.** "Swing into the house" wraps onto two lines, 16-374 px at rest (t = 450 ms). Every banner tested at 1-5, 1-9, 2-1, 3-1, 3-5, 4-1 and 4-10 sits inside 16-374 px. | `portrait5.txt`, `p390-l1-banner-450.png` |
| 2b | Portrait framing: 1-1 house off the right edge, top 40% sky | **Fixed for 1-1.** The house is fully on screen (site at 65-325 px of 390). The crane top is at 170 px, so the dead sky above the jib is about 20% of the screen, and the band between the jib and the roof is swing space. New, minor: the ball starts with its centre at -39 px, half off the left edge, with the cable out of view. Wide sites (3-1, 3-5, 4-10) still overflow the width and rely on the follow camera; that is acceptable. | `p390-l1-first.png`, `p390-montage.png` |
| 2c | Sideways-only drag scores 0% on 1-1 | **Not fixed. Now the hint tells the player to do it.**<br>The ball now starts at 3.2 m (the house is 4.1 m to the ridge). A sideways drag drags it onto the roof and eave at under 3.2 m/s: no counted hit, cracks only.<br>Browser CDP touch at 390x844, sideways only, **6 of 6 runs on 1-1 end at 0%**:<br>• Round-4 script at y = 450 and y = 650, 7 s.<br>• Centre-start sines at 100, 150 and 170 px amplitude and 2, 1.5 and 2 s periods, plus 120 px at 1.2 s from y = 650, 10 s each.<br>With a downward component the drag still reaches 72% in 7 s.<br>In the sim, sideways-only play at gear 0 (fixed start length, 120 patterns) passes 1-1 in **22/120 within the 40 s timer**. 1-2 and 1-5 do work sideways-only in the browser (30% and 45% in 10 s). | `touch5.txt`, `touch6.txt`, `side.txt`, `t4-l1-y450-end.png` |
| 2d | Hint hand swipes off-screen | **Fixed.** The hint spans 36-354 px. The hand's leftmost point over the swipe is 7 px. Cosmetic: the hand covers the "D" of "Drag" for part of the swipe. | `p390-l1-banner-450.png`, `portrait5.txt` |
| 3 | Art direction | **Partly done.**<br>• Each district's crane now has its own base. The mast, cab and jib are the same yellow truss everywhere, so at a glance it reads as the same crane.<br>• Dock neighbours are now flat-roof sheds with a parapet look, which is distinct.<br>• The map's lower half is a painted district skyline: fixed.<br>• Building silhouettes are still rectangular tile grids: no set-backs, parapets or water towers.<br>• In a blind lineup next to Boomdozer, it is still picked out as the simpler-looking game. | `land-montage.png`, `land2.png`, `map-d4-800.png` |
| 4 | Frame time under 4x CPU throttle | **Not fixed. 4-10 is slightly worse.** Two runs of the round-3/4 script:<br>• 4-10 at 1280x720@1: median 33.3 ms, p95 83 ms (round 4: 50 ms), JS p95 31.5-31.8 ms (round 4: 17.7 ms). The finale now has more surviving blocks.<br>• 4-3 at 960x540: median 33.3 ms (round 4: 16.7 ms).<br>• 4-8 at 800x450@2: median 33.3 ms.<br>• At 1x CPU, 4-10 at 1280x720@2 holds a 16.7 ms median. | `perf5.txt` |
| 5 | Content variety and spikes | **Not addressed.** No new contract types; the 1.6 s square pump still wins most best runs. A new spike: in the economy run, 4-8 "Museum Next Door" drops from 3 stars in 30.9 s (round 4) to **1 star at the full 90 s**. Over 60 strategies at Ball 4 or Ball 5, it passes in about 4 s but **0/60 reach 3 stars**. | `prog-r4-vs-r5.txt`, `one-l38.txt` |
| 6 | Cross-browser, real device, human listen | Not done. Environment limit. | none |

## Regression checks
- **Economy model** (`prog.mjs`, unchanged from gate 4, best of 60 strategies, results() cash, tierCap, greedy buying), all 40 contracts:
  - **25.9 min** in-contract time (round 4: 21.6 min). **10.4 min** for districts 1-2 (round 4: 8.8 min).
  - 0 contracts failed. Stars: 30 contracts at 3, 9 at 2, 1 at 1 (round 4: 33/40 3-starred).
  - The ball-start change moved times on many contracts. 1-10 went from 32.7 to 61.3 s, 4-5 from 9.1 to 53.1 s, and 4-7 from 49.8 to 12.3 s. Nothing collapsed to trivial, except 4-1 (above).
  - Gear on arrival is unchanged: Ball/Trolley at tier d in district d.
  - Side-by-side table: `prog-r4-vs-r5.txt`.
- **1-1 at gear 0, mouse or bot:** pass 30/60 strategies (round 4: 27/60), 3 stars 5/60. Unchanged.
- **e2e:** `node tests/e2e.mjs` prints "all passed": 15 ok lines plus one info line ("not enough cash for an upgrade yet"). First gameplay at 508 ms.
- **Console:** no errors or warnings at 800x450@2, 1280x720@1 or 390x844@3 (touch).
- **Layouts:** 800x450 and 1280x720 title, maps, garage and in-contract screens are clean, and the HUD fits. At 390x844, gameplay starts in 543 ms. Cosmetic: on desktop 1-1 the hint text sits on top of the jib truss.

## Scores against the bar (0-5; 4 = meets the bar)

| Area | R1 | R2 | R3 | R4 | R5 | Note |
| --- | --- | --- | --- | --- | --- | --- |
| Start | 5 | 5 | 5 | 5 | 5 | 508 ms desktop, 543 ms portrait |
| Learnability | 3 | 4 | 4 | 4 | **3** | Desktop is clear. Portrait: the hint ("Drag left and right") describes an input that does nothing on 1-1. |
| Feel | 4 | 4 | 4 | 4 | 4 | Unchanged |
| Fairness | 3 | 4 | 4 | 4 | 4 | The finale and 4-8 have 3-star lines that look luck-gated (1/60 and 0/60). Watch this. |
| Content | 1 | 3 | 2 | 4 | 4 | 25.9 min bot time; finale and 4-1 still fall in about 3-5 s |
| Progression | 3 | 4 | 4 | 4 | 4 | Unchanged |
| Look | 2 | 3 | 3 | 3 | **3** (better) | Portrait banner and framing fixed, map skyline, crane bases. Silhouettes and the crane body are unchanged. |
| Audio | 3 | 4 | 4 | 4 | 4 | Human listen still pending |
| Tech | 4 | 3 | 3 | 3 | 3 | 33 ms median under 4x throttle; no real-device run |
| Platform | 4 | 4 | 4 | 4 | 4 | Unchanged |
| Originality | 3 | 4 | 4 | 4 | 4 | Unchanged |

Two rows are below 4 and both are mobile-facing: Learnability on portrait and Tech frame time. Look is at 3. Below the bar is never SHIP.

## Marketing truth
"Four districts, forty contracts" with an upgrade loop is accurate. Nothing over-claims.

## Prioritised defects (fix, then re-gate)
1. **Portrait 1-1 tutorial (Learnability; blocker, cheap).** The hint says "Drag left and right to swing", and that input scores 0% on 1-1 in 6/6 browser touch runs.
   - Either make a sideways drag connect: hang the ball at wall height, below the eave (about 1.5-2 m, not 3.2 m), or lower the cable automatically while dragging on 1-1.
   - Or change the hint back to an instruction that works, within 6 words.
   - Re-run `touch4.cjs 450 1` and `touch6.cjs 450 150 1.5 1`. Both should demolish more than 50% in 10 s.
   - While there, bring the starting ball fully on screen (its centre is at -39 px at 390 wide).
2. **The Big One (Content and Fairness; blocker).** Measure at the gear the economy actually delivers, Ball 5 / Trolley 4 / Overtime 4, not Ball 4 / Trolley 5.
   - Today: pass in 4.6 s (6/60 strategies under 6 s), and 3 stars at 1/60 (57.9 s).
   - Aim for no pass under about 20 s, and 3 stars reachable by more than 10% of strategies. A lower 3-star line or a cleaner topple path are possible levers.
   - Re-run `one5.mjs 40 5 4 4` and `40 4 5 4`.
3. **Glass Box 4-1 (Content).** 3 stars in 3.4 s at b4m4t3 (8/60 strategies). Raise the 3-star line back towards 90+, or raise `hpK`. An opener can be quick, but not a one-swing 3-star.
4. **4-8 Museum Next Door spike (Fairness).** 0/60 strategies reach 3 stars at Ball 4 or Ball 5, and the economy bot gets 1 star in 90 s. Check whether the new ball start beside the site, between the museums, causes this.
5. **Frame time (Tech).** 4-10 at 720p under 4x throttle: 33 ms median, JS p95 about 32 ms.
   - Pre-render untouched buildings, batch tile draws, and cap the chunk count.
   - Then test on a real low-end Chromebook or Android. That device test is the deciding number.
6. **Art (Look).** This is the round 2-4 list:
   - Varied building silhouettes: set-backs, parapets, water towers.
   - A crane body that differs per district (colour, mast or jib), not only the base.
7. **Content variety (nice to have).** Add one or two contract types that defeat the low 1.6 s pump.

**Pre-submission checks (environment limits, not build defects):**
- Firefox and WebKit e2e, including the Safari audio unlock.
- A human listen to the music and SFX.
- A real low-end device frame test.

## Method
- Build: `node tools/build.mjs`. Tests: `node tests/e2e.mjs`.
- Bots, all against the current `src/`:
  - `prog.mjs` (gate 4, unchanged; 14 min run) → `prog-r5.txt`.
  - `one.mjs` (gate 4, unchanged) and `one5.mjs` (same, plus lists of the fastest 1-star strategies and the end-% distribution).
  - `side.mjs` (new): sideways-only play at a fixed start length, gear 0, 120 patterns.
- Screens:
  - `shots4.cjs` (gate 4, output path only changed): 800x450@2 and 1280x720@1.
  - `portrait5.cjs` (new): 390x844 DPR 3 touch. It measures banner, hint and hand bounding boxes and computes the site's on-screen position with the `fitCamera` formula copied from `render.js`.
- Touch:
  - `touch4.cjs` and `touch5.cjs` (gate 4).
  - `touch6.cjs` (new): sideways-only sine from the screen centre.
  - `touchdiag.cjs`: ball position and speed during the round-4 sideways drag.
- Perf: `perf3.cjs`, the same cases as rounds 3-4, run twice.
- Caveat: the bots are stronger than humans. The conclusions rest on identical round-over-round methods and on short pass times that any player can reach.

## Notes for Feras
- No game files or earlier audit files were edited this round.
- Before this run, `/tmp/g5/shots/` already held probe screenshots in my naming scheme that I did not make (`s-p-l1-first.png`, `t5-l1-y300-end.png`, `combo.png` and others). They suggest the builder re-ran the gate-4 scripts while fixing. That is a healthy practice and does not affect this audit, because every number above comes from my own runs.
