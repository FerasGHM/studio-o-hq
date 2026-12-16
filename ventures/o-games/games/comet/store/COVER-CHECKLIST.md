# Comet Kip covers: 10-point blind checklist (research/2026-12-16-scan.md), builder self-check 16 Dec

These are the builder's own Y/N scores. The Auditor's blind judgement is the gate.

| # | Point | d (v2) | f (v2) | **g (v3, submit)** | **h (v3, runner-up)** |
|---|---|---|---|---|---|
| 1 | 3 sizes, exact pixels, matching visuals | Y | Y | Y (1920x1080, 800x1200, 800x800) | Y |
| 2 | No border, badge, logo or extra text; title only | Y | Y | Y | Y |
| 3 | Genre and subject readable at ~200 px | Y | Y | Y (face, flag planet and dotted arc read) | Y |
| 4 | One dominant focal point | **N** (the goal planet is about Kip's size and competes) | **N** (Kip, black hole and two planets compete) | Y (Kip about 2.5x the goal's diameter) | Y (Kip about 2.5x the goal) |
| 5 | Visible emotion, open mouth, dynamic pose | **Weak** (small grin, plain dot eyes) | **Weak** | Y (big eyes, raised brows, wide open mouth with tongue, swooping tail) | Y |
| 6 | Plain or low-detail background, sharp at full size | Y | Y | Y. The nebula is drawn at the native 1920x1080 by the game's renderer (`R.background(..., dpr 1)` at cover size): smooth gradients with crisp stars, no upscaled texture. | Y |
| 7 | Strong subject/background contrast | Y | Y | Y (white, dark-outlined Kip on magenta) | Y (on teal) |
| 8 | Title bold and stylised, not dominant | Y | Y | Y (top centre, about 12% of height) | Y (top left in landscape, clear of the arc) |
| 9 | Art matches real gameplay | Y | Y | Y. Same in-game body, tail, planets, ring, mine and star renderers. The face is the game's, drawn bigger and more expressive. **Watch item:** the in-game face is simpler (dot eyes); the Auditor may judge this. | Y, same note |
| 10 | Videos ≤ 20 s, ≤ 50 MB, open on cover, no sound/cursor/bars/promo, both ratios | Y | n/a | Y. `preview-landscape.mp4` (1920x1080) and `preview-portrait.mp4` (1080x1620, 2:3): 17.7 s, 4.5 / 4.8 MB, no audio stream, open on cover g for 1.2 s, then 3 real-speed runs. The only overlay is the in-game HUD (level name, pause), with no cursor or promo text. | uses g |

**Result:** v2 d and f fail point 4 and are weak on point 5. v3 **g** (primary) and **h** (runner-up) pass all 10 by this self-check.

- **Rebuild:** `node tools/covers3.mjs`. The source is `store/src/cover3.js`, which uses the game's `src/render.js`; `src/` is untouched.
- **Videos:** rebuilt by re-cutting the same recorded clips behind cover g. `tools/video.cjs` now opens on g.
