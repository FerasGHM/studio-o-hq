# Douse: CrazyGames submission package

**Build to submit:** Douse source as of `0efbc0e` (2026-12-15). That build carries:
- the gate-8 SDK fixes (`da9837a`);
- the midgame-break hardening: the card stays up until the ad ends, and the toast sits below the card.

It is pending the Auditor's scoped delta gate.
- Earlier builds: gate 7 SHIP was `c66e4b3` (source `cbe1a2c`); the gate-8 delta SHIP was `da9837a`.
- Build it with `node tools/build.mjs`. Upload `dist/index.html`, the single file at 449 KB.

The package was first prepared 2026-12-14 against `c66e4b3`. Nothing in the metadata, covers or videos depends on the later changes.

Requirements were checked on 2026-12-14 against these pages:
- docs.crazygames.com/requirements/technical
- docs.crazygames.com/requirements/gameplay
- docs.crazygames.com/requirements/ads
- docs.crazygames.com/requirements/game-covers
- docs.crazygames.com/requirements/quality
- docs.crazygames.com/faq

**Still blocking submission:**
- Feras's CrazyGames developer account.
- One real-device iOS Safari pass.
- The real low-end device test.

## 1. Metadata (Developer Portal fields)

| Field | Value |
| --- | --- |
| Title | Douse |
| Category | Casual (alternative: Action) |
| Tags | firefighter, fire, cats, physics, rescue, water, 2D, upgrade, mouse, touch |
| Orientation | Landscape and portrait (both are laid out in-game) |
| Platforms | Desktop and mobile (touch controls built in) |
| Initial download | `dist/index.html`: 449 KB (227 KB gzip) in one file. Under the 20 MB limit for the mobile homepage. |
| Languages | English |
| Audience | 13+, PEGI 12 friendly. No blood or violence; a cat that is "lost" runs off. |

**Short description (1-2 lines):**
> The building is burning and the cats are trapped. Work the ladder truck, arc your water through the windows and stop the fire before the house is lost.

**Long description:**
> Douse is a firefighting game seen in cross-section. Fire spreads room by room through houses, shops, warehouses and towers. You drive the ladder truck, raise the basket and aim a real water stream: it arcs, drops with distance and only gets in through open windows, doorways and burnt-through holes.
>
> Watch for glowing windows. A sealed room full of smoke can blow out in a backdraft, so cool it before you break the glass. Cats wait at the windows once their room is safe. Bring the basket up and tap them to carry them out.
>
> Every call-out pays by how much of the building you save and how many cats you rescue. Spend it in the garage on pressure, a bigger tank, a faster pump and a quicker ladder. There are 40 call-outs across four districts (Maple Lane, Old Town, Dockside and Skyline), each bringing new hazards: gas canisters, oil fires that need foam, and wind on the high-rises. A new daily call-out arrives every day.

**Controls / instructions:**
- **Mouse:** hold the button to spray where you point. Click a cat at a window to rescue it.
- **Keyboard:**
  - W/S moves the ladder.
  - A/D drives to the next parking spot.
  - Space sprays.
  - Q/E switches the nozzle.
  - P pauses.
- **Touch:**
  - Hold on the fire to spray. Tap a cat to rescue it.
  - The on-screen buttons drive the truck and move the ladder.

## 2. Covers (three sizes, consistent set)

The files are in `store/`, three variants, each at 1920x1080, 800x1200 and 800x800 (RGB PNG; sizes verified). Each carries only the title, with no borders, icons or "Play" text, and is built from frames the game itself renders (`tools/cover-frames.cjs` + `tools/covers.cjs`).

**Submit variant B**, the night building, firefighter and cat close-up. The Auditor (gate 7) picked B as the strongest, provisionally. The cover rework still open from gate 6 is post-launch work, to be judged on the portal's A/B data:
- a native-resolution building layer;
- a bigger, less cropped firefighter on B.

## 3. Preview (hover) videos

| File | Size | Length | Format |
| --- | --- | --- | --- |
| `store/video/douse-preview-land-1920x1080.mp4` | 8.5 MB | 19.0 s | H.264, 30 fps, no audio track |
| `store/video/douse-preview-port-1080x1620.mp4` | 5.5 MB | 19.0 s | H.264 (2:3, 1080p), 30 fps, no audio track |

How they meet the rules:
- **Length:** 15-20 s.
- **File size:** under 50 MB.
- **Formats:** both required formats (1080p 16:9 and 1080p 2:3).
- **Opening frame:** the static cover B, crossfading into play at 1.0-1.3 s.
- **Content:** no black bars, cursor, "Play now" text, icons or logo transition.
- **Speed:** real speed, no fast-forward.

**Content:** real play of 2-3 Bookshop by the shared bot (`tools/brain.cjs`, skill 1, district-2 gear). The truck arrives while a cat waits at a window, then the bot sprays the upper floor, sends the ladder, survives a backdraft and puts the fire out with both cats saved. That run ends in a "Perfect save!" at about 30 s, which falls after the clip.

**To rebuild:**
1. Capture the frames:
   ```
   GEAR=2 node tools/hover-video.cjs /tmp/bl land 12 45 30
   GEAR=2 node tools/hover-video.cjs /tmp/bp port 12 45 30
   ```
2. Run ffmpeg:
   - Input 1: the cover PNG, looped for 1.3 s and scaled with lanczos.
   - Input 2: the frames from 30 onward, trimmed to 540 frames.
   - Join them with `xfade=fade:duration=0.3:offset=1.0`.
   - Encode with libx264 at crf 18, yuv420p, `-an` and `+faststart`.

The capture runs on Playwright's paused fake clock, so every frame is exactly 1/30 s of game time. A running fake clock jumps about 150 ms per screenshot, which is a 5x fast-forward, so `pauseAt` is required.

## 4. SDK integration checklist (code read of `src/platform.js` and `src/main.js` at `cbe1a2c`)

| Requirement | Status |
| --- | --- |
| SDK v3 init, safe when the SDK is missing or disabled | OK (`initPlatform`, every call wrapped) |
| `gameplayStart` when play begins | OK (level start, on unpause) |
| `gameplayStop` on pause, result, map, garage | OK |
| `loadingStart` / `loadingStop` (optional) | OK (`loadingStop` at boot end) |
| `happytime` on a win | OK |
| Data module for save progress | OK (`sdk.data` on CrazyGames, localStorage elsewhere) |
| `muteAudio` setting respected | OK (`sdkMuted`, settings listener) |
| Midgame ads only at breaks, never in play or on navigation buttons | OK (`afterBreak`, between call-outs) |
| Midgame ≤ 1 per 3 min; `adCooldown`/`adError` continue the game | OK (180 s own timer; any error resolves and play continues) |
| Mute audio only when the ad starts, unmute at the end | OK (`hardMute` on `adStarted` / `adFinished`) |
| Block game/UI during the ad request | **Partial.** The result card stays clickable while `requestAd` is pending. Low risk, because `afterBreak` runs once. |
| Rewarded ad ("Watch ad: +$X" on the result card) | **Fix before Full Launch.** On `adError` the button silently re-enables and shows no "try again later" message. In Basic Launch, ads are disabled but `adsAvailable()` is true whenever the SDK loads, so the button would show and do nothing. The rules forbid that. Fix: hide the button when ads are unavailable, and on `adError` show "No ad right now" and remove it. |
| Rewarded ad offers an alternative | OK (doubling is a bonus; cash also comes from play) |
| Adblock players not blocked | OK (errors resolve; the game never waits on ads) |
| No custom fullscreen button | OK (none) |
| No cross-promotion or external links | OK (none in the build) |
| Restricted keys | **Note.** Escape also pauses (with P). Esc exits fullscreen in the browser, so pausing on it is harmless, but the docs advise against binding it. |
| Device detection via SDK system info | **Gap.** The touch ladder buttons and hint text use `matchMedia('(pointer:coarse)')`. `PF.deviceType()` reads `sdk.user.systemInfo.device.type` but is not used. Fix: show the touch controls when `deviceType() === 'mobile' \|\| 'tablet'` or when coarse. |
| `user-select: none` on body (+ webkit) | OK |
| iOS audio resume on a user gesture | OK (`touchend`/`click` unlock, 03c9e0a) |
| Locale | English only; no translations, so the SDK locale isn't needed. |
| Fixed physics step (144/165 Hz safe) | OK (fixed `STEP`, capped substeps) |
| Lands in gameplay in ≤ 1 click | OK (a first visit starts 1-1 directly) |
| Initial download < 20 MB (mobile homepage) | OK (449 KB) |
| Relative paths only | OK (single file; fonts and sounds inlined) |

**Update: items 1-3 below were fixed in `da9837a` (tests/sdk.mjs) and passed the gate-8 delta. The 'Partial' row (block the UI during the ad request) is fixed in `0efbc0e` (tests/adbreak.mjs).**

**Before Full Launch (after the freeze lifts), one small change set:**
1. Fix the rewarded button in Basic Launch and on `adError`.
2. Show the touch controls from the SDK device type.
3. Optionally drop Escape as a pause key.

Basic Launch can go first as is: the SDK is optional there and ads are off, but item 1 still shows a dead button, so fix it if any build change is allowed before submission.
