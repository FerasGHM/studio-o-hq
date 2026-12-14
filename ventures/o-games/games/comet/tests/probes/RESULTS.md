# Comet Kip gate probes (rework, 14 Dec 2026)

Re-run all of these before every gate, on the new build and the previous one (playbooks/games/README.md, Gate hygiene).
The Auditor's probes live in `tests/probes/audit/`. They were copied unmodified from `audits/2026-12-13-comet-kip-gate/probes/`.
Raw outputs are in `tests/probes/results-2026-12-14/`. Bot JSON is in `bot/`, named `s<sigma>-<seed>-<level>.json`.

- **Previous build:** `cd8d906` (45 levels), as measured by the Auditor on 13 Dec.
- **This build:** branch `claude/project-thread-9cn05o`, 80 levels, in worlds of 30 / 34 / 16.

## The Auditor's blockers

### 1. Content
`bot-time.mjs` at σ 45 ms, QUANT=2, N=30 per level. Estimate = sim time + 0.45 s × restarts + 1.5 s × clears.

- **Pass line:** W1 + W2 ≥ 10 min.
- **Previous build:** about 4.0 min.
- **This build:**
  - Seed 4242: **12.0 min**.
  - Seed 9090: **13.1 min**.
  - Seed 31337: **14.0 min**.

### 2. Rising curve, no spikes
`bot-time.mjs` (same bot as `bot-audit.mjs`, plus timing), QUANT=2, N=30 per level, at σ 45 and σ 70.

Pass lines:
- World mean attempts rise strictly W1 < W2 < W3.
- No level's median is more than 2× the median of its 4 neighbours.
- 1-1 to 1-5 have first-try ≥ 0.5 at σ 45.
- 0 capped runs at σ 45.
- Medians ≤ 5 at σ 45 and ≤ 8 at σ 70.

Previous build: W2 was easier than W1 on every run, with spikes at 1-4, 1-12, 3-9 and 3-12.

| Seed | σ | W1 / W2 / W3 mean attempts | Max median | Spikes | Capped | 1-1..1-5 first try |
|---|---|---|---|---|---|---|
| 4242 | 45 | 1.28 < 1.39 < 1.59 | 1.5 | none | 0 | 0.93 0.93 0.87 0.80 0.83 |
| 9090 | 45 | 1.36 < 1.60 < 1.88 | 2 | none | 0 | 0.80 0.87 0.90 0.83 0.87 |
| 31337 | 45 | 1.30 < 1.83 < 2.01 | 2 | none | 0 | 0.87 1.00 0.97 0.93 0.77 |
| 4242 | 70 | 2.08 < 3.75 < 4.67 | 5 | none | 0 | |
| 9090 | 70 | 2.64 < 4.83 < 5.62 | 7 | none | 0 | |
| 31337 | 70 | 2.52 < 4.82 < 5.91 | 7.5 | none | 1 (allowed at σ 70) | |

Two of the seed sets above are the builder's: 4242 and 9090. The third (31337) was never used to choose or tune a level.

Note on how the per-level results were produced:
- Some levels were measured before the campaign was reordered or extended.
- The bot's random stream depends only on SEED, not on the level's position. So a level's result is identical wherever it sits, and results were carried with the level.
- The 31337 set was run on the final file as-is.

### 3. No unavoidable deaths
- **Pass lines:**
  - `probe-forced.mjs`: killedIfIdle min ≥ 0.8 s and catchesWithNoEscapeBeforeDeath = 0.
  - `DEADENDS=1 node tools/solve.mjs` prints nothing.
- **Previous build:** sweepers on the orbit ring killed Kip 0.08 s after a catch on 2-4 and 2-9; DEADENDS flagged 2-9.
- **This build:**
  - Forced: idle after a catch kills only on the finale (Last Light), after 5.2 s at the earliest. 0 catches anywhere lack an escape.
  - DEADENDS: prints nothing.
  - Sweepers now patrol off the ring (`tools/gen.mjs`, radius = ring + 34 to 56).

### 4. Windows
`MAXIMIN=1 node probe-windows.mjs`, the best route's worst window.

- **Pass line:** ≥ 50 ms on every level, and ≥ 100 ms on 1-1 to 1-5.
- **Previous build:** 17 ms (3-9).
- **This build:** min **83 ms**. 1-1 to 1-5 are 142 / 183 / 192 / 175 / 183 ms.

### 5. Text length
- **Pass line:** every hint, tutorial and toast string is ≤ 6 words.
- **This build:** the longest strings are 6 words: "Tap when dots reach the flag" and "Blinking rings catch only when lit".

## Should-fix items

| Item | This build |
|---|---|
| Best % per level | Shown on each open, uncleared map tile ("Best 64%"). |
| Kip ≥ 8 px | The renderer scales Kip to at least 8 px radius. `tests/probes/kip-drawn.cjs` reads the drawn radius on every level for 1 s at 390x844, 360x640, 844x390 and 800x450: min 8.0 px, 0 levels under. `probe-view-kip.mjs` still reports the camera-fit radius, before that scale. |
| Mix ≤ −3 dBTP | Per-SFX trims plus a limiter. `probe-loudness-pcm.cjs`: max true peak −3.8 dBTP (launch, die). Music −24.5 / −24.5 / −24.6 LUFS (`results-2026-12-14/loudness-pcm.txt`). |
| Shorter miss cycle | A flight that can no longer catch anything plays out at 3x after 0.4 s, and the respawn wait is 0.36 s. Tap-to-respawn on a miss: 1.85 s → 1.10 s (`/tmp/miss`-style probe, level 1-3, 5 misses each). |
| "Clear the level before it first" | Now "Clear the previous level first". |
| Static layer cache | Planet bodies are cached as sprites per device scale (they were 3 gradients per planet per frame). `probe-perf.cjs` at 4x CPU: median 16.7 ms, p95 33 ms, 10 to 31% of frames over 20 ms. A CDP profile puts JS under 10% of the frame; the rest is headless software raster. **Not resolved**: needs a low-end device check. |

## Other gate probes

| Probe | Command | Result |
|---|---|---|
| Follow the hint literally on 1-1 | `node tests/probes/audit/probe-hint-sweep.cjs dist/index.html 30` | 250 ms: 30/30 portrait and 30/30 landscape. 150 ms: 30/30 and 29/30. 0 ms: 24/30 and 29/30. |
| Idle 60 s on every level | `node tests/probes/idle.mjs` | 0 wins, 0 deaths (80 levels) |
| 3 stars on every level | `node tools/solve.mjs` | 80/80 OK. Long levels replay their recorded 3-star route (`lv.route`). |
| First 10 s / restart | `node tests/probes/audit/probe-first10.cjs dist 8811` | 0 errors. Restart 0.38 to 0.66 s under 4x CPU while 4 bot processes ran. |
| Touch play + UI | `GAME=. node tests/probes/audit/probe-touch-play.mjs <shots>` | Clears by touch. Next, Pause, Levels and Comets work. The map fits at 390x844 and 844x390. |
| Map fit, 35-level worlds | `/tmp/map2.cjs`-style: overlay scrollHeight vs clientHeight | Fits at 844x390, 360x640, 390x844, 1280x720 and 800x450. |
| E2E | `node tests/e2e.mjs` | OK |

The structure behind these numbers:
- **Levels.** `tools/gen.mjs` generates them. `tools/campaign.mjs` and `tools/campaign2.mjs` screen them with the exact bot rule at σ 45 and σ 70. `tools/assemble.mjs` and `tools/retune/` place stars and order each feature group by measured difficulty.
- **Simulation.** `src/sim.js` step is 2.2x faster, with identical results: 0 window differences across 12 levels.
