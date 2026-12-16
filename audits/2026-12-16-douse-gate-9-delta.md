# Audit: Douse, scoped delta gate 9 + cover checklist (2026-12-16)

The Auditor worked in a clean context, following `skills/auditor-review`. **Scope:** (1) the results-card ad-break change in `0efbc0e`, measured against gate 8 (`audits/2026-12-15-douse-gate-8-delta.md`, build `da9837a`, SHIP); (2) the 10-point blind cover checklist (`research/2026-12-16-scan.md`) on cover B and both hover videos as of `0dc4c02`.

**Build audited:** `0efbc0e` (src identical at HEAD `90617c1`; later commits touch only store/docs/tools). `npm ci` + `node tools/build.mjs` in the game dir: `dist/index.html` 449 KB (227 KB gzip), sha256 `1e621dc2...`. A/B build: `da9837a` in a temporary git worktree (sha256 `28dae531...`), removed afterwards.
- `sdk.crazygames.com` is blocked here; every SDK check uses a stub `window.CrazyGames.SDK`.
- No game or store file was edited; nothing committed. Another audit (Comet Kip `bot-time.mjs`) shared the box during the browser runs.

**Evidence:** `audits/2026-12-16-douse-gate-9-delta/` (`probes/`, `logs/`, `shots/`, `run-g7-subset.sh`).

## Verdict: REWORK

The ad-break fix itself is correct and meets the CrazyGames rule. But the same commit ships **two regressions** that break core navigation and UI, neither caught by the builder's tests. Covers pass 10/10.

### Blockers (measurable)

| # | Blocker | Evidence | Pass condition |
| --- | --- | --- | --- |
| B1 | **Title-screen Levels and Garage buttons, and the map's Garage button, are dead.** `0efbc0e` added `if (leaving) return;` to `showTitle()` (main.js:499-500) and `showMap()` (main.js:525), but `leaving` is a `let` local to `results()` (main.js:452). Each click throws `ReferenceError: leaving is not defined` and nothing opens. Every returning player lands on the title screen (`save.played`), so the Levels and Garage entry points are broken there; the map-to-garage path is broken for everyone. | `logs/auditor-adbreak.log` B1-B3 FAIL with page error `leaving is not defined`; same probe on `da9837a` passes B1-B3 (`logs/auditor-adbreak-on-da9837a.log`). Built JS contains `leaving||(W.ui(),Te())` with no declaration in scope. | Title Levels opens the map, title Garage and map Garage open the garage, 0 page errors (probe B1-B3). |
| B2 | **Toasts never hide.** In `toast()` (main.js:596) the new `// over a card: ...` comment was placed before `clearTimeout(toastT); toastT = setTimeout(() => toastEl.classList.remove('on'), ms);` on the same line, so the auto-hide is commented out (absent from the minified build). The first toast ("No ad now. Try later.", "+$X added", "Finish the last district first", "Come back tomorrow...") stays on screen forever, including over live gameplay. | `logs/auditor-adbreak.log` B6b/B6c FAIL (toast `on`, opacity 1 after 5 s and during play 8 s later); `shots/toast-over-play.png`. Passes on `da9837a`. | Toast `.on` removed and opacity 0 within ~2 s; not visible during play (probe B6). |

Both are one-line fixes (move the guard out of `showTitle`/`showMap` or hoist a module-level flag; move the comment to the end of the line). Re-run `probes/auditor-adbreak.mjs` (all PASS expected except the A3 note below) plus `tests/e2e.mjs`, `tests/adbreak.mjs`, `tests/toast-card.mjs`. A further scoped delta is enough.

Process note for the builder: `tests/toast-card.mjs` only checks the toast's position at 400 ms, and `tests/e2e.mjs` never clicks title Levels/Garage, so both regressions passed every builder test. Add both checks to the suite.

## 1. Scope of the diff (`da9837a..0efbc0e`)

| Check | Result |
| --- | --- |
| Shipped source changed | `src/main.js` (+13/-8) **and `src/style.css` (+2/-1)**. The brief said main.js only; the CSS change is the `.toast.low` rule (in scope: "toast moves low while a card is up"). No change to `sim.js`, `levels.js`, `platform.js`, `index.html`, `build.mjs`, assets, `package*.json`. |
| Other Douse files | `tests/adbreak.mjs`, `tests/toast-card.mjs`, `PROGRESS.md`, `store/SUBMISSION.md` (+2), `tools/evidence/gate8|gate9/` (40 logs). Everything else in the range is other ventures / board / research / audits. |
| In scope? | Intent yes; execution no: the guard edits to `showTitle`/`showMap` and the toast comment placement are the two blockers above. |

## 2. CrazyGames ad rules vs the new break

Rules (https://docs.crazygames.com/requirements/ads/, fetched 2026-12-16): "Ensure that a user cannot progress the game while requesting or showing an ad." "Block the UI until either an `adFinished` or `adError` event occurs." Mute only when the ad starts. Unfilled / `adCooldown` -> continue the game. The page sets no explicit per-break request limit; one request per break is our own bar.

Code read: `leave(fn)` sets `leaving`, disables every card button, adds `.busy`, then `afterBreak(() => { o.remove(); fn(); })`. `afterBreak` awaits `PF.midgameAd`, which resolves only on `adFinished`/`adError` (or at once with no SDK). Mute stays on `adStarted`. Garage/Levels/Watch-ad on the card return early while leaving. **Meets the rules.**

### Independent stub-SDK test (`probes/auditor-adbreak.mjs`, written blind of the builder's test)

Stub: midgame fills after 1.2 s and plays 2.5 s, or errors after 1.2 s. Samples every 50 ms; every 500 ms during the break it also clicks all five card buttons (forced), taps/clicks the overlay, and presses Space and Enter.

| Case | 1 request | No play / `gameplayStart` under ad | Card stays to end/error | All card buttons disabled | Play starts after | Page errors |
| --- | --- | --- | --- | --- | --- | --- |
| A1 Next double-click | Y | Y | Y | Y | Y | 0 |
| A2 Next tap + double-tap overlay (touch 390x844) | Y | Y | Y | Y | Y | 0 |
| A3 Next Space x2 | Y | Y | Y | see note | Y | 0 |
| A4 Next Enter x2 | Y | Y | Y | Y | Y | 0 |
| A5 Retry double-click | Y | Y | Y | Y | Y | 0 |
| A6 Retry double-tap (touch) | Y | Y | Y | Y | Y | 0 |
| A7 Next double-click, ad errors | Y | Y | Y (to adError) | Y | Y | 0 |
| A8 Retry Enter x2, ad errors (touch) | Y | Y | Y (to adError) | Y | Y | 0 |

On `da9837a` the same probe fails "card stays" in all 8 cases (the card was removed before the ad), so the probe discriminates.

**A3 note (pre-existing, not a blocker):** Space on a focused card button does nothing at all; the global keydown handler (main.js:141, unchanged) calls `preventDefault()` on `' '`, which cancels button activation (`logs/space-check.log`: card still up after Space; Enter works). The break only began at my first forced click, so the "buttons disabled" sample before it saw enabled buttons. The builder's four Space cases in `tests/adbreak.mjs` pass for the same reason (its periodic forced clicks start the break), so they don't test Space. Harmless for ad compliance.

### Builder tests
- `tests/adbreak.mjs`: ALL PASS, 45 checks (`logs/builder-adbreak.log`).
- `tests/toast-card.mjs`: ALL PASS at 1280x720, 390x844, 844x390 (`logs/builder-toast-card.log`). Position is right; the hide is broken (B2).
- `tests/e2e.mjs`: 21/21 PASS, same as gate 8.

## 3. Gate-7/8 probes re-run unmodified

`run-g7-subset.sh` = the gate-8 script with paths changed. Probe sha256s are identical to gate 8 (`logs/probe-sha256-used.txt`).

| Probe | Gate 8 | Gate 9 |
| --- | --- | --- |
| `probe-literal-cadence` 1-1 (30 per setting) | 30/30 at every setting | **byte-identical** |
| `probe-idle` 1-40 | - | **byte-identical** |
| literal browser 1-1 arc: desk / phone / landscape / throttle x4 | 5/5, 5/5, 5/5, 10/10 | 5/5, 5/5, 5/5, 10/10 (sim times vary with real-time load) |
| `probe-tickall` | 80/84 lines overlaps 0 offscreen 0 | 80/84, same; 3 lines differ by 1% / tick order at equal % (real-time jitter) |
| `probe-portrait` | summary errors 0 | identical |
| `probe-firsthint4` desk/phone | hint at ~3.7 s | hint at 3.6 s, same text |
| `probe-load` | 393 KB, errors [] | 393 KB, errors [], control 2.8-2.9 s / 4.9-5.1 s throttled |

**Unchanged.** The sim and load path are untouched; the regressions are only in menus/toast.

## 4. Cover checklist (cover B, 0dc4c02) - judged blind, then compared with SUBMISSION.md

Viewed full size, at 200 px wide side by side (`shots/covers-200w.png`) and as 100% crops (`shots/crop-*.png`). Videos via ffprobe/ffmpeg (`shots/video-*-montage.png`).

| # | Item | Y/N | Reason |
| --- | --- | --- | --- |
| 1 | 3 sizes, exact px, matching | Y | 1920x1080, 800x1200, 800x800 RGB; same scene (scared cat in red ring, firefighter on basket spraying, burning rooms, DOUSE title). |
| 2 | No border/badge/logo/extra text | Y | Only "DOUSE". The red ring is the game's own cat-danger ring, not a badge. |
| 3 | Readable at ~200 px | Y | At 200 px: burning house, cat, firefighter with hose all read; genre (fire rescue) obvious. |
| 4 | One dominant focal point | Y | The cat in the red ring is the largest, highest-contrast shape; firefighter clearly secondary. |
| 5 | Emotion / open mouth / dynamic pose | Y | Cat wide-eyed with open mouth; firefighter mid-spray. |
| 6 | Plain/low-detail bg, not blurry | Y | Flat night sky and flat-colour rooms; 100% crops are vector-crisp. Only soft shapes are translucent smoke/steam discs (game style). Right half of landscape is moderately busy (flames, sofa, bookshelf) - marginal but within "low detail". |
| 7 | Strong contrast | Y | Dark cat on pale mint wall inside a red ring; red/white firefighter on purple sky. |
| 8 | Title bold, stylised, not dominant | Y | Lilita One, blue fill, yellow/ink outline, ~1/3 width (landscape); larger in portrait but at the bottom, cat still dominates. |
| 9 | Matches gameplay | Y | A real game render (level 2-3 Bookshop) with the game's art; cat drawn larger and the per-cell heat tint off for covers - an honest close-up, not new art. |
| 10 | Videos | Y | Both 19.0 s; 8.5 MB / 5.4 MB; h264 only, **no audio stream**; 1920x1080 and 1080x1620 (2:3); frame 0 = cover B (mean abs diff 1.5-2.6/255 vs cover scaled; same at 0.5 s); no bars, no OS cursor, no promo text. |

**Cover score: 10/10 Y - PASS.** Agrees with the builder's self-score. Small corrections: SUBMISSION.md row 10 says videos have "no text"; they contain in-game HUD/hint text ("Saved!", "Click the cat!", "BACKDRAFT!", control hints) and the in-game aim reticle - allowed (not promo text, not a cursor), but the claim is inaccurate. Non-blocking polish: portrait crops the cat's back/tail at the right edge; the square clips the basket at the left edge.

## 5. Still outstanding before actual submission
- Fix B1 and B2, then a scoped re-check.
- Outside-sandbox: real-device iOS Safari pass, low-end device run, real CrazyGames SDK (QA tool) ad flow, human listen.
