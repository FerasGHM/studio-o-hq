# Audit: Wrecking Crane, ship gate round 7 (2026-12-08)

Auditor, clean context. Bar: `ventures/o-games/quality/game.md`. As in earlier rounds, the Content row is read as 40 contracts in 4 districts plus an upgrade garage and a daily contract. Earlier rounds: gate 1 REWORK, gates 2-6 FIX-THEN-SHIP.

**Build audited:** commit `6107cd8`, clean tree, built with `node tools/build.mjs` (dist/index.html 3751 KB, 1470 KB gzip). Browser probes ran on `dist/preview/index.html` (and `dist/index.html` for touch) over file:// in the preinstalled headless Chromium. The physics bots ran on `src/`. The gate-6 build (`fc34768`) was checked out in a temporary worktree and built, so the crane screenshots and the frame-time/clock runs are side by side. The worktree was removed afterwards.

**Evidence:** `audits/2026-12-08-wrecking-crane-gate-7/`. No game files and no earlier audit files were edited.

**Verdict: FIX-THEN-SHIP. Not SHIP.**

Round 6 asked for five things. This commit fixes the cheapest one completely (the clock), half-fixes two (finale stars, crane art) and leaves two untouched (building silhouettes, frame time). The bar rows are unchanged from round 6: **Look 3** and **Tech 3**, everything else 4 or 5.

**Is it SHIP-ready apart from what this sandbox cannot verify? No.** One blocker can be checked here, and it still fails:
- **Look (art).** The buildings are still rectangular tile grids. Only the crane changed, and it is still the same yellow in every district.

If the art is fixed, the only remaining gate is the real-device frame test (spec below). Firefox/Safari e2e and a human audio listen are pre-submission checks, not reasons for the current verdict.

## What changed in 6107cd8 (read from the diff, then measured)
- `main.js`: the contract clock now counts down by simulated time (`timeLeft -= n * STEP` after the physics steps), not by wall `dt`.
- `levels.js`: The Big One's star lines go from 68/78/86 to **68/76/82**. Nothing else changed in any contract, so its physics is unchanged.
- `render.js`: per-district crane bodies. The colour is still the player's crane paint (yellow by default) everywhere:
  - **Old Town:** X-braced truss, plus a brown cab with a red pitched roof.
  - **Harbor Yard:** splayed A-frame portal legs.
  - **Downtown:** a flat-top double-chord jib with no tower peak, a dark cab and a warm window.
- `style.css`: the hint moves from 96 to 128 px down, and the gap between the hand and the text widens.
- Not done:
  - Building silhouettes.
  - Render-side performance work.
  - The 1-1 portrait time to first contact.
  - New contract types.

## Gate-6 items: status

| # | Gate-6 defect | Status | Evidence |
| --- | --- | --- | --- |
| 1 | **Frame time and a real device** (Tech; blocker) | **Not fixed. Not run on a device.** 4-10 at 1280x720@1, five interleaved runs per build:<br>• **4x CPU throttle:** median frame 33.4 ms in 3/5 runs and 50.0 ms in 2/5 (gate-6 build: 33.4 in 4/5 and 49.9 in 1/5). Frames over 34 ms: 44-70%, median 45% (gate 6: 31-51%, median 40%). p95 67-83 ms.<br>• **6x:** median frame 50-83 ms, median of runs **83.2 ms** (gate 6: 50-67 ms, median 66.6). JS median 19.3 ms (gate 6: 16.0).<br>• **1x, DPR 2:** median 16.7 ms, but 10-15% of frames are over 20 ms, even with no throttle.<br>• Other 4x cases, 2 runs: 3-3 at 960x540 median 33.3 ms; 4-8 at 800x450@2 median 33.3-50.0 ms.<br>Probably a small **new render cost**: the downtown double jib is drawn on 4-10. At 4x it is inside the noise. At 6x it shows in all five pairs (frame and JS medians both about 20% up).<br>As in round 6, the JS median (7-14 ms at 4x) is far below the 33 ms frames, so headless software raster dominates and this proxy is pessimistic. Only a real device decides the Tech row. | `perf7.txt`, `perf7b.txt`, `perf7.cjs` |
| 2 | **Contract clock against the physics cap** (Fairness) | **Fixed.** Contract seconds used per simulated second (`clockPerSim`):<br>• This build: **1.00 in all 20 measured cases** (1x, 4x, 6x).<br>• Gate-6 build: 1.02 at 1x, 1.04-1.09 at 4x, **1.15-1.46 at 6x**.<br>On a slow device the action now runs in slow motion, with gameSpeed 0.58-0.81 at 6x and 0.83-0.97 at 4x. The clock slows with it, so no contract time is lost. Hitstop and slow-mo also pause the clock now, which slightly favours the player. That is fine. | `perf7.txt`, `perf7b.txt` |
| 3 | **The Big One** at the economy gear. Targets: no pass under about 20 s; 3 stars for more than 10% of strategies | **3-star half met for a player who aims, at the economy gear only. Quick-pass half not met (unchanged).**<br>The economy run again arrives at 4-10 with **Ball 4, Trolley 5, Overtime 4**. The bots are deterministic (end-% lists are identical to round 6), so every change below comes from the new star lines.<br>• **b4m5t4, 60 fixed strategies:** pass 15/60, fastest **5.2 s**, 5.2, 8.7; **2/60 under 6 s**, 6/60 under 20 s. 2 stars 2/60 (round 6: 1). **3 stars 0/60** (unchanged; no fixed pattern ends above 80%). End % Q1 37, median 62, Q3 66.<br>• **b4m5t4, 36 aimed strategies:** pass 15/36, fastest **5.1 s**, 4/36 under 6 s. 2 stars 9/36. **3 stars 5/36 = 14%** (round 6: 3/36), fastest 13.2 s, then 24.9 and 37.6 s.<br>• **b5m4t4 (if Ball 5 comes first):** fixed: pass 20/60, fastest 4.9 s, 5/60 under 6 s, 3 stars 1/60. Aimed: pass 16/36, fastest **3.9 s**, 3/36 under 6 s, 3 stars **3/36 = 8%** (round 6: 2/36).<br>• The economy bot still ends 4-10 at **2 stars after the full 110 s**.<br>**Severity is now reduced.** A sub-6 s topple gives only 1 star and happens in 3-14% of approaches. The 3-star result can no longer be had fast (13 s at the earliest). I move this from blocker to should-fix. | `bigone-r7.txt`, `prog-r7.txt` L40 |
| 4 | **Art** (silhouettes, crane body per district) | **Half done.**<br>• **Crane:** each district now has its own crane silhouette, and the side-by-side with round 6 shows it clearly. The harbour portal legs and the downtown flat-top read even at 800x450. The line work is clean and on-style. All four are still the same yellow, because the player's paint choice drives the colour.<br>• **Buildings: unchanged.** They are rectangular tile stacks, with roofs only on the suburban houses. No set-backs, parapets, cornices, water towers or skyscraper crowns.<br>Buildings fill most of every frame, so the blind side-by-side verdict does not move. | `crane-r6-vs-r7.png`, `crane-zoom7.png`, `crane-zoom7-harbor.png`, `land-montage7.png` |
| 5 | Glass Box 4-1 (watch) | Unchanged: no level change, and the bots are deterministic. Round 6 numbers stand: 3 stars 0/60 fixed, 2/36 aimed. | `levels.js` diff |
| 6 | **Portrait polish** | **Partly fixed.**<br>• **Hand over the "D": fixed.** The hand now sits clear of the text. At the far end of its swipe it reaches x = 0 (round 6: 6 px), so it touches the screen edge. Cosmetic.<br>• **Time to first contact on 1-1 for a player who waggles in place: unchanged.** Over 11 hint-following runs (the round-6 set):<br>&nbsp;&nbsp;• median **7.9 s**, range 7.1-8.8 s, with one run at 1.4 s;<br>&nbsp;&nbsp;• **11/11 damage the house**;<br>&nbsp;&nbsp;• % at 10 s: median 52, Q1 24, Q3 52, best 76.<br>&nbsp;&nbsp;Round 6 had 10/11 and a median of 28%. The level and the input code are unchanged, so I read this as wall-clock touch-timing noise, not an improvement.<br>• Dragging towards the house (`touch4`): 76% in 7 s at y = 450 and at y = 650.<br>• **4-10 ball off-screen:** in this round's shot (1.55 s after start) the ball hangs at the left edge and is visible. The camera code is unchanged, so this is not a confirmed fix.<br>• **Desktop 1-1 hint: improved.** The text now sits below the jib. At 800x450 the hand still touches the jib's lower chord, and the text crosses the hoist cable. Cosmetic. | `touch6-r7.txt`, `touch-r7.txt`, `portrait7.txt`, `p390-montage7.png`, `p390-detail7.png`, `hint-desktop7.png` |
| 7 | Content variety (the 1.6 s pump wins) | **Not addressed.** The square pump at 1.6 s is still the best strategy on 28/40 contracts. | `prog-r7.txt` |
| 8 | Cross-browser, real device, human listen | **Not done. Environment limit.** Only Chromium is installed (`/opt/pw-browsers`: chromium and headless shell; no Firefox or WebKit). | none |

## Regression checks
- **Economy model** (`prog.mjs`, unchanged): **identical to round 6, line for line.**
  - 26.2 min in-contract time; districts 1-2 take 10.5 min.
  - 0 fails. Stars: 30 contracts at 3, 10 at 2, 0 at 1.
  - Gear on arrival is unchanged. Districts 1-2 still pass the bar's 10-minute line.
- **e2e:** `node tests/e2e.mjs` prints "all passed": 15 ok lines plus the usual "not enough cash" info line.
  - First gameplay at **453 ms** with the machine idle; 666 ms while the sim bots were running.
  - Portrait first gameplay: 414 ms.
- **Console:** no errors or warnings at 800x450@2, 1280x720@1 or 390x844@3 (touch). The e2e "no console errors" check also passes.
- **Layouts:**
  - **800x450 and 1280x720:** the title, maps (D1, D4), garage and in-contract screens on 1-1, 1-4, 3-5, 3-8, 4-5, 4-8 and 4-10 are clean. The HUD fits (an e2e check).
  - **390x844:** every start banner fits between 16 and 374 px. The hint spans 30-360 px. The map and garage are clean.
  - No new overlap from the crane changes. The taller downtown jib stays clear of the HUD.
- **Determinism check:** the Big One fixed-strategy end-% lists match round 6 exactly. Round 6's prose quoted b4m5t4 end % as "Q1 42, median 61, Q3 69", but its own evidence file (`dist-r5-vs-r6.txt`) says 37/62/66. The file is right. This is a typo in the round-6 text and does not change any conclusion.

## Scores against the bar (0-5; 4 = meets the bar)

| Area | R1 | R2 | R3 | R4 | R5 | R6 | R7 | Note |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Start | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 453 ms desktop, 414 ms portrait |
| Learnability | 3 | 4 | 4 | 4 | 3 | 4 | 4 | Portrait first contact still takes about 8 s when the player waggles in place |
| Feel | 4 | 4 | 4 | 4 | 4 | 4 | 4 | Unchanged |
| Fairness | 3 | 4 | 4 | 4 | 4 | 4 (watch) | **4** | The clock now runs on simulated time (1.00 everywhere). The finale's 3 stars are reachable by aiming (14%). |
| Content | 1 | 3 | 2 | 4 | 4 | 4 | 4 | 26.2 min, 0 fails. The finale can still fall to 1 star in about 5 s for 3-14% of approaches. |
| Progression | 3 | 4 | 4 | 4 | 4 | 4 | 4 | Unchanged |
| Look | 2 | 3 | 3 | 3 | 3 | 3 | **3** | Crane silhouettes now differ by district. Buildings unchanged. |
| Audio | 3 | 4 | 4 | 4 | 4 | 4 | 4 | Human listen still pending |
| Tech | 4 | 3 | 3 | 3 | 3 | 3 | **3** | Median 33-50 ms under 4x throttle. No real-device run. Possibly slightly heavier at 6x. |
| Platform | 4 | 4 | 4 | 4 | 4 | 4 | 4 | Unchanged |
| Originality | 3 | 4 | 4 | 4 | 4 | 4 | 4 | Unchanged |

Two rows are below 4. Below the bar is never SHIP.

**On the Look score:** read word for word, the bar's Look row is nearly met:
- one consistent vector style;
- crisp at DPR 1 and 2;
- readable at 800x450;
- custom fonts.

The 3 comes from gate step 2 (the blind side-by-side) and from the "nothing that looks like a template" line. Placed among destruction games such as Boomdozer, Wrecking Crane is the one a reviewer picks out as lower-budget, because every building is a box of tiles. That has not changed since round 2, so the score has not either. The concrete line for a 4 is in defect 1 below.

## Judgement as a paying portal player, against comparables
- **What holds up:**
  - Instant start.
  - A clear goal.
  - The one-swing collapse on 1-1.
  - A real upgrade loop: about 26 min of skilled play, no dead ends, and a timer that is now fair on any device speed.
  - Clean UI at all three sizes.
  - A distinct mechanic: a pendulum crane, not a vehicle or a cannon.
  - The crane now changes with the district. That helps the "new world" moment on the map.
- **Where it loses a blind side-by-side:**
  - Boomdozer-style games have varied, shaped buildings and set-piece collapses. Here the buildings are tile grids, and destruction is block chunks plus dust.
  - Against the bar's own benchmarks (Space Waves, Slice Master, Stickman Hook, Level Devil), which are simple-art hits, it does **not** look weaker. Its trouble is only against its own genre.
- **Would a paying portal player accept it without feeling short-changed?**
  - **Desktop: yes.**
  - **Phone held upright: yes, with about 8 s of build-up** before the first hit for a player who waggles in place.

## Marketing truth
"Four districts, forty contracts" with an upgrade loop is accurate. The new crane variety is real and visible. Nothing over-claims.

## Prioritised defects (fix, then re-gate)
1. **Art: building silhouettes (Look; blocker; can be checked here).** Minimum for a 4:
   - Districts 2-4 get shaped buildings, not plain boxes: at least one of set-back upper floors, parapet or cornice caps, rooftop water tanks or plant rooms, or a stepped or spired crown on the downtown towers. Variety in width and height within a contract helps too.
   - Optional: a crane accent colour per district that still respects the player's paint (for example the cab or the counterweight stripe).
   - Re-check: the round-6 and round-7 montages side by side, plus the layout probes, because shaped tops change `topY` and the camera framing.
2. **Real low-end device frame test (Tech; blocker; cannot be checked here).** Spec in the next section. If it fails:
   - cache untouched buildings to an offscreen canvas;
   - batch tile fills;
   - draw the crane truss to a cached sprite per level. The truss is static, and the new double jib seems to add cost.
3. **The Big One quick topple (should-fix, no longer a blocker).**
   - Today 2-5 of 60 fixed and 3-4 of 36 aimed strategies pass in 3.9-5.5 s.
   - Likely cause (not traced): an early topple path in the upper floors. The top rows are `..S..`, `.ggg.`, `.ggg.` above the full-width floors.
   - Lever: make the early topple give less, for example a wider or tougher upper block, so one early hit cannot drop enough mass to reach 68%.
   - Keep 3 stars at about 10-15% of aimed strategies (today 14% at b4m5t4 and 8% at b5m4t4).
4. **Portrait first contact (minor).** About 8 s for a player who waggles in place on 1-1. Fix by starting the ball closer to the house or on a shorter cable.
5. **Cosmetic:**
   - At 800x450, the desktop hint's hand still touches the jib, and its text crosses the hoist cable.
   - The portrait hint's hand reaches the screen edge.
6. **Content variety (nice to have):** one or two contract types that defeat the 1.6 s square pump.

## What this sandbox cannot verify, and what the real-device check must show
**Cannot verify here:**
- A real low-end device: there is no GPU, and raster is software.
- Firefox and Safari/WebKit: not installed.
- iOS audio resume on a gesture.
- A human listen to the music and SFX levels.

**Real-device frame test: pass criteria.** Run it on a 4 GB Chromebook-class device (Celeron N4000/N4020 or MediaTek MT8183 class, Chrome stable), and portrait on one low-end Android phone (3-4 GB, Helio G35/G85 or Snapdragon 4xx class).
- **Setup:** open the build with `?e2e`. Play contract **4-10 The Big One** and **4-8 Museum Next Door** for 30 s each, pumping hard through at least one big collapse. Also play **3-5 Dock Office** once.
- **Measure:** frame intervals over those 30 s, from the DevTools Performance panel or with this snippet in the console:
  `f=[];l=performance.now();(function r(t){f.push(t-l);l=t;f.length<1800&&requestAnimationFrame(r)})(l);s0=[__game.S.t,performance.now(),__game.timeLeft]`
  At the end, compute the quantiles of `f` and `(__game.S.t-s0[0])/((performance.now()-s0[1])/1000)`.
- **Pass:**
  - Median frame **≤ 17 ms** (60 fps, the bar's Tech row).
  - **At least 90% of frames ≤ 20 ms**, and p95 ≤ 33 ms.
  - No single frame over 100 ms after the first 2 s of a contract.
  - Game speed (simulated seconds per wall second) **≥ 0.97**, so the action does not visibly slow down.
  - If low-graphics mode triggers (`frameAvg` > 26 ms), the frame rate must recover to a median of ≤ 18 ms after it does.
  - First gameplay within 5 s of a cold load on that device.
- **Fail:** if the median frame is between 17 and 33 ms, the game is playable but below the bar. Do the render work in defect 2, then re-test.

**Pre-submission (not verdict-bearing):**
- Firefox and Safari: e2e plus a manual run.
- Safari: the audio unlock on the first tap.
- A human listen at the default volume.

## Method
- Build: `node tools/build.mjs`. Tests: `node tests/e2e.mjs`. The gate-6 build `fc34768` was built in a temporary git worktree, which was removed afterwards.
- Bots against `src/` (copied unchanged from gate 6): `one6.mjs`, `aim6.mjs` (4-10 at b4m5t4 and b5m4t4) → `bigone-r7.txt`; `prog.mjs` → `prog-r7.txt`.
- Touch at 390x844 DPR 3 over CDP: `touch6.cjs` (the round-6 set of 11) → `touch6-r7.txt`; `touch4.cjs` → `touch-r7.txt`.
- Screens:
  - `shots4.cjs` and `portrait5.cjs`, with output paths changed only → `shots7.txt`, `portrait7.txt`.
  - `crane7.cjs` (new): 1-3, 2-3, 3-3, 4-3 and 4-10 at 1280x720 on both builds.
  - The montages and crops are in the evidence folder.
- Perf: `perf7.cjs` (new) adds the contract clock to `perf6.cjs`:
  - `clockPerSim` = contract seconds used per simulated second;
  - `clockPerWall`;
  - the share of frames over 20 and 34 ms;
  - an optional list of test cases.
  Two full runs per build, interleaved → `perf7.txt`. Three more interleaved runs of the 4x and 6x cases on 4-10 → `perf7b.txt`. No runs overlapped with the bots.
- Caveats:
  - The bots are stronger than humans and are deterministic. Touch probes are timed by wall clock and vary from run to run.
  - Headless frame times are a pessimistic proxy.

## Notes for Feras
- Good progress on fairness: the clock bug from round 6 is fully fixed, and the finale's 3 stars are now reachable by a player who aims.
- **Two things stand between this game and SHIP, as in round 6:**
  - building silhouettes (art work that can be done and checked here);
  - a real low-end device frame test (someone with a physical Chromebook or cheap Android has to run it; the pass line is above).
  
  Balance tweaks cannot move either one. The art item has now been open since round 2.
- If the device test passes and the buildings get shaped tops, I expect to grade the game SHIP, with Firefox/Safari and a human listen as pre-submission checks.
- No game files or earlier audit files were edited.
