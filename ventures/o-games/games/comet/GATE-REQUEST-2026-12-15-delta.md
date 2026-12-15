# Comet Kip: scoped delta-gate request after gate 3 (15 Dec 2026)

- **Answers:** REWORK (one blocker) in `audits/2026-12-15-comet-kip-gate-3.md`.
- **Branch:** `claude/project-thread-9cn05o`.
- **Evidence:** `tests/probes/results-2026-12-15/gate3fix/`.
- **Scope:** `src/main.js` (break guard, offer cap, cue text) and one hand-made level (3-4 Wormhole). Nothing else.

## Blocker 1: no progress while a midgame is requested or playing
**Fix.** One `advancing` flag covers the whole break, from the first input until `adFinished`/`adError`. While it is set, the game ignores:
- `nextLevel()` (the Next button, an overlay tap, and Space/Enter via `press()`);
- the endless "Again" button (`againEndless()`);
- `retry()`;
- every card icon button (Levels, Replay);
- all keys.

`clearsSinceAd` is still reset inside `maybeAd()`, but a second caller can no longer reach it.

**Pass-line evidence:**
- **Your `sdk-doubletap.cjs`, unmodified:** for double-click Next, a double tap on the clear overlay, and a single click, the log reads `adStarted@clear … adFinished@clear` (`auditor-sdk-doubletap.log`).
- **Your `sdk-audit.cjs`, unmodified:** 27 PASS and 1 FAIL (`auditor-sdk-audit.log`). Case A passes: Space plus extra clicks stay on `clear/clear`, with one request.
  - The one FAIL is "B offer again on next run death (frequency: every run)". It asserts the old every-run offer. The offer is now capped to once per 3 minutes, which is should-fix 1, so this line fails by design. Every other B line passes.
- **`tests/sdk.mjs`: 35/35** (`sdk.txt`). New cases use a stub where the request takes 1 s and the ad plays 1.5 s:
  - double-click Next;
  - double tap on the clear overlay;
  - Space, then Space and a click during the request;
  - double-click endless "Again" plus Space, on a card with no offer.
  - In every case `scene` stays on the card until the ad ends, there is exactly 1 `requestAd`, and the next level or run starts only after `adFinished`.
  - On the previous build (`5aa2875`) the same file fails all 4 double-input cases and the cap case.

## Should-fixes done
1. **Rewarded offer capped:** at most one offer per 3 minutes, still once per run at most (test "cap").
2. **Desktop cue:** "CLICK!" with "Click when dots reach the flag"; mobile and tablet keep "TAP!" (your G cases pass).
3. **Not done (needs the device check):** holding the 1-1 orbit from the moment the cue shows.
4. **3-4 Wormhole:** wormhole r 28 → 31, mines r 34 → 32 and 2 px further apart. Its maximin window is 58 ms (campaign minimum now 58 ms, up from 50). Solver 3/3 stars, deep probe 0. Bots on 1729/6174 are unchanged apart from this level: all lines pass and W1+W2 is still 11.7 / 11.2 min on the builder's seeds 1729/6174 (`bot-check.txt`); the Auditor's gate-3 fresh-seed figure is 10.5 min. Both are above the 10-min line, the Auditor's with the thinner margin.
5. **Not done (left for a content pass):** rewriting the 41 picked notes as intent, and trimming World 2's chains.

## Re-runs on this build, all unmodified
- `probe-forced-deep.mjs`: 0 no-escape catches and 0 idle kills on 86/86.
- `probe-forced`: 0/0.
- DEADENDS: silent.
- MAXIMIN: minimum 58 ms, and ≥ 117 ms on 1-1 to 1-5.
- `lvstats`: identical to gate 3.
- e2e OK; touch-play OK.
