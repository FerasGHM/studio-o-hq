# Audit: Wrecking Crane, ship gate (2026-12-08)

Auditor, clean context. Bar: `ventures/o-games/quality/game.md`. Content row adapted to this game: 40 contracts in 4 districts plus an upgrade garage. Comparison games: Boomdozer (CrazyGames, 8.6), Rubble Trouble (Nitrome), Demolition Simulator (Poki, 4.1). I could not open them from this sandbox, so the comparison relies on what I already know of them.

**Verdict: REWORK.** I would not kill it. The engine, the controls, the juice systems and the platform wiring are good. Two areas are below the bar and can't be fixed with a small patch:
1. **Content depth and balance.** A simple strategy (push the trolley hard back and forth with the ball low) clears every contract in seconds. With mid-tier gear the whole game is about 5 minutes of play.
2. **Art direction.** The style is clean and consistent, but it is a grid of identical square tiles. The crane is the same in every district, there are no characters, and there are visible art artifacts. In a blind lineup it would be picked as weaker than Boomdozer. It is not at the "experienced studio, real art direction" level the owner asked for.

The bar says "Below the bar is never SHIP".

Would a paying (portal) player accept it without feeling short-changed? **No.** It looks fine for the first minute. Then contracts end 3 to 10 seconds after the first hit, the timer and the Overtime upgrade never matter, and the game is over in one short session. The bar asks for 10+ minutes to finish worlds 1 and 2 and "a reason to come back tomorrow". Neither holds.

Evidence files are in `audits/2026-12-08-wrecking-crane-gate/`: screenshots, and output from the repo sweep bot and my own skill bot (`skillbot.mjs`, which runs the game's own `src/sim.js` headless).

## Scores against the bar (0-5; 4 = meets the bar)

| Area | Score | Evidence |
| --- | --- | --- |
| Start | 5 | First visit drops straight into contract 1-1 in 340 ms (e2e) to 617 ms (my probe). No menu wall. |
| Learnability | 3 | Short tips ("Move to swing", "Spare the green house"). The desktop hint says "Drag to swing", but the mouse only needs to move, and the hint sits on top of the target house (`ui-first.png`). The rule that green flower-box houses are protected breaks in 4-8: the protected brick museums have no marker at all (`l38-c.png`). |
| Feel | 4 | Hit-stop, shake, zoom kick, dust, debris, cash popups, collapse labels, count-up. The trolley reacts on the first frame after input. Restart (R) takes 23 ms. Faults: popups pile up into unreadable text (`x-800-dpr2-l37b.png`, `l12-b2.png`, `l17-b2.png`). Physics steps at a fixed 60 Hz with no render interpolation, so motion judders on 120/144 Hz screens. |
| Fairness | 3 | Neighbour houses sit 1 to 2 m from the target, and a natural collapse takes 2 strikes within one second (`l12-b2.png`: 3 hearts down to 1). Protected buildings in 4-8 are unmarked. A strike from debris is not clearly the player's fault. |
| Content | **1** | All 40 contracts exist, but my skill bot gets 1 star on 39 of 40 with **no upgrades**, usually within 2 to 15 s (only 3-8 Lighthouse Row fails). With **gear tier 2** (about $800, affordable after about 4 contracts) every contract reaches 1 star in under 10 s, and 4-10 "The Big One" gets **3 stars in 4.6 s** against an 80 s timer (`skillbot-gear2.txt`). One strategy wins everywhere (ball low, fast back-and-forth). There is no puzzle or tool choice. Estimated time to finish worlds 1-2 for a good player: about 2 to 3 minutes. Bar: 10+ minutes. |
| Progression | 3 | Contract grid with stars and best %, 4 upgrades (18 tiers), 6 crane paints unlocked by stars, ball skin follows the ball tier. Saved to localStorage and the SDK data module. Weak points: locked paints show as grey swatches, so there is nothing to want (`ui-garage.png`). Upgrade cards show the current value ("+0s", "+0%"), not the next one. Overtime has no value because the timer never binds. The contract map is a flat grid with no thumbnails and empty space below (`ui-map.png`). |
| Look | 2 | Consistent flat vector style, custom fonts (Lilita One / Fredoka, OFL), crisp at DPR 2, 4 district palettes. Below a studio art pass: buildings are uniform 2 x 2.4 m tiles in a grid; the same yellow crane and the same green neighbour house appear in every district (green suburban house on the docks, `l30-a`); there are no people or props; "Twin Chimneys" are two window-tile columns. Artifacts: the moon is drawn as a flat dark disc over its glow (`l33-a.png`); clouds have flat rectangular bottoms (`ui-portrait.png`); the level badge pill vanishes on the night sky (`l38-c.png`); the first threshold star always sits on the "%" readout (every HUD shot). Portrait: the top half is empty sky and the play area is small (`ui-portrait.png`). |
| Audio | 3 | CC0 recorded hits plus synthesized SFX, separate SFX and music toggles, resume on first gesture, suspend when the tab is hidden. Music is one procedural 4-bar I-vi-IV-V square-wave loop at 100 bpm, reused in all 4 districts (only transposed). It sounds like a placeholder, not studio music. Sample sources are recorded only in a code comment; `assets/sfx/LICENSE-CC0.txt` is the generic CC0 text with no list of sources. I could not check loudness consistency headless. |
| Tech | 4 | 3.7 MB raw / 1.46 MB gzip single file (under 5 MB). 60 fps unthrottled at 1280x720 DPR 2 (JS median 0.5 ms). At 4x CPU throttle and DPR 1: median 16.7 ms, p95 50 ms (spikes at collapses, JS p95 about 14 ms). Fixed-step physics. e2e passes, no console errors (apart from the blocked SDK script outside CrazyGames). **Firefox and Safari were not tested** (no browsers here). `window.__game` debug hook ships in production (lets anyone start locked contracts). |
| Platform | 4 | gameplayStart/Stop, loadingStart/Stop, happytime, midgame only between contracts, rewarded double-cash optional, data module. Risk: a midgame every 3rd contract, combined with contracts that take 5 to 15 s, means an ad request roughly every minute. Cadence should be time-based (at least 3 min apart). |
| Originality | 3 | Crane trolley plus pendulum is distinct from Boomdozer's drag-the-ball and from Rubble Trouble's tools. **Level 4-3 "Twin Towers"** (two glass towers in a night downtown, demolished) and 4-9 "Twin Plaza" carry a 9/11 association that a portal QA or player will flag. Rename them. |

## Blind side-by-side
- Against Boomdozer: clearly weaker in spectacle (3D voxel crumble, large buildings, 9 cities) and in progression depth. A reviewer would pick ours out.
- Against Rubble Trouble: weaker in design depth (tool choice, puzzle per level, characters and humour) and in art personality.
- Against Demolition Simulator (4.1): ours is cleaner and more polished.
- Net: mid-tier portal quality, not top-of-category.

## Marketing truth
There is no store copy yet. In-game, "Perfect wreck! 100%" shows while intact tiles are still lying beside the lot. That is acceptable because toppled tiles count as down, but it adds to the feeling that clearing is too easy.

## Prioritized defects and improvements
1. **Rebalance so contracts take skill and time (Content, blocker).** Today 39 of 40 get 1 star in about 2 to 15 s with no gear, and all 40 in under 10 s with tier-2 gear (`skillbot-gear0/2.txt`). Fixes:
   - Count a block as demolished only when it is broken or below about 30% of its height, not merely toppled.
   - Raise hp and mass for later districts, and scale building size (40 to 150+ blocks, not 10 to 50).
   - Cap trolley speed so bang-bang pumping is not dominant.
   - Scale ball power slower than building toughness.
   - Add level goals beyond % (for example a limited number of swings, a precise target, keeping a facade standing, hitting only the marked floors) so the 40 contracts play differently.
   - Target: a good player needs at least 10 minutes for districts 1-2, and 3 stars needs retries.
2. **Art direction pass by a real art lead (Look, blocker per owner ask).** Needed:
   - Distinct building silhouettes per district (shopfronts, awnings, balconies, cornices, rooftop tanks, signage).
   - Props and life: cars, trees, workers, fleeing pigeons, a foreman reacting.
   - A per-district crane or vehicle variant, and per-district neighbour buildings.
   - Persistent rubble piles instead of blocks vanishing into particles.
   - Layered parallax backgrounds.
   - Fix the moon disc, flat-bottom clouds, night HUD badge contrast, and stars over the % label.
3. **Mark every protected building the same way and give neighbours a margin (Fairness).**
   - In 4-8 the protected brick museums are unmarked (`l38-c.png`). Use one shared marker (sign, fence, heart icon, outline) on every protected building.
   - Leave at least 1 tile of clearance.
   - Count a strike only for ball contact or a clear collapse onto the neighbour, and add a short grace period so one collapse can't take 2 hearts in a second (`l12-b2.png`).
4. **Real music.** Replace the single 4-bar procedural loop with 2 to 4 CC0 or licensed tracks (title and per district). Add a sources and licences file that lists every SFX sample with its origin URL.
5. **Rename 4-3 "Twin Towers" and 4-9 "Twin Plaza".**
6. **Popup and label stacking.** Merge cash popups into one rising total per burst and queue "Careful!", "Neighbour hit!", "COLLAPSE!" and "MEGA COLLAPSE!" so they never overlap (`x-800-dpr2-l37b.png`, `l17-b2.png`).
7. **Progression lure.**
   - Show locked paints in their real colour with a lock badge.
   - Show the next tier's value on upgrade cards ("+5s next").
   - Give Overtime a purpose once the timer binds, or replace it.
   - Add contract thumbnails and a district map with landmarks.
   - Add a daily or next-session hook (daily contract, bonus job) to meet "reason to come back tomorrow".
8. **Ad cadence by time, not by count:** at most one midgame per 3 minutes of play, and never after a retry within the first minute.
9. **Learnability text:**
   - Desktop hint should read "Move mouse to swing" (or "Drag" only on touch).
   - Move the hint so it does not cover the target.
   - Add a tip the first time a non-green protected building appears.
10. **Portrait layout:** use the empty top half (raise the camera or zoom in on the site, larger HUD) (`ui-portrait.png`, `x-portrait-touch.png`).
11. **Render interpolation** between physics steps for 120/144 Hz screens. Remove `window.__game` from production builds.
12. **Cross-browser:** run the e2e on Firefox and WebKit (Safari) before the next gate. This is not verified.

## Method
- `node tools/build.mjs`, `node tests/e2e.mjs` (all 14 checks pass), `tools/shot.cjs` on contracts 1, 4, 6, 12, 17, 19, 22, 29, 30, 33, 37, 38 and 40, and `tools/ui-shots.cjs`.
- Repo sweep bot at gear 0 and 3 (`bot-gear0/3.txt`).
- My own skill bot (`skillbot.mjs`): 18 pumping strategies per level, reporting the best time to each star.
- Playwright probes: real mouse and CDP touch input at 390x760 DPR 2 and 800x450 DPR 2, frame timing with and without 4x CPU throttle, trolley response per frame after input, and restart time.
- No game files were edited.
