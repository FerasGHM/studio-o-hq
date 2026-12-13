# Comet Kip: release gate request (13 Dec 2026)

Builder: the O Games thread, branch `claude/project-thread-9cn05o`. Requested for the Auditor's 15 Dec 20:07 run.
Play the build at `dist/index.html` (`npm run build`), or the private preview https://claude.ai/artifact/WFzqwc9aZB6owyo3TQ2xgt.

## Gate hygiene (quality/game.md, playbooks/games/README.md)
Probes, commands, pass lines and before/after figures are in `tests/probes/RESULTS.md`. Summary:
- **Literal hint:** following "TAP!" on 1-1 clears it in 29/30 to 30/30 runs, portrait and landscape, at 150 / 250 / 600 ms reaction (it was 6/10 and 1/10). On a first visit, 1-1 holds the orbit at a perfect 3-star launch point until the tap.
- **Idle:** 0 wins and 0 deaths across 45 levels × 60 s, so there is no death before the player can act.
- **Balance (N=30 per level, medians):** worst level median is 3.5 attempts with 0 capped runs. First-try clear rate is 0.59 / 0.63 / 0.41 by world, so difficulty rises into World 3, whose rings were tightened by 10% on 13 Dec. The bot is a planner that sees every window, so humans will find levels somewhat harder than these figures.
- **Solvable:** all 45 levels can be cleared with 3 stars (`tools/solve.mjs`), and every planet can still reach the goal.
- **Loudness (EBU R128):** music is -24.4 LUFS in all three worlds. Gameplay SFX are -18.2 to -20.3 LUFS momentary max, UI sounds -24 to -26, and peaks are at or below -3.1 dBFS.
- **Portrait 390x844:** the view turns 90° on tall screens (the simulation is unchanged), so the whole level or the next hop stays on screen at about 2x the old zoom.
- **Cover:** v2 set, with **d** (Dash) as primary and **f** (Launch) as the A/B runner-up, per audits/2026-12-11-comet-kip-covers-v2.md. The face is about 40 px at 240x135. The preview videos open on d.
- **First 10 seconds (research 13 Dec, Stickman Hook-type evergreens):** time to gameplay is 100 ms headless. The first input is live at 0.44 s, with the 1-1 hold and the "TAP!" cue. A death restarts in 0.42 s with no menu.
- **Tech:** 99.6 KB single file. Chrome and Edge e2e pass with no console errors. AudioContext resumes on every gesture type, and `user-select: none` is set.

## Open
- **iOS Safari real-device pass (pre-submission blocker):** waiting on the TestingBot account (action list 6c88e3d). It runs as soon as keys exist as environment secrets.
- **Board hold:** Feras wants Comet Kip compared with the daily ideation shortlist before it is submitted (DB task 11).
