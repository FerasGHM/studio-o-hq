# Audit: Wrecking Crane, ship gate round 2 (2026-12-08)

Auditor, clean context. Bar: `ventures/o-games/quality/game.md`. Content row adapted to this game: 40 contracts in 4 districts, an upgrade garage and a daily contract. Round 1 (REWORK): `audits/2026-12-08-wrecking-crane-gate.md`. Evidence: `audits/2026-12-08-wrecking-crane-gate-2/` (screenshots, bot outputs, probe scripts, `probes.txt`). No game files were edited. I ran the sanctioned `node tools/build.mjs`, which rewrites `dist/`.

**Verdict: FIX-THEN-SHIP.** This is not SHIP: three rows are still below the bar.

Round 2 is a real step up. Round 1 found that contracts end in seconds and the art was a bare tile grid. Now:
- Contracts take 10 to 25 s each at matching gear, and 3 stars needs the timer and retries.
- The crew, props, district-specific tile skins, target and neighbour markers, daily contract, thumbnails, garage lure and ad cadence are all in.

What is left is specific and fixable without a rebuild:
1. **The economy.** It hands out gear about 2 tiers ahead of the curve, so districts 2 to 4 collapse back into 5-second wins.
2. **Portrait mobile.** The framing and touch mapping still don't work. Dragging in the top 60% of a phone screen does nothing useful.
3. **Art direction.** Still below "experienced studio" in a few named places: grid silhouettes, one crane, and the suburban neighbour house reused at the docks and downtown.
4. **Frame time.** It roughly doubled under CPU throttle. This needs a real low-end device check.

The bar says "Below the bar is never SHIP". The fixes below must land and be re-gated before release.

Would a portal player accept it without feeling short-changed? **Nearly.** District 1 now feels like a game. Then the cash curve buys tier-3 gear before district 2, and the rest is quick again. On a phone held upright, the first contract is a small strip at the bottom of a sky-blue screen.

## Round-1 items: status

| # | Round-1 defect | Status | Evidence |
| --- | --- | --- | --- |
| 1 | Content: contracts trivial (39/40 at 1 star in 2-15 s with no gear; all 40 in under 10 s at tier 2) | **Partly fixed.** At matching gear (0/1/2/3 for districts 1-4), mean time to 1 star is now 14.5 / 15.9 / 18.7 / 10.8 s. 3 stars often needs the full timer. Target, swing-limit and neighbour rules now shape play. **But:** (a) the economy breaks the gear curve (below); (b) one strategy still wins, a fast 1.6 s bang-bang pump with the ball low, chosen in 129 of 160 best runs; (c) "toppled counts as down" is unchanged. | `targetbot-gear0..5.txt`, `skillbot-gear0..3.txt`, `probes.txt` |
| 2 | Art direction | **Partly fixed.** Added: 3 animated crew who cheer and duck, cones, barriers and rooftop props; per-district tile skins (clapboard, brick shopfronts with awnings, shipping containers, lit offices with silhouettes); harbour gantry cranes in the background; persistent rubble decals; crescent moon; rounded clouds. Still missing: every building is a rectangle of identical 2 x 2.4 m tiles; the same yellow crane in all districts; the green flower-box suburban house as neighbour at the docks (3-5, 3-8) and downtown (4-3, 4-4, 4-10). | `w-l25-a.png`, `s-l28-a.png`, `w-l33-b2.png`, `p-l40-a.png` |
| 3 | Protected buildings unmarked, strikes too fast | **Fixed.** A heart pin sits on every protected building, including the 4-8 museums. A 1.5 s strike cooldown per building. Gaps of at least 2.5 m. | `s-l9-a.png`, `s-l38-b2.png`, `sim.js` markDown |
| 4 | Music placeholder; SFX sources unlisted | **Fixed to the bar.** 4 procedural 16-bar songs, one per district (different tempo, swing, timbre, drum kit). `CREDITS.md` maps every SFX file to its source. Recorded SFX levels sit within 6 dB RMS. I could not audition the music headless: it is raw oscillators with no reverb or mix bus processing, so a human listen is advised. | `probes.txt`, `CREDITS.md` |
| 5 | "Twin Towers" / "Twin Plaza" names | **Fixed.** Now "Glass Duo" and "Twelve Swings". | `levels.js` |
| 6 | Popup and label stacking | **Mostly fixed.** Cash popups merge into one rising total, and labels stack. Minor: "COLLAPSE!", "Neighbour hit!" and "Careful!" still stack tight, and one cash popup shows through behind COLLAPSE. | `s-l38-b2.png` |
| 7 | Progression lure | **Fixed.** Locked paints show their real colour with a lock and star cost. Upgrade cards show "→ next" values. Contract thumbnails. Daily contract (x3 payout, the same for everyone each day, winnable on 14 of 14 sampled dates). Overtime now matters, because the timer binds on 3-star runs. Minor: thumbnails are blurry at DPR 2 and covered by the number, the map leaves its lower third empty, and the daily has no streak. | `ui-garage.png`, `map-d4-800.png`, `daily-800.png`, `daily-bot-gear2.txt` |
| 8 | Ad cadence | **Fixed.** Midgame at most once per 3 minutes, first one 3 minutes after boot, only between contracts. | `main.js` afterBreak |
| 9 | Learnability text | **Fixed on desktop.** "Move the mouse to swing" sits on the jib, clear of the house. "Drag to swing the ball" on touch. Hearts explain neighbours. | `ui-first.png`, `t-portrait-first.png` |
| 10 | Portrait layout | **Not fixed.** The camera still fits the level width, so on 390x844 the top 60% is empty sky. A drag there (the natural thumb zone) aims above the jib and winches the ball up to the trolley: 0% after 5 s of dragging, against 24% when dragging level with the house. HUD text is tiny ("Neighbours" about 7 px). | `t-portrait-first.png`, `t-portrait-mid.png`, `ui-portrait.png`, `probes.txt` |
| 11 | Render interpolation; `window.__game` in production | **Fixed.** Blocks, ball and trolley are interpolated. The debug hook is gated to `file:` or `?e2e`. | `render.js`, `main.js` |
| 12 | Cross-browser | **Not done.** Only Chromium is installed here, so Firefox and WebKit are still unverified. | none |

## Scores against the bar (0-5; 4 = meets the bar)

| Area | R1 | R2 | Evidence |
| --- | --- | --- | --- |
| Start | 5 | 5 | Gameplay in 389 ms (e2e) to 860 ms (mobile probe), no menu wall. |
| Learnability | 3 | 4 | Clear tips of 6 words or fewer, a hand hint, heart pins, red X target markers with a target chip. Portrait input is a problem (see Look and the defect list). |
| Feel | 4 | 4 | Hit-stop, shake, zoom kick, dust, debris, merged cash popups, crew reactions, interpolation, restart with R. Labels are still a little cramped in big collapses. |
| Fairness | 3 | 4 | Every protected building is marked, with a strike cooldown and a gap. Debris can still cost a heart, but it is now readable. |
| Content | 1 | **3** | 40 contracts with real variety in rules. At matching gear, a good player needs about 2.4 min to pass district 1 and about 4.3 min to 3-star it. **The economy undoes the curve.** District 1 pays about $3,100 (bot, no Scrap Dealer, no rewarded ad), which buys Ball and Trolley tier 3 ($2,060) before district 2. At tier 3, district 2 takes 1.2 min to pass and 2.2 min to 3-star in full. District 2 pays about $5,500, close to max gear. At tier 5, district 4 3-stars every contract in under 19 s, and "The Big One" in 6.6 s. Realistic time to finish districts 1-2 is about 6-8 min including menus. Bar: 10+ min. |
| Progression | 3 | 4 | Thumbnail map, stars, best %, 6 paints unlocked by stars, ball skins, upgrades showing next values, daily x3, local and SDK saves. Upgrades top out too early (economy). |
| Look | 2 | **3** | Consistent, crisp, custom fonts, good HUD contrast, a living site. Below the bar: grid-only building silhouettes, one crane design, a suburban neighbour house in the wrong districts, portrait framing (60% empty sky), blurry map thumbnails. Blind lineup: still picked out as weaker than Boomdozer; now level with Rubble Trouble on polish, but with less personality. |
| Audio | 3 | 4 | Meets the bar as written: original music per district, CC0 SFX with a full source list, separate toggles, resume on gesture, suspend when hidden, SDK mute. |
| Tech | 4 | **3** | 3.7 MB raw / 1.47 MB gzip; e2e passes; no console errors. **Regression:** at 4x CPU throttle, the median frame time is now 33.4 ms (30 fps) with p95 50-67 ms. Round 1 on the same setup: median 16.7 ms. JS p95 rose from about 14 to about 24 ms. Headless runs use software raster, so confirm on a real 4 GB Chromebook or low-end Android. Firefox and Safari are still untested. |
| Platform | 4 | 4 | gameplayStart/Stop, loading events, happytime, time-based midgame, optional rewarded double-cash, data module. Not exercised against the live SDK. |
| Originality | 3 | 4 | Trolley-and-pendulum control is distinct, and the sensitive names are gone. |

## Marketing truth
There is no store copy yet. In-game, "toppled = demolished" is unchanged: "Perfect wreck! 100%" can show with tiles standing on the lot (`s-l4-c.png` shows 72% with 4 intact upright tiles). This is acceptable but cheapens 3 stars.

## Prioritized remaining defects (fix, then re-gate)
1. **Retune the economy (Content, blocker).**
   - Upgrade income runs about 2 tiers ahead of the district curve: D1 pays $3.1k against $2.06k for tier 3, and D2 pays $5.5k.
   - Fix: roughly triple the Ball and Trolley costs (or cut rubble cash by about 60% and lean on star bonuses), and gate tiers by district (tier N needs district N reached).
   - Target: a player arrives at district d with tier d-1, and at max gear "The Big One" still needs more than 30 s.
   - Re-run `targetbot` at the gear the economy actually yields.
2. **Break the dominant pump (Content).** Fastest-period low pumping wins 81% of best runs. Fixes:
   - Cap the trolley acceleration on direction reversal (or add swing inertia) so a well-timed swing beats bang-bang.
   - Add contracts where the low pump loses: a top-down floor order, "keep the ground floor standing", or targets that need a high arc.
   - Count a toppled block only once it lies below about 30% of its start height.
3. **Portrait mobile (Look and Learnability, blocker for mobile traffic).**
   - Fit the camera to the site height in portrait, zooming in and panning with the trolley so the site fills about 70% of the screen.
   - Map touch as relative drag (finger delta moves the trolley and rope) so a drag anywhere works, instead of absolute aim above the jib.
   - Scale the HUD up about 1.4x in portrait.
   - Evidence: `t-portrait-first.png`, `t-portrait-mid.png`, `probes.txt`.
4. **Art direction pass (Look).** Needed:
   - Varied silhouettes per district: set-backs, cornices, parapets, balconies, water towers, mixed bay widths, and ground floors that differ from upper floors (shopfront, lobby, loading dock).
   - Per-district neighbour buildings (a harbour shed, a downtown brownstone or café) in place of the green suburban house.
   - A per-district crane or rig variant (crawler crane at the docks, tower crane with lights downtown).
   - Sharper map thumbnails (render at DPR 2, number off the art) and filling the map's empty lower third (district art or a progress bar).
5. **Frame time (Tech).**
   - Measure on a real low-end device.
   - Pre-render static buildings until they are first touched, batch tile draws, cap DPR at 1.5 under low-quality mode, and reduce per-frame full-screen work.
   - Target: median 16.7 ms and p95 at most 33 ms at 4x throttle on the headless setup.
6. **Cross-browser:** run `tests/e2e.mjs` on Firefox and WebKit (Safari audio unlock especially).
7. **Polish:**
   - Give labels at least 0.4 m of spacing and hide cash popups under big labels (`s-l38-b2.png`).
   - Add a daily streak counter for a stronger come-back hook.
   - Get a human listen on the 4 songs for level and harshness (sawtooth leads in Harbor and Downtown).

## Method
- Build: `node tools/build.mjs`. Tests: `node tests/e2e.mjs` (16/16 pass).
- Screenshots:
  - `tools/ui-shots.cjs`.
  - `tools/shot.cjs` on 1-1, 1-4, 1-9, 2-3 and 2-8 at 800x450; 2-5, 3-2 and 4-10 in portrait; 3-5 and 4-3 at 1280x720; 3-8 and 4-8 at 800x450.
  - A mobile context (390x844 DPR 3, touch).
  - The daily contract and the district-4 map.
- Bots:
  - Repo `skillbot` at gears 0-3.
  - My target-aware variant (`tbot.mjs`: 30 strategies, stars only count once all targets are down) at gears 0-5.
  - Daily bot over 14 dates.
  - Cash bot for income per district.
- Probes: frame timing with and without 4x CPU throttle, JS time per frame, CDP touch drags, SFX loudness.
