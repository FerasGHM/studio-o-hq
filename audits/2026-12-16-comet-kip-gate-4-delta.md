# Audit: Comet Kip, scoped delta gate 4 + cover checklist (2026-12-16)

Auditor, clean context. Scope set by the GM: (1) the gate-3 ad blocker fix in `884f8c1`, plus a check that gameplay passes are unchanged; (2) the 10-point blind cover checklist (`research/2026-12-16-scan.md`; `ventures/o-games/quality/game.md` Cover row) on covers g and h (`b50e556`) and both hover videos. Method: `skills/auditor-review`. Request: `ventures/o-games/games/comet/GATE-REQUEST-2026-12-15-delta.md`. Previous gate: `audits/2026-12-15-comet-kip-gate-3.md` (REWORK, 1 blocker).

**Build audited:** `884f8c1`. `git diff 884f8c1 HEAD -- ventures/o-games/games/comet/src` is empty, so `main` ships the same code. Exported with `git archive` to `/tmp/ck4`, then `npm ci && npm run build`: `dist/index.html` 129,496 B (63,839 B gzip), one file. The previous build `5aa2875` was rebuilt the same way in `/tmp/ckprev4` for calibration. Headless Chromium (preinstalled); `sdk.crazygames.com` is blocked by the proxy, or replaced by a stub SDK. No game or store file was edited. Nothing was committed.

## Verdict: SHIP to submission (pending the outside-sandbox iOS Safari and low-end device checks)

The gate-3 blocker is fixed. I checked it with the gate-3 probes run unmodified, and with a new stub-SDK test of my own. My test fires every exit from every card that can trigger a midgame, during the request and during the ad, for every ad outcome: **129/129 PASS**. On `5aa2875` the same test fails 40+ checks, so it does detect the defect. Gameplay passes are unchanged. The only level change is 3-4 Wormhole, whose window rose from 50 to 58 ms. Cover **g** scores **10/10**, and so does runner-up **h**. Both videos pass.

## 1. Scoped delta gate

### Scope of the diff
- `git diff 5aa2875 884f8c1 --stat` lists 490 files, but all of them except one come from the 6 commits in between, which are audits, ideas, research, board files and a GM wording edit to the Tech row in `quality/game.md`. None of them touch game code.
- Commit `884f8c1` alone changes 22 files, all under `games/comet/`: `src/main.js` (+22/−8), one line in `src/levels.js` (3-4 Wormhole), the same line in `tools/retune/handmade45.js`, `tests/sdk.mjs`, copies of my gate-3 probes, the evidence folder and the request. **This is in scope.**
- **What `main.js` changes:**
  - A new `advancing` flag. It is set on the first `nextLevel()` or `againEndless()` and cleared in `finally` after `maybeAd()` resolves. `PF.midgameAd` resolves only on `adFinished`, on `adError`, or when ads are unavailable.
  - Guards on `nextLevel`, `againEndless`, `retry`, every `iconBtn`, and the window `keydown` handler.
  - The endless "Again" button now calls `againEndless(!offer)`.
  - The rewarded offer is capped by `lastOffer` to at most once every 180 s.
  - The desktop cue reads `CLICK!`.
- **Every route off a card, checked by reading the code:**
  - Canvas `pointerdown` → `press()` → `nextLevel`: guarded.
  - Clear-overlay `onpointerdown` → `nextLevel`: guarded.
  - Next / Finish → `nextLevel`: guarded.
  - Levels and Replay (`iconBtn`): guarded.
  - Keys: all blocked by `advancing`.
  - Over-card Space/Enter → `retry`: guarded.
  - Blur and visibility → `pause()`: only acts when `scene === 'game'`.
  - I found no unguarded route.

### Gate-3 probes, unmodified
`cmp` shows `sdk-audit.cjs` and `sdk-doubletap.cjs` in `audits/2026-12-15-comet-kip-gate-3/probes/` are identical to the builder's `tests/probes/audit3/` copies. Both were run from the audits folder. The 21 gate-1 and gate-2 probes I used also match `tests/probes/audit/` and `audit2/` byte for byte.

| Probe | Result |
|---|---|
| `sdk-doubletap.cjs` (`logs/sdk-doubletap.log`) | Double-click Next, double tap on the overlay, single click: each gives `adStarted@clear/First Light adFinished@clear/First Light`. At gate 3 the double inputs gave `@game/Two Step`. **Fixed.** |
| `sdk-audit.cjs` (`logs/sdk-audit.log`) | **27 PASS, 1 FAIL.** Case A passes: Space plus a second click stay on `clear/clear`, with 1 request. The FAIL is "B offer again on next run death (frequency: every run)". That line asserts the old every-run offer. The game now caps the offer at once per 3 min (my gate-3 should-fix 1), so this FAIL is expected, and I verify the cap below. Everything else passes: C, D (adsDisabled), E (adblock), F (adCooldown) and the G device texts, with `CLICK!` on desktop and `TAP!` on mobile and tablet. |
| Builder `tests/sdk.mjs` (`logs/builder-sdk.log`) | 35/35, "sdk OK". |

### New independent test: `probes/break-exits.cjs` (`logs/break-exits.log`)
**Stub setup:**
- The request takes 1.0 s, then either `adStarted` arrives and the ad plays for 1.5 s, or `adError` arrives with code `unfilled`, `adCooldown`, `adsDisabled` or `adblock`.
- The harness offsets `performance.now` and the rAF timestamps by +61 s. This passes the game's own 60 s ad spacing without waiting, and leaves frame dt unchanged.

**Cards that can request a midgame:** the level-clear card, and the endless game-over card when it shows no rewarded offer.

**Method.** For each first input, the test fires a full barrage 120 ms later (during the request) and again during the ad. The barrage is:
- Next/Finish/Again;
- an overlay click or tap;
- Space, Enter, ArrowUp, W, R and P;
- Replay and Levels;
- window blur;
- a canvas `pointerdown`.

**Checks:** exactly 1 `requestAd`; the scene stays on the card until `adFinished`/`adError`; no `gameplayStart` before the ad ends; `adStarted` arrives while on the card; play then moves on exactly once (to 1-2 "Two Step", not 1-3; to the map after Finish; to a new endless run after Again); 0 console errors.

| Case | Outcomes | Result |
|---|---|---|
| Clear 1-1, first input Next / overlay click / Space / Enter / ArrowUp / W | play | all PASS |
| Clear 1-1, double-click Next; Space then click | unfilled, adCooldown, adsDisabled, adblock | all PASS |
| Clear 1-1, touch double tap on overlay (390x844, touch) | play, unfilled | all PASS |
| Clear 3-21 (last level), double-click Finish → map | play, unfilled | all PASS |
| Endless over card (no offer), double-click Again | play + all 4 errors | all PASS |
| Rewarded cap | offer after a played ad, with no midgame on that card's Again; no offer on a death 30 s later; offer back after +181 s | PASS |
| **Total** | | **129/129 PASS, 0 console errors** |

**Calibration on `5aa2875`** (`logs/break-exits-on-5aa2875.log`): the double-input and barrage cases fail. The scene moves to `game`/`map` during the request, `adStarted` fires on `map/Two Step`, and `gameplayStart` comes before the ad ends. The test therefore detects the gate-3 defect.

### Against the CrazyGames ad requirements (fetched 2026-12-16, https://docs.crazygames.com/requirements/ads/)
| Requirement (quoted) | Result |
|---|---|
| "Ensure that a user cannot progress the game while requesting or showing an ad… Block the UI until either an `adFinished` or `adError` event occurs." | **MET** (above). The docs suggest disabling buttons or showing a spinner. The game ignores input silently instead, so the card looks live but does nothing during the request. That meets the rule; see should-fix 1. |
| Mute audio on ad start, not on request | **MET** (`setAdPause` on the start/end callbacks; unchanged). |
| `adCooldown`/unfilled: "the game continues" | **MET** (all error outcomes move on). |
| "Don't offer out-of-live ads each time a user dies" / "not too often" | **MET.** At most 1 offer per 3 min and at most 1 per run. |
| No reward on `adError` | **MET** (gate-3 case C re-run). |
| "Do not show a midgame ad on a navigational button" | Midgames fire on Next/Finish at a level clear and on Again after an endless death. Both are natural breaks, which the docs name as the right place; they are not menu navigation. Levels and Replay never trigger an ad. **Not a blocker**, unchanged since gate 3. |

### Gameplay passes (fresh bot seeds 161803 and 141421; neither appears in the repo)
| Line | This build | Status |
|---|---|---|
| Deep forced-death probe (`probe-forced-deep.mjs`, PER=6) | **0** no-escape on **86/86**, 45,965 catches, 0 idle kills (`logs/probe-forced-deep.log`). Gate 3 had 45,964; the one-catch difference is 3-4. | **PASS** |
| Windows: maximin ≥ 50 ms; ≥ 100 ms on 1-1..1-5 | Min **58 ms** (3-4 Wormhole, was 50), then 67 ms (3-17, 3-19). 1-1..1-5: 142/133/117/158/217. **Only 3-4 changed** against gate 3's log (`logs/probe-windows-maximin.log`). | **PASS** |
| Content: W1+W2 ≥ 10 min at σ45 (N=15, all 86) | **12.5 / 12.3 min** (W1 3.6/3.4, W2 8.9/8.9). World means 1.60 < 1.78 < 2.32 and 1.48 < 1.80 < 2.25. 0 capped. (`logs/bot-summary-s45.txt`, `bot/`) | **PASS** |
| Bot determinism check | Re-running gate 3's seed 314159 on levels 1, 2 and 8 reproduces gate 3's JSON exactly. So the gap between gate 3's 10.5 min and this gate's 12.5 min is seed variance at N=15, not a code change. The line holds on all 6 seeds measured so far (10.5 to 12.5). | info |
| Curve spikes | Seed 161803 at N=15 flags 2-12 Crossfire (median 3 against neighbours' 1). At **N=30 on both seeds**, Crossfire's median is 2 and its neighbours' median is 1. It sits exactly at the 2× line, so not over it (`bot/n30/`). Unchanged since gate 3. | **PASS (at the line; watch)** |
| Literal hint (`probe-hint-sweep.cjs`, N=30) | See `logs/probe-hint-sweep.log`. 390x844: RT 0-200 ms gives 27 to 29/30, RT ≥ 250 ms gives 30/30. 844x390: RT 0 gives 24/30, RT 50-150 gives 28 to 29/30, RT ≥ 200 gives 30/30. Gate 3 had 27 to 30/30, and the previous build 24 to 30/30. The tutorial logic is unchanged; only the cue text changed. This is the same slow-frame miss documented at gate 3 (should-fix 3, still open). | **PASS (as at gate 3)** |
| Console errors | 0 in all stub-SDK runs (break-exits, sdk-audit, builder sdk.mjs) and in the in-game screenshot run, other than the blocked SDK. | **PASS** |

## 2. Cover checklist (blind; judged before I read the builder's `store/COVER-CHECKLIST.md`)

**Viewed:**
- All 6 files at full size.
- A 200-px-wide contact sheet (`shots/covers-gh-200px.png`).
- 100% crops of the face, title, mine, background, trail, black hole and planet (`shots/covers-crops-100pct.png`, `shots/covers-crops-arc-blackhole.png`).
- In-game screenshots at 1-1, 1-3, 3-1 and 3-3 (`shots/ingame-grid.png`, `shots/ingame-kip-zoom.png`).
- 11 frames from each video (`shots/video-*-frames.jpg`).

**Not done:** a side-by-side with the real CrazyGames top 5. `crazygames.com` and `imgs.crazygames.com` are still blocked from this sandbox.

| # | Point | g (primary) | h (runner-up) |
|---|---|---|---|
| 1 | 3 sizes, exact pixels, matching visuals | **Y.** 1920x1080, 800x1200, 800x800, RGB. Same scene re-composed per ratio. | **Y**, same. |
| 2 | No border, badge, logo or extra text | **Y.** Title only; edges clean. | **Y.** |
| 3 | Genre and subject readable at ~200 px | **Y.** A happy face with a tail, a dotted arc to a flag planet and a mine. It reads as a space arcade with a launch at a goal. Title legible at 200 px in all 3 ratios. | **Y.** The black hole reads as a dark dot at 200 px. |
| 4 | One dominant focal point | **Y.** Kip is the largest object at about 1.7x the goal's diameter by my measurement (the builder's self-check says 2.5x). The star, mine and goal are small and secondary. | **Y, weaker.** Kip dominates, but a big striped planet, a black hole and a dashed orbit compete. In portrait the black hole's swirl touches Kip's outline. |
| 5 | Visible emotion / open mouth / dynamic pose | **Y.** Wide open-mouth grin, raised brows, swooping tail. | **Y.** |
| 6 | Plain or low-detail background, sharp at full size | **Y.** Smooth nebula gradient with sparse stars. At 100% every object edge is crisp. The trail shows faint circle-stamp steps near its tail end (in-game trail style), which is not blur. | **Y.** More objects, but still low detail and sharp. |
| 7 | Strong subject/background contrast | **Y.** White Kip with a dark outline on magenta. Yellow title with a dark outline. | **Y.** White on teal. The black hole is low-contrast on navy, but it is not the subject. |
| 8 | Title bold, stylised, not dominant | **Y.** Rounded heavy font with a gradient and outline, about 12% of height, top centre. | **Y.** Top left in landscape. |
| 9 | Art matches real gameplay | **Y.** Every object is in the game and drawn the same way: dotted aim line, green goal with flag and dashed ring, gold star, red spiky mine, black hole with swirl, striped purple planet. The magenta background is World 2 (Rose Nebula) and the teal one is World 3 (Ion Deep). The blue tail is the Frost skin, the mint tail the Mint skin. **One difference:** in-game Kip (22 px) has eyes and blush but no mouth, brows or outline. The cover is a bigger, more expressive drawing of the same character, as CrazyGames advises ("main character… not a raw screenshot"). It does not misrepresent play. See should-fix 3. | **Y**, same note. |
| 10 | Videos: ≤ 20 s, ≤ 50 MB, open on cover, no sound/cursor/bars/promo, both ratios | **Y.** `preview-landscape.mp4` is 1920x1080 and `preview-portrait.mp4` is 1080x1620 (2:3). Both are 17.7 s, 4.5 / 4.8 MB, H.264 30 fps, **no audio stream**. Frame 0 and t = 0.5 s match cover g (mean abs diff 1.4 to 1.7 / 255, compression only). Gameplay from 1.5 s at real speed (recorded wall-clock, `tools/video.cjs`). Edge luma ≥ 16 on every sampled frame and `blackdetect` finds nothing, so there are no bars. No cursor and no tutorial hand (levels 1-26, 2-31, 3-14). The only overlays are the in-game HUD and a "Level clear!" card at the end, with no promo text. | n/a (the videos open on g) |
| | **Score** | **10/10** | **10/10** |

**Blind ranking.** g wins clearly at thumbnail size: one subject, cleaner. h is the right runner-up for a later Full Launch A/B test. After scoring, I read the builder's self-check. It agrees on every point, except that its "Kip about 2.5x the goal" overstates the ratio (about 1.7x). The verdict does not change.

## Gate-request claims, verified
| Claim | Status |
|---|---|
| One `advancing` flag covers the whole break; Next, overlay, Space/Enter, Again, retry, card icons and keys are ignored | **VERIFIED** (code read and break-exits) |
| My `sdk-doubletap.cjs` shows `@clear` for all three cases | **VERIFIED** |
| `sdk-audit.cjs` 27 PASS / 1 FAIL by design (cap) | **VERIFIED**; the cap was checked independently |
| `tests/sdk.mjs` 35/35; the previous build fails the 4 double-input cases | 35/35 **VERIFIED**. The previous build fails my own test, which I take as equivalent. |
| Offer cap once per 3 min | **VERIFIED** |
| Desktop `CLICK!` | **VERIFIED** (G desktop: `["Click when dots reach the flag","CLICK!"]`) |
| 3-4 Wormhole maximin 58 ms, campaign min 58 | **VERIFIED** |
| Deep probe 0 on 86/86; DEADENDS/forced 0 | Deep probe **VERIFIED**. I did not re-run forced/DEADENDS: the deep probe covers a superset. |
| W1+W2 ≥ 10 min | **VERIFIED**, 12.5 / 12.3 on fresh seeds |
| Cover self-check: g and h pass 10/10 | **VERIFIED** (Kip/goal ratio overstated) |

## Should-fix (not blocking)
1. **Show that the card is busy during a break.** Dim or disable Next/Again while `advancing` is set, as the docs suggest ("disable buttons or show a blocking spinner"). On a slow ad request the card currently looks live but ignores taps.
2. **2-12 Crossfire sits exactly at the 2× spike line** on both fresh seeds at N=30 (median 2 against 1). Ease it slightly in the content pass. The intent-style notes for the 41 picked levels are also still open.
3. **Cover-to-game consistency (optional).** Give in-game Kip a small open-mouth smile on catch/clear so the cover's face appears in play. Alternatively, keep the cover as is; it already passes.
4. **h portrait:** move the black hole a little clear of Kip's outline before any Full Launch A/B test.
5. **The 1-1 orbit hold from the moment the cue shows** (gate-3 should-fix 3) is still open. Fold it into the low-end device check.
6. **Stale doc line:** `store/STORE.md` says "single file, 98 KB"; the build is 126.5 KB.

## Outstanding before submission (outside the sandbox)
- iOS Safari real-device pass (pre-submission blocker per the Tech row).
- Low-end Android real-device frame check.
- Human listen.
- Comparison beside the real CrazyGames top 5 (portal images blocked here; the checklist is now the gate).
- Feras's board hold.

## Lesson candidates
- **Fire the whole input barrage, not one second tap.** Ad re-entrancy tests should send every exit from the card during the request and during the ad, against every `adError` code, and check that play moves on exactly once afterwards. A queued second `nextLevel` would otherwise skip a level silently.
- **Bot content estimates vary with the seed by up to ±1 min at N=15** (10.5 to 12.5 min across 6 seeds, all with identical code). Treat a margin under 1 min over the 10-min line as thin, and re-run at N=30 before relying on it.

## Files
- `probes/break-exits.cjs`: new. `probes/ingame-shots.cjs`: new. `probes/summarize4.py`: gate-3 `summarize3.py` with only the path changed. The gate-3 SDK probes are copied unmodified (checked with `cmp`).
- `logs/`: `sdk-doubletap.log`, `sdk-audit.log`, `builder-sdk.log`, `break-exits.log`, `break-exits-on-5aa2875.log`, `probe-forced-deep.log`, `probe-windows*.log`, `bot-summary-s45.txt`, `probe-hint-sweep.log`, `video-specs.txt`, `cover-sizes.txt`.
- `bot/`: σ45 JSON for both seeds, plus the `n30/` rechecks.
- `shots/`: covers at 200 px, 100% crops, in-game comparison, video frames.
