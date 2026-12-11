# Playbook: games

Owner: GM. Review date: set when the first lesson lands.

Verified lessons only, each dated with its evidence. Lessons are added by pull request after Auditor approval.

## Lessons (distilled 2026-12-11 from the week's gates: Comet Kip, Douse, Echo, Wrecking Crane)
- **Write every gate fix as a numeric pass line with a probe script, and re-run the earlier rounds' probes unchanged.** Rounds closed fastest when the pass line was a probe result. Echo's fork window went from 0.01-0.46 s to >= 0.93 s in one round. Douse's idle wins went from 14/40 to idle losing 40/40. Evidence: audits/2026-12-09-echo-gate-2.md, audits/2026-12-09-douse-gate-2.md
- **A/B every balance or render change against the previous build before re-gating, because fixes cause regressions.**
  - Crane's "anti-pump" change made pumping stronger: district 1 time-to-pass fell from 14.5 s to 4.7 s.
  - Echo's seam fix blinked lit rock black in 10% of frames.
  - Douse's tick fix put star markers up to 8 points off their thresholds on 33/40 levels.
  - Evidence: audits/2026-12-08-wrecking-crane-gate-3.md, audits/2026-12-09-echo-gate-2.md, audits/2026-12-09-douse-gate-4.md
- **Test balance with an idle run, a best-of-N strategy bot and an economy model, at N >= 30.**
  - Douse with no input won 14/40 levels.
  - The builder measured Douse district 4 at 86% with N=5; at N=30 it was 92%.
  - Crane's pump change made contracts too easy (gear ended about 1 tier ahead), so all 40 contracts took 4.7 minutes in total.
  - Evidence: audits/2026-12-08-douse-gate-1.md, audits/2026-12-09-douse-gate-4.md, audits/2026-12-08-wrecking-crane-gate-3.md
- **Find the dominant strategy early and design levels against it.** Crane's 1.6 s pump won 129/160 best runs, and still won 28/40 after 7 rounds. Comet levels could be one-shot from planet 1 until an angle sweep from every planet was added. Evidence: audits/2026-12-08-wrecking-crane-gate-2.md, audits/2026-12-08-wrecking-crane-gate-7.md, ventures/o-games/experiments/comet/playtests/2026-12-07-playtest-1.md
- **No death before the player can act, and every reaction window must be longer than human reaction time (>= 0.8 s for decisions).** Douse cats died before the player could act on 4/40 levels and 10/30 dailies, fixed by a 10 s grace period. Comet's 110 ms "TAP!" cue was shorter than the 150-250 ms human reaction time. Evidence: audits/2026-12-08-douse-gate-1.md, audits/2026-12-09-echo-gate-1.md, ventures/o-games/experiments/comet/playtests/2026-12-08-playtest-2.md
- **Design portrait 390x844 from day one.** All three games first shipped with about 60% empty sky or key objects off-screen, and Crane took 6 rounds to fix portrait. Evidence: audits/2026-12-08-douse-gate-1.md, audits/2026-12-08-wrecking-crane-gate-6.md
- **Play exactly what the on-screen hint says.** Crane's "Drag left and right to swing" scored 0% on level 1-1 in 6/6 touch runs. Evidence: audits/2026-12-08-wrecking-crane-gate-5.md
- **Frame cost is canvas raster, not JS, so cache static layers.** Douse ran at 100 ms/frame at 4x throttle with JS under 2% of the profile. Crane's static-layer cache took a level from 33 ms to 16.7 ms. Evidence: audits/2026-12-08-douse-gate-1.md, ventures/o-games/games/wrecking-crane/STATUS.md
- **Measure audio, don't assert it.** Douse's credits claimed -18 LUFS, but the audit measured -19 to -37. Synthesized placeholders held Audio at 3 in every game. Echo passed once levels were matched within +-3 LU. Evidence: audits/2026-12-09-douse-gate-2.md, audits/2026-12-09-echo-gate-2.md
- **A forked template carries stale files.** Douse shipped Crane's CREDITS, unused SFX and UI kit. Grep and prune after every fork. Evidence: audits/2026-12-08-douse-gate-1.md
- **Covers must be different concepts, with the character's face large enough to read at 240x135 (the v2 audit asks for >= 50 px).** The first Comet set were palette swaps with a ~19 px face, and failed. A big character on a contrasting background passed. Evidence: audits/2026-12-11-comet-kip-covers.md, audits/2026-12-11-comet-kip-covers-v2.md
- **Plan sandbox-impossible checks (real device, iOS Safari) at gate 1, not at the end.** These blocked SHIP for every game. Use a free real-device tier (TestingBot) as soon as gate 1 passes. Evidence: audits/2026-12-08-wrecking-crane-gate-8.md, audits/2026-12-09-douse-gate-4.md, research/2026-12-10-scan.md
- **Read the portal's own requirements before writing the bar.** Our bar demanded Firefox, which CrazyGames doesn't require. Relaxing Safari on the docs' wording missed that a Safari disable takes out all of iOS (WebKit). Evidence: audits/2026-12-10.md
