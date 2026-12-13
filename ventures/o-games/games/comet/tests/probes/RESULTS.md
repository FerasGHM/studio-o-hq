# Comet Kip gate probes

Re-run all of these before every gate, against the new build and the previous one (playbooks/games/README.md, Gate hygiene).

| Probe | Command | Pass line | Previous build (8 Dec) | This build (11 Dec) |
|---|---|---|---|---|
| Follow the hint literally on 1-1 (tap 150/250/600 ms after "TAP!") | `RT=250 N=30 node tests/probes/hint.mjs` | >= 28/30 in each orientation | 250 ms, N=10: portrait 6/10, landscape 1/10 | 150 ms: 29/30 and 30/30; 250 ms (N=10): 10/10 and 10/10; 600 ms: 30/30 and 30/30 |
| Idle: no input for 60 s on every level | `node tests/probes/idle.mjs` | 0 wins and 0 deaths | 0 wins, 0 deaths | 0 wins, 0 deaths |
| Solvable: every level can be cleared with 3 stars | `seq 1 45 \| xargs -P 4 -I{} node tools/solve.mjs {}` | 45/45 OK | 45/45 OK | sim.js and levels.js unchanged, so the 8 Dec result stands |
| Direct shot from the start planet | `node tools/direct.mjs` | only the levels listed as intended | 6 known (Turnabout, Spiral In, Hook Shot, Loop the Hole, Relay, Ion Crown) | unchanged |
| Loudness (EBU R128) | `node tests/probes/loudness.mjs` | gameplay SFX at -19 +-3 LUFS momentary max; UI clicks -24 +-2; music -24 +-1 integrated and matched across worlds | music -35 LUFS; SFX spread -22 to -33 (11 LU) | music -24.4 / -24.4 / -24.5; gameplay SFX -18.2 to -20.3; click -25.7, deny -23.8; peaks <= -3.1 dBFS |
| Portrait 390x844: every target on screen | `node /tmp/portrait.cjs`-style screenshots | whole level or the next hop on screen, Kip >= 8 px radius | level at about 0.34x zoom, ~60% empty sky, plus a "turn your phone" toast | the view turns 90° on tall screens (view only; the simulation is unchanged), about 2x zoom, toast removed |
| Difficulty curve: human-like bot (timing error σ = 45 ms, aims at the window it is most likely to hit, retries until clear) | `seq 1 45 \| xargs -P 4 -I{} sh -c 'N=30 SEED={} node tests/probes/bot.mjs {}'` | no level with median > 5 attempts; no capped runs; first-try clear rate falls from World 1 to World 3 | (bot not yet built) | 13 Dec, N=30 per level. Before the fixes: Zig 5, Turnabout 5, Spiral In 4.5, Ion Crown 9.5 with 2 capped runs. After: worst median 3.5 (Loop the Hole), 0 capped. Mean first-try clear rate by world 0.59 / 0.63 / 0.41; median of the level medians 1 / 1 / 2. Raw data: tests/probes/bot-2026-12-13.json |
| E2E smoke | `node tests/e2e.mjs` | e2e OK, time to gameplay < 2 s | OK, 100 ms | OK, 100 ms |

Change behind the hint result: on 1-1, until it is first cleared, the orbit holds still at a perfect 3-star launch point until the player taps. Before this, the window was 141 ms per 1.76 s orbit, shorter than human reaction time (playbook lesson 5).
