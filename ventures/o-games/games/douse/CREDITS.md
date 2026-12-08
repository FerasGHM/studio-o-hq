# Douse: asset credits and licences

Everything in Douse is original to Studio O except the items listed below. Every third-party asset is CC0 or OFL, and both allow commercial use. This file lists exactly what ships in `dist/index.html`.

## Art
All art is drawn in code by Studio O, in `src/art.js`, `src/render.js` and `src/main.js`. That covers:
- buildings, rooms, furniture, windows and roofs;
- the fire, smoke, water and steam;
- the cats, the ladder truck and the firefighter;
- the district skies and the UI icons (inline SVG).

No external images are used.

## Fonts (SIL Open Font License 1.1)
- **Lilita One** by Juan Montoreano, via @fontsource/lilita-one.
  - File: `assets/lilita-one-latin-400-normal.woff2`
  - Licence: `assets/LILITA-OFL.txt`
- **Fredoka** by Milena Brandão, via @fontsource/fredoka.
  - Files: `assets/fredoka-latin-500-normal.woff2` and `assets/fredoka-latin-700-normal.woff2`
  - Licence: `assets/FREDOKA-OFL.txt`

## Recorded sound effects (CC0 1.0)
These come from "SFX Kit" by Wyzowl, distributed in the npm package @fastmotion/sfx 0.6.0 under CC0 1.0 (`assets/sfx/LICENSE-CC0.txt`). Studio O trimmed them, loudness-normalised them to -18 LUFS and converted them to mono MP3.

| Game file | Source file | Used for |
| --- | --- | --- |
| assets/sfx/splash.mp3 | sounds/everyday-props/props-splash.flac | water hitting walls and floors |
| assets/sfx/drip.mp3 | sounds/everyday-props/props-drip.flac | drips under the steam when a flame is doused |
| assets/sfx/boom.mp3 | sounds/booms-and-bass/boom-hit-strong.flac | backdraft |
| assets/sfx/thump.mp3 | sounds/booms-and-bass/boom-hit-medium.flac | floor burn-through |
| assets/sfx/slam.mp3 | sounds/cinematic-hits/cinematic-slam-big.flac | gas canister blast |
| assets/sfx/whoosh.mp3 | sounds/whooshes/whoosh-medium-hard.flac | backdraft rush |
| assets/sfx/drum.mp3 | sounds/cinematic-hits/cinematic-drum-big.flac | call-out start |
| assets/sfx/coins.mp3 | sounds/money/money-coins-pour.flac | call-out won |
| assets/sfx/register.mp3 | sounds/money/money-register.flac | garage purchase |

## Synthesised sound effects (CC0 1.0)
These come from plinkfx 0.3.0. Its sound definitions are CC0 and its code is MIT. They are generated at runtime and no audio files are shipped for them:
- siren
- engine-rev
- door-close
- glass-break
- flamethrower (steam hiss)
- fireball (oil spatter, backdraft)
- explosion-big
- cat-meow
- star, level-up, level-complete, lose
- click, equip, buzzer-wrong, dry-fire
- rain-loop: the hose bed, band-passed
- fire-crackle: the fire bed

## Music
The music is procedural, generated with WebAudio by Studio O (`src/audio.js`). No recordings are used.
