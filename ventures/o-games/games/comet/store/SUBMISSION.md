# Comet Kip: CrazyGames submission package

Prepared 15 Dec 2026 (Amman). Package written for `f22abd0`; the GM then folded the ad/SDK fix (section 4) into the gate-2 re-gate (15 Dec 20:07), so the build to submit is the gated one.

The requirements were checked on 14-15 Dec 2026 against these CrazyGames docs pages:
- docs.crazygames.com/requirements/ads
- the technical, gameplay, game-covers and quality requirements
- the template in `douse/store/SUBMISSION.md`

**Still blocking submission:**
- Gate-2 verdict.
- Feras's CrazyGames developer account.
- One real-device iOS Safari pass and a low-end device test (TestingBot, queued).

## 1. Metadata (Developer Portal fields)

| Field | Value |
| --- | --- |
| Title | Comet Kip |
| Category | Casual (alternative: Skill) |
| Tags | one button, space, timing, casual, orbit, comet, physics, level based, 2D, touch |
| Orientation | Landscape and portrait (portrait rotates the view; both are laid out) |
| Platforms | Desktop and mobile (one tap/click/key) |
| Initial download | `dist/index.html`: 126 KB (63 KB gzip), one file with fonts inlined. Far under the 20 MB mobile-homepage limit. |
| Languages | English |
| Audience | All ages. No violence; a missed hop drifts off and retries in under 0.4 s. |

**Short description:**
> Tap to fling a little comet from orbit to orbit. Time each throw, dodge mines and black holes, and reach the flag planet.

**Long description:**
> Kip is a small comet with a big appetite for stars. Circle a planet, tap to let go, and fly into the next orbit ring. Time it right and Kip is caught; miss and you drift off and try again at once.
>
> - 86 levels across three worlds: Dawn Belt, Rose Nebula and Ion Deep. 45 of them are hand-built set-pieces.
> - Every world adds new twists: backward-spinning planets and mines, then moving planets, sweepers and blinking rings, then black holes that bend your path and wormholes that jump you ahead.
> - Collect 3 stars per level to unlock new comet styles.
> - Endless mode: how far can you hop?

**Controls:**
- **Mouse/touch:** tap or click anywhere to let go of the orbit.
- **Keyboard:** Space, Up arrow, W or Enter let go. P pauses. R restarts the level.

## 2. Covers

The files are in `store/`. Each cover comes in three sizes: 1920x1080, 800x1200 and 800x800 (RGB PNG). They carry only the title, with no borders, icons or "Play" text, and are drawn with the game's own renderer.

- **Submit v3 g** ("Dash", magenta): one big, excited Kip swooping toward a smaller flag planet past a mine.
- **Runner-up v3 h** ("Launch", teal): leaving an orbit past a black hole.
- **Checklist:** the 10-point blind checklist self-check is in `store/COVER-CHECKLIST.md`. v2 d and f fail point 4 (focal point) and are weak on point 5 (emotion), so they are kept for reference only, as is v1 a/b/c.
- **A/B tests:** CrazyGames allows them only after Full Launch, so g is the cover scored on CTR during Basic Launch.
- **Rebuild:** `node tools/covers3.mjs` (source `store/src/cover3.js`).

## 3. Preview (hover) videos

| File | Size | Length | Format |
| --- | --- | --- | --- |
| `store/preview-landscape.mp4` | 4.5 MB | 17.7 s | H.264, 1920x1080, 30 fps, no audio |
| `store/preview-portrait.mp4` | 4.8 MB | 17.7 s | H.264, 1080x1620 (2:3), 30 fps, no audio |

How they meet the rules:
- **Length:** 15-20 s.
- **File size:** under 50 MB.
- **Formats:** both required formats (1080p 16:9 and 1080p 2:3).
- **Opening frame:** opens on cover g for 1.2 s.
- **Content:** no black bars, cursor, "Play now" text or logo.
- **Speed:** real speed. Playwright records wall-clock time, and the runs hit no misses, so the miss fast-forward never triggers.

**Content:** three clean real runs driven by each level's recorded route:
- 1-26 Sunrise Run (small planets);
- 2-31 Night Market (moving planets, a blinking ring, a mine and a sweeper);
- 3-14 Rabbit Hole (black holes and a wormhole).

**To rebuild:** run `npm run build && node tools/video.cjs`. Clips must use levels that have a `route` (the generated picks). The hand-made levels have none yet.

## 4. SDK integration checklist (code read of `src/platform.js` and `src/main.js` at `f22abd0`)

| Requirement | Status |
| --- | --- |
| SDK v3 init, safe when the SDK is missing or disabled | OK (`initPlatform`; every call is wrapped; `sdk` stays null when `environment` is `disabled`) |
| `gameplayStart` when play begins | OK (on the first launch tap of a level, and on resume mid-flight) |
| `gameplayStop` on pause, death, clear, map, menus | OK |
| `loadingStart` / `loadingStop` | OK (boot) |
| `happytime` | OK (on finishing a world) |
| Data module for save progress | OK (`sdk.data` on CrazyGames, localStorage elsewhere; key `ogames.comet.v1`) |
| `muteAudio` setting respected | OK (`sdkMuted` at boot plus a settings listener) |
| Midgame ads only at natural breaks | OK. Asked only on "Next" after a level clear (a level transition) and on "Again" after an endless run. Never during play or from menu, settings or shop buttons. |
| Midgame frequency | OK. Own limit is at most one per 60 s and at least one clear in between; the SDK enforces its 3-minute cap, and `adError` (including `adCooldown`) resolves and the game continues. |
| UI blocked until `adFinished` / `adError`; mute only on `adStarted` | OK (`await` on the ad; `setAdPause(true)` in `adStarted`) |
| Rewarded ad ("Continue (watch ad)" on endless game over) | **FIXED** (gate-2 fold-in): shown only after an ad has played this session; `adsDisabled`/`adblock` turn ads off for the session; `adError` shows "No ad right now" with no reward. `tests/sdk.mjs`. |
| Rewarded not combined with a midgame on the same break | **FIXED**: "Again" skips the midgame on a card that offered rewarded. `tests/sdk.mjs`. |
| Rewarded offers an alternative / not on every death | OK. Offered once per endless run (`revived`), never in the campaign; "Again" is the free alternative. |
| Adblock players not blocked | OK (errors resolve; the game never waits on ads) |
| Device detection via SDK system info | **FIXED**: the 1-1 tutorial text uses `deviceType()` (SDK `systemInfo.device.type`, pointer fallback): "Click…" on desktop, "Tap…" on mobile/tablet. No other touch-only UI exists. |
| **Restricted keys (Escape)** | OK. Escape is not bound (pause is P), so Douse issue 3 does not apply. Space and arrows call `preventDefault`, so the page does not scroll. |
| No custom fullscreen button, external links or cross-promotion | OK (none in the build) |
| `user-select: none`, `touch-action: none`, no callout | OK (`style.css`) |
| iOS audio unlock on a gesture | OK (`touchend`/`click`/`pointerdown`/`keydown` resume) |
| Fixed sim step (high-refresh safe) | OK (DT = 1/120 with an accumulator) |
| Lands in gameplay in ≤ 1 click | OK (a first visit starts 1-1 directly; first accepted tap at about 250 ms, or 1.2 s at 4x CPU on slow 4G: `tests/probes/results-2026-12-15/first10.txt`) |
| Pauses on tab hide | OK (`visibilitychange`) |

**Update 15 Dec: items 1-3 below are fixed and tested (`tests/sdk.mjs`, 24/24) and are part of the gate-2 re-gate.**

**The change set:**
1. Hide the rewarded button when ads are disabled or blocked, and show "No ad right now" on `adError`.
2. Skip the midgame on the endless card when the rewarded offer was shown.
3. Optional: show device-specific tutorial text from `deviceType()`.

Item 1 is required even for Basic Launch, because a dead rewarded button is a named rejection cause.

## 5. Upload
1. Run `npm ci && npm run build`.
2. Upload `dist/index.html` as the HTML5 build (single file; the SDK v3 script tag is already in the page).
3. Covers d (primary) and f.
4. Both videos.
5. Metadata from section 1.
6. The AI disclosure from `../AI-LOG.md`.
