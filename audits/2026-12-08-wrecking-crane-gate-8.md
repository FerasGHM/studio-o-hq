# Audit: Wrecking Crane, ship gate round 8 (2026-12-08)

Auditor, clean context. Bar: `ventures/o-games/quality/game.md`. As in earlier rounds, the Content row is read as 40 contracts in 4 districts plus an upgrade garage and a daily contract. Earlier rounds: gate 1 REWORK, gates 2-7 FIX-THEN-SHIP. Baseline: `audits/2026-12-08-wrecking-crane-gate-7.md` and its scripts.

**Build audited:** commit `335df41`, clean tree, built with `node tools/build.mjs` (dist/index.html 3753 KB, 1471 KB gzip; gate 7: 3751 / 1470). Browser probes ran on `dist/preview/index.html` over file:// in the preinstalled headless Chromium. The physics bots ran on `src/`. The gate-7 build (`12630cb`, game code identical to `6107cd8`) was built in a temporary git worktree for the side-by-side screenshots and the frame-time runs. The worktree was removed afterwards.

**Evidence:** `audits/2026-12-08-wrecking-crane-gate-8/`. No game files and no earlier audit files were edited.

**Verdict: FIX-THEN-SHIP, with only one blocker left, and it cannot be checked here. Formally not SHIP.**

**Is it SHIP-ready apart from what this sandbox cannot verify? Yes.** Every bar row that can be checked here now scores 4 or 5. The Look row moves from 3 to 4, because the gate-7 minimum for building silhouettes is met. The one row still below the bar is **Tech (3)**, and only a real low-end device can move it. If that device test passes, I grade the game SHIP. Firefox/Safari e2e and a human audio listen stay as pre-submission checks.

**Risk the owner must know about:** the headless frame-time proxy is no better than in round 7. On 4-10 at 4x throttle the median frame is 33-50 ms on both builds. JS takes only 9 ms of that, so most of the cost is software raster, and a real GPU should do much better. Still, it is not certain that a Celeron-class Chromebook holds 60 fps. Plan for the render work in defect 1 if the device test fails.

## What changed in 335df41 (read from the diff, then measured)
- `render.js`: new `drawCrown()`. It runs on each building tile flagged `top`. Neighbour (protected) tiles and `x` tiles are skipped. The crown is drawn in the tile's own frame, so it rotates and falls with the tile. It has no collider.
  - **Old Town (`old`):** a cornice with dentils on every top tile. An arched false front with a round window over the middle bay. Chimneys on the end bays.
  - **Harbor Yard (`harbor`):** on dock offices, a parapet band, a louvred plant room on the first bay and a radio mast with a red light on the last bay. On warehouses and container stacks, a sawtooth roof with a north light.
  - **Downtown (`down`):** a parapet cap. On glass towers, a slanted glass crown on the end bay. On towers 5 floors or taller, an art-deco setback over the middle bay: two stepped boxes, lit bands at night and a spire with a blinking red light.
- `sim.js`: tiles now carry `floors` (the building's height), which the renderer reads. The value is not used by the physics. The bot results confirm this: they match round 7 line for line.
- No change to levels, economy, input, camera, UI or audio.

## Gate-7 items: status

| # | Gate-7 defect | Status | Evidence |
| --- | --- | --- | --- |
| 1 | **Art: building silhouettes** (Look; blocker) | **Fixed to the gate-7 minimum.** The line was: districts 2-4 get shaped tops (set-backs, parapets or cornices, plant rooms or tanks, stepped or spired downtown crowns). All four forms are present. Every building in districts 2-4 now has a shaped roofline at rest (40/40 contracts shot, `land-*.jpg`).<br>• Side by side with round 7 (`r7-vs-r8.jpg`, contracts 2-3, 3-3, 4-3, 4-10), the skyline changes from flat-topped boxes to buildings that read as a brick high street, a dock shed and a deco tower. It is visible even at the 390x844 phone scale (`p390-montage8.jpg`).<br>• Crisp at DPR 2 at 800x450. Line weights match the existing ink style (`crowns-dpr2-800.png`).<br>• The crowns fall with their tiles and stay attached in the rubble. No floating crowns, z-order errors or stray pieces were seen in mid-wreck shots of 3-5, 3-8, 4-8 and 4-10 (`wreck-montage8.jpg`).<br>• Camera framing is unchanged: the portrait frame probe (`portrait8.txt`) gives the same `siteTop`, scale and site screen X as round 7 on all 8 probed contracts. The tallest crown (the 4-10 spire) stays clear of the HUD and the jib in all three layouts.<br>• **Limits (not blocking):**<br>&nbsp;&nbsp;• The building bodies are still uniform tile grids.<br>&nbsp;&nbsp;• Every downtown tower of 5 floors or more gets the same setback and spire. 4-1, 4-5, 4-7 and 4-8 look alike from the top.<br>&nbsp;&nbsp;• Building widths and heights within a contract are unchanged.<br>&nbsp;&nbsp;• The optional per-district crane accent colour was not done. | `r7-vs-r8.jpg`, `land-d2d3.jpg`, `land-d4.jpg`, `crowns-dpr2-800.png`, `wreck-montage8.jpg`, `p390-montage8.jpg`, `portrait8.txt` |
| 2 | **Real low-end device frame test** (Tech; blocker) | **Not run. Environment limit.** No regression from the crowns: 4-10 and 4-8 at 4x and 6x, five interleaved runs per build. Table below. | `perf8.txt`, `perfrun8.sh` |
| 3 | The Big One quick topple (should-fix) | **Not addressed. Unchanged, line for line.** At b4m5t4: fixed strategies pass 15/60, with 2/60 under 6 s (fastest 5.2 s); aimed strategies 4/36 under 6 s, 3 stars 5/36 = 14%. At b5m4t4 aimed: fastest 3.9 s, 3 stars 3/36. | `bigone-r8.txt` |
| 4 | Portrait first contact on 1-1, about 8 s (minor) | **Not addressed.** Level, input and camera code are unchanged, so the round-7 numbers stand (median 7.9 s over 11 hint-following runs). Not re-measured: those probes are wall-clock touch timing and could not move without a code change. | `portrait8.txt` (frame unchanged) |
| 5 | Cosmetic hint overlaps (desktop 800x450 hand on the jib, portrait hand at the screen edge) | **Not addressed.** Portrait hand min x = 1 px this run (round 7: 0). Timing noise. | `portrait8.txt` |
| 6 | Content variety (the 1.6 s square pump wins 28/40) | **Not addressed.** Economy run identical. | `prog-r8.txt` |
| 7 | Cross-browser, real device, human listen | **Not done. Environment limit.** Only Chromium is installed. The portal pages for comparison games are also blocked by the sandbox proxy (HTTP 403 for crazygames.com). | none |

### Frame time: gate-7 build vs gate-8 build
Same probe as round 7 (`perf7.cjs`): a 12 s scripted square pump at 1.6 s, CPU throttled over CDP, frame intervals from rAF. Five interleaved rounds (old/new order alternating), nothing else running. Values are the median over the five runs.

| Case | Build | Median frame (5 runs) | Median of medians | p95 (median) | Frames > 34 ms | JS median | Game speed |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 4-10, 1280x720@1, 4x | gate 7 | 50.0, 49.9, 50.0, 33.4, 33.4 | 49.9 | 83.3 | 52% | 9.5 ms | 0.91 |
| 4-10, 1280x720@1, 4x | **gate 8** | 49.9, 33.4, 50.0, 33.5, 50.0 | 49.9 | 66.7 | 54% | 9.2 ms | 0.93 |
| 4-10, 1280x720@1, 6x | gate 7 | 66.7 in 5/5 | 66.7 | 100.0 | 96% | 15.2 ms | 0.71 |
| 4-10, 1280x720@1, 6x | **gate 8** | 66.7 in 5/5 | 66.7 | 100.1 | 98% | 16.3 ms | 0.67 |
| 4-8, 800x450@2, 4x | gate 7 | 33.3 in 5/5 | 33.3 | 66.6 | 27% | 6.6 ms | 0.97 |
| 4-8, 800x450@2, 4x | **gate 8** | 33.3 in 5/5 | 33.3 | 50.1 | 29% | 6.7 ms | 0.97 |
| 4-8, 800x450@2, 6x | gate 7 | 50.0, 66.6, 66.6, 50.0, 66.7 | 66.6 | 83.4 | 87% | 13.5 ms | 0.78 |
| 4-8, 800x450@2, 6x | **gate 8** | 50.0, 66.6, 50.0, 50.0, 50.1 | 50.0 | 83.4 | 70% | 11.1 ms | 0.85 |

- **No measurable cost from the crowns.** All differences between builds are inside the run-to-run spread: frame medians snap between 33/50/67 ms (vsync multiples) on both builds. The JS medians differ by at most about 1 ms in either direction.
- The contract clock is still on simulated time: `clockPerSim` 1.00 in all 40 runs.
- This sandbox ran slower than in round 7 on the same build. 4-10 at 4x had a median of 33.4 in 3/5 runs in round 7, and 2/5 here (gate-7 build). Read only the side-by-side, not the absolute numbers.
- In 7 of the 20 runs on 4-10 (both builds, mostly at 6x), the scripted pump did not bring the tower down (end 0-23%). Those runs render less rubble, so they flatter the frame time a little. It affects both builds equally.
- As in rounds 6-7, the JS share (6-16 ms) is far below the frame interval, so headless software raster dominates. This proxy is pessimistic, and only a real device decides the Tech row.

## Regression checks
- **e2e:** `node tests/e2e.mjs` prints "all passed": 15 ok lines plus the usual "not enough cash" info line. First gameplay at **385 ms**. (`e2e8.txt`)
- **Console:** no errors or warnings in any probe: 800x450@2 and 1280x720@1 (`shots8.txt`), 390x844@3 touch (`portrait8.txt`), all 40 contracts at 1280x720 (`all8.cjs`), and e2e's own check.
- **Layouts:**
  - **800x450 and 1280x720:** title, maps (D1, D4), garage and in-contract screens (1-4, 3-5, 3-8, 4-5, 4-8, 4-10) are clean. The new crowns do not reach the HUD, the timer or the jib.
  - **390x844:** every start banner fits between 16 and 374 px. The hint spans 30-360 px. Portrait gameplay starts at 409 ms. Maps and garage are clean. The 4-10 spire ends below the HUD row and below the jib.
- **Economy model** (`prog.mjs`, unchanged): **identical to round 7, line for line.** 26.2 min in-contract time, districts 1-2 in 10.5 min, 0 fails, 30 contracts at 3 stars and 10 at 2. (`prog-r8.txt`)
- **Determinism:** the Big One bots at b4m5t4 and b5m4t4, fixed and aimed, match round 7 exactly. This confirms that `floors` has no effect on the physics. (`bigone-r8.txt`)
- **New, minor (Feel/Fairness, not blocking):** crowns have no collider. The ball can pass visually through a spire, a mast or a false front without touching anything. The bar's Fairness row asks for hitboxes at or inside the visuals, and that holds, so this is not a fairness defect. A player may still notice a ball sweeping through a spire. It is cosmetic.

## Look: the blind side-by-side
Method note: as in round 1, I could not open the comparison games from this sandbox (the proxy blocks crazygames.com). So the lineup relies on what I know of them, plus the 40-contract montages and the round-7/round-8 side-by-side made here.

- **Against the bar's own benchmarks** (Space Waves, Slice Master, Stickman Hook, Level Devil, Mow Money Mow Problems): it was never weaker, and it is not weaker now.
- **Against destruction comparables:**
  - **Rubble Trouble:** now clearly level, and ahead on polish and lighting.
  - **Boomdozer (3D voxel, 8.6):** in round 7 the tell was that "every building is a box of tiles". That tell is gone at the skyline. The rooflines now read as designed architecture, and each district has its own vocabulary: brick false fronts, sawtooth sheds, deco spires. A reviewer would still see a 2D vector game next to a 3D voxel game, and Boomdozer stays the bigger-budget-looking title. But that is a difference of format, not of finish. Placed blind in a row of portal thumbnails, I no longer expect Wrecking Crane to be the one picked out as a template.
- **What still separates it from the top of its genre:**
  - Facades are uniform grids below the roofline.
  - The downtown crowns repeat from contract to contract.
  - Destruction is block chunks plus dust, with no set-piece collapses.
  
  These are reasons it does not score 5. They are not reasons for a 3.

**Look: 4.** The bar's words are met (one vector style, crisp at DPR 1 and 2, readable at 800x450, custom fonts), and so is the gate-7 concrete line for a 4.

## Scores against the bar (0-5; 4 = meets the bar)

| Area | R1 | R2 | R3 | R4 | R5 | R6 | R7 | R8 | Note |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Start | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 385 ms desktop, 409 ms portrait |
| Learnability | 3 | 4 | 4 | 4 | 3 | 4 | 4 | 4 | Portrait first contact still about 8 s when the player waggles in place |
| Feel | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | Crowns have no collider (cosmetic) |
| Fairness | 3 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | Clock on simulated time (1.00 in 40/40 runs) |
| Content | 1 | 3 | 2 | 4 | 4 | 4 | 4 | 4 | 26.2 min, 0 fails. The finale can still fall to 1 star in about 5 s for 3-14% of approaches. |
| Progression | 3 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | Unchanged |
| Look | 2 | 3 | 3 | 3 | 3 | 3 | 3 | **4** | Shaped rooftops in districts 2-4. The gate-7 line for a 4 is met. |
| Audio | 3 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | Human listen still pending |
| Tech | 4 | 3 | 3 | 3 | 3 | 3 | 3 | **3** | No regression. Headless proxy 33-50 ms at 4x. No real-device run. |
| Platform | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | Unchanged |
| Originality | 3 | 4 | 4 | 4 | 4 | 4 | 4 | 4 | District rooflines add to a distinct identity |

One row is below 4, and that row can only be settled on hardware this sandbox does not have. Below the bar is never SHIP, so the formal verdict stays FIX-THEN-SHIP until the device result is in.

## Judgement as a paying portal player
- **Would a paying portal player accept it without feeling short-changed?** Desktop: yes. Phone held upright: yes, with about 8 s of build-up before the first hit for a player who waggles in place.
- The new rooflines make each district's map entry feel like a new place. Together with round 7's per-district crane, the "new world" moment is now carried by the art, not only by the sky colour.

## Marketing truth
"Four districts, forty contracts" with an upgrade loop is accurate. The district art claims are now backed by visibly different architecture. Nothing over-claims.

## Remaining defects (prioritised)
1. **Real low-end device frame test (Tech; blocker; cannot be checked here).** Spec below. If it fails, do this render work, then re-test:
   - cache untouched buildings, crowns included, to an offscreen canvas and redraw a building only once it moves;
   - batch tile fills by material;
   - draw the crane truss once per level to a cached sprite.
2. **The Big One quick topple (should-fix).** Unchanged: 2/60 fixed and 4/36 aimed strategies at b4m5t4 pass in 5.1-5.5 s, and 3/36 aimed at b5m4t4 (fastest 3.9 s). These give only 1 star. Lever as in round 7: toughen or widen the upper block. Keep 3 stars at about 10-15% of aimed strategies.
3. **Portrait first contact on 1-1 (minor).** About 8 s for a player who waggles in place. Start the ball closer to the house or on a shorter cable.
4. **Cosmetic:**
   - the desktop hint's hand touches the jib at 800x450;
   - the portrait hint's hand reaches the screen edge;
   - crowns have no collider, so the ball can sweep through a spire;
   - the downtown crown repeats identically on every tall tower. Vary it by building `style` or width.
5. **Content variety (nice to have):** the 1.6 s square pump is still best on 28/40 contracts.

Items 2-5 do not block SHIP.

## Real-device frame test: pass criteria (gate 7, refined)
**Devices:** one 4 GB Chromebook-class device (Celeron N4000/N4020 or MediaTek MT8183 class, Chrome stable). Portrait on one low-end Android phone (3-4 GB, Helio G35/G85 or Snapdragon 4xx class, Chrome).

**Setup:**
- Open the build with `?e2e`.
- Chromebook: run twice, once in a window of about 900x506 (roughly the CrazyGames desktop embed) and once fullscreen at the device's native resolution. Phone: native resolution, portrait.
- Play **4-10 The Big One** and **4-8 Museum Next Door** for 30 s each, pumping hard through at least one big collapse. Also play **3-5 Dock Office** once.
- **Refinement:** run each contract twice and keep the worse run. Also record `devicePixelRatio`, `navigator.hardwareConcurrency` and whether low-graphics mode triggered.

**Measure:** frame intervals over those 30 s, from the DevTools Performance panel or with this snippet in the console:
`f=[];l=performance.now();(function r(t){f.push(t-l);l=t;f.length<1800&&requestAnimationFrame(r)})(l);s0=[__game.S.t,performance.now(),__game.timeLeft]`
At the end, compute the quantiles of `f` and `(__game.S.t-s0[0])/((performance.now()-s0[1])/1000)`.

**Pass** (on the worse run of each contract):
- Median frame **≤ 17 ms**.
- **At least 90% of frames ≤ 20 ms**, and p95 ≤ 33 ms.
- No single frame over 100 ms after the first 2 s of a contract.
- Game speed (simulated seconds per wall second) **≥ 0.97**.
- If low-graphics mode triggers (`frameAvg` > 26 ms), the median must recover to ≤ 18 ms after it does.
- First gameplay within 5 s of a cold load on that device.

**Fail:** a median between 17 and 33 ms is playable but below the bar. Do the render work in defect 1, then re-test. A median over 33 ms, or game speed under 0.9, is a hard fail.

**Pre-submission (not verdict-bearing):**
- Firefox and Safari: e2e plus a manual run.
- Safari/iOS: audio unlock on the first tap.
- A human listen at the default volume.

## Method
- Build: `node tools/build.mjs`. Tests: `node tests/e2e.mjs`. Gate-7 build `12630cb` built in a temporary worktree, removed afterwards.
- Screens:
  - `crane7.cjs` on both builds → `r7-vs-r8.jpg`;
  - `all8.cjs` (new: all 40 contracts at rest, 1280x720@1, with a console listener) → `land-d2d3.jpg`, `land-d4.jpg`;
  - `shots4.cjs` and `portrait5.cjs`, output paths only changed → `shots8.txt`, `portrait8.txt`, `wreck-montage8.jpg`, `p390-montage8.jpg`, `crowns-dpr2-800.png`.
- Perf: `perfrun8.sh` drives the gate-7 `perf7.cjs` over 4 cases × 2 builds × 5 interleaved rounds → `perf8.txt`. No other jobs ran during the perf runs.
- Bots against `src/` (gate-7 copies, unchanged): `one6.mjs` and `aim6.mjs` → `bigone-r8.txt`; `prog.mjs` → `prog-r8.txt`.
- Touch-timing probes (`touch6.cjs`, `touch4.cjs`) were not re-run: the input, level and camera code are unchanged, and those probes measure wall-clock noise.
- The comparison-game pages could not be fetched (proxy 403), so the blind side-by-side relies on prior knowledge of those games.

## Notes for Feras
- The art blocker that has been open since round 2 is closed. Look is now 4. Every row that can be checked in this sandbox meets the bar.
- **One thing stands between this game and SHIP:** someone with a physical low-end Chromebook (and ideally a cheap Android phone) runs the 10-minute test above and sends the numbers. If it passes, the verdict becomes SHIP. Firefox/Safari and a human listen are still needed before submission, but they are not grading items.
- The sandbox proxy is not reassuring on frame time (33-50 ms at 4x throttle), even though most of that is software raster. Budget a day of render caching in case the device test fails.
- No game files or earlier audit files were edited.
