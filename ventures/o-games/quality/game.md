# Quality bar: O Games web game (product 1)

Set 7 Dec 2026 by the studio lead from `research/2026-12-07-portal-scan.md`. The Auditor gates against this file only.

## Benchmarks
- [Space Waves](https://www.crazygames.com/game/space-waves): 248M plays, 8.7 rating
- [Slice Master](https://www.crazygames.com/game/slice-master): 78M plays, 8.5 rating
- Stickman Hook (Poki): 574M plays
- Level Devil (Poki trending top 5)
- [Mow Money Mow Problems](https://www.crazygames.com/game/mow-money-mow-problems) (current upgrade-loop release)

## What "good" means here (measurable)
| Area | Bar |
| --- | --- |
| Start | First input possible within 5 s of the page becoming interactive; no menu wall (one click at most). |
| Learnability | A new player understands the goal and the control by the end of attempt 1 with no text longer than 6 words on screen. |
| Feel | Input-to-response under 1 frame of logic; every action has sound, particle or motion feedback; restart under 0.5 s. |
| Fairness | Every death is clearly the player's fault (hitboxes at or inside visuals); no random death. |
| Content | At least 40 hand-tuned levels across 3+ worlds (or equivalent upgrade depth) so a good player needs 10+ min to finish world 1 to 2. |
| Progression | Visible progress every session: level map, unlockable cosmetics, best % per level, saved locally and via SDK data. |
| Look | One consistent vector style, crisp at DPR 1 and 2, readable at 800x450; no placeholder shapes, no default fonts. |
| Audio | Original or CC0 music and SFX at consistent levels, mute toggle, iOS resume on gesture. |
| Tech | Under 5 MB initial download (CrazyGames: <= 50 MB, <= 20 MB for mobile homepage), 60 fps on a 4 GB Chromebook-class device (CPU-throttled Chromium is the sandbox proxy; a low-end Android real device on a device cloud counts as the real-device check, since no Chromebook cloud exists, GM 2026-12-15), frame-rate-independent physics, Chrome and Edge required, mouse/keyboard/touch, iOS AudioContext `resume()` inside a user gesture, `user-select: none` on body, no console errors. One iOS Safari pass on a real device is a **pre-submission blocker**: load, play, audio resume, 0 console errors (free Sauce Labs trial or TestingBot tier). Every iOS browser and the CrazyGames iOS app run WebKit, so a Safari failure would likely switch the game off for all iOS players during the Basic Launch read. Firefox is not required. (Auditor 2026-12-10 overruled the GM's first-week-check wording.) Source: research/2026-12-10-scan.md, https://docs.crazygames.com/requirements/technical/ |
| Platform | CrazyGames SDK: gameplayStart/Stop, loading events, midgame ads only at natural breaks, rewarded ad optional and never forced, data module saves. |
| Cover | CrazyGames scores thumbnail CTR (top 20% of category) for games starting Basic Launch on or after 23 Nov 2026. 2-3 cover variants per game, blind-judged by the Auditor beside the top 5 covers in the game's category at the portal's thumbnail size; the winner must read at a glance (character, action, colour contrast) and show the real game. Source: research/2026-12-11-scan.md |
| Originality | Mechanic, name, art and levels distinguishable from every benchmark at a glance; passes "is this a clone?" |

## Minimum a player would accept
Plays like a finished game from a known studio: no bugs in 15 minutes of play, a reason to come back tomorrow (next world, unlocks), and nothing that looks like a template.

## How we reach it
HTML5 canvas, hand-written engine (no heavy runtime), vector art and particles in code, procedural or CC0 audio with licences recorded, Playwright end-to-end tests, clean-context playtests on every milestone. Cost $0.

**Gate hygiene (from the 2026-12-11 playbook):** before asking for a re-gate, the builder re-runs every earlier gate's probes against the new build and the previous build. Balance evidence uses an idle run, a best-of-N strategy bot and an economy model at N >= 30. At 390x844 portrait, every control is on screen and any off-screen target is clearly signposted. A run that follows the on-screen hint literally must succeed. Audio levels are measured (LUFS), not asserted. After forking a template, prune its stale files and credits. Sandbox-impossible checks (real device, iOS Safari) are booked as soon as gate 1 passes. See playbooks/games/README.md.


**Cover checklist (GM 2026-12-16, research/2026-12-16-scan.md).** Before submission, the Auditor applies the 10-point blind checklist in that scan to every cover. All 10 must be Y. CrazyGames allows cover A/B tests only after Full Launch, so the submitted cover is the one scored for CTR in Basic Launch. Backgrounds must be sharp at full size, since CrazyGames forbids blurry art.
