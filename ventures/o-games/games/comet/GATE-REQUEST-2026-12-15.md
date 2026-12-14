# Comet Kip: release gate re-request after gate 2 (15 Dec 2026)

- **Answers:** REWORK in `audits/2026-12-14-comet-kip-gate-2.md`.
- **Branch:** `claude/project-thread-9cn05o`. Build: `npm ci && npm run build` → `dist/index.html` (~126 KB). Preview: https://claude.ai/artifact/WFzqwc9aZB6owyo3TQ2xgt
- **Evidence:** `tests/probes/results-2026-12-15/README.md` (all pass lines and raw files).

## Blocker 1: deaths beyond the first hop
- Ran your `probe-forced-deep.mjs` unmodified (PER=6) on all 86 levels: **0** no-escape catches, **0** idle kills.
- The four failing generated levels (Lantern Walk, Loop the Hole gen, Singularity, Last Light) are no longer in the campaign.
- Hand-made Guard Dog and Two Dogs: sweepers moved off the ring (rad 104 / 100 vs ring 56 / 58). Shuttle Run: planet travel cut from 90 to 40.

## Blocker 2: hand-tuned content
- **All 45 hand-made levels are back**, fixed (windows, spikes, deaths); source `tools/retune/handmade45.js`.
- 41 generated levels were hand-picked for distinct mechanics and renamed for what they contain (no reused old names).
- **Every level (86/86) has a hand-written one-line `note`.** Campaign assembled by `tools/retune/campaign3.py` (hand-made and picked levels interleaved).
- `lvstats.mjs`: longest same-signature run is 3. World 3: 21/21 have a black hole or wormhole.
- Worlds are 29 / 36 / 21. Bots on fresh seeds 1729 and 6174 pass gate-1 lines 1, 2 and 4 at σ45 and σ70; W1+W2 is 11.7 and 11.2 min at σ45. The 2-29 type spike line was re-run: no spikes at either σ on 4 seeds.
- Hand edits for the curve: eased 8 World-1 hand-made levels (bigger rings or goals, smaller mines) and tightened 11 World-2 ones; in World 3 Loop the Hole (17 → 75 ms window), Gravity Gate and Event Horizon were eased, because the old set had World 2 easier than World 1 at σ45.

## Blocker 3: off-screen goal
- New edge marker (dark disc, green ring, flag, arrow) points from screen centre to the goal whenever its centre is off screen; it sits clear of the HUD and hint toast.
- Builder probe `tests/probes/goal-marker.cjs` checks every level at 390x844 and 844x390, at start and at a genuine mid-route state (`midstate.mjs`): 0 fails. Screenshots: every non-fitting start plus one mid-level shot per world per viewport in `results-2026-12-15/goal-marker/`.

## Should-fix items
- probe-view denominator fixed in the builder copy (`tests/probes/probe-view.mjs`).
- Builder now runs your deep probe as the forced check.
- Not done: ring cut-off at the edge is still 10.5%; no checkpoints added (chains are mostly the shorter hand-made levels now).

## Still outside the sandbox
iOS Safari and a low-end device (TestingBot pending), cover vs top 5, a human listen.

## Addendum: CrazyGames ad and SDK fix folded into this gate (GM, 15 Dec)
Change set (only `src/platform.js` and three spots in `src/main.js`; levels and sim untouched):
- **Rewarded "Continue (watch ad)"** shows only once an ad has actually started this session. An `adsDisabled` or `adblock` error turns ads off for the session: no rewarded offer, no further midgame requests.
- **On `adError`** the button is replaced by "No ad right now" (no revive, no silent re-enable). The button disables itself on the first click.
- **No midgame on the card that offers rewarded:** "Again" skips the midgame when the offer was shown.
- **Tutorial text** follows the SDK device type: "Click when dots reach the flag" on desktop, "Tap…" on mobile and tablet (pointer fallback when there is no SDK).

Evidence (`tests/probes/results-2026-12-15/adfix/`):
- `tests/sdk.mjs` (stub SDK, Playwright clock): 24/24 pass, covering Basic Launch, adblock, Full Launch, rewarded `adError` and the tutorial text for desktop, mobile and tablet. On `f22abd0` the same test fails 3 cases and then crashes.
- Your `probe-forced-deep.mjs` and `probe-forced.mjs` were re-run unmodified, and `lvstats.mjs` too: output is byte-identical to the pre-fix run, with 0 no-escape catches and 0 idle kills on 86/86.
- e2e OK; touch-play OK; first10 has 18/18 runs with no errors.
- Bot results are unchanged because levels and sim are unchanged.
