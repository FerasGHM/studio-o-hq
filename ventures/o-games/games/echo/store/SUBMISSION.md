# Echo Pip: CrazyGames submission package

**Build to submit:** `dist/index.html` from this folder, built with `node tools/build.mjs`. It is one file, 193 KB (111 KB gzip), with fonts and sounds inlined. Upload that file as the game.

**Name:** "Echo Pip" is the working title. It replaces the generic "Echo". It is spelled the same in the in-game logo, the page title, the covers and the videos; it is not final until the GM confirms it. To change it, edit `src/main.js` (logo), `src/index.html` (title) and run `node tools/covers/render.cjs "<New Name>"`, then re-encode the videos (section 3).

Requirements were read on 2026-12-17 from the CrazyGames docs (technical, gameplay, ads, game covers) and the Studio O bar (`ventures/o-games/quality/game.md`, including the cover checklist from `research/2026-12-16-scan.md`).

**Still blocking submission (cannot be done from the sandbox):**
- Feras's CrazyGames developer account (identity).
- One real-device iOS Safari pass: load, play, audio resume after an interruption, 0 console errors (TestingBot free tier).
- A logged human listen, and a short playtest with 2-3 new players.
- Auditor gate 4 (`audits/2026-12-17-echo-gate-4-delta.md`): SHIP to submission on build 25f86e9; the build is frozen. Before upload: a final name and the real-device checks H1-H4 in that report.

## 1. Metadata (Developer Portal fields)

| Field | Value |
| --- | --- |
| Title | Echo Pip (working title) |
| Category | Casual (alternative: Skill) |
| Tags | bat, cave, sonar, echolocation, dark, one-button, flying, cute, mouse, touch |
| Orientation | Landscape and portrait (the cave turns to scroll upward in portrait) |
| Platforms | Desktop and mobile (touch controls built in) |
| Initial download | `dist/index.html`: 193 KB in one file. Well under the 20 MB mobile homepage limit. |
| Languages | English |
| Audience | All ages. No blood or violence; a crash knocks Pip dizzy and the cave restarts. |

**Short description (1-2 lines):**
> The cave is pitch dark. Ping your sonar to light the walls for a moment, then fly little Pip through from memory.

**Long description:**
> Echo Pip is a flying game in total darkness. Each ping sends a ring of sound through the cave, and every wall, stalactite and crystal it touches glows for a moment before fading back to black. Read the shape, remember it, and steer through.
>
> Pings are limited, so catching moths along the way refills your sonar. Find all three luna moths in a cave and finish under the ping par to earn its stars. Forty caves across four worlds bring new tricks: dripping grottos, loose ceilings that crack and fall when your ping shakes them, crystal halls that echo your sonar back, and silk halls where spiders wait in the dark. A new daily cave arrives every day, and stars unlock new bats.

**Controls / instructions:**
- **Mouse:** move to steer, click to ping.
- **Keyboard:** Up/Down or W/S to steer, Space to ping, P to pause, R to restart.
- **Touch:** drag anywhere to steer, tap to ping (or tap with a second finger while steering). The pause button is on screen.

## 2. Covers (three sizes each, consistent sets)

Files in `store/`: `cover-<a|b|c>-land-1920x1080.png`, `-port-800x1200.png`, `-sq-800x800.png`. **Submit C** (Auditor gate 3, `audits/2026-12-17-echo-gate-3.md`: C 10/10; A fails point 7, a purple Pip on a purple glow; B fails point 4, the moth competes with Pip). A and B are kept for A/B tests after Full Launch; B needs a smaller moth first.

- **A, Ping:** Pip mid-ping, mouth open, sonar rings spreading through a purple cave. The core mechanic.
- **B, Luna moth:** Pip lunges for a big glowing luna moth over pink crystals. The reward.
- **C, Spider:** a wide-eyed Pip as a spider drops into the ping light. The threat.

All are drawn by `tools/covers/cover.js` with the game's own `drawBat` and `drawMoth` art, the world palettes from `src/levels.js` and the Baloo 2 logo font. Rebuild with `node tools/covers/render.cjs "Echo Pip"`.

Self-check against the 10-point blind checklist, corrected with the Auditor's gate-3 judgement:

| # | Point | A | B | C |
| --- | --- | --- | --- | --- |
| 1 | 3 sizes, exact pixels, matching visuals | Y | Y | Y |
| 2 | No border, badge, logo or extra text; title only | Y | Y | Y |
| 3 | Genre and subject readable at ~200 px | Y: a bat shouting rings in a cave | Y: a bat and a moth | Y: a bat and a spider |
| 4 | One dominant focal point | Y: Pip, about half the frame height | **N** (Auditor): the glowing moth competes with Pip | Y: Pip; the spider is smaller and darker |
| 5 | Visible emotion, open mouth or dynamic pose | Y: open mouth, raised wings | Y: open mouth, tilted lunge | Y: wide scared eyes, open mouth |
| 6 | Plain or low-detail background, sharp at full size | Y: a radial glow and a few rock edges, vector at native size | Y | Y |
| 7 | Strong subject/background contrast | **N** (Auditor): purple Pip on a purple glow | Y | Y (the spider itself is lower contrast by design; the red eyes carry it) |
| 8 | Title bold and stylised, not dominant | Y: Baloo 2, about 18% of the height, top right (top centre in portrait and square) | Y | Y |
| 9 | Art matches the real gameplay | Y: the in-game Pip, ping mouth and rings, drawn larger | Y: the in-game luna moth and crystals | Y: the in-game spider design (red eyes, thread) |
| 10 | Videos ≤ 20 s, ≤ 50 MB, open on the cover, no sound/cursor/bars/promo, both ratios | n/a | n/a | Y (section 3) |

Pip's face is about 54 px wide at the 240x135 landscape thumbnail (Auditor measure; playbook rule ≥ 50 px).

## 3. Preview (hover) videos

| File | Size | Length | Format |
| --- | --- | --- | --- |
| `store/video/echo-pip-preview-land-1920x1080.mp4` | 2.7 MB | 17.2 s | H.264, 30 fps, no audio track |
| `store/video/echo-pip-preview-port-1080x1620.mp4` | 2.6 MB | 17.2 s | H.264 (2:3), 30 fps, no audio track |

- **Opening:** 1.2 s on cover C (landscape: the cover itself, mean abs diff 1.67/255 (Auditor gate 4); portrait: `store/video/opening-frame-port-1080x1620.png`, the same art drawn at 1080x1620, 2.93/255 from the 800x1200 cover when downscaled (Auditor gate-4 measurement)).
- **Content:** 16 s of real play of cave 4-1 "Cobwebs" (the spider world, matching cover C) by the shared bot (`tools/brain.mjs`, skill 0.85): pings lighting the walls, spiders on their threads, moths caught, and the flight out into the moonlit exit. The in-game HUD shows (ping charges, progress, pause), which the rules allow. No cursor, bars or promo text.
- **Speed:** real speed. Frames are captured on Playwright's paused fake clock, so each is exactly 1/30 s of game time.
- **Rebuild:**
  ```
  node tools/hover-video.cjs /tmp/hvl land 4-1 16 30
  node tools/hover-video.cjs /tmp/hvp port 4-1 16 30
  tools/hover-encode.sh /tmp/hvl store/cover-c-land-1920x1080.png 1920:1080 store/video/echo-pip-preview-land-1920x1080.mp4
  tools/hover-encode.sh /tmp/hvp store/video/opening-frame-port-1080x1620.png 1080:1620 store/video/echo-pip-preview-port-1080x1620.mp4
  ```

## 4. SDK and ads checklist (`src/platform.js`, `src/main.js`)

| Requirement | Status | Test |
| --- | --- | --- |
| SDK v3 init, safe when missing or disabled | OK | e2e (SDK blocked) |
| Call order: init, loadingStart, loadingStop, gameplayStart | OK | `tools/audit/probe-sdk.cjs` |
| `gameplayStart` on flight start and unpause; `gameplayStop` on death, win, pause, menus | OK | probe-sdk |
| `happytime` on a win | OK | code |
| Data module saves (localStorage off-portal) | OK | probe-sdk |
| `muteAudio` setting respected | OK | code |
| Midgame ads only at breaks (win card Next/Again/Caves, death card Caves, pause Caves), ≥ 3 min and ≥ 2 caves apart | OK | `tests/adbreak.cjs` |
| The card stays up with every button inert until the ad ends or errors; double click, double tap, Enter and Space can't start play under the ad; one request per break | OK | `tests/adbreak.cjs` (48 checks) |
| Game audio suspended from `adStarted` until the ad ends; no key, tap, focus or tab hide/show resumes it during the ad (`A.adMute`) | OK | `tests/adbreak.cjs`; Auditor `probe-ads-g3.cjs` 162 PASS, 0 FAIL |
| Rewarded "Keep flying" appears only after an ad has actually played in the session | OK | adbreak |
| A failed rewarded ad never revives, removes the button and shows "No ad right now" | OK | adbreak |
| `adsDisabled` / `adblock` errors switch ads off for the session (no dead buttons) | OK | adbreak |
| Touch UI from the SDK device type (`systemInfo.device.type`), coarse pointer off-portal | OK | `tests/buttons.cjs` (mobile stub) |
| Escape not bound (P pauses; on-screen pause button) | OK | e2e |
| Every button on every screen works, desktop and phone | OK | `tests/buttons.cjs` (91 checks) |
| No custom fullscreen button, no external links | OK | code |
| `user-select: none`; iOS AudioContext resume inside a user gesture | OK | code |
| Fixed-step sim (1/120 s) | OK | code |
| One click from title to play; a retry flies with one input | OK | e2e |

## 5. Auditor gate 3 (2026-12-17): FIX-THEN-SHIP, both must-fixes done
1. Game audio stays suspended for the whole ad (midgame and rewarded), including key presses and a tab hidden and shown during the break. Pass line: the Auditor's `probes/probe-ads-g3.cjs` reports 0 FAIL (now 162 PASS, 0 FAIL).
2. Submit C, with both videos opening on it. Pass line: ≤ 3/255 mean abs diff (gate 4 measured 1.67 landscape and 2.93 portrait).

Should-fixes done in the same change: the phone pause button is at least 44 px; the logo reads "Echo Pip" like the covers; the gate-3 prep README errors are corrected.
