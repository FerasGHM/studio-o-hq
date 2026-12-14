# Audit: Comet Kip, release gate 2 (2026-12-14)

Auditor, clean context. Bar: `ventures/o-games/quality/game.md`, including "Gate hygiene" and the Cover row. Method: `skills/auditor-review`. Request: `ventures/o-games/games/comet/GATE-REQUEST-2026-12-14.md`. Previous gate: `audits/2026-12-13-comet-kip-gate.md` (REWORK, 5 blockers).

**Build audited:** `main` at `c66e4b3` (Comet source last changed in `476c517`).
- Exported with `git archive` to `/tmp/ck2`, then `npm ci && npm run build`: `dist/index.html` 130,092 B (62,519 B gzip), one file.
- Previous build `cd8d906` rebuilt the same way in `/tmp/ckprev2` for A/B checks.
- Headless Chromium (preinstalled), `sdk.crazygames.com` blocked. Sim probes import the unmodified `src/sim.js` and `src/levels.js`.

**Probes.** The 12 gate-1 probes were run **from `audits/2026-12-13-comet-kip-gate/probes/`**. `cmp` shows all 12 match the builder's copies in `tests/probes/audit/` byte for byte. No probe was edited.
- **Fresh bot seeds:** 8675309 and 271828. Neither appears anywhere in the repo. The builder used 4242, 9090 and 31337, and its screening tools use 1+ and 50000+.
- **Bot runs:** `bot-time.mjs`, QUANT=2, one process per level. σ45: N=15 per seed (N=30 pooled). σ70: N=8 per seed, plus N=30 re-runs of every level the N=8 run flagged and of their neighbours (`bot/n30-recheck/`).
- **New probes of my own** (in `audits/2026-12-14-comet-kip-gate-2/probes/`):
  - `probe-forced-deep.mjs`: the gate-1 forced-death probe, extended to catches on every reachable planet.
  - `forced-pairs.mjs` and `why.mjs`: diagnose the forced deaths.
  - `lvstats.mjs`: level signatures.
  - `montage.cjs` and `portrait-shots.cjs`: screenshots.
  - `net-idle.cjs`: requests and 60 s browser idle.
- **Machine contention:** another audit shared this machine (load 5 to 11 on 4 cores). Perf was re-measured with my bots paused, against a fresh baseline. Earlier contended perf runs are kept in the logs but not used.
- No game file was edited. Nothing was committed.

## Verdict: REWORK

The rework fixes what gate 1 asked for, on fresh seeds:
- **Content:** a good player now needs about **12 min** for Worlds 1 and 2.
- **Curve:** it rises W1 < W2 < W3 at σ45 and σ70.
- **Windows:** every level has a best-route window of at least 83 ms.
- **Hints:** no string is longer than 6 words.
- **Audio:** true peak is −3.9 dBTP.
- **Kip size:** Kip is drawn at 8 px or more.
- **Frame pacing** under 4x CPU is far better than the previous build's.

The game is still below the bar in three places:
1. **Same unfair death as before, on later hops.** Gate 1's forced-death probe tests only the first hop, so it passes. Extended to every reachable planet, it finds catches that die **0.02 to 0.08 s** later with no launch that escapes, on 2-15, 3-7 and 3-16. 2-15 is the level in the store preview video. This is the death class that gate 1 blocked.
2. **The 80 levels are generated chains, and World 2 is padded.**
   - 79 of 80 levels come from `tools/gen.mjs`. The 45 hand-tuned levels were deleted. The bar asks for "hand-tuned levels".
   - World 2 opens with **8 levels in a row** that use the same single mechanic (moving planets only).
   - **7 levels are named for something they don't contain** ("First Mine" and "Minefield" have no mines; "Guard Dog" and "Patrol" have no patrolling mine).
   - **3 World 3 levels** use no World 3 mechanic.
   - The 10-minute line is met by volume and length: each W2 level is a 6 to 7 hop chain taking about 14 s per clear. It is not met by more ideas.
3. **The goal is off-screen with no direction marker on 61 of 80 levels in portrait.** The whole level fits on 19/80 (it was 45/45). The only cue is a distance bar.

Everything else holds or improved. These three are level-generation and camera fixes, not a structural problem, so there is no KILL case.

## Blockers (numbered, with pass lines)

1. **No catch that dies before the player can act, on any hop** (Fairness row: "every death is clearly the player's fault"; this is gate 1 blocker 3 on hops its probe did not reach).
   - **Evidence:** `probe-forced-deep.mjs` sampled 71,671 catches over all reachable planets (`logs/probe-forced-deep.log`).

     | Level | Catches with no escape | Fastest idle death | Hop (`logs/forced-pairs.log`) |
     |---|---|---|---|
     | 2-15 Lantern Walk | 10 | 0.03 s | 7 of 66 catches on the 3 → 4 forward hop |
     | 3-7 Loop the Hole | 12 | 0.02 s | |
     | 3-16 Last Light | 2 | 0.08 s | |

     3-11 Singularity also kills an idle Kip after 0.27 s, though an escape exists. `why.mjs` names the cause each time: a moving planet carries its orbit ring through a **neighbouring planet's** sweeper circle. Sweepers were moved off their own ring, but no one checked them against other planets' moving rings.
   - **Calibration:** on the previous build the same probe flags 2-4 and 2-9, the levels gate 1 blocked, so the probe measures the defect gate 1 meant.
   - **Pass line:** on all 80 levels, `GAME=… node probe-forced-deep.mjs` (PER=6, as filed) shows `catchesWithNoEscapeBeforeDeath` = 0, and `idleSecondsToDeath.min` ≥ 0.8 s wherever `killedIfIdle` > 0. `probe-forced.mjs` and DEADENDS must stay clean.
2. **Content must be hand-tuned levels with distinct ideas, not padded generated chains** (Content row: "at least 40 hand-tuned levels across 3+ worlds"; Minimum: "nothing that looks like a template").
   - **Evidence:** `logs/level-stats.tsv` and `shots/montage-w1/w2/w3-800x450.jpg`.
     - **Provenance:** 1/80 levels is hand-made. Levels were picked and ordered by bot screening.
     - **Repeated signatures:** runs of levels with the same mechanic set are 2-1..2-8 (8, moving planets only), 1-6..1-9 (4, no mechanic), 1-1..1-4 (4) and 2-9..2-12 (4).
     - **Repeated shape:** 13 levels share the signature "move" alone. Every W2 level is a 6 to 7 hop chain and every W3 level a 7 to 8 hop chain.
     - **Names that don't match:** the names were carried over from the deleted hand-made campaign. Mismatches are 1-6 First Mine (no mine), 1-9 Minefield (no mine), 2-6 Patrol (no sweeper), 2-18 Two Dogs (one sweeper), 2-19 Guard Dog (no sweeper), 2-21 Heartbeat (no blinking ring) and 3-11 Singularity (no black hole).
     - **World 3 without its mechanics:** 3-11, 3-12 and 3-14 have no black hole or wormhole. 3-14 Dark Tide is moving planets only, which is a World 2 level.
   - **Gate-1 comparison:** the old 45 levels had 2 to 4 hops each and a distinct set-piece per name (`logs/level-stats-prevbuild.txt`).
   - **Pass line:**
     - **(a)** At least 40 levels carry a hand-written design note in `levels.js` (one line: what the level asks of the player), and the Auditor's blind montage read finds no two adjacent levels interchangeable.
     - **(b)** `lvstats.mjs` shows no run of more than 3 consecutive levels with the same mechanic signature.
     - **(c)** No level is named for a hazard or mechanic it lacks.
     - **(d)** Every World 3 level contains a black hole or a wormhole.
     - **(e)** After the change, gate 1 blockers 1, 2 and 4 still pass with `bot-time.mjs` on two fresh seeds at σ45 and σ70: W1 + W2 ≥ 10 min at σ45.
     - Cutting padded levels is fine if (e) still holds.
3. **An off-screen goal must be signposted** (Gate hygiene: "any off-screen target is clearly signposted").
   - **Evidence:** `probe-view.mjs` shows the whole level fits on **19 of 80** levels at 390x844. Its "/45" denominator is hard-coded; there are 80 levels. On the previous build it was 45/45.
   - **What the player sees:** at the start of 2-1, 2-15 and 3-15 in portrait the goal is not on screen (`shots/portrait-390x844-goal-offscreen.jpg`). The only cue is the "Distance to goal" bar, which gives no direction. 10.5% of near-planet rings are cut by the screen edge (204/1934).
   - **Pass line:** on every level where the whole level does not fit, the goal is on screen or an on-screen edge marker points at it, at 390x844 and 844x390. Checked by a screenshot set at level start plus one mid-level shot per world.

**Carried check (gate 1 blocker 2, σ70 curve).** One marginal spike remains.
- 2-29 Night Market has a σ70 median of **4.5** at N=30 on seed 271828. Its 4 neighbours' median is 2.0, so the 2× line is 4.0.
- On seed 8675309 (N=8) the median is 2.5, and the builder's seeds give 2 to 3.
- This is not a separate blocker. Blocker 2's re-order must re-run this line, and 2-29 must pass it.

## Gate 1 blockers, re-run on fresh seeds

| # | Gate 1 pass line | This build | Status |
|---|---|---|---|
| 1 Content | `bot-time` W1 + W2 at σ45 ≥ 10 min | **12.1 min** (seed 8675309), **12.4 min** (seed 271828). W1 3.3 / 3.5 min, W2 8.9 / 8.9 min. σ70: 21.8 / 21.9 min. | **PASS** (but see blocker 2 on how) |
| 2 Curve | W1 < W2 < W3 at σ45 and σ70; no spike; 1-1..1-5 first-try ≥ 0.5 at σ45; 0 capped at σ45; median ≤ 5 at σ45 and ≤ 8 at σ70 | σ45 world means 1.17 < 1.48 < 1.67 and 1.32 < 1.51 < 1.74. Max median 2. 0 capped. 0 spikes. 1-1..1-5 first-try 0.73 to 1.0. σ70 world means 2.02 < 3.76 < 5.38 and 2.24 < 3.60 < 4.38. Max median at N=30 is 6.5 (3-11). The N=8 reading of 9 on 3-11 re-ran at N=30 on 3 seeds as 4.5 / 4 / 6.5. σ70 capped: 1 on 3-11 on two seeds (allowed). One marginal spike, 2-29 (above). | **PASS at σ45. σ70: one marginal spike** |
| 3 Forced deaths | `probe-forced` min ≥ 0.8 s and 0 no-escape; DEADENDS silent | As filed: **PASS**. Only 3-16 kills when idle, after ≥ 5.22 s, with 0 no-escape. DEADENDS prints nothing. **The same probe extended past hop 1 fails** (new blocker 1). | Literal PASS, intent FAIL |
| 4 Windows | maximin ≥ 50 ms; ≥ 100 ms on 1-1..1-5 | Min **83 ms** (3-6, 3-10); 2-18 is 92 ms. 1-1..1-5: 142 / 183 / 192 / 175 / 183 ms. | **PASS** (matches the request exactly) |
| 5 Text ≤ 6 words | grep | Longest: "Tap when dots reach the flag" and "Blinking rings catch only when lit" (6). Toasts: 3 to 5 words. | **PASS** |

## Bar, row by row

| Row | Result | Evidence |
|---|---|---|
| Start | **PASS.** First accepted tap 0.18 to 0.43 s from navigation (9 runs). With slow 4G + 4x CPU: 1.32 to 1.90 s. No menu. | `probe-first10.log` |
| Learnability | **PASS.** Real touch, literal hint: RT 100 to 4000 ms gives 30/30 at every step in both orientations. RT 0 to 50 ms gives 27 to 30/30. Every string is ≤ 6 words. A browser idle of 60 s holds on the cue with 0 deaths. | `probe-hint-sweep.log`, `net-idle.log` |
| Feel | **PASS.** Death to next accepted tap: 358 to 428 ms plain, 391 to 665 ms at 4x CPU on a loaded machine. The miss cycle is shortened (code: doomed flights fast-forward). | `probe-first10.log`, `main.js` |
| Fairness | **FAIL** (blocker 1). Windows pass (min 83 ms). | `probe-forced-deep.log`, `forced-pairs.log` |
| Content | 80 levels / 3 worlds. 10+ min: PASS by bot. "Hand-tuned", variety: **FAIL** (blocker 2). | `level-stats.tsv`, montages |
| Progression | **PASS.** Level map, comets by stars, best % on open uncleared tiles (`main.js:510`), local + SDK save. The map fits 30 to 34 tiles at 390x844 and 844x390. | `touch-390x844-map.png`, `probe-touch-play.log` |
| Look | **Partial.** One vector style, Fredoka. Kip is drawn at ≥ 8 px (`main.js:292`; `probe-view-kip.mjs` reports pre-scale camera size, 71 levels < 8 px before scaling, by design). Whole level fits 19/80 in portrait, and the goal is unsignposted (blocker 3). Names don't match content (blocker 2). | `probe-view.log`, shots |
| Audio | **PASS.** Raw PCM; the reference reads −20.0. Music is −24.5 / −24.5 / −24.6 LUFS. SFX momentary max −17.0 to −24.5. Max true peak **−3.9 dBTP** (launch); the request said −3.8. A master limiter at −6 dB threshold is in the code. Human listen outstanding. | `probe-loudness-pcm.log` |
| Tech | **PASS in the sandbox.** 130 KB, 1 external request (SDK). 0 console errors other than the blocked SDK, across e2e, 18 first-10-s sessions, touch play, 80-level montage and 60 s idle. **Perf at 4x CPU, bots paused:** median 16.7 ms on every scene. Frames over 20 ms: 2 to 3% at 1280x720@1, 10% at 390x844@3 (bare-canvas baseline 2.5 to 4.5%), 3 to 8% at 800x450@2. Previous build, same run, endless: 13 / 18 / 27%. iOS Safari and a low-end device are outstanding. | `probe-perf-run3*.log`, `probe-perf-baseline-run3.log` |
| Platform | Code review only, unchanged from gate 1: gameplayStart/Stop, loading, midgame ads at breaks, optional revive. | — |
| Cover | **Provisional, unchanged.** Covers d/f are byte-identical to gate 1. They read at 240x135 (`shots/covers-df-240.png`). The blind judgement beside the real top 5 is still impossible: `crazygames.com` and `imgs.crazygames.com` are refused by the proxy (403). | — |
| Originality | **PASS.** | — |

## Gate-request claims, verified

| Claim | Status |
|---|---|
| W1 + W2 12.0 / 13.1 / 14.0 min | **VERIFIED in kind:** 12.1 / 12.4 on fresh seeds. |
| Curve passes on all six runs | **VERIFIED at σ45.** At σ70 one marginal spike (2-29) appears on one fresh seed. |
| Forced: only the finale kills, after ≥ 5.2 s; 0 no-escape | **VERIFIED for the probe as written (hop 1 only). INCOMPLETE:** later hops kill in 0.02 s (blocker 1). |
| DEADENDS silent; solve 80/80 3-star | **VERIFIED.** 80 OK, 0 BAD, 1 via recorded route (`builder-solve.log`). |
| Maximin min 83 ms; 1-1..1-5 142/183/192/175/183 | **VERIFIED exactly.** |
| Text ≤ 6 words | **VERIFIED.** |
| True peak −3.8 dBTP; music −24.5/−24.5/−24.6 | **VERIFIED** (−3.9 dBTP). |
| Kip ≥ 8 px drawn | **VERIFIED** in code (renderer scale). |
| Best % on map; "Clear the previous level first" | **VERIFIED.** |
| Idle 0 wins / 0 deaths; e2e OK | **VERIFIED.** |
| Touch play + map fit | **VERIFIED:** 24/24 sample levels cleared by touch, all UI by touch, map fits, 0 errors. |
| "Your probes pass" for map/camera fit | **OMITTED FACT.** `probe-view.mjs` shows the whole level now fits on only 19/80 levels (was 45/45). The builder's own `view.txt` shows the same, but the request does not mention it. |
| Perf "unresolved" | **Better than stated.** With the machine unloaded, 2 to 10% of frames are over 20 ms, near baseline at 1280x720. The low-end device check is still needed. |

## Beside the category's top one-tap games

Compared with Stickman Hook, Drift Boss, Space Waves and Level Devil (from general knowledge; their portal pages are blocked from the sandbox):
- **On par:** look, juice, instant start, fair windows, and frame pacing.
- **Behind:** level identity.
  - Top games' levels are remembered by their set-pieces.
  - Here, World 2 reads as 34 variations of "a chain of drifting planets". Its montage is hard to tell apart level by level.
  - The names promise mines and guard dogs that aren't there.
  - A W2/W3 level is 14 to 15 s of mostly orbit-waiting (65% of clear time). A miss on hop 7 replays the whole chain.
- **Would a paying player accept it today?** They would accept the first 10 minutes. By mid-World 2 the sameness and an occasional "caught, then dead" would read as cheap.
- Fix blockers 1 to 3 (fewer, named, distinct levels are fine if the 10-minute line holds) and it is a credible peer.

## Should-fix (not blocking)

1. Fix `probe-view.mjs`'s "/45" denominator in a builder copy, and have the builder's own forced probe walk every hop. This is a lesson, below.
2. Shorten long W2/W3 chains, or add a mid-level checkpoint. Today a late miss replays 6 to 7 hops.
3. 10.5% of near-planet rings are cut by the screen edge in follow-camera levels.

## Outstanding before submission (outside the sandbox)

- iOS Safari real-device pass (TestingBot).
- A low-end device frame check.
- Cover blind judgement beside the real top 5 (needs `imgs.crazygames.com` allowed, or the covers saved by hand).
- A human listen.
- Feras's board hold.

## Lesson candidates

- **A pass line tied to a probe inherits the probe's blind spots.** Gate 1's forced-death probe sampled only the first hop. The builder met it exactly, and the same defect survived on hop 3 to 4. Pass lines should state the property ("on every reachable planet"), not only the probe.
- **Generated levels need a provenance and variety check at the gate.** Level count went from 45 to 80 by replacing the hand-tuned set with generator output that reuses the old names. A signature-run check and a name/content check catch this in seconds (`lvstats.mjs`).
- **Bot medians at N=8 are too noisy for the spike rule.** At N=8 there were three "spikes" (3-11, 2-11, 2-29). At N=30, 3-11 and 2-11 were gone, and only 2-29 held, marginally. Use N ≥ 30 for any curve line.
