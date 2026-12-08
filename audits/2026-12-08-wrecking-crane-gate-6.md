# Audit: Wrecking Crane, ship gate round 6 (2026-12-08)

Auditor, clean context. Bar: `ventures/o-games/quality/game.md`. As in earlier rounds, the Content row is read as 40 contracts in 4 districts plus an upgrade garage and a daily contract. Earlier rounds: gate 1 REWORK, gates 2-5 FIX-THEN-SHIP.

**Build audited:** commit `fc34768`, clean tree, built with `node tools/build.mjs` (dist/index.html 3750 KB, 1470 KB gzip, unchanged). Browser probes ran on `dist/preview/index.html` and `dist/index.html` over file://. The physics bots ran on `src/`. Every gate-5 balance number was re-measured side by side against the gate-5 build (`e71e03a`, a temporary git worktree, removed afterwards).

**Evidence:** `audits/2026-12-08-wrecking-crane-gate-6/`. No game files and no earlier audit files were edited.

**Verdict: FIX-THEN-SHIP. Not SHIP.**

The phone tutorial blocker from round 5 is closed. Two bar rows are still below 4, and neither has moved in five rounds: **Tech** (frame time, no real-device run) and **Look** (art). The finale moved, but it is still not where round 5 asked:
- A quick-topple pass still exists: **5.2 s** at the gear the economy hands the player.
- Three stars got rarer: **0/60** pattern strategies and **3/36** aimed strategies.

The commit also adds one small new fairness issue: on slow devices the physics now runs slower than the contract timer.

Would a paying portal player accept it without feeling short-changed?
- **Desktop: yes, nearly.** It plays like a finished, polished casual game. The finale is now hard rather than trivial, but it is decided more by luck than by skill.
- **Phone held upright: now acceptable.** The instruction on screen works. A player who only wiggles in place gets the first hit at about 8 s, and one who drags towards the house gets it in about 2 s.
- **Next to Boomdozer-class destruction games, it still looks like the simpler game.** The buildings are flat tile grids, and every district has the same yellow crane.

## What changed in fc34768 (read from the diff, then measured)
- `levels.js`:
  - **1-1:** the ball now hangs at 1.6 m (wall height, below the eave), with `dmgK` 4.5 and `hpK` 0.45. One solid hit takes 52% of the house.
  - **Glass Box:** `hpK` goes from 2.5 to 2.75, and the stars from 55/74/86 to 60/80/92.
  - **Museum Next Door:** the stars go from 55/68/78 to 55/66/74.
  - **The Big One:** `hpK` goes from 1.12 to 1.25, and the stars from 65/76/84 to 68/78/86.
  - **All contracts:** the ball starts 1.9 m left of the site (was 2.4 m).
- `render.js`: the portrait camera shows at least 10 m across (was 9 m), and it includes the starting ball when the ball and the site fit on screen together.
- `main.js`:
  - Touch drag gain in portrait is 2.0 (was 1.35).
  - Physics runs at most **3 steps per frame** (was 5), and the leftover time is dropped.
  - Low-graphics mode can now trigger at DPR 1, and it caps rubble at 70 chunks.
  - **The contract timer still counts wall-clock time.**
- `sim.js`: the chunk cap can now be overridden (`S.maxChunks`).
- Not done:
  - No art changes.
  - No render-side performance work, such as pre-rendering or batching.
  - No new contract types.

## Round-5 items: status

| # | Round-5 defect | Status | Evidence |
| --- | --- | --- | --- |
| 1 | **Portrait 1-1 tutorial.** The hint "Drag left and right to swing" scored 0% in 6/6 touch runs. Target: `touch4 450 1` and `touch6 450 150 1.5 1` both above 50% in 10 s. | **Fixed (target met).**<br>• `touch4` (drag towards the house, then pump): **100%** at y = 450 and at y = 650 in 7 s (round 5: 0% and 0%). The diagnostic re-run reached 76%.<br>• `touch6 450 150 1.5`: **52%** in 10 s, in 3 of 3 repeats (round 5: 0%).<br>• **Distribution over 11 hint-following runs** (sideways only, from screen centre, amplitude 80-200 px, period 1.2-2.5 s, y = 300/450/650): **10/11 damage the house**, and the median is **28% at 10 s** (Q1 24%, Q3 52%, best 76%). One run (200 px at y = 650) stayed at 0%.<br>• **Time to first contact is slow:** a median of **about 8 s** (7.1-8.8 s; one run hit at 1.3 s). Waggling in place swings about the start point, 1.9 m left of the house, on a 9.4 m cable whose natural period is about 6 s. The ball only reaches the house after a few seconds of build-up.<br>• Sim, sideways only at gear 0: 1-star in **72/120** within the 40 s timer (round 5: 22/120).<br>• The starting ball is now fully on screen on 1-1 (it was half off the left edge). | `touch-r6.txt`, `touch6-r6.txt`, `touch7.txt`, `touchdiag6.txt`, `side6.txt`, `p390-montage6.png` |
| 2 | **The Big One** at the economy's gear: pass in 4.6 s, 3 stars 1/60. Target: no pass under about 20 s, and 3 stars for more than 10% of strategies. | **Partly fixed. Still the top balance defect.**<br>This round the economy arrives with **Ball 4, Trolley 5, Overtime 4**. Cash differed, so Trolley 5 was bought before Ball 5. Results at that gear:<br>• 60 fixed strategies: pass **15/60**, fastest **5.2 s**, 5.2, 8.7; **2/60 under 6 s**; time-to-pass Q1 74 s, median: fails. 2 stars 1/60. **3 stars 0/60.** End % Q1 42, median 61, Q3 69 (pass line 68).<br>• 36 aimed strategies (a new bot that re-centres on whatever is left standing): pass 15/36, fastest **5.1 s**, 4/36 under 6 s; **3 stars 3/36 (8%)**, first at 25.7 s.<br>• At round 5's gear (b5m4t4), against the same test on the round-5 build:<br>&nbsp;&nbsp;• pass 20/60 (round 5: 22/60), under 6 s 5/60 (round 5: 7/60), 3 stars 0/60 (1/60).<br>&nbsp;&nbsp;• aimed: 3 stars 2/36 (round 5: 6/36).<br>The finale is harder on average: most approaches now fail. But a 5 s topple still happens in about 3-11% of approaches, and 3 stars is rarer than before. Both of round 5's targets are missed. The economy bot gets 2 stars at the full 110 s. | `econ-gear-r6.txt`, `dist-r5-vs-r6.txt`, `aim-r5-vs-r6.txt`, `prog-r6.txt` L40 |
| 3 | **Glass Box 4-1**: 3 stars in 3.4 s (8/60) | **Fixed.** At b4m4t3: 3 stars **0/60** fixed and **2/36** aimed (fastest 13.7 s). A pass is still quick (fastest 2.6 s; 31/60 under 6 s; median 5.2 s), which is fine for a district opener. **Watch:** 3 stars is now rare (0-6%), and the economy bot gets 2 stars at the full 60 s. | `dist-r5-vs-r6.txt`, `aim-r5-vs-r6.txt` |
| 4 | **4-8 Museum Next Door**: 0/60 three stars, and the economy bot got 1 star in 90 s | **Fixed for a player who aims.**<br>• Fixed-pattern bots max out at 61-67% (2-star line 66), so they cannot show it. The new aimed bot can.<br>• At the economy gear b4m5t4, aimed: pass 24/36 (median 10.0 s), 2 stars 12/36, **3 stars 6/36** (fastest 6.3 s).<br>• At b5m4t4: 3 stars 10/36.<br>• The economy bot now gets **2 stars** (round 5: 1).<br>• About 1 in 4 fixed strategies still fails by knocking down the protected museums. That is the contract's point. | `econ-gear-r6.txt`, `aim-r5-vs-r6.txt`, `prog-r6.txt` L38 |
| 5 | **Frame time** under 4x CPU throttle: 4-10 median 33 ms, JS p95 about 32 ms | **Not fixed. Only the tail improved.** Two runs each:<br>• 4-10 at 1280x720@1, 4x: median **33.3 ms** (unchanged), p95 66.7 ms (round 5: 83), JS p95 17-24 ms (round 5: 31.5).<br>• 4-3 at 960x540, 4x: median 16.7-33.3 ms.<br>• 4-8 at 800x450@2, 4x: median 16.7-33.3 ms.<br>• 1x: 16.7 ms.<br>**New side effect (fairness):** with the 3-step cap, the action slows while the timer keeps wall time. Game speed is **0.94-0.97** at 4x and **0.64-0.82** at 6x (4-10). So a low-end player loses about 5% of the contract clock at 4x and up to about a third at 6x.<br>The JS median is only 7-10 ms while frames take 33 ms, so headless software raster probably dominates. That makes this proxy pessimistic, and a real low-end device is the deciding test. It still has not been run. | `perf6.txt`, `perf6b.txt` |
| 6 | **Art** (silhouettes, crane body per district) | **Not addressed.** The screens are the same as in round 5. The buildings are rectangular tile grids, and the crane body is the same yellow truss in every district. | `land-montage6.png`, `misc-montage6.png` |
| 7 | **Content variety** (the 1.6 s pump wins) | **Not addressed.** The square pump at 1.6 s is still the best strategy on 28 of 40 contracts in the economy run. | `prog-r6.txt` |
| 8 | Cross-browser, real device, human listen | Not done. Environment limit. | none |

## Regression checks
- **Economy model** (`prog.mjs`, unchanged since gate 4; best of 60 strategies, greedy buying under the tier cap), all 40 contracts:
  - **26.2 min** in-contract time (round 5: 25.9). Districts 1-2 took **10.5 min** (round 5: 10.4).
  - **0 failed.** Stars: **30 contracts at 3, 10 at 2, 0 at 1** (round 5: 30/9/1).
  - Gear on arrival in each district is unchanged (Ball/Trolley at tier d in district d). Inside district 4, Trolley 5 now comes before Ball 5.
  - Notable moves:
    - 1-1: 9.4 s → 2.4 s (one swing, as a tutorial should be).
    - 1-4: 2 → 3 stars.
    - 4-1: 3 stars at 3.4 s → 2 stars at 60 s.
    - 4-5: 53.1 s → 3.7 s at 3 stars. A new fast one, but mid-district, so acceptable.
    - 4-8: 1 → 2 stars.
    - 4-10: 3 stars at 57.9 s → 2 stars at 110 s.
  - Table: `prog-r5-vs-r6.txt`.
- **1-1 at gear 0, mouse or bot:** pass 37/60 (round 5: 30/60), 3 stars 19/60 (round 5: 5/60), median time-to-pass 5.5 s.
- **Sideways-only touch on 1-2 and 1-5** (round 5: 30% and 45% at 10 s): this round 0% and 0% at the 10 s cutoff, but 30% and 63% by 15 s. First contact is at about 7.5-8 s in both rounds, so a 10 s cutoff is noisy. I read this as unchanged, not as a regression. In the sim, 1-2 sideways-only reaches 1 star in 30/120 runs (round 5: 19/120). | `touch6-r6.txt`, `touch7-l2l5.txt`, `side6.txt`
- **e2e:** `node tests/e2e.mjs` prints "all passed": 15 ok lines plus the usual "not enough cash" info line. First gameplay at **396 ms**.
- **Console:** no errors or warnings at 800x450@2, 1280x720@1 or 390x844@3 (touch).
- **Layouts:**
  - 800x450 and 1280x720: the title, maps, garage and in-contract screens are clean, and the HUD fits (e2e confirms).
  - 390x844: gameplay starts at 395 ms. Every start banner fits between 16 and 374 px. The garage and map are clean.
  - Cosmetic, unchanged:
    - On desktop 1-1, the hint text sits on the jib truss.
    - On portrait, the hint's hand covers the "D" of "Drag".
    - On wide portrait sites (4-10), the starting ball is half off the left edge.
  - Note: `portrait5.cjs` copies the old `fitCamera` formula (W/9), so its printed site coordinates are stale for this build. The layout conclusions above come from the screenshots, not those numbers.

## Scores against the bar (0-5; 4 = meets the bar)

| Area | R1 | R2 | R3 | R4 | R5 | R6 | Note |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Start | 5 | 5 | 5 | 5 | 5 | 5 | 396 ms desktop, 395 ms portrait |
| Learnability | 3 | 4 | 4 | 4 | 3 | **4** | The portrait hint now works. First contact takes about 8 s when the player waggles in place. |
| Feel | 4 | 4 | 4 | 4 | 4 | 4 | 1-1's one-swing collapse is a good first moment |
| Fairness | 3 | 4 | 4 | 4 | 4 | 4 (watch) | Finale 3 stars is 0-8%. The timer runs faster than the physics on slow devices. |
| Content | 1 | 3 | 2 | 4 | 4 | 4 | 26.2 min bot time, 0 fails. The finale still sometimes falls in about 5 s. |
| Progression | 3 | 4 | 4 | 4 | 4 | 4 | Unchanged |
| Look | 2 | 3 | 3 | 3 | 3 | **3** | Unchanged this round |
| Audio | 3 | 4 | 4 | 4 | 4 | 4 | Human listen still pending |
| Tech | 4 | 3 | 3 | 3 | 3 | **3** | Median 33 ms under 4x throttle. No real-device run. |
| Platform | 4 | 4 | 4 | 4 | 4 | 4 | Unchanged |
| Originality | 3 | 4 | 4 | 4 | 4 | 4 | Unchanged |

Two rows are below 4: Look and Tech. Below the bar is never SHIP.

## Judgement as a paying portal player, against comparables
- **What holds up:**
  - Instant start.
  - A clear goal.
  - A satisfying first swing: the 1-1 house now collapses in one good hit.
  - A real upgrade loop with about 26 minutes of skilled play and no dead ends.
  - Clean UI at every tested size.
  - A distinct mechanic: a pendulum crane rather than a vehicle or a cannon.
- **Where it loses a blind side-by-side** with Boomdozer-style destruction games and the bar's benchmarks:
  - The buildings read as coloured tile grids.
  - One crane design repeats across all four districts.
  - Destruction is limited to block chunks and dust, with no structural "set piece" collapses.
  - A reviewer would pick it out as the lower-budget game. It would not be mistaken for a template, though.
- **Phone:** it is playable now. The only first-minute friction is the build-up of about 8 s before the first hit for a player who waggles in place.

## Marketing truth
"Four districts, forty contracts" with an upgrade loop is accurate. Nothing over-claims.

## Prioritised defects (fix, then re-gate)
1. **Frame time and a real device (Tech; blocker).** This has been open since round 2.
   - Run the game on a real low-end Chromebook or Android phone. The headless 4x proxy is probably pessimistic (JS median 8 ms against a 33 ms frame), so this one test may close the row, or show exactly what to fix.
   - If it fails: pre-render buildings nobody has touched yet, and batch the tile draws.
2. **Contract timer against the physics cap (Fairness; cheap, new in fc34768).**
   - Count `timeLeft` down by simulated time (the steps actually run times STEP), not wall `dt`.
   - Today a slow device loses about 5% of the clock at 4x and up to about 35% at 6x.
   - Re-run `perf6.cjs`: `gameSpeed` should not cost the player clock time.
3. **The Big One (Content and Fairness).** At the economy gear b4m5t4:
   - Today: pass in 5.1-5.2 s for 2/60 fixed and 4/36 aimed strategies; 3 stars 0/60 and 3/36.
   - Targets, unchanged from round 5: no pass under about 20 s, and 3 stars for more than 10% of strategies.
   - Possible levers:
     - Lower the 3-star line back towards 84.
     - Make the early topple path give less: it is the 5 s pass.
   - Re-run `one6.mjs 40 4 5 4`, `aim6.mjs 40 4 5 4` and the same at `5 4 4`.
4. **Art (Look; blocker in effect).** This is the round 2-5 list, untouched:
   - Varied building silhouettes: set-backs, parapets, water towers.
   - A crane body per district: colour, mast or jib.
   - Look has sat at 3 for five rounds. Balance work cannot move it.
5. **Glass Box 4-1 (watch).** 3 stars dropped from 8/60 to 0/60 fixed (2/36 aimed). For a district opener, aim for about 15-25% of aimed strategies, for example a 3-star line near 88.
6. **Portrait polish (minor).**
   - Shorten the time to first contact for a player who waggles in place (about 8 s), for example by starting the 1-1 ball closer to the house or on a shorter cable.
   - Hand icon covers the "D".
   - Ball half off-screen on wide sites.
   - Desktop 1-1 hint sits on the jib.
7. **Content variety (nice to have).** Add one or two contract types that defeat the low 1.6 s pump.

**Pre-submission checks (environment limits, not build defects):**
- Firefox and WebKit e2e, including the Safari audio unlock.
- A human listen to the music and SFX.
- The real-device frame test from item 1.

## Method
- Build: `node tools/build.mjs`. Tests: `node tests/e2e.mjs`.
- Baseline: the gate-5 build `e71e03a` was checked out in a temporary worktree, and the same bots were run on both builds (`G=` env).
- Bots against `src/`:
  - `prog.mjs` (unchanged) → `prog-r6.txt`, `prog-r5-vs-r6.txt`.
  - `one6.mjs` (new): the 60 strategies of gate-5 `one5.mjs`, reporting Q1, median and Q3 of time-to-star over all 60 (fails count as "never"), counts under 6 s and under 20 s, and the end-% distribution.
  - `aim6.mjs` (new): 36 aimed strategies that re-centre the pump and the cable height on the target blocks still standing every swing period. This is closer to a skilled human than the fixed patterns, and it is the only bot that can reveal Museum's 2- and 3-star lines.
  - `side.mjs` (unchanged) → `side6.txt`.
- Touch at 390x844 DPR 3 over CDP:
  - `touch4.cjs`, `touch6.cjs` and `touchdiag.cjs` (unchanged).
  - `touch7.cjs` (new): the touch6 input for 15-20 s, logging % and the trolley and ball positions each second.
- Screens: `shots4.cjs` and `portrait5.cjs` (output path changed only). The montages are in the evidence folder.
- Perf:
  - `perf3.cjs` (unchanged, two runs) → `perf6.txt`.
  - `perf6.cjs` (perf3 plus a 6x case and a sim-time/wall-time `gameSpeed`, two runs) → `perf6b.txt`.
- Caveats:
  - The physics is chaotic, so every balance claim above is a distribution over 60 or 36 strategies, not a single best run.
  - The bots are stronger than humans.
  - The first perf run overlapped with the economy bot. The second and the `perf6b` runs did not, and they agree.

## Notes for Feras
- The cheap fixes are converging: the phone tutorial is closed this round, and Glass Box and Museum are fixed. **What stands between this game and SHIP is now two things that balance tweaks cannot move:**
  - a **real low-end device frame test** (and render work if it fails);
  - an **art pass** on building silhouettes and per-district cranes.
  
  Both have been on the list since round 2.
- The fc34768 physics-step cap trades a stall for slow motion on weak devices, but the clock does not slow with it. It is a one-line fix and should go in with whatever comes next.
- No game files or earlier audit files were edited.
- A temporary git worktree of `e71e03a` was created in `/tmp` for the baseline and removed afterwards.
