# Playbook: games

Owner: GM. Review date: Fri 2026-12-25.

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
- **Plan sandbox-impossible checks (real device, iOS Safari) at gate 1, not at the end.** These blocked SHIP for every game. Use a free real-device tier (Sauce Labs 28-day trial preferred, TestingBot backup; research/2026-12-15-scan.md) as soon as gate 1 passes, and put the account on the owner's action list at plan stage. Evidence: audits/2026-12-08-wrecking-crane-gate-8.md, audits/2026-12-09-douse-gate-4.md, research/2026-12-10-scan.md
- **Read the portal's own requirements before writing the bar.** Our bar demanded Firefox, which CrazyGames doesn't require. Relaxing Safari on the docs' wording missed that a Safari disable takes out all of iOS (WebKit). Evidence: audits/2026-12-10.md

## Lessons (distilled 2026-12-18 from the week's gates: Comet Kip gates 1-4, Douse gates 5-10, Echo gates 3-4)
- **Probes must be as hard as a real player, or they pass broken builds.** The builder's probes kept being too kind. They used fixed seeds and a quiet machine, and they tested only the first move. Probe with fresh seeds, human reaction spreads (sigma 45 and 70 ms), 4x CPU throttle, and every reachable state, not just the first hop.
  - Comet's forced-death probe checked only the first hop, so it passed. Extended to every reachable planet, it found deaths with no escape 0.02-0.08 s after a catch on 2-15, 3-7 and 3-16. Level 2-15 is the one in the store video.
  - Evidence: audits/2026-12-14-comet-kip-gate-2.md; audits/2026-12-13-comet-kip-gate.md.
- **A "small" scoped fix still needs an every-button smoke test before re-gating.** Douse's one-line ad-break change (0efbc0e) broke two things that no builder test touched:
  - a `leaving` ReferenceError killed the title Levels, title Garage and map Garage buttons;
  - a misplaced comment disabled the toast auto-hide.
  An independent every-button sweep found no problems at gate 10: 660/660 checks across 20 screens and 3 viewports.
  - Evidence: audits/2026-12-16-douse-gate-9-delta.md; audits/2026-12-17-douse-gate-10-delta.md.
- **Ad breaks: test them under an input barrage, and check game state and audio state, not just the UI.** CrazyGames rule: the player can't progress while an ad is requested or shown. Fire double taps, double clicks, Enter, Space, focus/blur and tab hide/show during both the request and the ad. Then assert three things: no game start, a single request, and the AudioContext suspended until the ad ends.
  - Comet: a second tap during a midgame request started the next level under the ad.
  - Echo: any key press resumed game audio under the ad, in 17 of 23 audio checks. The cause was that `unlock()` ignored the pause flag.
  - Both were fixed with re-entrancy and pause guards. Echo then passed 39/39 audio checks.
  - Evidence: audits/2026-12-15-comet-kip-gate-3.md; audits/2026-12-17-echo-gate-3.md; audits/2026-12-17-echo-gate-4-delta.md.
- **Hand-tune levels; don't pad with generated ones.** Comet replaced 45 hand-tuned levels with 79 generated chains, and gate 2 failed the Content row. The fix was to restore the 45 hand-made levels and keep only noted, picked generated ones (86 in total).
  - Evidence: audits/2026-12-14-comet-kip-gate-2.md.
- **Score covers on the 10-point checklist before submitting, and make the hover videos open on the chosen cover.**
  - Echo's cover A failed point 7: a purple character on a purple background. Cover C passed 10/10, but the videos still opened on A.
  - The portrait opening frame passed at 2.93/255 against a limit of 3, so re-check it after every re-encode.
  - Evidence: audits/2026-12-17-echo-gate-3.md; audits/2026-12-17-echo-gate-4-delta.md; research/2026-12-16-scan.md.
- **Tests must not depend on the date.** Douse's button test failed only on days when the daily level shows a second timed hint. The fix was to assert that the clicked toast's own text clears.
  - Evidence: audits/2026-12-17-douse-gate-10-delta.md (F1).
- **Get the publishing account before the first game finishes.** By 17 Dec, three games had passed their gates (Comet Kip, Douse, Echo Pip), but none could be submitted because no CrazyGames developer account existed. Put the portal account on the owner's action list when the game plan is approved.
  - Evidence: board/decisions/2026-12-17-big-decisions.md; audits/2026-12-17.md.
- **Check the portal's live submission rules, not only its docs, before planning dates.** CrazyGames paused submissions from non-established developers between 21 Dec and 10 Jan. The pause was shown in the dashboard and our scans missed it, so the planned 22 Dec and 28 Dec slots were never possible. New developers also get one game in review or Basic Launch at a time, and a 14-day block after 3 QA rejections in a row. Plan new-account launches one game at a time, and send only games that will clearly pass QA. Evidence: board/decisions/2026-12-24-feras-games-focus.md.

## Lessons (distilled 2026-12-25 from the week's results)
- **Check the owner's taste before a full build, not after.** We built 4 games through the quality gate. Comet Kip, Douse and Echo Pip reached SHIP, and Wrecking Crane stopped at FIX-THEN-SHIP, waiting on a real-device check. The owner liked only Echo Pip, so the other 3 builds are on hold with no date. Their commits ran from 7 to 17 Dec, 69 commits in all. Our 30-point idea score and the Auditor's bar both measure craft, not whether the owner would play it. From now on, before a gated build, show the owner the short list of passed concepts with their previews once, and build the one he picks. If he hasn't answered within 2 days, build the one closest to his reference game (currently Echo Pip: a cute creature, an atmospheric world, one-touch control, acting on what you can't see). Evidence: board/decisions/2026-12-24-feras-games-focus.md, board/decisions/2026-12-25-gm-planning.md.
- **A doc check needs a dated quote, not a "no change" verdict.** The 19 Dec scan said the CrazyGames FAQ hadn't changed. The FAQ already held the new-developer limits. Record the exact rule text you checked and its date, so the next scan can compare text with text. Evidence: research/2026-12-25-scan.md.

## Lessons (distilled 2027-01-01 from Fourstorm's first week on Roblox, and the Borrowed Eyes preview)
Evidence: the Roblox analytics API readings of 28–30 Dec (summarised in board/reports/2026-12-29..31), and audits/2026-12-28..31.
1. **Count the taps to the first fight, and cap it at about 4.**
   - The launch build asked for about 7 taps to choose, then a second loading screen, two mentor cards, PLAY, a mode and a server change.
   - Only 6 of 29 new players finished a battle.
   - New players dropped steadily, with no single cliff: 23 of 29 were still in at 30 s and 6 at 180 s.
   - Walk a fresh account from join to first fight before launch, and film it.
2. **Check the store page before you pay for ads.**
   - 353 ad clickers opened the page, but only 27 played (8%).
   - Phones did worst: 9 of 207 played, and Android 1 of 83. They left on Roblox's page, before the game loaded.
   - Start with a $10 ad test, and read plays per click before spending more.
3. **A PvP game with "0 playing" on its page needs a promise of computer opponents.** Put "fight right away, no waiting" in the first line of the page text. This is still a guess from forum posts, not proven.
4. **Read return rates by where players came from.**
   - Testers and friends push the overall next-day return up: 6.9% overall, against 3.7% for ad players only.
   - Judge the game on the ads-only number.
5. **Test tutorials on every real arena floor.** The lesson's reaction step got stuck on Stonereach's stone floor. tests/rules/run.luau now runs the lessons on every arena.
6. **Know who counts as a Roblox ad player before judging the price.**
   - Kids and Select only counts players who are age-checked 16+, have an old enough account, spend enough time in the game, and bought something on Roblox in the last 60 days.
   - Cost per play against that goal isn't comparable to "All plays" campaigns.
7. **Time a perfect run in every preview.** Bots cleared Borrowed Eyes' rooms in 9–12 s. That's too short for a real game, so the level size must be planned before the build, not found after it.
8. **Reports must read other threads' notes, not only the repo.** The 27 and 28 Dec reports missed a live build and live ads that other threads owned. That's now the REPORT RULE in the charter memory.
