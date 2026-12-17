# Douse: builder progress notes

## 2026-12-16: gate-9 rework (two regressions)

The Auditor's gate-9 delta found two regressions from `0efbc0e`:
- **B1:** a replace-all added `if (leaving) return` to the title Levels/Garage and map Garage handlers. `leaving` exists only inside `results()`, so those buttons threw a ReferenceError. Removed.
- **B2:** a comment placed before the hide timer in `toast()` commented the timer out, so toasts never hid. The timer is on its own line again.

New `tests/buttons.mjs` clicks every button on every screen (title, map, garage, HUD incl. touch ladder/drive, pause, result card) on desktop 1280x720 and mobile 390x844. Each click must throw no page error, must change something (or be the already-selected option), and any toast must clear within 3 s.
- A/B: ALL PASS on this build; 70 FAIL on `0efbc0e` (`tools/evidence/gate10/buttons-on-0efbc0e.log`).
- `tests/adbreak.mjs` no longer has Space trials: Space is the hose key, and the keydown handler reserves it, so it never activates a focused card button (Auditor A3 note). Enter covers keyboard activation.
- Re-runs in `tools/evidence/gate10/`: adbreak, toast-card, sdk, e2e, buttons ALL PASS. The Auditor's gate-9 probes (copied unmodified to `tools/probes/g9/`): auditor-adbreak all PASS except A3 "buttons disabled", the expected Space note; space-check: Space does nothing on the card (it stays up), and Enter leaves it.
- SUBMISSION.md: build line updated, and the video row now says the HUD shows as play footage (no promo text).

## 2026-12-15: midgame-ad break hardening (scoped delta)

The GM asked me to check Douse for Comet Kip's gate-3 bug: a double tap while a midgame ad loads starts play under the ad. Evidence is in `tools/evidence/gate9/`.

**Finding on `da9837a` (the gate-8 build):** the bug was **not** present.
- Play never started under the ad, and each break made exactly one request.
- However, Next and Retry removed the result card at once. The game scene sat there with no UI while the ad loaded.
- The ad rules ask that the game and UI stay blocked until `adFinished`/`adError`.
- `tests/adbreak.mjs` on that build: 9 FAIL, all "card stays until the ad ends" (`adbreak-on-da9837a.log`).

**Fix (`src/main.js`, results card only):**
- Next and Retry go through one `leave()`. It disables every card button and keeps the card up until `afterBreak` resolves (ad ended, errored, or no ad due).
- Only then does it remove the card and start the call-out.
- Garage, Levels and Watch-ad ignore clicks once leaving.

**Toast (Auditor nit, since the build was open anyway):** while a result card is up, the toast sits at the bottom of the screen (`.toast.low`) instead of on the card's top stripe.

**New tests:**
- `tests/adbreak.mjs`: 45/45. It covers:
  - Next and Retry × double click, double tap (touch), Space ×2 and Enter ×2;
  - a second press during the load;
  - the ad-errors case.
  
  For each, it checks one request, no play under the ad, the card staying up, and play starting right after the ad. It runs on a paused fake clock, so slow input can't let the ad finish unseen.
- `tests/toast-card.mjs`: 3/3. The toast is clear of the card and its buttons, and on screen, at 1280x720, 390x844 and 844x390. On `da9837a` it overlapped the card at 1280x720 and 844x390.
- e2e and sdk tests: ALL PASS.

**Gate-7 probes (unmodified):**
- All 23 sim logs are byte-identical to the gate-8 run.
- Browser literal arc: 5/5 at all three sizes. 4x throttle: 10/10.
- tickall: 0/80. ui3: identical. firsthint4 desk/phone: OK. load: 0 errors.
- touch-1-9 is unchanged (a known item).

**Docs:**
- `tools/evidence/gate8/sdk-test-on-c66e4b3.log` was a run against the new build by mistake (the test reads `dist` from the current directory). It is replaced by a real run from a c66e4b3 worktree: 11 FAIL.

## 2026-12-14 (late): SDK change set for a scoped delta gate (task 23)

The GM approved three fixes from `store/SUBMISSION.md` section 4; nothing else changed. Only `src/platform.js` and `src/main.js` changed; `sim.js`, `levels.js`, art, audio and CSS are untouched. Evidence: `tools/evidence/gate8/`.

1. **Rewarded "Watch ad" offer.**
   - It shows only after an ad has actually played this session: `adStarted` sets the ad state to `ok`, and the button checks `PF.rewardedAvailable()`.
   - An `adsDisabled` or `adblock` error from any request (Basic Launch, ad blockers) switches ads off for the session. After that, no offer appears and no midgame is requested.
   - Any other rewarded `adError` (unfilled, cooldown, other) removes the button and shows "No ad now. Try later." The player is not rewarded, and the button is never re-enabled silently.
   - A watched ad pays out as before, plus a "+$X added" toast. The ad rules ask for a clear reward notice.
2. **Touch controls from the SDK device type.**
   - The touch ladder buttons, nozzle labels and "Tap/Hold" texts now use `PF.touchDevice()` (`deviceType() !== 'desktop'`), and `deviceType()` reads `sdk.user.systemInfo.device.type`.
   - Off the portal it falls back to `matchMedia('(pointer:coarse)')`, the exact test used before, so behaviour outside CrazyGames is unchanged.
3. **Escape no longer pauses.** P and the on-screen pause button still do.

**Tests: `tests/sdk.mjs` (new; a stub SDK):**
- It covers Basic Launch (adsDisabled), Full Launch (play, then unfilled), SDK mobile, desktop and tablet devices, and the Escape and P keys.
- 20/20 pass on this build.
- On `c66e4b3`, 11 fail: every fix's checks, plus "P pauses", because there Escape had already paused.
- `tests/e2e.mjs` ALL PASS. It caught a missed `coarse` reference in the nozzle labels before the commit.

**Gate-7 probes re-run unmodified (`tools/probes/g7/`):**
- **All 23 sim probe logs are byte-identical** to the gate-7 builder run (`cmp`). The sim and levels are unchanged, and the seeds are deterministic. That covers idle, curve, campaign, 3-star, cadence, literal, novice, bookshop, glass4, counters, daily and arrival.
- Browser literal arc: 5/5 desk, 5/5 phone, 5/5 landscape.
- 4x CPU throttle: 10/10.
- tickall: 0/80 off.
- probe-ui3 and probe-portrait match gate 7.
- firsthint4: the desk shows "Hold the mouse button…" and the phone shows "Hold on the fire…", as before.
- probe-load: 0 errors.
- touch-1-9 lost again (it was 2/5 at gate 6, a known item).

## 2026-12-13 (evening): gate-6 rework (re-gate due 15 Dec 12:00 UTC)

Evidence: `tools/evidence/gate7/`. The gate-6 probes were copied unmodified to `tools/probes/g7/` and run from there. Shim runs use `tools/probes/g7/shim-sim.js` with SEEDBASE.

### Blocker: 1-1 must win with slow, imprecise aim
- **Change:** 1-1 Kitchen Fire heat 0.6 -> 0.3 (CALIB 0). Windows stay open; the cat is unchanged.
- `probe-literal-cadence.mjs` (default grid + the Auditor's fine GRID, 14 cells): 30/30 in every cell on the default seeds, SEEDBASE 7 and SEEDBASE 11. Lowest saved in any cell 61% (loss line 56%).
- `probe-literal-browser.cjs` arc: 5/5 at 1280x720 mouse, 390x844 touch and 844x390 touch.
- `probe-literal-browser-throttle.cjs` RATE=4, 1280x720 arc: 10/10.
- `probe-literal.mjs` 1-1 D and E: 30/30 each (gate-5 build: 15/30 and 0/30).
- Idle still loses 1-1 (45 s, 56%).

### Should-fixes
1. **HUD vs result card %:** both now use one `shownPct()` (main.js): rounded, except just under the loss line where it shows at most star-1 minus 1. `probe-tickall`: 0/80 views off, 0 lit ticks on losses.
2. **Toast:** "Glowing window: drive closer" (4 words).
3. **Campaign margin:** no change (GM decision). probe-campaign skill 0.6: 49 attempts, ~40 min.
4. **Novice 1-1 never ends:** sim.js now has the crew fetch a cat still waiting at a window once the fire has been out for 2.5 s (only when the player is not driving or already sending the ladder). `probe-novice` 1-1: nearest 30/30 W, biggest 30/30 W (was 0/30, T99@300). Idle is unaffected (the fire is never out).
5. **2-6 Tailor 3 stars with district gear:** heat 5.442 -> 3.0 (CALIB 15). The level started with ~180 cells burning, and the district-gear bot lost at the line every run whatever the cat toughness. probe-3star 2-6 (full run order): s0.8 dist 8/10, s1 max 10/10 on default seeds; 9/10 and 10/10 on SEEDBASE 5 and 9; 8-10/10 on SEEDBASE 2, 3, 4, 6, 7. skill-1 dist stays 0-3/10 (cause not traced). probe-curve L16 skill 0.6 dist-gear: 100% win (was 97% at gate 5 seeds, 83% on balance.mjs at heat 5.442).
6. **Covers (native building layer, bigger firefighter on B):** not done this round; the gate-5 covers stand.
7. **Backdraft pairs:** note only; glass4 shows 4 second-backdrafts within 2 s in 200 runs, same as gate 5.

### Full probe set (g7, final build)
- Curve skill 0.6 dist-gear D4 73% (gate 6: 73%). No call-out without a 3-star run. Bookshop 29/30 (dist, 1.5 s). glass4 stale warnings 0. e2e ALL PASS. Logs in `tools/evidence/gate7/`.

## 2026-12-12 (evening): gate-5 rework (re-gate task 23, due 15 Dec 12:00 UTC)

Evidence: `tools/evidence/gate6/`. The gate-5 probes were copied unmodified to `tools/probes/g6/`. The A/B baseline is the gate-5 build `a8e05d8`.

### Blocker 1: 1-1 hint followed literally
- **Changes:**
  - 1-1 Kitchen Fire: the ground-floor (kitchen) windows start open (`fl(..., { open: true })`), so the first jet goes straight in.
  - Fire heat 1.5 -> 0.6.
  - The cat upstairs is unchanged.
- **Literal runs:**
  - `probe-literal.mjs` 1-1, N=30: policies A, B, C, D, E and F all win 30/30. D and E also win 30/30 on SEEDBASE 2, 3 and 5.
  - `probe-literal-browser.cjs` arc: 5/5 at 1280x720 mouse, 5/5 at 390x844 touch, 5/5 at 844x390 touch. Gate-5 build: 3/10, 2/3, 1/3.
- **Idle:** idle still loses 1-1, at 37 s.
- **"Glowing window" toast:**
  - It now fires only for a window the jet can hit from the current parking spot. The check aims a preview at the window from the basket height the ladder would take (`canHit` in main.js).
  - Otherwise the toast says "Glowing window: drive closer to cool it". It does this only where there is somewhere to drive.
- **Every level change since gate 5:**
  - 1-1: open kitchen windows, heat 0.6.
  - The harbour district (w 2) loss line is 2 points tighter.
  - CALIB changes:

    | Call-out | Field | Before | After |
    | --- | --- | --- | --- |
    | 2-1 (idx 10) | lim delta | (none) | -3 |
    | 2-2 (idx 11) | heat | 3.108 | 4.382 |
    | 2-2 (idx 11) | lim delta | (none) | -4 |
    | 2-4 (idx 13) | heat | 3.208 | 4.333 |
    | 2-8 (idx 17) | lim delta | (none) | -3 |
    | 2-9 (idx 18) | heat | 0.68 | 0.72 |
    | 3-1 (idx 20) | lim delta | (none) | -3 |
    | 3-2 (idx 21) | lim delta | (none) | +4 |
    | 3-7 (idx 26) | lim delta | 3 | 8 |
    | 3-8 (idx 27) | lim delta | 13 | 15 |
    | 4-2 (idx 31) | lim delta | 3 | 2 |

### Blocker 2: lit star on a loss
- Star 1 is the loss line.
- The HUD now judges star 1 on the unrounded saved value. Just under the line it shows at most "line - 1%", so 55.6% reads "55%", not "56%". A lost building lights no star.
- `probe-tickall`:
  - 0 lost runs end with a lit tick (80/80 end with lit 0).
  - 0 ticks lit that should be out.
  - 0 ticks go out early.
  - 0/80 ticks off their position, 0 overlapping.

### Should-fixes
- 3-7: `probe-3star` reports no call-out without a 3-star run on the default seeds and on SEEDBASE=5.
- Campaign median over N>=30: **50** (mean 50.0, range 42-57) over 32 skill-0.6 campaigns (`tools/campaign.mjs` seeds 301-332), which is on the line with no margin. Gate-5 Auditor run: 50 over 33.
  - Per-call-out heat barely moves it. Campaign players can own district+1 gear, which outruns the district-gear baseline the D4 band is measured on.
  - A real margin needs a decision on the gear cap or on the economy. That decision was not taken in this round.
- Covers:
  - re-rendered with full-resolution flame sprites;
  - cats in danger now have a frightened face (wide eyes, worried brows, open mouth). This shows in game as well;
  - cover A moved to 1-3 Upstairs (1-1 no longer burns near the cat);
  - cover A's portrait keeps the tail;
  - cover C is filled with the building.
- Hand hint: the first press clears it. A player who is already holding when it appears sees it fade after 1.2 s.
- Portrait toast: moved below the star meter's lowered middle tick.
- Backdraft pairs within 2 s: unchanged from gate 5 (4-6 per 200 runs). Not addressed.

### Also re-checked (A/B against the gate-5 build)
- Auditor `probe-curve` N=30, skill 0.6 with district gear: D1 89%, D2 83%, D3 85%, **D4 73%**. With no gear: 89%, 74%, 63%, 46%.
- `probe-literal` across D1, D and E: unchanged from gate 5 except 1-1. 1-7 Attic and 1-10 Cul-de-sac lose to the hold-and-never-drive policy on both builds. Neither shows an on-screen hint: they need the ladder or driving.
- Idle: 40/40 lost.
- Cats lost before control: 0/40.
- Dailies: 30/30 lost idle.
- Bookshop: 29/30 (unchanged).
- probe-counter at 3 s: 1 backdraft, 0 call-outs with only a backdraft outcome.
- Drive at 8 s: 11 of 52 (gate 5: 11 of 53).
- glass4: 0 stale frames.
- e2e: 22/22.
- Scripted touch 1-9 at 390x844: 2/5. The gate-5 build also scored 2/5; it is the scripted bot on a district-1 call-out where the bot wins 90% at skill 0.6.

## 2026-12-12: gate-5 re-gate prep (task 19, re-gate task 23 due 15 Dec 12:00 UTC)

Evidence for everything below is in `tools/evidence/gate5/`. The gate-4 build (`1be67ea`) was re-probed with the same scripts for A/B (`ab-old-1be67ea/`). Auditor probes were copied unmodified to `tools/probes/g5/`.

### Should-fix 1: curve and campaign
- **Fire randomness is now seeded** (`src/sim.js`). The game passes a random seed for each attempt. A sim created without a seed takes the next seed of a fixed sequence, so every Auditor probe reproduces exactly from run to run, while each of its N games still sees a different fire.
  - The first version used one default seed for every sim, so the bots replayed the same fire N times. The A/B pass caught this: Bookshop fell to 16/30 and 8 call-outs had no 3-star run. It is fixed, and the balance below was re-done on varied fires.
- **Curve.** `tools/balance.mjs`, skill 0.6, district gear, N=30 on varied fires. D1 88.8%, D2 85.0%, D3 84.3%, **D4 73.0%** (target 70-85). The Auditor's own `probe-curve` at N=30 (`final/curve-sum.txt`) gives D1-D4 89/89/87/**74%** for the skill-0.6 district-gear row; skill 0.6 with no gear gives 89/83/65/46. The curve between D1 and D3 is flatter in the Auditor's seeds than in mine.
- **Campaign.** The median of 4 skill-0.6 campaigns is **53 attempts**: 47 (`probe-campaign`, unmodified), plus 55, 56 and 51 (`tools/campaign.mjs`, seeds 2-4). Gate-4 build: 41.
- **Loss line.** `lim = 44 - 3.0*w - 0.5*wi + CALIB[3]`. The 3-star floor is now s0+9. A 4th CALIB entry eases the loss line for single call-outs where a clean run's saved% band is narrow.

### Should-fix 2: tick placement
Ticks are drawn at their thresholds, and the middle tick hangs below the bar. `tools/probe-tickdom.cjs` measures the real DOM on all 40 call-outs at both 390x844 and 1280x720. It finds 0/80 views with a tick more than 1 point off (largest 0.76), and 0/80 views with overlapping tick boxes.

Two gate-4 checks now give false results:
- `probe-tickpos` re-implements the old showHud spacing, so it still reports offsets.
- `probe-ui3` E compares only horizontal centre gaps, so it ignores the lowered middle tick.

### Should-fix 3: 3-star reachability
- `probe-3star` (unmodified): **no call-out without a 3-star run**.
- `tools/star3.mjs` gives per-call-out detail.

### Should-fix 4: stale failing frame
- `probe-glass4`: 0 stale frames in 0/200 runs at skill 0.6 and at skill 1.
- Gate-4 build: 794 and 1163 frames.

### Should-fix 5: 3-7 canister flash at 3 s
- `probe-counter` at 3 s: 0 call-outs with only a backdraft outcome.
- Gate-4 build: 1.

### Bookshop (gate-4 row 1)
- `probe-bookshop`, district gear, bot from 1.5 s: 29/30 wins.

### Audio (must-fix 1, measurable part)
- In-game loudness is measured with BS.1770 K-weighting, captured from the WebAudio output (`tools/loudness.cjs` + `tools/lufs.py`). Every sound, both beds and all 4 music cues sit within ±3 LU of the SFX median (about -28) in two independent runs. Report: `loudness.txt`.
- Still open: a recorded meow, and a logged human listen at default volume. Neither can be done in the sandbox.

### Covers (Cover row)
There are 3 distinct concepts, each in all 3 CrazyGames sizes:
- (a) an orange cat in peril, with fire closing in;
- (b) the firefighter spraying, with a cat in danger;
- (c) a night tower, with the ladder up to a calico cat.

They are rendered by the game itself through a cover-only close-up camera (`window.__coverCam`), with no HUD and no in-world text. At the 240x135 thumbnail the cat is about 46-57 px tall and its head about 25-30 px. See `cover-thumbnails.png`.

### Unchanged across the A/B
- Idle loses 40/40.
- 0/40 call-outs lose a cat before the player has control.
- Hint order on 1-1 is unchanged: the spray hint at 3.7 s, then the glowing-window toast at sim t 7.0, on both desktop and phone.
- The failing-glass warning leads every heat break by 2.8 s or more.
- Portrait framing is the same or better (844x390: 4/40 against 5/40).
- e2e passes 22/22, and there are 0 page errors.

### Blockers outside the sandbox
- Tech: a real low-end Chromebook and phone run (median ≤33 ms on 4-10 and 4-7), and one real-device iOS Safari pass (TestingBot needs an account).
- Audio: a recorded meow, and a human listen.
