# Audit: Douse, scoped delta gate 10 (2026-12-17)

The Auditor worked in a clean context, following `skills/auditor-review`. The bar is `ventures/o-games/quality/game.md`, including "Gate hygiene" and the Cover checklist.

**Scope:** the gate-9 rework in `021810b`, measured against gate 9 (`audits/2026-12-16-douse-gate-9-delta.md`, build `0efbc0e`, REWORK). Gate 9 had two blockers:
- **B1:** the title Levels/Garage buttons and the map Garage button were dead (`leaving` ReferenceError).
- **B2:** the toast auto-hide was commented out.

Verdicts available: SHIP (to submission, pending the outside-sandbox checks), REWORK or KILL.

**Build audited:** `021810bb6528e136f6909fdcc7fb2ccf8529f59d`. It is the latest commit touching `ventures/o-games/games/douse` on `main`, and the Douse folder is identical at HEAD `8faa97a`.
- I checked it out in a temporary git worktree (`/tmp/douse-g10`), ran `npm ci`, then `node tools/build.mjs`, and removed the worktree afterwards.
- Output: `dist/index.html` is 460,128 B (449 KB; 227 KB gzip, 233,521 B at gzip -9), sha256 `017eb171...`. The whole `dist/` is 920 KB, including `preview/`.
- `sdk.crazygames.com` is blocked here, so every SDK check uses a stub `window.CrazyGames.SDK`. The real SDK was not exercised. I could not test real devices or audio (no human listen).
- I edited no game file and committed nothing. Another audit (Echo) wrote files to `audits/` during this run; I did not touch them.

**Evidence:** `audits/2026-12-17-douse-gate-10-delta/`, which holds `probes/`, `logs/` and `shots/` (JPG).

## Verdict: SHIP (to submission, pending the outside-sandbox checks)

- B1 and B2 are fixed. The gate-9 probe, re-run byte-identical, now passes B1-B6. Every ad-break case matches gate 9, with 0 page errors.
- The diff is exactly the two one-line fixes plus two CSS comment moves. Nothing else in the shipped source changed.
- My independent every-button test pressed every control on 20 screens/states at 1280x720, 390x844 and 844x390: **660/660 PASS, 0 page errors, 0 console errors.** It checked that each button did its specific job, not just that something changed.
- Gameplay and load are unchanged: 1-1 played literally was won 5/5 on desktop and 5/5 on phone, and the initial transfer is 393 KB.
- The covers are unchanged since gate 9 (10/10).
- One builder test, `tests/buttons.mjs`, fails today (2 of 94). I traced it to a date-dependent race in the test, not to a game bug (section 5). It must be fixed (F1), but it does not block.

### Blockers

None.

### Follow-ups (not blocking; fix before the next gate)

| # | Item | Evidence | Pass condition |
| --- | --- | --- | --- |
| F1 | **`tests/buttons.mjs` is red today.** It fails "hud [Drive right] ... toast clears" on desktop and mobile. Its HUD screen is `startDaily()`, so the call-out changes every day. Today's daily (3 spots) shows a second, different hint ("Glowing window: drive closer") about 4.1 s after the drive. The test's fixed "no toast 3.45 s after the click" check races it. Each toast does hide on time (2.6 s). | `logs/builder-buttons.log` (92 PASS / 2 FAIL); `logs/diag-drive-toast.log`: on the 12-16 daily the second hint comes at 4.9 s (test passes), on the 12-17 daily at 4.1 s (test fails). Every toast turns off 2.6 s after it turns on. | The test passes on any date, for example by pinning the date or the call-out, or by checking that *the clicked toast's own text* clears. It must pass 3 runs in a row. |
| F2 | **Wrong claim in PROGRESS.md** (gate-10 section): "space-check: Space leaves the card, Enter works". The builder's own `tools/evidence/gate10/space-check.log` and mine both say the opposite: Space on a focused card button does nothing (card stays), and Enter leaves the card. | `logs/space-check.log` | The sentence matches the log. |

## 1. Scope of the diff (`0efbc0e..021810b`)

| Check | Result |
| --- | --- |
| Commits touching Douse in the range | `7e074e8`: SUBMISSION.md only. `0dc4c02`: covers and videos, `tools/covers.cjs`, `tools/cover-frames.cjs`; already judged at gate 9 ("no src change"). `021810b`: the rework. |
| Shipped source changed | **Only `src/main.js` (+5/-4) and `src/style.css` (+2/-2).** No change to `sim.js`, `levels.js`, `platform.js`, `render.js`, `index.html`, `build.mjs`, assets or `package*.json` (`logs/build.log`). |
| main.js | **B1:** `if (leaving) return;` removed from title Levels, title Garage and map Garage (lines 499, 500, 525). The guards in `results()`, where `leaving` is in scope (lines 455, 456, 460), are kept. **B2:** the `clearTimeout(toastT); toastT = setTimeout(...)` statement is on its own line again (line 597), after the comment. |
| style.css | Comments only. `/* clear of the star meter's lowered middle tick */` moved to the portrait `.toast` rule, and `.toast.low` got the comment `/* over a result card: below it */`. The rules themselves are byte-identical. |
| Minified build | The toast timer is present: `se.classList.add("on"),clearTimeout(ar),ar=setTimeout(()=>se.classList.remove("on"),t)`. Title Levels is `{W.ui(),Te()}`, title Garage is `{W.ui(),Ra()`, map Garage is `{W.ui(),Ra(()=>Te(e))`. The results-card handlers still carry the local guard `F||(...)` (`logs/build.log`). |
| Other files in `021810b` | `tests/buttons.mjs` (new), `tests/adbreak.mjs`, `PROGRESS.md`, `store/SUBMISSION.md` (build line, video-row wording), `tools/evidence/gate10/` and `tools/probes/g9/`. The `g9/` probes are byte-identical to my gate-9 originals (`logs/probe-cmp.txt`). `tests/adbreak.mjs` drops the two Space trials (Space is the hose key; see the gate-9 A3 note), which is reasonable. |
| In scope? | **Yes.** Nothing out of scope or risky. Removing the title/map guards opens no path during a break, because the only way off a busy card is through the card's own buttons, which return early while `leaving`. |

## 2. Gate-9 probes re-run UNMODIFIED

The probes were copied from `audits/2026-12-16-douse-gate-9-delta/probes/` and checked with `cmp`: **byte-identical.**
- `auditor-adbreak.mjs`: sha256 `196e99d8...`
- `space-check.cjs`: sha256 `5e84299e...`

See `logs/probe-cmp.txt`. The builder's copies in `tools/probes/g9/` are also identical.

| Case | Gate 9 (`0efbc0e`) | Gate 10 (`021810b`) |
| --- | --- | --- |
| A1-A8 ad break (1 request, no play under ad, card stays to adFinished/adError, play after, 0 page errors) | PASS (A3 note) | **PASS, the same 47 lines** |
| A3 "every card button disabled during the break" | FAIL (probe artifact, pre-existing) | FAIL, **identical** |
| **B1** title Levels opens the map | FAIL `leaving is not defined` | **PASS** (opened, page errors none) |
| **B2** title Garage opens the garage | FAIL | **PASS** |
| **B3** map Garage opens the garage | FAIL | **PASS** |
| B4/B5 results Garage/Levels | PASS | PASS |
| **B6** toast shown, hidden 5 s later (`on` removed, opacity 0), not showing during play 8 s later | B6b/B6c FAIL | **PASS** (`["Finish the last district first",false,"0"]`; `shots/g9probe-toast-over-play.jpg` shows no toast over play) |
| space-check | Space: card stays; Enter: leaves | identical |

Totals: 55 PASS, 1 FAIL. The one FAIL is A3, the same as gate 9 (`logs/auditor-adbreak.log`).

**A3 is not a regression and not an ad-rule failure.** Space on a focused button is cancelled by the game's keydown handler (it is the hose key). So the break starts only at the probe's first forced click, and the "disabled" samples taken before that click see enabled buttons. Gate 9 recorded the same thing. A3's other five checks pass: 1 request, no play under the ad, the card stays 79 samples to adFinished, play starts after, 0 errors. In the seven cases where a real press starts the break, every card button is disabled for the whole break.

## 3. Independent every-button smoke test (`probes/auditor-buttons.mjs`)

I wrote this test blind: I did not open `tests/buttons.mjs` until mine had run. It is built differently from the builder's.

- **Fresh pages, real input.** Every button gets a fresh page, and the test reaches the screen through real clicks/taps from boot (no `showX()` shortcuts). The only test hooks used are `finish()` (to reach a result card) and setting `S.lost` (for the lost card).
- **One check per button.** Each button has its own expected outcome. For example:
  - title Play must start `nextLevel()`;
  - an upgrade must cost exactly the price shown, raise the tier by one and add a pip;
  - a locked tab must toast and keep the current tab;
  - Drive must reach the neighbouring spot;
  - the ladder buttons, held via CDP touch, must move the basket up or down;
  - a cat icon must send the ladder to that cat;
  - rewarded must add cash and toast "+$X added" (or, on adError, add no cash, remove the button and toast "No ad now. Try later.");
  - Pause must freeze the sim and send `gameplayStop`, and Resume must restart both;
  - every toast must hide.
- **Disabled buttons.** A disabled button must have a stated reason (locked node, MAX or district-capped or unaffordable upgrade, truck at the end spot) and must do nothing when force-clicked.
- **Complete inventory.** An unidentified control fails the inventory check.
- **Stub SDK, fake clock.** The stub provides data, device type and ads. The fake clock makes the 3-minute midgame spacing reachable, so the rewarded offer appears as it would for a real player.
- **Save profiles:**
  - fresh;
  - mid (14 call-outs, 2 districts locked);
  - daily done today;
  - late (38 call-outs, tank at MAX);
  - broke ($10).
- **HUD call-out:** 4-8 Restaurant Row, which has 3 nozzles, 3 spots and 6 cats. `probes/cat-discovery.mjs` picked it (`logs/cat-discovery.log`).

| Screen / state (each in all 3 viewports) | Controls |
| --- | --- |
| Fresh boot | Goes straight into 1-1 (no menu wall) |
| Title: fresh, returning, daily done | Play/Continue, Call-outs, Garage, Daily x3 / Daily done (toast "Come back tomorrow..."), Sound, Music |
| Map: default (district 2), district 1, all-open district 4 | Home, 4 tabs (open and locked), 10 nodes (open, current and locked), Garage → Play returns to the same district |
| Garage: from title, from map, from card, late (MAX), broke | Back, 4 upgrades (buy, capped, MAX, unaffordable), 6 paints (select, locked toast), Play (to map / to the next call-out) |
| HUD: at the start, and after driving right (middle spot) | Pause, Jet/Foam/Fog, Drive left/right (disabled at the end, live in the middle), 6 cat icons, Ladder up/down (touch) |
| Pause: on 4-8 and on fresh 1-1 | Resume, Restart, Levels, Sound, Music; key P pause/resume (desktop) |
| Result card: win, lost, daily, with rewarded, rewarded-error | Retry, Garage → Play, Next, Levels, Watch ad |

| Viewport | Screens | Presses | Checks | Result | Page / console errors |
| --- | --- | --- | --- | --- | --- |
| Desktop 1280x720 | 20 | 176 | 218 | **ALL PASS** | 0 / 0 |
| Phone 390x844 (touch, mobile SDK device) | 20 | 180 | 221 | **ALL PASS** | 0 / 0 |
| Phone landscape 844x390 (touch) | 20 | 180 | 221 | **ALL PASS** | 0 / 0 |

Logs: `logs/auditor-buttons-{desktop,phone,landscape}.log`. Shots: `shots/buttons-*.jpg`.

Notes:
- **On screen.** At rest, every control on every screen was inside the viewport in all three viewports, including 390x844 (gate hygiene: "every control is on screen").
- **Pressed at the centre.** The current map node and the cat icons have endless CSS animations, so Playwright never treats them as "stable". For those, the test confirmed with `elementFromPoint` that the control is the top element at its centre, then pressed it there with a real pointer (11 presses per viewport, all PASS).
- **Cats.** On 4-8, cat 0 dies before reaching its window with an idle player, and cat 3 is sometimes auto-rescued first. Those presses were skipped as untestable (3 per viewport). The other cat icons passed in every viewport.
- **No settings screen.** The game has none. Its settings are the Sound/Music toggles on the title and pause screens, and both are covered.

## 4. Builder tests (run on the `021810b` build)

| Test | Gate 9 | Gate 10 |
| --- | --- | --- |
| `tests/e2e.mjs` | 21/21 | **21/21 ALL PASS** |
| `tests/adbreak.mjs` | 45/45 | **35/35 ALL PASS** (the 10 Space checks were removed, as described in §1) |
| `tests/toast-card.mjs` | 3/3 | **3/3 ALL PASS** |
| `tests/sdk.mjs` | - | **20/20 ALL PASS** |
| `tests/buttons.mjs` (new) | - | **92 PASS / 2 FAIL** (desktop and mobile "hud [Drive right] ... toast clears"), see F1. It passed in the builder's run of 2026-12-16 (`tools/evidence/gate10/buttons.log`). |

## 5. Why the `buttons.mjs` failure is not a game bug

`probes/diag-drive-toast.mjs` repeats the builder's setup (`startDaily()` in real time, then a click on Drive right) and logs every change to the toast:
- **Today's daily (3 spots):** "No spraying while driving" shows at about 0.1 s and turns off at about 2.7 s. "Glowing window: drive closer" shows at about 4.1 s and turns off at about 6.8 s.
- **The 12-16 daily (2 spots):** the second hint is "Glowing window: spray to cool", shown at about 4.9 s and off at 7.5 s.

So every toast hides 2.6 s after it shows. The builder's check, which looks for no toast about 3.45 s after the click plus overhead, lands on the second, legitimate hint on today's date only. The hint code is unchanged since gate 7 (only lines 499, 500, 525 and 597 of main.js changed).

## 6. Regression spot-checks

Gameplay, with fresh seeds (`Math.random` per load). These are gate-7 probes, unmodified (sha256 same as gate 9: `logs/gameplay-probe-sha256.txt`).

| Probe | Gate 9 | Gate 10 |
| --- | --- | --- |
| `probe-literal-browser` 1-1, hint followed literally, arc policy, desktop 1280x720 | 5/5 | **5/5 won, all 3 stars**, saved 85-92%, sim t 46-117 s, errors [] |
| same, phone 390x844 touch | 5/5 | **5/5 won, all 3 stars**, saved 86-89%, sim t 48-104 s, errors [] |
| `probe-load` (over HTTP; no throttle / slow 4G + CPU x4) | 393 KB, control 2.8-2.9 s / 4.9-5.6 s | **393 KB**; boot gone 0.41-0.44 s; control 2.65-2.73 s / 4.88-4.98 s; errors [] |

`sim.js` and `levels.js` did not change, so balance evidence from gates 7 and 8 carries over.

**Size vs CrazyGames:**
- `dist/index.html` is 449 KB (227 KB gzip, 393 KB transferred). That is far under the bar's 5 MB initial download and CrazyGames' 50 MB total / 20 MB mobile-homepage limits.
- The whole `dist/` (with `preview/`) is 0.9 MB.

**Covers:** the cover B files and both hover videos are byte-identical to `0dc4c02`, which scored 10/10 on the blind cover checklist at gate 9 (`logs/cover-files-unchanged.txt`). So the score stands.

## 7. Gate hygiene

| Rule | Status |
| --- | --- |
| Builder re-runs earlier gates' probes on the new build and the previous one | Partly. The builder re-ran the gate-9 probes unmodified on `021810b`, and ran its new `buttons.mjs` on both builds: 70 FAIL on `0efbc0e` (`buttons-on-0efbc0e.log`), ALL PASS on `021810b`. It did not re-run the gate-7 subset. I ran the gameplay and load ones; the source those probes cover is unchanged. |
| 390x844: every control on screen | **Met.** No control was off-screen at rest on any screen (§3). |
| Run following the on-screen hint literally must succeed | **Met.** 10/10 (§6). |
| Sandbox-impossible checks booked | Still outstanding (§8). |

## 8. Still outstanding before actual submission (outside the sandbox; unchanged)

- A real-device iOS Safari pass: load, play, audio resume, 0 console errors. This is a pre-submission blocker under the bar.
- A low-end real-device run.
- The real CrazyGames SDK ad flow (QA tool).
- A human listen. I tested no audio, and no real device.
- F1 and F2 above.
