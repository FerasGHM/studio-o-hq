# Echo Pip: asset credits and licences

Everything in Echo Pip is original to Studio O except the items below. Every third-party asset is CC0 or OFL; both allow commercial use. This file lists exactly what ships in `dist/index.html`.

## Art
All art is drawn in code by Studio O (`src/art.js`, `src/render.js`): Pip the bat and its six skins, moths and luna moths, cave rock and strata, stalactites, crystals, spiders, the title cave, sonar rings and UI icons (inline SVG). No external images are used.

## Fonts (SIL Open Font License 1.1)
- **Baloo 2** (ExtraBold 800) by Ek Type, via @fontsource/baloo-2. File `assets/baloo-2-latin-800-normal.woff2`, licence `assets/BALOO2-OFL.txt`.
- **Nunito** (700, 900) by Vernon Adams, Cyreal and Jacques Le Bailly, via @fontsource/nunito. Files `assets/nunito-latin-700-normal.woff2`, `assets/nunito-latin-900-normal.woff2`, licence `assets/NUNITO-OFL.txt`.

## Recorded sound effects (CC0 1.0)
From "SFX Kit" by Wyzowl, distributed in the npm package @fastmotion/sfx under CC0 1.0 (`assets/sfx/LICENSE-CC0.txt`). Studio O converted them to mono 64 kbps MP3 (drip, exit and sparkle also trimmed of silence). Levels are set in `src/audio.js`.

| Game file | Source file | Used for |
| --- | --- | --- |
| assets/sfx/drip.mp3 | everyday-props/props-drip.flac | cave drips (pitch varied) |
| assets/sfx/crash.mp3 | impacts/impact-medium-hard.flac | crash on death; rock shatter (pitched up) |
| assets/sfx/thud.mp3 | impacts/impact-deep-soft.flac | body of the crash |
| assets/sfx/pebble.mp3 | impacts/impact-light-hard.flac | falling pebbles after a crash or shatter |
| assets/sfx/sparkle.mp3 | shimmers/shimmer-short-sparkle.flac | luna moth catch |
| assets/sfx/exit.mp3 | whooshes/whoosh-slow-soft.flac | flying out of the cave |
| assets/sfx/fall.mp3 | whooshes/whoosh-fast-soft.flac | a stalactite dropping |

## Synthesised in code (Studio O, `src/audio.js`)
Sonar ping, echo returns, crystal chimes, moth chime, spider skitter, empty-ping click, rock cracks, wing flaps, UI ticks, stars, the cave reverb, the cave air bed and all music.

## Store covers and preview videos
Drawn by `tools/covers/cover.js` with the game's own art code (`src/art.js`), and captured from the shipped build (`tools/hover-video.cjs`). No external images, footage or generative models.
