# Wrecking Crane: asset credits and licences

Everything in the game is original to Studio O except the items below. All third-party assets are CC0, OFL or Apache-2.0 and allow commercial use.

## Art
All sprites (buildings, crane, ball, props, workers, backgrounds, UI icons) are drawn in code by Studio O (`src/art.js`, `src/render.js`, `src/main.js`). No external images.

## Fonts (SIL Open Font License 1.1)
- Lilita One by Juan Montoreano, via @fontsource/lilita-one: `assets/lilita-one-latin-400-normal.woff2`, licence `assets/LILITA-OFL.txt`
- Fredoka by Milena Brandão, via @fontsource/fredoka: `assets/fredoka-latin-*-normal.woff2`, licence `assets/FREDOKA-OFL.txt`

## Recorded sound effects (CC0 1.0)
From "SFX Kit" by Wyzowl, distributed in the npm package @fastmotion/sfx 0.6.0 (CC0 1.0, `assets/sfx/LICENSE-CC0.txt`). Trimmed and converted to mono MP3 by Studio O.

| Game file | Source file |
| --- | --- |
| assets/sfx/boom.mp3 | sounds/booms-and-bass/boom-hit-strong.flac |
| assets/sfx/thump.mp3 | sounds/booms-and-bass/boom-hit-medium.flac |
| assets/sfx/slam.mp3 | sounds/cinematic-hits/cinematic-slam-big.flac |
| assets/sfx/metal.mp3 | sounds/cinematic-hits/cinematic-metal-big.flac |
| assets/sfx/rumble.mp3 | sounds/booms-and-bass/bass-rumble-medium.flac |
| assets/sfx/coins.mp3 | sounds/money/money-coins-pour.flac |
| assets/sfx/register.mp3 | sounds/money/money-register.flac |
| assets/sfx/whoosh.mp3 | sounds/whooshes/whoosh-medium-hard.flac |
| assets/sfx/ratchet.mp3 | sounds/mechanical/mechanical-ratchet-heavy.flac |
| assets/sfx/drum.mp3 | sounds/cinematic-hits/cinematic-drum-big.flac |

## Synthesised sound effects (CC0 1.0)
plinkfx 0.3.0 (sound definitions CC0, code MIT): crate-break, rock-crumble, glass-break, metal-clang, thud, explosion-big, coin, click, star, level-up, level-complete, lose, tick, buzzer-wrong, ding-correct.

## Music
Original procedural music written for this game (`src/audio.js`), one 16-bar song per district.

## Code libraries
- Rapier 2D physics (@dimforge/rapier2d-compat 0.21.0), Apache-2.0
- plinkfx player, MIT
