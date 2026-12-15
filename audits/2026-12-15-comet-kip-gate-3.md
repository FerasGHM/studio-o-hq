# Audit: Comet Kip, release gate 3 (2026-12-15)

Auditor, clean context. Bar: `ventures/o-games/quality/game.md`, including "Gate hygiene" and the Cover row. Method: `skills/auditor-review`. Request: `ventures/o-games/games/comet/GATE-REQUEST-2026-12-15.md` (plus the GM's ad/SDK addendum). Previous gate: `audits/2026-12-14-comet-kip-gate-2.md` (REWORK, 3 blockers).

**Build audited:** `main` at `dfd06d8` (Comet source last changed in `5aa2875`, the ad/SDK fix).
- Exported with `git archive` to `/tmp/ck3`, then `npm ci && npm run build`: `dist/index.html` 129,298 B (63,766 B gzip), one file.
- Previous build `476c517` (gate 2) rebuilt the same way in `/tmp/ckprev3` for A/B checks.
- Headless Chromium (preinstalled). `sdk.crazygames.com` is blocked, or replaced by my own stub SDK for the ad tests.

**Probes.** The 12 gate-1 probes and 9 gate-2 probes were run unmodified from `audits/2026-12-13-comet-kip-gate/probes/` and `audits/2026-12-14-comet-kip-gate-2/probes/`. `cmp` shows all 21 match the builder's copies in `tests/probes/audit/` and `audit2/` byte for byte.
- **Fresh bot seeds:** 314159 and 577215. Neither appears anywhere in the repo. The builder used 1729, 6174, 4242 and 9090.
- **Bot runs:** `bot-time.mjs`, QUANT=2, one process per level.
  - σ45: N=15 per seed (N=30 pooled), all 86 levels.
  - σ70: N=8 per seed, all 86 levels. The 4 levels flagged as spikes, and their neighbours, were re-run at N=30 on both seeds (`bot/n30/`).
- **Gaps in the old probes, covered by new files** (new probes in `audits/2026-12-15-comet-kip-gate-3/probes/`):
  - `montage.cjs` hard-codes 80 levels, so `montage-extra.cjs` shoots levels 81 to 86.
  - `summarize.py` hard-codes gate 2's world bounds, so `summarize3.py` uses this build's bounds (29/36/21) with the same formulas.
- **New probes of my own:**
  - `mystates.mjs` builds random mid-level states, my own rather than the builder's `midstate.mjs`.
  - `marker-shots.cjs` takes the goal-marker screenshots.
  - `sdk-audit.cjs` and `sdk-doubletap.cjs` are the stub-SDK ad tests.
- **Machine:** this VM is slower than gate 2's. Perf and the hint sweep were run with no bots running, and A/B'd against the previous build on the same VM.
- No game file was edited. Nothing was committed.

## Verdict: REWORK (one narrow blocker, ads)

All three gate-2 blockers are fixed. I verified each on fresh seeds and with my own probes:
- **Unfair deaths are gone:** 0 no-escape catches on 86/86 levels.
- **Hand-made content is back:** 45 hand-made set-pieces and 41 picked levels, each with a note. Names match content, and every World 3 level uses a World 3 mechanic.
- **Off-screen goals are signposted:** every off-screen goal has an edge marker, in portrait and landscape, at the start and mid-level.

Every earlier pass still holds.

The ad/SDK change folded into this gate has one defect against the CrazyGames ad rules. A second tap during a midgame request starts the next level, so the ad then plays over live gameplay. Docs: "The player can't progress while an ad is requested or shown. Block the UI until either an `adFinished` or `adError` event occurs." In a one-tap game a double tap on "Next" or on the clear card is normal behaviour, so CrazyGames QA (which plays demo ads) is likely to hit it. The fix is a re-entrancy guard. Nothing else blocks.

## Blocker (numbered, with pass line)

1. **Midgame ad must block progress until `adFinished`/`adError`** (Platform row: "midgame ads only at natural breaks"; https://docs.crazygames.com/requirements/ads/, Midgame "Pausing").
   - **Evidence:** `logs/sdk-doubletap.log`, with a stub SDK where `adStarted` arrives 800 ms after the request:
     - Double-click "Next" 150 ms apart: `adStarted@game/Two Step adFinished@game/Two Step`. The next level was running when the ad started and while it played.
     - Two taps on the clear-card overlay: the same result.
     - A single click: `adStarted@clear/First Light`, which is correct.
     - `sdk-audit.cjs` case A, Space plus a second click during the request, gives the same result.
   - **Cause:** `nextLevel()` sets `clearsSinceAd = 0` before `await maybeAd()`. A second `nextLevel()` (button, overlay `onpointerdown`, or `press()` → `scene === 'clear'`) then skips the ad and calls `startLevel` while the first is still waiting. The endless "Again" button has the same shape.
   - **Pass line:** with a stub whose request takes ≥ 1 s and whose ad plays ≥ 1.5 s:
     - Double-click Next, double-tap the clear overlay, press Space during the request, and double-click endless "Again" (no offer shown).
     - In every case, no level or endless run starts, and `scene` stays on the card until `adFinished`/`adError`.
     - Exactly 1 `requestAd` per break.
     - Add this case to `tests/sdk.mjs`, and keep its 24/24 and my `sdk-audit.cjs` all PASS.

## Gate 2 blockers, re-run

| # | Gate 2 pass line | This build | Status |
|---|---|---|---|
| 1 | `probe-forced-deep.mjs` (PER=6) on all levels: 0 no-escape, idle min ≥ 0.8 s; `probe-forced` and DEADENDS clean | **0** no-escape on 86/86, 45,964 catches, **0** idle kills. At PER=14 (105,698 catches): 0 no-escape; only 2-31 and 3-12 kill an idle Kip, after ≥ 8.9 s. `probe-forced`: 0/0. DEADENDS silent. Calibration: the previous build still flags 2-15/3-7/3-16 (10/12/2), so the probe still detects the defect. | **PASS** |
| 2a | ≥ 40 levels with a hand-written design note; no two adjacent levels interchangeable in a blind montage | 86/86 have `note`. The 45 hand-made notes say what the level asks ("A mine splits the route: go over the top or under the bottom"). The 41 picked levels' notes are inventories ("Four moving planets and one blinking ring, with a mine on the route"). Montage (`shots/montage-*.jpg`): adjacent levels are distinguishable because W2 alternates a short hand-made set-piece with a long picked chain. | **PASS** |
| 2b | No run > 3 same signature | Longest run 3 (1-4..1-6) | **PASS** |
| 2c | No name for an absent mechanic | All names checked against contents (`logs/level-stats.tsv`, `logs/notes.txt`). Spot-checked note counts (for example, Searchlight has 5 moving planets) match the data. | **PASS** |
| 2d | Every W3 level has a hole or wormhole | 21/21 | **PASS** |
| 2e | Gate-1 lines 1, 2 and 4 on two fresh seeds at σ45 and σ70 | See the next table | **PASS** |
| 3 | Goal on screen or an edge marker pointing at it, at 390x844 and 844x390, at start and mid-level | 34 levels don't fit the screen. Screenshots of all 34 at start, plus my own random mid-level state (83 levels have one), in both orientations: 136 shots, 0 with neither goal nor marker. The game's own `goalMark` agrees: 51 on-screen, 85 marker shown, 0 neither. (`shots/marker-*.jpg`, `logs/marker-shots.log`). Whole-level fit at 390x844 is 52/86 (gate 2: 19/80). | **PASS** |

## Gate 1 lines, re-run on fresh seeds

| Line | This build (seeds 314159 / 577215) | Status |
|---|---|---|
| Content: W1+W2 ≥ 10 min at σ45 | **10.5 / 10.6 min** (W1 3.0, W2 7.5 / 7.6). σ70: 19.7 / 15.3. The builder claimed 11.7 / 11.2. Fresh seeds give less, but still above the line. | **PASS, thin margin** |
| Curve at σ45 | World means 1.25 < 1.39 < 1.76 and 1.25 < 1.37 < 1.55. Max median 2. 0 capped. 0 spikes. 1-1..1-5 first-try 0.80 to 1.0. | **PASS** |
| Curve at σ70 | World means 1.98 < 3.24 < 3.84 and 1.78 < 2.38 < 2.78. 0 capped. At N=8, 4 "spikes" (2-12, 2-15, 2-34, 3-10). **At N=30 all 4 clear the 2× line on both seeds** (`logs/n30-recheck.txt`). Max median at N=30 is 5 (≤ 8). | **PASS** |
| Windows: maximin ≥ 50 ms; ≥ 100 ms on 1-1..1-5 | Min **50 ms** (3-4 Wormhole, exactly at the line), then 67 ms (3-17, 3-19). 1-1..1-5: 142/133/117/158/217. | **PASS (at the line)** |
| Text ≤ 6 words | Longest: "Click/Tap when dots reach the flag" (6), "Blinking rings catch only when lit" (6). | **PASS** |

## Ad / SDK addendum, verified with my own stub SDK (`logs/sdk-audit.log`)

| Claim / requirement | Result |
|---|---|
| Rewarded offer only once an ad has actually played | **VERIFIED.** No offer before any ad, or after `adCooldown`. The offer appears after one midgame played. |
| `adsDisabled` / `adblock` turn ads off: no offer, no further requests, game continues | **VERIFIED** for both codes: 1 request, then none. 0 console errors. |
| Rewarded `adError` gives "No ad right now", no revive, no dead button | **VERIFIED.** |
| Reward only on `adFinished`; one request on a double click | **VERIFIED.** The scene stays "over" during the ad and revives after it. |
| No midgame on a card that offered rewarded | **VERIFIED.** |
| Audio muted on `adStarted`, not on request | **VERIFIED** in code (`setAdPause` on start/end callbacks). |
| No `gameplayStart` while an ad plays | **VERIFIED** on the single-click path. |
| Tutorial text by SDK device type | **VERIFIED:** desktop "Click…", mobile and tablet "Tap…". The big cue word stays "TAP!" on desktop (should-fix 2). |
| Midgame blocks progress until finished/error | **FAIL** (blocker 1). |
| Rewarded "not on every death" | **Should-fix 1.** The endless card offers "Continue (watch ad)" on the first death of **every** run once one ad has played. One per run is defensible, but CrazyGames names "not on every death" explicitly. |
| Builder `tests/sdk.mjs` | Re-run: 24/24, "sdk OK". It has no double-input case. |

## Bar, row by row

| Row | Result | Evidence |
|---|---|---|
| Start | **PASS.** First accepted tap 144 to 198 ms (plain), 1.10 to 1.39 s (slow 4G + 4x CPU). No menu. | `probe-first10.log` |
| Learnability | **PASS, with a watch item.** Literal hint at 390x844: RT 250 to 4000 ms gives 30/30. RT 100 to 200 gives 29 to 30/30 (portrait) and 28/30 (landscape). On this slower VM the previous build does the same or worse (RT 100: 27/30), and the tutorial code is unchanged, so this is not a regression. The misses happen when the cue shows before the orbit freezes (`heldAtTap` < N). A 60 s idle holds on the cue with 0 deaths. | `probe-hint-sweep*.log`, `net-idle.log` |
| Feel | **PASS.** Death to next tap 352 to 409 ms plain. With 4x CPU + slow 4G, 376 to 519 ms (2 of 27 samples over 500 ms). | `probe-first10.log` |
| Fairness | **PASS.** 0 no-escape catches on all hops; min window 50 ms. | above |
| Content | **PASS.** 86 levels, 3 worlds, 45 hand-made. W1+W2 10.5 min on fresh seeds. | above |
| Progression | **PASS** (unchanged; touch probe: map fits, comets screen, best %). | `probe-touch-play.log` |
| Look | **PASS.** One style. Goal marker reads clearly. Kip is drawn at ≥ 8 px (renderer; `probe-view-kip` pre-scale count is 53 by design). | shots |
| Audio | **PASS.** Reference −20.0. Music −24.5 / −24.5 / −24.6 LUFS. SFX momentary max −17.1 to −24.4. True peak **−4.0 dBTP**. Human listen outstanding. | `probe-loudness-pcm.log` |
| Tech | **PASS in the sandbox, perf inconclusive.** 129 KB, 1 external request (SDK). 0 console errors other than the blocked SDK, across e2e, 18 first-10 s sessions, touch play, the 86-level montage, 136 marker shots, 60 s idle and all stub-SDK runs. **4x CPU perf on this VM:** the share of frames over 20 ms is 5 to 18% at 1280x720@1 and 44 to 60% at 390x844@3 and 800x450@2 (median 16.7 to 33.3 ms). The previous build on the same VM is about the same (endless 390x844@3: 47% vs 44%), so this is not a regression. This VM is slower than gate 2's (bare canvas baseline 0 to 2%). The real low-end device check now matters more. | `probe-perf*.log` |
| Platform | **FAIL** (blocker 1). Everything else verified, above. | `sdk-*.log` |
| Cover | **Provisional, unchanged.** Covers d/f are unchanged since gate 2 and read at 240x135 (`shots/covers-df-240.png`). The blind judgement beside the real top 5 is still impossible: `crazygames.com` and `imgs.crazygames.com` return 403 from the proxy. | — |
| Originality | **PASS.** | — |

## Gate-request claims, verified

| Claim | Status |
|---|---|
| Deep probe 0 no-escape, 0 idle kills on 86 | **VERIFIED** (and at PER=14). |
| 45 hand-made back; 41 picked and renamed; 86/86 notes | **VERIFIED** (45 `note:` + 41 `"note":` in `levels.js`). |
| Longest run 3; W3 21/21 | **VERIFIED.** |
| W1+W2 11.7 / 11.2 min | **VERIFIED in kind:** 10.5 / 10.6 on fresh seeds. Passes, but with less margin than claimed. |
| No spikes at either σ on 4 seeds | **VERIFIED at N=30.** At N=8 my seeds show 4 noise spikes, all gone at N=30. |
| Goal marker 0 fails | **VERIFIED independently** (my own mid-states and screenshots). |
| Maximin min 50 ms | **VERIFIED exactly.** |
| Fit 52/86 | **VERIFIED.** |
| Ad fix: 4 behaviours, stub test 24/24 | **VERIFIED**, but the test misses the double-input case (blocker 1). |
| Ring cut-off 10.5% unchanged | **VERIFIED** (110/1051). |

## Beside the category's top one-tap games

Compared from general knowledge with Stickman Hook, Drift Boss, Space Waves and Level Devil (their portal pages are blocked):
- **World 1 and World 3** now read as hand-made: each montage tile has its own idea (Fork, Backtrack, Spiral In, Hook Shot, Twin Pull, Portal Pair, Ion Crown).
- **World 2 is the weakest:** 21 of 36 levels are 6- to 8-hop picked chains.
  - At the start, in portrait, they look alike: Kip at the bottom, a column of drifting planets, a marker at the top.
  - Their notes describe inventory, not intent.
  - They sit between distinct hand-made set-pieces, so the world no longer feels padded, but it is still the part a reviewer would call "samey".
- **Would a paying player accept it beside the top 5?** Yes, for content, feel and fairness. I would not submit it with an ad flow that can play a video over a running level.

## Should-fix (not blocking)

1. **Cap the endless rewarded offer.** For example, at most once per 3 minutes or every other run (docs: "not on every death").
2. **Make the big desktop cue match.** It says "TAP!" while the hint says "Click…"; use "CLICK!" on desktop.
3. **Hold the 1-1 orbit from the moment the cue shows**, so a literal tap 100 to 200 ms after the cue can't miss on slow frames. Include this in the low-end device check.
4. **3-4 Wormhole's 50 ms window** is exactly at the line. Ease it by a few ms for margin.
5. **Rewrite the 41 picked levels' notes** as intent ("what it asks"), and consider trimming W2's 7-hop chains (carried from gate 2).
6. **Ring cut-off at the edge** is still 10.5%.

## Outstanding before submission (outside the sandbox)
- iOS Safari real-device pass (TestingBot).
- A low-end Android device frame check. More important now: on this VM, 4x CPU throttling halves the frame rate at DPR ≥ 2.
- Cover blind judgement beside the real top 5.
- A human listen.
- Feras's board hold.

## Lesson candidates
- **Ad flows need a double-input test.** Every awaited ad call behind a button is a re-entrancy hazard. Single-click stub tests passed 24/24 and missed it. Add "second input during request" to the playbook's SDK checklist.
- **Re-baseline perf on every gate's VM.** Absolute frame numbers moved between sandboxes with no code change. Only same-VM A/B against the previous build is comparable.
