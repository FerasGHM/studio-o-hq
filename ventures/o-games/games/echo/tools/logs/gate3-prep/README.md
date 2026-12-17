# Gate-3 prep: builder re-runs (2026-12-17)

New build = this branch after the submission work; previous build = `e01182e` (gate-2 fix). Probes are the Auditor's gate-2 scripts, copied unmodified to `tools/audit/gate2/`.

| Probe | New | Previous (e01182e) |
| --- | --- | --- |
| probe-fork (40 caves + daily) | 19 blocked forks, 0 < 0 s, 0 tight; min margin 0.93 s | identical |
| probe-fork-daily (60 dailies) | 45 blocked forks, 0 < 0 s, 0 tight | identical |
| probe-relight (N=3) | 0 columns darkened | identical |
| probe-relight-render (N=3, `noramp` = the shipped renderer) | 0 blinks in 171,246 frames | identical |
| probe-idle | idle wins 0 of 40 | identical |
| probe-spider-sound | every spider in 4-1..4-10 heard once | identical |
| probe-audio (gate-2, hard-codes the old normaliser) | reports 23 (crash) and 36 (pebble) clamped samples, which is the old formula, not the build | identical |
| probe-audio-g3 (Auditor, shipped normaliser) | 0 clamped samples (`audio-g3-new.log`) | n/a |
| probe-sdk | Fails at `#rev`: by design the rewarded offer now needs an ad to have played first, and Escape no longer pauses. `tools/audit/probe-sdk-g3.cjs` (same probe, `#rev` clicked only if shown, P instead of Escape): order init, loadingStart, loadingStop, gameplayStart; 0 errors | revive offered past 30% (old rule) |

Balance at N=30 (`fair-*-N30.jsonl`, `fair-summary.log`): skill 0.85 (no human model) wins 1200/1200. At N=30 it first lost 2-10 in 5/30 (out of pings right before a fork island, never lit), so 2-10 got `ease: 0.4` (par unchanged at 21); after that 30/30. Human model 0.45: every cave ≥ 40% (4-7 40%, 4-6 43%, 4-10 50%), 1-1..1-8 ≥ 97%. Idle: 0/40.

New tests: `tests/buttons.cjs` (every button on every screen, desktop and phone), `tests/adbreak.cjs` (ad breaks and rewarded rules), `tests/e2e.cjs`. All pass. Loudness: all events within ±3 LU. Perf (x4 CPU, auto-quality): 16.7 ms median.

**Corrections after gate 3 (Auditor notes):** the fork margin is 0.93 s (not 0.85); the gate-2 audio probe's clamp count reflects its own hard-coded old normaliser, while the shipped one clamps 0 (`audio-g3-new.log`). The human-model `fair-h*-N30` logs were run before the 2-10 change; their 2-10 rows were replaced by a 2-10-only re-run after it (the change touches only 2-10). `fair-s0.85-N30` was fully re-run after it. Final-build re-runs (after the gate-3 fixes): `fork-new.log`, `idle-new.log`, `relight-live-new.log` (0 blinks), `buttons-g3-new.log` (50/0), `ads-g3-new.log` (162/0), `audio-g3-new.log`.
