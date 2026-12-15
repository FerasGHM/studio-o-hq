# Audit: Douse, scoped delta gate 8 (2026-12-15)

The Auditor worked in a clean context, following `skills/auditor-review`. **Scope:** only the CrazyGames SDK change set in `da9837a` (plus the docs-only `d2afc84`), measured against gate 7 (`audits/2026-12-14-douse-gate-7.md`, build `c66e4b3`, SHIP to submission). Verdicts available: SHIP (to submission, pending the outside-sandbox checks) or REWORK.

**Build audited:** `da9837a`.
- Built with `git archive` into `/tmp/g8new`, then `npm ci` and `node tools/build.mjs`: `dist/index.html` is 449 KB (227 KB gzip), the same as gate 7.
- A/B build: `c66e4b3` in `/tmp/g8old`, built the same way.
- `sdk.crazygames.com` and `crazygames.com` are blocked in the sandbox. Every SDK check here therefore uses a stub `window.CrazyGames.SDK`. The real SDK was not exercised.
- No game file was edited and nothing was committed. Temporary trees were removed afterwards.

**Evidence:** `audits/2026-12-15-douse-gate-8-delta/`, which holds `probes/` (my own probes), `logs/`, `shots/` and `run-g7-subset.sh`.

**Machine load:** another audit (Comet Kip, `bot-time.mjs`) shared the box. Load average was 5-10 during the browser runs, about the same as gate 7's loaded runs.

## Verdict: SHIP (to submission, pending the outside-sandbox checks)

- All three fixes do what the builder says, and each one meets the CrazyGames rule it targets.
- The diff stays in scope.
- Every gate-7 probe I re-ran matches gate 7.
- Nothing below blocks.
- The gate-7 outstanding items still gate the actual submission: a real-device iOS Safari pass, a low-end device run, a human listen, and the cover CTR.

## 1. Scope of the diff

| Check | Result |
| --- | --- |
| Source files changed, `c66e4b3..da9837a` | **Only `src/main.js` (+10/-9) and `src/platform.js` (+18/-9).** No changes to `sim.js`, `levels.js`, CSS, `index.html`, `build.mjs`, assets or `package*.json`. |
| Other files in that range | `d4213da` (store package, hover videos, `tools/hover-video.cjs`, `AI-LOG.md`; build untouched). In `da9837a`: `tests/sdk.mjs`, `PROGRESS.md`, `tools/evidence/gate8/`. `d2afc84` adds 2 lines to `SUBMISSION.md`. |
| Anything out of scope or risky in the diff | **None found.** I read the whole source diff line by line. The `coarse` const is gone, and all 4 of its uses now call `PF.touchDevice()`. `rewardedAd` now returns `{ok, code}`, and its only caller was updated. `deviceType()` dropped its `&& !pointer:fine` clause, but at `c66e4b3` nothing called `deviceType()` (grep), and `main.js` used plain `pointer:coarse`. So off-portal behaviour is unchanged, as the builder claims. No other `Escape` handler exists. |

## 2. Each change against the CrazyGames docs

Sources: `docs.crazygames.com/requirements/ads`, `/sdk/video-ads`, `/requirements/technical` and `/requirements/quality#restricted-keys`, all fetched 2026-12-15. `/sdk/user` refused the fetch (robots).

| Rule (quoted) | Implementation | Verified by | Result |
| --- | --- | --- | --- |
| "When our rewarded ad returns with an `adError` callback, do NOT reward the player." | `adError` → `{ok:false}` → no cash, button removed | A1, B: started-then-error, unfilled | **PASS** |
| "Do not keep the rewarded ads clickable but without effect." | The offer shows only when `adState==='ok'` (set on a real `adStarted`). `adsDisabled` or `adblock` sets `off` for the session. Any other error removes the button and shows "No ad now. Try later." | A, B, C | **PASS** |
| "When the ad has finished (`adFinished`), make it clear that the player is rewarded." | Toast "+$X added", and the card's balance updates | B, `shots/toast-play-*.png` | **PASS** |
| `adsDisabled`: "ads are not available for this session, for example during Basic Launch, in Kids mode" | Ads go off for the session: 1 request in total, then none | A | **PASS** |
| "never allowed to block players with AdBlockers ... or penalize" / "function even when the user has an adblock" | Play continues; no further ad requests | C (object and bare-string error) | **PASS** |
| Midgame: "max 1 every 3 minutes" | Unchanged 180 s timer | A, B (one midgame per 185 s break) | PASS (unchanged) |
| Restricted keys: "Avoid common keys that have other behaviour on web: `Escape` closes fullscreen" | Escape no longer pauses. P and the on-screen button do. | E | **PASS** |
| Technical: "strongly recommend" SDK system info for device-specific experiences; do not rely on touch detection ("many laptops have touchscreens") | `touchDevice() = deviceType() !== 'desktop'` from `sdk.user.systemInfo.device.type`. Off the portal it falls back to `pointer:coarse`. | D (7 rows, including an SDK-desktop touch laptop) | **PASS** |

## 3. Tests

| Test | This build `da9837a` | Gate-7 build `c66e4b3` | Log |
| --- | --- | --- | --- |
| Builder `tests/sdk.mjs` | **20/20 ALL PASS** | 11 FAIL (the builder's claim is confirmed) | `builder-sdk-test.log`, `builder-sdk-test-on-c66e4b3.log` |
| **Auditor `probes/auditor-sdk.mjs`** (independent; my own stub with per-request ad plans) | **71/71 PASS** | 23 FAIL, so the probe tells the two builds apart | `auditor-sdk-new.log`, `auditor-sdk-on-c66e4b3.log` |
| Builder `tests/e2e.mjs` | 22/22 ALL PASS | — | `builder-e2e.log` |
| Auditor `probes/auditor-toast-shots.cjs` | 6/6 OK: the toast is fully on screen and overlaps no button at 1280x720, 390x844 and 844x390 | — | `auditor-toast-shots.log`, `shots/` |

What `auditor-sdk.mjs` covers (0 page or console errors in every case; the only failed request is the SDK script, which the probe blocks on purpose):
- **A. Basic Launch** (SDK loaded, every request returns `adsDisabled`), 4 cards and 3 breaks: no "Watch ad" on any card, exactly 1 ad request in the whole session, and play resumes after each break. **A2:** `environment:'disabled'` gives 0 requests, no offer, and the SDK device is ignored.
- **B. Full Launch:**
  - Midgame 1 `unfilled` (never started), then still no offer. Midgame 2 plays, and the offer appears.
  - Rewarded `adStarted` then `adError`: no pay, button removed, notice shown.
  - Next card, `unfilled`: the same, even on a double click.
  - Next card, watched: one request even on a double click. It pays exactly the offered $110, the toast reads "+$110 added", the card balance updates, and the button goes away.
- **C. Adblock** (error as an object, and as a bare string): play continues, no offer, 1 request and then none, still playable after 3 breaks.
- **D. Device type:** the touch ladder vs the key legend, the first-visit hint text, and the nozzle labels.
  - Touch UI: SDK mobile at 800x450 with a mouse; SDK tablet at 1080x607 with a mouse; an SDK with no `device` field on a touch phone; off-portal phone.
  - Desktop UI: SDK desktop on a touch laptop; SDK desktop with a mouse; off-portal mouse.
  - All 7 rows are correct.
- **E. Keys:**
  - Escape does not pause, and sim time advances (1.10 → 2.10 s).
  - P pauses, and Escape while paused does not toggle anything.
  - P resumes. The on-screen pause button and the Resume button both work.

## 4. Gate-7 probes re-run unmodified

The probes were run straight from `audits/2026-12-14-douse-gate-7/probes/`. Their SHA-256 hashes match gate 7's `probe-sha256.txt`; the hashes used are in `logs/probe-sha256-used.txt`.

| Probe | Gate 7 | Gate 8 delta | Match |
| --- | --- | --- | --- |
| `probe-literal-cadence.mjs` 1-1, default grid | 7 cells, all 30/30 | **Byte-identical log** | Yes |
| `probe-idle.mjs`, 40 call-outs | 40/40 lost | **Byte-identical log** | Yes |
| `probe-literal-browser.cjs` arc 1280x720 / 390x844 / 844x390 | 5/5, 5/5, 5/5 | **5/5, 5/5, 5/5**, 0 errors | Yes |
| `probe-literal-browser-throttle.cjs` RATE=4 1280x720 | 10/10 | **10/10** (81-99% saved), 0 errors | Yes |
| `probe-tickall.cjs` | 0/80 >1 pt off (max 0.78), 0 overlaps, 0 offscreen | **Summary identical.** 2 of 84 lines differ by one poll point (73% vs 72%), which is polling jitter. | Yes |
| `probe-portrait.cjs` (390x844 + 844x390) | cab, basket on 40/40; buildings partly off 5/40, 4/40; 0 errors | **Byte-identical log** | Yes |
| `probe-firsthint4.cjs` desk / phone | "Hold the mouse button…" / "Hold on the fire…" at 3.7 s | Same text at 3.7 s / 3.8 s, 0 errors | Yes |
| `probe-load.cjs` | 393 KB; control 2.3-2.6 s after DCL; slow 4G + 4x CPU 3.2-5.6 s; 0 errors | 393 KB; **2.3-2.8 s**; **3.6-3.7 s**; 0 errors | Yes |

## 5. Builder claims (`PROGRESS.md` 2026-12-14 late; `tools/evidence/gate8/`)

| Claim | Mark |
| --- | --- |
| Only `src/platform.js` and `src/main.js` changed | VERIFIED |
| The rewarded offer shows only after an ad has played; `adsDisabled`/`adblock` turn ads off; other errors remove the button with a notice; "+$X added" toast | VERIFIED (code + A/B/C) |
| Touch UI from the SDK device type; off-portal behaviour unchanged | VERIFIED |
| Escape no longer pauses; P and the button do | VERIFIED |
| `tests/sdk.mjs` 20/20 here; 11 fail on `c66e4b3` | VERIFIED by running it. **The evidence file is WRONG:** `tools/evidence/gate8/sdk-test-on-c66e4b3.log` is byte-identical to `sdk-test.log` (20/20 ALL PASS), so it does not show the 11 failures it is named for. |
| e2e ALL PASS; gate-7 probes match | VERIFIED for the subset I re-ran |

## Should-fix (none block)

1. **Evidence hygiene:** replace `tools/evidence/gate8/sdk-test-on-c66e4b3.log` with the real `c66e4b3` run. My run is `logs/builder-sdk-test-on-c66e4b3.log`, which shows 11 FAIL.
2. **`store/SUBMISSION.md` is stale.**
   - Line 3 still says "Prepared … for build `c66e4b3` … The build is frozen. Nothing in `src/` was changed".
   - The checklist rows for rewarded, restricted keys and device detection still read "Fix before Full Launch", "Note" and "Gap".
   - Update them so they name `da9837a` as the submission build.
3. **Revenue, not compliance.** The rewarded offer first appears only after a midgame has actually started. Midgames run at most every 3 minutes and only at a break, so a Full Launch player sees no rewarded offer for roughly the first 3+ minutes. If midgame fill is poor while rewarded fill is fine, the offer may never appear. This is the safe reading of the rule. Check rewarded impressions per DAU in the portal data after Full Launch.
4. **Cosmetic nit:** at 1280x720 the toast sits over the card's top stripe (`shots/toast-unfilled-1280x720.png`). It is readable and covers no button.
5. **Unchanged from before:** the result card stays clickable while an ad request is pending (`SUBMISSION.md`, marked "Partial"). This is low risk.

## Outstanding pre-submission (unchanged from gate 7; outside the sandbox)

- A real-device iOS Safari pass: load, play, audio resume, 0 console errors. Also confirm that the touch UI shows on an iPhone and an iPad with the real SDK device type.
- A low-end Chromebook and a low-end phone on 4-10 and 4-7, median ≤33 ms.
- A logged human listen.
- Cover CTR against the real top-5 covers.
- One check with the real SDK: the CrazyGames QA tool or a preview upload, confirming that the `adError` code arrives as `{code}`. The stubs covered both the object form and the bare-string form.
