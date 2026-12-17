# Audit: Echo Pip, scoped delta gate 4 (2026-12-17)

Auditor, clean context. Bar: `ventures/o-games/quality/game.md`, including "Gate hygiene" and the Cover checklist (`research/2026-12-16-scan.md`). Method: `skills/auditor-review`. Baseline: `audits/2026-12-17-echo-gate-3.md` (FIX-THEN-SHIP, 3 must-fixes: audio during ads, cover C plus videos opening on C, the SUBMISSION.md audio claim). Format follows `audits/2026-12-16-comet-kip-gate-4-delta.md`.

**Build audited:** `25f86e9` on `main`, "Echo Pip: gate-3 must-fixes". `git diff 25f86e9 HEAD -- ventures/o-games/games/echo` is empty (HEAD `8faa97a`), so `main` ships the same game.
- **Builds:** temporary worktrees `/tmp/echo-25f86e9` and `/tmp/echo-5eb1455` (previous build, for A/B), `npm ci`, `node tools/build.mjs`.
  - `25f86e9`: `dist/index.html` 197,742 B (193 KiB), gzip 113,718 B (111 KiB), one file.
  - `5eb1455`: 197,640 B, as at gate 3.
  - Both worktrees were removed afterwards.
- **Browser runs:** headless Chromium, file://, `**/sdk.crazygames.com/**` aborted, stub SDK. No game file was edited. Nothing was committed.

**Evidence:** `audits/2026-12-17-echo-gate-4-delta/`.
- `probes/`: the 18 gate-3 probes, copied and checked with `cmp` against `audits/2026-12-17-echo-gate-3/probes/`: **all 18 byte-identical**. Two new probes of mine: `probe-ads-audio-g4.cjs` (continuous audio monitor for the whole ad) and `probe-logo-fit-g4.cjs`.
- `logs/`: every run, suffixed with the build. `shots/`: JPGs.

**I could not hear audio, see real CrazyGames neighbour covers (`imgs.crazygames.com` is blocked here), or run any real device (iOS Safari, low-end Android).**

## Verdict: SHIP to submission (pending the outside-sandbox checks H1-H4)

All three gate-3 must-fixes are closed.
1. **Audio during ads: PASS.** The unmodified gate-3 probe gives **162 PASS, 0 FAIL** (gate 3: 145/17). My new whole-duration monitor gives **39/39 PASS** on two runs. On `5eb1455` it gives 26/13, so it detects the defect. The AudioContext stays `suspended` from adStarted to the end of every midgame and rewarded ad. That holds under a continuous barrage of keys, clicks, double clicks, taps, focus, blur, pageshow and tab hide/show. `resume()` is called 0 times while an ad plays, and the context is `running` again after the ad.
2. **Cover C, with videos that open on C: PASS.** My blind re-score of C gives 10/10. The landscape video opens on C at 1.67/255 mean abs diff (frames 0 and 0.6 s). The portrait video's first frame, downscaled, is at **2.93/255**, inside the ≤ 3 line but close to it (see §4).
3. **SUBMISSION.md audio claim: PASS.** The claim is now true. Two small number errors remain in the internal sections, and they do not block (§5).

No regression was found. The renderer, sim and levels are untouched, so the relight blink stays at **0**, and the forks, idle and balance logs match gate 3 line for line. The phone pause button is now 44 CSS px, and the logo reads "Echo Pip". **Blockers left:** none inside the sandbox. The bar's outside-sandbox checks (H1-H4 below) still block portal submission, and H1, iOS Safari on a real device, is a bar blocker.

## 1. Diff scope, `5eb1455..25f86e9`

- `git diff --stat` lists 160 files. All but 17 of them are my own gate-3 audit files, merged in between. Commit `25f86e9` alone touches only `ventures/o-games/games/echo/`.
- **`src/audio.js`, in scope (must-fix 1):**
  - A new `adHold` flag, set by `adMute(yes)`. While an ad plays, no gesture or page event can resume the context:
    - `unlock()` resumes only if `!extMute && !adHold && !paused`. This also fixes the gate-3 root cause, where `unlock()` ignored `paused`.
    - `kick()` (visibility, focus, pageshow, touchend, pointerdown, keydown) checks `!adHold`.
    - `suspend(false)` does not resume while `adHold` is set.
  - `adMute(false)` resumes only if `!paused && !extMute`.
  - `suspend(yes)` now sets `paused` even before the context exists. This is harmless.
- **`src/main.js`, in scope:**
  - Both ad calls (`midgameAd`, `rewardedAd`) now use `A.adMute` in place of `A.suspend`.
  - The logo markup changes from `ECHO<span class="pip">PIP</span>` to `Echo Pip` (gate-3 should-fix 5).
  - Nothing else changes.
  - **Code read:** the `keydown` handler still calls `A.unlock()` before the `adBusy` check, but `unlock()` is now gated. The `visibilitychange` handler's `suspend(false)` is gated by `adHold`. After a pause-card Caves break, the `breakTo` callback calls `suspend(false)` after the ad ends, so audio comes back (verified, §2).
- **`src/style.css`, in scope:**
  - **44 px pause button:** `.ibtn` becomes `max(44px, calc(44px*var(--u)))` (should-fix 4). Measured: **44 × 44 CSS px at 390x844** (gate 3: 31.7). It is unchanged at 56.6 px on desktop 1280x720, and it sits inside the viewport (`ads-g3` group D).
  - **Logo:** `.logo` gets a smaller size, `white-space: nowrap` and less letter spacing. Measured by `probe-logo-fit-g4`: the logo fits inside the viewport with no overflow, and Play stays on screen, at 1280x720, 800x450, 390x844@3, 320x568@2 and 844x390@3 (`logs/logo-fit-25f86e9.log`; `shots/title-logo-and-phone-hud.jpg`). It looks clean and centred.
- **`store/`, in scope (must-fix 2 and 3):**
  - `SUBMISSION.md`.
  - Both `.mp4` files re-encoded.
  - `opening-frame-port-1080x1620.png` re-rendered from C.
  - No cover PNG changed, so cover C is the one scored at gate 3.
- **`tests/adbreak.cjs`, in scope:** one new block. It wraps AudioContext, adds a fake `visibilityState`, and checks for suspension after input, after hide/show, and resumption after the ad.
- **`tools/covers/render.cjs`, in scope:** one line, so the portrait opening frame is rendered from `spider` (C) in place of `ping` (A).
- **`tools/logs/gate3-prep/`, in scope:** README corrections (should-fix 6) and new builder logs.

**Result:** every change is in scope. Nothing outside the must-fixes and the named should-fixes (4, 5 and 6) was touched.

## 2. Must-fix 1: game audio during ads

### Gate-3 probes, unmodified (`cmp` identical)
| Probe | `25f86e9` | Gate 3 on `5eb1455` |
|---|---|---|
| `probe-ads-g3.cjs` (`logs/ads-g3-25f86e9.log`) | **162 PASS, 0 FAIL** | 145 / 17 (every FAIL was audio) |
| Group A audio, 20 midgame trials with a barrage | all `suspended` | 14/20 `running` |
| Group B, rewarded audio after key presses | `suspended/suspended` | `suspended/running` |
| Group E: one KeyX, one ArrowUp, one click, one tap, no input | all stay `suspended` | KeyX and ArrowUp went to `running` |
| A, B (non-audio), C, D | all PASS (inert cards, one request each, rewarded rules, session-off, device type, Escape unbound, P pauses) | all PASS |
| `probe-buttons-g3.cjs` | **50 PASS, 0 FAIL** (§3) | 50/50 |

### New: whole-duration monitor, `probe-ads-audio-g4.cjs`
The gate-3 probe samples the audio state about every 90 ms and after single inputs. The pass condition asks for "suspended for the whole duration … and resumes after the ad", so I added a stricter monitor that runs inside the page:
- `AudioContext.prototype.resume` is wrapped, and any call while an ad is on is counted.
- A 4 ms poll and a `statechange` listener flag any `running` state after the context first reaches `suspended` inside the ad window.
- The ad lasts 2.4 s, and the barrage repeats until it ends. One round of the barrage is:
  - every card button (click or tap), backdrop clicks and double clicks (or three taps on a phone), and a mouse down/up;
  - the keys Space, Enter, R, P, M, Escape, ArrowUp/Down, W, S, X and Tab;
  - window blur, focus and pageshow;
  - the tab hidden and then shown.
- **After the ad**, the harness swallows any of its own inputs still in flight, at the window capture phase. Without this, a late P would pause the game. A late tab-hide during play also pauses the game, which is correct behaviour. The context must then read `running` 800 ms later.

| Case | `25f86e9` (run 1 / run 2) | `5eb1455` |
|---|---|---|
| Midgame: win Next (mouse and touch), win Again (touch), win Caves, death Caves (mouse and touch), pause Caves (mouse and touch) | 8/8: suspended within 0.2-3.9 ms of adStarted; 0 running samples; **0 `resume()` calls** during the ad; `running` after the ad | 8/8 FAIL: 9-44 `resume()` calls per ad, `running` for most of the ad |
| Rewarded, mouse and touch (offer shown after a played midgame ad) | 2/2 suspended throughout; `running` after the revive (state `play`) | 2/2 FAIL |
| Tab hidden near the end of the ad and still hidden when it ends | Suspended throughout; **stays suspended while hidden**; `running` once shown | FAIL: running while hidden |
| Ad starts, then errors | Suspended throughout; `running` after | FAIL |
| **Total** | **39 PASS, 0 FAIL (both runs)**, 0 page errors | 26 PASS, 13 FAIL |

- **Builder tests, unmodified:**
  - `tests/adbreak.cjs`: **48/48** ALL PASS, including the new audio block.
  - `tests/buttons.cjs`: **91/91**.
  - `tests/e2e.cjs`: **31/31**.
- **Result: PASS.** The visibilitychange route that I flagged from the code at gate 3 is closed too.
- **Not testable here:** whether the real CrazyGames ad SDK on iOS WebKit interacts differently with `suspend()`/`resume()`. That goes to H1 and H2.

## 3. Every button, desktop and phone; relight blink

- **Every button:** `probe-buttons-g3.cjs`, unmodified, gives **50/50 PASS** with 0 errors at 1280x720 (mouse) and 390x844 (touch), and every button is inside the viewport (`logs/buttons-g3-25f86e9.log`). Builder `buttons.cjs`: 91/91.
- **Relight blink, still 0:**
  - `probe-relight-live` (alphaOf read from the build's own `render.js`, N=3): **0** frames over 0.35, and **0** over 0.10, out of 171,411 frames.
  - `probe-relight-render noramp`: 0 / 171,411.
  - `probe-relight`: 0 columns.
  - All three are identical to gate 3. `render.js` is untouched.
- **Shots:** `probe-shots-g3` d (1280x720@1) and p (390x844@3) both report "no page or console errors".
  - `shots/d-12-mid-3-8.jpg` shows no dark slots.
  - `shots/p-02-ready.jpg` shows the 44 px pause button, top right.

## 4. Cover C and the hover videos

**Method.** This is not fully blind, because I had read the gate-3 report before scoring.
- **Views:** C at 960x540, plus A, B and C at 240x135, 160x240 and 200x200 side by side (`shots/cov-thumbs-abc.jpg`, `shots/cov-c-land-960.jpg`).
- **Files:** C is 1920x1080, 800x1200 and 800x800, fully opaque (alpha minimum 255), and the PNGs are unchanged since gate 3.
- **Neighbours:** the real CrazyGames neighbour covers are still not reachable, so the "top 20%" call stays provisional.

| # | Point | C, Spider |
|---|---|---|
| 1 | 3 sizes, exact, matching | Y |
| 2 | No border, badge, logo or extra text | Y: the title only |
| 3 | Genre and subject at ~200 px | Y: a bat and a spider in a cave; clear at 240x135 |
| 4 | One dominant focal point | Y: Pip fills the left half. The spider is darker and smaller, and its red eyes are an accent. |
| 5 | Emotion, open mouth or dynamic pose | Y: wide eyes, round open mouth |
| 6 | Plain background, sharp at full size | Y: flat green glow, vector rock edges, sharp |
| 7 | Subject/background contrast | Y: purple Pip with white eyes on mid-green, the strongest tile of the three |
| 8 | Title bold, stylised, not dominant | Y: Baloo, top right, about 15% of the height |
| 9 | Matches real gameplay | Y: the in-game Pip and spider design, world-4 green. The video shows real spiders on threads in 4-1 Cobwebs. |
| 10 | Videos | Y (below) |
| | **Score** | **10/10** |

**Hover videos** (`ffprobe`, and `ffmpeg` frames at 0, 0.6, 1.1, 1.3, 2, 6, 12 and 17 s; `shots/video-frames.jpg`):
- **Format:**
  - Landscape: 1920x1080, 17.2 s, 2,712,196 B, H.264, 30 fps.
  - Portrait: 1080x1620, 17.2 s, 2,587,710 B.
  - **No audio stream** in either. Both are ≤ 20 s and ≤ 50 MB.
- **Opening on C:**
  - Landscape: frames 0, 0.6 and 1.1 s are **1.67/255** from `cover-c-land-1920x1080.png`, against 37 from A and 80 from B. The cut to play comes at 1.2 s.
  - Portrait: frame 0, downscaled to 800x1200, is **2.93/255** from `cover-c-port-800x1200.png` (box 2.96, bicubic 2.89), against 38 from A.
  - This is ≤ 3, so it passes, but only just. The gap comes from the stalactite edges, which the portrait opening frame draws at 1080x1620 and so places a little differently (`shots/video-port-open-vs-coverC.jpg`, diff panel). The art is the same at a glance.
  - The PNG itself is 1.80 from the cover. The video frame is 1.65 from the PNG.
- **Clean frames:** no cursor, black bars or promo. The in-game HUD and the control hint are visible, which the rules allow.
- **Content:** 4-1 "Cobwebs" (confirmed in `src/levels.js`), with spiders on threads and the moonlit exit at 17 s.
- **Observation (gate-3 should-fix 7, still open, slightly worse):**
  - Mid-video frames are darker than at gate 3: mean luma **7-11 / 255**, with 90-97% of pixels under 20, against 10-16 before.
  - The spiders read only as tiny red eyes at hover size.
  - This is honest footage, and it does not block.

**Cover verdict: submit C. PASS.**

## 5. SUBMISSION.md claims against the build

| Claim | Verdict |
|---|---|
| 193 KB (111 KB gzip), one file | **VERIFIED** (197,742 B; 113,718 B gzip) |
| Name spelled the same in logo, page title, covers, videos | **VERIFIED** (logo text "Echo Pip", `<title>Echo Pip`, covers and video opening frame) |
| Covers: "Submit C"; checklist table with A point 7 = N and B point 4 = N; Pip's face ≈ 54 px | **VERIFIED** |
| Videos: 2.7 MB / 2.6 MB, 17.2 s, H.264, 30 fps, no audio track | **VERIFIED** |
| Opening 1.2 s on C; landscape 1.7/255 at frames 0 and 0.6 s | **VERIFIED** |
| Portrait opening: "the same art drawn at 1080x1620, 1.8/255 from the 800x1200 cover when downscaled" | **VERIFIED as written**: it describes the PNG. The video's own first frame is 2.93/255. |
| Content: 16 s of real play of 4-1 Cobwebs by the shared bot; spiders, moths, moonlit exit; real speed; rebuild commands use `cover-c` | **VERIFIED** (frames, `levels.js`, `render.cjs`). The bot and speed are unchanged since gate 3. |
| **Audio row:** "Game audio suspended from `adStarted` until the ad ends; no key, tap, focus or tab hide/show resumes it during the ad (`A.adMute`)"; "probe-ads-g3.cjs 162 PASS, 0 FAIL" | **VERIFIED** (§2: 162/0, plus 39/39 continuous) |
| "The card stays up … `tests/adbreak.cjs` (46 checks)" | **Stale count.** adbreak now has 48 checks, all PASS. Trivial. |
| Every button, desktop and phone, `tests/buttons.cjs` (91 checks) | **VERIFIED** (91/91) |
| Other SDK rows (call order, gameplay events, breaks, rewarded rules, session-off, device type, Escape unbound, one-click start) | **VERIFIED** (`ads-g3` A-D, `sdk-g3`, e2e 31/31). `probe-sdk.cjs`, unchanged, still stops at `#rev` by design, as at gate 3. |
| `user-select: none`; iOS resume inside a gesture | Code **VERIFIED**. Real iOS is **not verifiable here** (H1). |
| §5: "both must-fixes done"; "now 162 PASS, 0 FAIL"; "now 1.7 and 1.8" | Must-fixes **VERIFIED**. **"1.8" is imprecise:** the gate-3 pass line measured the portrait *video* frame, which is 2.93 (still ≤ 3). |
| §5: should-fixes 44 px pause button, logo "Echo Pip", README errors corrected | **VERIFIED** (44 × 44 px at 390x844; logo; README now says 0.93 s, explains the clamp count, and lists the final-build re-runs) |
| Metadata, descriptions, controls, 40 caves / 4 worlds | Unchanged since gate 3, where they were VERIFIED. The controls code is untouched. |
| "Still blocking submission": account, iOS Safari real device, human listen and playtest | **Accurate** |

## 6. Gate hygiene: earlier probes on `25f86e9`

All probes ran unmodified. None of them takes a seed argument:
- the bots are seeded internally, so the balance runs repeat gate 3 exactly;
- the browser probes run in real time, so they are not seeded.

| Probe | `25f86e9` | Gate 3 (`5eb1455`) |
|---|---|---|
| `probe-fork` | 19 blocked forks, min **0.93 s**, 0 tight | same |
| `probe-fork-daily` (60 dailies) | 45 forks, min 0.97 s | same |
| `probe-idle` | 0/40 | 0/40 |
| `probe-spider-sound` | every spider in 4-1..4-10 heard once | same |
| `probe-audio-g3` | 0 clamped samples, no page errors | same |
| `probe-relight*` | 0 / 0 / 0 | same |
| `probe-sdk-g3` | order init, loadingStart, getItem, loadingStop, gameplayStart; retry 4.5-11.3 ms; touch tap and second finger ping; 0 errors | same |
| `probe-hint-literal` | desktop won; phone died at 43% (1 run) | desktop 3/3, phone 1/3. Input code unchanged; still H3. |
| `probe-fair` skill 0.45 human, N=30 | world means **99 / 96 / 94 / 80%**, 93 deaths, 0 never-lit, 86/93 with an empty meter | **identical** |
| `probe-shots-g3` d and p | 0 errors | 0 errors |
| `probe-ads-audio-g4` (new) on the previous build | 26/13 (detects the defect) | n/a |

- `probe-audio.cjs` and `probe-shots.cjs` (gate-2 originals) were not re-run. Gate 3 showed that they hard-code the old normaliser and Escape-to-pause, and their `-g3` variants are above.
- No game file other than `audio.js`, `main.js` and `style.css` changed, so the sim, levels, render and brain are as gated.

## Scores against the bar (4 = meets the bar)

| Area | Gate 3 | Gate 4 | Note |
|---|---|---|---|
| Start, Learnability, Feel, Fairness, Content (at the line), Progression, Originality | 5/4/4/4/4/4/4 | same | Unchanged code; probes identical |
| Look | 4 | **4** | The logo now matches the covers and fits at every size tested |
| Audio | 4 | **4** | Human listen still open (H2) |
| Tech | 3 | **3 → 4 on H1** | Only the real-device iOS Safari pass is missing; it is a bar pre-submission blocker |
| Platform | 3 | **4** | Audio is silent for the whole ad (162/0, 39/39) |
| Cover | 3 as packaged | **4** | C is submitted, 10/10; the videos open on C |

## Blockers

**In the sandbox:** none.

**Outside the sandbox (block portal submission; they cannot be checked here):**
- **H1. iOS Safari on a real device** (bar blocker). Load, play 1-1 and 4-1, and confirm audio resumes after an interruption, with 0 console errors (TestingBot or Sauce Labs free tier). **Pass:** a logged run with all four. Include one midgame ad break with the stub or the real SDK, and confirm no game audio under the ad.
- **H2. Human listen,** logged, at default volume on a laptop and a phone. **Pass:** no event judged too loud, and nothing audible under an ad.
- **H3. New-player playtest,** 2-3 people for 10 min each, including on a phone. **Pass:** logged notes on deaths, forks and phone drag steering in 1-1. My literal touch bot is still at 0-1 of 3.
- **H4. Real low-end Android** frame times on 3-10 and 4-10 with auto-quality on. **Pass:** median ≤ 17 ms, logged.
- **Also needed:** the developer account, and the final name.

## Should-fix (do not block)
1. **SUBMISSION.md numbers.** Change "(46 checks)" to 48. In §5, give the portrait *video* opening at 2.9/255 rather than 1.8, which is the PNG's figure.
2. **Portrait opening margin.** At 2.93/255 against a line of 3, any re-encode could tip it over. Render the portrait opening frame so its rock edges match the 800x1200 cover, or check after every re-encode.
3. **Hover video legibility** (gate-3 should-fix 7). Mean luma is 7-11 and spiders show only as red eyes. **Pass:** mean gameplay luma ≥ 25 / 255, and Pip ≥ 30 px tall in the 1920x1080 frame.
4. **Carried from gate 3:** lit-band end cut (1), curve shape and content time (2), ping economy (3).

## Method
- **Read:** the bar; `skills/auditor-review`; the gate-3 report and probes; the Comet Kip gate-4 delta for format; the cover checklist.
- **Code:** the full `5eb1455..25f86e9` diff of the game, plus the ad and visibility paths in `main.js` and `platform.js`.
- **Viewed:**
  - cover C at full size, and A, B and C at thumbnail size;
  - video frames at 0-17 s and the portrait opening diff map;
  - titles at 1280x720 and 390x844, and the phone HUD.
- **Cleanup:** `git worktree remove` for `/tmp/echo-25f86e9` and `/tmp/echo-5eb1455`. Temporary frames, shots and scripts in `/tmp` were deleted. No game file was edited. Nothing was committed or pushed.
- **Note:** `probes/probe-logo-fit-g4.cjs` reads the build from the removed `/tmp/echo-25f86e9` path. Edit its path to re-run it.
