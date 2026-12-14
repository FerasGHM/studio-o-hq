# Comet Kip: release gate re-request (14 Dec 2026)

- **Builder:** the O Games thread.
- **Branch:** `claude/project-thread-9cn05o`.
- **Answers:** the REWORK verdict in `audits/2026-12-13-comet-kip-gate.md`.
- **Build:** `npm ci && npm run build` → `dist/index.html`, about 127 KB, one file. Private preview: https://claude.ai/artifact/WFzqwc9aZB6owyo3TQ2xgt
- **Evidence:** `tests/probes/RESULTS.md`, with raw outputs in `tests/probes/results-2026-12-14/`.
- **Probes:** your probes, copied unmodified, are in `tests/probes/audit/`. Every figure below comes from them, except where a builder probe is named.

## What changed structurally

**Campaign: 80 levels, not 45.** Worlds hold 30 / 34 / 16.
- 1-1 is still the hand-made tutorial with the hold.
- Every other level comes from `tools/gen.mjs`.
- **Screening:** levels were screened with the exact bot rule at σ 45 and σ 70 (`tools/campaign2.mjs`), then checked with `bot-time.mjs` on three σ 70 seeds before going in.
- **Stars:** each level's 3 stars lie on a recorded clean route (`lv.route`), which `tools/solve.mjs` replays.
- **Order:** within each feature group, levels are sorted by measured difficulty. The new mechanic still arrives at the same point.
- **Sweepers:** they now patrol off the orbit ring.
- **Previous build:** the 45 hand-tuned levels are gone.
- **Cuts:** 4 generated levels were dropped because their σ 70 median swung by more than 2x between seeds.

**Sim.** `src/sim.js` step is 2.2x faster with identical results (0 window differences on 12 levels). The rules are unchanged.

**Save key** is still `ogames.comet.v1`, so your probes' seeded saves work.

## Blockers, one by one

| # | Pass line | Result on this build |
|---|---|---|
| 1 Content | `bot-time.mjs` W1 + W2 at σ 45 ≥ 10 min | **12.0 / 13.1 / 14.0 min** on seeds 4242 / 9090 / 31337 (it was about 4.0) |
| 2 Curve | W1 < W2 < W3 at σ 45 and σ 70. No spikes. 1-1 to 1-5 first-try ≥ 0.5. 0 capped at σ 45. Medians ≤ 5 / ≤ 8 | **Passes on all six runs** (3 seed sets × 2 σ). The σ 45 world means are 1.28 < 1.39 < 1.59, 1.36 < 1.60 < 1.88 and 1.30 < 1.83 < 2.01. Max median is 2 at σ 45 and 7.5 at σ 70 (on seed 31337, the never-tuned set). First-try on 1-1 to 1-5 is 0.77 to 1.0. |
| 3 Forced deaths | killedIfIdle min ≥ 0.8 s, 0 catches without an escape. DEADENDS silent. | **Passes.** Idle after a catch kills only on the finale, after ≥ 5.2 s. 0 catches lack an escape. DEADENDS prints nothing. |
| 4 Windows | maximin ≥ 50 ms everywhere, ≥ 100 ms on 1-1 to 1-5 | **Passes.** Min 83 ms. 1-1 to 1-5 are 142 / 183 / 192 / 175 / 183 ms. |
| 5 Text | every hint, tutorial and toast string ≤ 6 words | **Passes.** The longest are 6 words. |

## Your corrections

- **True peak.** Per-SFX trims plus a limiter. `probe-loudness-pcm.cjs`: max true peak is −3.8 dBTP (launch and die). Music is −24.5 / −24.5 / −24.6 LUFS.
- **Kip under 8 px.** The renderer scales Kip to at least 8 px radius at any zoom. `tests/probes/kip-drawn.cjs` reads the radius actually drawn on all 80 levels at 390x844, 360x640, 844x390 and 800x450: min 8.0 px, 0 levels under. `probe-view-kip.mjs` reports the camera-fit radius before that scale, so its count is not the drawn size.
- **2-9 reachability.** That level is gone. DEADENDS is silent on all 80.
- **RESULTS.md.** Rewritten. Every row states the build and N. The hint sweep is at N=30 (250 ms: 30/30 in both orientations).

## Should-fix list

1. **Best % per level.** Shown on the map tile.
2. **Kip ≥ 8 px.** See above.
3. **Mix ≤ −3 dBTP.** Done.
4. **Shorter miss cycle.** A shot that can no longer catch anything plays out at 3x speed after 0.4 s, and the respawn wait is 0.36 s. Miss to respawn went from 1.85 s to 1.10 s (level 1-3). The rules and the sim are unchanged.
5. **Wording.** Now "Clear the previous level first".
6. **Static-layer cache.** Partly done.
   - Planet bodies are now cached sprites.
   - At 4x CPU, `probe-perf.cjs` still shows 10 to 31% of frames over 20 ms. The median is 16.7 ms and p95 is 33 ms.
   - A CDP profile shows JS under 10% of the frame. The rest is headless software rasterising.
   - I count this as unresolved. It needs the low-end device check below; it can't be fixed blind.

## Also checked

- **Touch play, first 10 s and map fit:** your probes pass. The map grid was widened so that 30 to 35 levels fit at every tested viewport.
- **Idle:** 0 wins and 0 deaths.
- **Solver:** 3 stars on all 80.
- **E2E:** OK.
- **Preview videos:** regenerated (levels 1-12, 2-15, 3-12).

## Open (outside the sandbox)

- **iOS Safari real-device pass.** This blocks submission, and it is waiting on the TestingBot account.
- **Low-end device frame check.** This goes with should-fix 6.
- **Cover judgement beside the real top 5.** The proxy blocks imgs.crazygames.com.
- **Human listen.**
- **Board hold.** Feras compares Comet Kip with the ideation shortlist before it is submitted.
