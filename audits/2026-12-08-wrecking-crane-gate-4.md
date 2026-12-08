# Audit: Wrecking Crane, ship gate round 4 (2026-12-08)

Auditor, clean context. Bar: `ventures/o-games/quality/game.md`. As in earlier rounds, the Content row is adapted to this game: 40 contracts in 4 districts, an upgrade garage and a daily contract. Earlier rounds: gate 1 (REWORK), gate 2 (FIX-THEN-SHIP), gate 3 (FIX-THEN-SHIP).

**Build audited:** commit `0872c79`, clean tree, built with `node tools/build.mjs` (dist/index.html 3747 KB, 1469 KB gzip). Visual probes ran on `dist/preview/index.html` and the physics bots on `src/`.

**Evidence:** `audits/2026-12-08-wrecking-crane-gate-4/`. No game files were edited.

**Verdict: FIX-THEN-SHIP. Not SHIP.**

The round-3 blocker is fixed:
- Contracts now resist. In the economy model, a best-of-60 bot needs 21.6 min of in-contract time for all 40 contracts (round 3: 4.7 min), and 8.8 min for districts 1-2 (round 3: 1.8 min).
- 7 of 40 contracts are no longer 3-starred on the first pass.

Three things still keep it below the bar:
1. The finale. "The Big One" still passes in about 4 s at the gear the player holds.
2. Portrait mobile. None of the three round-3 portrait items is fixed.
3. Look and frame time. Both are unchanged since round 2.

Would a paying portal player accept it without feeling short-changed?
- **On desktop: nearly.** Districts 1-3 now play like Boomdozer-style levels that take tries. Then the last contract falls in one swing.
- **On a phone held upright: not yet.** The first thing they see is a clipped banner over 40% empty sky, with the house mostly off-screen.

## What changed in 0872c79 (read from the diff, then measured)
- `sim.js`:
  - The 0.55 reversal acceleration is reverted.
  - Ball damage is cut from 3.6 to 2.2 per unit (about 39% less).
  - Falling-block damage is lower (threshold 18 → 20, factor 1.6 → 1.2).
- `levels.js`: district 4 HP rises from x2.4 to x2.6, plus a per-contract HP ramp in districts 3-4 and per-contract `hpK` values. Museum star thresholds are lowered.
- `main.js`:
  - `tierCap` is now `districtsOpen()`, with a +1 for 5-tier items once all 4 districts are open.
  - The end-card garage highlight respects `tierCap`.
  - The daily card shows the streak.
  - The touch hint now reads "Drag sideways and down to swing".
- `style.css`: the banner font is capped at 12vw, and the map number moved off the thumbnail art.
- `art.js`: only the roof colour of protected buildings changes per district. The gable shape is the same.
- `fx.js`: label spacing goes from 1.6 to 2.2, and cash popups merge over a wider area.
- Not done:
  - No new contract types.
  - No silhouette or crane variants.
  - No portrait camera change.
  - No frame-time work.

## Round-3 items: status

| # | Round-3 defect | Status | Evidence |
| --- | --- | --- | --- |
| 1 | **Content difficulty** (blocker): all 40 contracts 3-starred first try in 4.7 min; The Big One in 4 s | **Fixed for districts 1-3. Not fixed for the finale.** Same bots, same method as round 3. Mean time to 1 star (pass), round 3 → now:<br>• Gear 0, D1: 4.7 s → 16.6 s.<br>• Gear 2, D2: 4.7 s → 19.7 s.<br>• Gear 4, D3: 5.2 s → 17.2 s.<br>3-star rates have dropped sharply, e.g. gear 0: D2 10/10 → 3/10, D4 9/10 → 0/10.<br>Economy model (60 strategies, results() cash, tierCap, greedy buying): 21.6 min for all 40, 8.8 min for D1-2, 33/40 3-starred, 0 failed.<br>Smooth sine input (closer to a human) at gear 0: passes D1 9/10, D2 6/10, D3 3/10, so contracts now ask for gear and retries.<br>**But "The Big One" at the gear the economy delivers (Ball 4, Trolley 5):** 38 of 60 strategies pass it, fastest 3.7 s, median 4.3 s. Only 2/60 reach 3 stars (9.3 s). At max Ball 5, 0/60 reach 3 stars. Passing is trivial and 3 stars looks luck-gated. Target was more than 30 s at max gear. "Glass Box" (4-1) also passes in 2.6 s. | `prog-r4.txt`, `tb-g0/2/4/5.txt`, `sine-g0.txt`, `summary.txt`, `one-l40-*.txt`, `one-l31.txt` |
| 1b | Dominant 1.6 s bang-bang pump | **Not fixed, but no longer decisive.** The 1.6 s period still wins 37/40 best runs at gear 0 (round 3: 34/40). The round-2 counter-contracts (top-down floor order, keep the ground floor, high-arc targets) were not added. It matters less now because the pump no longer trivialises contracts. | `summary.txt` |
| 2 | **Economy:** gear one tier ahead (tier d in district d) | **Same arrival, acceptable outcome.** The player still reaches district d with Ball/Trolley at tier d (2/3/4), now cap-limited, and ends with Ball 4, Trolley 5, Overtime 4, Scrap 4. Contracts now resist at that gear, so I no longer count this as a defect, except for the finale (item 1). | `prog-r4.txt` |
| 3a | Portrait start banner clipped | **Not fixed.** At rest (scale 1, t = 450 ms), "Swing into the house" spans -10 to 400 px on a 390 px viewport. The 12vw cap is still too wide for a 20-character line. Short banners ("Wreck it!") fit. | `p-l1-banner-450.png`, `touch4.txt` |
| 3b | Drag cue | **Text only.** The hint now says "down" (6 words, at the limit). It spans 3 to 387 px of 390, and the animated hand swipes off the left edge. A sideways-only drag still demolishes 0% of 1-1 in 7 s at y = 450 and y = 650. A drag with a downward component demolishes 72% in 7 s. | `p-l1-first.png`, `touch4.txt` |
| 3c | Portrait framing: 1-1 jib at mid-screen, house off the right edge | **Not fixed.** The first frame is unchanged: the top ~40% is sky, and only a sliver of the 1-1 house shows at the right edge. | `p-l1-first.png` |
| 4 | Art direction | **Barely changed.** Neighbours at the docks and downtown get a new roof colour (blue-grey or dark green) but keep the same suburban gable shape and flower box. Building silhouettes are still tile grids. The crane is the same in every district. The map's lower third is still empty. The map number now sits off the thumbnail art (fixed). | `l28-b-800.png`, `l25-c-800.png`, `l40-b-1280.png`, `map-d4-800.png` |
| 5 | Frame time under 4x CPU throttle | **Unchanged.**<br>• 4-10 at 1280x720@1: median 33.3 ms, p95 50 ms, JS p95 17.7 ms.<br>• 4-3 at 960x540: median 16.7 ms.<br>• 4-8 at 800x450@2: median 33.3 ms (round 3: 16.7 ms). No render code changed, so treat this as headless noise, but nothing improved.<br>At 1x CPU, 4-10 at 1280x720@2 holds 16.7 ms (p95 16.8). | `perf4.txt` |
| 6 | Cross-browser | Not done. Environment limit (Chromium only). | none |
| 7a | Label spacing and popups | **Improved.** Spacing is up to 2.2 m and popups merge. No stacking seen in my 4-8 or 4-10 shots, but I did not reproduce the round-3 frame exactly. | `l40-b-1280.png`, `l40-c-1280.png` |
| 7b | Garage lure ignores tierCap | **Fixed** (code read: `affordable` uses `tierCap`). | `main.js` results() |
| 7c | Streak on the daily card | **Fixed** (code read). | `main.js` results() |

## New findings and regressions
- **No regressions in tests or errors.**
  - e2e passes 16/16, with first gameplay at 415 ms.
  - No console errors or warnings at 800x450@2 or 1280x720@1, or on the 390x844 DPR 3 touch device.
  - Portrait reaches gameplay in 774 ms.
- **1-1 is harder after the damage cut.** At gear 0, 27/60 strategies pass "First Swing", and 5/60 reach 3 stars (fastest 5.9 s). A first-time player still passes it (sine bot 1-star at 1.9 s; touch drag with a downward component reaches 72% in 7 s), so this is fine. But the tutorial is no longer a guaranteed win, and that is worth watching in first-session data.
- **Spiky contracts.**
  - 3-10 "Shipyard" needs 77.7 s at gear 4 to pass (timer 100 s). In the economy run it is 1-starred at the full 95 s.
  - 2-8 "Clock Tower" is never passed at gear 0 (best 25%).
  - Spikes like these are fine in moderation, but check that each one reads as fair, not as a wall.
- **Process note for Feras.** The gate-3 audit files were first committed in the same commit as the gate-3 fixes (`0872c79`). The gate-3 evidence script `audits/2026-12-08-wrecking-crane-gate-3/prog.mjs` is byte-identical to the new `tools/prog.mjs`, including the new `tierCap` formula. The gate-3 report describes the old formula, "tier 1 + districts open". I cannot tell who wrote that line. If anyone other than the Auditor edited it, that breaks the rule that audit files are the Auditor's alone. It did not change this round's measurements, because I ran the model against the current `src/`.

## Scores against the bar (0-5; 4 = meets the bar)

| Area | R1 | R2 | R3 | R4 | Evidence |
| --- | --- | --- | --- | --- | --- |
| Start | 5 | 5 | 5 | 5 | 415 ms (e2e), 774 ms on the portrait device. No menu wall. |
| Learnability | 3 | 4 | 4 | 4 | Desktop is clear. Portrait: the hint mentions "down", but the banner is clipped and a sideways-only drag still does nothing on 1-1. |
| Feel | 4 | 4 | 4 | 4 | Unchanged. Labels have more room. |
| Fairness | 3 | 4 | 4 | 4 | Topple rule unchanged (honest). Risk: The Big One 3-star at 2/60 strategies looks luck-gated. |
| Content | 1 | 3 | 2 | **4** | 21.6 min in-contract for the 60-strategy bot (8.8 min for D1-2). A human needs several times that, plus menus, so the 10+ min bar for districts 1-2 is met with margin. Below 4 only for the finale: a 4 s pass. |
| Progression | 3 | 4 | 4 | 4 | Caps hold, the lure is fixed, and the streak shows on the card. |
| Look | 2 | 3 | 3 | **3** | Portrait framing and banner unchanged. Art: only roof colours. Blind lineup: still picked out as weaker than Boomdozer. |
| Audio | 3 | 4 | 4 | 4 | Unchanged. Human listen still pending. |
| Tech | 4 | 3 | 3 | **3** | 4x-throttle median is still 33 ms at 720p on 4-10. No real-device or Firefox/Safari run. |
| Platform | 4 | 4 | 4 | 4 | Unchanged. |
| Originality | 3 | 4 | 4 | 4 | Unchanged. |

## Marketing truth
The preview meta, "Four districts, forty contracts" with an upgrade loop, now matches the depth delivered. "Perfect wreck!" is honest.

## Prioritised defects (fix, then re-gate)
1. **Finale: "The Big One" (Content, blocker).**
   - It passes in about 4 s (38/60 strategies, median 4.3 s) at the economy's gear. The bottom row of gas tanks (`gxgxg`) brings the tower down at once.
   - Make passing need more than 30 s at Ball 4 / Trolley 5. For example: move the tanks up or reduce their blast, raise `hpK`, or add a target high on the spire.
   - Then check that 3 stars is reachable on purpose. Today it is 2/60 at Ball 4 and 0/60 at Ball 5, so a heavier ball makes 3 stars harder.
   - Re-run `one.mjs 40 4 5 4` and `one.mjs 40 5 5 4`.
   - Same check for "Glass Box" (4-1), which passes in 2.6 s. This one is lower priority because an opener can be quick.
2. **Portrait mobile (Look and Learnability; most portal traffic is mobile).**
   - (a) Fit the banner to the viewport: scale by text width, or wrap it. At 390 px it is still 410 px wide.
   - (b) Frame 1-1 so the house is fully on screen at the start, and fill the empty top ~40%: bias the camera lower, or zoom further on short sites.
   - (c) Make a sideways-only drag lower the ball, or start the ball at house height on 1-1. Today it scores 0% in 7 s.
   - (d) Keep the hint hand inside the screen.
3. **Art direction (Look).** This is the same list as rounds 2-3 and none of it is done:
   - Distinct neighbour roofs: a flat or tar-paper roof on the shed, a parapet on the café.
   - Varied building silhouettes: set-backs, parapets, water towers.
   - A crane or rig variant per district.
   - Fill the map's lower third.
4. **Frame time (Tech).** 4-10 at 720p under 4x throttle has a 33 ms median.
   - Pre-render untouched buildings and batch tile draws.
   - Then measure on a real low-end Chromebook or Android. That device test is the deciding number.
5. **Content variety (nice to have now).**
   - Add one or two contract types that defeat the low 1.6 s pump, which still wins 37/40 best runs at gear 0: top-down floor order, keep the ground floor, high-arc targets.
   - Review the spikes at 2-8 and 3-10 for fairness.

**Pre-submission checks (environment limits, not build defects):**
- e2e on Firefox and WebKit, including the Safari audio unlock.
- A human listen to the music and SFX.
- A real low-end device test.

## Method
- Build: `node tools/build.mjs`. Tests: `node tests/e2e.mjs`, 16/16.
- Bots, all against the current `src/` and reused from gate 3 unchanged:
  - `tbot.mjs`: 30 square-wave strategies; stars only count once targets are down. Run at gears 0, 2, 4 and 5.
  - `sine-tbot.mjs` at gear 0.
  - `prog.mjs`: the economy model, using the current tierCap formula and UPGRADES costs, which I checked against `main.js`.
  - `one.mjs` (new): the spread across 60 strategies on a single contract at a given gear.
- Screens: `shots4.cjs` (800x450@2 and 1280x720@1: first frame, title, maps, garage, and 1-4, 3-5, 3-8, 4-8, 4-5, 4-10 under a pump). `portrait4.cjs` (390x844 DPR 3 touch: banner and hint bounding boxes, first frames).
- Touch: `touch4.cjs` (sideways) and `touch5.cjs` (with a downward component), using CDP touch.
- Perf: `perf3.cjs`, the same cases as round 3.
- Caveat: the bots are stronger than humans. The conclusions rest on round-over-round comparisons with identical methods, and on the finale's 4 s pass, which is short enough for any player to reach.
