# Comet Kip gate-2 probes (15 Dec 2026, Amman)

Build: branch `claude/project-thread-9cn05o`, 86 levels in worlds of 29 / 36 / 21. Auditor probes copied unmodified:
gate 1 in `tests/probes/audit/`, gate 2 in `tests/probes/audit2/`. Files here are raw outputs.

| Line | Result | File |
|---|---|---|
| B1 `probe-forced-deep.mjs` (PER=6), all levels | 0 no-escape catches on 86/86; no level kills when idle | forced-deep.jsonl |
| B1 `probe-forced.mjs` | 0 no-escape, 0 idle kills | forced.jsonl |
| B1 DEADENDS (`DEADENDS=1 tools/solve.mjs`) | silent | deadends.txt |
| B2a design notes | 86/86 levels carry `note` (one line, hand-written) in `src/levels.js` | level-stats.tsv |
| B2b `lvstats.mjs` runs | longest same-signature run = 3 | level-stats.tsv |
| B2c names | every name checked against contents by hand (no mechanic named that is absent) | level-stats.tsv |
| B2d World 3 | 21/21 levels have a black hole or wormhole | level-stats.tsv |
| B2e bots, fresh seeds 1729 + 6174 (σ45, σ70, N=30, QUANT=2) | worlds rise at both σ; no spikes (incl. old 2-29 line); 0 capped at σ45; max median 2 at σ45, 6 at σ70; 1-1..1-5 first-try ≥ 0.77; W1+W2 11.7 / 11.2 min at σ45 | bot/fresh-seeds-check.txt |
| B2e screening seeds 4242 + 9090 | same lines pass; W1+W2 10.8 / 12.1 min | bot/screening-seeds-check.txt |
| B3 goal marker, 390x844 + 844x390 | start: 86/86 OK (60/61 goal on screen, 26/25 edge marker pointing within 3°); mid-level (genuine route state): 81/81 OK; 0 fails | goal-marker/ |
| Windows (gate-1 B4) MAXIMIN | min 50 ms; 1-1..1-5 ≥ 100 ms | maximin.jsonl |
| Solver | 86/86 clear with 3 stars | solve.txt |
| Idle / e2e / first10 / touch-play / loudness / Kip ≥ 8 px | 0 idle wins or deaths / OK / OK / OK / music −24.5 LUFS, refs as before / 0 levels below 8 px | idle.txt etc. |
| probe-view (builder copy, denominator fixed) | whole level fits 52/86 at 390x844; next-hop rings cut 110/1051 (10.5%, unchanged, should-fix) | view.txt |

Bot numbers come from `tools/retune/screen.mjs`, which runs `botStats` in memo mode: the same bot rule and RNG as
`bot-time.mjs` (identical output checked on unchanged levels, e.g. First Mine 1.53 mean / 0.73 first-try both ways).
The Auditor's `bot-time.mjs` is unmodified in `audit/` for an independent run.
