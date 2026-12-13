# Audit: Comet Kip, release gate (2026-12-13)

Auditor, clean context. Bar: `ventures/o-games/quality/game.md`, including "Gate hygiene" and the Cover row. Method: `skills/auditor-review`. The verdict is SHIP, REWORK or KILL. A row below the bar is never SHIP. Checks that cannot be done in the sandbox are listed as outstanding pre-submission items. They do not fail the gate on their own.

**Build audited:** `main` at `e53c8bf` (Comet source last changed in `cd8d906`).
- I exported it with `git archive` to `/tmp/ck`, then ran `npm ci && npm run build`. Output: `dist/index.html`, 102,003 B (55,066 B gzip).
- The previous build `cd8d906^` was rebuilt the same way in `/tmp/ckprev` for A/B checks.
- Browser probes ran in the preinstalled headless Chromium with `sdk.crazygames.com` blocked. Sim probes import the unmodified `src/sim.js` and `src/levels.js`.

**Evidence:** `audits/2026-12-13-comet-kip-gate/` (`probes/`, `logs/`, `shots/`).
- Builder probes, re-run unmodified: e2e, idle, solve, direct, DEADENDS, hint (150/250/600 ms, N=30), loudness, and bot (N=30 × 45 levels). Logs are `logs/builder-*.log`.
- My own probes:
  - `bot-audit.mjs` / `bot-time.mjs`: the builder's bot with fresh seeds, 60 Hz input quantisation, σ 45 and 70 ms, and attempt time.
  - `probe-windows.mjs`: launch-window widths, plus the best-case (maximin) route per level.
  - `probe-forced.mjs`: deaths in orbit after a catch.
  - `probe-hint-sweep.cjs`: real touch taps at RT 0 to 4000 ms after the cue.
  - `probe-first10.cjs`: first accepted tap and restart time, plain and slow-4G + 4x CPU.
  - `probe-touch-play.mjs`: real touch play and UI at 390x844 and 844x390.
  - `probe-view.mjs`: camera fit and Kip size on screen.
  - `probe-loudness-pcm.cjs`: raw PCM capture with a −20 dBFS reference sine.
  - `probe-perf*.cjs`: frame times with a baseline.
- No game file was edited. Nothing was committed.

## Verdict: REWORK

Comet Kip looks and feels like a finished small game:
- It opens instantly.
- The tutorial works.
- Portrait is fixed.
- Audio is measured and even.
- It throws 0 console errors.
- It weighs 100 KB.

It is still below the bar in three areas: content depth, the difficulty curve, and two kinds of unfair deaths.
- **Too short.** A good player (the builder's own bot, σ 45 ms) clears Worlds 1 and 2 in about **4 minutes** of wall time. The bar asks for 10+.
- **The curve does not rise.** World 2 is easier than World 1 in the builder's data and in both of my runs. The spikes sit at 1-4, 1-12, 3-9 and 3-12.
- **Unfair deaths.**
  - On 2-4 and 2-9, a sweeper on the orbit ring can kill Kip **0.08 s after a successful catch**.
  - In 3-9 the best route has a **17 ms** window, one frame at 60 Hz.

Several of the gate request's claims do not survive re-measurement (table below). This is level tuning and content, not structure, so there is no KILL case.

## Blockers (numbered, with pass lines)

1. **Content: a good player needs 10+ minutes to finish Worlds 1 and 2.**
   - Measured with `bot-time.mjs` (σ 45 ms, 60 Hz taps, N=15 per level, fresh seeds). Simulated attempt time for W1 + W2 is 189 s over 49.8 attempts. Adding 0.45 s per restart and 1.5 s per clear panel gives **about 4.0 min** (W1 1.7 min, W2 2.3 min).
   - A sloppier player (σ 70 ms, `audit-bot-s70-q2.log`) needs 112 attempts, roughly 8.5 min by the same method.
   - Playtest 2's exact-aim player cleared 8 of 9 sampled levels in 1 to 4 tries.
   - **Pass line:** the `bot-time.mjs` estimate for W1 + W2 at σ 45 is ≥ 10 min, or the same probe shows equivalent depth (for example, 3-star replays required for World 2 and 3 unlocks) without breaking blockers 2 to 4.
2. **The difficulty curve must rise, with no spikes.**
   - **Builder data:** mean first-try clear rate by world is 0.59 / **0.63** / 0.41.
   - **My σ 45 run on fresh seeds:** 0.62 / **0.68** / 0.44. Mean attempts summed per world are 28.5 / **23.8** / 39.8.
   - **My σ 70 run:** 67.4 / **45.0** / 77.3 attempts.
   - So World 2 is the easiest world on every run.
   - **Spikes** (median attempts; first-try rate in brackets):
     - **1-4 Small World:** σ 70 median 6, p90 29. σ 45 first-try 0.23, while its neighbours are at 0.87 and 1.0. This happens in the player's first minute.
     - **1-12 Slalom:** σ 70 median 7.
     - **3-9 Loop the Hole:** σ 45 median **5.5** on fresh seeds, which breaks the builder's own "≤ 5" line (the builder's seeds give 3.5). σ 70 median 9.5, with 1 capped run.
     - **3-12 Gravity Gate:** σ 70 median 6, with 2 capped runs.
   - **Pass line,** with `bot-audit.mjs` at QUANT=2 on two fresh seed sets, at both σ 45 and σ 70:
     - World mean attempts rise strictly W1 < W2 < W3.
     - No level's median exceeds 2× the median of its 4 neighbours.
     - Levels 1-1 to 1-5 have first-try ≥ 0.5 at σ 45.
     - 0 capped runs at σ 45.
     - No level median > 5 at σ 45 or > 8 at σ 70.
3. **No death that the player cannot act on (2-4 Guard Dog, 2-9 Two Dogs).**
   - In both levels, a sweeper circles exactly on the middle planet's orbit ring (rad 66 = o 66).
   - `probe-forced.mjs`: every sampled catch dies if the player stays idle: 10/10 on 2-4, 9/9 on 2-9. Time to death is min **0.09 / 0.08 s**, median 0.86 / 0.70 s.
   - **4/10** catches on 2-4 and 1/9 on 2-9 have no launch before death that reaches any planet. The player is dead on arrival.
   - The builder's idle probe misses this because it idles only on the start planet. Its DEADENDS check flags exactly these planets (`builder-deadends.log`: "24 Two Dogs DEAD END at planet 1, 2"), yet the gate request says every planet can reach the goal.
   - **Pass line:** `probe-forced.mjs` reports `killedIfIdle` with min ≥ 0.8 s and `catchesWithNoEscapeBeforeDeath` = 0 on every level, and DEADENDS prints nothing.
4. **Every level has a fair best-case launch window.**
   - `probe-windows.mjs` measured the maximin route, the widest worst-hop window to the goal.
   - **3-9 Loop the Hole: 17 ms.** That is one frame at 60 Hz, and at 30 fps it can be skipped on a lap. The previous build had 33 ms; the 13 Dec World 3 ring tightening halved it.
   - Also tight: 1-13 and 3-3 at 50 ms; 1-4 and 3-12 at 58 ms.
   - In my real-touch play, an exact-aim player with only frame and harness jitter failed **6/6** on 3-3 (844x390) and 6/6 on 3-15 (390x844).
   - **Pass line:** maximin ≥ 50 ms (3 frames) on every level, and ≥ 100 ms on 1-1 to 1-5. 1-1 counts as passing through the hold.
5. **No on-screen text longer than 6 words** (Learnability row).
   - The 1-1 hint "Tap when the dots reach the flag" has 7 words.
   - **Pass line:** every string in `hintFor`, the tutorial and the toasts is ≤ 6 words. The probe is a grep.

## Bar, row by row

| Row | Result | Evidence |
| --- | --- | --- |
| Start | **PASS.** First accepted tap at 0.19 to 0.41 s from navigation (9 runs). With slow 4G + 4x CPU: 1.1 to 1.55 s. No menu. | `probe-first10.log` |
| Learnability | **Partial.** Following the hint literally works: real touch, RT 150 to 4000 ms gives 10/10 at each step, both orientations. RT 0 to 100 ms gives 8 to 10/10. The builder's probe at RT 150/250/600 ms gave 30/30 each, in both orientations (the builder ran 250 ms at N=10 only). The 7-word hint fails (blocker 5). | `probe-hint-sweep.log`, `builder-hint.log` |
| Feel | **PASS.** Death to the next accepted tap: 420 to 490 ms (plain), 441 to 658 ms (4x CPU, 6/27 over 500 ms). Every event has SFX plus particles or shake. Note: a missed shot flies up to 1.42 s before it fizzles, so a miss cycle is about 1.9 s. | `probe-first10.log`, `sim.js` RANGE |
| Fairness | **FAIL** (blockers 3 and 4) | `probe-forced.log`, `probe-windows-maximin.log` |
| Content | 45 levels in 3 worlds: yes. "10+ min for W1 to 2": **FAIL** (blocker 1). The curve is not rising (blocker 2). | `audit-bot-*.log` |
| Progression | **Mostly.** There is a level map, 11 comets by star count (6 to 135), and local + SDK saves. The best % per level is saved (`rec.best`) but **never shown**. | `main.js` lines 121, 498-506 |
| Look | **PASS.** One vector style, Fredoka (OFL). At 390x844 the whole level fits on 45/45 levels (rotated view). Kip's radius is 6.3 to 10.7 px, and **15/45 levels are under the builder's own 8 px line** (as low as 6.3 on 3-15). At 800x450 it is 7.3 to 12.4 px. | `probe-view*.log`, `shots/montage-*.jpg` |
| Audio | **PASS on levels.** Measured from raw PCM; the meter reads −20.0 LUFS on a −20 dBFS reference. Music is −24.4 / −24.4 / −24.6 LUFS. Gameplay SFX momentary max is −18.5 to −20.5, UI is −25.6 and −23.7. The gate request's "peaks ≤ −3.1 dBFS" is **wrong**: true peak is −1.3 dBTP on launch and −2.4 on die. The builder's own probe re-run reads −0.9. Mute toggles exist, and resume runs on pointerdown, touchend, click and keydown. Human listen is outstanding. | `probe-loudness-pcm.log`, `builder-loudness.log` |
| Tech | 102 KB, 1 external request (SDK). `user-select:none` is set. 0 console errors: e2e, 18 first-10 s sessions, touch play, perf. Physics uses a fixed 120 Hz step. **Frame rate:** with 4x CPU the median is 16.7 ms (the metric used at earlier gates), **but 9 to 30% of frames run over 20 ms** (p95 33 ms) on 3-15 and in endless. A plain canvas page drops 0 to 1%. Without throttling, 0 frames go over 20 ms. iOS Safari is outstanding. | `probe-perf*.log` |
| Platform | Code review only: gameplayStart/Stop and loading events are present, midgame ads only at clear or game over, and the rewarded revive is optional. Not exercised against the live SDK. | `platform.js`, `main.js` |
| Cover | **Provisional.** d (primary) and f (A/B) read at 240x135 (`shots/covers-def-240.png`): big face, clear contrast, real game props. Kip's face is about 38 to 41 px at 240 px, below the playbook's ≥ 50 px. The bar requires a blind judgement **beside the real top-5 category covers**. That has never been done: imgs.crazygames.com and crazygames.com are refused by the proxy (403) this round too, as in both 11 Dec audits. | `covers-def-240.png` |
| Originality | **PASS.** Orbit release-timing is distinct from Space Waves (hold), Stickman Hook (swing) and Level Devil. | — |

## Gate-request claims, verified

| Claim | Status |
| --- | --- |
| Literal hint 29-30/30 at 150/250/600 ms | **VERIFIED.** 30/30 at all three, both orientations. |
| Idle: 0 wins, 0 deaths in 45 × 60 s | **VERIFIED, but incomplete.** It idles only on the start planet. Idle after a catch dies on 2-4, 2-9 and 2-13 (2-13 after 4.8 s or more). |
| Worst median 3.5 attempts, 0 capped | **VERIFIED on the builder's seeds**: exact reproduction, 45/45 rows identical. **Not robust:** fresh seeds with 60 Hz quantisation give 5.5 (3-9). |
| "Difficulty rises into World 3" | **WRONG as a curve.** W2 is easier than W1 on every run, including the builder's own (0.59 → 0.63). |
| 45/45 solvable with 3 stars | **VERIFIED** (`builder-solve.log`). |
| "Every planet can still reach the goal" | **WRONG.** DEADENDS flags 2-9 planets 1 and 2. |
| Loudness | Levels **VERIFIED**. Peaks **WRONG**. |
| Portrait 390x844, about 2x zoom, Kip ≥ 8 px | Whole level on screen: **VERIFIED**. Kip ≥ 8 px: **WRONG** on 15/45 levels. |
| First input 0.44 s, restart 0.42 s | **VERIFIED** (0.19-0.41 s; restart 0.42-0.49 s). |
| 99.6 KB, no console errors | **VERIFIED.** |
| Face about 40 px at 240x135 | **VERIFIED.** It is below the playbook's ≥ 50 px. |
| RESULTS.md | Its column header says "This build (11 Dec)", but it holds 13 Dec data. Hint 250 ms was run at N=10, not the stated N=30 pass line. |

Earlier playtest items:
- P2-A (1-1 fizzle) and P2-B (late cue) are fixed by the hold.
- P2-2 (tiny portrait) is fixed.
- P2-C (3-15 dead end) no longer appears in DEADENDS.
- Endless mine placement (P2-5) was not re-checked this round.

## Beside the category's top one-tap games

Compared with Stickman Hook, Drift Boss, Space Waves, Level Devil and Geometry Dash-type games (from general knowledge; I could not open their CrazyGames or Poki pages from the sandbox):
- **On par:** look, juice, instant start and restart, and a clear fail-state %.
- **Behind:**
  1. **Depth.** About 4 minutes for a good player to clear 30 levels. The evergreens hold players for many sessions.
  2. **Rhythm.** Every hop waits up to one orbit (1.1-3.0 s; the bot's first window on W2 levels often opens 2+ s in), and a miss costs about 1.9 s. Stickman Hook gives continuous control.
  3. **Fairness spikes** that a paying player would call cheap: a death on the catch, and a 1-frame shot.
- Would a paying player accept it beside them today? As a polished short game, yes. As a peer that keeps them 10+ minutes and brings them back tomorrow, not yet. The fixes above close most of that gap.

## Should-fix (not blocking)

1. Cache static layers: 4x CPU drops 9-30% of frames, and dropped frames widen tap quantisation on tight windows.
2. Show the best % per level on the map or HUD (Progression row).
3. Raise Kip to ≥ 8 px radius at 390x844 on all levels, or scale the drawn comet up in the rotated view.
4. Limit the full mix to ≤ −3 dBTP, and correct RESULTS.md.
5. Shorten the miss cycle: let a tap respawn once Kip leaves the camera (playtest P3-5).
6. "Clear the level before it first" is awkward wording.

## Outstanding before submission (outside the sandbox)

- iOS Safari real-device pass (TestingBot, keys not yet set).
- A low-end device check.
- Cover blind judgement beside the real top-5 Casual/Skill covers. This needs `imgs.crazygames.com` allowed, or the covers saved by hand.
- A human listen.
- Feras's board hold (DB task 11).

## Lesson candidates

- The idle probe must idle on **every reachable planet after a catch**, not only the start. Comet's start-only idle probe passed while 2-4 and 2-9 kill 0.08 s after a catch.
- Balance bots must run on **fresh seeds with frame-quantised input**. Builder seeds gave a worst median of 3.5; fresh seeds gave 5.5.
- Tightening a world (−10% rings) must be followed by a window-width A/B. 3-9 went from 33 to 17 ms.
